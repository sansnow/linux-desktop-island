// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from Vorssaint's NotchControlsView and NotchMusicControlsView.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

Column {
    id: root
    required property var host
    readonly property var player: host.player
    readonly property var audio: host.sink?.audio ?? null
    property int displayIndex: 0

    IslandMenu {
        id: devices
        onVisibleChanged: root.host.dialogOpen = visible
        motion: root.host.config.motion
        Instantiator {
            model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
            delegate: ActionMenuItem {
                required property var modelData
                text: modelData?.description || modelData?.name || ""
                checked: modelData === root.host.sink
                onTriggered: Pipewire.preferredDefaultAudioSink = modelData
            }
            onObjectAdded: (index, object) => devices.insertItem(index, object)
            onObjectRemoved: (index, object) => devices.removeItem(object)
        }
    }
    Row {
        width:parent.width;spacing:10
        Rectangle {
            height:96;width:parent.width-170;radius:18;color:"#111111"
            MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.host.select("music")}
            Artwork { x:12;y:12;width:72;height:72;player:root.player }
            Column {
                x:96;y:12;width:parent.width-108;spacing:2
                Caption {width:parent.width;font.pixelSize:13;font.weight:Font.DemiBold;text:root.player?.trackTitle || "Nothing Playing"}
                Caption {width:parent.width;font.pixelSize:11;color:"#a1a1a6";text:root.player?.trackArtist || root.player?.identity || "Play music to see it here."}
                Transport {player:root.player;compact:true}
            }
        }
        Rectangle {
            height:96;width:160;radius:18;color:"#111111"
            Column {
                x:12;y:17;spacing:6
                Row {
                    spacing:8
                    IconButton {width:18;size:15;enabled:!!root.audio;glyph:root.audio?.muted?"muted":"volume";text:root.audio?.muted?"Unmute":"Mute";onClicked:root.audio.muted=!root.audio.muted}
                    Level {id:vol;width:48;height:28;thickness:19;enabled:!!root.audio;value:root.audio?.muted?0:root.audio?.volume || 0;onMoved:{root.audio.muted=false;root.audio.volume=value}}
                    AbstractButton {width:54;height:28;HandCursor{} contentItem:Caption {font.pixelSize:12;text:Math.round(vol.value*100)+"%  ⌄"}onClicked:devices.popup()}
                }
                Repeater {
                    model:root.host.light.displays
                    Row {
                        required property var model
                        required property int index
                        visible:index===root.displayIndex;spacing:8
                        Glyph {name:"sun";size:18;anchors.verticalCenter:parent.verticalCenter}
                        Level {id:level;width:48;height:28;thickness:19;value:model.brightness/Math.max(1,model.maxBrightness);onMoved:root.host.light.setBrightness(model.displayName,Math.max(1,Math.round(value*model.maxBrightness)))}
                        Caption {height:28;font.pixelSize:12;text:Math.round(level.value*100)+"%"}
                    }
                }
            }
        }
    }
    Item { height: 10; width: 1 }
    Row {
        spacing: 8
        Repeater {
            model: [["mixer","Volume mixer"],["awake","Keep awake"],["timer","Timer"],["calendar","Calendar"]]
            AbstractButton {
                HandCursor {}
                id: tile
                required property var modelData
                property bool lit: modelData[0] === "awake" ? root.host.awake : modelData[0] === "timer" && root.host.timing
                width: (root.width-24)/4; height: 74
                text: modelData[1]
                onClicked: modelData[0] === "awake" ? root.host.awake = !root.host.awake : root.host.select(modelData[0])
                background: Rectangle { color: tile.hovered || tile.visualFocus ? "#161616" : "transparent"; radius: 14 }
                contentItem: Column {
                    spacing: 4; topPadding: 2
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: tile.lit ? "#ff9f0a" : "#141414"; width: 40; height: 40; radius: 20
                        Glyph { name: tile.modelData[0]; anchors.centerIn: parent; size: 18; tint: tile.lit ? "black" : "#dedede" }
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.lit && tile.modelData[0] === "timer" ? root.host.timeText : tile.text
                        font.pixelSize: 11; font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
