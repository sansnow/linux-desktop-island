import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io

Item {
    id: lens
    required property var host
    readonly property int provider: host.lensProvider
    property bool details: false
    property var report: host.lensData[provider] || {}
    property var session: report.session || {}
    property var limit: report.limits?.primary
    property var days: report.days || []
    property color tint: provider ? "#eb9463" : "#65bfff"
    function refresh() {
        if (host.config.lensAccess && !scan.running)
            scan.running = true;
    }
    Component.onCompleted: if (Date.now() - host.lensUpdated > 60000)
        refresh()
    Process {
        id: scan
        command: ["/usr/bin/python3", "-B", Quickshell.shellPath("lens.py")]
        stdout: StdioCollector {
            onStreamFinished: if (text) {
                lens.host.lensData = JSON.parse(text);
                lens.host.lensUpdated = Date.now();
            }
        }
    }
    function dateAt(i) {
        const day = new Date();
        day.setDate(day.getDate() - 13 + i);
        return Qt.formatDate(day, "MMM d");
    }
    function count(v) {
        return v >= 1e9 ? (v / 1e9).toFixed(1) + "B" : v >= 1e6 ? (v / 1e6).toFixed(1) + "M" : v >= 1e3 ? Math.round(v / 1e3) + "K" : String(v || 0);
    }
    function remaining(l) {
        return l && (!l.reset || l.reset * 1000 > Date.now()) ? Math.round(l.left) + "% left" : "Unavailable";
    }
    function status() {
        if (host.liveAgent.provider === provider)
            return [host.liveAgent.status, session.project].filter(Boolean).join(" · ");
        if (!session.updated)
            return scan.running ? "Reading local usage…" : "No local session";
        return (session.done ? "Finished" : Date.now() - session.updated * 1000 < 120000 ? "Working" : "Idle") + " · " + session.project;
    }
    Column {
        visible: !lens.host.config.lensAccess
        anchors.centerIn: parent
        spacing: 14
        Caption {
            text: "Agent Lens"
            font.pixelSize: 18
            font.bold: true
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Caption {
            width: 408
            horizontalAlignment: Text.AlignHCenter
            text: "Read local Codex and Claude Code logs for project names, recent activity and 14 days of usage."
            wrapMode: Text.Wrap
            color: "#aaa"
            font.pixelSize: 13
        }
        Chip {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Enable local usage"
            onClicked: {
                lens.host.config.lensAccess = true;
                lens.refresh();
            }
        }
    }
    Item {
        anchors.fill: parent
        visible: lens.host.config.lensAccess
        RowLayout {
            width: parent.width
            Repeater {
                model: ["Codex", "Claude Code"]
                IconButton {
                    id: tab
                    required property int index
                    required property string modelData
                    readonly property bool selected: lens.provider === index
                    readonly property var today: lens.host.lensData[index]?.days?.[13]
                    glyph: ""
                    tint: index ? "#ffa578" : "#85caff"
                    text: modelData + "  ·  " + (today == null ? "Reading local usage…" :
                        today.toLocaleString(Qt.locale(), "f", 0) + " tokens today")
                    Accessible.name: text
                    Accessible.role: Accessible.PageTab
                    Accessible.selected: selected
                    implicitWidth: row.implicitWidth + 20
                    implicitHeight: 32
                    onClicked: lens.host.lensProvider = index
                    background: Rectangle {
                        radius: 11
                        color: tab.selected ? Qt.rgba(tab.tint.r, tab.tint.g, tab.tint.b, tab.hovered ? .24 : .16)
                            : tab.hovered ? "#252528" : "#151517"
                        border.color: tab.visualFocus ? tab.tint : "transparent"
                        Behavior on color {
                            enabled: lens.host.config.motion
                            ColorAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }
                    }
                    contentItem: Item {
                        Row {
                            id: row
                            anchors.centerIn: parent
                            spacing: 6
                            AgentIcon { provider: tab.index; width: 17 }
                            Caption {
                                height: 17
                                text: tab.modelData
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Caption {
                                height: 17
                                visible: lens.width >= 450 && tab.today != null
                                text: lens.count(tab.today)
                                color: tab.selected ? tab.tint : "#b1b1bb"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }
            Caption {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: lens.status()
                color: "#c8c8ce"
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 12
            }
            Orb {
                glyph: "reset"
                text: "Refresh local usage"
                enabled: !scan.running
                onClicked: lens.refresh()
            }
        }
        Column {
            y: 45
            width: 148
            spacing: 7
            Caption {
                text: (lens.limit?.minutes ? lens.limit.minutes / 60 + "h" : "5h") + " limit"
                font.pixelSize: 12
                color: "#bbb"
            }
            Caption {
                text: lens.remaining(lens.limit)
                font.pixelSize: lens.limit ? 24 : 16
            }
            Rectangle {
                width: 138
                height: 5
                radius: 3
                color: "#303033"
                Rectangle {
                    width: parent.width * (lens.limit?.left || 0) / 100
                    height: 5
                    radius: 3
                    color: lens.tint
                }
            }
            Caption {
                text: lens.limit?.reset ? "Resets " + Qt.formatDateTime(new Date(lens.limit.reset * 1000), "MMM d hh:mm") : "Local logs only"
                font.pixelSize: 11
                color: "#aaa"
            }
            Chip {
                implicitHeight: 25
                text: lens.details ? "Overview" : "Session details"
                onClicked: lens.details = !lens.details
            }
        }
        Rectangle {
            x: 159
            y: 47
            width: 1
            height: 112
            color: "#2b2b30"
        }
        Column {
            visible: lens.details
            x: 180
            y: 52
            spacing: 12
            Caption {
                text: "Weekly limit  ·  " + lens.remaining(lens.report.limits?.secondary)
            }
            Caption {
                text: lens.report.context?.window ? "Context used " + Math.round(100 * lens.report.context.used / lens.report.context.window) + "%  ·  Window " + lens.count(lens.report.context.window) : "Context unavailable"
            }
            Caption {
                text: "Today  ·  " + lens.count(lens.days[13]) + " tokens"
            }
        }
        Item {
            id: plot
            visible: !lens.details
            x: 173
            y: 45
            width: parent.width - x
            height: 120
            property int active: pointer.hovered ? Math.min(13, Math.max(0, Math.floor(pointer.point.position.x / width * 14))) : 13
            property real max: Math.max(1, ...lens.days)
            Caption {
                text: lens.dateAt(plot.active) + "   " + lens.count(lens.days[plot.active]) + " tokens"
                font.pixelSize: 12
            }
            Caption {
                anchors.right: parent.right
                visible: !pointer.hovered && plot.width > 300 && lens.days.length > 0
                text: "Hover for daily usage"
                font.pixelSize: 11
                color: "#9999a3"
            }
            Row {
                y: 22
                width: parent.width
                height: 76
                Repeater {
                    model: lens.days
                    Item {
                        required property int index
                        required property real modelData
                        height: parent.height
                        width: parent.width / 14
                        Rectangle {
                            anchors.fill: parent
                            color: plot.active === parent.index ? "#252528" : "transparent"
                            radius: 4
                        }
                        Rectangle {
                            visible: !lens.provider
                            anchors.bottom: parent.bottom
                            x: 3
                            width: parent.width - 6
                            height: Math.max(1, 76 * parent.modelData / plot.max)
                            radius: 3
                            gradient: Gradient {
                                GradientStop {
                                    position: 0
                                    color: "#6dbdff"
                                }
                                GradientStop {
                                    position: 1
                                    color: "#245380"
                                }
                            }
                        }
                    }
                }
            }
            Canvas {
                visible: !!lens.provider
                y: 22
                width: parent.width
                height: 76
                property var values: lens.days
                onValuesChanged: requestPaint()
                onVisibleChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    const g = c.createLinearGradient(0, 0, width, 0);
                    g.addColorStop(0, "#ffad66");
                    g.addColorStop(.5, "#5bcffb");
                    g.addColorStop(1, "#f58dc6");
                    c.strokeStyle = g;
                    c.lineWidth = 2;
                    c.beginPath();
                    values.forEach((v, i) => c.lineTo(width * (i + .5) / 14, 74 - 72 * v / plot.max));
                    c.stroke();
                }
            }
            HoverHandler {
                id: pointer
            }
            RowLayout {
                width: parent.width
                y: 103
                Repeater {
                    model: [0, 7, 13]
                    Caption {
                        required property int modelData
                        Layout.fillWidth: true
                        text: lens.dateAt(modelData)
                        font.pixelSize: 11
                        color: "#aaa"
                        horizontalAlignment: modelData === 0 ? Text.AlignLeft : modelData === 7 ? Text.AlignHCenter : Text.AlignRight
                    }
                }
            }
        }
    }
}
