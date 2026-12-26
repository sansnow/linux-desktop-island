import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "island"))
from clipboard import clean
from monitor import Sampler, delta, ranked


class HelperTests(unittest.TestCase):
    def test_preserve_encoding_and_repeated_params(self):
        self.assertEqual(clean("https://example.org/x?utm_Source=a&k=b%20c&k=d&fbclid=x#y"),
                         "https://example.org/x?k=b%20c&k=d#y")

    def test_ignore_other_clipboard_contents(self):
        for text in ["not a URL", "file:///tmp/a?gclid=x", "http://[", "https://x/?q=utm_medium"]:
            self.assertEqual(clean(text), text)

    def test_system_readings(self):
        data = Sampler().poll()
        for key in ("cpu", "ram", "diskFree"):
            self.assertTrue(0 <= data[key] <= 100)
        self.assertGreaterEqual(data["down"], 0)


    def test_detail_samples(self):
        monitor = Sampler()
        for key in ("cpu", "gpu", "ram", "battery", "down", "disk", "power"):
            data = monitor.poll(key)
            self.assertEqual(data["detail"], key)
            for field in ("read", "write", "down", "up"):
                self.assertGreaterEqual(data[field], 0)
            if key in ("cpu", "gpu", "ram", "down", "power"):
                self.assertLessEqual(len(data["apps"]), 8)

    def test_counters(self):
        self.assertEqual(delta(30, 10, 2), 10)
        self.assertEqual(delta(2, 40, 3), 0)
        self.assertEqual(ranked({(1,"a"):10}, {}, 1), [])


if __name__ == "__main__":
    unittest.main()
