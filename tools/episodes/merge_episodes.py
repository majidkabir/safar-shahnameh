"""Merge the pipeline's episodes into the app catalog, filed under the right story and in poem order.

Each episode is placed where its verses sit in the Shahnameh: she reads couplets aloud, so the
transcript is matched against the Ganjoor text (rare word trigrams) and the densest run of matches
gives its position. tools/episodes/overrides.json corrects the few the matcher cannot place.

  python3 tools/episodes/merge_episodes.py PIPELINE_CATALOG.json CORPUS_ferdousi.txt
"""
import collections, json, pathlib, re, statistics, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
# Audio lives on the repo's `audio` branch, one flat file per episode (named by the pipeline's episode id).
AUDIO_BASE = "https://raw.githubusercontent.com/majidkabir/safar-shahnameh/audio/"
sys.path.insert(0, str(ROOT / "tools/verses"))
from build_verses import couplets  # noqa: E402

# Pipeline titles are good; these fix a misspelt name and write the ezafe on «ه» the way the app does («نقشهٔ»).
TITLE_FIXES = [("فریگیس", "فرنگیس"), ("ه‌ی ", "هٔ "), ("‌ی‌", "‌ی"), ("  ", " ")]


def norm(s):
    s = re.sub("[ً-ٰٟـ]", "", s).replace("ي", "ی").replace("ك", "ک").replace("‌", " ")
    return re.sub(r"[^\w\s]", " ", s).split()


def index(beyts):
    idx = collections.defaultdict(set)
    for i, (a, b) in enumerate(beyts):
        for m in (a, b):
            w = norm(m)
            for k in range(len(w) - 2):
                idx[" ".join(w[k:k + 3])].add(i)
    return idx


def position(text, idx):
    w, hits = norm(text), collections.Counter()
    for k in range(len(w) - 2):
        s = idx.get(" ".join(w[k:k + 3]))
        if s and len(s) <= 3:
            hits.update(s)
    found = sorted(i for i, n in hits.items() if n >= 3)
    if not found:
        return None
    # densest window of 200 couplets: stray quotations from elsewhere in the poem don't move it
    best = max(((j, sum(1 for x in found if found[j] <= x <= found[j] + 200)) for j in range(len(found))),
               key=lambda t: t[1])[0]
    return int(statistics.median([x for x in found if found[best] <= x <= found[best] + 200]))


def main(pipeline_path, corpus_path):
    pipe = json.loads(pathlib.Path(pipeline_path).read_text())
    ov = json.loads((ROOT / "tools/episodes/overrides.json").read_text())
    idx = index(couplets(corpus_path))
    app_path = ROOT / "Safar/Resources/catalog.json"
    app = json.loads(app_path.read_text())
    stories = {s["id"]: s for s in app["stories"]}
    filed = collections.defaultdict(list)
    for s in pipe["stories"]:
        for e in s.get("episodes", []):
            e["file"] = e["file"].rsplit("/", 1)[-1]
            pos = ov["pos"].get(e["id"]) or position(" ".join(c.get("text") or "" for c in e["clips"]), idx)
            if pos is None:
                sys.exit(f"cannot place {e['id']}: add it to overrides.json pos")
            filed[ov["move"].get(e["id"], s["id"])].append((pos, e))
    for sid, s in stories.items():
        eps = [e for _, e in sorted(filed.get(sid, []), key=lambda t: t[0])]
        for n, e in enumerate(eps, 1):
            e["id"] = f"{sid}.{n}"
            for a, b in TITLE_FIXES:
                e["title"] = e["title"].replace(a, b)
        s["episodes"] = eps
    app["asides"] = pipe.get("asides", [])
    for a in app["asides"]:
        a["file"] = a["file"].rsplit("/", 1)[-1]
    app["audioBase"] = AUDIO_BASE
    for k in ("narrator", "narratorTitle"):
        if pipe.get(k):
            app[k] = pipe[k]
    app_path.write_text(json.dumps(app, ensure_ascii=False, indent=1))
    for sid, s in stories.items():
        if s["episodes"]:
            print(f"{sid:<18}{len(s['episodes']):>3} episodes {sum(c['duration'] for e in s['episodes'] for c in e['clips']) / 60:6.0f} min")


if __name__ == "__main__":
    main(*sys.argv[1:3])
