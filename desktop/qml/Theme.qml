pragma Singleton
import QtQuick

QtObject {
    // Driven reactively from Main.qml via appSettings.darkTheme (defaults to Device theme)
    property bool isDark: true

    // Core Adaptive Surface Palette (Dark: Obsidian Cinema; Light: Alabaster Studio)
    readonly property color canvas: isDark ? "#101114" : "#F7F8FA"
    readonly property color chrome: isDark ? "#16171B" : "#ECEEF2"
    readonly property color chromeInactive: isDark ? "#121316" : "#E4E7EC"
    readonly property color panel: isDark ? "#1D1F25" : "#FFFFFF"
    readonly property color panelHover: isDark ? "#252831" : "#EEF0F5"
    readonly property color panelActive: isDark ? "#2B2F3A" : "#E2E6EF"
    readonly property color rowAlt: isDark ? "#15171C" : "#F0F2F6"
    readonly property color hairline: isDark ? "#282B33" : "#DDE1EA"
    readonly property color hairlineStrong: isDark ? "#353945" : "#C5CCD8"

    // Typography Ink
    readonly property color ink: isDark ? "#F2F4F8" : "#14171F"
    readonly property color inkSoft: isDark ? "#C8CDD6" : "#3D4454"
    readonly property color muted: isDark ? "#8E94A0" : "#646D80"
    readonly property color subtle: isDark ? "#5F6572" : "#8D96A8"

    // Playback & Primary CTA Accent (used deliberately & sparingly)
    readonly property color accent: isDark ? "#E5383B" : "#DC2626"
    readonly property color accentHover: isDark ? "#F2494C" : "#B91C1C"
    readonly property color accentMuted: isDark ? "#33E5383B" : "#1CDC2626"
    readonly property color closeHover: "#E81123"
    readonly property color closePressed: "#B91120"

    // Title-bar & overlay button surfaces adapted to chrome luminance
    readonly property color chromeBtnHover: isDark ? "#1EFFFFFF" : "#14000000"
    readonly property color chromeBtnPressed: isDark ? "#2EFFFFFF" : "#22000000"
    readonly property color dialogBackdrop: isDark ? "#AA08090C" : "#5510141C"

    // Scrollbar thumb colors
    readonly property color scrollThumb: isDark ? "#66C8CDD6" : "#40181C26"
    readonly property color scrollThumbHover: isDark ? "#99F2F4F8" : "#68181C26"
    readonly property color scrollThumbPressed: isDark ? "#CCF2F4F8" : "#96181C26"

    // Scrims for Theater Overlay (always dark cinema scrims over video/album art)
    readonly property color scrimDark: "#E6090A0D"
    readonly property color scrimMid: "#80090A0D"
    readonly property color scrimTransparent: "#00090A0D"

    // Typography Families
    readonly property string fontDisplay: "Inter Display"
    readonly property string fontBody: "Inter"
    readonly property string fontMono: "Fira Code"

    // Radii Hierarchy
    readonly property int radiusHero: 12
    readonly property int radiusCard: 8
    readonly property int radiusControl: 6
    readonly property int radiusTrack: 3

    // Layout Metrics
    readonly property int titleBarHeight: 40
    readonly property int sidebarWidth: 232
    readonly property int sidebarCollapsedWidth: 64
    readonly property int miniPlayerHeight: 78
    readonly property int pagePadding: 28
    readonly property int resizeMargin: 5

    // Motion
    readonly property int animFast: 130
    readonly property int animNormal: 220
    readonly property int animSlow: 320
}
