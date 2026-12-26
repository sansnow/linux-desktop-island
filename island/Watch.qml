import QtQuick
import QtQuick.Layouts
ColumnLayout {
    required property var host
    Item { Layout.fillHeight:true }
    Glyph {Layout.alignment:Qt.AlignHCenter;name:"watch";size:38}
    Caption {Layout.fillWidth:true;horizontalAlignment:Text.AlignHCenter;text:host.watchStatus;wrapMode:Text.Wrap}
    Chip {Layout.alignment:Qt.AlignHCenter;accent:true;text:host.watching?"Stop watching":"Choose area";onClicked:host.toggleWatch()}
    Item { Layout.fillHeight:true }
}
