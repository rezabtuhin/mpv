import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Window
import MpvDesktop

Item {
    id: root
    property Window targetWindow: null
    property bool drawerOpen: false
    property string activeDrawerTab: "tracks"
    property string audioRightPane: "lyrics"
    property string toastText: ""

    readonly property bool isAudioMode: mpv.hasMedia && !mpv.hasVideo
    property color seekAccent: isAudioMode ? mediaLib.paletteAccent : Theme.accent
    property color waveColor2: mediaLib.paletteWave2
    property color waveColor3: mediaLib.paletteWave3
    Behavior on seekAccent { ColorAnimation { duration: 650; easing.type: Easing.InOutCubic } }
    Behavior on waveColor2 { ColorAnimation { duration: 700; easing.type: Easing.InOutCubic } }
    Behavior on waveColor3 { ColorAnimation { duration: 700; easing.type: Easing.InOutCubic } }

    signal backToLibrary()
    signal toggleFullscreen()
    signal openDrawer(string tab)
    signal closeDrawer()
    signal loadSubtitleRequested()
    signal setAudioRightPane(string pane)

    property bool hudVisible: true
    property bool speedPopoverOpen: false
    property real speedPopoverProgress: speedPopoverOpen ? 1.0 : 0.0
    Behavior on speedPopoverProgress { NumberAnimation { duration: 165; easing.type: Easing.OutCubic } }

    property color audioPopoverBase: Qt.darker(mediaLib.palettePrimary, 2.35)
    Behavior on audioPopoverBase { ColorAnimation { duration: 650; easing.type: Easing.InOutCubic } }

    readonly property bool shouldStayVisible: root.isAudioMode || mpv.paused || drawerOpen || speedPopoverOpen || scrubArea.containsMouse || scrubArea.pressed || bottomBarHover.hovered || topBarHover.hovered || speedPopoverHover.hovered

    onIsAudioModeChanged: {
        if (isAudioMode) {
            hudVisible = true
        }
    }

    onVisibleChanged: {
        if (!visible) {
            speedPopoverOpen = false
        }
    }

    onDrawerOpenChanged: {
        if (drawerOpen) {
            speedPopoverOpen = false
        }
    }

    function wakeHud() {
        hudVisible = true
        hideTimer.restart()
    }

    function showToast(msg) {
        toastText = msg
        toastOpacity = 1.0
        toastTimer.restart()
    }

    property real toastOpacity: 0.0

    Timer {
        id: hideTimer
        interval: 2600
        running: true
        repeat: false
        onTriggered: {
            if (!root.shouldStayVisible && !mpv.paused) {
                root.hudVisible = false
            }
        }
    }

    Timer {
        id: toastTimer
        interval: 1500
        onTriggered: root.toastOpacity = 0.0
    }

    // Single-click pause debounce so double-clicking for fullscreen never toggles pause
    Timer {
        id: singleClickPauseTimer
        interval: 210
        repeat: false
        onTriggered: {
            mpv.togglePause()
            root.wakeHud()
        }
    }

    // Full-area mouse handler for video click, double-click fullscreen, wheel volume, and HUD wake
    MouseArea {
        anchors.fill: parent
        z: 0
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: (root.hudVisible || root.isAudioMode) ? Qt.ArrowCursor : Qt.BlankCursor

        onPositionChanged: root.wakeHud()
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                if (!root.isAudioMode) {
                    root.openDrawer("video")
                }
                return
            }
            if (root.speedPopoverOpen) {
                singleClickPauseTimer.stop()
                root.speedPopoverOpen = false
                return
            }
            if (root.drawerOpen) {
                singleClickPauseTimer.stop()
                root.closeDrawer()
                return
            }
            if (!root.isAudioMode) {
                singleClickPauseTimer.restart()
            }
        }
        onDoubleClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton) {
                singleClickPauseTimer.stop()
                root.toggleFullscreen()
            }
        }
        onWheel: (wheel) => {
            if (wheel.angleDelta.y > 0) mpv.adjustVolume(5)
            else if (wheel.angleDelta.y < 0) mpv.adjustVolume(-5)
            root.wakeHud()
        }
    }

    // Dedicated Audio Theater Canvas (animated adaptive background + left Album Art/Metadata + right Lyrics/Queue)
    AudioTheaterView {
        id: audioTheater
        anchors.fill: parent
        z: 2
        visible: root.isAudioMode
        rightPane: root.audioRightPane
        drawerOpen: root.drawerOpen
        onRequestRightPane: (pane) => root.setAudioRightPane(pane)
    }

    // Center buffering pill
    Rectangle {
        visible: mpv.pausedForCache
        z: 15
        anchors.centerIn: parent
        width: bufRow.implicitWidth + 28
        height: 40
        radius: 20
        color: "#CC101114"
        border.width: 1
        border.color: "#33FFFFFF"

        RowLayout {
            id: bufRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                width: 10
                height: 10
                radius: 5
                color: root.seekAccent
            }
            Text {
                text: "Buffering " + mpv.cacheBuffering + "%"
                color: "#F2F4F8"
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
    }

    // Center feedback toast
    Rectangle {
        z: 15
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 76
        width: toastLbl.implicitWidth + 28
        height: 36
        radius: 18
        color: "#D914161B"
        border.width: 1
        border.color: "#33FFFFFF"
        opacity: root.toastOpacity
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }

        Text {
            id: toastLbl
            anchors.centerIn: parent
            text: root.toastText
            color: "#F2F4F8"
            font.family: Theme.fontBody
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }

    // TOP SCRIM & HEADER BAR
    Item {
        id: topOverlay
        z: 10
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: root.drawerOpen ? 356 : 0
        anchors.top: parent.top
        height: 92
        opacity: (root.hudVisible || root.isAudioMode) ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

        HoverHandler { id: topBarHover }

        Rectangle {
            anchors.fill: parent
            visible: !root.isAudioMode
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.scrimDark }
                GradientStop { position: 0.65; color: Theme.scrimMid }
                GradientStop { position: 1.0; color: Theme.scrimTransparent }
            }
        }

        // Window drag (after 5px threshold) & double-click maximize/restore across header
        MouseArea {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Theme.titleBarHeight
            acceptedButtons: Qt.LeftButton
            property point pressPos: Qt.point(0, 0)
            property bool dragStarted: false

            onPressed: (mouse) => {
                pressPos = Qt.point(mouse.x, mouse.y)
                dragStarted = false
            }
            onPositionChanged: (mouse) => {
                if (!pressed || dragStarted) return
                if (Math.abs(mouse.x - pressPos.x) > 5 || Math.abs(mouse.y - pressPos.y) > 5) {
                    dragStarted = true
                    if (targetWindow && targetWindow.visibility !== Window.FullScreen) {
                        targetWindow.startSystemMove()
                    }
                }
            }
            onDoubleClicked: {
                dragStarted = true
                if (targetWindow) windowHelper.toggleMaximize(targetWindow)
            }
        }

        RowLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 18
            anchors.rightMargin: targetWindow && targetWindow.visibility === Window.FullScreen ? 14 : 10
            height: Theme.titleBarHeight
            spacing: 8

            // Down-arrow button to collapse Theater back to previous Library page
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: libBackArea.containsMouse ? "#26FFFFFF" : "transparent"
                scale: libBackArea.pressed ? 0.90 : (libBackArea.containsMouse ? 1.06 : 1.0)
                Behavior on color { ColorAnimation { duration: 110 } }
                Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: "chevron-down"
                    width: 18
                    height: 18
                    strokeWidth: 2.0
                    color: "#FFFFFF"
                }

                MouseArea {
                    id: libBackArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.backToLibrary()
                }
            }

            // Video title only (clean single line, synced vertically with down-arrow; hidden in Audio mode where title sits under Album Art)
            Text {
                visible: !root.isAudioMode
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                text: mpv.mediaTitle || "Rez Player"
                color: "#FFFFFF"
                font.family: Theme.fontDisplay
                font.pixelSize: 16
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Item {
                visible: root.isAudioMode
                Layout.fillWidth: true
            }

            // Window controls (shown in windowed Theater mode, crisp geometry + circular rounded hover)
            Row {
                visible: !targetWindow || targetWindow.visibility !== Window.FullScreen
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: tMinArea.pressed ? "#38FFFFFF" : (tMinArea.containsMouse ? "#26FFFFFF" : "transparent")
                    scale: tMinArea.pressed ? 0.90 : 1.0
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    IconGlyph { anchors.centerIn: parent; name: "minimize"; width: 18; height: 18; strokeWidth: 2.35; sharp: true; color: "#FFFFFF" }
                    MouseArea { id: tMinArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (targetWindow) targetWindow.showMinimized() }
                }
                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: tMaxArea.pressed ? "#38FFFFFF" : (tMaxArea.containsMouse ? "#26FFFFFF" : "transparent")
                    scale: tMaxArea.pressed ? 0.90 : 1.0
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    IconGlyph {
                        anchors.centerIn: parent
                        name: targetWindow && targetWindow.visibility === Window.Maximized ? "restore" : "maximize"
                        width: 18; height: 18; strokeWidth: 2.35; sharp: true; color: "#FFFFFF"
                    }
                    MouseArea {
                        id: tMaxArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (targetWindow) windowHelper.toggleMaximize(targetWindow)
                        }
                    }
                }
                Rectangle {
                    width: 32; height: 32; radius: 16
                    color: tCloseArea.pressed ? Theme.closePressed : (tCloseArea.containsMouse ? Theme.closeHover : "transparent")
                    scale: tCloseArea.pressed ? 0.90 : 1.0
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
                    IconGlyph { anchors.centerIn: parent; name: "close"; width: 18; height: 18; strokeWidth: 2.35; sharp: true; color: "#FFFFFF" }
                    MouseArea { id: tCloseArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (targetWindow) targetWindow.close() }
                }
            }
        }
    }

    // BOTTOM SCRIM & NETFLIX-STYLE CONTROLS
    Item {
        id: bottomOverlay
        z: 10
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: root.drawerOpen ? 356 : 0
        anchors.bottom: parent.bottom
        height: 164
        opacity: (root.hudVisible || root.isAudioMode) ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

        HoverHandler { id: bottomBarHover }

        Rectangle {
            anchors.fill: parent
            opacity: root.isAudioMode ? 0.42 : 1.0
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.scrimTransparent }
                GradientStop { position: 0.45; color: Theme.scrimMid }
                GradientStop { position: 1.0; color: Theme.scrimDark }
            }
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.bottomMargin: 20
            spacing: 12

            // Interactive Scrubber (Video: red bullseye ring + floating timestamp; Audio: adaptive bullseye + One UI animated waveform)
            Item {
                id: scrubberContainer
                Layout.fillWidth: true
                Layout.preferredHeight: root.isAudioMode ? 48 : 30

                property real hoverFraction: 0.0
                property int previewSec: -1
                readonly property bool interactive: scrubArea.containsMouse || scrubArea.pressed
                readonly property real trackCenterY: height - 15
                readonly property real progressFrac: mpv.duration > 0
                    ? Math.min(1.0, Math.max(0.0, mpv.position / mpv.duration))
                    : 0.0
                readonly property real thumbCenterX: progressFrac * width

                Timer {
                    id: previewDebounce
                    interval: 110
                    onTriggered: {
                        if (mpv.duration > 0 && mpv.hasVideo) {
                            scrubberContainer.previewSec = Math.floor(scrubberContainer.hoverFraction * mpv.duration)
                        }
                    }
                }

                // Hover preview card above scrubber
                Rectangle {
                    id: previewPopup
                    z: 10
                    readonly property bool shouldShow: scrubArea.containsMouse && mpv.duration > 0
                    visible: opacity > 0.01
                    opacity: shouldShow ? 1.0 : 0.0
                    scale: shouldShow ? 1.0 : 0.94
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    width: mpv.hasVideo ? 206 : 92
                    height: mpv.hasVideo ? 148 : 34
                    radius: Theme.radiusCard
                    color: "#EB121317"
                    border.width: 1
                    border.color: "#33FFFFFF"
                    y: scrubberContainer.trackCenterY - height - (root.isAudioMode ? 38 : 22)
                    x: Math.max(0, Math.min(scrubberContainer.width - width,
                        scrubberContainer.hoverFraction * scrubberContainer.width - width / 2))

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 4

                        Item {
                            visible: mpv.hasVideo
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                id: prevThumbMask
                                anchors.fill: parent
                                radius: 6
                                color: "#FFFFFF"
                                antialiasing: true
                                visible: false
                                layer.enabled: true
                                layer.smooth: true
                            }

                            Item {
                                anchors.fill: parent
                                layer.enabled: true
                                layer.smooth: true
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: prevThumbMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: "#090A0D"
                                }

                                Image {
                                    anchors.fill: parent
                                    source: scrubberContainer.previewSec >= 0
                                        ? mediaLib.previewUrl(mpv.currentPath, scrubberContainer.previewSec)
                                        : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                    mipmap: true
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: mpv.formatTime(scrubberContainer.hoverFraction * mpv.duration)
                            color: "#F2F4F8"
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                }

                // Track rail (unplayed + hover ghost + played fill + chapters)
                Rectangle {
                    id: trackBg
                    z: 1
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: scrubberContainer.trackCenterY - height / 2
                    height: scrubberContainer.interactive ? 4.5 : 3.5
                    radius: height / 2
                    color: root.isAudioMode ? "#52FFFFFF" : "#80B6BCC6"
                    Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                    // Hover ghost fill
                    Rectangle {
                        visible: scrubArea.containsMouse
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: parent.radius
                        color: "#33FFFFFF"
                        width: parent.width * scrubberContainer.hoverFraction
                    }

                    // Active playback fill (Video: solid red; Audio: adaptive luminous gradient)
                    Rectangle {
                        visible: !root.isAudioMode
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: parent.radius
                        color: root.seekAccent
                        width: parent.width * scrubberContainer.progressFrac
                    }
                    Rectangle {
                        visible: root.isAudioMode
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: parent.radius
                        width: parent.width * scrubberContainer.progressFrac
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.55) }
                            GradientStop { position: 0.45; color: root.seekAccent }
                            GradientStop { position: 1.0; color: Qt.lighter(root.seekAccent, 1.32) }
                        }
                    }

                    // Chapter tick marks (Video mode)
                    Repeater {
                        model: root.isAudioMode ? [] : mpv.chapters
                        delegate: Rectangle {
                            visible: mpv.duration > 0 && modelData.time > 0
                            x: (modelData.time / mpv.duration) * trackBg.width - 1
                            y: 0
                            width: 2
                            height: trackBg.height
                            color: "#CC101114"
                        }
                    }
                }

                // One UI-style GPU-accelerated animated layered waveform visualization (Audio mode only)
                AudioWaveformItem {
                    id: audioWaveform
                    z: 2
                    anchors.fill: parent
                    visible: root.isAudioMode && mpv.duration > 0
                    mediaPath: root.isAudioMode ? mpv.currentPath : ""
                    position: mpv.position
                    duration: mpv.duration
                    progress: scrubberContainer.progressFrac
                    playing: root.isAudioMode && root.visible && !mpv.paused && mpv.hasMedia
                    color1: root.seekAccent
                    color2: root.waveColor2
                    color3: root.waveColor3
                    baselineY: scrubberContainer.trackCenterY
                    maxWaveHeight: 33
                }

                // Subtle adaptive radial glow halo behind Audio thumb ring
                Shape {
                    id: audioThumbGlow
                    z: 3
                    visible: root.isAudioMode && mpv.duration > 0
                    readonly property real glowSize: (scrubberContainer.interactive ? 46 : 38) + audioWaveform.liveEnergy * 8
                    width: glowSize
                    height: glowSize
                    x: Math.max(-width / 2 + 12, Math.min(scrubberContainer.width - width / 2 - 12,
                        scrubberContainer.thumbCenterX - width / 2))
                    y: scrubberContainer.trackCenterY - height / 2
                    opacity: mpv.paused ? 0.35 : (0.50 + audioWaveform.liveEnergy * 0.22)
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    ShapePath {
                        strokeWidth: 0
                        strokeColor: "transparent"
                        fillGradient: RadialGradient {
                            centerX: audioThumbGlow.width / 2
                            centerY: audioThumbGlow.height / 2
                            centerRadius: audioThumbGlow.width / 2
                            focalX: audioThumbGlow.width / 2
                            focalY: audioThumbGlow.height / 2
                            GradientStop { position: 0.0; color: Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.42) }
                            GradientStop { position: 0.45; color: Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.15) }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                        PathAngleArc {
                            centerX: audioThumbGlow.width / 2
                            centerY: audioThumbGlow.height / 2
                            radiusX: audioThumbGlow.width / 2
                            radiusY: audioThumbGlow.height / 2
                            startAngle: 0
                            sweepAngle: 360
                        }
                    }
                }

                // Bullseye Scrubber Thumb (outer hollow ring + solid center dot; red in Video, adaptive in Audio)
                Rectangle {
                    id: thumbRing
                    z: 4
                    visible: mpv.duration > 0
                    width: scrubberContainer.interactive ? 26 : 22
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: scrubberContainer.interactive ? 2.6 : 2.3
                    border.color: root.seekAccent
                    y: scrubberContainer.trackCenterY - height / 2
                    x: Math.max(0, Math.min(scrubberContainer.width - width,
                        scrubberContainer.thumbCenterX - width / 2))
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    Behavior on border.width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    // Center dot inside the hollow ring
                    Rectangle {
                        anchors.centerIn: parent
                        width: scrubberContainer.interactive ? 8.5 : 7
                        height: width
                        radius: width / 2
                        color: root.seekAccent
                        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                }

                // Floating timestamp centered directly above the Video thumb ring (matches reference Picture 1)
                Text {
                    id: videoThumbTime
                    z: 5
                    visible: !root.isAudioMode && mpv.duration > 0 && opacity > 0.01
                    opacity: !previewPopup.shouldShow ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    text: mpv.formatTime(mpv.position)
                    color: "#F5FFFFFF"
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    style: Text.Raised
                    styleColor: "#99000000"
                    y: thumbRing.y - height - 4
                    x: Math.max(0, Math.min(scrubberContainer.width - width,
                        scrubberContainer.thumbCenterX - width / 2))
                }

                MouseArea {
                    id: scrubArea
                    z: 6
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: Math.max(0, scrubberContainer.trackCenterY - 22)
                    height: Math.min(scrubberContainer.height, 44)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    function updateFrac(mx) {
                        scrubberContainer.hoverFraction = Math.max(0.0, Math.min(1.0, mx / width))
                        previewDebounce.restart()
                    }
                    onPressed: (mouse) => {
                        updateFrac(mouse.x)
                        if (mpv.duration > 0) mpv.seekAbsolute(scrubberContainer.hoverFraction * mpv.duration)
                    }
                    onPositionChanged: (mouse) => {
                        updateFrac(mouse.x)
                        if (pressed && mpv.duration > 0) {
                            mpv.seekAbsolute(scrubberContainer.hoverFraction * mpv.duration)
                        }
                    }
                }
            }

            // Transport & Feature Buttons Row
            RowLayout {
                id: bottomControlsRow
                Layout.fillWidth: true
                spacing: 8

                // 1. Previous (Audio mode: 1. Previous, 2. Play/Pause, 3. Next)
                HudIconBtn {
                    visible: root.isAudioMode
                    iconName: "prev"
                    iconSize: 25
                    btnSize: 44
                    strokeWidth: 1.9
                    onClicked: mpv.previous()
                }

                // 2. Play / Pause (Video: 1st, Audio: 2nd)
                HudIconBtn {
                    iconName: mpv.paused ? "play" : "pause"
                    iconSize: 26
                    btnSize: 44
                    onClicked: mpv.togglePause()
                }

                // 3. Next (Audio mode: right after Play/Pause)
                HudIconBtn {
                    visible: root.isAudioMode
                    iconName: "next"
                    iconSize: 25
                    btnSize: 44
                    strokeWidth: 1.9
                    opacity: (mpv.playlistCount > 1 || mpv.loopMode === "all") ? 1.0 : 0.45
                    onClicked: mpv.next()
                }

                // -10s / +10s skip buttons (Video mode only)
                Rectangle {
                    visible: !root.isAudioMode
                    Layout.preferredWidth: 44; Layout.preferredHeight: 42; radius: Theme.radiusControl
                    color: sb10Area.containsMouse ? "#26FFFFFF" : "transparent"
                    scale: sb10Area.pressed ? 0.90 : (sb10Area.containsMouse ? 1.06 : 1.0)
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                    IconGlyph {
                        id: sb10Icon
                        anchors.centerIn: parent
                        name: "skip-back-10"
                        width: 31
                        height: 31
                        strokeWidth: 1.32
                        color: sb10Area.pressed ? Theme.accent : (sb10Area.containsMouse ? "#FFFFFF" : "#F2F4F8")
                        Behavior on color { ColorAnimation { duration: 110 } }

                        SequentialAnimation on rotation {
                            id: sb10Kick
                            running: false
                            NumberAnimation { to: -14; duration: 85; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 150; easing.type: Easing.OutCubic }
                        }
                    }

                    MouseArea {
                        id: sb10Area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            sb10Kick.restart()
                            mpv.seekRelative(-10)
                        }
                    }
                }
                Rectangle {
                    visible: !root.isAudioMode
                    Layout.preferredWidth: 44; Layout.preferredHeight: 42; radius: Theme.radiusControl
                    color: sf10Area.containsMouse ? "#26FFFFFF" : "transparent"
                    scale: sf10Area.pressed ? 0.90 : (sf10Area.containsMouse ? 1.06 : 1.0)
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                    IconGlyph {
                        id: sf10Icon
                        anchors.centerIn: parent
                        name: "skip-fwd-10"
                        width: 31
                        height: 31
                        strokeWidth: 1.32
                        color: sf10Area.pressed ? Theme.accent : (sf10Area.containsMouse ? "#FFFFFF" : "#F2F4F8")
                        Behavior on color { ColorAnimation { duration: 110 } }

                        SequentialAnimation on rotation {
                            id: sf10Kick
                            running: false
                            NumberAnimation { to: 14; duration: 85; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 150; easing.type: Easing.OutCubic }
                        }
                    }

                    MouseArea {
                        id: sf10Area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            sf10Kick.restart()
                            mpv.seekRelative(10)
                        }
                    }
                }

                // Prev / Next in Queue (Video mode only when playlist > 1; Audio mode uses Prev-Play-Next order above)
                HudIconBtn {
                    visible: !root.isAudioMode && mpv.playlistCount > 1
                    iconName: "prev"
                    iconSize: 25
                    btnSize: 44
                    strokeWidth: 1.9
                    onClicked: mpv.previous()
                }
                HudIconBtn {
                    visible: !root.isAudioMode && mpv.playlistCount > 1
                    iconName: "next"
                    iconSize: 25
                    btnSize: 44
                    strokeWidth: 1.9
                    onClicked: mpv.next()
                }

                // Volume mute + inline slider (scaled cleanly for both Audio & Video modes)
                HudIconBtn {
                    iconName: mpv.muted || mpv.volume === 0 ? "volume-mute" : (mpv.volume < 50 ? "volume-low" : "volume")
                    iconSize: 26
                    btnSize: 44
                    strokeWidth: 1.85
                    onClicked: mpv.toggleMute()
                }

                Item {
                    Layout.preferredWidth: 100
                    Layout.preferredHeight: 28

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 5
                        radius: 2.5
                        color: "#44FFFFFF"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            radius: 2.5
                            color: mpv.muted ? "#80FFFFFF" : "#FFFFFF"
                            width: parent.width * Math.min(1.0, mpv.volume / 100.0)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        function setVol(mx) { mpv.setVolume(Math.max(0, Math.min(1, mx / width)) * 100) }
                        onPressed: (mouse) => setVol(mouse.x)
                        onPositionChanged: (mouse) => { if (pressed) setVol(mouse.x) }
                    }
                }

                // Tabular Timecode (falls back to probed library duration while next track opens to avoid 0:00 / 0:00 flash)
                Text {
                    readonly property double effectiveDuration: mpv.duration > 0
                        ? mpv.duration
                        : (mpv.currentPath.length > 0 ? (mediaLib.mediaInfoFor(mpv.currentPath).duration || 0) : 0)
                    Layout.leftMargin: 10
                    text: mpv.formatTime(mpv.position) + " / " + mpv.formatTime(effectiveDuration)
                    color: "#F2F4F8"
                    font.family: Theme.fontMono
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                // Audio Format Badge (all-caps black on full white) + Bitrate — Audio mode only
                Row {
                    visible: root.isAudioMode && (mpv.audioFormat.length > 0 || mpv.audioBitrateText.length > 0)
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10

                    Rectangle {
                        visible: mpv.audioFormat.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: audioFmtLbl.implicitWidth + 14
                        height: 22
                        radius: 4
                        color: "#FFFFFF"

                        Text {
                            id: audioFmtLbl
                            anchors.centerIn: parent
                            text: mpv.audioFormat.toUpperCase()
                            color: "#000000"
                            font.family: Theme.fontBody
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6
                        }
                    }

                    Text {
                        visible: mpv.audioBitrateText.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(82, implicitWidth)
                        text: mpv.audioBitrateText
                        color: "#EBFFFFFF"
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                }

                Item {
                    visible: root.isAudioMode
                    Layout.fillWidth: true
                }

                // Screenshot button (Video mode only)
                HudIconBtn {
                    visible: !root.isAudioMode
                    iconName: "camera"
                    tooltip: "Take screenshot"
                    onClicked: mpv.takeScreenshot(true)
                }

                // Speed Pill (fixed width so HUD controls never shake as digits change from 1x -> 1.25x -> 2.75x)
                Rectangle {
                    id: speedBtn
                    Layout.preferredWidth: 58
                    Layout.minimumWidth: 58
                    Layout.maximumWidth: 58
                    Layout.preferredHeight: 42
                    radius: Theme.radiusControl
                    color: root.speedPopoverOpen
                        ? Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.24)
                        : (speedArea.containsMouse ? "#26FFFFFF" : "transparent")
                    border.width: (!root.speedPopoverOpen && Math.abs(mpv.speed - 1.0) >= 0.01) ? 1 : 0
                    border.color: root.seekAccent
                    scale: speedArea.pressed ? 0.90 : (speedArea.containsMouse ? 1.06 : 1.0)
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                    Text {
                        id: speedLbl
                        anchors.centerIn: parent
                        text: Number(mpv.speed).toFixed(mpv.speed % 1 === 0 ? 0 : 2).replace(/\.?0+$/, "") + "x"
                        color: (root.speedPopoverOpen || Math.abs(mpv.speed - 1.0) >= 0.01) ? root.seekAccent : "#FFFFFF"
                        font.family: Theme.fontBody
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        Behavior on color { ColorAnimation { duration: 110 } }
                    }
                    MouseArea {
                        id: speedArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.drawerOpen) root.closeDrawer()
                            root.speedPopoverOpen = !root.speedPopoverOpen
                            root.wakeHud()
                        }
                    }
                }

                // Subtitles & Audio Drawer (Video mode only)
                HudIconBtn {
                    visible: !root.isAudioMode
                    iconName: "subtitles"
                    active: root.drawerOpen && root.activeDrawerTab === "tracks"
                    onClicked: root.openDrawer("tracks")
                }

                // Chapters Drawer (Video mode only)
                HudIconBtn {
                    visible: !root.isAudioMode && mpv.chapters.length > 0
                    iconName: "chapters"
                    active: root.drawerOpen && root.activeDrawerTab === "chapters"
                    onClicked: root.openDrawer("chapters")
                }

                // Lyrics Toggle (Audio mode only — right beside Queue, matches ytm-rs)
                HudIconBtn {
                    visible: root.isAudioMode
                    iconName: "lyrics"
                    iconSize: 21
                    active: root.audioRightPane === "lyrics"
                    accentColor: root.seekAccent
                    tooltip: "Lyrics"
                    onClicked: root.setAudioRightPane(root.audioRightPane === "lyrics" ? "none" : "lyrics")
                }

                // Up Next / Play Queue (Audio mode toggles right-side inline queue; Video mode opens Queue drawer)
                HudIconBtn {
                    iconName: "queue"
                    iconSize: 22
                    active: root.isAudioMode ? (root.audioRightPane === "queue") : (root.drawerOpen && root.activeDrawerTab === "queue")
                    accentColor: root.seekAccent
                    onClicked: {
                        if (root.isAudioMode) {
                            root.setAudioRightPane(root.audioRightPane === "queue" ? "none" : "queue")
                        } else {
                            root.openDrawer("queue")
                        }
                    }
                }

                // Video Tools Drawer (Video mode only)
                HudIconBtn {
                    visible: !root.isAudioMode
                    iconName: "sliders"
                    active: root.drawerOpen && root.activeDrawerTab === "video"
                    onClicked: root.openDrawer("video")
                }

                // Fullscreen toggle
                HudIconBtn {
                    iconName: targetWindow && targetWindow.visibility === Window.FullScreen ? "exit-fullscreen" : "fullscreen"
                    iconSize: 22
                    onClicked: root.toggleFullscreen()
                }
            }
        }
    }

    // =========================================================================
    // NON-MODAL FLOATING SPEED & AUDIO SYNC POPOVER (Video & Audio Theater)
    // =========================================================================
    Item {
        id: speedPopover
        z: 18
        visible: root.speedPopoverProgress > 0.005
        width: 306
        height: speedPopCol.implicitHeight + 36

        readonly property real availableRight: root.drawerOpen ? (root.width - 356) : root.width
        readonly property real anchorCenterX: 24 + speedBtn.x + speedBtn.width / 2
        x: Math.max(20, Math.min(availableRight - width - 20, anchorCenterX - width / 2))
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.isAudioMode ? 126 : 108

        opacity: root.speedPopoverProgress
        transformOrigin: Item.Bottom
        scale: 0.93 + 0.07 * root.speedPopoverProgress
        transform: Translate { y: (1.0 - root.speedPopoverProgress) * 10 }

        HoverHandler { id: speedPopoverHover }

        // Deep diffused glass elevation shadow
        MultiEffect {
            anchors.fill: speedShadowSource
            source: speedShadowSource
            shadowEnabled: true
            shadowColor: "#CC000000"
            shadowBlur: 0.90
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 12
            shadowOpacity: 0.78
        }

        Rectangle {
            id: speedShadowSource
            anchors.fill: parent
            radius: 18
            color: "#EB18191D"
            visible: false
            layer.enabled: true
        }

        // Frosted liquid glass surface (harmonizes with adaptive Audio Theater & Video Theater)
        Rectangle {
            anchors.fill: parent
            radius: 18
            color: root.isAudioMode
                ? Qt.rgba(root.audioPopoverBase.r, root.audioPopoverBase.g, root.audioPopoverBase.b, 0.90)
                : "#EB17181C"
            border.width: 1
            border.color: "#32FFFFFF"
            Behavior on color { ColorAnimation { duration: 400 } }

            // Subtle top glass specular highlight
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 1
                height: 1
                color: "#2CFFFFFF"
            }

            // Swallow clicks/wheel on popover body so video doesn't pause or change volume behind it
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onWheel: (wheel) => { wheel.accepted = true }
            }

            ColumnLayout {
                id: speedPopCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 14

                // Header: Title + Live mono speed badge + Always-visible Reset to 1x button
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    IconGlyph {
                        name: "speed"
                        width: 15
                        height: 15
                        strokeWidth: 1.9
                        color: root.seekAccent
                    }

                    Text {
                        text: "Playback speed"
                        color: "#F5FFFFFF"
                        font.family: Theme.fontDisplay
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }

                    Text {
                        Layout.preferredWidth: 46
                        horizontalAlignment: Text.AlignRight
                        text: Number(mpv.speed).toFixed(2) + "x"
                        color: Math.abs(mpv.speed - 1.0) >= 0.01 ? root.seekAccent : "#FFFFFF"
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    Rectangle {
                        id: spResetBtn
                        readonly property bool isModified: Math.abs(mpv.speed - 1.0) >= 0.01
                        Layout.preferredWidth: spResetRow.implicitWidth + 14
                        Layout.preferredHeight: 24
                        radius: 12
                        color: isModified
                            ? (spResetArea.pressed
                                ? Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.36)
                                : (spResetArea.containsMouse
                                    ? Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.28)
                                    : Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.18)))
                            : "#10FFFFFF"
                        border.width: 1
                        border.color: isModified
                            ? Qt.rgba(root.seekAccent.r, root.seekAccent.g, root.seekAccent.b, 0.55)
                            : "#1CFFFFFF"
                        opacity: isModified ? 1.0 : 0.45
                        scale: isModified && spResetArea.pressed ? 0.92 : 1.0
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 85; easing.type: Easing.OutCubic } }

                        Row {
                            id: spResetRow
                            anchors.centerIn: parent
                            spacing: 4

                            IconGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "rotate"
                                width: 11
                                height: 11
                                strokeWidth: 2.0
                                color: spResetBtn.isModified ? root.seekAccent : "#CCFFFFFF"
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Reset"
                                color: spResetBtn.isModified ? "#FFFFFF" : "#CCFFFFFF"
                                font.family: Theme.fontBody
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: spResetArea
                            anchors.fill: parent
                            enabled: spResetBtn.isModified
                            hoverEnabled: true
                            cursorShape: spResetBtn.isModified ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                mpv.setSpeed(1.0)
                                root.wakeHud()
                            }
                        }
                    }
                }

                // Continuous Tactile Speed Slider (0.25x – 3.00x, 0.05x steps, wheel support, magnetic 1.0x snap)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Item {
                        id: speedSliderTrackWrap
                        Layout.fillWidth: true
                        Layout.preferredHeight: 26

                        readonly property real minSpeed: 0.25
                        readonly property real maxSpeed: 3.0
                        readonly property real normVal: Math.max(0.0, Math.min(1.0, (mpv.speed - minSpeed) / (maxSpeed - minSpeed)))
                        readonly property real normalNotchFrac: (1.0 - minSpeed) / (maxSpeed - minSpeed)

                        // Background track
                        Rectangle {
                            id: spTrackBg
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: 6
                            radius: 3
                            color: "#26FFFFFF"

                            // Active filled track
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(height, parent.width * speedSliderTrackWrap.normVal)
                                radius: 3
                                color: root.seekAccent
                            }
                        }

                        // Subtle 1.0x home reference notch
                        Rectangle {
                            width: 2
                            height: 12
                            radius: 1
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.round(parent.width * speedSliderTrackWrap.normalNotchFrac - width / 2)
                            color: Math.abs(mpv.speed - 1.0) < 0.01 ? "#FFFFFF" : "#66FFFFFF"
                            opacity: 0.85
                        }

                        // Tactile macOS circular thumb
                        Rectangle {
                            id: spThumb
                            width: 18
                            height: 18
                            radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(parent.width - width,
                                speedSliderTrackWrap.normVal * parent.width - width / 2))
                            color: "#FFFFFF"
                            border.width: (spSliderArea.containsMouse || spSliderArea.pressed) ? 2 : 1
                            border.color: (spSliderArea.containsMouse || spSliderArea.pressed) ? root.seekAccent : "#40000000"
                            scale: spSliderArea.pressed ? 1.15 : (spSliderArea.containsMouse ? 1.06 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 95; easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                        }

                        MouseArea {
                            id: spSliderArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            function applyX(mx, magnetic) {
                                var frac = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)))
                                var raw = speedSliderTrackWrap.minSpeed + frac * (speedSliderTrackWrap.maxSpeed - speedSliderTrackWrap.minSpeed)
                                var stepped = Math.round(raw * 20.0) / 20.0
                                if (magnetic && Math.abs(stepped - 1.0) <= 0.05) {
                                    stepped = 1.0
                                }
                                mpv.setSpeed(Math.max(speedSliderTrackWrap.minSpeed, Math.min(speedSliderTrackWrap.maxSpeed, stepped)))
                                root.wakeHud()
                            }

                            onPressed: (mouse) => applyX(mouse.x, false)
                            onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x, true) }
                            onDoubleClicked: mpv.setSpeed(1.0)
                            onWheel: (wheel) => {
                                wheel.accepted = true
                                var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                                var next = Math.round((mpv.speed + delta) * 20.0) / 20.0
                                mpv.setSpeed(Math.max(speedSliderTrackWrap.minSpeed, Math.min(speedSliderTrackWrap.maxSpeed, next)))
                                root.wakeHud()
                            }
                        }
                    }

                    // Subtle clickable scale markers (0.25x, 1x, 2x, 3x) aligned with exact slider geometry
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 16

                        Repeater {
                            model: [
                                { val: 0.25, label: "0.25x", frac: 0.0,   align: 0 },
                                { val: 1.0,  label: "1x",    frac: 0.273, align: 1 },
                                { val: 2.0,  label: "2x",    frac: 0.636, align: 1 },
                                { val: 3.0,  label: "3x",    frac: 1.0,   align: 2 }
                            ]
                            delegate: Text {
                                readonly property bool isNear: Math.abs(mpv.speed - modelData.val) < 0.03
                                text: modelData.label
                                color: isNear ? root.seekAccent : (tickArea.containsMouse ? "#F0FFFFFF" : "#80FFFFFF")
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.weight: isNear ? Font.DemiBold : Font.Normal
                                x: modelData.align === 0
                                    ? 0
                                    : (modelData.align === 2
                                        ? (parent.width - width)
                                        : Math.round(parent.width * modelData.frac - width / 2))
                                Behavior on color { ColorAnimation { duration: 100 } }

                                MouseArea {
                                    id: tickArea
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        mpv.setSpeed(modelData.val)
                                        root.wakeHud()
                                    }
                                }
                            }
                        }
                    }
                }

                // Hairline divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: "#1AFFFFFF"
                }

                // Compact Audio Sync row (Audio delay stepper)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "Audio delay"
                        color: "#D6FFFFFF"
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        Layout.fillWidth: true
                    }

                    Row {
                        spacing: 6

                        Rectangle {
                            width: 26; height: 26; radius: 13
                            color: adMinArea.pressed ? "#30FFFFFF" : (adMinArea.containsMouse ? "#22FFFFFF" : "#12FFFFFF")
                            border.width: 1
                            border.color: "#22FFFFFF"
                            scale: adMinArea.pressed ? 0.90 : 1.0
                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on scale { NumberAnimation { duration: 85 } }
                            Text { anchors.centerIn: parent; text: "−"; color: "#FFFFFF"; font.pixelSize: 14; font.weight: Font.Bold }
                            MouseArea {
                                id: adMinArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mpv.setAudioDelay(mpv.audioDelay - 0.1)
                            }
                        }

                        Rectangle {
                            readonly property bool modified: Math.abs(mpv.audioDelay) >= 0.05
                            width: 54; height: 26; radius: 13
                            color: modified && adValArea.containsMouse ? "#22FFFFFF" : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: (mpv.audioDelay >= 0 ? "+" : "") + mpv.audioDelay.toFixed(1) + "s"
                                color: parent.modified ? root.seekAccent : "#EBFFFFFF"
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: adValArea
                                anchors.fill: parent
                                enabled: parent.modified
                                hoverEnabled: true
                                cursorShape: parent.modified ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: mpv.setAudioDelay(0.0)
                            }
                        }

                        Rectangle {
                            width: 26; height: 26; radius: 13
                            color: adPlusArea.pressed ? "#30FFFFFF" : (adPlusArea.containsMouse ? "#22FFFFFF" : "#12FFFFFF")
                            border.width: 1
                            border.color: "#22FFFFFF"
                            scale: adPlusArea.pressed ? 0.90 : 1.0
                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on scale { NumberAnimation { duration: 85 } }
                            Text { anchors.centerIn: parent; text: "+"; color: "#FFFFFF"; font.pixelSize: 14; font.weight: Font.Bold }
                            MouseArea {
                                id: adPlusArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mpv.setAudioDelay(mpv.audioDelay + 0.1)
                            }
                        }
                    }
                }
            }
        }
    }

    component HudIconBtn: Rectangle {
        property string iconName: ""
        property int iconSize: 21
        property int btnSize: 42
        property real strokeWidth: 1.75
        property bool active: false
        property color accentColor: Theme.accent
        property string tooltip: ""
        signal clicked()

        Layout.preferredWidth: btnSize
        Layout.preferredHeight: btnSize
        radius: Theme.radiusControl
        color: active
            ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.24)
            : (hbArea.containsMouse ? "#26FFFFFF" : "transparent")
        scale: hbArea.pressed ? 0.90 : (hbArea.containsMouse ? 1.06 : 1.0)
        Behavior on color { ColorAnimation { duration: 110 } }
        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

        IconGlyph {
            anchors.centerIn: parent
            name: parent.iconName
            width: parent.iconSize
            height: parent.iconSize
            strokeWidth: parent.strokeWidth
            color: parent.active ? parent.accentColor : "#FFFFFF"
        }

        MouseArea {
            id: hbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}
