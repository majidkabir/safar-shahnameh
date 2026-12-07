#!/usr/bin/env bash
# Downloads the public-domain paintings listed in tools/paintings.json into the app bundle
# (Safar/Resources/Paintings/<story>.jpg). Runs in CI before the project is generated.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Safar/Resources/Paintings
python3 - <<'PY'
import json, subprocess, urllib.request, pathlib
for p in json.load(open("tools/paintings.json")):
    dst = pathlib.Path(f"Safar/Resources/Paintings/{p['story']}.jpg")
    try:
        meta = json.load(urllib.request.urlopen(
            f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{p['met']}", timeout=20))
        if not meta.get("isPublicDomain"):
            print("SKIP (not public domain):", p["story"]); continue
        if not dst.exists():
            urllib.request.urlretrieve(p["image"], dst)
        print("ok", p["story"], dst.stat().st_size)
    except Exception as ex:  # The Met down: build without that painting (the app shows a medallion)
        print("WARN", p["story"], ex)
PY
command -v sips >/dev/null && for f in Safar/Resources/Paintings/*.jpg; do sips -Z 1400 "$f" >/dev/null; done || true
