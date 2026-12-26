    TestEvent { id: simulate }
    Timer { id: failure; interval: 25; onTriggered: Qt.quit() }
    function check(value, message) {
        if (!value) { console.error("SMOKE FAILED",message,win.page,win.expanded); failure.start() }
    }
    function click(item,x,y) { simulate.mouseClick(item,x,y,Qt.LeftButton,Qt.NoModifier,1) }
    property string copiedText: ""
    function findNamed(item, name) {
        if (item.objectName === name) return item
        for (const child of item.children) {
            const found = findNamed(child, name)
            if (found) return found
        }
        return null
    }
    property int step: 0
    property var targets: ["mixer","music","system","notes","settings","calendar","camera","tools","bell","capture","folder","downloads","clipboard","agents","watch"]
    Timer {
        interval: 110; running: true; repeat: true
        property int attempts: 0
        onTriggered: {
            if (++attempts > 35) { check(false,"timeout at step "+step); return }
            if (step === 0) {
                if (attempts < 4 || !win.visible || surface.width !== win.restingWidth) return
                check(telemetry.batteryTime({status:"Charging",capacity:60,energy:30,power:20},null)==="≈ 1h 30m to full","time to full")
                check(telemetry.batteryTime({status:"Discharging",energy:10,power:20},null)==="≈ 30 min left","time remaining")
                check(telemetry.batteryTime({status:"Full"},null)==="","full battery")
                check(telemetry.batteryTime({status:"Charging",power:0},null)==="Estimating…","unknown estimate")
                prefs.openActivity = false
                prefs.hoverOpen = false
                if (!win.expanded) click(surface,70,14)
                win.pinned = true
            } else if (step === 1) {
                if (!body.visible || !rightBottom.enabled) return
                check(win.expanded && body.item && win.page === "controls","open")
                rightBottom.forceActiveFocus(Qt.TabFocusReason)
            } else if (step === 2) {
                if (!hints.showing) {
                    if (!rightBottom.visualFocus) simulate.mouseMove(rightBottom,22,22,1,Qt.NoButton,Qt.NoModifier)
                    return
                }
                check(hints.showing && hints.label === "Mixer" && hints.shortcut === "Ctrl+Alt+V","keyboard focus hint")
                check(hints.x+hints.width <= win.width,"tooltip within panel")
                click(leftTop,22,22)
                check(!hints.showing,"dismiss hint on page change")
                check(win.page === "explore","gallery")
            } else if (step === 3) {
                if (!body.visible) return
                click(leftBottom,22,22)
                check(win.page === "timer","timer")
            } else if (step === 4) {
                if (!body.visible) return
                click(body.item,470,18)
                check(win.timing && win.seconds > 0,"start")
                win.stop()
                click(body.item,110,18)
                check(win.timerMode === 1,"pomodoro tab")
                const field = findNamed(body.item, "pomodoroName")
                field.text = "Study"
                field.textEdited()
                field.accepted()
                check(win.timing && win.sessionLabel === "Study" && win.restingWidth > 170,"named session")
                win.collapse()
                check(win.sessionLabel === "Study","compact name")
                win.phase = 1
                win.begin()
                check(win.sessionLabel === "Study" && win.seconds === 300,"named break")
                win.stop()
                check(!win.sessionLabel,"clear label")
                win.pinned = true
                win.dropFiles(["file:///tmp/example.txt"])
            } else if (step === 5) {
                if (!body.visible) return
                prefs.motion = false
                check(win.shelf.length === 1 && win.page === "folder","shelf")
                win.select(targets[0])
            } else if (step < targets.length+6) {
                check(body.item && win.page === targets[step-6],"pages")
                if (win.page === "clipboard") {
                    if (!body.item.items.length) return
                    click(body.item,100,85)
                    check(win.copiedText === "test","copy clipboard card")
                }
                if (win.page === "calendar") prefs.calendarAccess=true
                if (win.page === "notes") {
                    body.item.add("scratch")
                    check(win.note === "scratch","new tab")
                    body.item.close(1)
                    check(win.note === "" && win.closedNote === "scratch","close tab")
                }
                if (step === targets.length+5) win.showMetric(0)
                else win.select(targets[step-5])
            } else if (step < targets.length+13) {
                if (!telemetry.sample.cores || telemetry.sample.detail !== win.activeMetric) return
                check(win.inDetail && body.item && telemetry.sample.cores,"live detail")
                if (step === targets.length+12) { win.collapse(); win.showPanel(0) }
                else win.showMetric(step-targets.length-5)
            } else if (step < targets.length+23) {
                check(win.panelOpen,"dashboard")
                if (step === targets.length+22) win.panelOpen=false
                else win.panelTab++
            } else {
                check(!body.item && surface.width === win.restingWidth,"collapse")
                console.warn("SMOKE OK")
                Qt.quit()
            }
            attempts = 0
            step++
        }
    }
