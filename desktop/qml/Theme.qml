pragma Singleton
import QtQuick

QtObject {
    // Core Obsidian Cinema Palette (harmonized with VSCodium Dark 2026 + Theater Vermilion)
    readonly property color canvas: "#101114"
    readonly property color chrome: "#16171B"
    readonly property color chromeInactive: "#121316"
    readonly property color panel: "#1D1F25"
    readonly property color panelHover: "#252831"
    readonly property color panelActive: "#2B2F3A"
    readonly property color hairline: "#282B33"
    readonly property color hairlineStrong: "#353945"

    // Typography Ink
    readonly property color ink: "#F2F4F8"
    readonly property color inkSoft: "#C8CDD6"
    readonly property color muted: "#8E94A0"
    readonly property color subtle: "#5F6572"

    // Playback & Primary CTA Accent (used deliberately & sparingly)
    readonly property color accent: "#E5383B"
    readonly property color accentHover: "#F2494C"
    readonly property color accentMuted: "#33E5383B"
    readonly property color closeHover: "#E81123"
    readonly property color closePressed: "#B91120"

    // Scrims for Theater Overlay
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
