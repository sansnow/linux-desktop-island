import QtQuick
import Quickshell
import QtQuick.Controls.Basic

Button {
    id: button
    property bool accent: false
    implicitHeight: 34
    implicitWidth: Math.max(34, label.implicitWidth + 22)
    opacity: enabled ? 1 : .42
    contentItem: Text {
        id: label
        text: button.text
        textFormat: Text.PlainText
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: button.accent ? "#000000" : "#f4f6ff"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        Behavior on color { enabled: QsWindow.window?.animationsEnabled ?? true; ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
        radius: 11
        color: button.down ? "#505050" : button.accent ? (button.hovered ? "#eeeeee" : "#ffffff") : button.hovered ? "#303030" : "#191919"
        border.color: button.visualFocus ? "white" : "transparent"
    }
    HandCursor {}
}
