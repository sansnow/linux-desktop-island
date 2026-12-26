import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import org.kde.notificationmanager as KDE

Item {
    id: inbox
    required property var host
    required property var settings
    Component { id: modelFactory; KDE.WatchedNotificationsModel {} }
    property var watcher: null
    function sync() {
        if (watcher) watcher.destroy()
        watcher = settings.watchNotifications ? modelFactory.createObject(inbox) : null
    }
    Component.onCompleted: sync()
    Connections { target: inbox.settings; function onWatchNotificationsChanged() { inbox.sync() } }
    RowLayout {
        anchors.centerIn: parent; spacing: 14
        visible: !list.count
        Rectangle {
            width: 56; height: 56; color: "#111111"; radius: 18
            Glyph { anchors.centerIn: parent; name: "bell"; size: 26; tint: "#aaaaaa" }
        }
        ColumnLayout {
            Caption { text: !inbox.settings.watchNotifications ? "Notifications" : inbox.watcher?.valid ? "No new notifications" : "Waiting for Plasma"; font.bold: true }
            Caption { text: "Show incoming Plasma notifications while this page is open."; font.pixelSize: 12; color: "#aaaaaa" }
            Chip { text: inbox.settings.watchNotifications ? "Disable" : "Enable"; onClicked: inbox.settings.watchNotifications = !inbox.settings.watchNotifications }
        }
    }
    GridView {
        id: list
        visible: count > 0
        anchors.fill: parent; clip: true; cellWidth: width/2; cellHeight: 128
        model: inbox.watcher
        delegate: Rectangle {
            id: card
            required property var model
            width: list.cellWidth-8; height: 120; color: "#151515"; radius: 16
            Column {
                anchors.fill: parent; anchors.margins: 12; spacing: 6
                Caption { width: parent.width; text: card.model.applicationName || ""; color: "#aaaaaa"; font.pixelSize: 11 }
                Caption { width: parent.width; text: card.model.summary || ""; font.weight: Font.DemiBold }
                Caption { width: parent.width; text: (card.model.body || "").replace(/<[^>]*>/g," "); font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 3 }
            }
            HandCursor { enabled: !!card.model.hasDefaultAction }
            TapHandler { onTapped: if (card.model.hasDefaultAction) inbox.watcher.invokeDefaultAction(card.model.id) }
        }
    }
}
