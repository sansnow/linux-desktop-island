import Quickshell
import QtQuick
import QtQuick.Controls.Basic
import org.kde.plasma.workspace.calendar as Plasma

ListView {
    id: agenda
    required property date selected
    clip:true; spacing:5
    function refresh() { model = calendar.daysModel.eventsForDate(selected) }
    onSelectedChanged: Qt.callLater(refresh)
    Plasma.EventPluginsManager { id: plugins; enabledPlugins:["pimevents"] }
    Plasma.Calendar {
        id:calendar
        days:7; weeks:6
        firstDayOfWeek:Qt.locale().firstDayOfWeek
        today:new Date()
        displayedDate:agenda.selected
        Component.onCompleted: {
            daysModel.setPluginsManager(plugins)
            updateData()
            agenda.refresh()
        }
    }
    Connections {
        target:calendar.daysModel
        function onAgendaUpdated() { agenda.refresh() }
    }
    Caption { anchors.centerIn:parent; visible:!agenda.count; text:"No events to show";color:"#999";font.pixelSize:12 }
    delegate: Rectangle {
        required property var modelData
        width:agenda.width; height:46; radius:10;color:"#171719"
        Rectangle {x:7;y:7;width:3;height:32;radius:2;color:parent.modelData?.eventColor || "#ff615c"}
        Caption {x:17;y:6;width:parent.width-22;text:parent.modelData?.title || "";font.pixelSize:12}
        Caption {
            x:17;y:24;color:"#aaa";font.pixelSize:11
            text:parent.modelData?.isAllDay ? "All day" : Qt.formatTime(parent.modelData?.startDateTime,"hh:mm")+" – "+Qt.formatTime(parent.modelData?.endDateTime,"hh:mm")
        }
        HandCursor {}
        TapHandler { onTapped: Quickshell.execDetached(["korganizer"]) }
    }
}
