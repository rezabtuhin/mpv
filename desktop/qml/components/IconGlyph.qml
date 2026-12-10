import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string name: ""
    property color color: Theme.ink
    property real strokeWidth: 1.75
    property bool filled: false
    property bool sharp: false

    implicitWidth: 18
    implicitHeight: 18
    width: implicitWidth
    height: implicitHeight

    readonly property var strokePaths: ({
        "home": "M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5.5v-6.5h-5V21H4a1 1 0 0 1-1-1v-9.5z",
        "videos": "M3 6.5A1.5 1.5 0 0 1 4.5 5h15A1.5 1.5 0 0 1 21 6.5v11a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-11z M10 9.5l5 2.5-5 2.5v-5z",
        "music": "M9 18V6l11-2v12 M9 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0z M20 16a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0z",
        "network": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z M3.5 9h17 M3.5 15h17 M12 3c2.5 2.8 3.8 5.8 3.8 9s-1.3 6.2-3.8 9c-2.5-2.8-3.8-5.8-3.8-9s1.3-6.2 3.8-9z",
        "queue": "M4 6h16 M4 11h11 M4 16h8 M16 14l5 3-5 3v-6z",
        "playlists": "M4 6h12 M4 11h12 M4 16h8 M19 11v7 M19 18a2 2 0 1 1-4 0 2 2 0 0 1 4 0z",
        "settings": "M12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z M19.4 15a1.6 1.6 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.6 1.6 0 0 0-1.8-.3 1.6 1.6 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.2a1.6 1.6 0 0 0-1-1.5 1.6 1.6 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.6 1.6 0 0 0 .3-1.8 1.6 1.6 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.2a1.6 1.6 0 0 0 1.5-1 1.6 1.6 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.6 1.6 0 0 0 1.8.3h.1a1.6 1.6 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.2a1.6 1.6 0 0 0 1 1.5 1.6 1.6 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.6 1.6 0 0 0-.3 1.8v.1a1.6 1.6 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.2a1.6 1.6 0 0 0-1.4 1z",
        "search": "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14z M20 20l-4.2-4.2",
        "menu": "M4 7h16 M4 12h16 M4 17h16",
        "sidebar-open": "M3.5 6.5 A2.5 2.5 0 0 1 6 4 H18 A2.5 2.5 0 0 1 20.5 6.5 V17.5 A2.5 2.5 0 0 1 18 20 H6 A2.5 2.5 0 0 1 3.5 17.5 Z M9.5 4 V20",
        "sidebar-closed": "M3.5 6.5 A2.5 2.5 0 0 1 6 4 H18 A2.5 2.5 0 0 1 20.5 6.5 V17.5 A2.5 2.5 0 0 1 18 20 H6 A2.5 2.5 0 0 1 3.5 17.5 Z M8.5 8.5 V15.5",
        "back": "M15 5l-7 7 7 7",
        "chevron-up": "M6 15l6-6 6 6",
        "chevron-down": "M6 9l6 6 6-6",
        "chevron-right": "M9 6l6 6-6 6",
        "folder": "M3 6.5A1.5 1.5 0 0 1 4.5 5H9l2 2h8.5A1.5 1.5 0 0 1 21 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-11z",
        "folder-plus": "M3 6.5A1.5 1.5 0 0 1 4.5 5H9l2 2h8.5A1.5 1.5 0 0 1 21 8.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-11z M12 10.5v5 M9.5 13h5",
        "plus": "M12 5v14 M5 12h14",
        "trash": "M4 7h16 M9 7V4h6v3 M7 7l1 13h8l1-13",
        "refresh": "M20 12a8 8 0 1 1-2.3-5.6L20 9 M20 4v5h-5",
        "shuffle": "M16 4h4v4 M4 18l16-14 M16 20h4v-4 M4 6l5 4.5 M14.5 15l5.5 5",
        "repeat": "M17 3l4 4-4 4 M3 11V9a2 2 0 0 1 2-2h16 M7 21l-4-4 4-4 M21 13v2a2 2 0 0 1-2 2H3",
        "volume": "M4 9.5h4l5-4v13l-5-4H4v-5z M16.5 8.5a5 5 0 0 1 0 7 M19 6a8.5 8.5 0 0 1 0 12",
        "volume-low": "M4 9.5h4l5-4v13l-5-4H4v-5z M16.5 9.5a3.5 3.5 0 0 1 0 5",
        "volume-mute": "M4 9.5h4l5-4v13l-5-4H4v-5z M16 9l5 6 M21 9l-5 6",
        "skip-back-10": "M9.57 15.41 L12.17 24.05 L20.81 21.44 M26.93 41.41 V23 L26.77 22.93 C26.77 22.93 24.19 26.62 22.6 27.71 M37.89 22.52 H37.90 A5.7 5.7 0 0 1 43.60 28.22 V35.71 A5.7 5.7 0 0 1 37.90 41.41 H37.89 A5.7 5.7 0 0 1 32.19 35.71 V28.22 A5.7 5.7 0 0 1 37.89 22.52 Z M12.14 23.94 a21.91 21.91 0 1 1 -0.91 13.25",
        "skip-fwd-10": "M23.93 41.41 V23 L23.77 22.93 C23.77 22.93 21.19 26.62 19.6 27.71 M34.89 22.52 H34.90 A5.7 5.7 0 0 1 40.60 28.22 V35.71 A5.7 5.7 0 0 1 34.90 41.41 H34.89 A5.7 5.7 0 0 1 29.19 35.71 V28.22 A5.7 5.7 0 0 1 34.89 22.52 Z M54.43 15.41 L51.83 24.05 L43.19 21.44 M51.86 23.94 a21.91 21.91 0 1 0 0.91 13.25",
        "prev": "M6 6v12 M18 6l-9 6 9 6V6z",
        "next": "M18 6v12 M6 6l9 6-9 6V6z",
        "subtitles": "M3 6.5A1.5 1.5 0 0 1 4.5 5h15A1.5 1.5 0 0 1 21 6.5v11a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-11z M7 13h4 M13 13h4 M7 16h7",
        "audio-track": "M4 12v-1a8 8 0 0 1 16 0v1 M4 14a2 2 0 0 1 2-2h1v6H6a2 2 0 0 1-2-2v-2z M17 12h1a2 2 0 0 1 2 2v2a2 2 0 0 1-2 2h-1v-6z",
        "chapters": "M4 6h2 M9 6h11 M4 12h2 M9 12h11 M4 18h2 M9 18h11",
        "speed": "M12 14l4-4 M4.9 17.5A9 9 0 1 1 19.1 17.5",
        "fullscreen": "M4 9V4h5 M15 4h5v5 M20 15v5h-5 M9 20H4v-5",
        "exit-fullscreen": "M9 4v5H4 M20 9h-5V4 M15 20v-5h5 M4 15h5v5",
        "minimize": "M3.5 19.5 H20.5",
        "maximize": "M4.5 4.5 H19.5 V19.5 H4.5 Z",
        "restore": "M8.5 4.0 H20.0 V15.5 H8.5 Z M4.5 9.0 V19.5 H15.0",
        "close": "M4.8 4.8 L19.2 19.2 M19.2 4.8 L4.8 19.2",
        "camera": "M4 8.5A1.5 1.5 0 0 1 5.5 7H8l1.5-2h5L16 7h2.5A1.5 1.5 0 0 1 20 8.5v9A1.5 1.5 0 0 1 18.5 19h-13A1.5 1.5 0 0 1 4 17.5v-9z M12 10a3 3 0 1 0 0 6 3 3 0 0 0 0-6z",
        "sliders": "M4 7h6 M14 7h6 M12 5a2 2 0 1 0 0 4 2 2 0 0 0 0-4z M4 17h10 M18 17h2 M16 15a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
        "check": "M5 12.5l4.5 4.5L19 7.5",
        "sort": "M4 7h12 M4 12h8 M4 17h4 M18 6v12 M15 15l3 3 3-3",
        "link": "M10 14a4 4 0 0 0 5.7 0l2.8-2.8a4 4 0 0 0-5.7-5.7L11.2 7 M14 10a4 4 0 0 0-5.7 0l-2.8 2.8a4 4 0 1 0 5.7 5.7L12.8 17",
        "rotate": "M20 11a8 8 0 1 1-2.3-5.6L20 7.5 M20 3.5v4h-4",
        "sun": "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z M12 2.5v2 M12 19.5v2 M4.9 4.9l1.4 1.4 M17.7 17.7l1.4 1.4 M2.5 12h2 M19.5 12h2 M4.9 19.1l1.4-1.4 M17.7 6.3l1.4-1.4",
        "moon": "M20.4 14.2A8 8 0 0 1 9.8 3.6a8.2 8.2 0 1 0 10.6 10.6z",
        "monitor": "M3.5 5.5A1.5 1.5 0 0 1 5 4h14a1.5 1.5 0 0 1 1.5 1.5v9A1.5 1.5 0 0 1 19 16H5a1.5 1.5 0 0 1-1.5-1.5v-9z M9 20h6 M12 16v4",
        "lyrics": "M12 3a3.2 3.2 0 0 0-3.2 3.2v5.3a3.2 3.2 0 0 0 6.4 0V6.2A3.2 3.2 0 0 0 12 3z M18.5 10.5v1a6.5 6.5 0 0 1-13 0v-1 M12 18v3.5 M8.5 21.5h7",
        "copy": "M9 9h10a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2z M5 15H4a1.5 1.5 0 0 1-1.5-1.5v-9A1.5 1.5 0 0 1 4 3h9a1.5 1.5 0 0 1 1.5 1.5V6"
    })

    readonly property var fillPaths: ({
        "play": "M6.5 4.8v14.4c0 .9 1 1.4 1.8.9l11.2-7.2a1.05 1.05 0 0 0 0-1.8L8.3 3.9c-.8-.5-1.8 0-1.8.9z",
        "pause": "M6 5h4v14H6z M14 5h4v14h-4z",
        "music-note": "M11.0 3.4 V14.05 A3.8 3.8 0 1 0 13.2 17.5 V8.2 C15.4 8.7 17.2 10.1 17.5 12.3 C17.6 13.0 18.5 13.0 18.7 12.3 C19.4 9.5 18.1 6.7 15.2 5.3 C14.1 4.8 13.5 4.0 13.2 3.4 C12.9 2.7 11.0 2.7 11.0 3.4 Z"
    })

    readonly property bool isFillIcon: filled || (fillPaths[name] !== undefined)
    readonly property string svgData: isFillIcon ? (fillPaths[name] || strokePaths[name] || "") : (strokePaths[name] || "")
    readonly property real viewBoxSize: (name === "skip-back-10" || name === "skip-fwd-10") ? 64.0 : 24.0

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        layer.enabled: false

        transform: Scale {
            xScale: root.width / root.viewBoxSize
            yScale: root.height / root.viewBoxSize
        }

        ShapePath {
            strokeColor: root.isFillIcon ? "transparent" : root.color
            strokeWidth: root.isFillIcon ? 0 : (root.strokeWidth * root.viewBoxSize / 24.0)
            fillColor: root.isFillIcon ? root.color : "transparent"
            capStyle: root.sharp ? ShapePath.FlatCap : ShapePath.RoundCap
            joinStyle: root.sharp ? ShapePath.MiterJoin : ShapePath.RoundJoin

            PathSvg {
                path: root.svgData
            }
        }
    }
}
