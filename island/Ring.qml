import QtQuick

Canvas {
    property real level: 0
    property color tint: "white"
    onLevelChanged: requestPaint()
    onTintChanged: requestPaint()
    onPaint: {
        const p = getContext("2d");
        p.reset();
        p.lineWidth = 2;
        p.lineCap = "round";
        for (let i of [0, 1]) {
            p.strokeStyle = i ? tint : "#38383c";
            p.beginPath();
            p.arc(width / 2, height / 2, width / 2 - 1.5, -Math.PI / 2, Math.PI * 2 * (i ? Math.max(0, Math.min(level, 1)) : 1) - Math.PI / 2);
            p.stroke();
        }
    }
}
