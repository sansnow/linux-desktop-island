import QtQuick
import Quickshell
import Quickshell.Widgets

ClippingRectangle {
    id: art
    required property var player
    color: "black"
    radius: width * 0.19
    Image {
        id: cover
        anchors.fill: parent
        source: art.player?.trackArtUrl || ""
        asynchronous: true
        sourceSize: Qt.size(160,160)
        fillMode: Image.PreserveAspectCrop
    }
    Image {
        id: fallback
        visible: cover.status !== Image.Ready
        anchors.fill: parent; anchors.margins: art.width*.14
        source: art.player?.desktopEntry ? Quickshell.iconPath(art.player.desktopEntry, true) : ""
    }
    Glyph {
        visible: fallback.visible && fallback.status !== Image.Ready
        anchors.centerIn: parent; name: "music"; tint: "#858585"; size: Math.round(parent.width*.4)
    }
    Rectangle { anchors.fill: parent; radius: art.radius; color: "transparent"; border.color: "#20ffffff" }
}
