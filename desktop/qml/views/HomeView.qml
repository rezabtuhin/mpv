import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import MpvDesktop
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 48

    property bool isActiveView: true

    signal playMedia(string path, real resumePos)
    signal enqueueMedia(string path)
    signal openFileRequested()
    signal openUrlRequested()
    signal addFolderRequested(string kind)

    readonly property var heroItem: mediaLib.continueWatching.length > 0
        ? mediaLib.continueWatching[0]
        : (mediaLib.recentItems.length > 0 ? mediaLib.recentItems[0] : null)

    readonly property bool heroIsMusic: heroItem !== null
        && (heroItem.kind === "music" || mediaLib.isAudioFile(heroItem.path || ""))

    readonly property string heroArtist: {
        if (!heroItem) return ""
        if (heroItem.artist && heroItem.artist.length > 0) return heroItem.artist
        if (mpv.hasMedia && mpv.currentPath === heroItem.path && mpv.artist && mpv.artist.length > 0) {
            return mpv.artist
        }
        return ""
    }

    function syncHeroVisuals() {
        if (!heroItem) {
            mediaVisuals.clearHero()
            return
        }
        if (heroIsMusic) {
            mediaVisuals.requestHeroAudio(heroArtist, heroItem.path || "")
        } else {
            mediaVisuals.requestHeroVideo(heroItem.path || "", heroItem.duration || 0)
        }
    }

    onHeroItemChanged: syncHeroVisuals()
    onHeroArtistChanged: if (heroIsMusic) syncHeroVisuals()
    Component.onCompleted: syncHeroVisuals()

    ColumnLayout {
        id: mainCol
        width: root.width - Theme.pagePadding * 2
        x: Theme.pagePadding
        y: 22
        spacing: 28

        // Page Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "Home"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 28
                font.weight: Font.Bold
                font.letterSpacing: -0.4
                Layout.fillWidth: true
            }

            // Rescan indicator
            Text {
                visible: mediaLib.scanning
                text: "Scanning library..."
                color: Theme.muted
                font.family: Theme.fontBody
                font.pixelSize: 13
            }

            HeaderBtn {
                iconName: "link"
                label: "Open URL"
                onClicked: root.openUrlRequested()
            }

            HeaderBtn {
                iconName: "folder"
                label: "Open file"
                primary: true
                onClicked: root.openFileRequested()
            }
        }

        // CINEMA HERO SPOTLIGHT (when media exists)
        Item {
            visible: root.heroItem !== null
            Layout.fillWidth: true
            Layout.preferredHeight: 276

            // True rounded alpha mask so hero backdrop & scrims stay strictly inside Theme.radiusHero
            Rectangle {
                id: heroMask
                anchors.fill: parent
                radius: Theme.radiusHero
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
                    maskSource: heroMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.panelSolid
                }

                // 1) Audio Hero: verified Artist photo slideshow (or album art cleanly if no artist image found)
                HeroSlideshow {
                    id: heroShow
                    anchors.fill: parent
                    visible: root.heroIsMusic
                    slides: root.heroIsMusic ? mediaVisuals.heroSlides : []
                    fallbackSource: root.heroItem ? root.heroItem.thumbUrl : ""
                    portraitFocus: true
                    active: root.heroIsMusic && root.isActiveView && root.visible && root.heroItem !== null
                    slideIntervalMs: 6200
                }

                // 2a) Video Hero live moving muted montage clips stitched locally from the video file (zero internet!)
                // Always rendered at opacity 1.0 when visible so Qt Quick runs HeroVideoRenderer::render() immediately;
                // the poster image above dissolves away smoothly the moment the first decoded frame is ready.
                HeroVideoPlayer {
                    id: heroVideoPreview
                    anchors.fill: parent
                    visible: !root.heroIsMusic && mediaVisuals.heroVideoClip.length > 0
                    source: (!root.heroIsMusic && root.heroItem !== null) ? mediaVisuals.heroVideoClip : ""
                    active: !root.heroIsMusic && root.isActiveView && root.visible && mediaVisuals.heroVideoClip.length > 0
                }

                // 2b) Video Hero instant poster cover (shown until live montage renders its first frame, then crossfades out)
                Image {
                    anchors.fill: parent
                    visible: !root.heroIsMusic && opacity > 0.005
                    opacity: (heroVideoPreview.visible && heroVideoPreview.hasFrame) ? 0.0 : 1.0
                    Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.InOutCubic } }
                    source: !root.heroIsMusic
                        ? (mediaVisuals.heroVideoPoster.length > 0
                            ? mediaVisuals.heroVideoPoster
                            : (root.heroItem ? root.heroItem.thumbUrl : ""))
                        : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                }

                // Left-to-right cinema scrim so left-aligned hero typography is effortlessly legible
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#EB14151A" }
                        GradientStop { position: 0.48; color: "#B414151A" }
                        GradientStop { position: 1.0; color: "#2814151A" }
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 1.0; color: "#C214151A" }
                    }
                }
            }

            // Crisp translucent inner specular glass rim
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusHero
                color: "transparent"
                border.width: 1
                border.color: Theme.isDark ? "#26FFFFFF" : "#B0FFFFFF"
                z: 4
            }

            // Minimal interactive artist slideshow indicator dots (bottom-right, audio hero with 2+ artist photos)
            Row {
                visible: root.heroIsMusic && heroShow.slideCount > 1
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 22
                anchors.bottomMargin: 20
                spacing: 6
                z: 5

                Repeater {
                    model: heroShow.slideCount
                    delegate: Rectangle {
                        readonly property bool isCurr: index === heroShow.currentSlideIndex
                        width: isCurr ? 20 : 6
                        height: 6
                        radius: 3
                        color: isCurr ? "#EEFFFFFF" : (dotArea.containsMouse ? "#AAFFFFFF" : "#55FFFFFF")
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 180 } }

                        MouseArea {
                            id: dotArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: heroShow.jumpToSlide(index)
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 28
                anchors.bottomMargin: 26
                width: Math.min(540, parent.width - 56)
                spacing: 10

                Text {
                    text: root.heroItem && root.heroItem.progress > 0.02
                        ? ((root.heroIsMusic ? "Continue listening" : "Continue watching")
                           + "  —  " + root.heroItem.lastPositionText + " of " + root.heroItem.durationText)
                        : "Ready to play"
                    color: "#D0D4DE"
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        width: parent.width
                        text: root.heroItem ? root.heroItem.title : ""
                        color: "#FFFFFF"
                        font.family: Theme.fontDisplay
                        font.pixelSize: 30
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        visible: root.heroIsMusic && root.heroArtist.length > 0
                        width: parent.width
                        text: root.heroArtist
                        color: "#C4C8D4"
                        font.family: Theme.fontBody
                        font.pixelSize: 14
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }

                // Resume bar inside hero
                Rectangle {
                    visible: root.heroItem && root.heroItem.progress > 0.02
                    Layout.preferredWidth: 260
                    Layout.preferredHeight: 4
                    radius: 2
                    color: "#44FFFFFF"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: 2
                        color: Theme.accent
                        width: parent.width * (root.heroItem ? root.heroItem.progress : 0)
                    }
                }

                RowLayout {
                    Layout.topMargin: 4
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: playHeroRow.implicitWidth + 32
                        Layout.preferredHeight: 38
                        radius: 19
                        color: heroPlayArea.containsMouse ? Theme.accentHover : Theme.accent
                        border.width: 1
                        border.color: "#32FFFFFF"
                        scale: heroPlayArea.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        RowLayout {
                            id: playHeroRow
                            anchors.centerIn: parent
                            spacing: 8
                            IconGlyph { name: "play"; width: 14; height: 14; color: Theme.onAccent }
                            Text {
                                text: root.heroItem && root.heroItem.progress > 0.02 ? "Resume" : "Play now"
                                color: Theme.onAccent
                                font.family: Theme.fontBody
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            id: heroPlayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.heroItem) {
                                    root.playMedia(root.heroItem.path, 0)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: addQRow.implicitWidth + 28
                        Layout.preferredHeight: 38
                        radius: 19
                        color: heroQArea.containsMouse ? "#3CFFFFFF" : "#24FFFFFF"
                        border.width: 1
                        border.color: "#36FFFFFF"
                        scale: heroQArea.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        RowLayout {
                            id: addQRow
                            anchors.centerIn: parent
                            spacing: 7
                            IconGlyph { name: "plus"; width: 14; height: 14; color: "#FFFFFF" }
                            Text {
                                text: "Add to queue"
                                color: "#FFFFFF"
                                font.family: Theme.fontBody
                                font.pixelSize: 14
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: heroQArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.heroItem) root.enqueueMedia(root.heroItem.path)
                        }
                    }
                }
            }
        }

        // ACTIONABLE EMPTY WELCOME STAGE (when no media indexed yet)
        Rectangle {
            visible: root.heroItem === null
            Layout.fillWidth: true
            Layout.preferredHeight: 280
            radius: Theme.radiusHero
            color: Theme.panel
            border.width: 1
            border.color: Theme.hairline

            ColumnLayout {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 32
                width: Math.min(540, parent.width - 64)
                spacing: 14

                RowLayout {
                    spacing: 14
                    Image {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        source: "qrc:/qt/qml/MpvDesktop/assets/app-icon-tight.png"
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }
                    Text {
                        text: "Your theater is ready"
                        color: Theme.ink
                        font.family: Theme.fontDisplay
                        font.pixelSize: 26
                        font.weight: Font.Bold
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Drop any video or music file anywhere in this window, add your local folders to build your library, or paste a stream link."
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 14
                    lineHeight: 1.45
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.topMargin: 6
                    spacing: 10

                    HeaderBtn {
                        iconName: "play"
                        label: "Open file"
                        primary: true
                        onClicked: root.openFileRequested()
                    }
                    HeaderBtn {
                        iconName: "folder-plus"
                        label: "Add video folder"
                        onClicked: root.addFolderRequested("video")
                    }
                    HeaderBtn {
                        iconName: "link"
                        label: "Play URL"
                        onClicked: root.openUrlRequested()
                    }
                }
            }
        }

        // CONTINUE WATCHING SECTION
        ColumnLayout {
            visible: mediaLib.continueWatching.length > 0
            Layout.fillWidth: true
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Continue watching"
                    color: Theme.ink
                    font.family: Theme.fontDisplay
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.25
                    Layout.fillWidth: true
                }
                Text {
                    text: mediaLib.continueWatching.length === 1
                        ? "1 item"
                        : (mediaLib.continueWatching.length + " items")
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 16

                Repeater {
                    model: mediaLib.continueWatching
                    delegate: MediaCard {
                        readonly property int cols: Math.max(2, Math.floor((mainCol.width + 16) / 256))
                        width: Math.floor((mainCol.width - (cols - 1) * 16) / cols)
                        title: modelData.title
                        subtitle: modelData.lastPositionText + " / " + modelData.durationText
                        badge: modelData.durationText
                        thumbSource: modelData.thumbUrl
                        progress: modelData.progress
                        isPlaying: mpv.currentPath === modelData.path && !mpv.paused
                        onClicked: root.playMedia(modelData.path, 0)
                        onQueueClicked: root.enqueueMedia(modelData.path)
                    }
                }
            }
        }

        // RECENT SECTION
        ColumnLayout {
            visible: mediaLib.recentItems.length > 0
            Layout.fillWidth: true
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Recent"
                    color: Theme.ink
                    font.family: Theme.fontDisplay
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.25
                    Layout.fillWidth: true
                }
                Text {
                    text: mediaLib.recentItems.length === 1
                        ? "1 item"
                        : (mediaLib.recentItems.length + " items")
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 16

                Repeater {
                    model: mediaLib.recentItems
                    delegate: MediaCard {
                        readonly property int cols: Math.max(2, Math.floor((mainCol.width + 16) / 256))
                        width: Math.floor((mainCol.width - (cols - 1) * 16) / cols)
                        title: modelData.title
                        subtitle: modelData.kind === "music" && modelData.artist.length > 0
                            ? modelData.artist
                            : modelData.durationText
                        badge: modelData.durationText
                        thumbSource: modelData.thumbUrl
                        progress: modelData.progress
                        isPlaying: mpv.currentPath === modelData.path && !mpv.paused
                        onClicked: root.playMedia(modelData.path, 0)
                        onQueueClicked: root.enqueueMedia(modelData.path)
                    }
                }
            }
        }
    }

    component HeaderBtn: Rectangle {
        property string iconName: ""
        property string label: ""
        property bool primary: false
        signal clicked()

        Layout.preferredWidth: hbRow.implicitWidth + 28
        Layout.preferredHeight: 34
        radius: 17
        color: primary
            ? (hbArea.containsMouse ? Theme.accentHover : Theme.accent)
            : (hbArea.pressed ? Theme.capsulePressed : (hbArea.containsMouse ? Theme.capsuleHover : Theme.capsuleBg))
        border.width: 1
        border.color: primary ? "#2EFFFFFF" : Theme.capsuleBorder
        scale: hbArea.pressed ? 0.96 : 1.0
        Behavior on color { ColorAnimation { duration: 110 } }
        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        // Delicate Liquid Glass top specular edge
        Rectangle {
            visible: !parent.primary
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 1
            height: 1
            color: Theme.capsuleSheen
            opacity: Theme.isDark ? 0.35 : 0.80
        }

        RowLayout {
            id: hbRow
            anchors.centerIn: parent
            spacing: 7
            IconGlyph {
                name: parent.parent.iconName
                duotone: true
                width: 15
                height: 15
                color: parent.parent.primary ? Theme.onAccent : Theme.inkSoft
            }
            Text {
                text: parent.parent.label
                color: parent.parent.primary ? Theme.onAccent : Theme.ink
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: parent.parent.primary ? Font.DemiBold : Font.Medium
            }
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
