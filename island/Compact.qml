import QtQuick
import QtQuick.Layouts

Item {
    id: bar
    required property var host
    property Item leading: null
    property Item trailing: null
    readonly property int agentWidth: agent.width + 20 + (leading ? leading.width + 8 : 0) + (trailing ? trailing.width + 8 : 0)
    readonly property bool agentHovered: agent.visible && agent.hovered
    readonly property bool batteryOnly: agent.visible && host.compactItems.length === 1 && host.compactItems[0] === "battery"
    AgentBadge {
        id: agent
        host: bar.host
        anchors.verticalCenter: parent.verticalCenter
        x: bar.batteryOnly ? 9 : !bar.leading ? (bar.width - width) / 2 :
            bar.width - width - 10 - (bar.trailing ? bar.trailing.width + 4 : 0)
    }
    function resourceText() {
        const m = host.metrics, s = m.sample;
        return ["CPU " + m.percent(s.cpu), "RAM " + m.percent(s.ram), m.watts(s.power), "R " + m.rate(s.read), "↓ " + m.rate(s.down)][host.resourceIndex];
    }
    RowLayout {
        visible: bar.host.reading
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        Glyph {
            visible: bar.host.readingIcon !== "battery"
            name: bar.host.readingIcon
            size: 16
        }
        BatteryRing {
            id: readingGauge
            visible: bar.host.readingIcon === "battery"
            width: 24
            height: width
            metrics: bar.host.metrics
            motion: bar.host.config.motion
        }
        Caption {
            visible: readingGauge.visible
            text: [readingGauge.label, readingGauge.eta].filter(Boolean).join(" · ")
            font.pixelSize: 12
        }
        Item {
            Layout.fillWidth: true
        }
        Rectangle {
            width: 26
            height: 5
            radius: 3
            color: "#454545"
            Rectangle {
                width: parent.width * Math.min(1, bar.host.readingValue)
                height: 5
                radius: 3
                color: readingGauge.visible ? readingGauge.tint : "white"
            }
        }
        Caption {
            text: Math.round(bar.host.readingValue * 100) + "%"
            font.pixelSize: 12
        }
    }
    Item {
        id: lyricSlot
        visible: bar.host.compactMusic && !bar.host.reading
        anchors.verticalCenter: parent.verticalCenter
        x: (bar.leading?.width ?? 21) + 20
        width: Math.max(0, agent.visible ? agent.x - x - 8 : bar.width - x - (bar.trailing?.width ?? 0) - 20)
        height: parent.height - 2
        clip: true
        LiveLine {
            id: currentLine
            objectName: "compactLyric"
            readonly property bool scroll: implicitWidth > lyricSlot.width && bar.host.config.motion && bar.host.playback.playing && !!bar.host.playback.line
            width: scroll ? implicitWidth : parent.width
            height: parent.height
            clock: bar.host.playback
            fallback: clock.caption
            font.pixelSize: Math.min(14, Math.round(bar.height * .39))
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            color: bar.host.playback.line ? "#ffffff" : "#e5e5e9"
            fontSizeMode: scroll ? Text.FixedSize : Text.HorizontalFit
            minimumPixelSize: 11
            function resumeLine() {
                pan.stop();
                x = 0;
                if (scroll && lyricSlot.visible && lyricSlot.width > 0)
                    pan.restart();
            }
            onCaptionChanged: {
                if (bar.visible && bar.host.config.motion)
                    changeLine.restart();
                resumeLine();
            }
            onScrollChanged: resumeLine()
            onVisibleChanged: resumeLine()
            onImplicitWidthChanged: resumeLine()
            Connections {
                target: lyricSlot
                function onWidthChanged() {
                    currentLine.resumeLine();
                }
            }
            SequentialAnimation {
                id: pan
                PauseAnimation {
                    duration: 520
                }
                NumberAnimation {
                    target: currentLine
                    property: "x"
                    to: Math.min(0, lyricSlot.width - currentLine.implicitWidth)
                    duration: Math.max(750, Math.min(4750, (currentLine.implicitWidth - lyricSlot.width) * 18))
                    easing.type: Easing.InOutSine
                }
            }
            ParallelAnimation {
                id: changeLine
                NumberAnimation {
                    target: currentLine
                    property: "opacity"
                    from: .15
                    to: 1
                    duration: 300
                }
                NumberAnimation {
                    target: currentLine
                    property: "y"
                    from: 5
                    to: 0
                    duration: 300
                    easing.type: Easing.OutCubic
                }
            }
        }
        Repeater {
            model: currentLine.scroll ? 2 : 0
            Rectangle {
                id: edgeFade
                required property int index
                width: 11
                height: lyricSlot.height
                x: index ? lyricSlot.width - width : 0
                visible: index ? currentLine.x + currentLine.width > lyricSlot.width + 1 : currentLine.x < -1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: edgeFade.index ? "transparent" : "black"
                    }
                    GradientStop {
                        position: 1
                        color: edgeFade.index ? "black" : "transparent"
                    }
                }
            }
        }
    }
    Repeater {
        id: ends
        onItemAdded: (i, item) => {
            if (i === 0)
                bar.leading = item;
            else
                bar.trailing = item;
        }
        onItemRemoved: (i, item) => {
            if (i === 0)
                bar.leading = null;
            else
                bar.trailing = null;
        }
        model: bar.host.reading ? [] : bar.host.compactItems.slice(0, 2)
        delegate: Row {
            id: status
            required property int index
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            x: index || bar.batteryOnly ? parent.width - width - 10 : 10
            spacing: 7
            Artwork {
                visible: status.modelData === "music"
                width: Math.min(26, bar.height - 10)
                height: width
                radius: 6
                player: bar.host.player
            }
            BatteryRing {
                visible: status.modelData === "battery"
                width: Math.min(28, bar.host.config.barHeight - 4)
                height: width
                metrics: bar.host.metrics
                motion: bar.host.config.motion
            }
            Ring {
                visible: status.modelData === "timer"
                width: 21
                height: 21
                level: bar.host.duration ? bar.host.seconds / bar.host.duration : 1
                tint: bar.host.paused ? "#888" : bar.host.timerMode === 2 ? "#47cafa" : "#bca1ff"
                Glyph {
                    anchors.centerIn: parent
                    name: bar.host.paused ? "pause" : "timer"
                    size: 12
                    tint: parent.tint
                }
            }
            Caption {
                visible: status.modelData === "timer" || status.modelData === "resources"
                width: Math.min(implicitWidth, status.modelData === "resources" ? 92 : bar.host.sessionLabel ? 190 : 110)
                height: 21
                font.pixelSize: 12
                text: status.modelData === "resources" ? bar.resourceText() : bar.host.timeText + (bar.host.sessionLabel ? "   " + bar.host.sessionLabel : "")
                color: status.modelData === "resources" ? "#62dec9" : "#d5c3ff"
            }
        }
    }
}
