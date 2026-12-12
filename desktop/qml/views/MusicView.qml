import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 48

    property string subTab: "songs" // "songs" | "albums" | "artists"
    property int slideDir: 1
    property string selectedGroupTitle: ""
    property var selectedGroupTracks: []

    signal playTracks(var paths, int startIndex)
    signal enqueueTrack(string path)
    signal shuffleAllMusic()
    signal addFolderRequested()

    function tabOrder(tabId) {
        if (tabId === "albums") return 1
        if (tabId === "artists") return 2
        return 0
    }

    function switchTab(nextTab) {
        if (nextTab === subTab && selectedGroupTitle.length === 0) return
        slideDir = tabOrder(nextTab) >= tabOrder(subTab) ? 1 : -1
        subTab = nextTab
        selectedGroupTitle = ""
        selectedGroupTracks = []
        root.contentY = 0
        musicTabAnim.restart()
    }

    function openAlbum(albumName) {
        slideDir = 1
        selectedGroupTitle = albumName
        selectedGroupTracks = mediaLib.getTracksForAlbum(albumName)
        root.contentY = 0
        musicTabAnim.restart()
    }

    function openArtist(artistName) {
        slideDir = 1
        selectedGroupTitle = artistName
        selectedGroupTracks = mediaLib.getTracksForArtist(artistName)
        root.contentY = 0
        musicTabAnim.restart()
    }

    function clearGroup() {
        var wasOpen = selectedGroupTitle.length > 0
        selectedGroupTitle = ""
        selectedGroupTracks = []
        if (wasOpen) {
            slideDir = -1
            root.contentY = 0
            musicTabAnim.restart()
        }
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
        y: 22
        spacing: 20

        // Row 1: Page Title + Actions
        RowLayout {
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

        // Row 2: Segmented Tabs (Songs / Albums / Artists) + Sort Selector
        RowLayout {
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

        // Animated Tab Content Container
        ColumnLayout {
            id: musicTabBody
            Layout.fillWidth: true
            spacing: 20
            transform: Translate { id: musicTabShift; x: 0 }

        // Drill-down back bar (Album or Artist detail)
        RowLayout {
            visible: root.selectedGroupTitle.length > 0
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 32; Layout.preferredHeight: 32; radius: 16
                color: gbArea.containsMouse ? Theme.capsuleHover : Theme.capsuleBg
                border.width: 1; border.color: Theme.capsuleBorder
                IconGlyph { anchors.centerIn: parent; name: "back"; width: 14; height: 14; color: Theme.ink }
                MouseArea { id: gbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clearGroup() }
            }
            Text {
                text: root.selectedGroupTitle
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 18
                font.weight: Font.DemiBold
            }
        }

        // Empty state
        Rectangle {
            visible: mediaLib.musicTracks.length === 0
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

        // SONGS LIST (or drilled-down album/artist track list)
        ColumnLayout {
            visible: (root.subTab === "songs" && mediaLib.musicTracks.length > 0) || root.selectedGroupTitle.length > 0
            Layout.fillWidth: true
            spacing: 2

            property var activeTracks: root.selectedGroupTitle.length > 0 ? root.selectedGroupTracks : mediaLib.musicTracks

            Repeater {
                model: parent.activeTracks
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
                            color: trackRow.isCurrent ? Theme.ink : Theme.inkSoft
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
                            var list = trackRow.parent.activeTracks
                            for (var i = 0; i < list.length; ++i) paths.push(list[i].path)
                            root.playTracks(paths, index)
                        }
                    }
                }
            }
        }

        // ALBUMS GRID
        Flow {
            visible: root.subTab === "albums" && root.selectedGroupTitle.length === 0 && mediaLib.musicAlbums.length > 0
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
                    onClicked: root.openAlbum(modelData.album)
                    onQueueClicked: {
                        var tracks = mediaLib.getTracksForAlbum(modelData.album)
                        for (var i = 0; i < tracks.length; ++i) root.enqueueTrack(tracks[i].path)
                    }
                }
            }
        }

        // ARTISTS GRID
        Flow {
            visible: root.subTab === "artists" && root.selectedGroupTitle.length === 0 && mediaLib.musicArtists.length > 0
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
                                text: modelData.albumCount + " albums, " + modelData.trackCount + " songs"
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
                        onClicked: root.openArtist(modelData.artist)
                    }
                }
            }
        }
        }
    }
}
