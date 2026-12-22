#!/usr/bin/env python3
"""Submit an uploaded ReMusic build for TestFlight beta review.

A build becomes usable by external testers only after it is assigned to an
external group *and* Apple approves it for beta distribution. This script waits
for the build to finish processing, then creates the beta review submission.

    python tools/submit_beta_review.py --app 6850462641 --build 12345678 \
      --key-id ... --issuer ... --key-path ...
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import asc_api  # noqa: E402
import assign_build  # noqa: E402


def submit(token: str, build_id: str) -> tuple[int, dict]:
    return asc_api.call(
        "POST",
        "/v1/betaAppReviewSubmissions",
        token,
        {
            "data": {
                "type": "betaAppReviewSubmissions",
                "relationships": {
                    "build": {"data": {"type": "builds", "id": build_id}}
                },
            }
        },
    )


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Submit a build for beta app review.")
    parser.add_argument("--app", required=True)
    parser.add_argument("--build", required=True)
    parser.add_argument("--key-id", default="")
    parser.add_argument("--issuer", default="")
    parser.add_argument("--key-path", default="")
    args = parser.parse_args(argv)

    config = asc_api.load_config(
        {
            "key_id": args.key_id,
            "issuer": args.issuer,
            "key_path": args.key_path,
        }
    )
    token = asc_api.make_token(config)
    build = assign_build.wait_for(token, args.app, args.build)
    status, payload = submit(token, build["id"])
    print(json.dumps({"status": status, "body": payload})[:4000])
    if 200 <= status < 300:
        return 0
    # A retried run can legitimately find the build already in review.
    detail = json.dumps(payload)
    if status == 409 and "already" in detail.lower():
        print("build already submitted for beta review")
        return 0
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
