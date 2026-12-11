import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Rectangle {
    id: root
    property Window targetWindow: null
    property string titleText: "Rez Player"
    property bool showBackButton: false
    property bool showSidebarToggle: true
    property bool sidebarCollapsed: false
    property bool showSearchBar: true
    property bool searchOpen: false
    property bool transparentMode: false
    property bool isMaximized: targetWindow ? (targetWindow.visibility === Window.Maximized) : false

    signal backClicked()
    signal sidebarToggleClicked()
    signal searchClicked()

    height: Theme.titleBarHeight
    color: transparentMode ? "transparent" : (targetWindow && !targetWindow.active ? Theme.chromeInactive : Theme.chrome)
    Behavior on color { ColorAnimation { duration: 150 } }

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

    // Centered VS Code Command Center-style search bar (replaces plain title; no back/forward buttons)
    Rectangle {
        id: searchPill
        visible: root.showSearchBar && !root.transparentMode
        z: 2
        anchors.centerIn: parent
        width: Math.min(440, Math.max(200, parent.width - 300))
        height: 28
        radius: 7
        color: searchPillArea.pressed
            ? Theme.panelActive
            : (searchPillArea.containsMouse || root.searchOpen ? Theme.panelHover : Theme.panel)
        border.width: 1
        border.color: root.searchOpen
            ? Theme.accent
            : (searchPillArea.containsMouse ? Theme.hairlineStrong : Theme.hairline)
        opacity: root.searchOpen ? 0.0 : 1.0
        Behavior on color { ColorAnimation { duration: 110 } }
        Behavior on border.color { ColorAnimation { duration: 110 } }
        Behavior on opacity { NumberAnimation { duration: 90 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 7

            IconGlyph {
                name: "search"
                width: 13
                height: 13
                color: searchPillArea.containsMouse ? Theme.inkSoft : Theme.muted
                Behavior on color { ColorAnimation { duration: 110 } }
            }

            Text {
                Layout.fillWidth: true
                text: root.titleText
                color: (targetWindow && !targetWindow.active)
                    ? Theme.subtle
                    : (searchPillArea.containsMouse ? Theme.ink : Theme.inkSoft)
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: 110 } }
            }

            Text {
                visible: searchPill.width >= 260
                text: "Ctrl+K"
                color: searchPillArea.containsMouse ? Theme.muted : Theme.subtle
                font.family: Theme.fontMono
                font.pixelSize: 10
                opacity: searchPillArea.containsMouse ? 0.95 : 0.65
                Behavior on opacity { NumberAnimation { duration: 110 } }
            }
        }

        MouseArea {
            id: searchPillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.searchClicked()
        }
    }

    // Fallback plain centered title if search bar is hidden
    Text {
        visible: !root.showSearchBar || root.transparentMode
        anchors.centerIn: parent
        width: Math.min(implicitWidth, Math.max(80, parent.width - 280))
        horizontalAlignment: Text.AlignHCenter
        text: root.titleText
        color: targetWindow && !targetWindow.active && !root.transparentMode ? Theme.muted : Theme.ink
        font.family: Theme.fontDisplay
        font.pixelSize: 14
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 8
        spacing: 8

        // ChatGPT-style sidebar toggle button (aligned dead-center above Sidebar icon column)
        Rectangle {
            visible: root.showSidebarToggle
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 16
            color: sbToggleArea.pressed ? Theme.chromeBtnPressed : (sbToggleArea.containsMouse ? Theme.chromeBtnHover : "transparent")
            scale: sbToggleArea.pressed ? 0.90 : 1.0
            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

            IconGlyph {
                anchors.centerIn: parent
                name: root.sidebarCollapsed ? "sidebar-closed" : "sidebar-open"
                width: 18
                height: 18
                strokeWidth: 1.75
                color: sbToggleArea.containsMouse ? Theme.ink : Theme.inkSoft
                Behavior on color { ColorAnimation { duration: 120 } }
            }

            MouseArea {
                id: sbToggleArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.sidebarToggleClicked()
            }
        }

        // Back button (optional)
        Rectangle {
            visible: root.showBackButton
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 16
            color: backArea.containsMouse ? Theme.chromeBtnHover : "transparent"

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

        Item { Layout.fillWidth: true }

        // Window control buttons (crisp geometry + circular rounded hover)
        Row {
            spacing: 4
            Layout.alignment: Qt.AlignVCenter

            // Minimize
            Rectangle {
                width: 32
                height: 32
                radius: 16
                color: minArea.pressed ? Theme.chromeBtnPressed : (minArea.containsMouse ? Theme.chromeBtnHover : "transparent")
                scale: minArea.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: "minimize"
                    width: 18
                    height: 18
                    strokeWidth: 2.35
                    sharp: true
                    color: minArea.containsMouse ? Theme.ink : Theme.inkSoft
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                MouseArea {
                    id: minArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (targetWindow) targetWindow.showMinimized()
                }
            }

            // Maximize / Restore
            Rectangle {
                width: 32
                height: 32
                radius: 16
                color: maxArea.pressed ? Theme.chromeBtnPressed : (maxArea.containsMouse ? Theme.chromeBtnHover : "transparent")
                scale: maxArea.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: root.isMaximized ? "restore" : "maximize"
                    width: 18
                    height: 18
                    strokeWidth: 2.35
                    sharp: true
                    color: maxArea.containsMouse ? Theme.ink : Theme.inkSoft
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                MouseArea {
                    id: maxArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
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
                width: 32
                height: 32
                radius: 16
                color: closeArea.pressed ? Theme.closePressed : (closeArea.containsMouse ? Theme.closeHover : "transparent")
                scale: closeArea.pressed ? 0.90 : 1.0
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                IconGlyph {
                    anchors.centerIn: parent
                    name: "close"
                    width: 18
                    height: 18
                    strokeWidth: 2.35
                    sharp: true
                    color: closeArea.containsMouse ? "#FFFFFF" : Theme.inkSoft
                    Behavior on color { ColorAnimation { duration: 120 } }
                }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (targetWindow) targetWindow.close()
                }
            }
        }
    }
}
