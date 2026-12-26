import QtQuick
import QtQuick.Controls.Basic

Item {
    id: dial
    objectName: "dial"
    required property var host
    readonly property bool stopwatch: host.timerMode === 2
    readonly property color accent: stopwatch ? "#4ed4fc" : "#c4a6ff"
    property int unit: 1
    readonly property int total: host.timing ? host.seconds : stopwatch ? 0 : host.minutes * 60 + (host.timerMode === 0 ? host.extraSeconds : 0)
    readonly property int amount: Math.floor(total / [3600, 60, 1][unit]) % (unit === 0 ? 24 : 60)
    function adjust(n) {
        if (host.timing || stopwatch)
            return;
        host.timerMode = 0;
        const next = Math.max(0, Math.min(86399, total + n * [3600, 60, 1][unit]));
        host.minutes = Math.floor(next / 60);
        host.extraSeconds = next % 60;
    }
    function start() {
        if (!host.timing)
            host.begin();
        else if (host.paused)
            host.resume();
        else
            host.paused = true;
    }
    Item {
        width: 256
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        Canvas {
            id: wheel
            width: 116
            height: parent.height
            property int value: dial.amount
            onValueChanged: requestPaint()
            Connections {
                target: dial
                function onAccentChanged() {
                    wheel.requestPaint();
                }
                function onUnitChanged() {
                    wheel.requestPaint();
                }
            }
            onPaint: {
                const c = getContext("2d");
                c.reset();
                c.save();
                c.translate(207, height / 2);
                c.lineWidth = 20;
                c.strokeStyle = dial.stopwatch ? "#104562" : "#8255e5";
                c.beginPath();
                c.arc(0, 0, 164, Math.PI - .62, Math.PI + .62);
                c.stroke();
                c.strokeStyle = dial.accent;
                c.beginPath();
                c.arc(0, 0, 164, Math.PI - .62, Math.PI);
                c.stroke();
                c.font = "10px sans-serif";
                c.textAlign = "center";
                c.textBaseline = "middle";
                for (let i = -11; i <= 11; i++) {
                    c.save();
                    c.rotate(i * .059);
                    const v = (value + i + 120) % (dial.unit === 0 ? 24 : 60);
                    c.fillStyle = i === 0 ? "#fff" : v % 3 ? "#555" : "#999";
                    c.fillRect(-149, 0, v % 3 ? 6 : 13, 1);
                    if (!(i % 3))
                        c.fillText(String(v).padStart(2, "0"), -187, 0);
                    c.restore();
                }
                c.fillStyle = "white";
                c.fillRect(-181, -1, 49, 2);
                c.beginPath();
                c.moveTo(-151, 0);
                c.lineTo(-144, -4);
                c.lineTo(-144, 4);
                c.fill();
                c.restore();
                const gradient = c.createLinearGradient(0, 0, 0, height);
                gradient.addColorStop(0, "black");
                gradient.addColorStop(.13, "transparent");
                gradient.addColorStop(.87, "transparent");
                gradient.addColorStop(1, "black");
                c.fillStyle = gradient;
                c.fillRect(0, 0, width, height);
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.SizeVerCursor
                property real last
                onPressed: e => last = e.y
                onPositionChanged: e => {
                    if (pressed) {
                        let n = Math.trunc((last - e.y) / 8);
                        if (n) {
                            dial.adjust(n);
                            last -= 8 * n;
                        }
                    }
                }
                onWheel: e => dial.adjust(Math.sign(e.angleDelta.y))
            }
        }
        Item {
            x: 99
            width: 155
            height: parent.height
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                y: 4
                Repeater {
                    model: ["Timer", "Stopwatch"]
                    AbstractButton {
                        id: mode
                        required property int index
                        required property string modelData
                        implicitWidth: label.implicitWidth
                        implicitHeight: 25
                        HandCursor {}
                        enabled: !dial.host.timing
                        contentItem: Caption {
                            id: label
                            text: mode.modelData
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: mode.index === Number(dial.stopwatch) ? "white" : "#999"
                        }
                        background: Item {
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 2
                                visible: mode.index === Number(dial.stopwatch)
                                color: dial.accent
                            }
                        }
                        onClicked: {
                            dial.host.timerMode = index ? 2 : 0;
                            dial.unit = index ? 2 : 1;
                        }
                    }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 34
                visible: !dial.host.timing && !dial.stopwatch
                Repeater {
                    model: ["Hr", "Min", "Sec"]
                    AbstractButton {
                        required property int index
                        required property string modelData
                        width: 42
                        height: 23
                        HandCursor {}
                        background: Rectangle {
                            radius: 12
                            color: parent.index === dial.unit ? "#272033" : "transparent"
                        }
                        contentItem: Caption {
                            text: modelData
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: 12
                            color: index === dial.unit ? dial.accent : "#bbb"
                        }
                        onClicked: dial.unit = index
                    }
                }
            }
            Caption {
                width: parent.width
                y: 38
                visible: dial.host.timing || dial.stopwatch
                text: dial.host.sessionLabel || (dial.stopwatch ? "Elapsed" : "Remaining")
                color: dial.accent
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
            }
            Rectangle {
                y: 63
                width: parent.width
                height: 46
                radius: 23
                color: "#1c1c1f"
                border.color: "#343439"
                Caption {
                    anchors.centerIn: parent
                    font.pixelSize: dial.total >= 3600 ? 25 : 34
                    font.weight: Font.Medium
                    text: (dial.total >= 3600 ? String(Math.floor(dial.total / 3600)).padStart(2, "0") + ":" : "") + dial.host.formatTime(dial.total % 3600)
                }
            }
            Row {
                y: 124
                spacing: 7
                anchors.horizontalCenter: parent.horizontalCenter
                Orb {
                    width: 34
                    height: 34
                    glyph: dial.host.timing || dial.stopwatch ? "reset" : "more"
                    text: glyph === "more" ? "Presets and Pomodoro" : "Reset"
                    onClicked: {
                        if (glyph === "more")
                            presets.popup();
                        else {
                            dial.host.stop();
                            if (!dial.stopwatch)
                                dial.host.begin();
                        }
                    }
                }
                AbstractButton {
                    id: start
                    width: dial.host.timing && !dial.stopwatch ? 38 : 94
                    height: 38
                    HandCursor {}
                    enabled: dial.stopwatch || dial.host.timing || dial.total > 0
                    opacity: enabled ? 1 : .45
                    background: Rectangle {
                        radius: 20
                        color: start.hovered ? Qt.lighter(dial.accent, 1.15) : dial.accent
                    }
                    contentItem: Item {
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                name: dial.host.timing && !dial.host.paused ? "pause" : "play"
                                size: 13
                                tint: "black"
                            }
                            Caption {
                                visible: start.width > 40
                                text: !dial.host.timing ? "Start" : dial.host.paused ? "Resume" : "Pause"
                                font.pixelSize: 13
                                font.bold: true
                                color: "black"
                            }
                        }
                    }
                    onClicked: dial.start()
                }
                Orb {
                    width: 34
                    height: 34
                    visible: dial.host.timing && !dial.stopwatch
                    glyph: "close"
                    text: "Cancel"
                    onClicked: dial.host.stop()
                }
            }
            IslandMenu {
                id: presets
                motion: dial.host.config.motion
                onVisibleChanged: dial.host.dialogOpen = visible
                Instantiator {
                    model: [1, 5, 10, 15, 25, 30, 60]
                    delegate: ActionMenuItem {
                        required property int modelData
                        text: modelData + " min"
                        onTriggered: {
                            dial.host.timerMode = 0;
                            dial.host.minutes = modelData;
                            dial.host.extraSeconds = 0;
                        }
                    }
                    onObjectAdded: (index, item) => presets.insertItem(index, item)
                    onObjectRemoved: (index, item) => presets.removeItem(item)
                }
                ActionMenuItem {
                    text: "Named Pomodoro…"
                    onTriggered: {
                        dial.host.timerMode = 1;
                        dial.host.minutes = 25;
                        dial.host.select("timer");
                    }
                }
            }
        }
    }
}
