import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 52

    property string subTab: "songs" // "songs" | "albums" | "artists"
    property int slideDir: 1
    property string selectedGroupKind: ""   // "" | "album" | "artist"
    property string selectedGroupTitle: ""
    property string selectedGroupArtist: ""
    property string selectedGroupThumb: ""
    property var selectedGroupTracks: []

    readonly property bool inDetailPage: selectedGroupKind.length > 0 && selectedGroupTitle.length > 0

    readonly property real selectedGroupTotalDuration: {
        var total = 0
        for (var i = 0; i < selectedGroupTracks.length; ++i) {
            total += (selectedGroupTracks[i].duration || 0)
        }
        return total
    }

    readonly property bool isCurrentGroupPlaying: {
        if (!inDetailPage || !mpv.hasMedia || mpv.paused) return false
        for (var i = 0; i < selectedGroupTracks.length; ++i) {
            if (selectedGroupTracks[i].path === mpv.currentPath) return true
        }
        return false
    }

    readonly property bool isCurrentGroupLoaded: {
        if (!inDetailPage || !mpv.hasMedia) return false
        for (var i = 0; i < selectedGroupTracks.length; ++i) {
            if (selectedGroupTracks[i].path === mpv.currentPath) return true
        }
        return false
    }

    signal playTracks(var paths, int startIndex)
    signal shuffleTracks(var paths)
    signal enqueueTrack(string path)
    signal shuffleAllMusic()
    signal addFolderRequested()

    function formatAlbumDuration(totalSec) {
        var s = Math.max(0, Math.round(totalSec || 0))
        var hrs = Math.floor(s / 3600)
        var mins = Math.floor((s % 3600) / 60)
        var secs = s % 60
        if (hrs > 0) return hrs + " hr " + mins + " min"
        if (mins > 0) return mins + " min " + secs + " sec"
        return secs + " sec"
    }

    function tabOrder(tabId) {
        if (tabId === "albums") return 1
        if (tabId === "artists") return 2
        return 0
    }

    function switchTab(nextTab) {
        if (nextTab === subTab && !inDetailPage) return
        slideDir = tabOrder(nextTab) >= tabOrder(subTab) ? 1 : -1
        subTab = nextTab
        selectedGroupKind = ""
        selectedGroupTitle = ""
        selectedGroupArtist = ""
        selectedGroupThumb = ""
        selectedGroupTracks = []
        root.contentY = 0
        musicTabAnim.restart()
    }

    function openAlbum(albumName, artistName, thumbUrl) {
        slideDir = 1
        var tracks = mediaLib.getTracksForAlbum(albumName)
        selectedGroupKind = "album"
        selectedGroupTitle = albumName
        selectedGroupArtist = artistName || (tracks.length > 0 ? (tracks[0].artist || "Unknown artist") : "Unknown artist")
        selectedGroupThumb = thumbUrl || (tracks.length > 0 ? (tracks[0].thumbUrl || "") : "")
        selectedGroupTracks = tracks
        root.contentY = 0
        musicTabAnim.restart()
    }

    function openArtist(artistName, thumbUrl) {
        slideDir = 1
        var tracks = mediaLib.getTracksForArtist(artistName)
        selectedGroupKind = "artist"
        selectedGroupTitle = artistName
        selectedGroupArtist = artistName
        selectedGroupThumb = thumbUrl || (tracks.length > 0 ? (tracks[0].thumbUrl || "") : "")
        selectedGroupTracks = tracks
        root.contentY = 0
        musicTabAnim.restart()
    }

    function clearGroup() {
        var wasOpen = inDetailPage
        selectedGroupKind = ""
        selectedGroupTitle = ""
        selectedGroupArtist = ""
        selectedGroupThumb = ""
        selectedGroupTracks = []
        if (wasOpen) {
            slideDir = -1
            root.contentY = 0
            musicTabAnim.restart()
        }
    }

    function playOrToggleGroup() {
        if (selectedGroupTracks.length === 0) return
        if (isCurrentGroupLoaded) {
            mpv.togglePause()
            return
        }
        var paths = []
        for (var i = 0; i < selectedGroupTracks.length; ++i) paths.push(selectedGroupTracks[i].path)
        root.playTracks(paths, 0)
    }

    function shuffleCurrentGroup() {
        if (selectedGroupTracks.length === 0) return
        var paths = []
        for (var i = 0; i < selectedGroupTracks.length; ++i) paths.push(selectedGroupTracks[i].path)
        root.shuffleTracks(paths)
    }

    function prefetchArtistPortraits() {
        const list = mediaLib.musicArtists
        if (!list || list.length === 0) return
        var names = []
        for (var i = 0; i < list.length; ++i) {
            if (list[i] && list[i].artist) names.push(list[i].artist)
        }
        if (names.length > 0) mediaVisuals.prefetchArtistAvatars(names)
    }

    onSubTabChanged: {
        if (subTab === "artists") prefetchArtistPortraits()
    }

    Connections {
        target: mediaLib
        function onLibraryChanged() {
            if (root.subTab === "artists") root.prefetchArtistPortraits()
            if (root.selectedGroupKind === "album" && root.selectedGroupTitle.length > 0) {
                root.selectedGroupTracks = mediaLib.getTracksForAlbum(root.selectedGroupTitle)
            } else if (root.selectedGroupKind === "artist" && root.selectedGroupTitle.length > 0) {
                root.selectedGroupTracks = mediaLib.getTracksForArtist(root.selectedGroupTitle)
            }
        }
    }

    Timer {
        interval: 450
        running: true
        repeat: false
        onTriggered: root.prefetchArtistPortraits()
    }

    ParallelAnimation {
        id: musicTabAnim
        NumberAnimation {
            target: musicTabBody
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 210
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: musicTabShift
            property: "x"
            from: root.slideDir * 20
            to: 0
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        id: mainCol
        width: root.width - Theme.pagePadding * 2
        x: Theme.pagePadding
        y: root.inDetailPage ? 16 : 22
        spacing: 20

        // Row 1: Page Title + Actions (hidden on individual Album / Artist detail pages)
        RowLayout {
            visible: !root.inDetailPage
            Layout.fillWidth: true
            spacing: 12

            Text {
                text: "Music"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 28
                font.weight: Font.Bold
                font.letterSpacing: -0.4
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: mediaLib.musicTracks.length > 0
                Layout.preferredWidth: shRow.implicitWidth + 28
                Layout.preferredHeight: 34
                radius: 17
                color: shArea.containsMouse ? Theme.accentHover : Theme.accent
                border.width: 1
                border.color: "#2EFFFFFF"
                scale: shArea.pressed ? 0.96 : 1.0
                Behavior on color { ColorAnimation { duration: 110 } }
                Behavior on scale { NumberAnimation { duration: 90 } }

                RowLayout {
                    id: shRow
                    anchors.centerIn: parent
                    spacing: 8
                    IconGlyph { name: "shuffle"; width: 15; height: 15; color: Theme.onAccent }
                    Text {
                        text: "Shuffle and play"
                        color: Theme.onAccent
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }
                MouseArea {
                    id: shArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shuffleAllMusic()
                }
            }

            Rectangle {
                Layout.preferredWidth: addMRow.implicitWidth + 28
                Layout.preferredHeight: 34
                radius: 17
                color: addMArea.pressed ? Theme.capsulePressed : (addMArea.containsMouse ? Theme.capsuleHover : Theme.capsuleBg)
                border.width: 1
                border.color: Theme.capsuleBorder
                scale: addMArea.pressed ? 0.96 : 1.0
                Behavior on color { ColorAnimation { duration: 110 } }
                Behavior on scale { NumberAnimation { duration: 90 } }

                RowLayout {
                    id: addMRow
                    anchors.centerIn: parent
                    spacing: 8
                    IconGlyph { name: "folder-plus"; duotone: true; width: 16; height: 16; color: Theme.inkSoft }
                    Text {
                        text: "Add folder"
                        color: Theme.ink
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }
                MouseArea {
                    id: addMArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.addFolderRequested()
                }
            }
        }

        // Row 2: Segmented Tabs (Songs / Albums / Artists) + Sort Selector (hidden on detail pages)
        RowLayout {
            visible: !root.inDetailPage
            Layout.fillWidth: true
            Layout.topMargin: -4
            spacing: 12

            SegmentedTabs {
                currentId: root.subTab
                tabs: [
                    { id: "songs", label: "Songs" },
                    { id: "albums", label: "Albums" },
                    { id: "artists", label: "Artists" }
                ]
                onSelected: (tabId) => root.switchTab(tabId)
            }

            Item { Layout.fillWidth: true }

            Row {
                visible: mediaLib.musicTracks.length > 0 && root.subTab === "songs"
                spacing: 6
                Repeater {
                    model: [
                        { id: "title", label: "Title" },
                        { id: "artist", label: "Artist" },
                        { id: "album", label: "Album" },
                        { id: "duration", label: "Duration" }
                    ]
                    delegate: Rectangle {
                        width: msLbl.implicitWidth + 20
                        height: 30
                        radius: 15
                        color: mediaLib.musicSort === modelData.id ? Theme.capsuleHover : (msArea.containsMouse ? Theme.capsuleBg : "transparent")
                        border.width: mediaLib.musicSort === modelData.id ? 1 : 0
                        border.color: Theme.capsuleBorder
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Text {
                            id: msLbl
                            anchors.centerIn: parent
                            text: modelData.label
                            color: mediaLib.musicSort === modelData.id ? Theme.ink : Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 13
                            font.weight: mediaLib.musicSort === modelData.id ? Font.Medium : Font.Normal
                        }
                        MouseArea {
                            id: msArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaLib.musicSort = modelData.id
                        }
                    }
                }
            }
        }

        // Animated Content Container
        ColumnLayout {
            id: musicTabBody
            Layout.fillWidth: true
            spacing: 22
            transform: Translate { id: musicTabShift; x: 0 }

            // =================================================================
            // INDIVIDUAL ARTIST PAGE (Spotify-inspired Hero + Play/Shuffle + Songs)
            // =================================================================
            ColumnLayout {
                visible: root.selectedGroupKind === "artist"
                Layout.fillWidth: true
                spacing: 22

                // Full-width Artist Banner with Real Artist Photo & Back Button
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: mainCol.width >= 760 ? 286 : 228

                    Rectangle {
                        id: artistHeroMask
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
                            maskSource: artistHeroMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "#1B1C20"
                        }

                        Image {
                            id: artistBannerImg
                            anchors.fill: parent
                            source: root.selectedGroupKind === "artist"
                                ? (mediaVisuals.artistRevision >= 0
                                    ? mediaVisuals.artistBannerUrl(root.selectedGroupTitle, root.selectedGroupThumb)
                                    : root.selectedGroupThumb)
                                : ""
                            fillMode: Image.PreserveAspectCrop
                            verticalAlignment: (sourceSize.width > 0 && sourceSize.height >= sourceSize.width * 0.85)
                                ? Image.AlignTop : Image.AlignVCenter
                            asynchronous: true
                            cache: true
                            smooth: true
                            mipmap: true
                        }

                        // Soft atmospheric bottom & left vignette so huge bold Artist Name pops cleanly
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#28101114" }
                                GradientStop { position: 0.45; color: "#45101114" }
                                GradientStop { position: 1.0; color: "#E6121316" }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "#8C121316" }
                                GradientStop { position: 0.55; color: "#26121316" }
                                GradientStop { position: 1.0; color: "#00121316" }
                            }
                        }
                    }

                    // Crisp glass specular rim
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusHero
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.isDark ? "#28FFFFFF" : "#B4FFFFFF"
                        z: 4
                    }

                    // Floating frosted Back button (top-left)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 16
                        width: 36
                        height: 36
                        radius: 18
                        z: 6
                        color: aBackArea.pressed ? "#AA16171B" : (aBackArea.containsMouse ? "#8A16171B" : "#62141518")
                        border.width: 1
                        border.color: "#38FFFFFF"
                        scale: aBackArea.pressed ? 0.92 : 1.0
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        IconGlyph {
                            anchors.centerIn: parent
                            name: "back"
                            width: 16
                            height: 16
                            color: "#FFFFFF"
                        }
                        MouseArea {
                            id: aBackArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clearGroup()
                        }
                    }

                    // Bold Artist Name anchored bottom-left (clean, no Spotify verified/listeners clutter)
                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 28
                        anchors.rightMargin: 28
                        anchors.bottomMargin: 24
                        z: 5
                        text: root.selectedGroupTitle
                        color: "#FFFFFF"
                        font.family: Theme.fontDisplay
                        font.pixelSize: mainCol.width >= 760 ? 50 : 34
                        font.weight: Font.ExtraBold
                        font.letterSpacing: -1.1
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                    }
                }

                // Clean Action Strip: Big Circular Play/Pause + Shuffle
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        radius: 26
                        color: artistPlayArea.containsMouse ? Theme.accentHover : Theme.accent
                        border.width: 1
                        border.color: "#34FFFFFF"
                        scale: artistPlayArea.pressed ? 0.93 : (artistPlayArea.containsMouse ? 1.04 : 1.0)
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        IconGlyph {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: root.isCurrentGroupPlaying ? 0 : 2
                            name: root.isCurrentGroupPlaying ? "pause" : "play"
                            width: 22
                            height: 22
                            color: Theme.onAccent
                        }
                        MouseArea {
                            id: artistPlayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.playOrToggleGroup()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        radius: 20
                        color: artistShufArea.pressed ? Theme.capsulePressed : (artistShufArea.containsMouse ? Theme.capsuleHover : "transparent")
                        border.width: artistShufArea.containsMouse ? 1 : 0
                        border.color: Theme.capsuleBorder
                        scale: artistShufArea.pressed ? 0.92 : 1.0
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        IconGlyph {
                            anchors.centerIn: parent
                            name: "shuffle"
                            width: 19
                            height: 19
                            color: artistShufArea.containsMouse ? Theme.ink : Theme.muted
                        }
                        MouseArea {
                            id: artistShufArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.shuffleCurrentGroup()
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Songs section title
                Text {
                    text: "Songs"
                    color: Theme.ink
                    font.family: Theme.fontDisplay
                    font.pixelSize: 19
                    font.weight: Font.Bold
                    font.letterSpacing: -0.3
                }

                // Artist Track Rows (Index + 40x40 Rounded Album Art + Title + Duration)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Repeater {
                        model: root.selectedGroupKind === "artist" ? root.selectedGroupTracks : []
                        delegate: Rectangle {
                            id: aTrackRow
                            readonly property bool isCurrent: mpv.currentPath === modelData.path
                            Layout.fillWidth: true
                            Layout.preferredHeight: 56
                            radius: Theme.radiusControl
                            color: isCurrent
                                ? Theme.panelActive
                                : (atrArea.containsMouse ? Theme.panelHover : "transparent")
                            Behavior on color { ColorAnimation { duration: 100 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 16
                                spacing: 14

                                Item {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    IconGlyph {
                                        visible: aTrackRow.isCurrent || atrArea.containsMouse
                                        anchors.centerIn: parent
                                        name: aTrackRow.isCurrent && !mpv.paused ? "pause" : "play"
                                        width: 13; height: 13
                                        color: aTrackRow.isCurrent ? Theme.accent : Theme.ink
                                    }
                                    Text {
                                        visible: !aTrackRow.isCurrent && !atrArea.containsMouse
                                        anchors.centerIn: parent
                                        text: String(index + 1)
                                        color: Theme.muted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 13
                                    }
                                }

                                // 40x40 GPU-rounded album thumbnail
                                Item {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40

                                    Rectangle {
                                        id: aRowThumbMask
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
                                            maskSource: aRowThumbMask
                                            maskThresholdMin: 0.5
                                            maskSpreadAtMin: 1.0
                                        }

                                        Rectangle {
                                            anchors.fill: parent
                                            color: Theme.panelActive
                                        }

                                        Image {
                                            id: aRowThumb
                                            anchors.fill: parent
                                            source: modelData.thumbUrl
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                            smooth: true
                                            mipmap: true
                                        }

                                        IconGlyph {
                                            anchors.centerIn: parent
                                            visible: aRowThumb.status !== Image.Ready
                                            name: "music"
                                            duotone: true
                                            width: 18; height: 18
                                            color: Theme.muted
                                        }
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 6
                                        color: "transparent"
                                        border.width: 1
                                        border.color: Theme.isDark ? "#1CFFFFFF" : "#66FFFFFF"
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        width: parent.width
                                        text: modelData.title
                                        color: aTrackRow.isCurrent ? Theme.accent : Theme.ink
                                        font.family: Theme.fontBody
                                        font.pixelSize: 14
                                        font.weight: aTrackRow.isCurrent ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        visible: modelData.album && modelData.album.length > 0
                                        width: parent.width
                                        text: modelData.album || ""
                                        color: Theme.muted
                                        font.family: Theme.fontBody
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    text: modelData.durationText || "0:00"
                                    color: Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
                                    horizontalAlignment: Text.AlignRight
                                    Layout.preferredWidth: 54
                                }
                            }

                            MouseArea {
                                id: atrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var paths = []
                                    for (var i = 0; i < root.selectedGroupTracks.length; ++i) {
                                        paths.push(root.selectedGroupTracks[i].path)
                                    }
                                    root.playTracks(paths, index)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // INDIVIDUAL ALBUM PAGE (Spotify-inspired Tinted Cover Hero + Play + Table)
            // =================================================================
            ColumnLayout {
                visible: root.selectedGroupKind === "album"
                Layout.fillWidth: true
                spacing: 22

                // Adaptive-Tinted Album Hero Card
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: mainCol.width >= 680 ? 252 : 212

                    Rectangle {
                        id: albumHeroMask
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
                            maskSource: albumHeroMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "#1F2227"
                        }

                        // Soft blurred album art ambient color wash (matches Spotify album header tint)
                        Image {
                            id: albumBgSource
                            anchors.fill: parent
                            source: root.selectedGroupKind === "album" ? root.selectedGroupThumb : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: false
                            layer.enabled: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: albumBgSource
                            visible: albumBgSource.status === Image.Ready
                            blurEnabled: true
                            blurMax: 64
                            blur: 1.0
                            saturation: 0.15
                            opacity: 0.58
                        }

                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#32101216" }
                                GradientStop { position: 1.0; color: "#C814161A" }
                            }
                        }
                    }

                    // Crisp glass specular rim
                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusHero
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.isDark ? "#28FFFFFF" : "#B4FFFFFF"
                        z: 4
                    }

                    // Floating frosted Back button (top-left)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 16
                        width: 36
                        height: 36
                        radius: 18
                        z: 6
                        color: albBackArea.pressed ? "#AA16171B" : (albBackArea.containsMouse ? "#8A16171B" : "#62141518")
                        border.width: 1
                        border.color: "#38FFFFFF"
                        scale: albBackArea.pressed ? 0.92 : 1.0
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }

                        IconGlyph {
                            anchors.centerIn: parent
                            name: "back"
                            width: 16
                            height: 16
                            color: "#FFFFFF"
                        }
                        MouseArea {
                            id: albBackArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clearGroup()
                        }
                    }

                    // Main Album Cover + Metadata Row
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 24
                        anchors.rightMargin: 24
                        anchors.bottomMargin: 22
                        spacing: 24
                        z: 5

                        // Square Rounded Album Cover with soft elevation shadow
                        Item {
                            readonly property int artSz: mainCol.width >= 680 ? 164 : 126
                            Layout.preferredWidth: artSz
                            Layout.preferredHeight: artSz

                            MultiEffect {
                                anchors.fill: albCoverShadowSrc
                                source: albCoverShadowSrc
                                shadowEnabled: true
                                shadowColor: "#AA000000"
                                shadowBlur: 0.78
                                shadowVerticalOffset: 10
                                shadowOpacity: 0.65
                            }

                            Rectangle {
                                id: albCoverShadowSrc
                                anchors.fill: parent
                                radius: 10
                                color: "#1A1B1F"
                                visible: false
                                layer.enabled: true
                            }

                            Rectangle {
                                id: albCoverMask
                                anchors.fill: parent
                                radius: 10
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
                                    maskSource: albCoverMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    color: "#282A30"
                                }

                                Image {
                                    id: albCoverImg
                                    anchors.fill: parent
                                    source: root.selectedGroupKind === "album" ? root.selectedGroupThumb : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                    mipmap: true
                                }

                                IconGlyph {
                                    anchors.centerIn: parent
                                    visible: albCoverImg.status !== Image.Ready
                                    name: "music"
                                    duotone: true
                                    width: 44; height: 44
                                    color: "#88FFFFFF"
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: "transparent"
                                border.width: 1
                                border.color: "#2CFFFFFF"
                            }
                        }

                        // Right Column: "Album" label + Huge Bold Title + Artist Avatar & Track/Duration Stats
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignBottom
                            spacing: 8

                            Text {
                                text: "Album"
                                color: "#D6DAE4"
                                font.family: Theme.fontBody
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.selectedGroupTitle
                                color: "#FFFFFF"
                                font.family: Theme.fontDisplay
                                font.pixelSize: mainCol.width >= 780 ? 40 : 26
                                font.weight: Font.ExtraBold
                                font.letterSpacing: -0.8
                                elide: Text.ElideRight
                                maximumLineCount: 2
                                wrapMode: Text.WordWrap
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                spacing: 8

                                // Tiny circular real artist portrait
                                Item {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24

                                    Rectangle {
                                        id: albArtChipMask
                                        anchors.fill: parent
                                        radius: 12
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
                                            maskSource: albArtChipMask
                                            maskThresholdMin: 0.5
                                            maskSpreadAtMin: 1.0
                                        }

                                        Rectangle { anchors.fill: parent; color: "#32343C" }

                                        Image {
                                            anchors.fill: parent
                                            source: root.selectedGroupKind === "album"
                                                ? (mediaVisuals.artistRevision >= 0
                                                    ? mediaVisuals.artistAvatarUrl(root.selectedGroupArtist, root.selectedGroupThumb)
                                                    : root.selectedGroupThumb)
                                                : ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                            smooth: true
                                            mipmap: true
                                        }
                                    }
                                }

                                // Clickable Artist Name -> navigates cleanly to Artist Page
                                Text {
                                    text: root.selectedGroupArtist
                                    color: "#FFFFFF"
                                    font.family: Theme.fontBody
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    font.underline: albArtistLinkArea.containsMouse

                                    MouseArea {
                                        id: albArtistLinkArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openArtist(root.selectedGroupArtist, root.selectedGroupThumb)
                                    }
                                }

                                Text {
                                    text: "·  " + root.selectedGroupTracks.length
                                        + (root.selectedGroupTracks.length === 1 ? " song" : " songs")
                                        + (root.selectedGroupTotalDuration > 0
                                            ? (", " + root.formatAlbumDuration(root.selectedGroupTotalDuration))
                                            : "")
                                    color: "#CFD3DE"
                                    font.family: Theme.fontBody
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                // Clean Action Strip: Big Circular Play / Pause button only (matching Screenshot 2)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        radius: 26
                        color: albumPlayArea.containsMouse ? Theme.accentHover : Theme.accent
                        border.width: 1
                        border.color: "#34FFFFFF"
                        scale: albumPlayArea.pressed ? 0.93 : (albumPlayArea.containsMouse ? 1.04 : 1.0)
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        IconGlyph {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: root.isCurrentGroupPlaying ? 0 : 2
                            name: root.isCurrentGroupPlaying ? "pause" : "play"
                            width: 22
                            height: 22
                            color: Theme.onAccent
                        }
                        MouseArea {
                            id: albumPlayArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.playOrToggleGroup()
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Album Track Table Header (# | Title | Clock)
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 16
                        Layout.bottomMargin: 4
                        spacing: 14

                        Text {
                            text: "#"
                            color: Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            Layout.preferredWidth: 22
                        }

                        Text {
                            text: "Title"
                            color: Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            Layout.fillWidth: true
                        }

                        Item {
                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 16
                            IconGlyph {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                name: "clock"
                                width: 15
                                height: 15
                                strokeWidth: 1.65
                                color: Theme.muted
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 6
                        height: 1
                        color: Theme.hairline
                    }

                    // Album Track Rows (Index + Stacked Title/Artist + Duration)
                    Repeater {
                        model: root.selectedGroupKind === "album" ? root.selectedGroupTracks : []
                        delegate: Rectangle {
                            id: albTrackRow
                            readonly property bool isCurrent: mpv.currentPath === modelData.path
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            radius: Theme.radiusControl
                            color: isCurrent
                                ? Theme.panelActive
                                : (albTrArea.containsMouse ? Theme.panelHover : "transparent")
                            Behavior on color { ColorAnimation { duration: 100 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 16
                                spacing: 14

                                Item {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    IconGlyph {
                                        visible: albTrackRow.isCurrent || albTrArea.containsMouse
                                        anchors.centerIn: parent
                                        name: albTrackRow.isCurrent && !mpv.paused ? "pause" : "play"
                                        width: 13; height: 13
                                        color: albTrackRow.isCurrent ? Theme.accent : Theme.ink
                                    }
                                    Text {
                                        visible: !albTrackRow.isCurrent && !albTrArea.containsMouse
                                        anchors.centerIn: parent
                                        text: String(index + 1)
                                        color: Theme.muted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 13
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        width: parent.width
                                        text: modelData.title
                                        color: albTrackRow.isCurrent ? Theme.accent : Theme.ink
                                        font.family: Theme.fontBody
                                        font.pixelSize: 14
                                        font.weight: albTrackRow.isCurrent ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        width: parent.width
                                        text: modelData.artist || root.selectedGroupArtist || "Unknown artist"
                                        color: Theme.muted
                                        font.family: Theme.fontBody
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                    }
                                }

                                Text {
                                    text: modelData.durationText || "0:00"
                                    color: Theme.muted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 13
                                    horizontalAlignment: Text.AlignRight
                                    Layout.preferredWidth: 54
                                }
                            }

                            MouseArea {
                                id: albTrArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    var paths = []
                                    for (var i = 0; i < root.selectedGroupTracks.length; ++i) {
                                        paths.push(root.selectedGroupTracks[i].path)
                                    }
                                    root.playTracks(paths, index)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // EMPTY STATE
            // =================================================================
            Rectangle {
                visible: !root.inDetailPage && mediaLib.musicTracks.length === 0
                Layout.fillWidth: true
                Layout.preferredHeight: 200
                radius: Theme.radiusHero
                color: Theme.panel
                border.width: 1
                border.color: Theme.hairline

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 12
                    IconGlyph { Layout.alignment: Qt.AlignHCenter; name: "music"; duotone: true; width: 34; height: 34; color: Theme.muted }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No music found"
                        color: Theme.ink
                        font.family: Theme.fontDisplay
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Add your music folder to browse songs, albums, and artists with gapless playback."
                        color: Theme.muted
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                    }
                }
            }

            // =================================================================
            // SONGS TAB LIST
            // =================================================================
            ColumnLayout {
                visible: !root.inDetailPage && root.subTab === "songs" && mediaLib.musicTracks.length > 0
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: mediaLib.musicTracks
                    delegate: Rectangle {
                        id: trackRow
                        readonly property bool isCurrent: mpv.currentPath === modelData.path
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: Theme.radiusControl
                        color: isCurrent
                            ? Theme.panelActive
                            : (trArea.containsMouse ? Theme.panelHover : (index % 2 === 0 ? Theme.rowAlt : "transparent"))

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 14

                            Item {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                IconGlyph {
                                    visible: trackRow.isCurrent || trArea.containsMouse
                                    anchors.centerIn: parent
                                    name: trackRow.isCurrent && !mpv.paused ? "pause" : "play"
                                    width: 13; height: 13
                                    color: trackRow.isCurrent ? Theme.accent : Theme.ink
                                }
                                Text {
                                    visible: !trackRow.isCurrent && !trArea.containsMouse
                                    anchors.centerIn: parent
                                    text: String(index + 1)
                                    color: Theme.subtle
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                }
                            }

                            Text {
                                text: modelData.title
                                color: trackRow.isCurrent ? Theme.accent : Theme.inkSoft
                                font.family: Theme.fontBody
                                font.pixelSize: 14
                                font.weight: trackRow.isCurrent ? Font.Medium : Font.Normal
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.minimumWidth: 120
                            }

                            Text {
                                text: modelData.artist || "Unknown artist"
                                color: Theme.muted
                                font.family: Theme.fontBody
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                Layout.preferredWidth: mainCol.width >= 680 ? 150 : 115
                            }

                            Text {
                                visible: mainCol.width >= 680
                                text: modelData.album || "Unknown album"
                                color: Theme.muted
                                font.family: Theme.fontBody
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                Layout.preferredWidth: 150
                            }

                            Text {
                                text: modelData.durationText || "0:00"
                                color: Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: 52
                            }
                        }

                        MouseArea {
                            id: trArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var paths = []
                                var list = mediaLib.musicTracks
                                for (var i = 0; i < list.length; ++i) paths.push(list[i].path)
                                root.playTracks(paths, index)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // ALBUMS TAB GRID
            // =================================================================
            Flow {
                visible: !root.inDetailPage && root.subTab === "albums" && mediaLib.musicAlbums.length > 0
                Layout.fillWidth: true
                spacing: 18

                Repeater {
                    model: mediaLib.musicAlbums
                    delegate: MediaCard {
                        readonly property int cols: Math.max(3, Math.floor((mainCol.width + 18) / 192))
                        width: Math.floor((mainCol.width - (cols - 1) * 18) / cols)
                        square: true
                        title: modelData.album
                        subtitle: modelData.artist
                        badge: modelData.trackCount + (modelData.trackCount === 1 ? " song" : " songs")
                        thumbSource: modelData.thumbUrl
                        onClicked: root.openAlbum(modelData.album, modelData.artist, modelData.thumbUrl)
                        onQueueClicked: {
                            var tracks = mediaLib.getTracksForAlbum(modelData.album)
                            for (var i = 0; i < tracks.length; ++i) root.enqueueTrack(tracks[i].path)
                        }
                    }
                }
            }

            // =================================================================
            // ARTISTS TAB GRID (Real Artist Portraits with Album Art Fallback)
            // =================================================================
            Flow {
                visible: !root.inDetailPage && root.subTab === "artists" && mediaLib.musicArtists.length > 0
                Layout.fillWidth: true
                spacing: 16

                Repeater {
                    model: mediaLib.musicArtists
                    delegate: Rectangle {
                        readonly property int cols: Math.max(2, Math.floor((mainCol.width + 16) / 260))
                        width: Math.floor((mainCol.width - (cols - 1) * 16) / cols)
                        height: 76
                        radius: Theme.radiusCard
                        color: artArea.containsMouse ? Theme.panelHover : Theme.panel
                        border.width: 1
                        border.color: Theme.hairline
                        Behavior on color { ColorAnimation { duration: 110 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 14

                            Item {
                                Layout.preferredWidth: 50
                                Layout.preferredHeight: 50

                                Rectangle {
                                    id: artistMask
                                    anchors.fill: parent
                                    radius: 25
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
                                        maskSource: artistMask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1.0
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: Theme.panelActive
                                    }

                                    Image {
                                        id: artistImg
                                        anchors.fill: parent
                                        source: mediaVisuals.artistRevision >= 0
                                            ? mediaVisuals.artistAvatarUrl(modelData.artist, modelData.thumbUrl)
                                            : modelData.thumbUrl
                                        fillMode: Image.PreserveAspectCrop
                                        verticalAlignment: (sourceSize.width > 0 && sourceSize.height > sourceSize.width * 1.15)
                                            ? Image.AlignTop : Image.AlignVCenter
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        mipmap: true
                                    }

                                    IconGlyph {
                                        anchors.centerIn: parent
                                        visible: artistImg.status !== Image.Ready
                                        name: "music"
                                        duotone: true
                                        width: 21; height: 21
                                        color: Theme.muted
                                    }
                                }

                                // Crisp frosted circular glass rim around real artist portrait
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 25
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Theme.isDark ? "#28FFFFFF" : "#CCFFFFFF"
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 3
                                Text {
                                    width: parent.width
                                    text: modelData.artist
                                    color: Theme.ink
                                    font.family: Theme.fontBody
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.albumCount + (modelData.albumCount === 1 ? " album, " : " albums, ")
                                        + modelData.trackCount + (modelData.trackCount === 1 ? " song" : " songs")
                                    color: Theme.muted
                                    font.family: Theme.fontBody
                                    font.pixelSize: 12
                                }
                            }
                        }

                        MouseArea {
                            id: artArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.openArtist(modelData.artist, modelData.thumbUrl)
                        }
                    }
                }
            }
        }
    }
}
