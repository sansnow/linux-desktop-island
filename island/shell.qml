//@ pragma UseQApplication
// SPDX-License-Identifier: GPL-3.0-or-later
// Linux adaptation of Vorssaint's NotchView, NotchLayout and quick access motion.
import QtQuick
import QtCore
import Qt.labs.platform as Platform
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import org.kde.plasma.private.brightnesscontrolplugin as Plasma

PanelWindow {
    id: win
    anchors.top: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "pico-island"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    color: "transparent"
    // Only the visible control shapes receive clicks. The Wayland surface
    // stays the same size during a spring to avoid compositor round trips.
    // Include room for side hints without enlarging the input mask.
    implicitWidth: Math.min(976, screen.width)
    readonly property alias islandTip: hints
    IslandTip { id: hints; motion: prefs.motion }
    onPageChanged: {
        hints.dismiss()
        metricIndex = -1
        musicExtra = 0
    }
    onExpandedChanged: hints.dismiss()
    implicitHeight: Math.min(600, screen.height)
    mask: Region {
        item: surface
        radius: surface.radius
        topLeftRadius: surface.topLeftRadius; topRightRadius: surface.topRightRadius
        Region { item: leftTop; radius: 22 }
        Region { item: leftBottom; radius: 22 }
        Region { item: rightTop; radius: 22 }
        Region { item: rightBottom; radius: 22 }
        Region { item: bottomKey; radius: 22 }
    }
    Settings {
        id: prefs
        location: Qt.resolvedUrl("file://" + Quickshell.statePath("island.ini"))
        property bool hoverOpen: false
        property bool calendarAccess: false
        property bool watchNotifications: false
        property bool closeOnExit: false
        property bool openActivity: true
        property bool showReading: true
        property bool motion: true
        property bool returnHome: false
        property bool edgeNotch: true
        property int offset: 2
    }
    property bool expanded: false
    property bool pinned: false
    property bool awake: false
    property string watchStatus: "Select a screen or window in Plasma, then draw an area to watch for changes."
    readonly property bool watching: watcher.running
    function toggleWatch() {
        if (watcher.running) { watcher.running=false; watchStatus="Stopped"; return }
        collapse()
        watchStatus="Waiting for screen selection…"
        watcher.running=true
    }
    Process {
        id:watcher
        command:["/usr/bin/python3",Quickshell.shellPath("watch.py")]
        stdout:SplitParser { onRead: line=>win.watchStatus=line }
        onExited: code=>{ if(code>0)win.watchStatus="Screen capture unavailable or cancelled.";else if(win.watchStatus!=="Change detected")win.watchStatus="Stopped" }
    }
    property int awakeMinutes: 0
    function keepAwake(minutes) {
        const stop = awake && awakeMinutes === minutes
        awake = false
        awakeMinutes = minutes
        awake = !stop
    }
    onAwakeChanged: { if (!awake) awakeMinutes=0 }
    Timer { interval: Math.max(1, win.awakeMinutes)*60000; running: win.awake && win.awakeMinutes>0; onTriggered: win.awake=false }
    property string page: "controls"
    property string lastPage: "controls"
    property var players: Mpris.players.values.filter(p => p.isPlaying || (p.trackTitle && p.canPlay))
    property string playerId: ""
    property var player: players.find(p => p.dbusName === playerId) ?? players.find(p => p.isPlaying) ?? players[0] ?? null
    property var sink: Pipewire.defaultAudioSink
    property var mic: Pipewire.defaultAudioSource
    property int metricIndex: -1
    property bool panelOpen: false
    property int panelTab: 3
    readonly property alias metrics: telemetry
    readonly property bool systemVisible: expanded && page === "system"
    readonly property bool inDetail: systemVisible && metricIndex >= 0
    readonly property string activeMetric: inDetail ? telemetry.cards[metricIndex][0] : ""
    Telemetry {
        id: telemetry
        active: win.systemVisible || (win.panelOpen && win.panelTab >= 3 && win.panelTab <= 6)
        detail: win.inDetail ? win.activeMetric : win.panelOpen && win.panelTab === 4 ? "network" : ""
    }
    function showPanel(tab) {
        panelTab = tab
        panelOpen = true
        if (!pinned) collapse()
    }
    function showMetric(index) {
        panelOpen = false
        select("system")
        metricIndex = index
    }
    Platform.SystemTrayIcon {
        visible: true; icon.name: "utilities-system-monitor"; tooltip: "Pico Island"
        onActivated: reason => {
            if (reason === Platform.SystemTrayIcon.Trigger) {
                if (win.panelOpen) win.panelOpen = false
                else win.showPanel(win.panelTab)
            }
        }
    }
    PanelWindow {
        id: flyout
        visible: win.panelOpen
        anchors.top: true; anchors.right: true
        margins.top: 8; margins.right: 10
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "pico-panel"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        color: "transparent"; implicitWidth: 332; implicitHeight: Math.min(screen.height-100,664)
        readonly property alias islandTip: panelHint
        IslandTip { id: panelHint; motion: prefs.motion }
        Loader {
            anchors.fill: parent; active: win.panelOpen
            sourceComponent: Component { Dashboard { host: win } }
        }
    }
    readonly property var modules: [
        ["controls","Controls","C"], ["volume","Volume mixer","V","mixer"], ["music","Now Playing","M"],
        ["clipboard","Clipboard","B"], ["capture","Recent captures","S"], ["folder","Files","F"],
        ["cpu","System","I","system"], ["tools","Tools","T"], ["calendar","Calendar","A"],
        ["bell","Notifications","N"], ["timer","Timer","R"], ["capture","Camera mirror","W","camera"],
        ["downloads","Downloads","D"], ["notes","Scratchpad","P"], ["agents","AI Agents","G"], ["watch","Watch","O"]
    ]
    readonly property string heading: inDetail ? (metricIndex === 5 ? "Disks" : telemetry.cards[metricIndex][1]) :
        page === "settings" ? "Dynamic Island" : page === "explore" ? "" :
        modules.find(m=>(m[3] || m[0]) === page)?.[1] || ""
    readonly property var sizes: ({
        controls: [532,244], music: [532,254+musicExtra], timer: [532,timerMode === 1 ? 266 : 190],
        explore: [532,338], mixer: [532,328], calendar: [532,328], notes: [532,328],
        bell: [532,328], settings: [532,428], system: [532,inDetail ? 384 : 318],
        tools: [532,338], camera: [532,328], downloads: [532,328], folder: [532,328],
        clipboard: [532,328], capture: [532,328], agents: [532,328], watch: [532,328]
    })
    property int musicExtra: 0
    readonly property var desired: sizes[page] || sizes.controls
    readonly property bool playing: !!player?.isPlaying
    readonly property bool showTitle: playing && (coverHover.hovered || songNotice.running)
    readonly property bool reading: volumeTip.running && prefs.showReading
    readonly property int restingWidth: reading ? 226 : timing ? (sessionLabel ? 290 : 170) : playing ? (showTitle ? 296 : 242) : prefs.edgeNotch ? 168 : 140
    readonly property int bodyWidth: Math.min(desired[0],width-124)
    property var pads: [""]
    property int padIndex: 0
    readonly property string note: pads[padIndex] ?? ""
    property string closedNote: ""
    property bool noteError: false
    property var shelf: []
    function select(key) {
        if (!sizes[key]) return
        if (key !== "explore" && key !== "settings") lastPage = key
        panelOpen = false
        metricIndex = -1
        surface.forceActiveFocus()
        page = key
        expanded = true
    }
    function explore() { select(page === "explore" && expanded ? lastPage : "explore") }
    function open() {
        select(prefs.openActivity && timing ? "timer" :
               prefs.openActivity && playing ? "music" : prefs.returnHome ? "controls" : lastPage)
    }
    function collapse() {
        metricIndex = -1
        musicExtra = 0
        pinned = false
        expanded = false
        hoverTimer.stop()
    }
    function toggle() { if (expanded) collapse(); else open() }
    function launch(args) { if (!pinned) collapse(); Quickshell.execDetached(args) }
    function dropFiles(urls) {
        shelf = [...new Set(shelf.concat(Array.from(urls, u => u.toString()).filter(u => u.startsWith("file:"))))]
        select("folder")
    }

    IdleInhibitor { enabled: win.awake; window: win }
    PwObjectTracker { objects: [win.sink,win.mic].filter(Boolean) }
    Timer { id: songNotice; interval: 2500 }
    Connections {
        target: win.player
        function onTrackTitleChanged() { if (win.playing && !win.expanded) songNotice.restart() }
    }
    property string readingIcon: "volume"
    property real readingValue: 0
    function showReading(icon, value) {
        if (startup.running || expanded || !prefs.showReading) return
        readingIcon = icon
        readingValue = value
        volumeTip.restart()
    }
    function showVolume() {
        const audio = sink?.audio
        if (audio) showReading(audio.muted ? "muted" : "volume", audio.muted ? 0 : audio.volume)
    }
    Timer { id: volumeTip; interval: 1300 }
    Timer { id: startup; running: true; interval: 950 }
    Connections {
        target: win.sink?.audio ?? null
        function onVolumesChanged() { win.showVolume() }
        function onMutedChanged() { win.showVolume() }
    }

    Connections {
        target: win.mic?.audio ?? null
        function onMutedChanged() { win.showReading("mic",win.mic.audio.muted ? 0 : win.mic.audio.volume) }
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() { win.showReading("battery",UPower.displayDevice?.percentage ?? 0) }
    }
    Plasma.ScreenBrightnessControl { id: brightness; isSilent: true }
    readonly property alias light: brightness
    Instantiator {
        model: brightness.displays
        delegate: QtObject {
            required property var model
            property real level: model.brightness / Math.max(1,model.maxBrightness)
            onLevelChanged: win.showReading("sun",level)
        }
    }
    property string pomodoroName: ""
    readonly property string sessionLabel: timerMode === 1 && timing ? pomodoroName.trim() : ""
    property int timerMode: 0
    property int minutes: 15
    property bool timing: false
    property bool paused: false
    property int seconds: 0
    property double epoch: 0
    property int phase: 0
    readonly property string timeText: formatTime(seconds)
    function formatTime(n) { return String(Math.floor(n/60)).padStart(2,"0")+":"+String(Math.floor(n%60)).padStart(2,"0") }
    function resume() {
        paused = false
        epoch = Date.now() + (timerMode === 2 ? -1 : 1)*seconds*1000
    }
    function begin() {
        timing = true
        seconds = timerMode === 2 ? 0 : timerMode === 1 && phase%2 ? (phase === 7 ? 15 : 5)*60 : minutes*60
        resume()
    }
    function stop() { timing = false; paused = false; phase = 0; seconds = 0 }
    Timer {
        interval: 1000; repeat: true; running: win.timing && !win.paused
        onTriggered: {
            if (win.timerMode === 2) { win.seconds = Math.floor((Date.now()-win.epoch)/1000); return }
            win.seconds = Math.max(0, Math.ceil((win.epoch-Date.now())/1000))
            if (win.seconds) return
            const next = win.timerMode === 1 && win.phase < 7
            Quickshell.execDetached(["notify-send","Pico Island",next ? (win.phase%2 ? "Focus time" : "Time for a break") : "Timer finished"])
            if (next) { win.phase++; win.begin() } else win.stop()
        }
    }
    FileView {
        id: pad
        path: Quickshell.statePath("scratchpad.txt")
        printErrors: false
        onLoaded: win.pads = [text(), ...win.pads.slice(1)]
        onSaveFailed: win.noteError = true
        onSaved: win.noteError = false
    }
    FileView {
        id: extraPads
        path: Quickshell.statePath("tabs.json")
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text())
                if (!Array.isArray(saved) || saved.some(p=>typeof p !== "string")) throw Error()
                win.pads = [win.pads[0], ...saved]
            } catch (_) { win.noteError = true }
        }
        onSaveFailed: win.noteError = true
    }
    function updateNote(value) {
        if (value === note) return
        pads[padIndex] = value
        padsChanged()
        save.restart()
    }
    function saveNotes() {
        save.stop()
        pad.setText(pads[0])
        extraPads.setText(JSON.stringify(pads.slice(1)))
    }
    Timer { id: save; interval: 220; onTriggered: win.saveNotes() }
    Connections {
        target: Qt.application
        function onAboutToQuit() { if (save.running) win.saveNotes() }
    }

    IpcHandler {
        target: "island"
        function toggle(): void { win.toggle() }
        function panel(): void { win.showPanel(3) }
        function metric(index: int): void { if (index>=0 && index<7) win.showMetric(index) }
        function openPage(key: string): void { win.select(key) }
        function status(): string { return win.expanded ? win.page : "compact" }
        function quit(): void { Qt.quit() }
    }
    Menu {
        id: context
        popupType: Popup.Window
        ActionMenuItem { text: "Explore"; onTriggered: win.select("explore") }
        ActionMenuItem { text: "Keep Open"; checkable: true; checked: win.pinned; onTriggered: { if (!win.expanded) win.open(); win.pinned = !win.pinned } }
        ActionMenuItem { text: "System panel"; onTriggered: win.showPanel(3) }
        ActionMenuItem { text: "Settings…"; onTriggered: win.select("settings") }
        ActionMenuItem { text: "Collapse"; enabled: win.expanded; onTriggered: win.collapse() }
        MenuSeparator {}
        ActionMenuItem { text: "Quit Pico Island"; onTriggered: Qt.quit() }
    }
    Timer { id: hoverTimer; interval: 250; onTriggered: if (!win.expanded && !context.visible) win.open() }
    Timer {
        id: exitTimer; interval: 180
        onTriggered: if (!win.pinned && !context.visible && !hovered && prefs.closeOnExit) win.collapse()
        readonly property bool hovered: over.hovered || leftTop.hovered || leftBottom.hovered || rightTop.hovered || rightBottom.hovered || bottomKey.hovered
        onHoveredChanged: if (hovered) stop(); else if (win.expanded) restart()
    }
    Timer { id: lostFocus; interval: 120; onTriggered: if (!win.pinned && !context.visible && !surface.Window.active && !over.hovered) win.collapse() }
    Rectangle {
        id: surface
        anchors.horizontalCenter: parent.horizontalCenter
        y: prefs.edgeNotch ? 0 : prefs.offset
        width: win.expanded ? win.bodyWidth : win.restingWidth
        height: win.expanded ? win.desired[1] : prefs.edgeNotch ? 32 : 28
        color: "black"
        radius: Math.min(28,height/2)
        topLeftRadius: prefs.edgeNotch ? 0 : radius
        topRightRadius: topLeftRadius
        Repeater {
            model: prefs.edgeNotch ? 2 : 0
            Canvas {
                required property int index
                width: Math.min(14,surface.height*.19); height: width
                x: index === 0 ? -width+.5 : surface.width-.5
                transform: Scale { origin.x: width/2; xScale: index === 0 ? 1 : -1 }
                onWidthChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d")
                    c.clearRect(0,0,width,height)
                    c.beginPath(); c.moveTo(0,0); c.lineTo(width,0); c.lineTo(width,height)
                    c.bezierCurveTo(width,height*.447715,width*.552285,0,0,0)
                    c.fillStyle = "black"; c.fill()
                }
            }
        }
        focus: true
        Window.onActiveChanged: if (!Window.active && win.expanded) lostFocus.restart()
        Behavior on width { enabled: prefs.motion; NumberAnimation { duration: win.expanded ? 440 : 300; easing.type: win.expanded ? Easing.OutBack : Easing.OutCubic; easing.overshoot: .85 } }
        Behavior on height { enabled: prefs.motion; NumberAnimation { duration: win.expanded ? 380 : 260; easing.type: win.expanded ? Easing.OutBack : Easing.OutCubic; easing.overshoot: .72 } }
        Keys.onEscapePressed: if (win.inDetail) win.metricIndex = -1; else if (win.page === "explore" && win.expanded) win.explore(); else win.collapse()
        Keys.onPressed: event => {
            if (!win.expanded) return
            if ((event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.AltModifier)) {
                const m = win.modules.find(m => m[2].charCodeAt(0) === event.key)
                if (m) { win.select(m[3] || m[0]); event.accepted = true }
            }
        }
        HoverHandler {
            id: over
            onHoveredChanged: if (hovered && !win.expanded && prefs.hoverOpen) hoverTimer.restart(); else hoverTimer.stop()
        }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: context.popup() }
        TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: win.player?.togglePlaying() }
        MouseArea {
            anchors.fill: parent
            cursorShape: win.expanded ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: event => { if (!win.expanded || event.y<36) win.toggle() }
            onWheel: event => {
                if (win.expanded) { event.accepted=false; return }
                const a = win.sink?.audio
                if (a) a.volume = Math.max(0,Math.min(1,a.volume+event.angleDelta.y/4000))
            }
        }
        DropArea {
            anchors.fill: parent
            onEntered: drag => { if (drag.hasUrls) win.select("folder"); else drag.accepted = false }
            onDropped: drop => { win.dropFiles(drop.urls); drop.accept(Qt.CopyAction) }
        }
        Item {
            anchors.fill: parent
            visible: !win.expanded && surface.height < 45
            RowLayout {
                visible: win.reading
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                Glyph { name: win.readingIcon; size: 14 }
                Rectangle {
                    Layout.fillWidth: true; height: 5; radius: 3; color: "#454545"
                    Rectangle { height: 5; radius: 3; width: parent.width * Math.min(1,win.readingValue); color: "white" }
                }
                Caption { font.pixelSize: 11; text: Math.round(win.readingValue*100)+"%" }
            }
            RowLayout {
                visible: !win.reading && win.timing
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8
                Glyph { name: win.paused ? "pause" : "timer"; tint: "#ff9f0a"; size: 15 }
                Caption {
                    visible: !!win.sessionLabel
                    Layout.fillWidth: true; Layout.minimumWidth: 0
                    text: win.sessionLabel; font.pixelSize: 12; font.weight: Font.Medium
                }
                Caption { Layout.fillWidth: !win.sessionLabel; Layout.minimumWidth: implicitWidth; text: win.timeText; horizontalAlignment: Text.AlignRight; color: "#ff9f0a"; font.pixelSize: 13 }

            }
            Item {
                visible: !win.reading && !win.timing && win.playing
                anchors.fill: parent
                Artwork {
                    x: 5; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: prefs.edgeNotch ? 5 : 11; player: win.player
                    HoverHandler { id: coverHover }
                }
                Caption {
                    visible: win.showTitle; x: 34; y: 0; height: 28; width: Math.max(0,parent.width-70)
                    text: win.player?.trackTitle || win.player?.identity || ""; font.pixelSize: 12; font.weight: Font.Medium
                }
                Item {
                    width: 32; height: 28; anchors.right: parent.right
                    HoverHandler { id: barsHover }
                    Row {
                        anchors.centerIn: parent; visible: !barsHover.hovered; spacing: 2
                        Repeater {
                            model: 6
                            Rectangle {
                                required property int index
                                width: 2; height: 11; radius: 1; color: "#ff375f"; anchors.verticalCenter: parent.verticalCenter
                                transform: Scale {
                                    origin.y: 5.5
                                    SequentialAnimation on yScale {
                                        running: win.playing && !win.expanded && !win.timing && !barsHover.hovered
                                        loops: Animation.Infinite
                                        NumberAnimation { to: .28; duration: 180+index*61 }
                                        NumberAnimation { to: 1; duration: 300-index*57 }
                                    }
                                }
                            }
                        }
                    }
                    IconButton { visible: barsHover.hovered; glyph: "pause"; size: 12; onClicked: win.player?.togglePlaying() }
                }
            }
        }
        RowLayout {
            x:14; y:0; height:36; width: parent.width-28
            visible: win.expanded && surface.width >= win.bodyWidth-8
            IconButton {
                visible: win.inDetail || win.page==="explore"
                glyph: "back"; size: 13; text: "Back"
                onClicked: if (win.inDetail) win.metricIndex = -1; else win.explore()
            }
            Caption { text: win.heading; font.pixelSize:16; font.weight:Font.DemiBold; Layout.fillWidth:true }
            IconButton {
                glyph:"more"; text:"Dynamic Island"; size:16
                onClicked: context.popup()
            }
        }
        Loader {
            id: body
            width: win.bodyWidth-28
            anchors.horizontalCenter: parent.horizontalCenter
            y: 48
            height: win.desired[1]-y-16
            active: win.expanded
            visible: surface.width >= win.bodyWidth-8 && surface.height >= win.desired[1]-10
            sourceComponent: pages[win.page] ?? null
            property var pages: ({
                agents: agentView, watch: watchView, bell: notificationView, controls: controlsView, explore: gallery, mixer: mixerView, timer: timerView, music: musicView,
                calendar: calendarView, notes: notesView, system: systemView, settings: settingsView,
                tools: toolsView, downloads: filesView, folder: filesView, clipboard: clipboardView,
                camera: cameraView, capture: captureView
            })
            onLoaded: fade.restart()
            onVisibleChanged: if (visible) fade.restart()
            NumberAnimation { id: fade; target: body; property: "opacity"; from: 0; to: 1; duration: prefs.motion ? 125 : 0 }
        }
    }
    component Quick: IconButton {
        required property string key
        property int side: 0
        property int row: 0
        property real progress: win.expanded ? 1 : 0
        Behavior on progress { enabled: prefs.motion; NumberAnimation { duration: win.expanded ? 380 : 160; easing.type: Easing.OutCubic } }
        width: progress > 0 ? 44 : 0; height: width
        scale: .4+.6*progress; opacity: progress
        visible: progress > 0; enabled: win.expanded
        x: win.width/2 + side*(surface.width/2 - 14 + 48*progress)-22
        y: side === 0 ? surface.y+surface.height-36+48*progress : surface.y+36+row*54
        glyph: key === "mixer" ? "volume" : key === "explore" ? (win.page === key ? "back" : "grid") : key
        tipSide: side
        tipBelow: side === 0
        text: win.page === key ? (key === "explore" ? "Back" : "Controls") : key[0].toUpperCase()+key.slice(1)
        tipShortcut: {
            const action = win.page === key && key !== "explore" ? "controls" : key
            const entry = win.modules.find(m => (m[3] || m[0]) === action)
            return entry ? "Ctrl+Alt+" + entry[2] : ""
        }
        onClicked: key === "explore" ? win.explore() : win.select(win.page === key ? "controls" : key)
        background: Rectangle {
            radius: 22; color: parent.hovered ? "#1c1c1c" : "black"
            border.color: win.page === parent.key || parent.visualFocus ? "#999999" : "#292929"
        }
    }
    Quick { id: leftTop; key: "explore"; side: -1 }
    Quick { id: leftBottom; key: "timer"; side: -1; row: 1 }
    Quick { id: rightTop; key: "settings"; side: 1 }
    Quick { id: rightBottom; key: "mixer"; side: 1; row: 1 }
    Quick { id: bottomKey; key: "music" }
    Component { id: notificationView; Notifications { host: win; settings: prefs } }
    Component { id: controlsView; Controls { host: win } }
    Component { id: gallery; Explore { host: win } }
    Component { id: mixerView; Mixer { host: win } }
    Component { id: timerView; TimerPage { host: win } }
    Component { id: musicView; Music { host: win } }
    Component { id: systemView; Monitor { host: win } }
    Component { id: agentView; Agents {} }
    Component { id: watchView; Watch { host:win } }
    Component { id: calendarView; CalendarPage { settings:prefs } }
    Component { id: notesView; Notes { host: win } }
    Component { id: settingsView; Preferences { host: win; settings: prefs } }
    Component { id: toolsView; Tools { host: win } }
    Component { id: filesView; Files { host: win } }
    Component { id: clipboardView; ClipboardPage { host: win } }
    Component { id: cameraView; CameraPage {} }
    Component { id: captureView; Captures { host: win } }
}
