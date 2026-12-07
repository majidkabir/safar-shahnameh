#!/usr/bin/env python3
"""
Turn the pipeline's clips.jsonl into app episodes inside catalog.json.

  python tools/build_catalog.py --clips ~/shahname/out/clips.jsonl \
      --catalog Safar/Resources/catalog.json --audio-base https://YOUR_HOST/clips/ --out catalog.json

Clips are matched to a story by the story/characters Claude tagged, kept in class order,
and grouped into episodes of about --minutes minutes. Episode titles are placeholders
("قسمت ۱") until they are titled and reviewed.
"""
import argparse, json, re
from pathlib import Path

# Words that identify each story in Claude's free-text "story" tag (first match wins, in this order).
KEYWORDS = [
    ("rostam-sohrab", ["سهراب", "تهمینه"]),
    ("rostam-esfandiar", ["اسفندیار"]),
    ("bijan-manijeh", ["بیژن", "منیژه"]),
    ("death-rostam", ["شغاد", "مرگ رستم"]),
    ("haft-khan", ["هفت خوان", "هفت‌خوان", "هفتخوان", "هفت خان", "دیو سپید", "مازندران"]),
    ("siavash", ["سیاوش", "سودابه"]),
    ("kaykhosrow", ["کیخسرو", "فرود"]),
    ("zal-rudabeh", ["رودابه"]),
    ("zal-simorgh", ["زال", "سیمرغ"]),
    ("zahhak", ["ضحاک", "کاوه"]),
    ("fereydun", ["فریدون", "ایرج", "سلم", "تور", "منوچهر"]),
    ("jamshid", ["جمشید"]),
    ("tahmuras", ["تهمورث", "طهمورث"]),
    ("hushang", ["هوشنگ", "سده"]),
    ("kiumars", ["کیومرث", "سیامک"]),
    ("eskandar", ["اسکندر", "دارا"]),
    ("ardashir", ["اردشیر", "اردوان"]),
    ("bahram-gur", ["بهرام گور", "بهرام‌گور"]),
    ("anushirvan", ["انوشیروان", "بزرگمهر", "کسری"]),
    ("khosrow-shirin", ["خسرو پرویز", "شیرین"]),
    ("yazdgerd", ["یزدگرد", "قادسیه", "رستم فرخزاد"]),
]
FA = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")


def story_of(clip):
    text = " ".join([clip.get("story") or ""] + (clip.get("characters") or []))
    for sid, words in KEYWORDS:
        if any(w in text for w in words):
            return sid
    return None


def natural(s):
    s = s.translate(str.maketrans("۰۱۲۳۴۵۶۷۸۹", "0123456789"))
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", s)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--clips", required=True)
    ap.add_argument("--catalog", required=True)
    ap.add_argument("--audio-base", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--minutes", type=float, default=8)
    a = ap.parse_args()

    cat = json.loads(Path(a.catalog).read_text(encoding="utf-8"))
    clips = [json.loads(l) for l in Path(a.clips).read_text(encoding="utf-8").splitlines() if l.strip()]
    clips.sort(key=lambda c: (natural(c["source"]), c["start"]))

    per_story, unmatched = {}, 0
    for c in clips:
        sid = story_of(c)
        if sid is None:
            unmatched += 1
            continue
        per_story.setdefault(sid, []).append(c)

    limit = a.minutes * 60
    for story in cat["stories"]:
        groups, cur, total = [], [], 0.0
        for c in per_story.get(story["id"], []):
            if cur and total + c["duration"] > limit:
                groups.append(cur); cur, total = [], 0.0
            cur.append(c); total += c["duration"]
        if cur:
            groups.append(cur)
        story["episodes"] = [{
            "id": f'{story["id"]}.{n + 1}',
            "title": "قسمت " + str(n + 1).translate(FA),
            "clips": [{"file": Path(c["clip"]).name, "duration": c["duration"],
                       "question": c.get("intro_question")} for c in g],
        } for n, g in enumerate(groups)]

    cat["audioBase"] = a.audio_base
    cat["version"] = cat.get("version", 1) + 1
    Path(a.out).write_text(json.dumps(cat, ensure_ascii=False, indent=1), encoding="utf-8")
    for s in cat["stories"]:
        mins = sum(c["duration"] for e in s["episodes"] for c in e["clips"]) / 60
        print(f'{s["title"]:<28} {len(s["episodes"]):>3} episodes {mins:6.0f} min')
    print(f"{unmatched} clips not matched to a story")


if __name__ == "__main__":
    main()
