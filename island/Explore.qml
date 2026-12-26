// SPDX-License-Identifier: GPL-3.0-or-later
// Port of the section gallery, with Ctrl+Alt in place of Option+Command.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
Item {
    id: grid
    required property var host
    property var matches: host.modules.filter(m => m[1].toLowerCase().includes(query.text.toLowerCase()))
    property int cursor: 0
    function choose(m) { if (m) host.select(m[3] || m[0]) }
    Row {
        x:34; y:-48; height:36

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            height: 28; width: query.text || hover.hovered ? 150 : 28
            Behavior on width { NumberAnimation { duration: 300 } }
            radius: 14; color: "#171717"; clip: true
            HoverHandler { id: hover }
            Glyph { x: 7; y: 7; name: "search"; size: 14 }
            TextField {
                id: query
                x: 24; width: parent.width-24; height: 28; padding: 4
                visible: true; color: "white"; background: null; placeholderText: "Search"
                placeholderTextColor: "#999999"; font.pixelSize: 12
                Component.onCompleted: forceActiveFocus()
                onTextChanged: grid.cursor = 0
                onAccepted: grid.choose(grid.matches[grid.cursor])
                Keys.onPressed: event => {
                    const d = ({[Qt.Key_Up]:-5,[Qt.Key_Down]:5,[Qt.Key_Left]:-1,[Qt.Key_Right]:1})[event.key]
                    if (d) { grid.cursor = Math.max(0,Math.min(grid.matches.length-1,grid.cursor+d)); event.accepted = true }
                }
            }
        }
    }
    property int first: 0
    onMatchesChanged: first = 0
    onCursorChanged: if(cursor >= (first+3)*5) first++; else if(cursor < first*5) first--
    Column {
        visible:grid.matches.length>15; anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;spacing:5
        Repeater { model:2; AbstractButton {
            required property int index
            width:12;height:12;HandCursor {}
            background:Item { Rectangle { anchors.centerIn:parent;width:6;height:6;radius:3;color:parent.parent.index===grid.first?"white":"#555" } }
            onClicked:grid.first=index
        } }
    }
    Item {
        anchors.fill:parent;clip:true
        WheelHandler { onWheel:e=>grid.first=grid.matches.length>15 && e.angleDelta.y<0 ? 1 : 0 }
    GridLayout {
        y: -94*grid.first; width: parent.width-12
        Behavior on y {NumberAnimation{duration:300;easing.type:Easing.OutCubic}}
        columns: 5; columnSpacing: 8; rowSpacing: 8
        Repeater {
            model: grid.matches
            AbstractButton {
                HandCursor {}
                id: tile
                required property int index
                required property var modelData
                Layout.preferredWidth: (grid.width-44)/5; Layout.preferredHeight: 86
                onHoveredChanged: if (hovered && index >= grid.first*5 && index < (grid.first+3)*5) grid.cursor = index
                text: modelData[1]
                background: Rectangle {
                    radius: 16; color: tile.index === grid.cursor ? "#1f1f1f" : "#0c0c0c"
                    border.color: tile.index === grid.cursor ? "#8c8c8c" : "#161616"
                    Caption {
                        x: parent.width-19; y: 4; font.pixelSize: 12; text: "✓"
                        visible: (tile.modelData[3] || tile.modelData[0]) === grid.host.lastPage
                    }
                }
                contentItem: Column {
                    topPadding: 7; spacing: 6
                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter; name: tile.modelData[0]; size: 23
                        tint: ({music:"#ff375f",calendar:"#ff453a",timer:"#ff9f0a"})[name] ?? "#dadada"
                    }
                    Caption { anchors.horizontalCenter: parent.horizontalCenter; height: 25; font.pixelSize: 11; text: tile.text }
                    Caption { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 10; color: "#999999"; text: "Ctrl+Alt+"+tile.modelData[2] }
                }
                onClicked: grid.choose(modelData)
            }
        }
    }
    }
    Caption { anchors.centerIn: parent; visible: !grid.matches.length; text: "No results" }
}
