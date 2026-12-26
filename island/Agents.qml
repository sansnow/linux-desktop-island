import QtQuick
import Quickshell
import Quickshell.Io
Column {
    id: view
    property var stats:[]
    spacing:12
    Row {
        spacing:12
        Caption {width:view.width-126;height:34;text:"Today   ·   Local session usage";font.weight:Font.DemiBold}
        Chip {text:view.stats.length?"Refresh":"Load usage";enabled:!scan.running;onClicked:scan.running=true}
    }
    Process {
        id:scan;command:["/usr/bin/python3",Quickshell.shellPath("agents.py")]
        stdout: StdioCollector {onStreamFinished:view.stats=JSON.parse(text||"[]")}
    }
    Caption {visible:!view.stats.length;width:view.width;wrapMode:Text.Wrap;color:"#aaa";text:"Load usage to read today’s local Codex and Claude Code session logs. Only aggregate totals are displayed."}
    Repeater {
        model:view.stats
        Rectangle {
            required property var modelData
            width:view.width;height:92;radius:18;color:"#111"
            Column {
                x:14;y:10;spacing:5
                Caption {text:modelData.name+"    ·    "+modelData.sessions+" sessions";font.pixelSize:12;color:"#aaa"}
                Caption {text:modelData.total.toLocaleString(Qt.locale(),"f",0)+" tokens";font.pixelSize:20;font.weight:Font.DemiBold}
                Caption {text:modelData.cached.toLocaleString(Qt.locale(),"f",0)+" from cache";font.pixelSize:11}
            }
        }
    }
}
