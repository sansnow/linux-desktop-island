import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import QtCore
import Qt.labs.folderlistmodel
import Quickshell

ColumnLayout {
    id: files
    required property var host
    readonly property bool downloads: host.page === "downloads"
    readonly property url folder: StandardPaths.writableLocation(StandardPaths.DownloadLocation)
    spacing: 10
    RowLayout {
        Caption { text: files.downloads ? "Downloads" : "File Shelf"; font.weight: Font.DemiBold; Layout.fillWidth: true }
        Chip { visible: files.downloads; text: "Open folder"; onClicked: Qt.openUrlExternally(files.folder) }
        Chip { visible: !files.downloads; text: "Clear shelf"; enabled: files.host.shelf.length; onClicked: files.host.shelf = [] }
    }
    FolderListModel {
        id: recent
        folder: files.downloads ? files.folder : ""
        showDirs: false; sortField: FolderListModel.Time
    }
    ListView {
        id: list
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 8
        model: files.downloads ? recent : files.host.shelf
        ScrollBar.vertical: ScrollBar {}
        delegate: Rectangle {
            id: row
            required property int index
            required property var model
            property string path: files.downloads ? model.fileUrl.toString() : files.host.shelf[index] || ""
            width: list.width; height: 54; radius: 14
            color: hover.hovered ? "#222222" : "#111111"
            HoverHandler { id: hover }
            RowLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 10
                Glyph { name: files.downloads ? "downloads" : "folder" }
                Caption { text: files.downloads ? row.model.fileName : decodeURIComponent(row.path.split("/").pop()); Layout.fillWidth: true; font.pixelSize: 13 }
                IconButton {
                    visible: !files.downloads; glyph: "close"; size: 13; text: "Remove from shelf"
                    onClicked: files.host.shelf = files.host.shelf.filter(p => p !== row.path)
                }
            }
            MouseArea {
                anchors.fill: parent; anchors.rightMargin: 52
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally(row.path)
                drag.target: token
                Item {
                    id: token
                    width: 1; height: 1
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": row.path })
                    Drag.active: parent.drag.active
                }
            }
        }
        Caption {
            anchors.centerIn: parent; color: "#aaaaaa"
            text: files.downloads ? "No downloads" : "Drop files on the island to keep them here."
            visible: !list.count
        }
    }
}
