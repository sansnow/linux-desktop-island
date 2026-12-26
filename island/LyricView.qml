import QtQuick
import QtQuick.Controls.Basic

Item {
    id: panel
    required property var clock
    required property bool motion
    // Allow reading ahead. Resume following the song after a short scroll break.
    function follow() {
        if (list && list.currentIndex >= 0 && !list.dragging && !returnToNow.running)
            list.positionViewAtIndex(list.currentIndex, ListView.Center);
    }
    Timer {
        id: returnToNow
        interval: 3200
        onTriggered: panel.follow()
    }
    ListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 9
        cacheBuffer: 220
        model: panel.clock.lines
        currentIndex: panel.clock.current
        topMargin: panel.clock.synced ? height * .39 : 4
        bottomMargin: topMargin
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: panel.motion ? 220 : 0
        highlightMoveVelocity: -1
        preferredHighlightBegin: height * .38
        preferredHighlightEnd: height * .62
        highlightRangeMode: panel.clock.synced && !returnToNow.running ? ListView.ApplyRange : ListView.NoHighlightRange
        onMovementStarted: returnToNow.restart()
        onMovementEnded: returnToNow.restart()
        onModelChanged: resetPosition.restart()
        Timer {
            id: resetPosition
            interval: 1
            onTriggered: {
                if (!list.count)
                    return;
                if (list.currentIndex < 0)
                    list.positionViewAtBeginning();
                else
                    panel.follow();
            }
        }
        ScrollBar.vertical: ScrollBar {
            width: 3
        }
        delegate: Item {
            id: verse
            required property var modelData
            required property int index
            readonly property bool active: ListView.isCurrentItem
            readonly property bool actionable: modelData.time >= 0 && panel.clock.seekable
            width: list.width - 6
            height: label.implicitHeight
            opacity: active || hover.hovered || !panel.clock.synced ? 1 : Math.abs(index - list.currentIndex) <= 1 ? .58 : .32
            Behavior on opacity {
                NumberAnimation {
                    duration: panel.motion ? 170 : 0
                }
            }
            HoverHandler {
                id: hover
                cursorShape: verse.actionable ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
            TapHandler {
                enabled: verse.actionable
                onTapped: {
                    returnToNow.stop();
                    panel.clock.seek(verse.modelData.time);
                    panel.follow();
                }
            }
            Text {
                id: label
                width: parent.width
                wrapMode: Text.Wrap
                font.pixelSize: panel.width > 290 ? 18 : 16
                font.weight: Font.DemiBold
                textFormat: Text.PlainText
                color: verse.active && verse.modelData.words?.length ? "#88ffffff" : "white"
                text: verse.modelData.line || "•••"
            }
            Text {
                visible: verse.active && !!verse.modelData.words?.length
                width: label.width
                wrapMode: Text.Wrap
                font: label.font
                textFormat: Text.PlainText
                color: "white"
                text: visible ? verse.modelData.words.filter(w => w.time <= panel.clock.position).map(w => w.word).join("") : ""
            }
        }
    }
    Column {
        visible: !list.count
        spacing: 10
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "lyrics"
            size: 25
            tint: "#bebfc9"
        }
        Caption {
            text: panel.clock.status
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        Chip {
            visible: !panel.clock.loading && panel.clock.wanted && panel.clock.result.status !== "instrumental"
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Try again"
            implicitHeight: 27
            onClicked: panel.clock.retry()
        }
    }
}
