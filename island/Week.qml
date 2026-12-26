import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

Item {
    id: week
    required property var host
    property date day: new Date()
    function shift(n) {
        return new Date(day.getFullYear(), day.getMonth(), day.getDate() + n, 12);
    }
    RowLayout {
        width: parent.width
        height: 44
        spacing: 4
        Caption {
            text: week.day.getDate()
            font.pixelSize: 32
            font.weight: Font.Medium
        }
        Column {
            Layout.fillWidth: true
            Caption {
                text: Qt.formatDate(week.day, "dddd")
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Caption {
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
            implicitWidth: 40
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
            glyph: "back"
            size: 11
            text: "Previous five days"
            onClicked: week.day = week.shift(-5)
        }
        Orb {
            glyph: "back"
            size: 11
            rotation: 180
            text: "Next five days"
            onClicked: week.day = week.shift(5)
        }
    }
    Row {
        y: 48
        width: parent.width
        Repeater {
            model: 5
            AbstractButton {
                id: d
                required property int index
                width: parent.width / 5
                height: 42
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
        y: 98
        height: 1
        width: parent.width
        color: "#262628"
    }
    Loader {
        y: 106
        width: parent.width
        height: parent.height - y
        active: week.host.config.calendarAccess
        sourceComponent: Component {
            Agenda {
                selected: week.day
            }
        }
        Chip {
            anchors.centerIn: parent
            visible: !parent.active
            text: "Show calendar events"
            onClicked: week.host.config.calendarAccess = true
        }
    }
}
