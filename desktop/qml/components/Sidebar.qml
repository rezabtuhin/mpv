import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    property string activeSection: "home"
    property bool collapsed: false
    property string searchText: ""
    property int queueCount: 0

    signal sectionSelected(string section)
    signal searchEdited(string text)
    signal openFileClicked()

    implicitWidth: collapsed ? Theme.sidebarCollapsedWidth : Theme.sidebarWidth
    width: implicitWidth
    color: Theme.chrome

    Behavior on implicitWidth {
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    // Right hairline border
    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: Theme.hairline
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6

        // Collapse toggle button (exact 44x38 match with NavItem in collapsed mode)
        Rectangle {
            Layout.preferredWidth: 44
            Layout.preferredHeight: 38
            radius: Theme.radiusControl
            color: collapseArea.containsMouse ? Theme.panelHover : "transparent"
            scale: collapseArea.pressed ? 0.96 : 1.0
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

            IconGlyph {
                anchors.centerIn: parent
                name: "menu"
                width: 17
                height: 17
                color: collapseArea.containsMouse ? Theme.ink : Theme.inkSoft
            }

            MouseArea {
                id: collapseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.collapsed = !root.collapsed
            }
        }

        // Search input
        Rectangle {
            visible: !root.collapsed
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            Layout.topMargin: 2
            Layout.bottomMargin: 6
            radius: Theme.radiusControl
            color: Theme.panel
            border.width: 1
            border.color: searchField.activeFocus ? Theme.hairlineStrong : Theme.hairline

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                IconGlyph {
                    name: "search"
                    width: 15
                    height: 15
                    color: Theme.muted
                }

                TextInput {
                    id: searchField
                    Layout.fillWidth: true
                    color: Theme.ink
                    selectionColor: Theme.accent
                    selectedTextColor: "#FFFFFF"
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    text: root.searchText
                    onTextEdited: root.searchEdited(text)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search library"
                        color: Theme.subtle
                        font: searchField.font
                        visible: searchField.text.length === 0
                    }
                }

                Rectangle {
                    visible: searchField.text.length > 0
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    radius: 9
                    color: clearSearchArea.containsMouse ? Theme.panelActive : "transparent"
                    IconGlyph {
                        anchors.centerIn: parent
                        name: "close"
                        width: 10
                        height: 10
                        color: Theme.muted
                    }
                    MouseArea {
                        id: clearSearchArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchField.text = ""
                            root.searchEdited("")
                        }
                    }
                }
            }
        }

        // Primary navigation
        Repeater {
            model: [
                { id: "home", label: "Home", icon: "home" },
                { id: "videos", label: "Videos", icon: "videos" },
                { id: "music", label: "Music", icon: "music" },
                { id: "network", label: "Network", icon: "network" }
            ]

            delegate: NavItem {
                itemId: modelData.id
                label: modelData.label
                iconName: modelData.icon
                selected: root.activeSection === modelData.id
                compact: root.collapsed
                onClicked: root.sectionSelected(modelData.id)
            }
        }

        // Subtle divider
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            height: 1
            color: Theme.hairline
        }

        // Queue & Playlists
        NavItem {
            itemId: "queue"
            label: "Play queue"
            iconName: "queue"
            badgeText: root.queueCount > 0 ? String(root.queueCount) : ""
            selected: root.activeSection === "queue"
            compact: root.collapsed
            onClicked: root.sectionSelected("queue")
        }

        NavItem {
            itemId: "playlists"
            label: "Playlists"
            iconName: "playlists"
            selected: root.activeSection === "playlists"
            compact: root.collapsed
            onClicked: root.sectionSelected("playlists")
        }

        Item { Layout.fillHeight: true }

        // Settings anchored at bottom
        NavItem {
            itemId: "settings"
            label: "Settings"
            iconName: "settings"
            selected: root.activeSection === "settings"
            compact: root.collapsed
            onClicked: root.sectionSelected("settings")
        }
    }

    component NavItem: Rectangle {
        id: nav
        property string itemId: ""
        property string label: ""
        property string iconName: ""
        property string badgeText: ""
        property bool selected: false
        property bool compact: false
        signal clicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 38
        radius: Theme.radiusControl
        color: selected ? Theme.panelActive : (navArea.containsMouse ? Theme.panelHover : "transparent")
        scale: navArea.pressed ? 0.98 : 1.0
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        // Left active indicator pill (theater vermilion)
        Rectangle {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: nav.selected ? 18 : 0
            opacity: nav.selected ? 1.0 : 0.0
            radius: 2
            color: Theme.accent
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 140 } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 0
            anchors.rightMargin: nav.compact ? 0 : 10
            spacing: 4

            Item {
                Layout.preferredWidth: 44
                Layout.fillHeight: true
                IconGlyph {
                    anchors.centerIn: parent
                    name: nav.iconName
                    width: 17
                    height: 17
                    color: nav.selected ? Theme.ink : Theme.muted
                }
            }

            Text {
                visible: !nav.compact
                text: nav.label
                color: nav.selected ? Theme.ink : Theme.inkSoft
                font.family: Theme.fontBody
                font.pixelSize: 14
                font.weight: nav.selected ? Font.Medium : Font.Normal
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                visible: !nav.compact && nav.badgeText.length > 0
                Layout.preferredWidth: Math.max(20, badgeLbl.implicitWidth + 10)
                Layout.preferredHeight: 18
                radius: 9
                color: Theme.panel
                Text {
                    id: badgeLbl
                    anchors.centerIn: parent
                    text: nav.badgeText
                    color: Theme.muted
                    font.family: Theme.fontBody
                    font.pixelSize: 11
                }
            }
        }

        MouseArea {
            id: navArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: nav.clicked()
        }
    }
}
