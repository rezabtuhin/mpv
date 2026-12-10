import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string title: ""
    property string subtitle: ""
    property string badge: ""
    property string thumbSource: ""
    property real progress: 0.0
    property bool square: false
    property bool isFolder: false
    property bool isPlaying: false

    signal clicked()
    signal queueClicked()

    readonly property real mediaHeight: square ? width : Math.round(width * 9 / 16)
    implicitWidth: square ? 176 : 244
    implicitHeight: mediaHeight + 54

    Column {
        anchors.fill: parent
        spacing: 8

        // Media thumbnail container
        Rectangle {
            id: thumbBox
            width: root.width
            height: root.mediaHeight
            radius: Theme.radiusCard
            color: Theme.panel
            border.width: 1
            border.color: cardArea.containsMouse ? Theme.hairlineStrong : Theme.hairline
            clip: true
            Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

            Image {
                id: img
                anchors.fill: parent
                source: root.thumbSource
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: status === Image.Ready
                scale: cardArea.containsMouse ? 1.035 : 1.0
                Behavior on scale { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
            }

            // Fallback glyph when thumbnail hasn't generated or folder is empty
            Item {
                anchors.fill: parent
                visible: img.status !== Image.Ready
                IconGlyph {
                    anchors.centerIn: parent
                    name: root.isFolder ? "folder" : (root.square ? "music" : "videos")
                    width: 34
                    height: 34
                    strokeWidth: 1.4
                    color: Theme.subtle
                }
            }

            // Subtle dark hover veil + Play button
            Rectangle {
                anchors.fill: parent
                color: "#55000000"
                opacity: cardArea.containsMouse ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                Rectangle {
                    anchors.centerIn: parent
                    width: 44
                    height: 44
                    radius: 22
                    color: Theme.accent
                    scale: cardArea.pressed ? 0.90 : (cardArea.containsMouse ? 1.0 : 0.84)
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                    IconGlyph {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: root.isPlaying ? 0 : 1.5
                        name: root.isPlaying ? "pause" : "play"
                        width: 18
                        height: 18
                        color: "#FFFFFF"
                    }
                }
            }

            // Duration / item count badge (bottom-right)
            Rectangle {
                visible: root.badge.length > 0
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 8
                anchors.bottomMargin: root.progress > 0.01 ? 11 : 8
                width: badgeText.implicitWidth + 12
                height: 20
                radius: Theme.radiusTrack
                color: "#CC0E0F12"

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: root.badge
                    color: Theme.ink
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            // Queue quick-add button on hover (top-right, non-folder)
            Rectangle {
                visible: !root.isFolder && opacity > 0.01
                opacity: cardArea.containsMouse ? 1.0 : 0.0
                scale: queueBtnArea.pressed ? 0.90 : 1.0
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                Behavior on scale { NumberAnimation { duration: 90 } }
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: 28
                height: 28
                radius: 14
                color: queueBtnArea.containsMouse ? Theme.panelActive : "#CC101114"
                Behavior on color { ColorAnimation { duration: 100 } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: "plus"
                    width: 14
                    height: 14
                    color: Theme.ink
                }

                MouseArea {
                    id: queueBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        root.queueClicked()
                    }
                }
            }

            // Resume progress bar at bottom edge (Theater Vermilion)
            Rectangle {
                visible: root.progress > 0.01
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 3
                color: "#55FFFFFF"

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * Math.min(1.0, Math.max(0.0, root.progress))
                    color: Theme.accent
                }
            }
        }

        // Clean left-aligned title & subtitle
        Column {
            width: root.width
            spacing: 2

            Text {
                width: parent.width
                text: root.title
                color: Theme.ink
                font.family: Theme.fontBody
                font.pixelSize: 14
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                visible: root.subtitle.length > 0
                width: parent.width
                text: root.subtitle
                color: Theme.muted
                font.family: Theme.fontBody
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: cardArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
