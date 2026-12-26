import json
import sys
import time
import unittest
from datetime import datetime, timezone
from pathlib import Path
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "island"))
from live_agents import Activity, FINISH, STALE, TAIL


class LiveAgents(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        base = Path(folder.name)
        self.now = time.time()
        self.live = Activity(base / "sessions", base / "projects")
        self.codex = base / "sessions/2024/01/01/resumed.jsonl"
        self.claude = base / "projects/project/chat.jsonl"
        for path in (self.codex, self.claude):
            path.parent.mkdir(parents=True)

    def append(self, path, kind, **data):
        stamp = datetime.fromtimestamp(self.now, timezone.utc).isoformat()
        with path.open("a") as output:
            print(json.dumps(dict(timestamp=stamp, type=kind, **data)), file=output)

    def test_lifecycle_and_partial_write(self):
        self.codex.write_text("x" * (TAIL + 1) + "\n")
        self.append(self.codex, "event_msg", payload=dict(type="task_started"))
        self.assertEqual(self.live.snapshot(self.now)["status"], "Working")
        self.append(self.codex, "response_item", payload=dict(type="function_call", arguments="private"))
        result = self.live.snapshot(self.now)
        self.assertNotIn("private", json.dumps(result))
        self.assertEqual(result["status"], "Tool call")
        self.append(self.codex, "event_msg", payload=dict(type="token_count", info=dict(
            last_token_usage=dict(total_tokens=42), model_context_window=200)))
        self.assertEqual(self.live.snapshot(self.now)["context"], 21)
        self.append(self.codex, "event_msg", payload=dict(type="task_complete"))
        with self.codex.open("rb+") as f:
            f.truncate(f.seek(0, 2) - 1)
        self.assertEqual(self.live.snapshot(self.now)["status"], "Working")
        with self.codex.open("a") as f:
            f.write("\n")
        self.assertEqual(self.live.snapshot(self.now)["status"], "Done")
        self.assertFalse(self.live.snapshot(self.now + FINISH + 1))

    def test_active_priority_and_expiry(self):
        self.append(self.codex, "event_msg", payload=dict(type="task_started"))
        self.append(self.claude, "assistant", message=dict(stop_reason="tool_use", usage=dict(input_tokens=13)))
        self.assertEqual(self.live.snapshot(self.now)["active"], 2)
        self.append(self.codex, "event_msg", payload=dict(type="turn_aborted"))
        result = self.live.snapshot(self.now)
        self.assertEqual((result["provider"], result["tokens"], result["active"]), (1, 13, 1))
        self.assertFalse(self.live.snapshot(self.now + STALE + 1))
