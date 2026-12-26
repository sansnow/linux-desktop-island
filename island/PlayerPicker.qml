import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: picker
    required property var host
    required property bool opened
    property bool queueButton: true
    enabled: opened
    visible: opened || opacity > 0
    opacity: opened ? 1 : 0
    scale: 0.94 + 0.06 * opacity
    transformOrigin: Item.Top
    Behavior on opacity {
        enabled: picker.host.config.motion
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }
    signal dismiss
    color: "#17171a"
    radius: 18
    border.color: "#363639"
    z: 5
    focus: opened
    Keys.onEscapePressed: event => {
        event.accepted = true;
        dismiss();
    }
    onOpenedChanged: if (opened) {
        forceActiveFocus();
        if (host.playerId)
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
    }
    MouseArea {
        anchors.fill: parent
    }
    RowLayout {
        x: 12
        y: 3
        width: parent.width - 18
        height: 26
        Caption {
            text: "Playback source"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: "#bdbdc6"
            Layout.fillWidth: true
        }
        Orb {
            glyph: "close"
            text: "Close player list"
            size: 11
            implicitHeight: 22
            implicitWidth: 22
            fill: "#29292d"
            onClicked: picker.dismiss()
        }
    }
    ListView {
        id: list
        x: 6
        y: 32
        width: parent.width - 12
        height: parent.height - y - (picker.queueButton ? 36 : 6)
        model: picker.visible ? [null, ...picker.host.players] : []
        currentIndex: Math.max(0, model.findIndex(p => p?.dbusName === picker.host.playerId))
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            width: 3
        }
        delegate: AbstractButton {
            id: source
            required property var modelData
            required property int index
            property bool selected: ListView.isCurrentItem
            width: list.width
            height: Math.min(34, Math.max(28, Math.floor((list.height - 4) / 3)))
            text: modelData?.identity || "Automatic"
            objectName: "source" + index
            HandCursor {}
            onClicked: {
                picker.host.playerId = modelData?.dbusName || "";
                picker.dismiss();
            }
            background: Rectangle {
                radius: 10
                Behavior on color {
                    enabled: picker.host.config.motion
                    ColorAnimation { duration: 300; easing.type: Easing.OutCubic }
                }
                color: source.down ? "#414146" : source.hovered || source.visualFocus ? "#36363c" : source.selected ? "#2a2a30" : "transparent"
            }
            contentItem: RowLayout {
                spacing: 8
                Item {
                    Layout.leftMargin: 7
                    width: 17
                    height: 17
                    Image {
                        id: icon
                        anchors.fill: parent
                        sourceSize: Qt.size(32, 32)
                        source: source.modelData?.desktopEntry ? Quickshell.iconPath(source.modelData.desktopEntry, true) : ""
                    }
                    Glyph {
                        anchors.centerIn: parent
                        visible: icon.status !== Image.Ready
                        name: source.index ? "music" : "waves"
                        size: 14
                        tint: source.index ? "#b7b7c4" : "#9cbbff"
                    }
                }
                Caption {
                    Layout.fillWidth: true
                    text: source.text
                    font.pixelSize: 12
                    font.weight: source.selected ? Font.DemiBold : Font.Medium
                }
                Glyph {
                    visible: !!source.modelData?.isPlaying
                    name: "waves"
                    size: 13
                    tint: "#62e2ad"
                }
                Glyph {
                    Layout.rightMargin: 7
                    name: "check"
                    size: 14
                    opacity: source.selected ? 1 : 0
                }
            }
        }
    }
    AbstractButton {
        visible: picker.queueButton
        x: 7
        y: parent.height - 33
        width: parent.width - 14
        height: 28
        HandCursor {}
        background: Rectangle {
            radius: 10
            Behavior on color {
                enabled: picker.host.config.motion
                ColorAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
            color: parent.hovered ? "#303036" : "transparent"
        }
        contentItem: RowLayout {
            Glyph {
                Layout.leftMargin: 7
                name: "grid"
                size: 14
                tint: "#a6a6ad"
            }
            Caption {
                Layout.fillWidth: true
                text: "Full player and queue"
                font.pixelSize: 12
                color: "#d8d8df"
            }
            Glyph {
                Layout.rightMargin: 7
                name: "external"
                size: 12
                tint: "#aaaab3"
            }
        }
        onClicked: {
            picker.dismiss();
            picker.host.select("music");
        }
    }
}
