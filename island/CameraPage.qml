import QtQuick
import QtMultimedia
import QtQuick.Layouts
import QtQuick.Controls.Basic
Item {
    id: preview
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
        ComboBox {
            id: choose
            model: devices.item?.inputs.videoInputs ?? []; textRole: "description"; Layout.fillWidth: true
            onCountChanged: if (!count) preview.started = false
            HandCursor {}
        }
        Chip { text: "Stop"; visible: preview.started; onClicked: preview.started = false }
    }
    RowLayout {
        anchors.centerIn: parent; visible: !preview.started || !choose.count; spacing: 16
        Rectangle {
            width: 56; height: 56; radius: 18; color: "#111111"
            Glyph { name: "capture"; size: 30; tint: "#aaaaaa"; anchors.centerIn: parent }
        }
        ColumnLayout {
            Caption { text: preview.failure || (!devices.active || choose.count ? "Preview your camera in the island." : "No camera connected"); color: "#aaaaaa"; Layout.maximumWidth: 290; wrapMode: Text.Wrap }
            RowLayout {
                Chip {
                    text: "Start Camera"; accent: true
                    enabled: !devices.active || choose.count > 0
                    onClicked: { preview.failure = ""; preview.choosing = true; preview.started = choose.count > 0 }
                }
                Chip { visible: !devices.active; text: "Choose camera"; onClicked: preview.choosing = true }
            }
        }
    }
}
