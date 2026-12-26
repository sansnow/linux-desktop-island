import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

Rectangle {
    id: week
    color: "#111113"
    radius: 19
    border.color: "#242428"
    required property var host
    property date day: new Date()
    function shift(n) {
        return new Date(day.getFullYear(), day.getMonth(), day.getDate() + n, 12);
    }
    RowLayout {
        x: 12
        y: 5
        width: parent.width - 22
        height: 44
        spacing: 4
        Caption {
            text: week.day.getDate()
            font.pixelSize: 28
            font.weight: Font.Medium
        }
        Column {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Caption {
                width: parent.width
                text: Qt.formatDate(week.day, "dddd")
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Caption {
                width: parent.width
                text: Qt.formatDate(week.day, "MMM yyyy")
                font.pixelSize: 11
                color: "#959599"
            }
            HandCursor {}
            TapHandler {
                onTapped: week.host.select("calendar")
            }
        }
        AbstractButton {
            implicitWidth: 34
            implicitHeight: 28
            HandCursor {}
            contentItem: Caption {
                text: "Today"
                font.pixelSize: 11
                color: "#ff7270"
            }
            onClicked: week.day = new Date()
        }
        Orb {
            implicitWidth: 23
            implicitHeight: 23
            fill: "#242427"
            glyph: "back"
            size: 11
            text: "Previous five days"
            onClicked: week.day = week.shift(-5)
        }
        Orb {
            implicitWidth: 23
            implicitHeight: 23
            fill: "#242427"
            glyph: "back"
            size: 11
            rotation: 180
            text: "Next five days"
            onClicked: week.day = week.shift(5)
        }
    }
    Row {
        x: 10
        y: 53
        width: parent.width - 20
        Repeater {
            model: 5
            AbstractButton {
                id: d
                required property int index
                width: parent.width / 5
                height: 40
                HandCursor {}
                property date date: week.shift(index - 2)
                background: Rectangle {
                    radius: 13
                    color: d.index === 2 ? "white" : d.hovered ? "#252527" : "transparent"
                }
                contentItem: Column {
                    spacing: 2
                    topPadding: 5
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.formatDate(d.date, "ddd")
                        font.pixelSize: 11
                        color: d.index === 2 ? "black" : "#ededee"
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: d.date.getDate()
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: d.index === 2 ? "black" : "white"
                    }
                }
                onClicked: week.day = date
            }
        }
    }
    Rectangle {
        x: 12
        y: 102
        height: 1
        width: parent.width - 24
        color: "#262628"
    }
    Loader {
        x: 12
        y: 108
        width: parent.width - 24
        height: parent.height - y
        active: week.host.config.calendarAccess
        sourceComponent: Component {
            Agenda {
                selected: week.day
            }
        }
        AbstractButton {
            visible: !parent.active
            anchors.centerIn: parent
            width: parent.width
            height: 38
            HandCursor {}
            background: Rectangle {
                radius: 12
                color: parent.hovered ? "#2b2b30" : "#1c1c20"
            }
            contentItem: RowLayout {
                spacing: 7
                Glyph {
                    Layout.leftMargin: 10
                    name: "calendar"
                    size: 15
                    tint: "#ff857e"
                }
                Caption {
                    Layout.fillWidth: true
                    text: "Show calendar events"
                    font.weight: Font.Medium
                    font.pixelSize: 12
                }
                Glyph {
                    Layout.rightMargin: 9
                    name: "back"
                    rotation: 180
                    size: 10
                    tint: "#aaa"
                }
            }
            onClicked: week.host.config.calendarAccess = true
        }
    }
}
