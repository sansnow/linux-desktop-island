import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic

ColumnLayout {
    id: editor
    objectName: "editor"
    required property var host
    required property var actions
    readonly property var cfg: host.config
    property var options: ["music", "calendar", "weather", "timer", "mirror"]
    property var names: ["Music", "Calendar", "Weather", "Timer", "Mirror"]
    function change(list, index) {
        cfg.layoutIndex = Math.max(0, Math.min(index, list.length - 1));
        cfg.layouts = list.join(";");
    }
    function setTile(side, key) {
        const pair = host.pair.slice();
        if (!key)
            changePage("music");
        else {
            if (pair[1 - side] === key)
                pair[1 - side] = pair[side] || "calendar";
            pair[side] = key;
            if (pair.length === 1 && key !== "music")
                pair.push(key === "calendar" ? "music" : "calendar");
            changePage(pair.join(","));
        }
    }
    function changePage(value) {
        const l = host.layouts.slice();
        l[cfg.layoutIndex] = value;
        change(l, cfg.layoutIndex);
    }
    component LabelText: Caption {
        font.pixelSize: 12
        color: "#aaa"
    }
    RowLayout {
        Caption {
            text: "Activities"
            font.pixelSize: 17
            font.bold: true
            Layout.fillWidth: true
        }
        Chip {
            text: "Explore"
            onClicked: editor.host.select("explore")
        }
        Chip {
            text: "Settings"
            onClicked: editor.host.select("settings")
        }
        Chip {
            text: "Done"
            accent: true
            onClicked: editor.host.overlay = ""
        }
    }
    RowLayout {
        LabelText {
            text: "Page"
        }
        Repeater {
            model: editor.host.layouts.length
            Chip {
                required property int index
                text: index + 1
                accent: editor.cfg.layoutIndex === index
                onClicked: editor.cfg.layoutIndex = index
            }
        }
        Orb {
            glyph: "plus"
            text: "Add page"
            enabled: editor.host.layouts.length < 8
            onClicked: editor.change([...editor.host.layouts, "calendar,weather"], editor.host.layouts.length)
        }
        Orb {
            glyph: "close"
            text: "Delete page"
            enabled: editor.host.layouts.length > 1
            onClicked: editor.change(editor.host.layouts.filter((_, i) => i !== editor.cfg.layoutIndex), editor.cfg.layoutIndex)
        }
    }
    RowLayout {
        Repeater {
            model: 2
            ComboBox {
                id: box
                required property int index
                Layout.fillWidth: true
                HandCursor {}
                model: index && editor.host.pair[0] === "music" ? editor.names.concat(["Full-width music"]) : editor.names
                currentIndex: editor.host.pair[index] ? editor.options.indexOf(editor.host.pair[index]) : 5
                onActivated: i => editor.setTile(index, editor.options[i])
                background: Rectangle {
                    color: "#202023"
                    radius: 11
                }
                indicator: Glyph {
                    x:box.width-26; y:(box.height-height)/2
                    name:"down";size:14
                }
                contentItem: Caption {
                    text: box.displayText
                    leftPadding: 10
                    font.pixelSize: 13
                }
                onDownChanged: editor.host.dialogOpen = down
            }
        }
    }
    LabelText {
        text: "Header shortcuts  ·  Select up to five"
    }
    RowLayout {
        Repeater {
            model: Object.keys(editor.actions)
            Orb {
                required property string modelData
                readonly property var list: editor.cfg.pins.split(",").filter(Boolean)
                readonly property bool chosen: list.includes(modelData)
                width: 38
                height: 32
                glyph: editor.actions[modelData][1]
                text: editor.actions[modelData][0]
                fill: chosen ? "#343240" : "#141416"
                tint: chosen ? editor.actions[modelData][2] : "#808084"
                onClicked: editor.cfg.pins = (chosen ? list.filter(k => k !== modelData) : list.length >= 5 ? list : [...list, modelData]).join(",")
            }
        }
        Item {
            Layout.fillWidth: true
        }
        Chip {
            text: "Resources"
            onClicked: editor.host.overlay = "resources"
        }
    }
    LabelText {
        text: "Closed notch priority  ·  Click to move first"
    }
    RowLayout {
        Repeater {
            model: editor.cfg.compactOrder.split(",")
            Chip {
                required property string modelData
                text: editor.actions[modelData]?.[0] || "Battery"
                onClicked: editor.cfg.compactOrder = [modelData, ...editor.cfg.compactOrder.split(",").filter(k => k !== modelData)].join(",")
            }
        }
    }
    RowLayout {
        LabelText {
            text: "Hover delay"
        }
        Level {
            Layout.fillWidth: true
            to: 1000
            stepSize: 25
            value: editor.cfg.delay
            onMoved: editor.cfg.delay = Math.round(value)
        }
        Caption {
            text: editor.cfg.delay + " ms"
            font.pixelSize: 11
        }
        LabelText {
            text: "Height"
        }
        Level {
            Layout.fillWidth: true
            from: 26
            to: 48
            stepSize: 1
            value: editor.cfg.barHeight
            onMoved: editor.cfg.barHeight = Math.round(value)
        }
        Caption {
            text: editor.cfg.barHeight + " px"
            font.pixelSize: 11
        }
    }
}
