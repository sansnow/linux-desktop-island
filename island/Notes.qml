import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    id: pad
    required property var host
    property bool preview: false
    property bool switching: false
    function choose(index) {
        switching = true
        host.padIndex = index
        edit.text = host.note
        edit.cursorPosition = edit.length
        preview = false
        tabs.currentIndex = index
        edit.forceActiveFocus()
        switching = false
    }
    function add(value) {
        host.pads = [...host.pads, value]
        choose(host.pads.length-1)
        host.saveNotes()
    }
    function close(index) {
        host.closedNote = host.pads[index]
        const rest = host.pads.filter((_,i)=>i!==index)
        const next = Math.max(0,Math.min(rest.length-1,host.padIndex-(index<host.padIndex ? 1 : 0)))
        host.pads = rest.length ? rest : [""]
        choose(next)
        host.saveNotes()
    }
    function format(mark, end) {
        const a = edit.selectionStart, b = edit.selectionEnd
        edit.insert(b,end)
        edit.insert(a,mark)
        edit.select(a+mark.length,b+mark.length)
        edit.forceActiveFocus()
    }
    Component.onCompleted: choose(host.padIndex)
    Shortcut { sequence:"Ctrl+T"; onActivated: pad.add("") }
    Shortcut { sequence:"Ctrl+W"; onActivated: pad.close(pad.host.padIndex) }
    Shortcut { sequence:"Ctrl+Shift+T"; enabled:!!pad.host.closedNote; onActivated: restore.clicked() }
    RowLayout {
        ListView {
            id: tabs
            Layout.fillWidth:true; Layout.preferredHeight:30
            orientation:ListView.Horizontal; clip:true; spacing:4
            model:pad.host.pads.length
            delegate: Rectangle {
                required property int index
                width:108; height:30; radius:10
                color:index===pad.host.padIndex ? "#303034" : "#141416"
                Caption {
                    x:10; anchors.verticalCenter:parent.verticalCenter; width:70
                    text: (pad.host.pads[index] || "").split("\n")[0].replace(/^#+\s*/,"") || "Pad "+(index+1)
                    font.pixelSize:12
                }
                MouseArea { anchors.fill:parent;anchors.rightMargin:28; cursorShape:Qt.PointingHandCursor;onClicked:pad.choose(index) }
                IconButton { anchors.right:parent.right;glyph:"close";size:10;text:"Close pad";onClicked:pad.close(index) }
            }
        }
        Chip { text:"+";onClicked:pad.add("") }
        Chip { id:restore;visible:!!pad.host.closedNote;text:"Reopen";onClicked:{pad.add(pad.host.closedNote);pad.host.closedNote=""} }
        Chip { text:pad.preview ? "Edit" : "Read";onClicked:{pad.preview=!pad.preview;if(!pad.preview)edit.forceActiveFocus()} }
        Chip { text:"Copy";onClicked:{edit.selectAll();edit.copy();edit.deselect()} }
    }
    ScrollView {
        visible: !pad.preview
        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
        TextArea {
            id: edit
            textFormat:TextEdit.PlainText
            placeholderText: "Write a note…"
            color: "white"; placeholderTextColor: "#aaaaaa"; selectionColor: "#3166af"
            wrapMode: TextEdit.Wrap; padding: 12; font.pixelSize: 14
            background: Rectangle { color: "#121212"; radius: 14 }
            onTextChanged: if (!pad.switching) pad.host.updateNote(text)
        }
    }
    ScrollView {
        visible: pad.preview
        Layout.fillWidth:true; Layout.fillHeight:true; clip:true
        TextArea {
            readOnly:true; textFormat: TextEdit.MarkdownText; color:"white"; wrapMode:TextEdit.Wrap
            text: pad.preview ? edit.text.replace(/</g,"&lt;").replace(/!\[/g,"\\![") : ""
            padding:12; font.pixelSize:14
            background: Rectangle { color:"#121212";radius:14 }
        }
    }
    RowLayout {
        Repeater {
            model:[["H","# ",""],["B","**","**"],["I","*","*"],["S","~~","~~"],["•","- ",""],["☑","- [ ] ",""],["‹›","\u0060","\u0060"]]
            Chip {
                required property var modelData
                visible:!pad.preview
                text:modelData[0]; Layout.preferredHeight:27
                onClicked:pad.format(modelData[1],modelData[2])
            }
        }
        Item { Layout.fillWidth:true }
        Caption { text: pad.host.noteError ? "Save failed" : edit.length+" characters"; font.pixelSize: 11; color: "#999999" }
    }
}
