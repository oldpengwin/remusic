#!/usr/bin/env python3
"""
Run this to diagnose what's inside the shard and the mapping tables.
Prints samples so we can fix the main script.

python diagnose.py
"""
import json
import sqlite3
import tarfile
from pathlib import Path
import zstandard as zstd

SHARD  = r"C:\Users\ayaz1\Documents\remusic\assets\data\acousticbrainz-highlevel-json-20220623-0.tar.zst"
DB     = r"C:\Users\ayaz1\Documents\remusic\assets\data\acoustic_brainz_subset.db"
URL    = r"C:\Users\ayaz1\Documents\remusic\assets\data\mbdum.tar.bz2\mbdump\url"
REC    = r"C:\Users\ayaz1\Documents\remusic\assets\data\mbdum.tar.bz2\mbdump\recording"
LRU    = r"C:\Users\ayaz1\Documents\remusic\assets\data\mbdum.tar.bz2\mbdump\l_recording_url"

# ── 1. Show first 5 files inside the shard and their JSON structure ───────────
print("=" * 60)
print("SHARD CONTENTS — first 5 JSON files")
print("=" * 60)
count = 0
with open(SHARD, "rb") as fh:
    dctx   = zstd.ZstdDecompressor()
    stream = dctx.stream_reader(fh)
    with tarfile.open(fileobj=stream, mode="r|") as tar:
        for member in tar:
            if not member.name.endswith(".json"):
                continue
            f    = tar.extractfile(member)
            data = json.load(f)
            print(f"\nFile path: {member.name}")
            print(f"  MBID from filename: {Path(member.name).stem}")
            print(f"  Top-level keys: {list(data.keys())}")
            hl = data.get("highlevel", {})
            print(f"  highlevel keys: {list(hl.keys())[:10]}")
            # Show first classifier
            for k, v in list(hl.items())[:2]:
                print(f"  {k}: {v}")
            # Check if mbid is inside the JSON itself
            if "metadata" in data:
                md = data["metadata"]
                print(f"  metadata keys: {list(md.keys())}")
                if "tags" in md:
                    print(f"  metadata.tags keys: {list(md['tags'].keys())[:5]}")
                    mb = md["tags"].get("musicbrainz_recordingid") or \
                         md["tags"].get("musicbrainz_trackid") or \
                         md["tags"].get("musicbrainz_recording_id")
                    print(f"  musicbrainz_recordingid in tags: {mb}")
            count += 1
            if count >= 5:
                break

# ── 2. Show sample rows from spotify_to_mbid in the DB ───────────────────────
print("\n" + "=" * 60)
print("SPOTIFY_TO_MBID — 10 sample rows from DB")
print("=" * 60)
conn = sqlite3.connect(DB)
rows = conn.execute("SELECT * FROM spotify_to_mbid LIMIT 10").fetchall()
for r in rows:
    print(f"  spotify_id={r[0]}  mbid={r[1]}")
conn.close()

# ── 3. Show Spotify track URLs (not artist) from url file ────────────────────
print("\n" + "=" * 60)
print("URL TABLE — first 10 open.spotify.com/TRACK/ URLs")
print("=" * 60)
found = 0
with open(URL, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        if "open.spotify.com/track/" in line:
            parts = line.split("\t")
            print(f"  url_id={parts[0]}  url={parts[2].strip()}")
            found += 1
            if found >= 10:
                break
if found == 0:
    print("  NO TRACK URLs FOUND — only artist/album URLs present")

# ── 4. Show sample from l_recording_url ──────────────────────────────────────
print("\n" + "=" * 60)
print("L_RECORDING_URL — first 5 rows with column indices")
print("=" * 60)
with open(LRU, "r", encoding="utf-8", errors="replace") as f:
    for i, line in enumerate(f):
        parts = line.split("\t")
        print(f"  row {i}: {parts}")
        if i >= 4:
            break

# ── 5. Check if recording table MBIDs match shard filename stems ─────────────
print("\n" + "=" * 60)
print("RECORDING TABLE — 5 sample rows")
print("=" * 60)
with open(REC, "r", encoding="utf-8", errors="replace") as f:
    for i, line in enumerate(f):
        parts = line.split("\t")
        print(f"  internal_id={parts[0]}  mbid={parts[1]}  name={parts[2]}")
        if i >= 4:
            break

print("\nDone. Share this output so we can fix the build script.")