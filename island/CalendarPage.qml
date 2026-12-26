import Quickshell
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
ColumnLayout {
    id: cal
    property bool week:true
    required property var settings
    function shift(n) { return new Date(selected.getFullYear(),selected.getMonth(),selected.getDate()+n,12) }
    property date selected: new Date()
    function changeMonth(n) { selected = week ? shift(7*n) : new Date(selected.getFullYear(),selected.getMonth()+n,1) }
    RowLayout {
        Caption { text: Qt.formatDate(cal.selected,"MMMM yyyy"); Layout.fillWidth: true; font.weight: Font.DemiBold }
        Chip {text:cal.week ? "Month" : "Week";onClicked:cal.week=!cal.week}
        IconButton { glyph: "back"; text: cal.week ? "Previous week" : "Previous month"; onClicked: cal.changeMonth(-1) }
        Chip { text: "Today"; onClicked: cal.selected = new Date() }
        IconButton { rotation: 180; glyph: "back"; text: cal.week ? "Next week" : "Next month"; onClicked: cal.changeMonth(1) }
    }
    RowLayout {
        visible:cal.week
        spacing:5
        Repeater {
            model:7
            AbstractButton {
                id:day
                required property int index
                readonly property int offset:index-(cal.selected.getDay()-Qt.locale().firstDayOfWeek+7)%7
                readonly property date date:cal.shift(offset)
                Layout.fillWidth:true; Layout.preferredWidth:52; Layout.preferredHeight:54
                HandCursor {}
                onClicked:cal.selected=date
                background:Rectangle {radius:14;color:day.offset===0 ? "#ff453a" : day.hovered ? "#292929" : "#151515"}
                contentItem:Column {
                    spacing:3
                    Caption {anchors.horizontalCenter:parent.horizontalCenter;font.pixelSize:10;color:day.offset===0 ? "white" : "#aaa";text:Qt.formatDate(day.date,"ddd").toUpperCase()}
                    Caption {anchors.horizontalCenter:parent.horizontalCenter;font.pixelSize:17;font.weight:Font.DemiBold;text:day.date.getDate()}
                }
            }
        }
    }
    RowLayout {
        spacing: 16
        ColumnLayout {
            visible:!cal.week; Layout.preferredWidth: 196; Layout.maximumWidth: 196; Layout.fillHeight: true
            DayOfWeekRow {
                Layout.fillWidth: true
                delegate: Caption { required property var model; text: model.narrowName; color: "#999999"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter }
            }
            MonthGrid {
                Layout.fillWidth: true; Layout.fillHeight: true
                month: cal.selected.getMonth(); year: cal.selected.getFullYear()
                onClicked: date => cal.selected = date
                delegate: Item {
                    HandCursor {}
                    required property var model
                    Rectangle {
                        anchors.centerIn: parent; width: 25; height: 25; radius: 13
                        color: model.date.toDateString() === cal.selected.toDateString() ? "#ff453a" : "transparent"
                        Caption { anchors.centerIn: parent; text: model.day; font.pixelSize: 12; color: model.month !== cal.selected.getMonth() ? "#555555" : "white" }
                    }
                }
            }
        }
        Rectangle { visible:!cal.week; width: 1; Layout.fillHeight: true; color: "#222222" }
        ColumnLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            Caption { visible:!cal.week; text: Qt.formatDate(cal.selected,"dddd"); font.pixelSize: 13; color: "#ff564c" }
            Caption { visible:!cal.week; text: Qt.formatDate(cal.selected,"d MMMM"); font.pixelSize: 24; font.bold: true }
            Loader {
                Layout.fillWidth:true; Layout.fillHeight:true
                active:cal.settings.calendarAccess
                sourceComponent:Component { Agenda {selected:cal.selected} }
                Chip {visible:!parent.active;anchors.centerIn:parent;text:"Show KDE calendar events";onClicked:cal.settings.calendarAccess=true}
            }
            Chip { text: "Open Calendar"; onClicked: Quickshell.execDetached(["korganizer"]) }
        }
    }
}
