import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: root
    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(540, parent ? parent.width - 48 : 540)
    padding: 24

    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.95; to: 1.0; duration: 170; easing.type: Easing.OutCubic }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 120 }
            NumberAnimation { property: "scale"; from: 1.0; to: 0.97; duration: 120 }
        }
    }

    signal streamSubmitted(string url)

    background: Rectangle {
        radius: Theme.radiusHero
        color: Theme.chrome
        border.width: 1
        border.color: Theme.hairlineStrong
    }

    Overlay.modal: Rectangle {
        color: Theme.dialogBackdrop
    }

    onOpened: {
        urlInput.text = ""
        urlInput.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        Text {
            text: "Open network stream"
            color: Theme.ink
            font.family: Theme.fontDisplay
            font.pixelSize: 18
            font.weight: Font.DemiBold
        }

        Text {
            text: "Paste a direct video link, HLS/DASH playlist, YouTube URL (via yt-dlp), or RTSP/SMB address."
            color: Theme.muted
            font.family: Theme.fontBody
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: Theme.radiusControl
            color: Theme.panel
            border.width: 1
            border.color: urlInput.activeFocus ? Theme.accent : Theme.hairlineStrong

            HoverHandler { cursorShape: Qt.IBeamCursor }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onPressed: {
                    urlInput.forceActiveFocus()
                    urlInput.cursorPosition = urlInput.text.length
                }
            }

            TextInput {
                id: urlInput
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                leftPadding: 1
                rightPadding: 1
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.ink
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                font.family: Theme.fontBody
                font.pixelSize: 14
                clip: true

                HoverHandler { cursorShape: Qt.IBeamCursor }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 1
                    text: "https://..."
                    color: Theme.subtle
                    font: urlInput.font
                    visible: urlInput.text.length === 0
                }

                Keys.onReturnPressed: submitStream()
                Keys.onEnterPressed: submitStream()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: 86
                Layout.preferredHeight: 36
                radius: Theme.radiusControl
                color: cancelArea.containsMouse ? Theme.panelHover : Theme.panel
                border.width: 1
                border.color: Theme.hairline

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: Theme.inkSoft
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: cancelArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }

            Rectangle {
                Layout.preferredWidth: 112
                Layout.preferredHeight: 36
                radius: Theme.radiusControl
                color: urlInput.text.trim().length > 0
                    ? (playArea.containsMouse ? Theme.accentHover : Theme.accent)
                    : Theme.panelActive

                Text {
                    anchors.centerIn: parent
                    text: "Play stream"
                    color: urlInput.text.trim().length > 0 ? Theme.onAccent : Theme.subtle
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: playArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: submitStream()
                }
            }
        }
    }

    function submitStream() {
        const trimmed = urlInput.text.trim()
        if (trimmed.length === 0) return
        root.close()
        root.streamSubmitted(trimmed)
    }
}
