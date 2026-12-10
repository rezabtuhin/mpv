import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 48

    property string subTab: "folders" // "folders" | "all"
    property int slideDir: 1
    property string openedFolderPath: ""
    property string openedFolderName: ""
    property var folderVideos: []

    signal playMedia(string path, real resumePos)
    signal enqueueMedia(string path)
    signal addFolderRequested()

    function switchTab(nextTab) {
        if (nextTab === subTab && openedFolderPath.length === 0) return
        slideDir = (nextTab === "all") ? 1 : -1
        subTab = nextTab
        openedFolderPath = ""
        openedFolderName = ""
        folderVideos = []
        root.contentY = 0
        videoTabAnim.restart()
    }

    function openFolder(dirPath, name) {
        slideDir = 1
        openedFolderPath = dirPath
        openedFolderName = name
        folderVideos = mediaLib.getVideosInFolder(dirPath)
        root.contentY = 0
        videoTabAnim.restart()
    }

    function closeFolder() {
        var wasOpen = openedFolderPath.length > 0
        openedFolderPath = ""
        openedFolderName = ""
        folderVideos = []
        if (wasOpen) {
            slideDir = -1
            root.contentY = 0
            videoTabAnim.restart()
        }
    }

    ParallelAnimation {
        id: videoTabAnim
        NumberAnimation {
            target: videoTabBody
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 210
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: videoTabShift
            property: "x"
            from: root.slideDir * 20
            to: 0
            duration: 220
            easing.type: Easing.OutCubic
        }
    }

    Connections {
        target: mediaLib
        function onLibraryChanged() {
            if (root.openedFolderPath.length > 0) {
                root.folderVideos = mediaLib.getVideosInFolder(root.openedFolderPath)
            }
        }
    }

    ColumnLayout {
        id: mainCol
        width: root.width - Theme.pagePadding * 2
        x: Theme.pagePadding
        y: 22
        spacing: 22

        // Row 1: Page Title + Add Folder
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Text {
                text: "Videos"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 28
                font.weight: Font.Bold
            }

            Item { Layout.fillWidth: true }

            // Add folder button
            Rectangle {
                Layout.preferredWidth: afRow.implicitWidth + 24
                Layout.preferredHeight: 36
                radius: Theme.radiusControl
                color: afArea.containsMouse ? Theme.panelHover : Theme.panel
                border.width: 1
                border.color: Theme.hairline

                RowLayout {
                    id: afRow
                    anchors.centerIn: parent
                    spacing: 8
                    IconGlyph { name: "folder-plus"; width: 15; height: 15; color: Theme.inkSoft }
                    Text {
                        text: "Add folder"
                        color: Theme.ink
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: afArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.addFolderRequested()
                }
            }
        }

        // Row 2: Segmented Tabs (Folders / All) + Sort Selector
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: -6
            spacing: 16

            SegmentedTabs {
                currentId: root.subTab
                tabs: [
                    { id: "folders", label: "Folders" },
                    { id: "all", label: "All" }
                ]
                onSelected: (tabId) => root.switchTab(tabId)
            }

            Item { Layout.fillWidth: true }

            // Sort selector (when viewing all videos)
            Row {
                visible: root.subTab === "all"
                spacing: 6
                Repeater {
                    model: [
                        { id: "title", label: "Title" },
                        { id: "recent", label: "Recent" },
                        { id: "duration", label: "Duration" }
                    ]
                    delegate: Rectangle {
                        width: sortLbl.implicitWidth + 16
                        height: 30
                        radius: Theme.radiusControl
                        color: mediaLib.videoSort === modelData.id ? Theme.panelActive : (sArea.containsMouse ? Theme.panelHover : "transparent")
                        Text {
                            id: sortLbl
                            anchors.centerIn: parent
                            text: modelData.label
                            color: mediaLib.videoSort === modelData.id ? Theme.ink : Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: sArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaLib.videoSort = modelData.id
                        }
                    }
                }
            }
        }

        // Animated Tab Content Container
        ColumnLayout {
            id: videoTabBody
            Layout.fillWidth: true
            spacing: 22
            transform: Translate { id: videoTabShift; x: 0 }

        // Breadcrumb when inside a folder
        RowLayout {
            visible: root.subTab === "folders" && root.openedFolderPath.length > 0
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 30; Layout.preferredHeight: 30; radius: Theme.radiusControl
                color: fbArea.containsMouse ? Theme.panelHover : Theme.panel
                border.width: 1; border.color: Theme.hairline
                IconGlyph { anchors.centerIn: parent; name: "back"; width: 14; height: 14; color: Theme.ink }
                MouseArea {
                    id: fbArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeFolder()
                }
            }

            Text {
                text: root.openedFolderName
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }

            Text {
                text: "(" + root.folderVideos.length + ")"
                color: Theme.muted
                font.family: Theme.fontBody
                font.pixelSize: 14
            }
        }

        // Empty state
        Rectangle {
            visible: mediaLib.videoItems.length === 0
            Layout.fillWidth: true
            Layout.preferredHeight: 200
            radius: Theme.radiusHero
            color: Theme.panel
            border.width: 1
            border.color: Theme.hairline

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 12
                IconGlyph { Layout.alignment: Qt.AlignHCenter; name: "videos"; width: 32; height: 32; color: Theme.subtle }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No videos indexed yet"
                    color: Theme.ink
                    font.family: Theme.fontDisplay
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Add a folder containing movies or clips to browse them with thumbnails."
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                }
            }
        }

        // VIEW A: Video Folders Grid
        Flow {
            visible: root.subTab === "folders" && root.openedFolderPath.length === 0 && mediaLib.videoFolders.length > 0
            Layout.fillWidth: true
            spacing: 16

            Repeater {
                model: mediaLib.videoFolders
                delegate: MediaCard {
                    readonly property int cols: Math.max(2, Math.floor((mainCol.width + 16) / 256))
                    width: Math.floor((mainCol.width - (cols - 1) * 16) / cols)
                    title: modelData.name
                    subtitle: modelData.count === 1 ? "1 video" : (modelData.count + " videos")
                    badge: String(modelData.count)
                    thumbSource: modelData.thumbUrl
                    isFolder: true
                    onClicked: root.openFolder(modelData.dirPath, modelData.name)
                }
            }
        }

        // VIEW B: Videos inside Opened Folder OR All Videos
        Flow {
            visible: (root.subTab === "all" && mediaLib.videoItems.length > 0)
                  || (root.subTab === "folders" && root.openedFolderPath.length > 0)
            Layout.fillWidth: true
            spacing: 16

            Repeater {
                model: root.subTab === "all" ? mediaLib.videoItems : root.folderVideos
                delegate: MediaCard {
                    readonly property int cols: Math.max(2, Math.floor((mainCol.width + 16) / 256))
                    width: Math.floor((mainCol.width - (cols - 1) * 16) / cols)
                    title: modelData.title
                    subtitle: modelData.width > 0 ? (modelData.height + "p") : ""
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
}
