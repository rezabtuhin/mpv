import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 48

    signal playMedia(string path, real resumePos)
    signal enqueueMedia(string path)
    signal openFileRequested()
    signal openUrlRequested()
    signal addFolderRequested(string kind)

    readonly property var heroItem: mediaLib.continueWatching.length > 0
        ? mediaLib.continueWatching[0]
        : (mediaLib.recentItems.length > 0 ? mediaLib.recentItems[0] : null)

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
        Rectangle {
            visible: root.heroItem !== null
            Layout.fillWidth: true
            Layout.preferredHeight: 276
            radius: Theme.radiusHero
            color: Theme.panel
            border.width: 1
            border.color: Theme.hairline
            clip: true

            Image {
                anchors.fill: parent
                source: root.heroItem ? root.heroItem.thumbUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            // Left-to-right cinema scrim so left-aligned hero typography is effortlessly legible
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#F2101114" }
                    GradientStop { position: 0.48; color: "#CC101114" }
                    GradientStop { position: 1.0; color: "#44101114" }
                }
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: "#D9101114" }
                }
            }

            ColumnLayout {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 28
                anchors.bottomMargin: 26
                width: Math.min(540, parent.width - 56)
                spacing: 12

                Text {
                    text: root.heroItem && root.heroItem.progress > 0.02
                        ? ("Continue watching  —  " + root.heroItem.lastPositionText + " of " + root.heroItem.durationText)
                        : "Ready to play"
                    color: Theme.inkSoft
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Text {
                    Layout.fillWidth: true
                    text: root.heroItem ? root.heroItem.title : ""
                    color: "#FFFFFF"
                    font.family: Theme.fontDisplay
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                    maximumLineCount: 2
                    wrapMode: Text.WordWrap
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
                        Layout.preferredWidth: playHeroRow.implicitWidth + 30
                        Layout.preferredHeight: 40
                        radius: Theme.radiusControl
                        color: heroPlayArea.containsMouse ? Theme.accentHover : Theme.accent

                        RowLayout {
                            id: playHeroRow
                            anchors.centerIn: parent
                            spacing: 8
                            IconGlyph { name: "play"; width: 14; height: 14; color: "#FFFFFF" }
                            Text {
                                text: root.heroItem && root.heroItem.progress > 0.02 ? "Resume" : "Play now"
                                color: "#FFFFFF"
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
                                    root.playMedia(root.heroItem.path,
                                        appSettings.resumePlayback ? root.heroItem.lastPosition : 0)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: addQRow.implicitWidth + 24
                        Layout.preferredHeight: 40
                        radius: Theme.radiusControl
                        color: heroQArea.containsMouse ? "#38FFFFFF" : "#22FFFFFF"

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

            Text {
                text: "Continue watching"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 19
                font.weight: Font.DemiBold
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
                        onClicked: root.playMedia(modelData.path,
                            appSettings.resumePlayback ? modelData.lastPosition : 0)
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

            Text {
                text: "Recent"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 19
                font.weight: Font.DemiBold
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
                        onClicked: root.playMedia(modelData.path,
                            appSettings.resumePlayback ? modelData.lastPosition : 0)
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

        Layout.preferredWidth: hbRow.implicitWidth + 24
        Layout.preferredHeight: 36
        radius: Theme.radiusControl
        color: primary
            ? (hbArea.containsMouse ? Theme.accentHover : Theme.accent)
            : (hbArea.containsMouse ? Theme.panelHover : Theme.panel)
        border.width: primary ? 0 : 1
        border.color: Theme.hairline

        RowLayout {
            id: hbRow
            anchors.centerIn: parent
            spacing: 8
            IconGlyph {
                name: parent.parent.iconName
                width: 14
                height: 14
                color: parent.parent.primary ? "#FFFFFF" : Theme.inkSoft
            }
            Text {
                text: parent.parent.label
                color: parent.parent.primary ? "#FFFFFF" : Theme.ink
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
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
