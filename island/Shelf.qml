import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io

Item {
    id: tray
    required property var host
    readonly property var entries: host.shelf.concat(host.clippings)
    property int selection: 0
    readonly property string current: entries[selection] || ""
    readonly property bool local: selection < host.shelf.length
    function remove(i) {
        const file = i < host.shelf.length;
        const key = file ? "shelf" : "clippings";
        host[key] = host[key].filter(x => x !== entries[i]);
        selection = Math.max(0, Math.min(selection, entries.length - 1));
    }
    FileDialog {
        id: pick
        fileMode: FileDialog.OpenFiles
        onVisibleChanged: tray.host.dialogOpen = visible
        onAccepted: tray.host.dropFiles(selectedFiles)
    }
    FileDialog {
        id: save
        fileMode: FileDialog.SaveFile
        onVisibleChanged: tray.host.dialogOpen = visible
        onAccepted: {
            if (tray.local)
                Quickshell.execDetached(["kioclient", "copy", tray.current, selectedFile.toString()]);
            else {
                writer.path = decodeURIComponent(selectedFile.toString().slice(7));
                writer.setText(tray.current);
            }
        }
    }
    FileView {
        id: writer
        printErrors: false
        onSaveFailed: Quickshell.execDetached(["notify-send", "Pico Island", "Could not save the selected text"])
    }
    RowLayout {
        width: parent.width
        height: 34
        Caption {
            text: "File Shelf"
            font.weight: Font.DemiBold
            font.pixelSize: 16
        }
        Caption {
            text: tray.entries.length
            color: "#949498"
            font.pixelSize: 12
            Layout.fillWidth: true
        }
        Orb {
            glyph: "downloads"
            text: "Save a copy"
            enabled: !!tray.current
            onClicked: save.open()
        }
        Chip {
            text: "Share"
            enabled: !!tray.current
            onClicked: tray.host.launch(tray.local ? ["xdg-email", "--attach", decodeURIComponent(tray.current.slice(7))] : ["xdg-email", "--body", tray.current])
        }
        Orb {
            glyph: "plus"
            text: "Add files"
            fill: "white"
            tint: "black"
            onClicked: pick.open()
        }
    }
    Rectangle {
        y: 42
        width: parent.width
        height: 1
        color: "#222"
    }
    Rectangle {
        y: 50
        width: parent.width
        height: parent.height - y
        radius: 16
        color: "#111112"
        border.color: "#262629"
        Row {
            visible: !tray.entries.length
            anchors.centerIn: parent
            spacing: 14
            Glyph {
                name: "shelf"
                size: 24
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                Caption {
                    text: "Drop files, links or text here"
                    font.pixelSize: 13
                }
                Caption {
                    text: "Drag them out when you need them."
                    font.pixelSize: 12
                    color: "#999"
                }
            }
        }
        ListView {
            anchors.fill: parent
            anchors.margins: 6
            orientation: ListView.Horizontal
            model: tray.entries
            clip: true
            spacing: 6
            delegate: Rectangle {
                id: tile
                required property int index
                required property string modelData
                property bool file: index < tray.host.shelf.length
                width: 108
                height: ListView.view.height
                radius: 13
                color: index === tray.selection ? "#29292c" : "#19191a"
                Image {
                    id: thumb
                    x: 14
                    y: 14
                    width: 80
                    height: 48
                    sourceSize.width: 160
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    source: tile.file && /\.(png|webp|jpe?g)$/i.test(tile.modelData) ? tile.modelData : ""
                }
                Glyph {
                    visible: thumb.status !== Image.Ready
                    name: tile.file ? "folder" : /^https?:/.test(tile.modelData) ? "link" : "notes"
                    size: 30
                    anchors.centerIn: thumb
                }
                Caption {
                    x: 8
                    y: 69
                    width: parent.width - 16
                    text: tile.file ? decodeURIComponent(tile.modelData.split("/").pop()) : tile.modelData
                    font.pixelSize: 11
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tray.selection = tile.index
                    onDoubleClicked: {
                        tray.selection = tile.index;
                        save.open();
                    }
                    drag.target: token
                    Item {
                        id: token
                        width: 1
                        height: 1
                        Drag.dragType: Drag.Automatic
                        Drag.supportedActions: Qt.CopyAction
                        Drag.mimeData: tile.file ? ({
                                "text/uri-list": tile.modelData
                            }) : /^https?:/.test(tile.modelData) ? ({
                                "text/plain": tile.modelData,
                                "text/uri-list": tile.modelData
                            }) : ({
                                "text/plain": tile.modelData
                            })
                        Drag.active: parent.drag.active
                    }
                }
                Orb {
                    anchors.right: parent.right
                    glyph: "close"
                    size: 10
                    width: 20
                    height: 20
                    text: "Remove"
                    onClicked: tray.remove(tile.index)
                }
            }
        }
    }
}
