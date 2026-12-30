import json, pathlib, sys, unittest
here = pathlib.Path(__file__).parent
sys.path.insert(0, str(here.parent / "scripts"))
import clean_logo, job
OK = dict(template="planet", material="rock", color="#ff4f00", back="#10121a", amount=50, aspect="16:9", quality="final", callback="https://a.example/api/waveflow/films3d-run/f3d_1")

class Job(unittest.TestCase):
    def test_parts_cover_every_frame_once(self):
        p = job.read(json.dumps(OK))["parts"]
        self.assertEqual([f for _, a, b in p for f in range(a, b)], list(range(120)))
    def test_refuses_what_is_not_on_the_lists(self):
        for bad in (dict(template="x"), dict(material="gold"), dict(color="red;ls"), dict(amount=101), dict(amount="5"), dict(aspect="4:3"), dict(callback="http://a.example/x"), dict(callback="https://a.example/$(ls)")):
            with self.assertRaises(SystemExit, msg=bad): job.read(json.dumps({**OK, **bad}))

class Logo(unittest.TestCase):
    def test_messy_svg_becomes_plain_paths(self):
        s = clean_logo.clean((here / "messy.svg").read_text())
        self.assertEqual(s.count("<path"), 3)
        for gone in ("c2pa", "<style", "<use", "transform", "stroke"): self.assertNotIn(gone, s)
    def test_background_goes_and_the_mark_stays(self):
        s = clean_logo.clean('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><rect width="10" height="10" fill="#fff"/><circle cx="5" cy="5" r="3"/></svg>')
        self.assertEqual(s.count("<path"), 1)
        self.assertIn('viewBox="0 0 10 10"', s)
    def test_says_why_a_logo_does_not_work(self):
        for bad in ('<svg xmlns="http://www.w3.org/2000/svg"><text>Hi</text></svg>', "not svg", '<!DOCTYPE s [<!ENTITY a "b">]><svg xmlns="http://www.w3.org/2000/svg"/>', "x" * 200_001):
            with self.assertRaises(SystemExit) as e: clean_logo.clean(bad)
            self.assertTrue(str(e.exception).startswith("logo: "))

if __name__ == "__main__": unittest.main()
