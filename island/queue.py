import json
import sys
import dbus

tracks = []
try:
    player = dbus.SessionBus().get_object(sys.argv[1], "/org/mpris/MediaPlayer2")
    properties = dbus.Interface(player, "org.freedesktop.DBus.Properties")
    iface = "org.mpris.MediaPlayer2.TrackList"
    ids = list(properties.Get(iface, "Tracks", timeout=2))
    current = properties.Get("org.mpris.MediaPlayer2.Player", "Metadata").get("mpris:trackid")
    start = ids.index(current)+1 if current in ids else 0
    for item in dbus.Interface(player, iface).GetTracksMetadata(ids[start:start+25], timeout=2):
        tracks.append(str(item.get("xesam:title","Untitled")))
except (dbus.DBusException, ValueError):
    pass
print(json.dumps(tracks))
