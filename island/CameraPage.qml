import QtQuick
import QtMultimedia
import QtQuick.Layouts
import QtQuick.Controls.Basic
Item {
    id: preview
    property bool started: false
    MediaDevices { id: devices }
    CaptureSession {
        camera: Camera {
            id: camera
            active: preview.started
            cameraDevice: devices.videoInputs[choose.currentIndex] ?? devices.defaultVideoInput
            onErrorOccurred: preview.started = false
        }
        videoOutput: output
    }
    RowLayout {
        width: parent.width
        ComboBox {
            id: choose
            model: devices.videoInputs; textRole: "description"; Layout.fillWidth: true
            HandCursor {}
        }
        Chip { text: "Stop"; visible: preview.started; onClicked: preview.started = false }
    }
    VideoOutput { id: output; y: 42; width: parent.width; height: parent.height-y; mirrored: true; visible: preview.started }
    RowLayout {
        anchors.centerIn: parent; visible: !preview.started; spacing: 16
        Rectangle {
            width: 56; height: 56; radius: 18; color: "#111111"
            Glyph { name: "capture"; size: 30; tint: "#aaaaaa"; anchors.centerIn: parent }
        }
        ColumnLayout {
            Caption { text: camera.errorString || (choose.count ? "Preview your camera in the island." : "No camera connected"); color: "#aaaaaa"; Layout.maximumWidth: 290; wrapMode: Text.Wrap }
            Chip { text: "Start Camera"; accent: true; enabled: choose.count > 0; onClicked: preview.started = true }
        }
    }
    Component.onDestruction: camera.stop()
}
