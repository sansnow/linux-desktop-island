import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell.Widgets

ClippingRectangle {
    id: music
    required property var host
    readonly property var player: host.player
    readonly property var clock: host.playback
    readonly property bool wide: width > 350
    readonly property bool lyrics: host.overlay === "lyrics"
    readonly property bool motion: host.config.motion
    readonly property real elapsed: seek.pressed ? seek.value : clock.position
    property bool choosing: false
    color: "#141419"
    radius: 19

    Image {
        anchors.fill: parent
        source: music.player?.trackArtUrl || ""
        sourceSize: Qt.size(12, 12)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        opacity: status === Image.Ready ? .58 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: music.motion ? 300 : 0
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#44050911"
            }
            GradientStop {
                position: .6
                color: "#9807090e"
            }
            GradientStop {
                position: 1
                color: "#ed09090c"
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: music.radius
        border.color: "#22ffffff"
        color: "transparent"
    }

    Item {
        id: controls
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: music.wide ? (music.lyrics ? Math.round(music.width * .418) : music.width - height - 52) : music.width - 24
        height: music.height - 18
        readonly property bool hero: music.wide && !music.lyrics
        Artwork {
            id: art
            visible: !controls.hero
            width: Math.min(62, Math.floor(controls.width * .28))
            height: width
            radius: 12
            player: music.player
            HandCursor {}
            TapHandler {
                onTapped: music.host.select("music")
            }
        }
        Column {
            anchors.left: parent.left
            anchors.leftMargin: art.visible ? art.width + 10 : 0
            anchors.right: parent.right
            spacing: 2
            RowLayout {
                width: parent.width
                height: 25
                spacing: 4
                AbstractButton {
                    id: sourceKey
                    objectName: "playerSource"
                    Layout.fillWidth: true
                    implicitHeight: 24
                    text: music.lyrics ? "Back" : music.player?.identity || "Automatic"
                    HandCursor {}
                    onClicked: if (music.lyrics)
                        music.host.overlay = ""
                    else
                        music.choosing = true
                    background: Rectangle {
                        radius: 12
                        color: sourceKey.hovered ? "#58ffffff" : "#55000000"
                    }
                    contentItem: RowLayout {
                        spacing: 4
                        Glyph {
                            Layout.leftMargin: 6
                            size: 12
                            name: music.lyrics ? "back" : music.clock.playing ? "waves" : "music"
                            tint: music.lyrics ? "white" : "#86f2bf"
                        }
                        Caption {
                            Layout.fillWidth: true
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            text: sourceKey.text
                        }
                        Glyph {
                            Layout.rightMargin: 6
                            visible: !music.lyrics
                            name: "down"
                            size: 10
                            tint: "#dedee4"
                        }
                    }
                }
                Orb {
                    objectName: "showLyrics"
                    visible: !music.lyrics
                    implicitWidth: 25
                    implicitHeight: 25
                    glyph: "lyrics"
                    text: "Lyrics"
                    fill: "#65000000"
                    onClicked: music.host.overlay = "lyrics"
                }
                Orb {
                    implicitWidth: 25
                    implicitHeight: 25
                    size: 13
                    glyph: "external"
                    text: music.player?.canRaise ? "Open player" : "Full player"
                    fill: "#65000000"
                    onClicked: if (music.player?.canRaise)
                        music.player.raise()
                    else
                        music.host.select("music")
                }
            }
            Caption {
                width: parent.width
                text: music.clock.title || "Nothing playing"
                font.pixelSize: controls.hero ? 17 : 14
                font.weight: Font.DemiBold
            }
            LiveLine {
                width: parent.width
                clock: music.clock
                active: !music.lyrics
                fallback: music.clock.artist || music.player?.trackAlbum || music.player?.identity || "Start a song"
                color: active && clock.line ? "white" : "#d0d1db"
                onCaptionChanged: if (music.motion) reveal.restart()
                NumberAnimation {
                    id: reveal
                    target: parent
                    property: "opacity"
                    from: .3
                    to: 1
                    duration: 300
                    easing.type: Easing.OutCubic
                }
                font.pixelSize: 12
            }
        }
        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: seek.verticalCenter
            anchors.bottomMargin: 6
            Caption {
                text: music.host.formatTime(music.elapsed)
                font.pixelSize: 10
                color: "#e0e1e7"
            }
            Caption {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 10
                color: "#c3c3cf"
                text: music.lyrics && music.clock.lines.length ? (music.clock.synced ? "Synced" : "Lyrics") + (music.clock.result.source === "LRCLIB" ? " · LRCLIB" : "") : ""
            }
            Caption {
                text: music.clock.duration ? "−" + music.host.formatTime(Math.max(0, music.clock.duration - music.elapsed)) : "—"
                font.pixelSize: 10
                color: "#e0e1e7"
            }
        }
        Level {
            id: seek
            width: parent.width
            height: 20
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 38
            thickness: pressed || hovered ? 6 : 4
            enabled: music.clock.seekable
            to: Math.max(1, music.clock.duration)
            value: music.clock.position
            wheelEnabled: false
            onMoved: if (!pressed)
                music.clock.seek(value)
            onPressedChanged: if (!pressed && enabled)
                music.clock.seek(value)
        }
        Row {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            Orb {
                width: 31
                height: 31
                size: 15
                anchors.verticalCenter: parent.verticalCenter
                glyph: "previous"
                text: "Previous"
                fill: "#22ffffff"
                enabled: !!music.player?.canGoPrevious
                onClicked: music.player.previous()
            }
            Orb {
                width: 37
                height: 37
                size: 17
                glyph: music.clock.playing ? "pause" : "play"
                text: music.clock.playing ? "Pause" : "Play"
                fill: "white"
                tint: "#121216"
                enabled: !!music.player?.canTogglePlaying
                scale: down ? .92 : hovered ? 1.055 : 1
                Behavior on scale {
                    NumberAnimation {
                        duration: music.motion ? 300 : 0
                    }
                }
                onClicked: music.player.togglePlaying()
            }
            Orb {
                width: 31
                height: 31
                size: 15
                anchors.verticalCenter: parent.verticalCenter
                glyph: "next"
                text: "Next"
                fill: "#22ffffff"
                enabled: !!music.player?.canGoNext
                onClicked: music.player.next()
            }
        }
    }
    Loader {
        active: music.lyrics
        anchors.left: controls.right
        anchors.leftMargin: 19
        anchors.right: parent.right
        anchors.rightMargin: 7
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 7
        anchors.bottomMargin: 7
        sourceComponent: Component {
            LyricView {
                clock: music.clock
                motion: music.motion
            }
        }
    }
    Artwork {
        visible: controls.hero
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height - 20
        width: height
        radius: 14
        player: music.player
        HandCursor {}
        TapHandler {
            onTapped: music.host.select("music")
        }
    }
    PlayerPicker {
        objectName: "playerPicker"
        anchors.fill: parent
        host: music.host
        opened: music.choosing
        onDismiss: music.choosing = false
    }
}
