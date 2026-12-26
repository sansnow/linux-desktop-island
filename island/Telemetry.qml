import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

QtObject {
    id: data
    required property bool active
    required property string detail
    property var sample: ({})
    property var history: []
    property bool failed: false
    readonly property var cards: [
        ["cpu","CPU","cpu","#0a94ff"],["gpu","GPU","gpu","#50caff"],["ram","Memory","memory","#50e7dc"],
        ["battery","Battery","battery","#30d158"],["down","Network","network","#64d2ff"],
        ["disk","Available","disk","#bf8aff"],["power","Power","power","#ff9f0a"]]
    function bytes(v) {
        if (v == null) return "—"
        const i = Math.min(4,Math.floor(Math.log(Math.max(1,v))/Math.log(1024)))
        const n = v/Math.pow(1024,i)
        return n.toFixed(i && n<100 ? 1 : 0)+" "+["B","KB","MB","GB","TB"][i]
    }
    function rate(v) { return bytes(v)+"/s" }
    function percent(v) { return v == null ? "—" : Math.round(v)+"%" }
    function watts(v) { return v == null ? "—" : v.toFixed(1)+" W" }
    function temp(v) { return v == null ? "—" : Math.round(v)+" °C" }
    function uptime(v) {
        return v >= 86400 ? Math.floor(v/86400)+"d "+Math.floor(v/3600)%24+"h" :
            Math.floor(v/3600)+"h "+Math.floor(v/60)%60+"m"
    }
    function pressure(s) {
        if (s.pressure == null) return "—"
        return s.pressure > 10 ? "Critical" : s.pressure > 1 ? "Elevated" : "Normal"
    }
    function headline(k,s,large) {
        if (k==="disk" && !large) return bytes(s.free)
        if (k==="power") return watts(s.power)
        if (k==="down") return "↓ "+rate(s.down)
        return percent(s[k])
    }
    function batteryTime(s, device = UPower.displayDevice) {
        const charging = s.status === "Charging"
        if (!charging && s.status !== "Discharging") return ""
        const state = charging ? UPowerDeviceState.Charging : UPowerDeviceState.Discharging
        let seconds = device?.state === state ? (charging ? device.timeToFull : device.timeToEmpty) : 0
        if (!(seconds > 0) && s.power > 0 && s.energy != null) {
            const remaining = charging ? s.capacity - s.energy : s.energy
            seconds = 3600 * remaining / s.power
        }
        if (!(seconds > 0) || !isFinite(seconds)) return "Estimating…"
        const minutes = Math.max(1, Math.round(seconds / 60))
        const duration = minutes < 60 ? minutes + " min" :
            Math.floor(minutes / 60) + "h" + (minutes % 60 ? " " + minutes % 60 + "m" : "")
        return "≈ " + duration + (charging ? " to full" : " left")
    }
    function subtitle(k,s) {
        switch(k) {
        case "cpu": return temp(s.temp)
        case "gpu": return s.gpuTemp ? temp(s.gpuTemp) : s.gpuSource || "Hardware usage"
        case "ram": return bytes(s.used)+" / "+bytes(s.total)
        case "battery": return [s.status || "No battery", batteryTime(s)].filter(Boolean).join(" · ")
        case "down": return "↑ "+rate(s.up)
        case "disk": return bytes(s.free)+" available"
        case "power": return s.status || "No sensor"
        }
        return ""
    }
    function rows(k,s) {
        if (!s.cores) return []
        const tempRow = (v) => v == null ? [] : [["Temperature",temp(v)]]
        switch(k) {
        case "cpu": return [["Hardware usage",percent(s.cpu)], ...tempRow(s.temp),
            ["Clock speed",s.mhz ? (s.mhz/1000).toFixed(2)+" GHz" : "—"],["Up for",uptime(s.uptime)]]
        case "gpu": return [[s.gpuSource || "Hardware usage",percent(s.gpu)], ...tempRow(s.gpuTemp),
            ...(s.gpuMax ? [["Clock speed",s.gpuMHz+" / "+s.gpuMax+" MHz"]] : [])]
        case "ram": return [["Memory used",subtitle(k,s)],["Pressure",pressure(s)],["Compressed (zram)",bytes(s.compressed)],
            ["Cached files",bytes(s.cache)],["Swap used",bytes(s.swap)]]
        case "battery": return [["Charge",percent(s.battery)],["Battery",watts(s.power)+" · "+(s.status || "—")],
            ...tempRow(s.batteryTemp),["Battery health",percent(s.health)],["Cycles",s.cycles ?? "—"]]
        case "down": return [["Download",rate(s.down)],["Upload",rate(s.up)],
            ["This session","↓ "+bytes(s.downTotal)+"    ↑ "+bytes(s.upTotal)],["Local IPv4",s.ip || "—"]]
        case "disk": return [["Home volume",percent(s.disk)+" used"],["Available",bytes(s.free)+" / "+bytes(s.diskTotal)],
            ["Read",rate(s.read)],["Write",rate(s.write)],["This session","↓ "+bytes(s.readTotal)+"    ↑ "+bytes(s.writeTotal)],...tempRow(s.diskTemp)]
        case "power": return [["Battery power",watts(s.power)],["Status",s.status || "—"],
            ["Stored energy",s.energy == null ? "—" : s.energy.toFixed(1)+" Wh"],["Full capacity",s.capacity == null ? "—" : s.capacity.toFixed(1)+" Wh"]]
        }
        return []
    }
    function appendSample(s) {
        // Charts only need scalar readings. Keep app rankings and core lists
        // on the current sample instead of retaining two minutes of them.
        const next = history.slice(-119)
        next.push({
            time: Date.now(), cpu: s.cpu, gpu: s.gpu, ram: s.ram, battery: s.battery,
            down: s.down, up: s.up, read: s.read, write: s.write, power: s.power
        })
        history = next
        sample = s
    }
    function request() { if (sampler.running) sampler.write((detail || "overview")+"\n") }
    onDetailChanged: request()
    property Process sampler: Process {
        running: data.active
        stdinEnabled: true
        command: ["/usr/bin/python3","-B",Quickshell.shellPath("monitor.py")]
        onStarted: { data.failed = false; data.history = []; data.sample = {}; data.request() }
        stdout: SplitParser {
            onRead: line => {
                if (data.active) data.appendSample(JSON.parse(line))
            }
        }
        onExited: code => {
            data.failed = data.active && code !== 0
            if (!data.active) { data.history = []; data.sample = {} }
        }
    }
}
