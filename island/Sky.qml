import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io

Item {
    id: sky
    required property var host
    readonly property var cfg: host.config
    readonly property var places: JSON.parse(cfg.cities || "[]")
    readonly property var record: host.weatherCache[cfg.city]
    readonly property var hours: record?.hours || []
    readonly property var now: hours[0]
    property bool choosing: !cfg.city
    property bool details: false
    property string error: ""
    function temp(c) {
        return Math.round(cfg.fahrenheit ? c * 1.8 + 32 : c) + "°";
    }
    function symbol(s) {
        if (s.includes("thunder"))
            return "ϟ";
        if (s.includes("snow"))
            return "❄";
        if (s.includes("rain") || s.includes("sleet"))
            return "☂";
        if (s.includes("clear"))
            return s.includes("night") ? "☾" : "☀";
        return "☁";
    }
    function label(s) {
        const name = s.split("_")[0];
        return ({
                clearsky: "Clear sky",
                partlycloudy: "Partly cloudy",
                fair: "Fair",
                cloudy: "Cloudy",
                fog: "Fog"
            })[name] || (name.includes("thunder") ? "Thunderstorms" : name.includes("snow") ? "Snow" : name.includes("sleet") ? "Sleet" : "Rain");
    }
    function refresh(place, force = false) {
        if (!place || getWeather.running)
            return;
        if (typeof place === "object") {
            cfg.city = place.name;
            choosing = false;
            if (!force && Date.now() - (record?.updated || 0) < 1200000)
                return;
        }
        error = "";
        getWeather.command = ["/usr/bin/python3", "-B", Quickshell.shellPath("weather.py"), JSON.stringify(place)];
        getWeather.running = true;
    }
    Component.onCompleted: refresh(places.find(p => p.name === cfg.city))
    Timer {
        interval: 1200000
        running: !!sky.cfg.city
        repeat: true
        onTriggered: sky.refresh(sky.places.find(p => p.name === sky.cfg.city))
    }
    Process {
        id: getWeather
        stdout: StdioCollector {
            onStreamFinished: {
                const result = JSON.parse(text || "{}");
                if (!result.hours?.length) {
                    sky.error = result.error || "Forecast unavailable";
                    return;
                }
                const key = result.place.name;
                sky.cfg.cities = JSON.stringify([result.place, ...sky.places.filter(p => p.name !== key)].slice(0, 6));
                sky.cfg.city = key;
                result.updated = Date.now();
                sky.host.weatherCache = Object.assign({}, sky.host.weatherCache, {
                    [key]: result
                });
                sky.choosing = false;
            }
        }
    }
    Item {
        visible: sky.choosing
        anchors.fill: parent
        TextField {
            id: city
            width: parent.width - 36
            height: 32
            color: "white"
            placeholderText: "City"
            placeholderTextColor: "#aaa"
            leftPadding: 12
            background: Rectangle {
                color: "#222225"
                radius: 15
            }
            onAccepted: sky.refresh(text.trim())
        }
        Orb {
            anchors.right: parent.right
            glyph: "search"
            text: "Find city"
            onClicked: sky.refresh(city.text.trim())
        }
        Flow {
            y: 40
            width: parent.width
            spacing: 4
            Repeater {
                model: sky.places.length ? sky.places : ["San Francisco", "London", "Mumbai"]
                Chip {
                    required property var modelData
                    text: modelData.name || modelData
                    implicitHeight: 27
                    onClicked: sky.refresh(modelData)
                }
            }
        }
        Caption {
            anchors.bottom: parent.bottom
            width: parent.width
            wrapMode: Text.Wrap
            font.pixelSize: 11
            color: "#aaa"
            text: getWeather.running ? "Getting forecast…" : sky.error || "Search via Open-Meteo. Forecast by MET Norway."
        }
    }
    Item {
        visible: !sky.choosing
        anchors.fill: parent
        Caption {
            y: 3
            width: parent.width - 35
            text: sky.cfg.city + "  ⌄"
            font.weight: Font.Medium
            HandCursor {}
            TapHandler {
                onTapped: sky.choosing = true
            }
        }
        Orb {
            anchors.right: parent.right
            glyph: "reset"
            text: "Refresh forecast"
            onClicked: sky.refresh(sky.record?.place || sky.places.find(p => p.name === sky.cfg.city), true)
        }
        Caption {
            y: 31
            font.pixelSize: 42
            text: sky.now ? sky.temp(sky.now.temp) : "—"
            HandCursor {}
            TapHandler {
                onTapped: sky.details = !sky.details
            }
        }
        Caption {
            y: 81
            text: sky.error || (sky.now ? sky.label(sky.now.symbol) : "Loading…")
            font.pixelSize: 13
        }
        Caption {
            y: 98
            color: "#aaa"
            font.pixelSize: 10
            text: !sky.now ? "" : sky.details ? "↓ " + sky.temp(Math.min(...sky.hours.map(h => h.temp))) + "  ↑ " + sky.temp(Math.max(...sky.hours.map(h => h.temp))) + "   " + sky.now.wind + " m/s" : "MET Norway  ·  " + (sky.cfg.fahrenheit ? "°F" : "°C")
            HandCursor {}
            TapHandler {
                onTapped: sky.cfg.fahrenheit = !sky.cfg.fahrenheit
            }
        }
        Rectangle {
            x: parent.width - 118
            y: 19
            width: 118
            height: 94
            color: "transparent"
            Canvas {
                anchors.fill: parent
                property string icon: sky.now?.symbol || ""
                onIconChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    if (!icon)
                        return;
                    const grad = c.createRadialGradient(65, 40, 1, 65, 40, 59);
                    grad.addColorStop(0, "#e9a95c");
                    grad.addColorStop(.55, "#20495e");
                    grad.addColorStop(1, "transparent");
                    c.fillStyle = grad;
                    c.fillRect(0, 0, width, height);
                    if (!icon.includes("night") && !icon.includes("rain")) {
                        c.fillStyle = "#ffdb77";
                        c.beginPath();
                        c.arc(70, 33, 20, 0, 2 * Math.PI);
                        c.fill();
                    }
                    if (icon.includes("clear"))
                        return;
                    for (let y = 15; y < 80; y += 3)
                        for (let x = 8; x < 108; x += 3) {
                            const r = Math.min(Math.hypot(x - 43, y - 41) - 20, Math.hypot(x - 65, y - 54) - 17, Math.hypot(x - 25, y - 55) - 13);
                            if (r < 0) {
                                c.fillStyle = "rgba(255,255,255," + (1 - y / 108) + ")";
                                c.fillRect(x, y, 2.3, 2.3);
                            }
                        }
                }
            }
            Caption {
                visible: !!sky.now && /night|rain|snow/.test(sky.now.symbol)
                anchors.centerIn: parent
                font.pixelSize: 34
                text: sky.symbol(sky.now?.symbol || "")
            }
        }
        Rectangle {
            y: 113
            width: parent.width
            height: 1
            color: "#2a2a2c"
        }
        Row {
            y: 117
            width: parent.width
            Repeater {
                model: sky.hours.slice(1, 6)
                Column {
                    required property var modelData
                    width: parent.width / 5
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.time
                        font.pixelSize: 10
                        color: "#aaa"
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sky.symbol(modelData.symbol)
                        font.pixelSize: 15
                        color: modelData.symbol.includes("clear") ? "#ffcf55" : "#b4dcff"
                    }
                    Caption {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: sky.temp(modelData.temp)
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
