"""Read text from the active KDE session on demand, never persist a second history."""
import json
import subprocess
import sys
from urllib.parse import unquote_plus, urlsplit

import dbus


def clean(url):
    try:
        parts = urlsplit(url)
        if parts.scheme not in ("https", "http") or not parts.hostname or any(c.isspace() for c in url):
            return url
    except ValueError:
        return url
    kept = []
    for param in parts.query.split("&"):
        key = unquote_plus(param.partition("=")[0]).lower()
        if not key.startswith("utm_") and key not in {"fbclid", "gclid", "msclkid", "mc_cid", "mc_eid"}:
            kept.append(param)
    return parts._replace(query="&".join(kept)).geturl() if len(kept) < len(parts.query.split("&")) else url


if __name__ == "__main__":
    bus = dbus.SessionBus()
    klipper = dbus.Interface(bus.get_object("org.kde.klipper", "/klipper"), "org.kde.klipper.klipper")
    if sys.argv[1] == "clean":
        old = str(klipper.getClipboardContents())
        new = clean(old)
        if new != old:
            klipper.setClipboardContents(new)
        subprocess.run(["notify-send", "Pico Island", "Clean URL copied" if new != old else "No tracking parameters found"])
    else:
        print(json.dumps([str(item) for item in klipper.getClipboardHistoryMenu()[:100]]))
