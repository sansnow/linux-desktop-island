import QtQuick
import QtQuick.Controls.Basic

ComboBox {
    id: combo
    required property var host
    property list<string> glyphs: []
    property int maximumRows: 8
    readonly property bool motion: host.config.motion
    readonly property string glyph: glyphs[currentIndex] || ""
    implicitWidth: 160
    implicitHeight: 30
    leftPadding: glyph ? 34 : 11
    rightPadding: 32
    hoverEnabled: true
    HandCursor {}
    background: Rectangle {
        color: combo.down ? "#323238" : combo.hovered ? "#29292e" : "#1c1c20"
        radius: 12
        border.color: combo.visualFocus || combo.down ? "#8f85c0" : "#343439"
        Behavior on color {
            enabled: combo.motion
            ColorAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
    Glyph {
        visible: !!combo.glyph
        name: combo.glyph
        size: 15
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        tint: "#c0b4ff"
    }
    indicator: Glyph {
        x: combo.width - 25
        y: (combo.height - height) / 2
        name: "down"
        size: 14
        tint: "#bdbdc6"
        rotation: combo.down ? 180 : 0
        Behavior on rotation {
            enabled: combo.motion
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
    contentItem: Caption {
        text: combo.displayText
        font.pixelSize: 13
        font.weight: Font.Medium
    }
    delegate: ActionMenuItem {
        required property int index
        required property var modelData
        width: ListView.view.width
        text: combo.textRole ? modelData[combo.textRole] : modelData
        glyph: combo.glyphs[index] || ""
        selected: combo.currentIndex === index
        highlighted: combo.highlightedIndex === index
        motion: combo.motion
    }
    popup: Popup {
        // A separate Wayland popup loses focus on the layer-shell panel.
        popupType: Popup.Item
        y: combo.height + 4
        width: combo.width
        height: Math.min(combo.maximumRows, combo.count) * 32 + padding * 2
        padding: 6
        transformOrigin: Item.Top
        onVisibleChanged: combo.host.dialogOpen = visible
        enter: MenuMotion { enabled: combo.motion }
        exit: MenuMotion { enabled: combo.motion; opening: false }
        background: MenuSurface {}
        contentItem: ListView {
            clip: true
            model: combo.delegateModel
            currentIndex: combo.highlightedIndex
            highlightMoveDuration: 0
            boundsBehavior: Flickable.StopAtBounds
            ScrollIndicator.vertical: ScrollIndicator {}
        }
    }
}
