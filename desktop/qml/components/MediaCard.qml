import QtQuick
import QtQuick.Effects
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
    readonly property bool hovered: cardArea.containsMouse || queueBtnArea.containsMouse
    implicitWidth: square ? 176 : 244
    implicitHeight: mediaHeight + 52

    MouseArea {
        id: cardArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Media thumbnail container (true GPU-masked rounded corners + crisp inner specular rim)
        Item {
            id: thumbBox
            width: root.width
            height: root.mediaHeight

            // Sibling rounded alpha mask (keeps all zoomed images & overlays strictly inside radius)
            Rectangle {
                id: thumbMask
                anchors.fill: parent
                radius: Theme.radiusCard
                color: "#FFFFFF"
                antialiasing: true
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            // Masked visual stack
            Item {
                id: thumbClipped
                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: thumbMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.panel
                }

                Image {
                    id: img
                    anchors.fill: parent
                    source: root.thumbSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                    mipmap: true
                    visible: status === Image.Ready
                    scale: root.hovered ? 1.032 : 1.0
                    Behavior on scale { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                }

                // Fallback glyph when thumbnail hasn't generated or folder is empty
                Item {
                    anchors.fill: parent
                    visible: img.status !== Image.Ready
                    IconGlyph {
                        anchors.centerIn: parent
                        name: root.isFolder ? "folder" : (root.square ? "music" : "videos")
                        duotone: true
                        width: 36
                        height: 36
                        color: Theme.isDark ? "#888890" : "#5A5E6A"
                    }
                }

                // Subtle dark hover veil + macOS Liquid Glass Play button
                Rectangle {
                    anchors.fill: parent
                    color: "#4A000000"
                    opacity: root.hovered ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 46
                        height: 46
                        radius: 23
                        color: Theme.accent
                        border.width: 1
                        border.color: "#44FFFFFF"
                        scale: cardArea.pressed ? 0.90 : (root.hovered ? 1.0 : 0.84)
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                        IconGlyph {
                            anchors.centerIn: parent
                            anchors.horizontalCenterOffset: root.isPlaying ? 0 : 1.5
                            name: root.isPlaying ? "pause" : "play"
                            width: 18
                            height: 18
                            color: Theme.onAccent
                        }
                    }
                }

                // Frosted duration / item count capsule badge (bottom-right)
                Rectangle {
                    visible: root.badge.length > 0
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 8
                    anchors.bottomMargin: root.progress > 0.01 ? 15 : 8
                    width: badgeText.implicitWidth + 14
                    height: 21
                    radius: 7
                    color: "#B814161B"
                    border.width: 1
                    border.color: "#24FFFFFF"

                    Text {
                        id: badgeText
                        anchors.centerIn: parent
                        text: root.badge
                        color: "#F5F5F7"
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }

                // Inset macOS capsule resume progress bar
                Rectangle {
                    visible: root.progress > 0.01
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    anchors.bottomMargin: 7
                    height: 4
                    radius: 2
                    color: "#52FFFFFF"

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: 2
                        width: parent.width * Math.min(1.0, Math.max(0.0, root.progress))
                        color: Theme.accent
                    }
                }
            }

            // Frosted circular Queue quick-add button on hover (top-right, non-folder)
            Rectangle {
                visible: !root.isFolder && opacity > 0.01
                opacity: root.hovered ? 1.0 : 0.0
                scale: queueBtnArea.pressed ? 0.90 : 1.0
                Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                Behavior on scale { NumberAnimation { duration: 90 } }
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: 28
                height: 28
                radius: 14
                z: 9
                color: queueBtnArea.containsMouse ? "#DD282B34" : "#B814161B"
                border.width: 1
                border.color: "#28FFFFFF"
                Behavior on color { ColorAnimation { duration: 100 } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: "plus"
                    width: 14
                    height: 14
                    color: "#FFFFFF"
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

            // Crisp translucent inner specular rim on top of masked artwork
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: "transparent"
                border.width: 1
                border.color: root.hovered
                    ? (Theme.isDark ? "#40FFFFFF" : "#E0FFFFFF")
                    : (Theme.isDark ? "#20FFFFFF" : "#96FFFFFF")
                Behavior on border.color { ColorAnimation { duration: Theme.animFast } }
                z: 8
            }
        }

        // Clean Apple-style title & subtitle
        Column {
            width: root.width
            spacing: 2

            Text {
                width: parent.width
                text: root.title
                color: Theme.ink
                font.family: Theme.fontBody
                font.pixelSize: 13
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
}
