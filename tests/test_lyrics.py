import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "island"))
from lyrics import parse, resolve


class LyricTests(unittest.TestCase):
    def setUp(self):
        self.track = dict(title="「Test...」", artist="Test artist", duration=200,
                          online=True, album="Sample")

    def test_stamps_words_blanks_and_duplicates(self):
        rows = parse("[offset:-100]\n[00:01.20][00:10.0]one\n[00:01.20]translation\n"
                     "[00:02,10]<00:02.10>item <00:02.50>two\n[00:07.0]")
        self.assertEqual([row["line"] for row in rows], ["one", "item two", "", "one"])
        self.assertAlmostEqual(rows[0]["time"], 1.1)
        self.assertAlmostEqual(rows[1]["words"][1]["time"], 2.4)

    @patch("lyrics.request")
    def test_timed_variant_beats_plain_exact(self, request):
        request.return_value = [
            dict(trackName="Test", artistName="Test artist", duration=200, plainLyrics="plain"),
            dict(trackName="Test", artistName="Wrong", duration=200, syncedLyrics="[00:02]wrong"),
            dict(trackName="Test", artistName="Test artist", duration=210, syncedLyrics="[00:02]late"),
            dict(trackName="「Test...」 (別名)", artistName="別名 (Test artist)", duration=199,
                 syncedLyrics="[00:03.4]right")]
        result = resolve(self.track)
        self.assertEqual(result["lines"], [dict(time=3.4, line="right")])
        self.assertEqual(request.call_count, 1)

    @patch("lyrics.request")
    def test_local_and_embedded_do_not_need_network(self, request):
        with TemporaryDirectory() as folder:
            audio = Path(folder) / "test file.ogg"
            audio.with_suffix(".lrc").write_text("[00:05]local")
            self.assertEqual(resolve(dict(self.track, url=audio.as_uri()))["source"], "Local LRC")
        self.assertEqual(resolve(dict(self.track, embedded="[00:05]embedded"))["source"], "Player")
        self.assertFalse(resolve(dict(self.track, online=False))["lines"])
        request.assert_not_called()

    @patch("lyrics.request")
    def test_local_without_sidecar_stays_offline(self, request):
        with TemporaryDirectory() as folder:
            audio = Path(folder) / "missing.ogg"
            for prefix in ("file:", "file://", "file://localhost"):
                result = resolve(dict(self.track, url=prefix + str(audio)))
                self.assertFalse(result["lines"])
        request.assert_not_called()

    @patch("lyrics.request", side_effect=TimeoutError())
    def test_offline_plain_text_stays_untimed(self, request):
        result = resolve(dict(self.track, embedded="One\nTwo"))
        self.assertEqual([r["time"] for r in result["lines"]], [-1,-1])
        self.assertEqual(result["status"], "offline")
