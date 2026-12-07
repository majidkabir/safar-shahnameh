#!/usr/bin/env python3
"""
Turn the pipeline's clips.jsonl into app episodes inside catalog.json.

  python tools/build_catalog.py --clips ~/shahname/out/clips.jsonl \
      --catalog Safar/Resources/catalog.json --audio-base https://YOUR_HOST/ --out catalog.json \
      --episode-audio ~/site/episodes --rss ~/site/feed.xml --site https://YOUR_HOST --email you@example.com
  (audio-base is the site root: the catalog refers to clips/… and episodes/… under it)

Clips are matched to a story by the story/characters Claude tagged, kept in class order,
and grouped into episodes of about --minutes minutes. Asides go to their own shelf.

Optional:
  --title              Claude writes a Persian title + one-line English summary per episode
                       (needs ANTHROPIC_API_KEY); she approves them on the review page.
  --episode-audio DIR  also joins each episode's clips into one .m4a (for the podcast feed)
  --rss FILE --site URL  writes a podcast feed with episodes 1–2 of every story and all asides
"""
import argparse, json, os, re, subprocess
from email.utils import formatdate
from pathlib import Path
from xml.sax.saxutils import escape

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


IDS = {sid for sid, _ in KEYWORDS}


def has_word(text, word):
    """Whole-word match: «تور» must not match «توران», nor «سده» match «سده‌ها»."""
    return re.search(r"(?<![\w\u200c])" + re.escape(word) + r"(?![\w\u200c])", text) is not None


def story_of(clip):
    if clip.get("story_id") in IDS:  # chosen by Claude from the fixed list
        return clip["story_id"]
    text = " ".join([clip.get("story") or ""] + (clip.get("characters") or []))
    for sid, words in KEYWORDS:
        if any(has_word(text, w) for w in words):
            return sid
    return None


def natural(s):
    s = s.translate(str.maketrans("۰۱۲۳۴۵۶۷۸۹", "0123456789"))
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", s)]


def stories_in(names, own):
    found = []
    for n in names:
        sid = story_of({"story": n})
        if sid and sid != own and sid not in found:
            found.append(sid)
    return found


def clip_entry(c, own):
    return {"file": "clips/" + Path(c["clip"]).name, "duration": c["duration"],
            "question": c.get("intro_question"), "refs": stories_in(c.get("refs") or [], own),
            "text": c.get("text"),  # automatic transcript, shown with an "automatic" label
            "characters": c.get("characters") or [], "hasVerse": bool(c.get("has_verse"))}


def title_episodes(cat, texts):
    import anthropic
    client = anthropic.Anthropic()
    for story in cat["stories"]:
        for ep in story["episodes"]:
            body = texts.get(ep["id"], "")[:6000]
            if not body:
                continue
            msg = client.messages.create(
                model=os.environ.get("CLAUDE_MODEL", "claude-sonnet-5-5"), max_tokens=300,
                messages=[{"role": "user", "content":
                    "This is a teacher's spoken analysis of the Shahnameh story «" + story["title"] + "».\n"
                    "Reply with JSON only: {\"title\": short Persian episode title (max 6 words, no quotes), "
                    "\"en\": one-sentence English summary for second-generation listeners}.\n\n" + body}])
            txt = "".join(b.text for b in msg.content if b.type == "text")
            try:
                d = json.loads(txt[txt.find("{"): txt.rfind("}") + 1])
                ep["title"], ep["summaryEn"] = d["title"], d["en"]
            except Exception:
                pass


def join_audio(ep, clips_dir, out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    dst = out_dir / f'{ep["id"]}.m4a'
    if dst.exists():
        return dst
    lst = out_dir / f'{ep["id"]}.txt'
    lst.write_text("".join(f"file '{(clips_dir / Path(c['file']).name).resolve()}'\n" for c in ep["clips"]))
    # Re-encode (not -c copy): copying keeps each clip's AAC priming padding, which is an audible gap.
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", str(lst),
                    "-ac", "1", "-ar", "24000", "-c:a", "aac", "-b:a", "40k", str(dst)], check=True)
    lst.unlink()
    return dst


def write_rss(cat, path, site, audio_dir, author="سفر شاهنامه", email="", artwork=None):
    items = []
    picks = [(s, e) for s in cat["stories"] for e in s["episodes"][:3]] + [(None, e) for e in cat.get("asides", [])]
    for n, (story, ep) in enumerate(picks):
        f = audio_dir / f'{ep["id"]}.m4a'
        if not f.exists():
            continue
        title = (story["title"] + " · " if story else "حاشیه · ") + ep["title"]
        desc = (story["summary"] if story else "") + ("\n\n" + ep["summaryEn"] if ep.get("summaryEn") else "")
        desc += "\n\nادامهٔ داستان در اپ «سفر شاهنامه»."
        items.append(f"""<item><title>{escape(title)}</title><description>{escape(desc)}</description>
<guid isPermaLink="false">{ep["id"]}</guid><pubDate>{formatdate(f.stat().st_mtime - (len(picks) - n) * 60)}</pubDate>
<enclosure url="{escape(site.rstrip('/') + '/episodes/' + f.name)}" length="{f.stat().st_size}" type="audio/x-m4a"/>
<itunes:duration>{int(sum(c['duration'] for c in ep['clips']))}</itunes:duration></item>""")
    path.write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd"><channel>
<title>سفر شاهنامه</title><link>{escape(site)}</link><language>fa</language>
<itunes:author>{escape(author)}</itunes:author>
<itunes:owner><itunes:name>{escape(author)}</itunes:name><itunes:email>{escape(email)}</itunes:email></itunes:owner>
<itunes:image href="{escape(artwork or site.rstrip('/') + '/artwork.jpg')}"/>
<itunes:type>serial</itunes:type>
<description>شاهنامه، داستان به داستان، با صدای یک آموزگار.</description>
<itunes:category text="Arts"><itunes:category text="Books"/></itunes:category><itunes:explicit>false</itunes:explicit>
{chr(10).join(items)}
</channel></rss>
""", encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--clips", required=True)
    ap.add_argument("--catalog", required=True)
    ap.add_argument("--audio-base", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--minutes", type=float, default=12, help="hard maximum episode length")
    ap.add_argument("--min-minutes", type=float, default=5, help="after this, end the episode at the next new topic")
    ap.add_argument("--approved", default=None,
                    help="JSON list of story ids she has cleared; only these are published (required for public sites)")
    ap.add_argument("--review-dir", default=None, help="where review lists go (never inside the public site)")
    ap.add_argument("--title", action="store_true")
    ap.add_argument("--clips-dir", default=None, help="folder with the clip files (for --episode-audio)")
    ap.add_argument("--episode-audio", default=None)
    ap.add_argument("--rss", default=None)
    ap.add_argument("--site", default=None)
    ap.add_argument("--author", default="سفر شاهنامه", help="credited name (her chosen name)")
    ap.add_argument("--email", default="", help="podcast owner email (required by Apple Podcasts)")
    a = ap.parse_args()

    cat = json.loads(Path(a.catalog).read_text(encoding="utf-8"))
    clips = [json.loads(l) for l in Path(a.clips).read_text(encoding="utf-8").splitlines() if l.strip()]
    clips.sort(key=lambda c: (natural(c["source"]), c["start"]))

    per_story, unmatched, asides = {}, [], []
    for c in clips:
        if c.get("kind") == "aside":
            asides.append(c)
            continue
        sid = story_of(c)
        if sid is None:
            unmatched.append(c)
            continue
        per_story.setdefault(sid, []).append(c)

    approved = set(json.loads(Path(a.approved).read_text())) if a.approved else None
    if approved is None:
        print("! no --approved list: building a PRIVATE preview catalog with every story")
    limit = a.minutes * 60
    soft = a.min_minutes * 60  # episodes end at a topic change between 5 and 12 minutes
    texts = {}
    for story in cat["stories"]:
        if approved is not None and story["id"] not in approved:
            story["episodes"] = []  # not cleared by her yet: shown as «به‌زودی»
            continue
        groups, cur, total = [], [], 0.0
        for c in per_story.get(story["id"], []):
            if cur and (total + c["duration"] > limit or (total >= soft and c.get("topic_start"))):
                groups.append(cur); cur, total = [], 0.0
            cur.append(c); total += c["duration"]
        if cur:
            groups.append(cur)
        story["episodes"] = [{
            "id": f'{story["id"]}.{n + 1}',
            "title": "قسمت " + str(n + 1).translate(FA),
            "clips": [clip_entry(c, story["id"]) for c in g],
        } for n, g in enumerate(groups)]
        for n, g in enumerate(groups):
            texts[f'{story["id"]}.{n + 1}'] = " ".join(c.get("text", "") for c in g)

    cat["asides"] = [{"id": f"aside.{n + 1}", "title": "حاشیه " + str(n + 1).translate(FA),
                      "clips": [clip_entry(c, None)]} for n, c in enumerate(asides)]
    if a.title:
        title_episodes(cat, texts)
    if a.episode_audio:
        clips_dir = Path(a.clips_dir or Path(a.clips).parent / "clips")
        for ep in [e for s in cat["stories"] for e in s["episodes"]] + cat["asides"]:
            join_audio(ep, clips_dir, Path(a.episode_audio))
            ep["file"] = f'episodes/{ep["id"]}.m4a'  # the app plays one gapless file; clips give card timings
        if a.rss and a.site:
            write_rss(cat, Path(a.rss), a.site, Path(a.episode_audio), a.author, a.email)

    cat["audioBase"] = a.audio_base
    cat["version"] = cat.get("version", 1) + 1
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    Path(a.out).write_text(json.dumps(cat, ensure_ascii=False, indent=1), encoding="utf-8")
    # Exactly the audio files this catalog references: the only files that may be copied to the site.
    files = sorted({c["file"] for s in cat["stories"] for e in s["episodes"] for c in e["clips"]}
                   | {e["file"] for s in cat["stories"] for e in s["episodes"] if e.get("file")}
                   | {c["file"] for e in cat["asides"] for c in e["clips"]}
                   | {e["file"] for e in cat["asides"] if e.get("file")})
    Path(a.out).with_name("published_files.txt").write_text("\n".join(files) + "\n", encoding="utf-8")
    for s in cat["stories"]:
        mins = sum(c["duration"] for e in s["episodes"] for c in e["clips"]) / 60
        print(f'{s["title"]:<28} {len(s["episodes"]):>3} episodes {mins:6.0f} min')
    review = Path(a.review_dir or Path(a.clips).parent) / "unmatched_clips.tsv"
    review.write_text("clip\tstory_tag\tcharacters\tseconds\n" + "".join(
        f'{c["clip"]}\t{c.get("story", "")}\t{"، ".join(c.get("characters") or [])}\t{c["duration"]}\n'
        for c in unmatched), encoding="utf-8")
    print(f"{len(asides)} asides, {len(unmatched)} clips not matched to a story (listed in {review})")


if __name__ == "__main__":
    main()
