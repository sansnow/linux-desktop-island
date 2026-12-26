import QtQuick
import QtQuick.Controls.Basic

Menu {
    id: menu
    property bool motion: true
    popupType: Popup.Window
    padding: 6
    transformOrigin: Item.TopLeft
    background: MenuSurface { implicitWidth: 184 }
    enter: MenuMotion { enabled: menu.motion }
    exit: MenuMotion { enabled: menu.motion; opening: false }
}
