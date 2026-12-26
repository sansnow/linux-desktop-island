// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from NotchMixerView. PipeWire nodes replace Core Audio devices.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
Item {
    id: desk
    required property var host
    property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isStream && !n.isSink)
    PwObjectTracker { objects: desk.streams }
    RowLayout {
        width: parent.width; height: 36
        IconButton { glyph: "back"; text: "Controls"; onClicked: desk.host.select("controls") }
        Caption { Layout.fillWidth: true; text: desk.host.sink?.description || "No output"; font.pixelSize: 12 }
        IconButton { glyph: "settings"; text: "Audio devices and routing"; onClicked: desk.host.launch(["kcmshell6","kcm_pulseaudio"]) }
    }
    component Fader: ColumnLayout {
        id: strip
        required property var node
        property var audio: node?.audio ?? null
        property bool app: !!node?.isStream
        property string name: app ? (node?.properties["application.name"] || node?.name || "") : node?.isSink ? "Output" : "Microphone"
        spacing: 6
        IconButton {
            Layout.alignment: Qt.AlignHCenter
            glyph: strip.audio?.muted ? "muted" : strip.app ? "music" : strip.node?.isSink ? "volume" : "mic"
            text: (strip.audio?.muted ? "Unmute " : "Mute ")+strip.name
            tint: strip.audio?.muted ? "#ff453a" : "white"
            enabled: !!strip.audio; onClicked: strip.audio.muted = !strip.audio.muted
        }
        Level {
            Layout.alignment: Qt.AlignHCenter; Layout.fillHeight: true; Layout.preferredWidth: 40
            orientation: Qt.Vertical; thickness: 28; enabled: !!strip.audio
            Accessible.name: strip.name
            to: strip.app ? 1.5 : 1
            value: strip.audio?.muted ? 0 : (strip.audio?.volume || 0)
            onMoved: { strip.audio.muted = false; strip.audio.volume = value }
        }
        TextInput {
            Layout.alignment: Qt.AlignHCenter; color: "white"; font.pixelSize: 13; selectByMouse: true
            text: Math.round((strip.audio?.volume || 0)*100)+(activeFocus ? "" : "%")
            validator: IntValidator { bottom: 0; top: strip.app ? 150 : 100 }
            onActiveFocusChanged: if (activeFocus) selectAll()
            onAccepted: { if (strip.audio) strip.audio.volume = Number(text)/100; desk.forceActiveFocus() }
        }
        Caption { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: "#bbbbbb"; text: strip.name }
    }
    RowLayout {
        y: 48; height: parent.height-y; width: parent.width; spacing: 10
        Fader { node: desk.host.sink; Layout.preferredWidth: 72; Layout.maximumWidth: 72; Layout.fillHeight: true }
        Fader { node: desk.host.mic; visible: !!node; Layout.preferredWidth: 72; Layout.maximumWidth: 72; Layout.fillHeight: true }
        Rectangle { Layout.fillHeight: true; width: 1; color: "#222222" }
        ListView {
            Layout.fillWidth: true; Layout.preferredWidth: 290; Layout.fillHeight: true
            orientation: ListView.Horizontal; clip: true; model: desk.streams
            ScrollBar.horizontal: ScrollBar {}
            delegate: Fader { required property var modelData; node: modelData; width: 96; height: ListView.view.height-6 }
            Caption { anchors.centerIn: parent; visible: !desk.streams.length; text: "No apps playing audio"; color: "#999999" }
        }
    }
}
