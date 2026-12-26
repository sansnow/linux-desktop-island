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
        width:agenda.width; height:39; radius:8;color:agenda.height<90?"transparent":"#171719"
        Rectangle {x:1;y:4;width:3;height:31;radius:2;color:parent.modelData?.eventColor || "#ff615c"}
        Caption {x:10;y:5;width:parent.width-80;text:parent.modelData?.title || "";font.pixelSize:12}
        Caption {
            anchors.right:parent.right;y:4;color:"#bbb";font.pixelSize:11;horizontalAlignment:Text.AlignRight
            text:parent.modelData?.isAllDay ? "All day" : Qt.formatTime(parent.modelData?.startDateTime,"hh:mm")+"\n"+Qt.formatTime(parent.modelData?.endDateTime,"hh:mm")
        }
        HandCursor {}
        TapHandler { onTapped: Quickshell.execDetached(["korganizer"]) }
    }
}
