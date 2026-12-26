import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

Item {
    id: res
    required property var host
    readonly property var dataSource: host.metrics
    readonly property var s: dataSource.sample
    readonly property int tab: host.resourceIndex
    readonly property var tabs: [["CPU", "cpu", "#49d4b4"], ["Memory", "memory", "#b69aff"], ["Energy", "power", "#b8e078"], ["Disk", "disk", "#f5b068"], ["Network", "network", "#61b9ef"]]
    readonly property color tint: tabs[tab][2]
    readonly property var apps: s.detail === host.resourceKey ? s.apps || [] : []
    readonly property var series: dataSource.history.slice(tab === 0 ? -24 : -36)
    function size(v) {
        return dataSource.bytes(v).replace("GB", "GiB").replace("MB", "MiB");
    }
    function value(a) {
        return tab === 1 ? size(a[1]) : tab >= 3 ? dataSource.rate(a[1] + (a[2] || 0)) : a[1].toFixed(1) + "%";
    }
    component Small: Caption {
        font.pixelSize: 11
        color: "#a6a6ac"
    }
    RowLayout {
        width: parent.width
        spacing: 4
        Repeater {
            model: res.tabs
            AbstractButton {
                id: button
                required property int index
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 27
                HandCursor {}
                background: Rectangle {
                    radius: 14
                    color: button.index === res.tab ? Qt.rgba(res.tint.r, res.tint.g, res.tint.b, .17) : button.hovered ? "#242429" : "#101011"
                }
                contentItem: Item {
                    Row {
                        anchors.centerIn: parent
                        spacing: 5
                        Glyph {
                            name: button.modelData[1]
                            size: 14
                            tint: button.modelData[2]
                        }
                        Small {
                            text: button.modelData[0]
                            color: button.index === res.tab ? "white" : "#bbb"
                        }
                    }
                }
                onClicked: res.host.resourceIndex = index
            }
        }
        Orb {
            glyph: "pin"
            text: res.host.config.resourcePin ? "Unpin Resources" : "Pin Resources in closed notch"
            tint: res.host.config.resourcePin ? res.tint : "white"
            onClicked: {
                const cfg = res.host.config;
                cfg.resourcePin = !cfg.resourcePin;
                if (cfg.resourcePin)
                    cfg.compactOrder = ["resources", ...cfg.compactOrder.split(",").filter(k => k !== "resources")].join(",");
            }
        }
        Orb {
            glyph: "close"
            text: "Close"
            onClicked: res.host.overlay = ""
        }
    }
    Rectangle {
        y: 36
        width: 260
        height: 130
        radius: 18
        color: "#151516"
        Loader {
            x: 13
            y: 10
            width: parent.width - 26
            height: parent.height - 20
            active: !!res.s.cores
            sourceComponent: [processor, memory, energy, io, io][res.tab]
        }
        Small {
            visible: !res.s.cores
            anchors.centerIn: parent
            text: res.dataSource.failed ? "Sensors unavailable" : "Reading sensors…"
        }
    }
    Rectangle {
        x: 270
        y: 36
        width: parent.width - x
        height: 130
        radius: 18
        color: "#151516"
        RowLayout {
            x: 12
            y: 5
            width: parent.width - 20
            height: 24
            Caption {
                Layout.fillWidth: true
                text: ["CPU · 100% per core", "Memory footprint", "Activity · CPU time", "Read + write", "Received + sent"][res.tab]
                font.pixelSize: 12
            }
            Small {
                text: res.tab === 1 ? "Now" : "1 s"
            }
            Orb {
                width: 21
                height: 21
                size: 12
                glyph: "info"
                text: "Measurement details"
                onClicked: res.host.showMetric([0, 2, 6, 5, 4][res.tab])
            }
        }
        // The sampler reports up to eight ranks. Keep the viewport and its
        // delegates alive across snapshots, even during kinetic scrolling.
        Flickable {
            id: processes
            objectName: "processRanks"
            x: 10
            y: 33
            width: parent.width - 20
            height: 89
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: Math.max(height, res.apps.length * 30 - 3)
            onContentHeightChanged: {
                if (contentY > contentHeight - height)
                    contentY = contentHeight - height;
            }
            ScrollBar.vertical: ScrollBar { width: 3 }
            Column {
                spacing: 3
                Repeater {
                    model: res.apps.length
                    Rectangle {
                        readonly property var modelData: res.apps[index] || [" ", 0, 0]
                        required property int index
                        width: processes.width
                        height: 27
                        radius: 9
                        color: "#202022"
                        Rectangle {
                            height: 27
                            Behavior on width { enabled: res.host.config.motion; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                            width: parent.width * Math.min(1, parent.modelData[1] / Math.max(1, res.apps[0]?.[1] || 1))
                            radius: 9
                            color: Qt.rgba(res.tint.r, res.tint.g, res.tint.b, .10)
                        }
                        RowLayout {
                            x: 8
                            height: parent.height
                            width: parent.width - 16
                            Rectangle {
                                width: 16
                                height: 16
                                radius: 5
                                color: Qt.hsla((modelData[0].charCodeAt(0) % 53) / 53, .45, .36, 1)
                                Caption {
                                    anchors.centerIn: parent
                                    text: modelData[0].slice(0, 1).toUpperCase()
                                    font.pixelSize: 10
                                }
                            }
                            Caption {
                                text: modelData[0]
                                Layout.fillWidth: true
                                font.pixelSize: 11
                            }
                            Caption {
                                text: res.value(modelData)
                                font.pixelSize: 11
                                color: res.tint
                            }
                        }
                    }
                }
            }
        }
        Small {
            visible: !res.apps.length
            anchors.centerIn: processes
            text: res.s.detail === res.host.resourceKey ? "Waiting for activity…" : "Measuring…"
        }
    }
    component Stats: Row {
        required property var entries
        width: parent.width
        y: 76
        Repeater {
            model: parent.entries
            Column {
                required property var modelData
                width: parent.width / 3
                spacing: 3
                Small {
                    text: modelData[0]
                }
                Caption {
                    text: modelData[1]
                    font.pixelSize: 12
                    color: modelData[2] || res.tint
                }
            }
        }
    }
    component Chart: Spark {
        metrics: res.dataSource
        samples: res.series
        showScale: false
        tint: res.tint
        metric: res.host.resourceKey
    }
    Component {
        id: processor
        Item {
            Canvas {
                width: 109
                height: 70
                property real load: res.s.cpu || 0
                onLoadChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.translate(54, 58);
                    for (let i = 0; i < 36; i++) {
                        c.save();
                        c.rotate(-1.68 + i * .096);
                        c.fillStyle = i < load * .36 ? "#43d4b1" : "#39393d";
                        c.fillRect(-1.6, -52, 3.2, 12);
                        c.restore();
                    }
                }
                Caption {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 31
                    text: parent.load.toFixed(1) + "%"
                    font.pixelSize: 20
                }
            }
            Small {
                x: 121
                y: 2
                text: "All cores · 24s"
            }
            Chart {
                x: 121
                y: 23
                width: 110
                height: 40
            }
            Stats {
                entries: [["User", res.dataSource.percent(res.s.user)], ["System", res.dataSource.percent(res.s.system)], ["Idle", res.dataSource.percent(res.s.idle)]]
            }
        }
    }
    Component {
        id: memory
        Item {
            id: mem
            property real kernel: res.s.kernel || 0
            property real apps: Math.max(0, (res.s.used || 0) - kernel - (res.s.compressed || 0))
            Caption {
                text: "≈ " + ((res.s.used || 0) / 1073741824).toFixed(2)
                font.pixelSize: 23
            }
            Small {
                x: 89
                y: 11
                text: "/ " + Math.round(res.s.total / 1073741824) + " GiB"
            }
            Small {
                anchors.right: parent.right
                text: "Pressure"
            }
            Small {
                anchors.right: parent.right
                y: 13
                text: res.dataSource.pressure(res.s)
                color: "#67debb"
            }
            Grid {
                columns: 20
                y: 33
                spacing: 2
                Repeater {
                    model: 100
                    Rectangle {
                        required property int index
                        width: 9.7
                        height: 6.5
                        radius: 1.7
                        property real mark: (index + .5) * res.s.total / 100
                        color: mark < mem.apps ? "#9c88ed" : mark < mem.apps + mem.kernel ? "#ed80a3" : mark < res.s.used ? "#69cce6" : "#29292b"
                    }
                }
            }
            Stats {
                entries: [["Apps ≈", res.size(mem.apps)], ["Kernel", res.size(mem.kernel), "#ed80a3"], ["Compressed", res.size(res.s.compressed), "#69cce6"]]
            }
        }
    }
    Component {
        id: energy
        Item {
            Small {
                text: res.s.status || "No battery"
            }
            Caption {
                y: 16
                text: res.dataSource.watts(res.s.power)
                font.pixelSize: 24
            }
            Caption {
                anchors.right: parent.right
                text: res.dataSource.percent(res.s.battery)
                color: res.tint
            }
            Small {
                anchors.right: parent.right
                y: 25
                text: res.dataSource.batteryTime(res.s)
            }
            Chart {
                y: 47
                width: parent.width
                height: 41
                ceiling: 0
            }
            Small {
                y: 93
                text: "CPU temperature"
            }
            Small {
                y: 93
                anchors.right: parent.right
                text: res.dataSource.temp(res.s.temp)
                color: res.tint
            }
        }
    }
    Component {
        id: io
        Item {
            Row {
                width: parent.width
                Repeater {
                    model: 2
                    Column {
                        required property int index
                        width: parent.width / 2
                        spacing: 3
                        Small {
                            text: (res.tab === 3 ? ["↓ Read", "↑ Write"] : ["↓ Received", "↑ Sent"])[index]
                            color: index ? "#fd8980" : res.tint
                        }
                        Caption {
                            text: res.dataSource.rate(res.s[(res.tab === 3 ? ["read", "write"] : ["down", "up"])[index]])
                            font.pixelSize: 16
                        }
                    }
                }
            }
            Chart {
                id: transfer
                y: 42
                height: 48
                width: parent.width
                ceiling: 0
                metric: res.tab === 3 ? "read" : "down"
                second: res.tab === 3 ? "write" : "up"
            }
            Small {
                y: 95
                text: "−36s"
            }
            Small {
                y: 95
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Peak " + res.dataSource.rate(Math.max(0, ...res.series.map(s => Math.max(s[transfer.metric] || 0, s[transfer.second] || 0))))
            }
            Small {
                y: 95
                anchors.right: parent.right
                text: "Now"
            }
        }
    }
}
