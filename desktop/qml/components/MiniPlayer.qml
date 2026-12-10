import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property alias videoSlotItem: videoSlot
    signal expandRequested()
    signal queueRequested()
    signal fullscreenRequested()

    height: Theme.miniPlayerHeight
    radius: Theme.radiusHero
    color: Theme.panel
    border.width: 1
    border.color: Theme.hairline
    Behavior on color { ColorAnimation { duration: 150 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 14
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 14

        // Live video preview slot (Main.qml docks the single MpvVideoItem right on top of this!)
        // or Album art when playing audio-only
        Rectangle {
            id: videoSlot
            Layout.preferredWidth: mpv.hasVideo ? 110 : 62
            Layout.preferredHeight: 62
            radius: Theme.radiusControl
            color: mpv.hasVideo ? "#0A0B0D" : Theme.panelActive
            clip: true

            Image {
                anchors.fill: parent
                visible: !mpv.hasVideo
                source: mediaLib.thumbUrl(mpv.currentPath)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            IconGlyph {
                anchors.centerIn: parent
                visible: !mpv.hasVideo
                name: "music"
                width: 24
                height: 24
                color: Theme.subtle
            }

            // Expand-to-theater hover badge
            Rectangle {
                anchors.fill: parent
                color: "#66000000"
                opacity: slotArea.containsMouse ? 1.0 : 0.0
                z: 5
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                IconGlyph {
                    anchors.centerIn: parent
                    name: "chevron-up"
                    width: 22
                    height: 22
                    color: "#FFFFFF"
                }
            }

            MouseArea {
                id: slotArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expandRequested()
            }
        }

        // Center column: title + seekbar + transport controls
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4

            // Title & artist/filename line
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                readonly property var trackMeta: mpv.currentPath.length > 0 ? mediaLib.mediaInfoFor(mpv.currentPath) : ({})
                readonly property real effectiveDuration: mpv.duration > 0 ? mpv.duration : (trackMeta.duration || 0)

                Text {
                    text: mpv.tagTitle || parent.trackMeta.title || mpv.mediaTitle || "Playing"
                    color: Theme.ink
                    font.family: Theme.fontBody
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: mpv.formatTime(mpv.position) + " / " + mpv.formatTime(parent.effectiveDuration)
                    color: Theme.muted
                    font.family: Theme.fontMono
                    font.pixelSize: 12
                }
            }

            // Interactive scrub bar
            Item {
                id: scrubBar
                Layout.fillWidth: true
                Layout.preferredHeight: 14

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: scrubArea.containsMouse ? 5 : 3
                    radius: height / 2
                    color: Theme.hairlineStrong
                    Behavior on height { NumberAnimation { duration: 100 } }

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
                }

                Rectangle {
                    visible: mpv.duration > 0 && (scrubArea.containsMouse || scrubArea.pressed)
                    width: 12
                    height: 12
                    radius: 6
                    color: Theme.isDark ? "#FFFFFF" : Theme.panel
                    border.width: Theme.isDark ? 0 : 2
                    border.color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - width,
                        (mpv.duration > 0 ? (mpv.position / mpv.duration) : 0) * parent.width - width / 2))
                }

                MouseArea {
                    id: scrubArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    function seekAt(mx) {
                        if (mpv.duration > 0) {
                            mpv.seekAbsolute(Math.max(0, Math.min(1, mx / width)) * mpv.duration)
                        }
                    }
                    onPressed: (mouse) => seekAt(mouse.x)
                    onPositionChanged: (mouse) => { if (pressed) seekAt(mouse.x) }
                }
            }

            // Bottom transport row
            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                MiniBtn { iconName: "prev"; onClicked: mpv.previous() }
                MiniBtn {
                    iconName: mpv.paused ? "play" : "pause"
                    iconSize: 16
                    onClicked: mpv.togglePause()
                }
                MiniBtn { iconName: "next"; onClicked: mpv.next() }

                Text {
                    visible: mpv.artist.length > 0
                    text: mpv.artist + (mpv.album.length > 0 ? "  —  " + mpv.album : "")
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    Layout.leftMargin: 8
                    Layout.fillWidth: true
                }
                Item { visible: mpv.artist.length === 0; Layout.fillWidth: true }

                // Volume control
                MiniBtn {
                    iconName: mpv.muted || mpv.volume === 0 ? "volume-mute" : (mpv.volume < 50 ? "volume-low" : "volume")
                    onClicked: mpv.toggleMute()
                }

                Item {
                    Layout.preferredWidth: 74
                    Layout.preferredHeight: 16
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 3
                        radius: 2
                        color: Theme.hairlineStrong
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            radius: 2
                            color: mpv.muted ? Theme.subtle : Theme.inkSoft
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

                MiniBtn {
                    iconName: "shuffle"
                    active: mpv.shuffled
                    onClicked: mpv.toggleShuffle()
                }
                MiniBtn {
                    iconName: "repeat"
                    active: mpv.loopMode !== "off"
                    onClicked: mpv.cycleLoopMode()
                }
                MiniBtn { iconName: "queue"; onClicked: root.queueRequested() }
                MiniBtn { iconName: "fullscreen"; onClicked: root.fullscreenRequested() }
            }
        }
    }

    component MiniBtn: Rectangle {
        property string iconName: ""
        property int iconSize: 14
        property bool active: false
        signal clicked()

        width: 28
        height: 24
        radius: Theme.radiusControl
        color: btnArea.containsMouse ? Theme.panelHover : "transparent"
        scale: btnArea.pressed ? 0.90 : 1.0
        Behavior on color { ColorAnimation { duration: 100 } }
        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        IconGlyph {
            anchors.centerIn: parent
            name: parent.iconName
            width: parent.iconSize
            height: parent.iconSize
            color: parent.active ? Theme.accent : (btnArea.containsMouse ? Theme.ink : Theme.inkSoft)
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}
