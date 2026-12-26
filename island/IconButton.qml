import QtQuick
import QtQuick.Controls.Basic
import Quickshell

AbstractButton {
    id: btn
    required property string glyph
    property color tint: "white"
    property int size: 17
    implicitWidth: 28; implicitHeight: 28
    opacity: enabled ? 1 : 0.33
    property int tipSide: 0
    property bool tipBelow: false
    property string tipShortcut: ""
    readonly property bool wantsTip: visible && enabled && !down && text.length > 0 && (hovered || visualFocus)
    onWantsTipChanged: {
        const tip = QsWindow.window?.islandTip
        if (wantsTip) tip?.request(btn)
        else tip?.dismiss(btn)
    }
    HandCursor {}
    background: Rectangle {
        Behavior on color { enabled: QsWindow.window?.animationsEnabled ?? true; ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
        radius: 10
        color: btn.down ? "#404040" : btn.hovered || btn.visualFocus ? "#282828" : "transparent"
    }
    contentItem: Item {
        Glyph { anchors.centerIn: parent; name: btn.glyph; size: btn.size; tint: btn.tint }
    }
}
