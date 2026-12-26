import QtQuick
import Quickshell.Widgets

Item {
    id: icon
    required property int provider
    implicitWidth: 20
    implicitHeight: width
    ClippingRectangle {
        visible: icon.provider === 0
        anchors.fill: parent
        radius: width * .32
        color: "white"
        Image {
            anchors.fill: parent
            source: "codex.png"
            mipmap: true
        }
    }
    Glyph {
        visible: icon.provider === 1
        name: "claude"
        tint: "#ffa578"
        size: icon.width
    }
}
