import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Services.Pipewire

Rectangle {
    id: panel
    required property var host
    property var dataSource: host.metrics
    property var s: dataSource.sample
    property int tab: host.panelTab
    property var tabs: [["awake","Keep awake"],["gpu","Displays"],["mixer","Volume mixer"],["cpu","System"],
        ["network","Network"],["disk","Disks"],["power","Power"],["tools","Utilities"],["controls","Controls"],["settings","Quick toggles"]]
    color:"#f21d1e22";border.color:"#434449";radius:22
    focus:true
    Keys.onEscapePressed: host.panelOpen=false
    property bool wasActive: false
    Window.onActiveChanged: {
        if (Window.active) { wasActive=true; dismiss.stop() }
        else if (wasActive) dismiss.restart()
    }
    Timer {
        id:dismiss;interval:180
        onTriggered:if (!panel.Window.active) panel.host.panelOpen=false
    }
    component Small: Caption { font.pixelSize:11; color:"#babac2" }
    component Divider: Rectangle { width: parent.width; height: 1; color: "#22ffffff" }
    component Pair: RowLayout {
        required property string label
        required property string value
        width: parent.width; height: 21
        Small { text:parent.label; Layout.fillWidth:true }
        Small { text:parent.value; color:"white" }
    }
    component Graph: Spark {
        width: parent.width; height: 38
        metrics: panel.dataSource
    }
    component Usage: Column {
        required property int idx
        property var spec: panel.dataSource.cards[idx]
        property real level: panel.s[spec[0]] ?? 0
        width:parent.width; spacing:4
        RowLayout {
            width:parent.width
            Glyph { name:"down"; rotation:-90; size:10; tint:"#aaaaaa" }
            Small { text:spec[1]; Layout.preferredWidth:50 }
            Rectangle {
                Layout.fillWidth:true; height:5; radius:3;color:"#44464d"
                Rectangle { width:parent.width*level/100; height:5; radius:3; color:"#0a84ff" }
            }
            Small { text: panel.dataSource.percent(panel.s[spec[0]]); color:"white"; Layout.preferredWidth:42;horizontalAlignment:Text.AlignRight }
        }
        Graph { metric:spec[0]; tint:spec[3] }
        TapHandler { onTapped: panel.host.showMetric(parent.idx) }
        HandCursor {}
    }
    Column {
        anchors.fill:parent; anchors.margins:12; spacing:10
        Item {
            width:parent.width;height:36
            Glyph { anchors.centerIn:parent; name:"system";size:34 }
            IconButton { anchors.right:parent.right;glyph:"close";text:"Close";onClicked:panel.host.panelOpen=false }
        }
        Rectangle {
            width:parent.width;height:38;radius:12;color:"#34363e";border.color:"#494a51"
            Row {
                anchors.centerIn:parent
                Repeater {
                    model:panel.tabs
                    IconButton {
                        required property var modelData
                        required property int index
                        width:30;height:30;size:16
                        glyph:modelData[0];text:modelData[1]
                        tint:panel.tab===index ? "#1498ff" : "#aaaaaf"
                        background: Rectangle {radius:9;color:panel.tab===parent.index ? "#283f5a" : parent.hovered ? "#4b4d54" : "transparent"}
                        onClicked: panel.host.panelTab=index
                    }
                }
            }
        }
        RowLayout {
            width:parent.width;height:20
            Small { text:panel.tabs[panel.tab][1].toUpperCase();font.weight:Font.DemiBold;Layout.fillWidth:true }
            IconButton { glyph:"controls";size:14;text:"Explore";onClicked:panel.host.select("explore") }
        }
        Flickable {
            id: scroll
            width:parent.width;height:parent.height-168;clip:true;contentHeight:card.height
            boundsBehavior:Flickable.StopAtBounds
            ScrollBar.vertical:ScrollBar {}
            Rectangle {
                id:card
                width:parent.width; height:section.height+20;radius:14;color:"#13ffffff";border.color:"#17ffffff"
                Loader {
                    id:section
                    x:10;y:10;width:parent.width-20
                    sourceComponent:[awake,lights,audio,system,detail,detail,detail,utilities,controls,toggles][panel.tab]
                    onLoaded:scroll.contentY=0
                }
            }
        }
        RowLayout {
            width:parent.width
            Chip { Layout.fillWidth:true; text:"Settings";onClicked:panel.host.select("settings") }
            Chip { Layout.fillWidth:true; text:"Quit";onClicked:Qt.quit() }
        }
    }
    Component {
        id:system
        Column {
            spacing:9
            Small { text:"Temperatures";font.weight:Font.DemiBold }
            Row {
                width:parent.width; spacing:8
                Repeater {
                    model:2
                    Rectangle {
                        required property int index
                        width:(parent.width-8)/2;height:46;radius:9;color:"#10ffffff"
                        Column {
                            anchors.centerIn:parent;spacing:2
                            Small { anchors.horizontalCenter:parent.horizontalCenter; text:!index ? "CPU" : panel.s.gpuTemp ? "GPU" : "NVMe" }
                            Caption { anchors.horizontalCenter:parent.horizontalCenter; font.weight:Font.DemiBold; text:panel.dataSource.temp(!index ? panel.s.temp : panel.s.gpuTemp ?? panel.s.diskTemp) }
                        }
                    }
                }
            }
            Divider {}
            Small {text:"Hardware usage";font.weight:Font.DemiBold}
            Usage {idx:0}
            Usage {idx:1}
            Divider {}
            Small {text:"Memory";font.weight:Font.DemiBold}
            Column {
                width:parent.width
                RowLayout {
                    width:parent.width
                    Small {text:"Pressure"}
                    Caption {text:"● "+panel.dataSource.pressure(panel.s);font.pixelSize:11;color:panel.s.pressure>1 ? "orange" : "#38d45c"}
                    Small {Layout.fillWidth:true;horizontalAlignment:Text.AlignRight;text:panel.dataSource.subtitle("ram",panel.s)}
                }
                Pair {label:"Compressed";value:panel.dataSource.bytes(panel.s.compressed)}
                Pair {label:"Cached files";value:panel.dataSource.bytes(panel.s.cache)}
                Pair {label:"Swap used";value:panel.dataSource.bytes(panel.s.swap)}
                Graph {metric:"ram";tint:"#50e7dc"}
                TapHandler {onTapped:panel.host.showMetric(2)}
                HandCursor {}
            }
            Divider {}
            Small {text:"Up for "+panel.dataSource.uptime(panel.s.uptime || 0)}
        }
    }
    Component {
        id:detail
        Column {
            property int idx: panel.tab===4 ? 4 : panel.tab===5 ? 5 : 6
            property var spec: panel.dataSource.cards[idx]
            property var rows: panel.dataSource.rows(spec[0],panel.s)
            spacing:8
            Caption {text:panel.dataSource.headline(spec[0],panel.s,true);font.pixelSize:25}
            Graph {
                height:70
                metric:idx===5 ? "read" : spec[0];second:idx===4 ? "up" : idx===5 ? "write" : "";tint:spec[3];ceiling:0
            }
            Repeater {
                model:parent.rows.length
                Pair { required property int index;label:parent.rows[index]?.[0] ?? "";value:String(parent.rows[index]?.[1] ?? "") }
            }
            Divider {}
            Chip {width:parent.width;text:"Show details";onClicked:panel.host.showMetric(parent.idx)}
            Chip {visible:parent.idx===6;width:parent.width;text:"Battery health and cycles";onClicked:panel.host.showMetric(3)}
            Chip {visible:parent.idx===5;width:parent.width;text:"Open home folder";onClicked:panel.host.launch(["dolphin"])}
        }
    }
    Component {
        id:awake
        Column {
            spacing:12
            Caption { text:panel.host.awake ? "Keeping awake" : "Normal sleep";font.weight:Font.DemiBold }
            Flow {
                width:parent.width;spacing:5
                Repeater {
                    model:[15,30,60,120,240,480,0]
                    Chip {
                        required property int modelData
                        text:!modelData ? "∞" : modelData<60 ? modelData+"m" : modelData/60+"h"
                        accent:panel.host.awake && panel.host.awakeMinutes===modelData
                        onClicked:panel.host.keepAwake(modelData)
                    }
                }
            }
            Small {text:"Choose a duration. Click it again to stop."}
        }
    }
    Component {
        id:lights
        Column {
            spacing:8
            Repeater {
                model:panel.host.light.displays
                Column {
                    required property var model
                    width:parent.width
                    Pair {label:model.label;value:Math.round(model.brightness/model.maxBrightness*100)+"%"}
                    Level {width:parent.width;value:model.brightness/model.maxBrightness;onMoved:panel.host.light.setBrightness(model.displayName,Math.max(1,Math.round(value*model.maxBrightness)))}
                }
            }
            Chip { text:"Display settings";onClicked:panel.host.launch(["kcmshell6","kcm_kscreen"]) }
        }
    }
    Component {
        id:audio
        Column {
            spacing:10
            property var streams:Pipewire.nodes.values.filter(n=>n.audio && n.isStream && !n.isSink)
            id: panelAudio
            PwObjectTracker { objects: panelAudio.streams }
            Repeater {
                model:[panel.host.sink,panel.host.mic,...parent.streams].filter(Boolean)
                Column {
                    required property var modelData
                    width:parent.width
                    readonly property var audio:modelData?.audio
                    Pair {label:modelData?.properties["application.name"] || modelData?.description || modelData?.name || "";value:panel.dataSource.percent((audio?.volume || 0)*100)}
                    Level {width:parent.width;to:modelData?.isStream ? 1.5 : 1;value:audio?.volume || 0;onMoved:if(audio) audio.volume=value}
                }
            }
            Chip {text:"Volume mixer";onClicked:panel.host.select("mixer")}
        }
    }
    Component {id:utilities;Column {spacing:6;Repeater {model:panel.host.modules;Chip {required property var modelData;width:parent.width;text:modelData[1];onClicked:panel.host.select(modelData[3] || modelData[0])}}}}
    Component {id:controls;Column {spacing:6;Repeater {model:[["Windows","kcm_kwinoptions"],["Task switcher","kcm_kwintabbox"],["Mouse","kcm_mouse"],["Keyboard","kcm_keyboard"],["Shortcuts","kcm_keys"]];Chip {required property var modelData;width:parent.width;text:modelData[0];onClicked:panel.host.launch(["kcmshell6",modelData[1]])}}}}
    Component {
        id:toggles
        Column {
            spacing:8
            Chip {width:parent.width;text:panel.host.mic?.audio?.muted ? "Unmute microphone" : "Mute microphone";onClicked:panel.host.mic.audio.muted=!panel.host.mic.audio.muted;enabled:!!panel.host.mic?.audio}
            Chip {width:parent.width;text:panel.host.awake ? "Allow sleep" : "Keep awake";onClicked:panel.host.awake=!panel.host.awake}
            Chip {width:parent.width;text:"Lock the screen";onClicked:panel.host.launch(["loginctl","lock-session"])}
            Chip {width:parent.width;text:"Appearance";onClicked:panel.host.launch(["kcmshell6","kcm_lookandfeel"])}
        }
    }
}
