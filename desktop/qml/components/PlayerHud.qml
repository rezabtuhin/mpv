import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: root
    property Window targetWindow: null
    property bool drawerOpen: false
    property string activeDrawerTab: "tracks"
    property string toastText: ""

    signal backToLibrary()
    signal toggleFullscreen()
    signal openDrawer(string tab)
    signal closeDrawer()
    signal loadSubtitleRequested()

    property bool hudVisible: true
    readonly property bool shouldStayVisible: mpv.paused || drawerOpen || scrubArea.containsMouse || scrubArea.pressed || bottomBarHover.hovered || topBarHover.hovered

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

    // Audio-only theater centerpiece (shows album art cleanly when playing music in Theater mode)
    Item {
        anchors.centerIn: parent
        visible: !mpv.hasVideo && mpv.hasMedia
        width: 300
        height: 360

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 18

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 240
                Layout.preferredHeight: 240
                radius: Theme.radiusHero
                color: Theme.panel
                border.width: 1
                border.color: Theme.hairlineStrong
                clip: true

                Image {
                    id: audioCover
                    anchors.fill: parent
                    source: mediaLib.thumbUrl(mpv.currentPath)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                IconGlyph {
                    anchors.centerIn: parent
                    visible: audioCover.status !== Image.Ready
                    name: "music"
                    width: 64
                    height: 64
                    color: Theme.subtle
                }
            }

            Column {
                Layout.alignment: Qt.AlignHCenter
                width: 320
                spacing: 4

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: mpv.mediaTitle || "Now playing"
                    color: Theme.ink
                    font.family: Theme.fontDisplay
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    visible: mpv.artist.length > 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: mpv.artist + (mpv.album.length > 0 ? "  —  " + mpv.album : "")
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 14
                    elide: Text.ElideRight
                }
            }
        }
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
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.hudVisible ? Qt.ArrowCursor : Qt.BlankCursor

        onPositionChanged: root.wakeHud()
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.openDrawer("video")
                return
            }
            if (root.drawerOpen) {
                singleClickPauseTimer.stop()
                root.closeDrawer()
                return
            }
            singleClickPauseTimer.restart()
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

    // Center buffering pill
    Rectangle {
        visible: mpv.pausedForCache
        anchors.centerIn: parent
        width: bufRow.implicitWidth + 28
        height: 40
        radius: 20
        color: "#CC101114"
        border.width: 1
        border.color: Theme.hairlineStrong

        RowLayout {
            id: bufRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                width: 10
                height: 10
                radius: 5
                color: Theme.accent
            }
            Text {
                text: "Buffering " + mpv.cacheBuffering + "%"
                color: Theme.ink
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
            }
        }
    }

    // Center feedback toast
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 76
        width: toastLbl.implicitWidth + 28
        height: 36
        radius: 18
        color: "#D914161B"
        border.width: 1
        border.color: Theme.hairlineStrong
        opacity: root.toastOpacity
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }

        Text {
            id: toastLbl
            anchors.centerIn: parent
            text: root.toastText
            color: Theme.ink
            font.family: Theme.fontBody
            font.pixelSize: 13
            font.weight: Font.Medium
        }
    }

    // TOP SCRIM & HEADER BAR
    Item {
        id: topOverlay
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: root.drawerOpen ? 356 : 0
        anchors.top: parent.top
        height: 92
        opacity: root.hudVisible ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

        HoverHandler { id: topBarHover }

        Rectangle {
            anchors.fill: parent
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
            anchors.leftMargin: 10
            anchors.rightMargin: targetWindow && targetWindow.visibility === Window.FullScreen ? 14 : 8
            height: Theme.titleBarHeight
            spacing: 8

            // Down-arrow button to collapse Theater back to previous Library page
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: Theme.radiusControl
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

            // Video title only (clean single line, synced vertically with down-arrow)
            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                text: mpv.mediaTitle || "Rez Player"
                color: "#FFFFFF"
                font.family: Theme.fontDisplay
                font.pixelSize: 16
                font.weight: Font.DemiBold
                elide: Text.ElideRight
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
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.rightMargin: root.drawerOpen ? 356 : 0
        anchors.bottom: parent.bottom
        height: 164
        opacity: root.hudVisible ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

        HoverHandler { id: bottomBarHover }

        Rectangle {
            anchors.fill: parent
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

            // Interactive Scrubber + Hover Thumbnail Preview Popup
            Item {
                id: scrubberContainer
                Layout.fillWidth: true
                Layout.preferredHeight: 24

                property real hoverFraction: 0.0
                property int previewSec: -1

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
                    border.color: Theme.hairlineStrong
                    y: -height - 12
                    x: Math.max(0, Math.min(scrubberContainer.width - width,
                        scrubberContainer.hoverFraction * scrubberContainer.width - width / 2))

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 4

                        Rectangle {
                            visible: mpv.hasVideo
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.radiusTrack
                            color: "#090A0D"
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: scrubberContainer.previewSec >= 0
                                    ? mediaLib.previewUrl(mpv.currentPath, scrubberContainer.previewSec)
                                    : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: mpv.formatTime(scrubberContainer.hoverFraction * mpv.duration)
                            color: Theme.ink
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                }

                // Track background
                Rectangle {
                    id: trackBg
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: (scrubArea.containsMouse || scrubArea.pressed) ? 7 : 4
                    radius: height / 2
                    color: "#44FFFFFF"
                    Behavior on height { NumberAnimation { duration: 110 } }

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

                    // Active playback fill (Theater Vermilion)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: parent.radius
                        color: Theme.accent
                        width: mpv.duration > 0
                            ? parent.width * Math.min(1.0, Math.max(0.0, mpv.position / mpv.duration))
                            : 0
                    }

                    // Chapter tick marks
                    Repeater {
                        model: mpv.chapters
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

                // Scrubber thumb
                Rectangle {
                    visible: mpv.duration > 0
                    width: (scrubArea.containsMouse || scrubArea.pressed) ? 16 : 12
                    height: width
                    radius: width / 2
                    color: "#FFFFFF"
                    border.width: 2
                    border.color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width,
                        (mpv.duration > 0 ? (mpv.position / mpv.duration) : 0) * parent.width - width / 2))
                    Behavior on width { NumberAnimation { duration: 100 } }
                }

                MouseArea {
                    id: scrubArea
                    anchors.fill: parent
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
                Layout.fillWidth: true
                spacing: 8

                // Play / Pause
                HudIconBtn {
                    iconName: mpv.paused ? "play" : "pause"
                    iconSize: 26
                    btnSize: 44
                    onClicked: mpv.togglePause()
                }

                // -10s / +10s skip buttons using custom vector icons
                Rectangle {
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
                        color: sb10Area.pressed ? Theme.accent : (sb10Area.containsMouse ? "#FFFFFF" : Theme.ink)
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
                        color: sf10Area.pressed ? Theme.accent : (sf10Area.containsMouse ? "#FFFFFF" : Theme.ink)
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

                // Prev / Next in Queue
                HudIconBtn {
                    visible: mpv.playlistCount > 1
                    iconName: "prev"
                    iconSize: 20
                    onClicked: mpv.previous()
                }
                HudIconBtn {
                    visible: mpv.playlistCount > 1
                    iconName: "next"
                    iconSize: 20
                    onClicked: mpv.next()
                }

                // Volume mute + inline slider
                HudIconBtn {
                    iconName: mpv.muted || mpv.volume === 0 ? "volume-mute" : (mpv.volume < 50 ? "volume-low" : "volume")
                    iconSize: 22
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
                            color: mpv.muted ? Theme.subtle : "#FFFFFF"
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

                // Tabular Timecode
                Text {
                    Layout.leftMargin: 10
                    text: mpv.formatTime(mpv.position) + " / " + mpv.formatTime(mpv.duration)
                    color: Theme.ink
                    font.family: Theme.fontMono
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                // Screenshot button
                HudIconBtn {
                    iconName: "camera"
                    tooltip: "Take screenshot"
                    onClicked: mpv.takeScreenshot(true)
                }

                // Speed Pill
                Rectangle {
                    Layout.preferredWidth: speedLbl.implicitWidth + 20
                    Layout.preferredHeight: 38
                    radius: Theme.radiusControl
                    color: (root.drawerOpen && root.activeDrawerTab === "speed")
                        ? Theme.accentMuted
                        : (speedArea.containsMouse ? "#26FFFFFF" : "transparent")
                    border.width: mpv.speed !== 1.0 ? 1 : 0
                    border.color: Theme.accent

                    Text {
                        id: speedLbl
                        anchors.centerIn: parent
                        text: Number(mpv.speed).toFixed(mpv.speed % 1 === 0 ? 0 : 2).replace(/\.?0+$/, "") + "x"
                        color: "#FFFFFF"
                        font.family: Theme.fontBody
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        id: speedArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openDrawer("speed")
                    }
                }

                // Subtitles & Audio Drawer
                HudIconBtn {
                    iconName: "subtitles"
                    active: root.drawerOpen && root.activeDrawerTab === "tracks"
                    onClicked: root.openDrawer("tracks")
                }

                // Chapters Drawer
                HudIconBtn {
                    visible: mpv.chapters.length > 0
                    iconName: "chapters"
                    active: root.drawerOpen && root.activeDrawerTab === "chapters"
                    onClicked: root.openDrawer("chapters")
                }

                // Up Next / Play Queue Drawer
                HudIconBtn {
                    iconName: "queue"
                    active: root.drawerOpen && root.activeDrawerTab === "queue"
                    onClicked: root.openDrawer("queue")
                }

                // Video Tools Drawer
                HudIconBtn {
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

    component HudIconBtn: Rectangle {
        property string iconName: ""
        property int iconSize: 21
        property int btnSize: 42
        property bool active: false
        property string tooltip: ""
        signal clicked()

        Layout.preferredWidth: btnSize
        Layout.preferredHeight: btnSize
        radius: Theme.radiusControl
        color: active ? Theme.accentMuted : (hbArea.containsMouse ? "#26FFFFFF" : "transparent")
        scale: hbArea.pressed ? 0.90 : (hbArea.containsMouse ? 1.06 : 1.0)
        Behavior on color { ColorAnimation { duration: 110 } }
        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

        IconGlyph {
            anchors.centerIn: parent
            name: parent.iconName
            width: parent.iconSize
            height: parent.iconSize
            color: parent.active ? Theme.accent : "#FFFFFF"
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
