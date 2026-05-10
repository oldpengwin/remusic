#!/usr/bin/env python3

import argparse
import json
import sqlite3
import sys
import tarfile
from pathlib import Path

try:
    import zstandard as zstd
    from tqdm import tqdm
except ImportError:
    print("Install first:  pip install zstandard tqdm")
    sys.exit(1)


SCHEMA = """
CREATE TABLE IF NOT EXISTS spotify_to_mbid (
    spotify_id  TEXT PRIMARY KEY,
    mbid        TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS acousticbrainz (
    mbid                    TEXT PRIMARY KEY,

    -- Core taste vector dimensions (0.0-1.0)
    valence                 REAL,   -- mood_happy probability
    energy                  REAL,   -- avg(mood_aggressive, mood_party)
    danceability            REAL,   -- danceability probability
    acousticness            REAL,   -- mood_acoustic probability
    
    -- Extended mood features (0.0-1.0)
    mood_relaxed            REAL,   -- relaxed probability
    mood_sad                REAL,   -- sad probability
    mood_electronic         REAL,   -- electronic probability
    mood_aggressive         REAL,   -- aggressive probability
    mood_party              REAL,   -- party probability
    timbre_bright           REAL,   -- bright timbre probability (vs dark)
    tonal                   REAL,   -- tonal probability (vs atonal)
    instrumentalness        REAL,   -- instrumental probability (vs voice)
    
    -- Genre probabilities (highest probability class stored as text + its probability)
    genre_dortmund          TEXT,   -- top genre: alternative/blues/electronic/folkcountry/jazz/pop/raphiphop/rock
    genre_dortmund_prob     REAL,
    genre_electronic        TEXT,   -- top genre: ambient/dnb/house/techno/trance
    genre_electronic_prob   REAL,
    genre_rosamerica        TEXT,   -- top genre: cla/dan/hip/jaz/pop/rhy/roc/spe
    genre_rosamerica_prob   REAL,
    genre_tzanetakis        TEXT,   -- top genre: blu/cla/cou/dis/hip/jaz/met/pop/reg/roc
    genre_tzanetakis_prob   REAL,
    
    -- Rhythm pattern (top ISMIR04 dance style)
    rhythm_style            TEXT,   -- ChaChaCha/Jive/Quickstep/Rumba/Samba/Tango/Waltz etc
    rhythm_style_prob       REAL,
    
    -- MIREX mood cluster (1-5)
    mirex_cluster           INTEGER, -- 1-5 mood cluster
    mirex_cluster_prob      REAL,
    
    -- Low-level (populated by Essentia on-device, null from AB)
    bpm                     REAL,
    musical_key             INTEGER  -- chromatic 0-11
);
CREATE INDEX IF NOT EXISTS idx_sp_spotify ON spotify_to_mbid (spotify_id);
CREATE INDEX IF NOT EXISTS idx_sp_mbid    ON spotify_to_mbid (mbid);
CREATE INDEX IF NOT EXISTS idx_ab_mbid    ON acousticbrainz (mbid);
"""


# ── Stage 1: Build Spotify ID → MBID mapping ─────────────────────────────────

def build_mapping(mb_dir: Path, conn: sqlite3.Connection) -> int:
    print("\n[Stage 1] Building Spotify ID → MBID mapping...")

    # Step A: url table → {url_id: spotify_track_id}
    print("  Reading url table...")
    spotify_urls: dict[str, str] = {}
    with open(mb_dir / "url", "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.split("\t")
            if len(parts) < 3:
                continue
            if "open.spotify.com/track/" not in parts[2]:
                continue
            url_id   = parts[0]
            track_id = parts[2].split("/track/")[-1].split("?")[0].strip()
            # Spotify track IDs are always 22 alphanumeric characters
            if len(track_id) == 22 and track_id.isalnum():
                spotify_urls[url_id] = track_id

    print(f"  Found {len(spotify_urls):,} Spotify track URLs")

    # Step B: recording table → {internal_id: mbid}
    print("  Reading recording table (takes a few minutes)...")
    recording_mbids: dict[str, str] = {}
    with open(mb_dir / "recording", "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            internal_id = parts[0]
            mbid        = parts[1]
            if len(mbid) == 36 and mbid.count("-") == 4:
                recording_mbids[internal_id] = mbid

    print(f"  Loaded {len(recording_mbids):,} recording IDs")

    # Step C: l_recording_url → join and insert
    # Columns: id | link | entity0=recording_internal_id | entity1=url_id | ...
    print("  Joining via l_recording_url...")
    batch  = []
    FLUSH  = 10_000
    joined = 0

    with open(mb_dir / "l_recording_url", "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.split("\t")
            if len(parts) < 4:
                continue
            recording_id = parts[2]
            url_id       = parts[3]
            spotify_id   = spotify_urls.get(url_id)
            mbid         = recording_mbids.get(recording_id)
            if spotify_id and mbid:
                batch.append((spotify_id, mbid))
                joined += 1
                if len(batch) >= FLUSH:
                    conn.executemany(
                        "INSERT OR IGNORE INTO spotify_to_mbid VALUES (?,?)", batch)
                    conn.commit()
                    batch.clear()

    if batch:
        conn.executemany(
            "INSERT OR IGNORE INTO spotify_to_mbid VALUES (?,?)", batch)
        conn.commit()

    del spotify_urls, recording_mbids
    print(f"  Inserted {joined:,} Spotify → MBID mappings")
    return joined


# ── Stage 2: Process AcousticBrainz shards ───────────────────────────────────

def process_shards(shard_paths: list[Path], conn: sqlite3.Connection, max_tracks: int) -> int:
    print(f"\n[Stage 2] Processing {len(shard_paths)} shard(s)...")

    # Load MBID set for filtering
    print("  Loading MBID index...")
    known = {r[0] for r in conn.execute("SELECT mbid FROM spotify_to_mbid")}
    print(f"  {len(known):,} MBIDs to match against")

    total = 0
    batch = []
    FLUSH = 5_000

    for shard_path in shard_paths:
        if total >= max_tracks:
            print(f"  Reached {max_tracks:,} limit")
            break

        print(f"\n  Shard: {shard_path.name}")
        shard_count = 0

        try:
            with open(shard_path, "rb") as fh:
                dctx   = zstd.ZstdDecompressor()
                stream = dctx.stream_reader(fh)
                with tarfile.open(fileobj=stream, mode="r|") as tar:
                    for member in tqdm(tar, desc="  processing", unit=" files"):
                        if total + shard_count >= max_tracks:
                            break
                        if not member.name.endswith(".json"):
                            continue

                        stem = Path(member.name).stem
                        # ── KEY FIX: strip the -0, -1 etc suffix ──────────────
                        # Filename: 0e11c0fd-a1da-4b88-a438-7ef55c5809ec-0.json
                        # Real MBID: 0e11c0fd-a1da-4b88-a438-7ef55c5809ec
                        # The suffix is always a single digit after the last dash
                        parts = stem.rsplit("-", 1)
                        if len(parts) == 2 and parts[1].isdigit():
                            mbid = parts[0]
                        else:
                            mbid = stem

                        if known and mbid not in known:
                            continue

                        f = tar.extractfile(member)
                        if not f:
                            continue

                        try:
                            data     = json.load(f)
                            features = _extract(data, mbid)
                            if features:
                                batch.append((
                                    features["mbid"],
                                    features["valence"],
                                    features["energy"],
                                    features["danceability"],
                                    features["acousticness"],
                                    features["mood_relaxed"],
                                    features["mood_sad"],
                                    features["mood_electronic"],
                                    features["mood_aggressive"],
                                    features["mood_party"],
                                    features["timbre_bright"],
                                    features["tonal"],
                                    features["instrumentalness"],
                                    features["genre_dortmund"],
                                    features["genre_dortmund_prob"],
                                    features["genre_electronic"],
                                    features["genre_electronic_prob"],
                                    features["genre_rosamerica"],
                                    features["genre_rosamerica_prob"],
                                    features["genre_tzanetakis"],
                                    features["genre_tzanetakis_prob"],
                                    features["rhythm_style"],
                                    features["rhythm_style_prob"],
                                    features["mirex_cluster"],
                                    features["mirex_cluster_prob"],
                                    features["bpm"],
                                    features["musical_key"],
                                ))
                                shard_count += 1
                                if len(batch) >= FLUSH:
                                    conn.executemany(
                                        "INSERT OR IGNORE INTO acousticbrainz VALUES "
                                        "(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                                        batch)
                                    conn.commit()
                                    total += len(batch)
                                    batch.clear()
                                    print(f"    {total:,} tracks stored so far...")
                        except (json.JSONDecodeError, KeyError, TypeError):
                            continue

        except Exception as e:
            print(f"  Error reading shard: {e}")
            continue

        if batch:
            conn.executemany(
                "INSERT OR IGNORE INTO acousticbrainz VALUES "
                "(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                batch)
            conn.commit()
            total += len(batch)
            batch.clear()

        print(f"  {shard_path.name}: {shard_count:,} tracks added (total: {total:,})")

    return total


def _extract(data: dict, mbid: str) -> dict | None:
    """
    Extracts all 17 AcousticBrainz high-level classifiers into structured columns.

    Convention: for binary classifiers (positive/negative),
    we store the probability of the POSITIVE class so all values are
    0.0 = none of this quality, 1.0 = fully this quality.
    If the classifier fired the negative class, we flip (1 - probability).

    For multi-class classifiers (genre, rhythm, mirex mood cluster) we store
    the top predicted class as text + its probability float.
    """
    try:
        hl = data.get("highlevel", {})
        if not hl:
            return None

        def binary(key: str, positive: str) -> float | None:
            """Returns probability of positive class, 0-1."""
            item = hl.get(key)
            if not item:
                return None
            prob = float(item.get("probability", 0.5))
            return round(prob if item.get("value") == positive else 1.0 - prob, 4)

        def top_class(key: str) -> tuple[str | None, float | None]:
            """Returns (winning_class_name, probability) for multi-class classifiers."""
            item = hl.get(key)
            if not item:
                return None, None
            return item.get("value"), round(float(item.get("probability", 0.0)), 4)

        # ── Binary mood / instrument features ────────────────────────────────
        valence      = binary("mood_happy",        "happy")
        danceability = binary("danceability",      "danceable")
        acousticness = binary("mood_acoustic",     "acoustic")
        aggressive   = binary("mood_aggressive",   "aggressive")
        party        = binary("mood_party",        "party")
        relaxed      = binary("mood_relaxed",      "relaxed")
        sad          = binary("mood_sad",          "sad")
        electronic   = binary("mood_electronic",   "electronic")
        timbre_b     = binary("timbre",            "bright")
        tonal        = binary("tonal_atonal",      "tonal")
        instrumental = binary("voice_instrumental","instrumental")

        # Energy = average of aggressive + party (both high-energy proxies)
        ep     = [v for v in [aggressive, party] if v is not None]
        energy = round(sum(ep) / len(ep), 4) if ep else None

        # ── Require at least 2 of the 4 core dimensions ──────────────────────
        if sum(1 for v in [valence, energy, danceability, acousticness]
               if v is not None) < 2:
            return None

        # ── Multi-class genre / rhythm / mood cluster ─────────────────────────
        g_dort,  g_dort_p  = top_class("genre_dortmund")
        g_elec,  g_elec_p  = top_class("genre_electronic")
        g_rosa,  g_rosa_p  = top_class("genre_rosamerica")
        g_tzan,  g_tzan_p  = top_class("genre_tzanetakis")
        rhythm,  rhythm_p  = top_class("ismir04_rhythm")

        # MIREX mood clusters are named Cluster1-Cluster5 — store as integer
        mirex_name, mirex_p = top_class("moods_mirex")
        mirex_int = None
        if mirex_name and mirex_name.startswith("Cluster"):
            try:
                mirex_int = int(mirex_name.replace("Cluster", ""))
            except ValueError:
                pass

        # ── BPM / key — not in highlevel, populated by Essentia on-device ────
        bpm = None
        key = None

        def s(v):
            return v if v is not None else 0.5

        return {
            "mbid":               mbid,
            # Core taste vector
            "valence":            s(valence),
            "energy":             s(energy),
            "danceability":       s(danceability),
            "acousticness":       s(acousticness),
            # Extended moods
            "mood_relaxed":       s(relaxed),
            "mood_sad":           s(sad),
            "mood_electronic":    s(electronic),
            "mood_aggressive":    s(aggressive),
            "mood_party":         s(party),
            "timbre_bright":      s(timbre_b),
            "tonal":              s(tonal),
            "instrumentalness":   s(instrumental),
            # Genre
            "genre_dortmund":     g_dort,
            "genre_dortmund_prob":g_dort_p,
            "genre_electronic":   g_elec,
            "genre_electronic_prob": g_elec_p,
            "genre_rosamerica":   g_rosa,
            "genre_rosamerica_prob": g_rosa_p,
            "genre_tzanetakis":   g_tzan,
            "genre_tzanetakis_prob": g_tzan_p,
            # Rhythm
            "rhythm_style":       rhythm,
            "rhythm_style_prob":  rhythm_p,
            # MIREX mood cluster
            "mirex_cluster":      mirex_int,
            "mirex_cluster_prob": mirex_p,
            # Low-level (Essentia on-device)
            "bpm":                bpm,
            "musical_key":        key,
        }
    except Exception:
        return None


# ── Stage 3: Finalise ─────────────────────────────────────────────────────────

def finalise(conn: sqlite3.Connection, output: Path):
    print("\n[Stage 3] Finalising...")

    ab = conn.execute("SELECT COUNT(*) FROM acousticbrainz").fetchone()[0]
    sp = conn.execute("SELECT COUNT(*) FROM spotify_to_mbid").fetchone()[0]
    ht = conn.execute("""
        SELECT COUNT(*) FROM spotify_to_mbid s
        JOIN acousticbrainz a ON s.mbid = a.mbid
    """).fetchone()[0]

    print(f"  Before pruning:")
    print(f"    spotify_to_mbid rows:    {sp:,}")
    print(f"    acousticbrainz rows:     {ab:,}")
    print(f"    joinable (useful) rows:  {ht:,}")

    # ── Prune: delete AB rows with no Spotify mapping ─────────────────────────
    print("  Pruning acousticbrainz rows with no Spotify mapping...")
    conn.execute("""
        DELETE FROM acousticbrainz
        WHERE mbid NOT IN (SELECT mbid FROM spotify_to_mbid)
    """)
    conn.commit()

    # ── Prune: delete Spotify mappings with no AB features ────────────────────
    print("  Pruning spotify_to_mbid rows with no AB features...")
    conn.execute("""
        DELETE FROM spotify_to_mbid
        WHERE mbid NOT IN (SELECT mbid FROM acousticbrainz)
    """)
    conn.commit()

    ab2 = conn.execute("SELECT COUNT(*) FROM acousticbrainz").fetchone()[0]
    sp2 = conn.execute("SELECT COUNT(*) FROM spotify_to_mbid").fetchone()[0]

    print(f"  After pruning:")
    print(f"    spotify_to_mbid rows:    {sp2:,}")
    print(f"    acousticbrainz rows:     {ab2:,}")
    print(f"    (these should match — every track has both a Spotify ID and features)")

    print("  Running VACUUM (compacts file after deletions)...")
    conn.execute("VACUUM")
    conn.close()

    mb = output.stat().st_size / (1024 * 1024)
    print(f"\n  Output: {output}")
    print(f"  Size:   {mb:.1f} MB")
    print("\n  Done. acoustic_brainz_subset.db is ready.")


# ── Main ──────────────────────────────────────────────────────────────────────

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mb-dir",     required=True)
    ap.add_argument("--ab-shards",  required=True)
    ap.add_argument("--output",     required=True)
    ap.add_argument("--max-tracks", type=int, default=200_000)
    args = ap.parse_args()

    mb_dir      = Path(args.mb_dir)
    output      = Path(args.output)
    shard_paths = [Path(p.strip()) for p in args.ab_shards.split(",")]

    for name in ["url", "recording", "l_recording_url"]:
        if not (mb_dir / name).exists():
            print(f"ERROR: Missing: {mb_dir / name}")
            sys.exit(1)
    for sp in shard_paths:
        if not sp.exists():
            print(f"ERROR: Shard not found: {sp}")
            sys.exit(1)

    output.parent.mkdir(parents=True, exist_ok=True)

    print("ReMusic AcousticBrainz DB Builder v3")
    print(f"  MB dir:     {mb_dir}")
    print(f"  Shards:     {[p.name for p in shard_paths]}")
    print(f"  Max tracks: {args.max_tracks:,}")
    print(f"  Output:     {output}")

    # Delete existing DB so we start fresh
    if output.exists():
        output.unlink()
        print("  (deleted previous DB to start fresh)")

    conn = sqlite3.connect(output)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA synchronous=NORMAL")
    conn.execute("PRAGMA cache_size=-512000")
    conn.executescript(SCHEMA)
    conn.commit()

    try:
        build_mapping(mb_dir, conn)
        process_shards(shard_paths, conn, args.max_tracks)
        finalise(conn, output)
    except KeyboardInterrupt:
        print("\nInterrupted — partial DB saved.")
        conn.commit()
        conn.close()


if __name__ == "__main__":
    main()