import QtQuick
import QtQuick.Shapes

Item {
    id: root
    required property string name
    property color tint: "white"
    property int size: 18
    implicitWidth: size; implicitHeight: size
    readonly property var paths: ({
        link: "M10 7l3-3a5 5 0 0 1 7 7l-3 3M7 10l-3 3a5 5 0 0 0 7 7l3-3M8 16l8-8",
        calculator: "M5 2h14v20H5zM8 5h8v4H8zM8 13h.5m3 0h.5m3 0h.5M8 17h.5m3 0h.5m3 0h.5",
        windows: "M3 3h14v14H3zM8 21h13V8M3 7h14",
        edges: "M3 8V3h5M16 3h5v5M21 16v5h-5M8 21H3v-5M9 9h6v6H9z",
        keyboard: "M2 5h20v14H2zM5 9h1m3 0h1m3 0h1m3 0h1M5 12h1m3 0h1m3 0h1m3 0h1M8 15h8",
        mouse: "M5 9a7 7 0 1 1 14 0v6a7 7 0 0 1-14 0zM12 5v5",
        touch: "M2 4h20v16H2zM2 15h20m-10 0v5",
        pair: "M2 5h8v14H2zM14 5h8v14h-8z",
        shelf: "M2 13l4-8h12l4 8v6H2zM2 13h6l2 3h4l2-3h6",
        lyrics: "M3 4h18v13H11l-5 4v-4H3zM8 8v4l2-1V8zM14 8v4l2-1V8z",
        pin: "M7 3h10l-1 7 4 5H4l4-5zM12 15v7",
        weather: "M7 13a5 5 0 1 1 9-4M10 2V1M3 6L1 5M4 12H1M6 20a4 4 0 0 1 1-8 6 6 0 0 1 11 1 3.5 3.5 0 1 1 1 7z",
        plus: "M4 12h16M12 4v16",
        share: "M12 3v12M7 8l5-5 5 5M6 10H3v11h18V10h-3",
        reset: "M5 6a9 9 0 1 1-2 9M5 1v6h6",
        info: "M22 12a10 10 0 1 1-20 0a10 10 0 0 1 20 0M12 11v6M12 7v.5",
        check: "M4 12l5 5L20 6",
        waves: "M3 10v4m5-9v14m5-17v20m5-15v10m4-7v4",
        more: "M4 12h1m6 0h1m6 0h1",
        cpu: "M5 5h14v14H5z M9 9h6v6H9z M8 2v3m4-3v3m4-3v3M8 19v3m4-3v3m4-3v3M2 8h3m-3 4h3m-3 4h3M19 8h3m-3 4h3m-3 4h3",
        gpu: "M3 3h18v14H3z M12 17v4M7 21h10",
        memory: "M2 6h20v12H2z M6 9v5m4-5v5m4-5v5m4-5v5M6 18v2m6-2v2m6-2v2",
        network: "M22 12a10 10 0 1 0-20 0a10 10 0 1 0 20 0M2 12h20M12 2q-9 10 0 20q9-10 0-20M5 6h14M5 18h14",
        disk: "M2 14l4-9h12l4 9v5H2zM2 14h20m-5 2h1",
        power: "M7 4v5m10-5v5M4 9h16v3a8 7 0 0 1-16 0zM12 19v4",
        external: "M12 4H4v16h16v-8M13 3h8v8M10 14L21 3",
        codex: "M7 20a5.5 5.5 0 0 1-1.8-10.7A7 7 0 0 1 19 9a5.6 5.6 0 0 1-1 11zM8 10l3 3-3 3m5 0h3",
        claude: "M12 2v20M2 12h20M7 3.34l10 17.32M3.34 7l17.32 10M3.34 17L20.66 7M7 20.66L17 3.34",
        agents: "M12 2Q12 12 2 12Q12 12 12 22Q12 12 22 12Q12 12 12 2z",
        watch: "M2 12q10-16 20 0q-10 16-20 0zM15 12a3 3 0 1 1-6 0a3 3 0 1 1 6 0",
        tools: "M5 3l4 4-2 2-4-4 1 6 4 1 10 10 4-4-10-10-1-4z M15 6l4-4 3 3-4 4M9 15l-6 6",
        bell: "M3 18h18l-2-4V9a7 7 0 0 0-14 0v5z M10 21q2 2 4 0M12 1v1",
        bolt: "M14 1L4 14h7l-1 9 10-13h-7z",
        drain: "M4 8l8 8 8-8v5l-8 8-8-8z",
        battery: "M2 6h17v12H2zM22 10v4M5 9v6m3-6v6m3-6v6",
        settings: "M10 2h4l1 3 3 1 3-1 2 4-3 2v3l2 2-2 3-3-1-2 2-1 2h-4l-1-3-3-1-3 1-2-4 3-2v-3L2 8l2-3 3 1 2-1z M16 12a4 4 0 1 0-8 0a4 4 0 1 0 8 0",
        mic: "M9 5a3 3 0 0 1 6 0v6a3 3 0 0 1-6 0zM5 10v1a7 7 0 0 0 14 0v-1M12 18v4m-4 0h8",
        down: "M5 9l7 7 7-7",
        folder: "M2 5h8l2 3h10v12H2z",
        grid: "M3 3h7v7H3z M14 3h7v7h-7z M3 14h7v7H3z M14 14h7v7h-7z",
        volume: "M2 9h4l5-5v16l-5-5H2z M15 8q4 4 0 8 M18 5q7 7 0 14",
        muted: "M2 9h4l5-5v16l-5-5H2z M16 9l6 6m0-6l-6 6",
        sun: "M17 12a5 5 0 1 0 -10 0a5 5 0 1 0 10 0 M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12l2 2M4 20l2-2M18 6l2-2",
        mixer: "M5 3v11m0 4v3M2 14h6v4H2z M12 3v3m0 4v11M9 6h6v4H9z M19 3v9m0 4v5M16 12h6v4h-6z",
        awake: "M2 8h16v6q0 5-5 5H7q-5 0-5-5z M18 9h2q5 3-2 6M6 2v2m4-2v2m4-2v2M2 22h17",
        timer: "M21 13a9 9 0 1 0 -18 0a9 9 0 1 0 18 0 M10 1h4M12 4V1m0 12l4-5m3-2l2-2",
        calendar: "M3 5h18v16H3z M3 10h18M8 3v4m8-4v4M7 14h1m4 0h1m4 0h1M7 18h1m4 0h1",
        music: "M9 17V5l11-3v12M9 9l11-3M9 17a3 2.6 0 1 0 -6 0a3 2.6 0 1 0 6 0 M20 14a3 2.6 0 1 0 -6 0a3 2.6 0 1 0 6 0",
        play: "M6 3l14 9-14 9z", pause: "M6 4h4v16H6zM15 4h4v16h-4z",
        next: "M3 5l9 7-9 7zM12 5l9 7-9 7z",
        previous: "M21 5l-9 7 9 7zM12 5l-9 7 9 7z",
        back: "M15 4l-8 8 8 8", close: "M5 5l14 14M19 5L5 19",
        controls: "M2 5h7m4 0h9M9 3h4v4H9zM2 12h12m4 0h4M14 10h4v4h-4zM2 19h4m4 0h12M6 17h4v4H6z",
        system: "M2 12h5l3-9 4 18 3-9h5",
        notes: "M4 4h16v16H4zM4 8h16M8 12h8m-8 4h6",
        clipboard: "M8 5H4v17h16V5h-4M8 2h8v5H8zM8 12h8m-8 4h6",
        downloads: "M12 2v13m-6-6l6 6 6-6M3 16v5h18v-5",
        capture: "M2 7h5l2-3h6l2 3h5v13H2zM16 13a4 4 0 1 0-8 0a4 4 0 1 0 8 0",
        search: "M17 10a7 7 0 1 0-14 0a7 7 0 1 0 14 0M15 15l6 6",
        shuffle: "M3 6h3q4 0 6 6t6 6h3m-3-3l3 3-3 3M3 18h3q2 0 4-3m4-6q2-3 4-3h3m-3-3l3 3-3 3",
        repeat: "M3 12V9q0-4 4-4h13m-3-3l3 3-3 3M21 12v3q0 4-4 4H4m3-3l-3 3 3 3"
    })
    Shape {
        width: 24; height: 24; scale: root.size/24; transformOrigin: Item.TopLeft
        ShapePath {
            strokeWidth: solid ? 1 : 1.85
            property bool solid: ["play","pause","next","previous","bolt","drain"].includes(root.name)
            strokeColor: root.tint; fillColor: solid ? root.tint : "transparent"
            joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
            PathSvg { path: root.paths[root.name] ?? "" }
        }
    }
}
