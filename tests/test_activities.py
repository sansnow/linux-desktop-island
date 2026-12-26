import json
import sys
import unittest
from datetime import datetime
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "island"))
from lens import summarize
from weather import forecast


class Activities(unittest.TestCase):
    def test_codex_logs(self):
        now = datetime.now().astimezone()
        item = dict(type="event_msg", timestamp=now.isoformat(),
                    payload=dict(type="token_count", info=dict(total_token_usage=dict(total_tokens=23),
                                 last_token_usage=dict(total_tokens=23), model_context_window=100),
                                 rate_limits=dict(primary=dict(used_percent=15))))
        with TemporaryDirectory() as d:
            path = Path(d) / "log.jsonl"
            path.write_text((json.dumps(item)+"\n")*2 + "incomplete")
            data = summarize("Codex", [path], now.date())
            self.assertEqual(data["days"], [0]*13+[23])
            self.assertEqual(data["context"]["window"], 100)
            self.assertEqual(data["limits"]["primary"]["left"], 85)

    def test_claude_logs(self):
        now = datetime.now().astimezone()
        item = dict(type="assistant", timestamp=now.isoformat(),
                    message=dict(id="message", content="private", usage=dict(input_tokens=4,output_tokens=2)))
        with TemporaryDirectory() as d:
            path = Path(d) / "log.jsonl"
            path.write_text(json.dumps(item))
            data = summarize("Claude Code", [path], now.date())
            self.assertEqual(sum(data["days"]),6)
            self.assertNotIn("private", json.dumps(data))

    @patch("weather.fetch")
    def test_local_forecast_time(self, fetch):
        fetch.side_effect = [
            dict(results=[dict(name="Mumbai",latitude=19,longitude=72,timezone="Asia/Kolkata")]),
            dict(properties=dict(timeseries=[dict(time="2026-12-25T23:00:00Z",data=dict(
                instant=dict(details=dict(air_temperature=26,wind_speed=3)),
                next_1_hours=dict(summary=dict(symbol_code="clearsky_night"))))]))]
        data = forecast("Mumbai")
        self.assertEqual(data["hours"][0]["time"],"04:30")
        self.assertEqual(data["place"]["name"],"Mumbai")
