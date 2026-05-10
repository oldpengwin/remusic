#!/usr/bin/env python3
"""
Scans 500 files from the shard and prints every classifier key seen,
how often it appears, and a sample value so we know what to expect.

python check_classifiers.py
"""
import json
import tarfile
from collections import defaultdict
from pathlib import Path
import zstandard as zstd

SHARD = r"C:\Users\ayaz1\Documents\remusic\assets\data\acousticbrainz-highlevel-json-20220623-0.tar.zst"
SAMPLE = 500

key_counts   = defaultdict(int)
key_examples = {}
key_values   = defaultdict(set)  # what 'value' strings appear per key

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
            hl   = data.get("highlevel", {})
            for k, v in hl.items():
                key_counts[k] += 1
                key_values[k].add(v.get("value", "?"))
                if k not in key_examples:
                    key_examples[k] = {
                        "value":       v.get("value"),
                        "probability": v.get("probability"),
                        "all_keys":    list(v.get("all", {}).keys()),
                    }
            count += 1
            if count >= SAMPLE:
                break

print(f"Scanned {count} files\n")
print(f"{'Classifier':<35} {'Present':>8}  {'Possible values'}")
print("-" * 80)
for k in sorted(key_counts.keys()):
    vals = ", ".join(sorted(key_values[k]))
    ex   = key_examples[k]
    pct  = key_counts[k] / count * 100
    print(f"{k:<35} {pct:>6.0f}%   {vals}")
    print(f"  all sub-keys: {ex['all_keys']}")