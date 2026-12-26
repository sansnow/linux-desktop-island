import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: clipboardPage
    required property var host
    property var items: []
    property bool failed: false
    function copyItem(item) {
        if (!item) return
        buffer.text = item
        buffer.selectAll()
        buffer.copy()
        if (!host.pinned) host.collapse()
    }
    TextEdit { id: buffer; visible: false; textFormat: TextEdit.PlainText }
    Process {
        running: true
        command: ["/usr/bin/python3",Quickshell.shellPath("clipboard.py"),"list"]
        stdout: StdioCollector { onStreamFinished: if (text) clipboardPage.items = JSON.parse(text) }
        onExited: code => clipboardPage.failed = code !== 0
    }
    RowLayout {
        Glyph { name: "search"; size: 16 }
        TextField {
            id: query
            Layout.fillWidth: true; color: "white"; placeholderText: "Search clipboard"; placeholderTextColor: "#aaaaaa"
            background: Rectangle { color: "#151515"; radius: 12 }
            Component.onCompleted: forceActiveFocus()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            onAccepted: clipboardPage.copyItem(list.model[list.currentIndex])
        }
        Chip { text: "Klipper"; onClicked: clipboardPage.host.launch(["qdbus-qt6","org.kde.klipper","/klipper","showKlipperPopupMenu"]) }
    }
    ListView {
        id: list
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 8
        model: clipboardPage.items.filter(t => t && t.toLowerCase().includes(query.text.toLowerCase()))
        ScrollBar.vertical: ScrollBar {}
        delegate: AbstractButton {
            HandCursor {}
            required property string modelData
            width: list.width; height: 104; padding: 14
            background: Rectangle { radius: 16; color: parent.hovered || parent.ListView.isCurrentItem ? "#222222" : "#111111" }
            contentItem: Caption { text: modelData; wrapMode: Text.Wrap; maximumLineCount: 4; font.pixelSize: 13 }
            onClicked: clipboardPage.copyItem(modelData)
        }
        Caption { visible: !list.count; anchors.centerIn: parent; text: clipboardPage.failed ? "Klipper unavailable" : "No results" }
    }
}
