import QtQuick

Transition {
    id: motion
    property bool opening: true
    ParallelAnimation {
        NumberAnimation {
            property: "opacity"
            from: motion.opening ? 0 : 1
            to: motion.opening ? 1 : 0
            duration: 300
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            property: "scale"
            from: motion.opening ? 0.94 : 1
            to: motion.opening ? 1 : 0.94
            duration: 300
            easing.type: Easing.OutCubic
        }
    }
}
