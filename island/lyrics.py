"""Resolve timed text for a single track. No audio or persistent history."""
import json
import math
from pathlib import Path
import re
import sys
import unicodedata
from urllib.error import HTTPError
from urllib.parse import urlencode, unquote, urlsplit
from urllib.request import Request, urlopen

STAMP = re.compile(r"\[(\d{1,3}):(\d{1,2}(?:[.,]\d+)?)\]")
WORD = re.compile(r"<(\d{1,3}):(\d{1,2}(?:[.,]\d+)?)>")
MAX_TEXT = 128 * 1024


def parse(text):
    """Parse simple and enhanced LRC, including repeated stamps and offsets."""
    if not isinstance(text, str):
        return []
    text = text[:MAX_TEXT].lstrip("\ufeff")
    offset = re.search(r"\[offset: *([+-]?\d{1,8})\]", text, re.I)
    shift = int(offset[1]) / 1000 if offset else 0

    def seconds(stamp):
        return max(0, int(stamp[1])*60 + float(stamp[2].replace(",", ".")) + shift)

    timed, plain = [], []
    for raw in text.splitlines()[:2500]:
        stamps = list(STAMP.finditer(raw))
        if not stamps:
            if raw.strip() and not re.match(r"^\[\w+:", raw):
                plain.append(dict(time=-1, line=raw.strip()))
            continue
        body = raw[stamps[-1].end():].strip()
        words = list(WORD.finditer(body))
        line = WORD.sub("", body).strip()
        # An empty timestamp explicitly ends the preceding line.
        for stamp in stamps[:32]:
            row = dict(time=seconds(stamp), line=line)
            if words and len(stamps) == 1:
                row["words"] = [dict(time=seconds(w), word=body[w.end():words[i+1].start() if i+1<len(words) else None])
                                for i, w in enumerate(words)]
            timed.append(row)
    if not any(r["line"] for r in timed):
        return plain
    # A simultaneous translation should not replace the original line.
    by_time = {}
    for row in timed:
        if row["time"] not in by_time or not by_time[row["time"]]["line"]:
            by_time[row["time"]] = row
    return sorted(by_time.values(), key=lambda row:row["time"])


def normalized(value):
    return "".join(c for c in unicodedata.normalize("NFKC", value or "").casefold() if c.isalnum())


def names(value):
    return {normalized(v) for v in [value, *re.split(r"[()（）]", value)] if normalized(v)}


def matches(row, track):
    artist = row.get("artistName") or ""
    title = row.get("trackName") or ""
    duration = float(row.get("duration") or 0)
    if track["duration"] and abs(duration-track["duration"]) > 3:
        return False
    # Preserve version qualifiers on the requested song. Some catalog entries
    # append a translated title or list the artist in two writing systems.
    return (normalized(track["title"]) in names(title)
            and bool(names(track["artist"]) & names(artist)))


def request(endpoint, params):
    url = "https://lrclib.net/api/" + endpoint + "?" + urlencode(params)
    req = Request(url, headers={"User-Agent":"PicoIsland/1.0 (https://github.com/sansnow/linux-desktop-island)"})
    try:
        with urlopen(req, timeout=4) as response:
            return json.loads(response.read(4*1024*1024))
    except HTTPError as error:
        if error.code == 404:
            return None
        raise


def resolve(track):
    fallback = []
    local = urlsplit(track.get("url", ""))
    if local.scheme == "file" and local.netloc in ("", "localhost"):
        path = Path(unquote(local.path))
        if path.is_absolute() and path.suffix:
            sidecar = path.with_suffix(".lrc")
            try:
                if sidecar.is_file() and sidecar.stat().st_size <= MAX_TEXT:
                    fallback = parse(sidecar.read_text(encoding="utf-8-sig", errors="replace"))
            except OSError:
                pass
    fallback_source = "Local LRC" if fallback else ""
    for rows, source in [(fallback, "Local LRC"), (parse(track.get("embedded")), "Player")]:
        if rows and rows[0]["time"] >= 0:
            return dict(lines=rows, source=source)
        if rows and not fallback:
            fallback, fallback_source = rows, source
    result = dict(lines=fallback, source=fallback_source, status="unavailable")
    if local.scheme == "file":
        return result
    title, artist = track.get("title", "").strip(), track.get("artist", "").strip()
    duration = track.get("duration") or 0
    if not track.get("online") or not title or not artist or not math.isfinite(duration) or duration > 3600:
        return result
    # Search before signature lookup so that a plain-only exact record cannot
    # hide timed variants (including translated titles).
    clean = " ".join(re.findall(r"[^\W_]+", title)).strip() or title
    queries = [("search", dict(track_name=clean, artist_name=artist))]
    if duration and track.get("album"):
        queries.append(("get", dict(track_name=title, artist_name=artist,
                                    album_name=track["album"], duration=round(duration))))
    try:
        for endpoint, params in queries:
            response = request(endpoint, params)
            if not response:
                continue
            candidates = [r for r in (response if isinstance(response, list) else [response])
                          if isinstance(r, dict) and matches(r, track)]
            candidates.sort(key=lambda r: (normalized(r["trackName"]) != normalized(title),
                                           abs((r.get("duration") or 0)-duration)))
            for row in candidates:
                lines = parse(row.get("syncedLyrics"))
                if lines and lines[0]["time"] >= 0:
                    return dict(lines=lines, source="LRCLIB")
                if not result["lines"] and row.get("plainLyrics"):
                    result = dict(lines=parse(row["plainLyrics"]), source="LRCLIB")
                if row.get("instrumental") and not result["lines"]:
                    result["status"] = "instrumental"
    except (ValueError, TypeError, OSError):
        result["status"] = "offline"
    return result


if __name__ == "__main__":
    try:
        print(json.dumps(resolve(json.loads(sys.stdin.readline())), ensure_ascii=False))
    except (ValueError, TypeError, OSError, KeyError):
        print('{"lines":[],"status":"unavailable"}')
