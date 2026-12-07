#!/usr/bin/env bash
# Downloads the public-domain paintings listed in tools/paintings.json into the app bundle
# (Safar/Resources/Paintings/<story>.jpg). Runs in CI before the project is generated.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Safar/Resources/Paintings
python3 - <<'PY'
import json, subprocess, urllib.request, pathlib
for p in json.load(open("tools/paintings.json")):
    meta = json.load(urllib.request.urlopen(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{p['met']}"))
    if not meta.get("isPublicDomain"):
        print("SKIP (not public domain):", p["story"]); continue
    dst = pathlib.Path(f"Safar/Resources/Paintings/{p['story']}.jpg")
    if not dst.exists():
        urllib.request.urlretrieve(p["image"], dst)
    print("ok", p["story"], dst.stat().st_size)
PY
command -v sips >/dev/null && for f in Safar/Resources/Paintings/*.jpg; do sips -Z 1400 "$f" >/dev/null; done || true
