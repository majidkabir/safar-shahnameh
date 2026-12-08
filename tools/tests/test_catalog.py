"""Catalog integrity: every hero is in a story, every link points somewhere real."""
import json, pathlib, unittest

CATALOG = json.loads((pathlib.Path(__file__).parents[2] / "Safar/Resources/catalog.json").read_text())


class CatalogTests(unittest.TestCase):
    def test_ids_unique(self):
        for key in ("stories", "heroes", "verses"):
            ids = [x["id"] for x in CATALOG[key]]
            self.assertEqual(len(ids), len(set(ids)), key)

    def test_links_resolve(self):
        heroes = {h["id"] for h in CATALOG["heroes"]}
        stories = {s["id"] for s in CATALOG["stories"]}
        for h in CATALOG["heroes"]:
            for r in h["relations"]:
                self.assertIn(r["id"], heroes, f'{h["id"]} → {r["id"]}')
                self.assertNotEqual(r["id"], h["id"])
        for s in CATALOG["stories"]:
            for c in s["characters"]:
                self.assertIn(c, heroes, f'{s["id"]} → {c}')
        for e in CATALOG["eras"]:
            for sid in e["stories"]:
                self.assertIn(sid, stories)

    def test_every_hero_in_a_story(self):
        used = {c for s in CATALOG["stories"] for c in s["characters"]}
        self.assertEqual([h["id"] for h in CATALOG["heroes"] if h["id"] not in used], [])

    def test_every_story_has_people_and_summary(self):
        for s in CATALOG["stories"]:
            self.assertTrue(s["characters"], s["id"])
            self.assertGreater(len(s["summary"]), 60, s["id"])

    def test_episodes_have_audio(self):
        self.assertTrue(CATALOG["audioBase"].startswith("https://"))
        eps = [e for s in CATALOG["stories"] for e in s["episodes"]] + CATALOG.get("asides", [])
        for e in eps:
            self.assertTrue(e.get("file") and "/" not in e["file"], e["id"])
            self.assertGreater(sum(c["duration"] for c in e["clips"]), 10, e["id"])

    def test_verses_follow_the_lesson(self):
        eps = [e for s in CATALOG["stories"] for e in s["episodes"]]
        total = 0
        for e in eps:
            length = sum(c["duration"] for c in e["clips"])
            times = [v["t"] for v in e["verses"]]
            self.assertEqual(times, sorted(times), e["id"])
            self.assertTrue(all(0 <= t < length for t in times), e["id"])
            self.assertEqual(len({v["ref"] for v in e["verses"]}), len(e["verses"]), e["id"])
            total += len(times)
        self.assertGreater(total, 900)

    def test_nothing_from_the_pipeline_leaks(self):
        for s in CATALOG["stories"]:
            for e in s["episodes"]:
                self.assertGreater(sum(c["duration"] for c in e["clips"]), 100, e["id"])
                for c in e["clips"]:
                    self.assertNotIn("text", c)
                    self.assertFalse(c.get("question") and "NONE" in c["question"], e["id"])
        for a in CATALOG["asides"]:
            self.assertNotRegex(a["title"], r"^حاشیه")


if __name__ == "__main__":
    unittest.main()
