"""Merge the pipeline's episodes into the app catalog: right story, poem order, and the verses she reads.

She reads couplets aloud and then explains them, so the automatic transcript is matched against the
Ganjoor text (rare word trigrams). That gives two things:
  * where the episode sits in the poem (densest run of matches) -> story order;
  * which couplets she reads and roughly when (position of the match inside the clip's transcript)
    -> `verses`, the correct text the player shows while she speaks.
The rough transcript itself is not shipped: it is only the key for finding the real verses.
tools/episodes/overrides.json holds the manual corrections (see its _doc).

  python3 tools/episodes/merge_episodes.py PIPELINE_CATALOG.json CORPUS_ferdousi.txt
"""
import collections, json, pathlib, re, statistics, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/verses"))
from build_verses import couplets, spell  # noqa: E402

# Audio lives on the repo's `audio` branch, one flat file per episode (named by the pipeline's episode id).
AUDIO_BASE = "https://raw.githubusercontent.com/majidkabir/safar-shahnameh/audio/"
# Pipeline titles are good; these fix a misspelt name and write the ezafe on «ه» the way the app does («نقشهٔ»).
TITLE_FIXES = [("فریگیس", "فرنگیس"), ("ه‌ی ", "هٔ "), ("‌ی‌", "‌ی"), ("  ", " ")]
LEAD = 4.0      # show a verse this many seconds before the estimate: early reads better than late
NEAR = 600      # couplets around the episode's position that count as "this passage"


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


def matches(text, idx):
    """couplet index -> (number of distinct rare trigrams heard, word position of the first one)."""
    w, seen = norm(text), {}
    for k in range(len(w) - 2):
        g = " ".join(w[k:k + 3])
        s = idx.get(g)
        if s and len(s) <= 3:
            for i in s:
                grams, first = seen.setdefault(i, (set(), k))
                grams.add(g)
    return {i: (len(g), first) for i, (g, first) in seen.items()}, max(len(w), 1)


def position(found):
    found = sorted(found)
    if not found:
        return None
    # densest window of 200 couplets: stray quotations from elsewhere in the poem don't move it
    best = max(range(len(found)), key=lambda j: sum(1 for x in found if found[j] <= x <= found[j] + 200))
    return int(statistics.median([x for x in found if found[best] <= x <= found[best] + 200]))


def loose(words, lo, hi, beyts, skip):
    """Second pass inside the passage already found: a couplet counts as read when most of its
    content words turn up close together in the transcript, even if no rare trigram survived."""
    where = collections.defaultdict(list)
    for k, w in enumerate(words):
        where[w].append(k)
    found = {}
    for i in range(max(lo, 0), min(hi, len(beyts) - 1) + 1):
        if i in skip:
            continue
        content = {w for m in beyts[i] for w in norm(m) if len(w) >= 3}
        span = len(norm(beyts[i][0])) + len(norm(beyts[i][1])) + 6
        marks = sorted((k, w) for w in content for k in where.get(w, []))
        best, at, j = 0, 0, 0
        for a in range(len(marks)):
            while marks[a][0] - marks[j][0] > span:
                j += 1
            n = len({w for _, w in marks[j:a + 1]})
            if n > best:
                best, at = n, marks[j][0]
        if best >= max(5, 0.65 * len(content)):
            found[i] = at
    return found


def read_verses(episode, idx, beyts, pos):
    """The couplets read in this episode with an estimated time, in the order she reads them."""
    out, start, seen = [], 0.0, set()
    for clip in episode["clips"]:
        hits, words = matches(clip.get("text") or "", idx)
        here = {}
        for i, (n, first) in hits.items():
            near = pos is not None and abs(i - pos) <= NEAR
            if n >= (3 if near else 5):
                here[i] = first
        local = [i for i in here if pos is not None and abs(i - pos) <= NEAR]
        if local:
            here.update(loose(norm(clip.get("text") or ""), min(local) - 12, max(local) + 12, beyts, here))
        for i, first in here.items():
            if i in seen:
                continue
            seen.add(i)
            t = max(0.0, start + clip["duration"] * first / words - LEAD)
            out.append({"t": round(t, 1), "first": spell(beyts[i][0]), "second": spell(beyts[i][1]), "ref": i + 1})
        start += clip["duration"]
    out.sort(key=lambda v: v["t"])
    return out


def main(pipeline_path, corpus_path):
    pipe = json.loads(pathlib.Path(pipeline_path).read_text())
    ov = json.loads((ROOT / "tools/episodes/overrides.json").read_text())
    beyts = couplets(corpus_path)
    idx = index(beyts)
    app_path = ROOT / "Safar/Resources/catalog.json"
    app = json.loads(app_path.read_text())
    stories = {s["id"]: s for s in app["stories"]}

    episodes = {e["id"]: (s["id"], e) for s in pipe["stories"] for e in s.get("episodes", [])}
    for group in ov.get("join", []):            # several pipeline episodes played as one
        head = episodes[group[0]][1]
        for other in group[1:]:
            head["clips"] += episodes.pop(other)[1]["clips"]
        head["file"] = f"{group[0]}.joined.m4a"

    filed = collections.defaultdict(list)
    for pid, (sid, e) in episodes.items():
        text = " ".join(c.get("text") or "" for c in e["clips"])
        heard = [i for i, (n, _) in matches(text, idx)[0].items() if n >= 3]
        pos = ov["pos"].get(pid) or position(heard)
        if pos is None:
            sys.exit(f"cannot place {pid}: add it to overrides.json pos")
        e["file"] = e["file"].rsplit("/", 1)[-1]
        e["title"] = ov.get("title", {}).get(pid, e["title"])
        for a, b in TITLE_FIXES:
            e["title"] = e["title"].replace(a, b)
        e["verses"] = read_verses(e, idx, beyts, pos)
        for c in e["clips"]:                    # the rough transcript and the pipeline's notes stay out of the app
            q = c.get("question")
            c["question"] = q if q and re.match(r"^[؀-ۿ]", q.strip()) else None
            for k in ("text", "characters", "hasVerse"):
                c.pop(k, None)
        filed[ov["move"].get(pid, sid)].append((pos, e))

    for sid, s in stories.items():
        s["episodes"] = [e for _, e in sorted(filed.get(sid, []), key=lambda t: t[0])]
        for n, e in enumerate(s["episodes"], 1):
            e["id"] = f"{sid}.{n}"

    keep = ov.get("asides", {})
    app["asides"] = []
    for a in pipe.get("asides", []):
        if a["id"] in keep:
            a = {"id": a["id"], "title": keep[a["id"]], "file": a["file"].rsplit("/", 1)[-1],
                 "clips": [{"file": c["file"], "duration": c["duration"], "question": None} for c in a["clips"]]}
            app["asides"].append(a)
    app["audioBase"] = AUDIO_BASE
    for k in ("narrator", "narratorTitle"):
        if pipe.get(k):
            app[k] = pipe[k]
    app_path.write_text(json.dumps(app, ensure_ascii=False, indent=1))
    for sid, s in stories.items():
        if s["episodes"]:
            mins = sum(c["duration"] for e in s["episodes"] for c in e["clips"]) / 60
            print(f"{sid:<18}{len(s['episodes']):>3} episodes {mins:6.0f} min {sum(len(e['verses']) for e in s['episodes']):>5} verses")


if __name__ == "__main__":
    main(*sys.argv[1:3])
