import QtQuick

Rectangle {
    id: root
    property var tabs: [] // Array of { id: string, label: string }
    property string currentId: ""
    signal selected(string tabId)

    property bool animReady: false

    readonly property int activeIndex: {
        for (var i = 0; i < tabs.length; ++i) {
            if (tabs[i].id === currentId) return i
        }
        return 0
    }

    implicitWidth: tabRow.implicitWidth + 8
    implicitHeight: 40
    radius: 13
    color: Theme.isDark ? Theme.chrome : Theme.panel
    border.width: 1
    border.color: Theme.isDark ? Theme.hairlineStrong : Theme.hairline
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on border.color { ColorAnimation { duration: 150 } }

    Component.onCompleted: Qt.callLater(function() { root.animReady = true })

    // Smoothly sliding active pill indicator (concentric radius: 13 - 4 = 9)
    Rectangle {
        id: activePill
        readonly property Item activeItem: tabRepeater.count > root.activeIndex
            ? tabRepeater.itemAt(root.activeIndex) : null
        visible: activeItem !== null
        y: 4
        height: root.height - 8
        radius: 9
        x: activeItem ? (tabRow.x + activeItem.x) : 4
        width: activeItem ? activeItem.width : 0
        color: Theme.accent

        Behavior on x {
            enabled: root.animReady
            NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
        }
        Behavior on width {
            enabled: root.animReady
            NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
        }
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Row {
        id: tabRow
        x: 4
        y: 4
        height: root.height - 8
        spacing: 2

        Repeater {
            id: tabRepeater
            model: root.tabs
            delegate: Item {
                id: tabDelegate
                readonly property bool isSel: modelData.id === root.currentId
                width: Math.max(66, tabLabel.implicitWidth + 32)
                height: tabRow.height

                Text {
                    id: tabLabel
                    anchors.centerIn: parent
                    text: modelData.label
                    color: tabDelegate.isSel
                        ? Theme.onAccent
                        : (tabArea.containsMouse ? Theme.ink : Theme.muted)
                    font.family: Theme.fontBody
                    font.pixelSize: 14
                    font.weight: tabDelegate.isSel ? Font.DemiBold : Font.Medium
                    Behavior on color { ColorAnimation { duration: 130 } }
                }

                MouseArea {
                    id: tabArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(modelData.id)
                }
            }
        }
    }
}
