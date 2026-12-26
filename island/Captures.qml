import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtCore
import Qt.labs.folderlistmodel

ColumnLayout {
    id: actions
    required property var host
    property bool recording:false
    readonly property url folder: recording ? StandardPaths.writableLocation(StandardPaths.MoviesLocation)+"/Screencasts" :
                                               StandardPaths.writableLocation(StandardPaths.PicturesLocation)+"/Screenshots"
    spacing:10
    RowLayout {
        Chip { text:"Screenshots";accent:!actions.recording;onClicked:actions.recording=false }
        Chip { text:"Recordings";accent:actions.recording;onClicked:actions.recording=true }
        Item {Layout.fillWidth:true}
        IconButton {glyph:"folder";text:"Open folder";onClicked:Qt.openUrlExternally(actions.folder)}
        Chip {text:"Spectacle";onClicked:actions.host.launch(["spectacle"])}
    }
    FolderListModel {
        id:recent
        folder:actions.folder;showDirs:false;sortField:FolderListModel.Time
        nameFilters:actions.recording ? ["*.webm","*.mp4","*.mkv"] : ["*.png","*.jpg","*.jpeg","*.webp"]
    }
    ListView {
        id:gallery
        Layout.fillWidth:true;Layout.fillHeight:true;clip:true
        orientation:ListView.Horizontal;spacing:8;model:recent
        ScrollBar.horizontal:ScrollBar {}
        delegate:AbstractButton {
            id:tile
            required property url fileUrl
            required property string fileName
            width:161;height:gallery.height-7
            HandCursor {}
            onClicked:Qt.openUrlExternally(fileUrl)
            background:Rectangle {color:tile.hovered ? "#28282a" : "#141416";radius:14}
            contentItem:Item {
                Image {
                    visible:!actions.recording
                    anchors.fill:parent;anchors.margins:7;anchors.bottomMargin:27
                    source:actions.recording ? "" : tile.fileUrl
                    fillMode:Image.PreserveAspectFit;sourceSize.width:310; asynchronous:true
                }
                Glyph { visible:actions.recording;name:"play";size:26;anchors.centerIn:parent }
                Caption {x:8;y:parent.height-22;width:parent.width-16;font.pixelSize:11;text:tile.fileName}
            }
        }
        Caption {
            visible:!gallery.count;anchors.centerIn:parent;color:"#aaa";font.pixelSize:13
            text:actions.recording ? "No recordings in Videos/Screencasts" : "No captures in Pictures/Screenshots"
        }
    }
    RowLayout {
        Repeater {
            model:[["Region","-r","r"],["Window","-u","w"],["Screen","-f","s"]]
            Chip {
                required property var modelData
                Layout.fillWidth:true; Layout.preferredWidth:150
                text:(actions.recording ? "Record " : "Capture ")+modelData[0]
                onClicked:{
                    actions.host.collapse()
                    actions.host.launch(actions.recording ? ["spectacle","-R",modelData[2]] : ["spectacle",modelData[1],"-d","350"])
                }
            }
        }
    }
}
