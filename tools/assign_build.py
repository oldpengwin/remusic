#!/usr/bin/env python3
# PATH: watchapp/tools/assign_build.py
"""Put the build we just uploaded into the internal TestFlight group.

This is the step that was missing. Every upload since the first one was valid
and processed, and none of them appeared in TestFlight: a build is not offered
to testers until it is *assigned* to a beta group, and the workflow only ever
uploaded. Build 34 sat VALID for two hours while the phone still showed 1.0.

It waits for the build to finish processing (Apple takes a few minutes), then
assigns it and fills "what to test", which is what a tester reads before
tapping update.

  python tools/assign_build.py --build 34 --app 6835242850 --group 88b73074-...
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import asc_api  # noqa: E402


def _body(result: dict) -> dict:
    return result.get('body') or {}


def find_build(token: str, app: str, number: str) -> dict | None:
    """The build for this app with this build number, or None."""
    status, payload = asc_api.call(
        'GET', f'/v1/builds?filter[app]={app}&limit=20&sort=-uploadedDate', token)
    for build in _body({'body': payload}).get('data') or []:
        if build['attributes'].get('version') == str(number):
            return build
    return None


def wait_for(token: str, app: str, number: str, timeout_s: int = 1800) -> dict:
    """Poll until Apple has processed the build.

    Processing is normally 2-5 minutes; the wait is bounded so a stuck build
    fails the workflow instead of hanging the runner for an hour.
    """
    started = time.time()
    while time.time() - started < timeout_s:
        build = find_build(token, app, number)
        if build is not None:
            state = build['attributes'].get('processingState')
            print(f'build {number}: {state}', flush=True)
            if state == 'VALID':
                return build
            if state in ('FAILED', 'INVALID'):
                raise SystemExit(f'build {number} is {state}')
        else:
            print(f'build {number}: not listed yet', flush=True)
        time.sleep(30)
    raise SystemExit(f'build {number} never became VALID')


def assign(token: str, group: str, build_id: str) -> None:
    # App Store Connect can report VALID a little before the beta-group
    # relationship accepts the build. It returns a 404 during that window even
    # though the build itself is readable. Retry a few times rather than making
    # the upload step the end of the story.
    last = None
    for attempt in range(30):
        status, payload = asc_api.call(
            'POST', f'/v1/betaGroups/{group}/relationships/builds', token,
            {'data': [{'type': 'builds', 'id': build_id}]})
        if status in (200, 204):
            print(f'assigned {build_id} to group {group}', flush=True)
            return
        last = (status, payload)
        if status == 404:
            print(f'assign not ready yet ({attempt + 1}/30)', flush=True)
            time.sleep(30)
            continue
        break
    status, payload = last or (0, {})
    raise SystemExit(f'assign failed: {status} {json.dumps(payload)[:300]}')


def whats_new(token: str, build_id: str, text: str) -> None:
    """TestFlight's 'what to test'. A tester reads this before updating.

    TestFlight creates the build-localisation record as soon as it processes
    the build. A second POST therefore returns 409, which used to leave every
    new build with no tester note. Look up the existing row and PATCH it; POST
    only when there is no row yet.
    """
    status, payload = asc_api.call(
        'GET',
        f'/v1/betaBuildLocalizations?filter[build]={build_id}',
        token,
    )
    existing = None
    if status == 200:
        for item in payload.get('data', []):
            if (item.get('attributes') or {}).get('locale') == 'en-GB':
                existing = item
                break

    if existing is not None:
        body = {
            'data': {
                'type': 'betaBuildLocalizations',
                'id': existing['id'],
                'attributes': {'whatsNew': text[:4000]},
            }
        }
        status, payload = asc_api.call(
            'PATCH',
            f"/v1/betaBuildLocalizations/{existing['id']}",
            token,
            body,
        )
    else:
        body = {
            'data': {
                'type': 'betaBuildLocalizations',
                'attributes': {'locale': 'en-GB', 'whatsNew': text[:4000]},
                'relationships': {'build': {'data': {'type': 'builds', 'id': build_id}}},
            }
        }
        status, payload = asc_api.call('POST', '/v1/betaBuildLocalizations', token, body)

    if status not in (200, 201):
        print(f'whatsNew: {status} (not fatal)', flush=True)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description='Assign an uploaded build to TestFlight.')
    ap.add_argument('--app', required=True)
    ap.add_argument('--build', required=True)
    ap.add_argument('--group', required=True)
    ap.add_argument('--what', default='', help='what to test, in one line')
    ap.add_argument('--key-id', default='')
    ap.add_argument('--issuer', default='')
    ap.add_argument('--key-path', default='')
    args = ap.parse_args(argv)
    config = asc_api.load_config({'key_id': args.key_id, 'issuer': args.issuer,
                                  'key_path': args.key_path})
    token = asc_api.make_token(config)
    build = wait_for(token, args.app, args.build)
    assign(token, args.group, build['id'])
    if args.what:
        whats_new(token, build['id'], args.what)
    print(json.dumps({'ok': True, 'build': args.build, 'id': build['id']}))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
