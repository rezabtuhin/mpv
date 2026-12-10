import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Rectangle {
    id: root
    property Window targetWindow: null
    property string titleText: "mpv"
    property bool showBackButton: false
    property bool transparentMode: false
    property bool isMaximized: targetWindow ? (targetWindow.visibility === Window.Maximized) : false

    signal backClicked()

    height: Theme.titleBarHeight
    color: transparentMode ? "transparent" : (targetWindow && !targetWindow.active ? Theme.chromeInactive : Theme.chrome)

    // Bottom hairline only in browse mode
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.hairline
        visible: !root.transparentMode
    }

    // Drag (after 5px threshold) & double-click maximize/restore region
    MouseArea {
        anchors.fill: parent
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
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 0
        spacing: 8

        // Back button (returns from Theater to Library or parent folder)
        Rectangle {
            visible: root.showBackButton
            Layout.preferredWidth: 32
            Layout.preferredHeight: 28
            radius: Theme.radiusControl
            color: backArea.containsMouse ? Theme.panelHover : "transparent"

            IconGlyph {
                anchors.centerIn: parent
                name: "back"
                width: 16
                height: 16
                color: Theme.ink
            }

            MouseArea {
                id: backArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.backClicked()
            }
        }

        // App logo icon
        Image {
            Layout.leftMargin: root.showBackButton ? 0 : 4
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            source: "qrc:/qt/qml/MpvDesktop/assets/app-icon-tight.png"
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }

        Text {
            text: root.titleText
            color: targetWindow && !targetWindow.active && !root.transparentMode ? Theme.muted : Theme.ink
            font.family: Theme.fontBody
            font.pixelSize: 13
            font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.maximumWidth: 680
        }

        Item { Layout.fillWidth: true }

        // Window control buttons (matching VSCodium Dark 2026 restraint & red close hover)
        Row {
            spacing: 0
            Layout.fillHeight: true

            // Minimize
            Rectangle {
                width: 46
                height: root.height
                color: minArea.pressed ? "#22FFFFFF" : (minArea.containsMouse ? "#14FFFFFF" : "transparent")
                IconGlyph {
                    anchors.centerIn: parent
                    name: "minimize"
                    width: 13
                    height: 13
                    strokeWidth: 1.5
                    color: minArea.containsMouse ? Theme.ink : Theme.inkSoft
                }
                MouseArea {
                    id: minArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (targetWindow) targetWindow.showMinimized()
                }
            }

            // Maximize / Restore
            Rectangle {
                width: 46
                height: root.height
                color: maxArea.pressed ? "#22FFFFFF" : (maxArea.containsMouse ? "#14FFFFFF" : "transparent")
                IconGlyph {
                    anchors.centerIn: parent
                    name: root.isMaximized ? "restore" : "maximize"
                    width: 12
                    height: 12
                    strokeWidth: 1.5
                    color: maxArea.containsMouse ? Theme.ink : Theme.inkSoft
                }
                MouseArea {
                    id: maxArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (!targetWindow) return
                        if (windowHelper.isFullscreen(targetWindow)) {
                            windowHelper.exitFullscreen(targetWindow)
                        } else {
                            windowHelper.toggleMaximize(targetWindow)
                        }
                    }
                }
            }

            // Close
            Rectangle {
                width: 46
                height: root.height
                color: closeArea.pressed ? Theme.closePressed : (closeArea.containsMouse ? Theme.closeHover : "transparent")
                IconGlyph {
                    anchors.centerIn: parent
                    name: "close"
                    width: 13
                    height: 13
                    strokeWidth: 1.5
                    color: closeArea.containsMouse ? "#FFFFFF" : Theme.inkSoft
                }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: if (targetWindow) targetWindow.close()
                }
            }
        }
    }
}
