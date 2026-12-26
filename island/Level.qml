import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Widgets

Slider {
    id: bar
    HandCursor {}
    property color tint: "white"
    property int thickness: 8
    implicitHeight: 28
    wheelEnabled: true
    stepSize: 0.01
    padding: 0
    background: Item {
        ClippingRectangle {
            anchors.centerIn: parent
            width: bar.vertical ? bar.thickness : parent.width
            height: bar.vertical ? parent.height : bar.thickness
            radius: bar.thickness / 2
            color: "#373737"
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width * (bar.vertical ? 1 : bar.position)
                height: parent.height * (bar.vertical ? bar.position : 1)
                color: bar.value > 1 && bar.to === 1.5 ? "#ff9f0a" : bar.tint
            }
            Rectangle {
                visible: bar.vertical && bar.to > 1
                width: parent.width; height: 1; color: "#80000000"
                y: parent.height * (1-1/bar.to)
            }
        }
    }
    handle: Item {}
}
