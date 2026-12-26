import QtQuick

IconButton {
    id: badge
    required property var host
    readonly property var session: host.liveAgent
    readonly property bool claude: session.provider === 1
    readonly property string name: claude ? "Claude Code" : "Codex"
    readonly property color accent: session.status === "Done" ? "#66e5ab" :
        session.status === "Stopped" ? "#ff766e" : session.status === "Tool call" ? "#ffc06a" : "#78bcff"
    objectName: "agentBadge"
    glyph: ""
    visible: !!session.status && !host.reading
    implicitWidth: 26
    implicitHeight: host.config.barHeight
    tipBelow: true
    text: [name, session.status, session.active > 1 ? session.active + " active" : "",
           session.tokens != null ? session.tokens.toLocaleString(Qt.locale(), "f", 0) + " tokens last request" : "",
           session.context != null ? "≈ " + session.context + "% context" : ""].filter(Boolean).join("  ·  ")
    onTextChanged: {
        const tip = host?.islandTip
        if (tip?.target === badge && tip.showing) {
            tip.label = text
            tip.place(badge)
        }
    }
    Accessible.name: text
    onClicked: {
        host.lensProvider = session.provider
        host.deck("lens")
    }
    background: Item {}
    contentItem: Item {
        AgentIcon {
            id: icon
            anchors.centerIn: parent
            width: Math.min(19, badge.height - 8)
            provider: badge.session.provider ?? 0
            scale: badge.down ? .92 : badge.hovered || badge.visualFocus ? 1.1 : 1
            Behavior on scale {
                enabled: badge.host.config.motion
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
        }
        Rectangle {
            anchors.right: icon.right
            anchors.bottom: icon.bottom
            anchors.margins: -2
            width: 8
            height: 8
            radius: 4
            border.width: 1
            border.color: "black"
            color: badge.accent
            Behavior on color {
                enabled: badge.host.config.motion
                ColorAnimation { duration: 300 }
            }
        }
    }
}
