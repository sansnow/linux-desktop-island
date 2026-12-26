import QtQuick
import Quickshell
import Quickshell.Io

// One playback clock and lyric lookup shared by every view, including the closed notch.
Item {
    id: clock
    required property var player
    required property bool online
    required property bool detailed
    required property bool showLyrics
    visible: false

    readonly property string title: player?.trackTitle || ""
    readonly property string artist: player?.trackArtist || ""
    readonly property real duration: player?.lengthSupported ? Math.max(0, player.length || 0) : 0
    readonly property bool playing: !!player?.isPlaying
    readonly property bool positionKnown: !!player?.positionSupported
    readonly property bool seekable: positionKnown && !!player?.canSeek && duration > 0
    readonly property bool musicApp: /spotify|elisa|strawberry|clementine|rhythmbox|audacious|youtube.?music|tidal|deezer|amarok|lollypop|amberol|apple.?music/i.test((player?.dbusName || "") + " " + (player?.identity || ""))
    readonly property string localUrl: {
        const url = String(player?.metadata?.["xesam:url"] || "");
        return /^file:/i.test(url) ? url : "";
    }
    readonly property string embedded: String(player?.metadata?.["xesam:asText"] || "")
    readonly property bool lookupAllowed: online && !localUrl && (musicApp || showLyrics)
    readonly property string track: JSON.stringify([player?.dbusName, title, artist, player?.trackAlbum, Math.round(duration), localUrl, embedded])
    readonly property bool wanted: !!title && (!!embedded || !!localUrl || (lookupAllowed && !!artist))
    property real position: 0
    property var result: ({})
    property var cache: []
    property bool loading: false
    readonly property var lines: result.lines || []
    readonly property bool synced: lines.length > 0 && lines[0].time >= 0
    readonly property string status: loading ? "Finding lyrics…" : !title ? "Play a song to see lyrics" : result.status === "instrumental" ? "Instrumental" : result.status === "offline" ? "Lyrics service unavailable" : !online && !localUrl ? "Online lyrics are off" : "No matching lyrics"
    readonly property int current: {
        if (!synced || !positionKnown)
            return -1;
        let lo = 0, hi = lines.length;
        while (lo < hi) {
            const mid = (lo + hi) >> 1;
            if (lines[mid].time <= position)
                lo = mid + 1;
            else
                hi = mid;
        }
        return lo - 1;
    }
    readonly property string line: lines[current]?.line || ""
    readonly property string caption: line || [title, artist].filter(Boolean).join("  ·  ")
    function refresh() {
        position = positionKnown ? Math.max(0, player?.position || 0) : 0;
    }
    function seek(seconds) {
        if (!seekable)
            return;
        position = Math.max(0, Math.min(duration, seconds));
        player.position = position;
    }
    function schedule() {
        refresh();
        if (lookup.running && lookup.key !== track)
            lookup.running = false;
        delay.stop();
        const hit = cache.find(c => c.key === track);
        result = hit?.value || ({});
        loading = wanted && !hit;
        if (loading)
            delay.restart();
    }
    function retry() {
        cache = cache.filter(c => c.key !== track);
        schedule();
    }
    onTrackChanged: schedule()
    onOnlineChanged: {
        if (!online) {
            cache = [];
            lookup.running = false;
            lookup.key = "";
        }
        schedule();
    }
    onWantedChanged: if (wanted && !lines.length)
        schedule()
    onShowLyricsChanged: if (showLyrics && result.status === "offline")
        retry()
    onPositionKnownChanged: refresh()
    onPlayingChanged: refresh()
    Component.onCompleted: schedule()
    Connections {
        target: clock.player
        function onPositionChanged() {
            clock.refresh();
        }
    }
    Timer {
        running: clock.playing && clock.positionKnown && (clock.detailed || clock.synced)
        repeat: true
        // Sleep between words in compact mode, even on enhanced LRC tracks.
        interval: {
            if (clock.detailed) return 140
            const word = clock.lines[clock.current]?.words?.find(w => w.time > clock.position)
            const next = word?.time ?? clock.lines[clock.current + 1]?.time
            if (next === undefined) return 1200
            const delay = (next - clock.position) * 1000 / (clock.player?.rate || 1)
            return Math.max(40, Math.min(1200, Math.ceil(delay)))
        }
        onTriggered: clock.refresh()
    }
    Timer {
        id: delay
        interval: 180
        onTriggered: {
            if (lookup.running) {
                if (lookup.key !== clock.track)
                    restart();
                return;
            }
            lookup.key = clock.track;
            lookup.payload = JSON.stringify({
                title: clock.title,
                artist: clock.artist,
                album: clock.player?.trackAlbum || "",
                duration: Math.round(clock.duration),
                embedded: clock.embedded,
                url: clock.localUrl,
                online: clock.lookupAllowed
            });
            lookup.running = true;
        }
    }
    Process {
        id: lookup
        property string key: ""
        property string payload: ""
        command: ["/usr/bin/python3", "-B", Quickshell.shellPath("lyrics.py")]
        stdinEnabled: true
        onStarted: write(payload + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                if (lookup.key !== clock.track || !text)
                    return;
                const data = JSON.parse(text);
                clock.result = data;
                clock.loading = false;
                if (data.status !== "offline")
                    clock.cache = [
                        {
                            key: lookup.key,
                            value: data
                        },
                        ...clock.cache.filter(c => c.key !== lookup.key)].slice(0, 8);
            }
        }
        onExited: code => {
            if (code !== 0 && key === clock.track)
                clock.loading = false;
        }
    }
}
