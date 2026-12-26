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
    QtObject {
        id: fakeSong
        property string trackTitle: "Test A"
        property string trackArtist: "Test artist"
        property string trackAlbum: "Test album"
        property string dbusName: "test"
        property string identity: "Test player"
        property bool isPlaying: true
        property bool positionSupported: true
        property bool lengthSupported: true
        property bool canSeek: true
        property real rate: 1
        property real length: 180
        property real position: 2
        property var metadata: ({"xesam:asText":"[00:01]First line\n[00:03]Next line\n[00:06]"})
    }
    Playback {
        id: synthetic
        player: fakeSong
        detailed: false
        online: false
        showLyrics: false
    }
    property int step: 0
    property int tour: 0
    property int menuStep: 0
    property bool checkingBadge: false
    property var targets: ["mixer","music","system","notes","settings","calendar","camera","tools","bell","capture","folder","downloads","clipboard","agents","watch"]
    Timer {
        interval: 110; running: true; repeat: true
        property int attempts: 0
        onTriggered: {
            if (++attempts > 35) { check(false,"timeout at step "+step+" tour "+tour+" fullscreen "+fullscreen.blocked); return }
            if (step === 0) {
                if (checkingBadge) {
                    if (surface.width !== win.restingWidth || !compactBar.visible) return
                    const badge = findNamed(compactBar, "agentBadge")
                    check(badge.visible && badge.width <= 28 && badge.text.includes("41% context"), "live agent hint")
                    click(badge,badge.width/2,badge.height/2)
                    check(win.overlay === "lens" && win.expanded, "open Agent Lens from badge")
                    win.liveAgent = {}
                    win.deck()
                    win.pinned = true
                    step++
                    attempts = 0
                    return
                }
                if (attempts < 4 || synthetic.loading || !win.visible || surface.width !== win.restingWidth) return
                check(telemetry.batteryTime({status:"Charging",capacity:60,energy:30,power:20},null)==="≈ 1h 30m to full","time to full")
                check(telemetry.batteryTime({status:"Discharging",energy:10,power:20},null)==="≈ 30 min left","time remaining")
                check(telemetry.batteryTime({status:"Full"},null)==="","full battery")
                check(telemetry.batteryTime({status:"Charging",power:0},null)==="Estimating…","unknown estimate")
                check(synthetic.caption === "First line","closed lyric")
                fakeSong.position = 4
                check(synthetic.caption === "Next line","progress")
                fakeSong.isPlaying = false
                synthetic.seek(1)
                check(synthetic.caption === "First line" && fakeSong.position === 1,"paused seek")
                synthetic.seek(9)
                check(synthetic.caption.includes("Test A"),"instrumental gap")
                fakeSong.trackTitle = "Test B"
                fakeSong.metadata = ({"xesam:asText":"[00:01]New track"})
                check(!synthetic.line,"clear old lyrics")
                prefs.autoHide = false
                prefs.hoverOpen = false
                if (!win.expanded) click(surface,70,14)
                check(win.expanded,"compact click")
                win.collapse()
                win.liveAgent = {status:"Working", provider:0, context:41, active:1}
                checkingBadge = true
                attempts = 0
                return
            } else if (step === 1) {
                if (!body.visible) return
                const home=body.item
                check(win.expanded && win.page===(tour===12?"controls":"deck") && !!home,"paired deck")
                if (tour === 0) {
                    if(synthetic.loading) return
                    check(synthetic.line === "New track","lyrics on track change")
                    const source=findNamed(home,"playerSource")
                    click(source,10,10)
                    const picker=findNamed(home,"playerPicker")
                    check(picker.opened,"inline picker")
                    picker.dismiss()
                    check(!picker.opened,"dismiss inline picker")
                    check(win.pair.join(",")==="music,calendar","default pair")
                    click(findNamed(home,"activities"),12,12)
                    check(win.overlay==="edit","layout editor")
                } else if (tour===1) {
                    if(!findNamed(home,"editor")) return
                    const editor=findNamed(home,"editor")
                    // Exercise the actual layer-shell dropdowns through their transitions.
                    if (menuStep < 6) {
                        const right = menuStep < 3
                        const box = findNamed(editor, "activityTile"+(right ? 1 : 0))
                        const popup = box.popup
                        if (menuStep % 3 === 0) {
                            click(box,box.width-15,15)
                        } else if (menuStep % 3 === 1) {
                            if (!popup.opened) return
                            const list = popup.contentItem
                            check(list.Window.window === surface.Window.window && popup.opacity === 1, "visible menu in island")
                            check(list.mapToItem(surface,0,list.height).y <= surface.height, "menu inside input mask")
                            click(list,30,32*(right ? 3 : 2)+15)
                        } else {
                            if (popup.visible) return
                            check(win.pair.join(",")===(right ? "music,timer" : "weather,timer"),"activity selection")
                        }
                        menuStep++
                        attempts=0
                        return
                    }
                    editor.setTile(0,"music")
                    editor.setTile(1,"calendar")
                    win.overlay=""
                    win.cycle(1)
                } else if (tour===2) {
                    check(win.pair[1]==="weather","weather")
                    win.cycle(1)
                } else if (tour===3) {
                    const dial=findNamed(home,"dial")
                    dial.adjust(1)
                    check(dial.total===360,"minute dial")
                    dial.start()
                    check(win.timing && win.seconds===360,"start dial")
                    win.stop()
                    win.cycle(1)
                } else if (tour===4) {
                    check(win.pair[1]==="mirror","mirror")
                    win.deck("lyrics")
                } else if (tour===5) {
                    win.collapse()
                    win.open()
                    check(win.page==="deck" && win.overlay==="lyrics","resume lyrics")
                    win.pinned=true
                    win.deck("lens")
                } else if (tour===6) {
                    win.deck("resources")
                } else if (tour<=11) {
                    if (win.metrics.sample.detail!==win.resourceKey) return
                    const ranks = findNamed(home, "processRanks")
                    const snapshot = telemetry.sample
                    const apps = Array.from({length: 8}, (_, i) => ["Process "+i, 80-i, 0])
                    telemetry.sample = Object.assign({}, snapshot, {apps: apps})
                    ranks.contentY = 98
                    telemetry.sample = Object.assign({}, snapshot, {apps: apps.slice(1).reverse()})
                    check(ranks.contentY === 98, "preserve process scroll on "+win.resourceKey)
                    telemetry.sample = snapshot
                    if(tour===11){prefs.layoutIndex=0;win.select("controls")}
                    else win.resourceIndex++
                } else if (tour===12) {
                    if(!rightBottom.enabled || rightBottom.width<43)return
                    rightBottom.forceActiveFocus(Qt.TabFocusReason)
                }
                if(tour++<12){attempts=0;return}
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
                check(win.shelf.length === 1 && win.overlay === "shelf","shelf")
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
