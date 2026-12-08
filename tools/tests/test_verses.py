import datetime
import importlib.util
import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location("post_verse", ROOT / "tools" / "post_verse.py")
pv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pv)
CATALOG = json.loads((ROOT / "Safar" / "Resources" / "catalog.json").read_text(encoding="utf-8"))


class VerseOfDay(unittest.TestCase):
    def test_persian_calendar(self):
        self.assertEqual(pv.persian_day_of_year(datetime.date(2026, 3, 21)), 1)    # Nowruz 1405
        self.assertEqual(pv.persian_day_of_year(datetime.date(2026, 12, 8)), 263)  # 17 Azar 1405
        self.assertEqual(pv.persian_day_of_year(datetime.date(2027, 3, 20)), 365)  # 29 Esfand 1405
        self.assertEqual(pv.persian_day_of_year(datetime.date(2025, 3, 20)), 366)  # 30 Esfand 1403 (leap)

    def test_year_runs_through_the_poem(self):
        self.assertEqual(pv.verse_of_day(CATALOG, datetime.date(2026, 3, 21))["first"], "به نام خداوند جان و خرد")
        self.assertEqual(pv.verse_of_day(CATALOG, datetime.date(2025, 3, 20))["id"], "v365")  # leap day

    def test_catalog_verses(self):
        verses = CATALOG["verses"]
        self.assertEqual(len(verses), 365)
        refs = [v["ref"] for v in verses]
        self.assertEqual(refs, sorted(refs), "poem order")
        self.assertEqual(len({v["first"] + v["second"] for v in verses}), 365, "no duplicates")
        stories = {s["id"] for s in CATALOG["stories"]}
        featured = [v["story"] for v in verses if v.get("featured")]
        self.assertEqual(sorted(featured), sorted(stories), "one signature verse per story")


if __name__ == "__main__":
    unittest.main()
