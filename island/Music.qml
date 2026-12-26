// SPDX-License-Identifier: GPL-3.0-or-later
// Port of the floating NotchMusicView player using MPRIS.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: root
    required property var host
    property var player: host.player
    readonly property real position: host.playback.position
    property string extra: host.musicExtra ? "Up next" : ""
    Component.onCompleted: if (extra) queue.running = true
    property bool choosing: false
    PlayerPicker {
        width: Math.min(root.width, 254)
        height: root.height
        anchors.right: parent.right
        opened: root.choosing
        queueButton: false
        host: root.host
        onDismiss: root.choosing = false
    }
    Artwork {
        width: 148
        height: 148
        player: root.player
        TapHandler {
            onTapped: if (root.player?.canRaise)
                root.player.raise()
        }
        HandCursor {
            enabled: !!root.player?.canRaise
        }
    }
    Item {
        x: 168
        y: 4
        width: parent.width - 168
        height: 144
        RowLayout {
            width: parent.width
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Caption {
                    Layout.fillWidth: true
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    text: root.player?.trackTitle || "Nothing Playing"
                }
                Caption {
                    Layout.fillWidth: true
                    color: "#aaa"
                    font.pixelSize: 13
                    text: root.player?.trackArtist || root.player?.trackAlbum || "Start playback in an MPRIS player"
                }
            }
            AbstractButton {
                visible: !!root.player
                implicitWidth: 80
                implicitHeight: 28
                HandCursor {}
                contentItem: Caption {
                    text: (root.player?.identity || "") + " ⌄"
                    font.pixelSize: 10
                    color: "#aaa"
                    horizontalAlignment: Text.AlignRight
                }
                onClicked: root.choosing = !root.choosing
            }
        }
        Level {
            id: progress
            y: 48
            width: parent.width
            thickness: 8
            to: Math.max(1, root.player?.length || 0)
            value: root.position
            enabled: !!root.player?.canSeek && !!root.player?.lengthSupported
            wheelEnabled: false
            onMoved: root.host.playback.seek(value)
        }
        Caption {
            y: 70
            text: root.host.formatTime(progress.value)
            font.pixelSize: 10
            color: "#aaa"
        }
        Caption {
            y: 70
            anchors.right: parent.right
            text: "−" + root.host.formatTime(Math.max(0, (root.player?.length || 0) - progress.value))
            font.pixelSize: 10
            color: "#aaa"
        }
        Transport {
            y: 94
            anchors.horizontalCenter: parent.horizontalCenter
            player: root.player
        }
    }
    RowLayout {
        y: 158
        width: parent.width
        height: 32
        IconButton {
            glyph: root.host.sink?.audio?.muted ? "muted" : "volume"
            text: "Mute"
            enabled: !!root.host.sink?.audio
            onClicked: root.host.sink.audio.muted = !root.host.sink.audio.muted
        }
        Level {
            Layout.preferredWidth: 92
            value: root.host.sink?.audio?.volume || 0
            enabled: !!root.host.sink?.audio
            onMoved: root.host.sink.audio.volume = value
        }
        IconButton {
            glyph: "down"
            text: "Volume mixer"
            onClicked: root.host.select("mixer")
        }
        Item {
            Layout.fillWidth: true
        }
        Repeater {
            model: ["Lyrics", "Up next"]
            Chip {
                required property string modelData
                text: modelData
                accent: root.extra === modelData
                implicitHeight: 28
                onClicked: {
                    if (modelData === "Lyrics") {
                        root.host.deck("lyrics");
                        return;
                    }
                    root.extra = root.extra === modelData ? "" : modelData;
                    root.host.musicExtra = root.extra ? 154 : 0;
                    if (root.extra === "Up next")
                        queue.running = true;
                }
            }
        }
    }
    property var tracks: []
    Process {
        id: queue
        command: ["/usr/bin/python3", Quickshell.shellPath("queue.py"), root.player?.dbusName || ""]
        stdout: StdioCollector {
            onStreamFinished: root.tracks = JSON.parse(text || "[]")
        }
    }
    ScrollView {
        y: 196
        visible: !!root.extra
        width: parent.width
        height: 144
        clip: true
        Caption {
            width: root.width
            wrapMode: Text.Wrap
            color: "#ddd"
            text: root.tracks.join("\n") || "No upcoming tracks shared by this player."
        }
    }
}
