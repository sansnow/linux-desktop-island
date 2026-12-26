import QtQuick
import Quickshell.Services.Mpris

Row {
    id: row
    required property var player
    property bool compact: false
    spacing: compact ? 10 : 16
    component Key: IconButton {
        width: row.compact ? 32 : 44; height: row.compact ? 36 : 44
        size: row.compact ? 16 : 24
    }
    Key {
        visible: !row.compact
        glyph: "shuffle"; text: "Shuffle"; size: 18
        enabled: !!row.player?.shuffleSupported
        tint: row.player?.shuffle ? "white" : "#808080"
        onClicked: row.player.shuffle = !row.player.shuffle
    }
    Key { glyph: "previous"; text: "Previous"; enabled: !!row.player?.canGoPrevious; onClicked: row.player.previous() }
    Key {
        width:height
        background:Rectangle { radius:width/2;color:parent.hovered?"#dddddd":"white" }
        tint:"black"
        glyph: row.player?.isPlaying ? "pause" : "play"
        text: row.player?.isPlaying ? "Pause" : "Play"
        enabled: !!row.player?.canTogglePlaying; onClicked: row.player.togglePlaying()
    }
    Key { glyph: "next"; text: "Next"; enabled: !!row.player?.canGoNext; onClicked: row.player.next() }
    Key {
        visible: !row.compact
        glyph: "repeat"; text: "Repeat"; size: 18
        enabled: !!row.player?.loopSupported
        tint: row.player?.loopState ? "white" : "#808080"
        onClicked: row.player.loopState = (row.player.loopState + 1) % 3
        Caption { anchors.centerIn: parent; text: "1"; font.pixelSize: 8; visible: row.player?.loopState === MprisLoopState.Track }
    }
}
