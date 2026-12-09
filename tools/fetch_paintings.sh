#!/usr/bin/env bash
# Downloads the public-domain paintings listed in tools/paintings.json into the app bundle:
#   Safar/Resources/Paintings/<story>.jpg        the whole folio, with its margins and text panels
#   Safar/Resources/Paintings/<story>-scene.jpg  the painted scene alone, cut from the museum's
#       full-size photograph. "scene" in paintings.json is its place on the folio: x0, y0, x1, y1 (0–1).
# Runs in CI before the project is generated. STRICT=1 (release builds) fails if a painting is missing.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Safar/Resources/Paintings
python3 -m venv /tmp/paintings-venv
/tmp/paintings-venv/bin/pip install --quiet pillow
/tmp/paintings-venv/bin/python - <<'PY'
import json, os, pathlib, sys, time, urllib.request
from PIL import Image
Image.MAX_IMAGE_PIXELS = None


def fetch(url, tries=4):
    for n in range(tries):
        try:
            return urllib.request.urlopen(url, timeout=90).read()
        except Exception:
            if n == tries - 1:
                raise
            time.sleep(4 * (n + 1))   # the museum's server refuses bursts; wait and try again


def save(data_path, im, side):
    im = im.convert("RGB")
    im.thumbnail((side, side), Image.LANCZOS)
    im.save(data_path, "JPEG", quality=86, optimize=True)


missing = []
for p in json.load(open("tools/paintings.json")):
    folio = pathlib.Path(f"Safar/Resources/Paintings/{p['story']}.jpg")
    scene = pathlib.Path(f"Safar/Resources/Paintings/{p['story']}-scene.jpg")
    try:
        meta = json.loads(fetch(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{p['met']}"))
        if not meta.get("isPublicDomain"):
            print("SKIP (not public domain):", p["story"])
            continue
        if not folio.exists() or ("scene" in p and not scene.exists()):
            big = pathlib.Path("/tmp") / f"{p['story']}-original.jpg"
            big.write_bytes(fetch(meta.get("primaryImage") or p["image"]))
            im = Image.open(big)
            save(folio, im, 1400)
            if "scene" in p:
                x0, y0, x1, y1 = p["scene"]
                save(scene, im.crop((round(x0 * im.width), round(y0 * im.height),
                                     round(x1 * im.width), round(y1 * im.height))), 1400)
            big.unlink()
        print("ok", p["story"], folio.stat().st_size, scene.stat().st_size if scene.exists() else "-")
    except Exception as ex:  # The Met down: a test build goes on without that painting (the app shows an emblem)
        missing.append(p["story"])
        print("WARN", p["story"], ex)
if missing and os.environ.get("STRICT") == "1":
    sys.exit(f"paintings missing: {missing}")
PY
