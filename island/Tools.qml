import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell

GridLayout {
    id: tools
    required property var host
    columns: 5; rowSpacing: 7; columnSpacing: 7
    Repeater {
        model: [
            ["Command Bar","search","krunner"],
            ["Clean URL","link","/usr/bin/python3",Quickshell.shellPath("clipboard.py"),"clean"],
            ["Clipboard","clipboard","qdbus-qt6","org.kde.klipper","/klipper","showKlipperPopupMenu"],
            ["Calculator","calculator","kcalc"],["Files","folder","dolphin"],
            ["Switcher","windows","kcmshell6","kcm_kwintabbox"],["Screen edges","edges","kcmshell6","kcm_kwinscreenedges"],
            ["Windows","gpu","kcmshell6","kcm_kwinoptions"],["Shortcuts","keyboard","kcmshell6","kcm_keys"],
            ["Mouse","mouse","kcmshell6","kcm_mouse"],["Touchpad","touch","kcmshell6","kcm_touchpad"],
            ["Audio","volume","kcmshell6","kcm_pulseaudio"],["Displays","sun","kcmshell6","kcm_kscreen"],
            ["Discover","downloads","plasma-discover"],["Spectacle","capture","spectacle"],
            ["Monitor","system","plasma-systemmonitor"],["Settings","settings","systemsettings"]
        ]
        AbstractButton {
            id:tile
            required property var modelData
            Layout.fillWidth:true; Layout.fillHeight:true; Layout.preferredWidth:92; Layout.preferredHeight:61
            text:modelData[0]
            HandCursor {}
            onClicked:tools.host.launch(modelData.slice(2))
            background:Rectangle {radius:14;color:tile.down?"#39393c":tile.hovered||tile.visualFocus?"#252528":"#111113"}
            contentItem:Item {
                Column {
                    anchors.centerIn:parent;spacing:6
                    Glyph {anchors.horizontalCenter:parent.horizontalCenter;size:20;name:tile.modelData[1];tint:tile.hovered?"white":"#d6d6db"}
                    Caption {anchors.horizontalCenter:parent.horizontalCenter;font.pixelSize:11;text:tile.text}
                }
            }
        }
    }
}
