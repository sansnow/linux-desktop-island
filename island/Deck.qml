import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell.Services.UPower

Item {
    id: deck
    required property var host
    readonly property var cfg: host.config
    readonly property string view: host.overlay
    readonly property var battery: UPower.displayDevice
    property var actions: ({
            shelf: ["File Shelf", "shelf", "#fff"],
            timer: ["Timer", "timer", "#bd9aff"],
            weather: ["Weather", "weather", "#ffda58"],
            resources: ["Resources", "system", "#3ed7c7"],
            calendar: ["Calendar", "calendar", "#fa8181"],
            music: ["Music", "music", "#ff5875"],
            mirror: ["Mirror", "capture", "#57cff8"]
        })
    function choose(key) {
        if (key === view)
            host.overlay = "";
        else if (["timer", "weather", "calendar", "mirror"].includes(key)) {
            const i = host.layouts.findIndex(l => l.split(",").includes(key));
            if (i >= 0) {
                cfg.layoutIndex = i;
                host.overlay = "";
            } else {
                host.overlay = key;
            }
        } else
            host.overlay = key;
    }
    Keys.onLeftPressed: host.cycle(-1)
    Keys.onRightPressed: host.cycle(1)
    focus: true
    RowLayout {
        width: parent.width
        height: 32
        spacing: 5
        Orb {
            glyph: "pair"
            text: "Activities"
            objectName: "activities"
            fill: deck.view === "edit" ? "#414142" : "#252527"
            onClicked: deck.choose("edit")
        }
        Repeater {
            model: deck.cfg.pins.split(",").filter(Boolean)
            Orb {
                required property string modelData
                property var spec: deck.actions[modelData]
                property bool lit: deck.view === modelData || !deck.view && deck.host.pair.includes(modelData)
                text: spec[0]
                glyph: spec[1]
                tint: lit ? spec[2] : "white"
                fill: lit ? Qt.rgba(tint.r, tint.g, tint.b, .16) : "#121213"
                onClicked: deck.choose(modelData)
            }
        }
        Item {
            Layout.fillWidth: true
        }
        QuickLevel {
            objectName: "quickVolume"
            readonly property var audio: deck.host.sink?.audio
            visible: !!audio && deck.width >= 450
            glyph: audio?.muted ? "muted" : "volume"
            label: audio?.muted ? "Unmute" : "Mute"
            accent: audio?.muted ? "#93939c" : "#e4dbff"
            amount: audio?.volume || 0
            onActivate: audio.muted = !audio.muted
            onAdjust: level => {
                audio.volume = level
                if (level > 0) audio.muted = false
            }
        }
        Repeater {
            model: deck.host.light.displays
            QuickLevel {
                required property int index
                required property var model
                visible: index === 0 && deck.width >= 450
                glyph: "sun"
                label: "Brightness"
                accent: "#ffe1a3"
                amount: model.brightness / Math.max(1, model.maxBrightness)
                onActivate: deck.host.select("controls")
                onAdjust: level => deck.host.light.setBrightness(model.displayName, Math.max(1, Math.round(level * model.maxBrightness)))
            }
        }
        AbstractButton {
            Layout.preferredHeight: 26
            Layout.preferredWidth: deck.host.liveAgent.status ? 90 : 78
            HandCursor {}
            background: Rectangle {
                radius: 13
                color: parent.hovered || deck.view === "lens" ? "#302938" : "#19191b"
            }
            contentItem: Row {
                spacing: 4
                leftPadding: 5
                AgentIcon {
                    visible: !!deck.host.liveAgent.status
                    provider: deck.host.liveAgent.provider ?? 0
                    width: 18
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    visible: !deck.host.liveAgent.status
                    width: 18
                    height: 18
                    radius: 9
                    anchors.verticalCenter: parent.verticalCenter
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "#d99afd"
                        }
                        GradientStop {
                            position: 1
                            color: "#166eb9"
                        }
                    }
                    Glyph {
                        name: "agents"
                        size: 14
                        anchors.centerIn: parent
                    }
                }
                Caption {
                    height: parent.height
                    text: deck.host.liveAgent.status || "Agents"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
            onClicked: deck.choose("lens")
        }
        Orb {
            glyph: "settings"
            text: "Settings"
            onClicked: deck.host.select("settings")
            onPressAndHold: deck.host.showMenu()
        }
        Orb {
            visible: !!deck.battery?.isPresent
            glyph: ""
            text: batteryGauge.summary
            width: 30
            height: 30
            contentItem: BatteryRing {
                id: batteryGauge
                metrics: deck.host.metrics
                motion: deck.cfg.motion
            }
            onClicked: deck.host.showMetric(3)
        }
    }
    Item {
        id: stage
        anchors.fill: parent
        anchors.topMargin: 42
        property var screens: ({
                music: player,
                timer: dial,
                calendar: week,
                weather: sky,
                mirror: mirror,
                shelf: shelf,
                resources: resources,
                edit: edit,
                lens: lens,
                lyrics: player
            })
        property var keys: deck.view ? (["timer", "calendar", "weather", "mirror"].includes(deck.view) ? ["music", deck.view] : [deck.view]) : deck.host.pair
        onKeysChanged: if (deck.cfg.motion)
            appear.restart()
        NumberAnimation {
            id: appear
            target: stage
            property: "opacity"
            from: .28
            to: 1
            duration: 300
        }
        Repeater {
            model: stage.keys
            Loader {
                required property string modelData
                required property int index
                width: stage.keys.length === 1 ? stage.width : (stage.width - 12) / 2
                height: stage.height
                x: index * (width + 12)
                sourceComponent: stage.screens[modelData]
            }
        }
        DragHandler {
            enabled: !deck.view
            target: null
            yAxis.enabled: false
            onActiveChanged: if (!active && Math.abs(translation.x) > 58)
                deck.host.cycle(translation.x < 0 ? 1 : -1)
        }
        WheelHandler {
            enabled: !deck.view
            orientation: Qt.Horizontal
            onWheel: e => {
                const delta = e.pixelDelta.x || e.angleDelta.x;
                if (!cool.running && Math.abs(delta) > 3) {
                    deck.host.cycle(delta < 0 ? 1 : -1);
                    cool.start();
                }
            }
        }
        Timer {
            id: cool
            interval: 420
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height + 5
        spacing: 5
        visible: !deck.view
        Repeater {
            model: deck.host.layouts.length
            AbstractButton {
                required property int index
                width: 12
                height: 10
                HandCursor {}
                background: Rectangle {
                    radius: 2
                    color: parent.index === deck.cfg.layoutIndex ? "#aaa" : "#383838"
                    anchors.centerIn: parent
                    implicitHeight: 4
                    implicitWidth: parent.index === deck.cfg.layoutIndex ? 10 : 4
                    width: implicitWidth
                    height: 4
                }
                onClicked: deck.cfg.layoutIndex = index
            }
        }
    }
    Component {
        id: player
        TilePlayer {
            host: deck.host
        }
    }
    Component {
        id: week
        Week {
            host: deck.host
        }
    }
    Component {
        id: dial
        TimerDial {
            host: deck.host
        }
    }
    Component {
        id: sky
        Sky {
            host: deck.host
        }
    }
    Component {
        id: mirror
        Rectangle {
            color: "#171719"
            radius: 18
            CameraPage {
                host: deck.host
                anchors.fill: parent
                anchors.margins: 8
                small: true
            }
        }
    }
    Component {
        id: shelf
        Shelf {
            host: deck.host
        }
    }
    Component {
        id: edit
        Activities {
            host: deck.host
            actions: deck.actions
        }
    }
    Component {
        id: resources
        Resources {
            host: deck.host
        }
    }
    Component {
        id: lens
        Lens {
            host: deck.host
        }
    }
}
