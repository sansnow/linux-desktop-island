"""Follow recent local agent activity without retaining prompt or tool content."""
import json
import os
import time
from datetime import datetime
from pathlib import Path

STALE = 180
FINISH = 10
TAIL = 256 * 1024


def apply(state, event, provider):
    when = datetime.fromisoformat(event["timestamp"]).timestamp()
    if when < state.get("updated", 0):
        return
    kind = event.get("type")
    if provider == 0:
        payload = event.get("payload") or {}
        action = payload.get("type")
        if kind == "event_msg":
            if action == "token_count":
                info = payload.get("info") or {}
                usage = info.get("last_token_usage") or {}
                window = info.get("model_context_window")
                tokens = usage.get("total_tokens")
                if tokens is not None:
                    state["tokens"] = int(tokens)
                    state["context"] = min(100, round(100 * tokens / window)) if window else None
                if state.get("done"):
                    return
                status = "Working"
            elif action in ("task_started", "task_complete", "turn_aborted"):
                status = {"task_started": "Working", "task_complete": "Done",
                          "turn_aborted": "Stopped"}[action]
            else:
                return
        elif kind == "response_item" and action in ("function_call", "custom_tool_call"):
            status = "Tool call"
        elif kind == "response_item" and action in ("function_call_output", "custom_tool_call_output"):
            status = "Working"
        else:
            return
    elif kind == "assistant":
        message = event["message"]
        usage = message.get("usage") or {}
        if usage:
            state["tokens"] = sum(int(usage.get(key, 0)) for key in
                                  ("input_tokens", "output_tokens", "cache_read_input_tokens",
                                   "cache_creation_input_tokens"))
        status = {"end_turn": "Done", "stop_sequence": "Done", "tool_use": "Tool call",
                  "max_tokens": "Stopped"}.get(message.get("stop_reason"), "Working")
    elif kind == "user":
        status = "Working"
    else:
        return
    state.update(provider=provider, updated=when, status=status, done=status in ("Done", "Stopped"))


class Activity:
    def __init__(self, codex, claude):
        self.roots = [codex, claude]
        self.files = {}
        self.recent = {}
        self.discovery = 0

    def read(self, path, provider, stat):
        # Start at a bounded tail even for multi-gigabyte rollouts. Leave
        # incomplete records on disk until the writer finishes the line.
        inode, offset, state = self.files.get(path, (None, 0, {}))
        if inode != stat.st_ino or stat.st_size < offset:
            offset, state = 0, {}
        if offset != stat.st_size:
            with path.open("rb") as stream:
                start = max(offset, stat.st_size - TAIL)
                stream.seek(start)
                if start > offset:
                    stream.readline(TAIL)
                while stream.tell() < stat.st_size:
                    line = stream.readline(TAIL)
                    if not line.endswith(b"\n"):
                        break
                    offset = stream.tell()
                    try:
                        apply(state, json.loads(line), provider)
                    except (ValueError, TypeError, AttributeError, KeyError, OverflowError, OSError):
                        continue
            self.files[path] = (stat.st_ino, offset, state)
        return state

    def snapshot(self, now):
        # Include resumed threads whose creation date predates today.
        if now >= self.discovery:
            folders = [(0, p) for p in self.roots[0].glob("*/*/*")]
            folders += [(1, p) for p in self.roots[1].glob("*")]
            for provider, folder in folders:
                try:
                    with os.scandir(folder) as entries:
                        for entry in entries:
                            if not entry.name.endswith(".jsonl") or not entry.is_file(follow_symlinks=False):
                                continue
                            if now - entry.stat().st_mtime <= STALE:
                                self.recent[Path(entry.path)] = provider
                except OSError:
                    continue
            self.discovery = now + 5
        available = []
        for path, provider in list(self.recent.items()):
            try:
                stat = path.stat()
                if now - stat.st_mtime <= STALE:
                    state = self.read(path, provider, stat)
                    if state and now - state["updated"] < (FINISH if state["done"] else STALE):
                        available.append(state)
                    continue
            except OSError:
                pass
            del self.recent[path]
            self.files.pop(path, None)
        if not available:
            return {}
        current = max(available, key=lambda s: (not s["done"], s["updated"]))
        return dict(current, active=sum(not s["done"] for s in available))


if __name__ == "__main__":
    activity = Activity(Path(os.getenv("CODEX_HOME", Path.home() / ".codex")) / "sessions",
                        Path(os.getenv("CLAUDE_CONFIG_DIR", Path.home() / ".claude")) / "projects")
    previous = None
    while True:
        current = activity.snapshot(time.time())
        if current != previous:
            print(json.dumps(current), flush=True)
            previous = current
        time.sleep(2 if current else 5)
