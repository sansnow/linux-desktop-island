"""Opt-in, read-only session summaries. Never emit prompts or tool arguments."""
from datetime import datetime, timedelta
import json
import os
from pathlib import Path


def summarize(name, paths, today):
    start = today - timedelta(days=13)
    days = [0] * 14
    seen = set()
    latest = 0
    session = {}
    limits = {}
    context = {}
    for path in paths:
        try:
            if datetime.fromtimestamp(path.stat().st_mtime).date() < start:
                continue
            project = ""
            with path.open(errors="replace") as stream:
                for line in stream:
                    if not any(key in line for key in ('"session_meta"', '"event_msg"', '"assistant"', '"user"')):
                        continue
                    try:
                        event = json.loads(line)
                        stamp = datetime.fromisoformat(event["timestamp"]).astimezone()
                        payload = event.get("payload") or {}
                        kind = payload.get("type") if name=="Codex" else event.get("type")
                        if event.get("type")=="session_meta":
                            project = Path(payload.get("cwd","")).name
                        offset = (stamp.date()-start).days
                        if not 0<=offset<14:
                            continue
                        if kind in ("token_count","task_started","task_complete","turn_aborted","assistant","user") and stamp.timestamp()>=latest:
                            latest = stamp.timestamp()
                            session = dict(updated=latest, project=project or Path(event.get("cwd","")).name or path.stem[:8],
                                           done=kind in ("task_complete","turn_aborted") or
                                           (kind=="assistant" and event.get("message",{}).get("stop_reason")=="end_turn"))
                        if name=="Codex" and kind=="token_count":
                            info = payload.get("info") or {}
                            total = (info.get("total_token_usage") or {}).get("total_tokens")
                            key = (path, total if total is not None else stamp)
                            usage = info.get("last_token_usage") or {}
                            tokens = int(usage.get("total_tokens",0))
                            if stamp.timestamp()>=context.get("updated",0) and info.get("model_context_window"):
                                context=dict(updated=stamp.timestamp(),used=tokens,window=info["model_context_window"])
                            rates = payload.get("rate_limits") or {}
                            if rates and stamp.timestamp()>=limits.get("updated",0):
                                limits=dict(updated=stamp.timestamp())
                                for field in ("primary","secondary"):
                                    data = rates.get(field) or {}
                                    if data.get("used_percent") is not None:
                                        limits[field]=dict(left=100-data["used_percent"],reset=data.get("resets_at"),minutes=data.get("window_minutes"))
                        elif name=="Claude Code" and kind=="assistant":
                            msg=event["message"]
                            key=msg.get("id") or (path,stamp)
                            tokens=sum(int(msg["usage"].get(k,0)) for k in ("input_tokens","output_tokens","cache_read_input_tokens","cache_creation_input_tokens"))
                        else:
                            continue
                        if key not in seen:
                            seen.add(key)
                            days[offset]+=tokens
                    except (KeyError,TypeError,ValueError,AttributeError,OverflowError):
                        continue
        except OSError:
            continue
    return dict(name=name,days=days,session=session,limits=limits,context=context)


if __name__=="__main__":
    today=datetime.now().date()
    codex=Path(os.getenv("CODEX_HOME",Path.home()/".codex"))/"sessions"
    paths=(p for i in range(15) for p in (codex/(today-timedelta(days=i)).strftime("%Y/%m/%d")).glob("*.jsonl"))
    claude=Path.home()/".claude/projects"
    print(json.dumps([summarize("Codex",paths,today),summarize("Claude Code",claude.glob("*/*.jsonl"),today)]))
