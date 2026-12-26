import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
Item {
    id: face
    required property var host
    readonly property color orange: "#ff9f0a"
    RowLayout {
        width: parent.width; height: 36
        Repeater {
            model: ["Timer","Pomodoro","Stopwatch"]
            AbstractButton {
                HandCursor {}
                required property int index
                required property string modelData
                visible: !face.host.timing
                implicitWidth: name.width+18; implicitHeight: 28
                background: Rectangle { color: face.host.timerMode === index ? "#303030" : parent.hovered ? "#161616" : "transparent"; radius: 14 }
                Caption { id: name; anchors.centerIn: parent; text: modelData; font.pixelSize: 12 }
                onClicked: { face.host.extraSeconds = 0; face.host.timerMode = index; face.host.minutes = index === 1 ? 25 : 15 }
            }
        }
        Caption {
            visible: face.host.timing
            text: ["Timer",(face.host.phase%2 ? "Break" : "Focus")+"   "+(Math.floor(face.host.phase/2)+1)+"/4","Stopwatch"][face.host.timerMode]
            color: face.orange
        }
        Item { Layout.fillWidth: true }
        AbstractButton {
            HandCursor {}
            implicitWidth: 66; implicitHeight: 28
            background: Rectangle { color: parent.hovered ? "#583605" : "#2e1c02"; radius: 14 }
            Caption { anchors.centerIn: parent; color: face.orange; font.pixelSize: 12; text: !face.host.timing ? "Start" : face.host.paused ? "Resume" : "Pause" }
            onClicked: { if (!face.host.timing) face.host.begin(); else if (face.host.paused) face.host.resume(); else face.host.paused = true }
        }
        IconButton { visible: face.host.timing; glyph: "close"; text: "Cancel"; onClicked: face.host.stop() }
    }
    TextField {
        id: session
        objectName: "pomodoroName"
        visible: face.host.timerMode === 1
        y: 43; width: parent.width; height: 34
        text: face.host.pomodoroName
        maximumLength: 64; leftPadding: 12; rightPadding: 12
        font.pixelSize: 13; color: "white"; placeholderTextColor: "#999999"
        placeholderText: "Session name (optional)"
        background: Rectangle {
            radius: 11; color: "#161616"
            border.color: session.activeFocus ? face.orange : "transparent"
        }
        onTextEdited: face.host.pomodoroName = text
        onAccepted: {
            if (!face.host.timing) face.host.begin()
            face.forceActiveFocus()
        }
    }
    RowLayout {
        y: session.visible ? 88 : 48; width: parent.width; height: 82; spacing: 12
        Item {
            id: ruler
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            visible: !face.host.timing && face.host.timerMode !== 2
            function move(n) { face.host.minutes = Math.max(1,Math.min(180,n)) }
            Repeater {
                model: 33
                Item {
                    required property int index
                    property int minute: face.host.minutes+index-16
                    x: ruler.width/2+(index-16)*9; y: 38
                    visible: minute > 0 && minute <= 180
                    Rectangle { anchors.centerIn: parent; height: index === 16 ? 44 : minute%5 ? 13 : 26; width: 2; radius: 1; color: index === 16 ? face.orange : "#737373" }
                    Caption { anchors.horizontalCenter: parent.horizontalCenter; y: 24; font.pixelSize: 10; text: minute; visible: minute%5 === 0 && parent.x > 10 && parent.x < ruler.width-10; color: "#999999" }
                }
            }
            MouseArea {
                anchors.fill: parent
                property real start
                property int initial
                onPressed: e => { start = e.x; initial = face.host.minutes }
                onPositionChanged: e => { if (pressed) ruler.move(initial+Math.round((start-e.x)/9)) }
                onReleased: e => { if (Math.abs(e.x-start)<3) ruler.move(initial+Math.round((e.x-width/2)/9)) }
                onWheel: e => ruler.move(face.host.minutes+Math.sign(e.angleDelta.y || -e.angleDelta.x))
            }
        }
        Caption {
            Layout.fillWidth: !ruler.visible; horizontalAlignment: Text.AlignHCenter
            text: face.host.timing ? face.host.timeText : face.host.timerMode === 2 ? "00:00" : face.host.formatTime(face.host.minutes*60+(face.host.timerMode===0?face.host.extraSeconds:0))
            font.pixelSize: ruler.visible ? 26 : 48; font.weight: Font.Medium
        }
    }
    Caption { visible: face.host.timerMode === 1; y: 180; text: "4 sessions     ·     5 min break     ·     15 min long break"; color: "#999999"; font.pixelSize: 12 }
}
