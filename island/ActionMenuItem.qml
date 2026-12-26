import QtQuick
import QtQuick.Controls.Basic

MenuItem {
    id: entry
    property string glyph: ""
    property bool selected: checked
    property bool motion: menu?.motion ?? true
    implicitHeight: 32
    implicitWidth: Math.min(340, label.implicitWidth + leftPadding + rightPadding)
    leftPadding: glyph ? 34 : 11
    rightPadding: 32
    hoverEnabled: true
    opacity: enabled ? 1 : 0.4
    HandCursor {}
    contentItem: Caption {
        id: label
        text: entry.text
        font.pixelSize: 13
        font.weight: entry.selected ? Font.DemiBold : Font.Medium
        color: entry.selected || entry.highlighted ? "#ffffff" : "#d8d8df"
    }
    Glyph {
        visible: !!entry.glyph
        name: entry.glyph
        size: 15
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        tint: entry.selected ? "#c0b4ff" : "#aaaab5"
    }
    indicator: Glyph {
        name: "check"
        size: 15
        tint: "#c0b4ff"
        x: entry.width - width - 11
        y: (entry.height - height) / 2
        visible: entry.selected
    }
    background: Rectangle {
        radius: 10
        color: entry.down ? "#484851" : entry.hovered || entry.highlighted ? "#36363c" : entry.selected ? "#2b2935" : "transparent"
        Behavior on color {
            enabled: entry.motion
            ColorAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
}
