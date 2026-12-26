import QtQuick
import Quickshell

IconButton {
    id: orb
    property color fill: "#171718"
    implicitWidth: 26
    implicitHeight: 26
    size: 14
    background: Rectangle {
        radius: height / 2
        color: orb.down ? "#525256" : orb.hovered || orb.visualFocus ? Qt.lighter(orb.fill, 1.9) : orb.fill
        Behavior on color {
            enabled: QsWindow.window?.animationsEnabled ?? true
            ColorAnimation {
                duration: 300
            }
        }
    }
}
