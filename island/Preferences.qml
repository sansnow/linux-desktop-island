import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
ColumnLayout {
    id: prefs
    required property var host
    required property var settings
    spacing: 1
    RowLayout {
        IconButton { glyph: "back"; text: "Back"; onClicked: prefs.host.select(prefs.host.lastPage) }
        Caption { text: "Preferences"; font.weight: Font.DemiBold; Layout.fillWidth: true }
        Chip { text: "Quit"; onClicked: Qt.quit() }
    }
    Repeater {
        model: [["Open on hover","hoverOpen"],["Close on pointer exit","autoHide"],["Online lyrics · LRCLIB","onlineLyrics"],["Agent Lens local usage","lensAccess"],["Level indicators","showReading"],["Notifications page access","watchNotifications"],["Calendar events","calendarAccess"],["Animations","motion"],["Attach to top edge","edgeNotch"]]
        RowLayout {
            required property var modelData
            Caption { Layout.fillWidth: true; text: modelData[0]; font.pixelSize: 13 }
            Switch {
                HandCursor {}
                checked: prefs.settings[modelData[1]]
                Accessible.name: modelData[0]
                onClicked: prefs.settings[modelData[1]] = checked
                implicitHeight: 29; implicitWidth: 44
                indicator: Rectangle {
                    width: 37; height: 22; radius: 11; y: 3
                    color: parent.checked ? "#30b554" : "#404043"
                    Rectangle {
                        x: parent.parent.checked ? 17 : 2; y: 2; width: 18; height: 18; radius: 9; color: "white"
                        Behavior on x { enabled: prefs.settings.motion; NumberAnimation { duration: 300 } }
                    }
                }
            }
        }
    }
    RowLayout {
        Caption { text: "Top margin"; font.pixelSize: 13 }
        Level { Layout.fillWidth: true; enabled: !prefs.settings.edgeNotch; to: 80; stepSize: 1; value: prefs.settings.offset; onMoved: prefs.settings.offset = Math.round(value) }
        Caption { text: prefs.settings.offset+" px"; font.pixelSize: 12 }
    }
}
