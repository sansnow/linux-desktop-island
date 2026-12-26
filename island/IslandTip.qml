import QtQuick
import QtQuick.Effects

// One non-interactive overlay for all icon buttons, outside the Wayland input mask.
Item {
    id: tip
    required property bool motion
    property Item target: null
    property string label: ""
    property string shortcut: ""
    property bool showing: false

    function request(button) {
        if (target === button) return
        showing = false
        target = button
        delay.restart()
    }
    function dismiss(button) {
        if (button && target !== button) return
        delay.stop()
        showing = false
        target = null
    }
    onTargetChanged: if (!target) showing = false

    Timer {
        id: delay
        interval: 380
        onTriggered: {
            const button = tip.target
            if (!button?.wantsTip) return
            tip.label = button.text
            tip.shortcut = button.tipShortcut
            tip.place(button)
            tip.showing = true
        }
    }
    function place(button) {
        const box = button.mapToItem(parent, Qt.rect(0, 0, button.width, button.height))
        const gap = 9
        const margin = 8
        const left = box.x - width - gap
        const right = box.x + box.width + gap
        const above = box.y - height - gap
        const below = box.y + box.height + gap
        let px = box.x + (box.width - width) / 2
        let py = box.y + (box.height - height) / 2
        if (button.tipSide < 0 && left >= margin) px = left
        else if (button.tipSide > 0 && right + width <= parent.width - margin) px = right
        else if (button.tipBelow && below + height > parent.height - margin) px = right
        else py = button.tipBelow || above < margin ? below : above
        x = Math.round(Math.max(margin, Math.min(px, parent.width - width - margin)))
        y = Math.round(Math.max(margin, Math.min(py, parent.height - height - margin)))
    }

    width: title.implicitWidth + 24 + (shortcut ? keys.width + 5 : 0)
    height: 32
    z: 100
    enabled: false
    visible: opacity > 0
    opacity: showing ? 1 : 0
    scale: 0.95 + 0.05 * opacity
    Behavior on opacity {
        enabled: tip.motion
        NumberAnimation { duration: tip.showing ? 125 : 80; easing.type: Easing.OutCubic }
    }
    RectangularShadow {
        anchors.fill: parent
        radius: bubble.radius; blur: 12; offset: Qt.vector2d(0, 3)
        color: "#75000000"
    }
    Rectangle {
        id: bubble
        anchors.fill: parent
        radius: 14
        gradient: Gradient {
            GradientStop { position: 0; color: "#29292c" }
            GradientStop { position: 1; color: "#171719" }
        }
        border.color: "#33ffffff"
        Text {
            id: title
            x: 12; anchors.verticalCenter: parent.verticalCenter
            text: tip.label; textFormat: Text.PlainText
            color: "#fafafa"; font.pixelSize: 12; font.weight: Font.DemiBold
        }
        Rectangle {
            id: keys
            visible: tip.shortcut.length > 0
            anchors.right: parent.right; anchors.rightMargin: 7; anchors.verticalCenter: parent.verticalCenter
            width: keyText.implicitWidth + 12; height: 20; radius: 8
            color: "#13ffffff"; border.color: "#16ffffff"
            Text {
                id: keyText
                anchors.centerIn: parent; text: tip.shortcut
                color: "#c8c8ce"; font.pixelSize: 10; font.weight: Font.Medium
            }
        }
    }
}
