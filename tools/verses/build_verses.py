#!/usr/bin/env python3
"""Builds the 365 verses of «بیت روز» straight from the Ganjoor text of the Shahnameh.

Every verse is a couplet number in Ganjoor's text (Moscow edition, as scraped in
github.com/amnghd/Persian_poems_corpus, original/ferdousi.txt), so none can be misquoted or
misattributed: the words are copied from the source, never typed by hand.

The verses run in the poem's own order, one per day of the Persian year: Farvardin 1 opens with
«به نام خداوند جان و خرد», Esfand ends with the fall of the Sasanians.

    python3 tools/verses/build_verses.py /path/to/ferdousi.txt
"""
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
CATALOG = HERE.parent.parent / "Safar" / "Resources" / "catalog.json"

# Couplet ranges (0-based, inclusive) of the app's stories in the Ganjoor text. A verse links to the
# narrowest story range it falls in; verses outside every story (the prologue, Manuchehr, Kavus,
# Goshtasp, the later Sasanians...) are general and link to none.
STORIES = {
    "kiumars": (233, 296), "hushang": (297, 334), "tahmuras": (335, 380), "jamshid": (381, 454),
    "zahhak": (455, 1042), "fereydun": (1043, 1900), "zal-simorgh": (1900, 2234),
    "zal-rudabeh": (2235, 3400), "haft-khan": (4740, 5110), "rostam-sohrab": (6127, 7184),
    "siavash": (7185, 9369), "kaykhosrow": (9370, 22600), "bijan-manijeh": (15701, 16950),
    "rostam-esfandiar": (25905, 27589), "death-rostam": (27590, 27960), "eskandar": (28540, 30700),
    "ardashir": (31070, 31900), "bahram-gur": (33540, 35800), "anushirvan": (37300, 41900),
    "khosrow-shirin": (42250, 48700), "yazdgerd": (48744, 49580),
}

# The verse a story page shows: the line people know that story by.
FEATURED = {
    "kiumars": 296, "hushang": 317, "tahmuras": 376, "jamshid": 441, "zahhak": 776, "fereydun": 1355,
    "zal-simorgh": 2068, "zal-rudabeh": 2745, "haft-khan": 4849, "rostam-sohrab": 6130, "siavash": 7698,
    "kaykhosrow": 10264, "bijan-manijeh": 15702, "rostam-esfandiar": 27203, "death-rostam": 27863,
    "eskandar": 29506, "ardashir": 31387, "bahram-gur": 33617, "anushirvan": 38777, "khosrow-shirin": 43677,
    "yazdgerd": 48762,
}


# Modern spelling only: the words stay Ganjoor's. The scrape joins «به» to its noun (بخاک), drops a madda
# (براید) and spaces suffixes (گفته اند); readers and the class expect today's spelling.
_PREP = ("تو باغ کژی خاک خشم جایی نزد بد مهر بستر جنگ ننگ کشتن دشمن قیر نزدیک دلش کردار راه زور گیتی ما رنج "
         "کین گنج فرجام کس دانش بربط نام").split()
SPELLING = [(rf"(?<!\S)ب({w})(?!\S)", r"به \1") for w in _PREP] + [
    ("به بد ناپدید", "ببد ناپدید"),  # «ببد» here is the verb «became», not «به بد»
    (r"(?<!\S)بهر (جای|گوشه)", r"به هر \1"),
    ("براید", "برآید"), ("دریغ ست", "دریغ است"), ("ازگلستان", "از گلستان"), ("ترازین", "ترا زین"),
    ("روانرا", "روان را"), ("سربردمید", "سر بردمید"), ("پرلاله", "پر لاله"), ("گلزاربرخاست", "گلزار برخاست"),
    ("ودانا", "و دانا"), ("وجان", "و جان"), ("پرسبزه وچارپای", "پر سبزه و چارپای"), ("بسیارکرد", "بسیار کرد"),
    ("ازتوایران", "از تو ایران"), ("پیداشد", "پیدا شد"), ("فرخورشید", "فر خورشید"), ("به پیچید", "بپیچید"),
    ("چودانی", "چو دانی"), ("برکسی", "بر کسی"), ("برکس", "بر کس"), ("برخرد", "بر خرد"), ("جزو نیستمان", "جز او نیستمان"),
    ("مراو را", "مر او را"), ("سرکشید", "سر کشید"), ("برگذر", "بر گذر"), ("بادانش", "با دانش"), ("بابخت", "با بخت"),
    ("گهٔ نام", "گه نام"), ("مرگ راایم", "مرگ راییم"),
    # «گفته اند» → «گفته‌اند»; only after a word of 3+ letters ending in «ه», so the vocative «که ای» stays.
    (r"(?<=\S\Sه) (اند|ایم|ام|ای)(?!\S)", "\u200c\\1"),
]


def spell(text):
    import re
    for pattern, repl in SPELLING:
        text = re.sub(pattern, repl, text)
    return text


def couplets(path):
    lines = [l.strip() for l in open(path, encoding="utf-8")]
    start = next(i for i, l in enumerate(lines) if l.startswith("number of beyts")) + 1
    body = lines[start:]
    return [(body[i], body[i + 1]) for i in range(0, len(body) - 1, 2)]


def story_of(i):
    hits = [k for k, (lo, hi) in STORIES.items() if lo <= i <= hi]
    return min(hits, key=lambda k: STORIES[k][1] - STORIES[k][0]) if hits else None


def main():
    beyts = couplets(sys.argv[1])
    selected = json.load(open(HERE / "selected_beyts.json"))
    assert len(selected) == 365 and selected == sorted(selected), "365 couplets in poem order"
    missing = {k: i for k, i in FEATURED.items() if i not in selected or story_of(i) != k}
    assert not missing, f"featured verses must be selected and inside their story: {missing}"
    catalog = json.load(open(CATALOG, encoding="utf-8"))
    known = {s["id"] for s in catalog["stories"]}
    verses = []
    for n, i in enumerate(selected, 1):
        first, second = (spell(m) for m in beyts[i])
        story = story_of(i)
        verse = {"id": f"v{n:03d}", "first": first, "second": second,
                 "story": story if story in known else None, "ref": i + 1}
        if FEATURED.get(story) == i:
            verse["featured"] = True
        verses.append(verse)
    catalog["verses"] = verses
    json.dump(catalog, open(CATALOG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{len(verses)} verses, {sum(1 for v in verses if v['story'])} linked to a story")


if __name__ == "__main__":
    main()
