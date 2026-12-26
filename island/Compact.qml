import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

Item {
    id: bar
    required property var host
    readonly property var battery: UPower.displayDevice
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
            name: bar.host.readingIcon
            size: 16
        }
        Caption {
            visible: bar.host.readingIcon === "battery"
            text: UPower.onBattery ? "On battery" : "Charging"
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
                color: bar.host.readingIcon === "battery" ? "#36d76d" : "white"
            }
        }
        Caption {
            text: Math.round(bar.host.readingValue * 100) + "%"
            font.pixelSize: 12
        }
    }
    Repeater {
        model: bar.host.reading ? [] : bar.host.compactItems.slice(0, 2)
        delegate: Row {
            id: status
            required property int index
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            x: index ? parent.width - width - 10 : 10
            spacing: 7
            Artwork {
                visible: status.modelData === "music"
                width: 21
                height: 21
                player: bar.host.player
            }
            Ring {
                visible: status.modelData === "timer" || status.modelData === "battery"
                width: 21
                height: 21
                property bool cell: status.modelData === "battery"
                level: cell ? bar.battery?.percentage || 0 : bar.host.duration ? bar.host.seconds / bar.host.duration : 1
                tint: cell ? UPower.onBattery ? "white" : "#39d980" : bar.host.paused ? "#888" : bar.host.timerMode === 2 ? "#47cafa" : "#bca1ff"
                Caption {
                    visible: parent.cell
                    anchors.centerIn: parent
                    font.pixelSize: 8
                    text: Math.round(parent.level * 100)
                }
                Glyph {
                    visible: !parent.cell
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
