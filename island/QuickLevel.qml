import QtQuick
import QtQuick.Layouts

Rectangle {
    id: pill
    required property string glyph
    required property string label
    required property real amount
    required property color accent
    signal activate()
    signal adjust(real level)
    implicitWidth: 82
    implicitHeight: 26
    Layout.minimumWidth: 54
    Layout.preferredWidth: 82
    radius: 13
    color: level.hovered || level.pressed ? "#303035" : "#19191c"
    IconButton {
        width: 26
        height: 26
        size: 14
        tint: pill.accent
        glyph: pill.glyph
        text: pill.label + " · " + Math.round(pill.amount * 100) + "%"
        onClicked: pill.activate()
    }
    Level {
        id: level
        anchors.fill: parent
        anchors.leftMargin: 27
        anchors.rightMargin: 9
        thickness: 6
        tint: pill.accent
        value: pill.amount
        Accessible.name: pill.label
        onMoved: pill.adjust(value)
    }
}
