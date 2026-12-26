import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: music
    required property var host
    readonly property var player: host.player
    readonly property bool wide: width > 350
    readonly property bool lyrics: host.overlay === "lyrics"
    onPlayerChanged: update()
    property real pos: 0
    function update() {
        pos = player?.positionSupported ? Math.max(0, player.position) : 0;
    }
    Component.onCompleted: update()
    Timer {
        running: !!music.player?.isPlaying
        repeat: true
        interval: 300
        onTriggered: music.update()
    }
    Connections {
        target: music.player
        function onPositionChanged() {
            music.update();
        }
    }
    property string path: String(player?.metadata?.["xesam:url"] || "")
    FileView {
        id: lrc
        printErrors: false
        path: music.lyrics && /^file:\/\//.test(music.path) && /\.[a-z0-9]+$/i.test(music.path) ? decodeURIComponent(music.path.slice(7).replace(/\.[a-z0-9]+$/i, ".lrc")) : ""
    }
    readonly property var lines: {
        if (!lyrics)
            return [];
        const text = String((lrc.path ? lrc.text() : "") || player?.metadata?.["xesam:asText"] || "");
        const out = [];
        for (let line of text.split("\n")) {
            const match = line.match(/^\[(\d+):(\d+(?:\.\d+)?)\](.*)/);
            if (match) {
                const parts = match[3].split(/<(\d+):(\d+(?:\.\d+)?)>/);
                const words = [];
                for (let j = 1; j < parts.length; j += 3)
                    words.push({
                        time: Number(parts[j]) * 60 + Number(parts[j + 1]),
                        word: parts[j + 2]
                    });
                out.push({
                    time: Number(match[1]) * 60 + Number(match[2]),
                    line: parts[0] + words.map(w => w.word).join(""),
                    words: words
                });
            } else if (line.trim() && !line.startsWith("["))
                out.push({
                    time: -1,
                    line: line
                });
        }
        return out;
    }
    readonly property int current: {
        let index = -1;
        for (let i = 0; i < lines.length && lines[i].time <= pos; i++)
            if (lines[i].time >= 0)
                index = i;
        return index;
    }
    Rectangle {
        anchors.fill: parent
        visible: music.wide
        radius: 20
        color: "#19161e"
        border.color: "#343036"
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: "#352127"
            }
            GradientStop {
                position: 1
                color: "#17121e"
            }
        }
    }
    Item {
        width: music.wide ? 222 : parent.width
        height: parent.height
        x: music.wide ? 10 : 0
        Artwork {
            x: 2
            y: 9
            width: 69
            height: 69
            player: music.player
            radius: 12
            TapHandler {
                onTapped: music.host.select("music")
            }
            HandCursor {}
        }
        RowLayout {
            x: 80
            y: 6
            width: parent.width - x
            spacing: 3
            Orb {
                glyph: music.lyrics ? "back" : "music"
                text: music.lyrics ? "Back" : "Choose player"
                tint: music.lyrics ? "white" : "#41d970"
                onClicked: if (music.lyrics)
                    music.host.overlay = ""
                else
                    sources.popup()
            }
            Caption {
                visible: music.lyrics
                text: "Back"
                font.pixelSize: 11
                HandCursor {}
                TapHandler {
                    onTapped: music.host.overlay = ""
                }
            }
            Item {
                Layout.fillWidth: true
            }
            Orb {
                visible: !music.lyrics
                glyph: "lyrics"
                text: "Lyrics"
                fill: "#0b0b0c"
                onClicked: music.host.overlay = "lyrics"
            }
            Orb {
                glyph: "external"
                text: "Open player"
                fill: "#0b0b0c"
                onClicked: if (music.player?.canRaise)
                    music.player.raise()
                else
                    music.host.select("music")
            }
        }
        Column {
            x: 80
            y: 38
            width: parent.width - x
            spacing: 2
            Caption {
                width: parent.width
                text: music.player?.trackTitle || "Nothing Playing"
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Caption {
                width: parent.width
                text: music.player?.trackArtist || music.player?.identity || "Start a song"
                color: "#a8a8ad"
                font.pixelSize: 12
            }
        }
        RowLayout {
            y: 87
            width: parent.width - 16
            x: 8
            Caption {
                text: music.host.formatTime(music.pos)
                font.pixelSize: 11
                color: "#ccc"
            }
            Item {
                Layout.fillWidth: true
            }
            Caption {
                text: "−" + music.host.formatTime(Math.max(0, (music.player?.length || 0) - music.pos))
                font.pixelSize: 11
                color: "#ccc"
            }
        }
        Level {
            x: 8
            y: 96
            width: parent.width - 16
            height: 22
            thickness: 4
            to: Math.max(1, music.player?.length || 0)
            value: music.pos
            enabled: !!music.player?.canSeek
            wheelEnabled: false
            onMoved: music.player.position = value
        }
        Row {
            y: 120
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Orb {
                width: 32
                height: 32
                anchors.verticalCenter: parent.verticalCenter
                glyph: "previous"
                text: "Previous"
                enabled: !!music.player?.canGoPrevious
                onClicked: music.player.previous()
            }
            Orb {
                width: 39
                height: 39
                glyph: music.player?.isPlaying ? "pause" : "play"
                text: music.player?.isPlaying ? "Pause" : "Play"
                enabled: !!music.player?.canTogglePlaying
                onClicked: music.player.togglePlaying()
            }
            Orb {
                width: 32
                height: 32
                anchors.verticalCenter: parent.verticalCenter
                glyph: "next"
                text: "Next"
                enabled: !!music.player?.canGoNext
                onClicked: music.player.next()
            }
        }
    }
    Menu {
        id: sources
        popupType: Popup.Window
        onVisibleChanged: music.host.dialogOpen = visible
        ActionMenuItem {
            text: "Automatic"
            onTriggered: music.host.playerId = ""
        }
        Instantiator {
            model: music.host.players
            delegate: ActionMenuItem {
                required property var modelData
                text: modelData.identity
                onTriggered: music.host.playerId = modelData.dbusName
            }
            onObjectAdded: (index, item) => sources.insertItem(index + 1, item)
            onObjectRemoved: (index, item) => sources.removeItem(item)
        }
        ActionMenuItem {
            text: "Full player and queue"
            onTriggered: music.host.select("music")
        }
    }
    ListView {
        x: 252
        y: 8
        width: Math.max(0, parent.width - x - 10)
        height: parent.height - 16
        clip: true
        visible: music.lyrics
        model: music.lines
        spacing: 10
        currentIndex: music.current
        onCurrentIndexChanged: if (currentIndex >= 0)
            positionViewAtIndex(currentIndex, ListView.Center)
        delegate: Caption {
            required property var modelData
            width: ListView.view.width
            text: modelData.line
            wrapMode: Text.Wrap
            font.pixelSize: 18
            font.bold: true
            color: (ListView.isCurrentItem && !modelData.words?.length) || modelData.time < 0 ? "white" : "#928796"
            Caption {
                anchors.fill: parent
                visible: parent.ListView.isCurrentItem && !!parent.modelData.words?.length
                font: parent.font
                wrapMode: Text.Wrap
                color: "white"
                text: visible ? parent.modelData.words.filter(w => w.time <= music.pos).map(w => w.word).join("") : ""
            }
            HandCursor {
                enabled: parent.modelData.time >= 0
            }
            TapHandler {
                onTapped: if (modelData.time >= 0 && music.player?.canSeek)
                    music.player.position = modelData.time
            }
        }
        Caption {
            visible: !parent.count
            anchors.centerIn: parent
            width: parent.width - 16
            wrapMode: Text.Wrap
            text: "No lyrics available. For local songs, place a matching .lrc file beside the track."
            color: "#bbb"
        }
    }
    Artwork {
        visible: music.wide && !music.lyrics
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 144
        height: 144
        player: music.player
    }
}
