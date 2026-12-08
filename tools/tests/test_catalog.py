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


if __name__ == "__main__":
    unittest.main()
