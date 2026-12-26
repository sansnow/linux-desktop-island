// SPDX-License-Identifier: GPL-3.0-or-later
// The seven-card island and its drill-downs share a single live sample stream.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell

Item {
    id: panel
    required property var host
    readonly property var metrics: host.metrics
    readonly property var s: metrics.sample
    readonly property int index: host.metricIndex
    readonly property var spec: metrics.cards[Math.max(0,index)]
    readonly property string key: spec[0]
    readonly property var rows: index >= 0 ? metrics.rows(key,s) : []
    readonly property var apps: s.detail === key && s.apps ? s.apps : []
    readonly property bool hasApps: ["cpu","gpu","ram","down","power"].includes(key)
    onIndexChanged: detail.contentY = 0

    Caption { anchors.centerIn: parent; visible: !s.cores; text: metrics.failed ? "Sensors unavailable" : "Reading sensors…" }
    Item {
        visible: panel.index < 0 && !!panel.s.cores
        anchors.fill: parent; anchors.margins: 9
        Repeater {
            model: panel.metrics.cards
            AbstractButton {
                id: card
                required property int index
                required property var modelData
                readonly property string key: modelData[0]
                readonly property bool dual: key==="down" || key==="power"
                readonly property real level: panel.index < 0 && !dual ? ((key==="disk" ? panel.s.diskFree : panel.s[key]) ?? 0) : 0
                HandCursor {}
                x: (index<3 ? index : (index-3)%2)*(width+10)
                y: index<3 ? 0 : index<5 ? 82 : 164
                width: index<3 ? (parent.width-20)/3 : (parent.width-10)/2
                height: 72; padding: 0
                text: modelData[1]
                scale: pressed ? .98 : hovered ? 1.025 : 1
                Behavior on scale { enabled: panel.host.config.motion; NumberAnimation { duration: 300 } }
                onClicked: panel.host.metricIndex = index
                background: Rectangle { radius: 18; color: card.hovered || card.visualFocus ? "#202020" : "#111111" }
                contentItem: Item {
                    Row {
                        x: 12; y: 10; spacing: 5
                        Glyph { name: card.modelData[2]; size: 11; tint: "#aaaaaa" }
                        Caption { text: card.text; font.pixelSize: 10; color: "#aaaaaa" }
                    }
                    Caption {
                        x: 12; y: 26; font.pixelSize: card.dual ? 15 : 22; font.weight: Font.Medium
                        text: visible ? panel.metrics.headline(card.key,panel.s,false) : ""
                    }
                    Caption {
                        visible: card.dual; x: 12; y: 49; font.pixelSize: 11; color: "#aaaaaa"
                        text: visible ? panel.metrics.subtitle(card.key,panel.s) : ""
                    }
                    Caption {
                        visible: card.key === "battery"
                        anchors.right: parent.right; anchors.rightMargin: 12; y: 10
                        text: visible ? panel.s.status || "No battery" : ""
                        font.pixelSize: 10; font.weight: Font.Medium
                        color: visible && panel.s.status === "Charging" ? "#30d158" : "#bdbdc2"
                    }
                    Caption {
                        visible: card.key === "battery"
                        anchors.right: parent.right; anchors.rightMargin: 12; y: 34
                        text: visible ? panel.metrics.batteryTime(panel.s) : ""
                        color: "#d1d1d6"; font.pixelSize: 11
                    }
                    Rectangle {
                        visible: !card.dual; x: 12; y: 57; width: card.width-24; height: 5; radius: 3; color: "#343434"
                        Rectangle {
                            height: 5; radius: 3; width: parent.width*Math.min(1,card.level/100)
                            color: (card.key==="battery" || card.key==="disk" ? card.level<15 : card.level>85) ? "#ff9f0a" : "#ececec"
                            Behavior on width { enabled: visible && panel.host.config.motion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }
    }
    Flickable {
        id: detail
        anchors.fill: parent; visible: panel.index >= 0
        contentHeight: stack.height; clip: true; boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { width: 4 }
        Column {
            id: stack
            width: detail.width; spacing: 10
            Rectangle {
                width: parent.width; height: 115; radius: 18; color: "#111111"
                Glyph { x:12; y:22; size:18; name: panel.spec[2]; tint: panel.spec[3] }
                Caption { x:38; y:10; text: visible ? panel.metrics.headline(panel.key,panel.s,true) : ""; font.pixelSize: 28; font.weight: Font.DemiBold }
                Caption { x:38; y:42; text: visible ? panel.metrics.subtitle(panel.key,panel.s) : ""; font.pixelSize: 11; color: "#aaaab0" }
                Spark {
                    x:12; y:59; width: parent.width-24; height: 44
                    metrics: panel.metrics; metric: panel.key==="disk" ? "read" : panel.key; tint: panel.spec[3]
                    second: panel.key==="down" ? "up" : panel.key==="disk" ? "write" : ""
                    ceiling: panel.key==="power" || panel.key==="down" || panel.key==="disk" ? 0 : 100
                }
            }
            Rectangle {
                width: parent.width; height: 18+panel.rows.length*21; radius: 18; color: "#111111"
                Column {
                    x:12;y:9;width: parent.width-24
                    Repeater {
                        model: panel.rows.length
                        RowLayout {
                            required property int index
                            width: parent.width; height: 21
                            Caption { Layout.fillWidth: true; color:"#a8a8ad"; font.pixelSize:11; text: panel.rows[index]?.[0] ?? "" }
                            Caption { font.pixelSize:11; text: panel.rows[index]?.[1] ?? "" }
                        }
                    }
                }
            }
            Rectangle {
                visible: panel.hasApps
                width: parent.width; height: 50+Math.max(1,panel.apps.length)*22; radius:18; color:"#111111"
                Caption {
                    x:12;y:14;font.pixelSize:11;color:"#aaaab0"
                    text: ({cpu:"Hardware usage · CPU",ram:"Memory by app · RSS",gpu:"GPU engine time by app",down:"Apps using network · TCP",power:"Process activity · CPU time"})[panel.key] || ""
                }
                IconButton { anchors.right:parent.right; anchors.rightMargin:7; y:6; text:"Open System Monitor"; glyph:"external"; size:13; onClicked: panel.host.launch(["plasma-systemmonitor"]) }
                Caption { visible: !panel.apps.length; x:12; y:38; font.pixelSize:11; color:"#999"; text: panel.s.detail===panel.key ? "Waiting for activity…" : "Measuring…" }
                Column {
                    x:12; y:35; width: parent.width-24
                    Repeater {
                        model: panel.apps.length
                        RowLayout {
                            required property int index
                            readonly property var app: panel.apps[index] || ["",0,0]
                            width: parent.width; height: 22
                            Rectangle {
                                width:15;height:15;radius:4
                                color: Qt.hsla((app[0].charCodeAt(0)||0)%31/31,.55,.48,1)
                                Caption { anchors.centerIn:parent; text: app[0][0]?.toUpperCase() ?? ""; font.pixelSize:10; font.bold:true }
                            }
                            Caption { Layout.fillWidth:true; font.pixelSize:11; text:app[0] }
                            Caption {
                                font.pixelSize:11; color:"#c0c0c5"
                                text: panel.key==="ram" ? panel.metrics.bytes(app[1]) : panel.key==="down" ?
                                    "↓ "+panel.metrics.rate(app[1])+"    ↑ "+panel.metrics.rate(app[2]) : app[1].toFixed(1)+"%"
                            }
                        }
                    }
                }
            }
        }
    }
}
