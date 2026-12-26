"""Only emit aggregate counts. Never forward messages or tool arguments."""
import json
import os
from pathlib import Path
from datetime import datetime

day = datetime.now().astimezone()
home = Path.home()
codex = Path(os.getenv("CODEX_HOME", home/".codex"))/"sessions"/day.strftime("%Y/%m/%d")
stats = []
for name, paths in [("Codex",codex.glob("*.jsonl")),("Claude", (home/".claude/projects").glob("*/*.jsonl"))]:
    total = cached = sessions = 0
    models = set()
    for path in paths:
        try:
            if path.stat().st_mtime < day.replace(hour=0,minute=0,second=0,microsecond=0).timestamp():
                continue
            found = False
            with path.open(errors="replace") as stream:
                for line in stream:
                    if '"token_count"' not in line and '"usage"' not in line:
                        continue
                    try:
                        event = json.loads(line)
                        date = datetime.fromisoformat(event["timestamp"]).astimezone().date()
                        if date != day.date():
                            continue
                        if name == "Codex":
                            if event.get("type")!="event_msg" or event["payload"]["type"]!="token_count":
                                continue
                            u = event["payload"]["info"]["last_token_usage"]
                            total += int(u["total_tokens"])
                            cached += int(u.get("cached_input_tokens",0))
                        else:
                            msg = event["message"]
                            u = msg["usage"]
                            total += sum(int(u.get(k,0)) for k in ("input_tokens","output_tokens","cache_read_input_tokens","cache_creation_input_tokens"))
                            cached += int(u.get("cache_read_input_tokens",0))
                            models.add(str(msg["model"]))
                        found = True
                    except (KeyError,ValueError,TypeError,AttributeError):
                        continue
            sessions += int(found)
        except OSError:
            continue
    stats.append(dict(name=name,total=total,cached=cached,sessions=sessions,models=sorted(models)))
print(json.dumps(stats))
