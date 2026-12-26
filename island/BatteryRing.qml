import QtQuick
import Quickshell.Services.UPower

Ring {
    id: gauge
    required property var metrics
    required property bool motion
    property var device: UPower.displayDevice
    readonly property int mode: device?.state ?? UPowerDeviceState.Unknown
    readonly property bool charging: mode === UPowerDeviceState.Charging
    readonly property bool draining: mode === UPowerDeviceState.Discharging
    readonly property bool full: mode === UPowerDeviceState.FullyCharged
    readonly property bool waiting: mode === UPowerDeviceState.PendingCharge || mode === UPowerDeviceState.PendingDischarge
    readonly property real watts: Math.abs(device?.changeRate || 0)
    // Normalize power to pack size so a tablet and a workstation get comparable warnings.
    readonly property real drain: draining && device.energyCapacity > 0 ? watts / device.energyCapacity : 0
    readonly property int percent: Math.round(Math.min(1, Math.max(0, device?.percentage || 0)) * 100)
    readonly property bool critical: mode === UPowerDeviceState.Empty || (draining && (percent <= 10 || (device.timeToEmpty > 0 && device.timeToEmpty <= 600)))
    readonly property string label: charging ? "Charging" : full ? "Fully charged" :
        mode === UPowerDeviceState.Empty ? "Empty" :
        mode === UPowerDeviceState.PendingCharge ? "Charging paused" :
        mode === UPowerDeviceState.PendingDischarge ? "Discharge pending" :
        draining ? (critical ? "Critical" : drain >= .5 ? "Fast drain" : "Discharging") : "Battery"
    readonly property string eta: metrics.batteryTime({
        status: charging ? "Charging" : draining ? "Discharging" : "",
        energy: device?.energy, capacity: device?.energyCapacity, power: watts
    }, device)
    readonly property string summary: [percent + "%", label, (charging || draining) && watts > 0 ? watts.toFixed(1) + " W" : "", eta].filter(Boolean).join("  ·  ")

    level: device?.percentage ?? 0
    tint: critical ? "#ff475d" : charging ? "#4cec91" : full ? "#21d4ad" : waiting ? "#bbadff" :
          !draining ? "#adb2bf" : percent <= 20 || drain >= .75 ? "#ff9747" :
          drain >= .5 ? "#ffce58" : drain >= .25 ? "#73baff" : "#55d9db"
    Behavior on level {
        enabled: gauge.motion && gauge.visible
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }
    Behavior on tint {
        enabled: gauge.motion && gauge.visible
        ColorAnimation { duration: 300 }
    }
    Caption {
        anchors.centerIn: parent
        font.family: "ZedMono Nerd Font Mono"
        font.weight: Font.ExtraBold
        font.pixelSize: Math.round(gauge.width * (gauge.percent === 100 ? .37 : .44))
        text: gauge.percent
        color: gauge.critical ? gauge.tint : "#fcfcff"
    }
    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: Math.round(gauge.width * .40)
        height: width
        radius: width / 2
        color: "#080809"
        visible: gauge.charging || gauge.waiting || gauge.full || gauge.critical || gauge.drain >= .5
        Glyph {
            anchors.centerIn: parent
            name: gauge.charging ? "bolt" : gauge.waiting ? "pause" : gauge.full ? "check" : "drain"
            tint: gauge.tint
            size: parent.width
        }
    }
}
