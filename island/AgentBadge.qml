import QtQuick
import QtQuick.Layouts

IconButton {
    id: badge
    required property var host
    readonly property var session: host.liveAgent
    readonly property bool claude: session.provider === 1
    readonly property string name: claude ? "Claude Code" : "Codex"
    readonly property string stat: session.context != null ? session.context + "% ctx"
        : session.tokens != null ? (session.tokens >= 1000 ? Math.round(session.tokens / 1000) + "K" : session.tokens) + " tok" : ""
    readonly property color accent: session.status === "Done" ? "#66e5ab" :
        session.status === "Stopped" ? "#ff927c" : claude ? "#ffb587" : "#aebaff"
    objectName: "agentBadge"
    glyph: ""
    visible: !!session.status && !host.reading
    implicitWidth: 150
    implicitHeight: Math.min(26, host.config.barHeight - 4)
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
    background: Rectangle {
        radius: height / 2
        color: badge.hovered || badge.visualFocus ? "#292932" : "#17171d"
        Behavior on color {
            enabled: badge.host.config.motion
            ColorAnimation { duration: 300 }
        }
    }
    contentItem: RowLayout {
        spacing: 5
        AgentIcon {
            Layout.leftMargin: 4
            Layout.preferredWidth: Math.min(18, badge.height - 5)
            Layout.preferredHeight: Layout.preferredWidth
            provider: badge.session.provider ?? 0
        }
        Caption {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: (badge.session.status || "") + (badge.session.active > 1 ? " +" + (badge.session.active - 1) : "")
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
        Caption {
            Layout.rightMargin: 8
            text: badge.stat
            color: badge.accent
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }
}
