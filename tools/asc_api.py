"""Talk to the App Store Connect API with the .p8 key.

Apple's API takes a short-lived ES256 JWT, which needs the key id and the issuer
id from App Store Connect plus the private key itself. This is a thirty-line
signer and a thin HTTP wrapper, kept as a script because the alternative is
guessing at fastlane's behaviour when a call fails.

    python watchapp/tools/asc_api.py whoami
    python watchapp/tools/asc_api.py get /v1/bundleIds
    python watchapp/tools/asc_api.py post /v1/bundleIds '{"data": {...}}'

The token is never printed. Exit code is non-zero on a non-2xx response so a
caller can branch on it without parsing prose.
"""

from __future__ import annotations

import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import decode_dss_signature

BASE = "https://api.appstoreconnect.apple.com"
CONFIG = Path.home() / "AppData" / "Local" / "DeepSeekHarnessPet" / "asc.json"


def b64url(data: bytes) -> str:
    import base64

    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def load_config(overrides: dict[str, str]) -> dict[str, str]:
    """Key id, issuer and key path: command line wins, then the saved file."""

    config = {}
    if CONFIG.is_file():
        # utf-8-sig: PowerShell's Set-Content writes a BOM, and json.loads chokes
        # on it with an error that mentions a column nobody can see.
        config.update(json.loads(CONFIG.read_text(encoding="utf-8-sig")))
    config.update({key: value for key, value in overrides.items() if value})
    missing = [key for key in ("key_id", "issuer", "key_path") if not config.get(key)]
    if missing:
        raise SystemExit(f"missing {', '.join(missing)}: pass --{missing[0].replace('_', '-')} or save {CONFIG}")
    return config


def make_token(config: dict[str, str], ttl: int = 1200) -> str:
    key = serialization.load_pem_private_key(
        Path(config["key_path"]).read_bytes(), password=None
    )
    if not isinstance(key, ec.EllipticCurvePrivateKey):
        raise SystemExit("the .p8 is not an EC private key")
    issued = int(time.time())
    header = {"alg": "ES256", "kid": config["key_id"], "typ": "JWT"}
    payload = {"iss": config["issuer"], "iat": issued, "exp": issued + ttl, "aud": "appstoreconnect-v1"}
    signing_input = f"{b64url(json.dumps(header, separators=(',', ':')).encode())}." \
                    f"{b64url(json.dumps(payload, separators=(',', ':')).encode())}"
    der = key.sign(signing_input.encode("ascii"), ec.ECDSA(hashes.SHA256()))
    r, s = decode_dss_signature(der)
    signature = r.to_bytes(32, "big") + s.to_bytes(32, "big")
    return f"{signing_input}.{b64url(signature)}"


def call(method: str, path: str, token: str, body: dict | None = None) -> tuple[int, dict]:
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(BASE + path, data=data, method=method)
    request.add_header("Authorization", f"Bearer {token}")
    request.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            raw = response.read()
            return response.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as error:
        raw = error.read()
        try:
            return error.code, json.loads(raw)
        except json.JSONDecodeError:
            return error.code, {"raw": raw.decode("utf-8", "replace")[:400]}


def main(argv: list[str]) -> int:
    import argparse

    parser = argparse.ArgumentParser(description="App Store Connect API helper")
    parser.add_argument("verb", choices=["whoami", "get", "post", "delete"])
    parser.add_argument("path", nargs="?", default="")
    parser.add_argument("body", nargs="?", default="")
    # PowerShell strips the quotes out of a JSON argument, so the reliable way to
    # pass a body from a shell is a file.
    parser.add_argument("--body-file", default="")
    parser.add_argument("--key-id", default="")
    parser.add_argument("--issuer", default="")
    parser.add_argument("--key-path", default="")
    args = parser.parse_args(argv)

    config = load_config({"key_id": args.key_id, "issuer": args.issuer, "key_path": args.key_path})
    token = make_token(config)

    if args.verb == "whoami":
        # The cheapest authenticated read: does this key and issuer work at all?
        status, payload = call("GET", "/v1/bundleIds?limit=1", token)
        if status == 200:
            total = payload.get("meta", {}).get("paging", {}).get("total", "?")
            print(json.dumps({"ok": True, "bundle_ids": total}))
            return 0
        print(json.dumps({"ok": False, "status": status, "body": payload}))
        return 1

    if args.body_file:
        body = json.loads(Path(args.body_file).read_text(encoding="utf-8-sig"))
    else:
        body = json.loads(args.body) if args.body else None
    status, payload = call(args.verb.upper(), args.path, token, body)
    print(json.dumps({"status": status, "body": payload}, indent=2)[:4000])
    return 0 if 200 <= status < 300 else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
