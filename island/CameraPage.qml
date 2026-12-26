import QtQuick
import QtMultimedia
import QtQuick.Layouts
import QtQuick.Controls.Basic
Item {
    id: preview
    required property var host
    property bool small:false
    property bool started: false
    property bool choosing: false
    Loader {
        id: devices
        active: preview.choosing
        sourceComponent: Component {
            Item { property MediaDevices inputs: MediaDevices {} }
        }
    }
    property string failure: ""
    Loader {
        anchors.fill: parent
        active: preview.started && choose.count > 0
        sourceComponent: Component {
            VideoOutput {
                id: output
                mirrored: true
                property CaptureSession session: CaptureSession {
                    camera: Camera {
                        active: preview.started
                        cameraDevice: devices.item.inputs.videoInputs[choose.currentIndex] ?? devices.item.inputs.defaultVideoInput
                        onErrorOccurred: {
                            preview.failure = errorString
                            preview.started = false
                        }
                    }
                    videoOutput: output
                }
            }
        }
        anchors.topMargin: 42
    }
    RowLayout {
        width: parent.width
        visible: devices.active
        IslandCombo {
            id: choose
            maximumRows: preview.small ? 3 : 6
            host: preview.host
            model: devices.item?.inputs.videoInputs ?? []; textRole: "description"; Layout.fillWidth: true
            onCountChanged: if (!count) preview.started = false
        }
        Chip { text: "Stop"; visible: preview.started; onClicked: preview.started = false }
    }
    Column {
        visible: preview.small && !preview.choosing
        anchors.centerIn:parent;spacing:9
        Glyph {anchors.horizontalCenter:parent.horizontalCenter;name:"capture";size:24}
        Caption {text:"Start mirror";font.pixelSize:13}
        HandCursor {}
        TapHandler {onTapped:{preview.choosing=true;preview.started=choose.count>0}}
    }
    RowLayout {
        anchors.centerIn: parent; visible: (!preview.small || preview.choosing) && (!preview.started || !choose.count); spacing: 16
        Rectangle {
            visible:!preview.small; width: 56; height: 56; radius: 18; color: "#111111"
            Glyph { name: "capture"; size: 30; tint: "#aaaaaa"; anchors.centerIn: parent }
        }
        ColumnLayout {
            Caption { visible:!preview.small || !!preview.failure || (devices.active && !choose.count); text: preview.failure || (!devices.active || choose.count ? "Preview your camera in the island." : "No camera connected"); color: "#aaaaaa"; Layout.maximumWidth: 290; wrapMode: Text.Wrap }
            RowLayout {
                Chip {
                    text: preview.small ? "Start mirror" : "Start Camera"; accent: true
                    enabled: !devices.active || choose.count > 0
                    onClicked: { preview.failure = ""; preview.choosing = true; preview.started = choose.count > 0 }
                }
                Chip { visible: !devices.active; text: preview.small ? "Choose" : "Choose camera"; onClicked: preview.choosing = true }
            }
        }
    }
}
