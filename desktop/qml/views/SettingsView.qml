import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "../components"

SmoothScrollView {
    id: root
    contentWidth: width
    contentHeight: mainCol.implicitHeight + 56

    signal addFolderRequested(string kind)

    readonly property bool twoColumns: mainCol.width >= 920

    ColumnLayout {
        id: mainCol
        width: Math.max(320, root.width - Theme.pagePadding * 2)
        x: Theme.pagePadding
        y: 22
        spacing: 22

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Settings"
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 28
                font.weight: Font.Bold
                Layout.fillWidth: true
            }
            Text {
                text: mpv.mpvVersion
                color: Theme.muted
                font.family: Theme.fontBody
                font.pixelSize: 13
            }
        }

        // Responsive Grid: 2 balanced columns on wide screens (>= 920px), 1 full-width column on narrow screens
        GridLayout {
            id: cardsGrid
            Layout.fillWidth: true
            columns: root.twoColumns ? 2 : 1
            columnSpacing: 22
            rowSpacing: 22

            // LEFT COLUMN: Appearance, Playback, Library Folders
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                spacing: 22

        // 0. Appearance (Device theme default, Dark mode, Light mode)
        SettingsCard {
            heading: "Appearance"

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                Column {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Theme"
                        color: Theme.ink
                        font.family: Theme.fontBody
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }
                    Text {
                        text: "Match your device theme automatically, or pick Dark or Light mode."
                        color: Theme.muted
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        width: parent.width
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Repeater {
                        model: [
                            { value: "system", label: "Device", icon: "monitor", subtitle: "" },
                            { value: "dark",   label: "Dark",   icon: "moon",    subtitle: "Obsidian cinema" },
                            { value: "light",  label: "Light",  icon: "sun",     subtitle: "Clean studio" }
                        ]

                        delegate: Rectangle {
                            id: themeCard
                            readonly property bool isSel: appSettings.themeMode === modelData.value
                            Layout.fillWidth: true
                            Layout.preferredHeight: 92
                            radius: Theme.radiusCard
                            color: isSel ? Theme.accentMuted : (tcArea.containsMouse ? Theme.panelHover : Theme.canvas)
                            border.width: isSel ? 2 : 1
                            border.color: isSel ? Theme.accent : (tcArea.containsMouse ? Theme.hairlineStrong : Theme.hairline)
                            scale: tcArea.pressed ? 0.98 : 1.0
                            Behavior on color { ColorAnimation { duration: 130 } }
                            Behavior on border.color { ColorAnimation { duration: 130 } }
                            Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8

                                // Mini window preview swatch
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.preferredWidth: 46
                                        Layout.preferredHeight: 30
                                        radius: 5
                                        clip: true
                                        border.width: 1
                                        border.color: Theme.hairlineStrong
                                        color: modelData.value === "light" ? "#F7F8FA" : "#101114"

                                        // Right half light for split Device swatch
                                        Rectangle {
                                            visible: modelData.value === "system"
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            anchors.right: parent.right
                                            width: parent.width / 2
                                            color: "#F7F8FA"
                                        }

                                        // Mini sidebar accent bar
                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: 11
                                            color: modelData.value === "light" ? "#E4E7EE" : "#1D1F25"
                                        }

                                        // Mini red playback accent dot
                                        Rectangle {
                                            width: 8
                                            height: 4
                                            radius: 2
                                            color: Theme.accent
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: 5
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    IconGlyph {
                                        name: modelData.icon
                                        width: 17
                                        height: 17
                                        color: themeCard.isSel ? Theme.accent : Theme.muted
                                    }
                                }

                                // Label + live caption
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: modelData.label
                                            color: Theme.ink
                                            font.family: Theme.fontBody
                                            font.pixelSize: 13
                                            font.weight: themeCard.isSel ? Font.DemiBold : Font.Medium
                                        }
                                        Text {
                                            text: modelData.value === "system"
                                                ? (appSettings.systemIsDark ? "System (Dark)" : "System (Light)")
                                                : modelData.subtitle
                                            color: Theme.muted
                                            font.family: Theme.fontBody
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }
                                    }

                                    Rectangle {
                                        visible: themeCard.isSel
                                        Layout.preferredWidth: 18
                                        Layout.preferredHeight: 18
                                        radius: 9
                                        color: Theme.accent
                                        IconGlyph {
                                            anchors.centerIn: parent
                                            name: "check"
                                            width: 11
                                            height: 11
                                            strokeWidth: 2.2
                                            color: Theme.onAccent
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: tcArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: appSettings.themeMode = modelData.value
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.hairline
            }

            // Custom Accent Color Selector (presets + native ColorDialog + hex input + reset)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 12

                ColorDialog {
                    id: accentColorDialog
                    title: "Choose accent color"
                    selectedColor: Theme.accent
                    onAccepted: {
                        appSettings.accentColor = selectedColor.toString()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: "Accent color"
                            color: Theme.ink
                            font.family: Theme.fontBody
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                        Text {
                            text: "Customize buttons, highlights, active indicators, and the video seekbar."
                            color: Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            width: parent.width
                        }
                    }

                    SmallBtn {
                        visible: appSettings.accentColor.length > 0
                        label: "Reset"
                        onClicked: appSettings.accentColor = ""
                    }
                }

                // Curated circular swatches
                Flow {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: [
                            { hex: "",        swatch: Theme.isDark ? "#E5383B" : "#DC2626", name: "Default" },
                            { hex: "#F97316", swatch: "#F97316", name: "Orange" },
                            { hex: "#EAB308", swatch: "#EAB308", name: "Amber" },
                            { hex: "#10B981", swatch: "#10B981", name: "Emerald" },
                            { hex: "#06B6D4", swatch: "#06B6D4", name: "Cyan" },
                            { hex: "#3B82F6", swatch: "#3B82F6", name: "Blue" },
                            { hex: "#6366F1", swatch: "#6366F1", name: "Indigo" },
                            { hex: "#A855F7", swatch: "#A855F7", name: "Violet" },
                            { hex: "#EC4899", swatch: "#EC4899", name: "Pink" }
                        ]

                        delegate: Item {
                            id: swItem
                            readonly property bool isSel: appSettings.accentColor.toUpperCase() === modelData.hex
                            readonly property color swCol: Qt.color(modelData.swatch)
                            readonly property color checkCol: (0.299 * swCol.r + 0.587 * swCol.g + 0.114 * swCol.b) > 0.64 ? "#111318" : "#FFFFFF"
                            width: 34
                            height: 34

                            // Outer selection ring
                            Rectangle {
                                anchors.fill: parent
                                radius: 17
                                color: "transparent"
                                border.width: swItem.isSel ? 2 : 0
                                border.color: swItem.swCol
                            }

                            // Inner color circle
                            Rectangle {
                                anchors.centerIn: parent
                                width: swItem.isSel ? 24 : 28
                                height: width
                                radius: width / 2
                                color: swItem.swCol
                                scale: swArea.pressed ? 0.90 : (swArea.containsMouse ? 1.08 : 1.0)
                                Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                                Behavior on scale { NumberAnimation { duration: 95; easing.type: Easing.OutCubic } }

                                IconGlyph {
                                    anchors.centerIn: parent
                                    visible: swItem.isSel
                                    name: "check"
                                    width: 13
                                    height: 13
                                    strokeWidth: 2.4
                                    color: swItem.checkCol
                                }
                            }

                            MouseArea {
                                id: swArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: appSettings.accentColor = modelData.hex
                            }
                        }
                    }
                }

                // Custom Color Picker Dialog trigger + Direct Hex Input
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: customPickRow.implicitWidth + 24
                        Layout.preferredHeight: 34
                        radius: Theme.radiusControl
                        color: cpArea.containsMouse ? Theme.panelHover : Theme.canvas
                        border.width: 1
                        border.color: Theme.hairlineStrong
                        Behavior on color { ColorAnimation { duration: 110 } }

                        RowLayout {
                            id: customPickRow
                            anchors.centerIn: parent
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 14
                                Layout.preferredHeight: 14
                                radius: 7
                                color: Theme.accent
                                border.width: 1
                                border.color: Theme.hairlineStrong
                            }

                            Text {
                                text: "Custom color…"
                                color: Theme.ink
                                font.family: Theme.fontBody
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }
                        }

                        MouseArea {
                            id: cpArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                accentColorDialog.selectedColor = Theme.accent
                                accentColorDialog.open()
                            }
                        }
                    }

                    // Inline #RRGGBB hex editor
                    Rectangle {
                        Layout.preferredWidth: 124
                        Layout.preferredHeight: 34
                        radius: Theme.radiusControl
                        color: Theme.canvas
                        border.width: 1
                        border.color: hexInput.activeFocus ? Theme.accent : Theme.hairlineStrong

                        HoverHandler { cursorShape: Qt.IBeamCursor }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onPressed: {
                                hexInput.forceActiveFocus()
                                hexInput.cursorPosition = hexInput.text.length
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                text: "#"
                                color: Theme.muted
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }

                            TextInput {
                                id: hexInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                leftPadding: 1
                                rightPadding: 1
                                selectByMouse: true
                                color: Theme.ink
                                selectionColor: Theme.accent
                                selectedTextColor: Theme.onAccent
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                maximumLength: 7
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                text: Theme.accent.toString().replace("#", "").toUpperCase()

                                HoverHandler { cursorShape: Qt.IBeamCursor }
                                Connections {
                                    target: appSettings
                                    function onThemeChanged() {
                                        if (!hexInput.activeFocus) {
                                            hexInput.text = Theme.accent.toString().replace("#", "").toUpperCase()
                                        }
                                    }
                                }
                                onTextEdited: {
                                    var clean = text.replace(/[^0-9a-fA-F]/g, "").toUpperCase()
                                    if (clean.length === 6) {
                                        appSettings.accentColor = "#" + clean
                                    }
                                }
                                onAccepted: {
                                    var clean = text.replace(/[^0-9a-fA-F]/g, "").toUpperCase()
                                    if (clean.length === 6) {
                                        appSettings.accentColor = "#" + clean
                                    } else {
                                        text = Theme.accent.toString().replace("#", "").toUpperCase()
                                    }
                                    focus = false
                                }
                                onActiveFocusChanged: {
                                    if (!activeFocus) {
                                        text = Theme.accent.toString().replace("#", "").toUpperCase()
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }

        // 1. Playback & Experience
        SettingsCard {
            heading: "Playback"

            ToggleRow {
                title: "Resume playback"
                description: "Restore exact position, audio/subtitle tracks, speed, and picture settings where you left off."
                checked: appSettings.resumePlayback
                onToggled: (v) => appSettings.resumePlayback = v
            }

            ToggleRow {
                title: "Open theater on play"
                description: "Switch to full-window cinema view when starting a video."
                checked: appSettings.autoOpenTheater
                onToggled: (v) => appSettings.autoOpenTheater = v
            }
        }

        // 2. Library Folders (placed in Left Column for balanced 2-column visual weight)
        SettingsCard {
            heading: "Library folders"

            Flow {
                Layout.fillWidth: true
                spacing: 8

                SmallBtn { label: "Add video folder"; onClicked: root.addFolderRequested("video") }
                SmallBtn { label: "Add music folder"; onClicked: root.addFolderRequested("music") }
                SmallBtn { label: mediaLib.scanning ? "Scanning..." : "Rescan now"; onClicked: mediaLib.rescan() }
                SmallBtn { label: "Clear watch history"; onClicked: mediaLib.clearHistory() }
            }

            Repeater {
                model: mediaLib.libraryFolders
                delegate: Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    radius: Theme.radiusControl
                    color: Theme.canvas
                    border.width: 1; border.color: Theme.hairline

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 10
                        spacing: 10

                        IconGlyph {
                            name: modelData.kind === "music" ? "music" : "videos"
                            width: 15; height: 15; color: Theme.muted
                        }
                        Text {
                            text: modelData.path
                            color: Theme.inkSoft
                            font.family: Theme.fontBody
                            font.pixelSize: 13
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                        }
                        Text {
                            text: modelData.kind === "music" ? "Music" : "Videos"
                            color: Theme.muted
                            font.family: Theme.fontBody
                            font.pixelSize: 12
                        }
                        Rectangle {
                            Layout.preferredWidth: 26; Layout.preferredHeight: 26; radius: Theme.radiusControl
                            color: rfArea.containsMouse ? Theme.panelActive : "transparent"
                            IconGlyph { anchors.centerIn: parent; name: "close"; width: 11; height: 11; color: Theme.muted }
                            MouseArea {
                                id: rfArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: mediaLib.removeFolder(modelData.path)
                            }
                        }
                    }
                }
            }
        }
            } // end Left Column

            // RIGHT COLUMN: Video & GPU Engine, Audio & Subtitles, About & Defaults
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.alignment: Qt.AlignTop
                spacing: 22

        // 3. Picture & GPU Engine (exposing real libmpv power cleanly!)
        SettingsCard {
            heading: "Video & GPU engine"

            ChoiceRow {
                title: "Quality profile"
                description: "Selects mpv scaling, antiringing, and HDR processing presets."
                currentValue: appSettings.qualityProfile
                choices: [
                    { value: "high-quality", label: "High quality" },
                    { value: "default", label: "Balanced" },
                    { value: "fast", label: "Fast" },
                    { value: "low-latency", label: "Low latency" }
                ]
                onSelected: (v) => appSettings.qualityProfile = v
            }

            ChoiceRow {
                title: "Hardware decoding"
                description: "Offload H.264/HEVC/AV1/VP9 decoding to your GPU (VA-API, NVDEC, Vulkan)."
                currentValue: appSettings.hwdec
                choices: [
                    { value: "auto-safe", label: "Auto (safe)" },
                    { value: "auto-copy", label: "Auto (copy-back)" },
                    { value: "vaapi", label: "VA-API" },
                    { value: "no", label: "Software" }
                ]
                onSelected: (v) => appSettings.hwdec = v
            }

            ChoiceRow {
                title: "HDR tone mapping"
                description: "Maps HDR10, HLG, and Dolby Vision content to your display."
                currentValue: appSettings.toneMapping
                choices: [
                    { value: "auto", label: "Auto" },
                    { value: "spline", label: "Spline" },
                    { value: "bt.2390", label: "BT.2390" },
                    { value: "reinhard", label: "Reinhard" },
                    { value: "clip", label: "Clip" }
                ]
                onSelected: (v) => appSettings.toneMapping = v
            }

            ToggleRow {
                title: "Debanding filter"
                description: "Smooths color banding artifacts in compressed 8-bit videos."
                checked: appSettings.deband
                onToggled: (v) => appSettings.deband = v
            }
        }

        // 4. Audio & Subtitles
        SettingsCard {
            heading: "Audio & Subtitles"

            ToggleRow {
                title: "Preserve audio pitch"
                description: "Keep voices natural when changing playback speed (scaletempo2)."
                checked: appSettings.pitchCorrection
                onToggled: (v) => appSettings.pitchCorrection = v
            }

            ChoiceRow {
                title: "ReplayGain loudness normalization"
                description: "Normalize volume levels across music tracks or albums."
                currentValue: appSettings.replayGain
                choices: [
                    { value: "no", label: "Off" },
                    { value: "track", label: "Track" },
                    { value: "album", label: "Album" }
                ]
                onSelected: (v) => appSettings.replayGain = v
            }

            ToggleRow {
                title: "Hide hearing-impaired (SDH) cues"
                description: "Automatically strip speaker tags and sound descriptions like [music playing]."
                checked: appSettings.filterSdh
                onToggled: (v) => appSettings.filterSdh = v
            }

            ChoiceRow {
                title: "Online stream max resolution (yt-dlp)"
                description: "Preferred quality ceiling when streaming web URLs."
                currentValue: appSettings.ytdlMaxRes
                choices: [
                    { value: "best", label: "Best available" },
                    { value: "1080", label: "1080p" },
                    { value: "720", label: "720p" }
                ]
                onSelected: (v) => appSettings.ytdlMaxRes = v
            }
        }

        // 5. About & Reset
        SettingsCard {
            heading: "About"

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Image {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    source: "qrc:/qt/qml/MpvDesktop/assets/app-icon-tight.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Rez Player"
                        color: Theme.ink
                        font.family: Theme.fontDisplay
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Powered by libmpv (" + mpv.mpvVersion + ")"
                        color: Theme.muted
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                    }
                }

                SmallBtn {
                    label: "Reset defaults"
                    onClicked: appSettings.resetDefaults()
                }
            }
        }
            } // end Right Column
        } // end cardsGrid
    }

    component SettingsCard: Rectangle {
        property string heading: ""
        default property alias body: innerCol.data

        Layout.fillWidth: true
        Layout.preferredHeight: cardCol.implicitHeight + 36
        radius: Theme.radiusHero
        color: Theme.panel
        border.width: 1
        border.color: Theme.hairline

        ColumnLayout {
            id: cardCol
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            Text {
                text: parent.parent.heading
                color: Theme.ink
                font.family: Theme.fontDisplay
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }

            ColumnLayout {
                id: innerCol
                Layout.fillWidth: true
                spacing: 14
            }
        }
    }

    component ToggleRow: RowLayout {
        property string title: ""
        property string description: ""
        property bool checked: false
        signal toggled(bool value)

        Layout.fillWidth: true
        spacing: 16

        Column {
            Layout.fillWidth: true
            spacing: 2
            Text { text: parent.parent.title; color: Theme.ink; font.family: Theme.fontBody; font.pixelSize: 14; font.weight: Font.Medium }
            Text { text: parent.parent.description; color: Theme.muted; font.family: Theme.fontBody; font.pixelSize: 12; wrapMode: Text.WordWrap; width: parent.width }
        }

        Rectangle {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 24
            radius: 12
            color: parent.checked ? Theme.accent : Theme.panelActive
            border.width: 1
            border.color: parent.checked ? Theme.accent : Theme.hairlineStrong
            Behavior on color { ColorAnimation { duration: 120 } }

            Rectangle {
                width: 18; height: 18; radius: 9
                color: "#FFFFFF"
                anchors.verticalCenter: parent.verticalCenter
                x: parent.parent.checked ? parent.width - width - 3 : 3
                Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: parent.parent.toggled(!parent.parent.checked)
            }
        }
    }

    component ChoiceRow: ColumnLayout {
        property string title: ""
        property string description: ""
        property string currentValue: ""
        property var choices: []
        signal selected(string value)

        Layout.fillWidth: true
        spacing: 8

        Column {
            Layout.fillWidth: true
            spacing: 2
            Text { text: parent.parent.title; color: Theme.ink; font.family: Theme.fontBody; font.pixelSize: 14; font.weight: Font.Medium }
            Text { text: parent.parent.description; color: Theme.muted; font.family: Theme.fontBody; font.pixelSize: 12; wrapMode: Text.WordWrap; width: parent.width }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: parent.parent.choices
                delegate: Rectangle {
                    readonly property bool isSel: parent.parent.currentValue === modelData.value
                    width: chLbl.implicitWidth + 20
                    height: 32
                    radius: Theme.radiusControl
                    color: isSel ? Theme.accentMuted : (chOptArea.containsMouse ? Theme.panelHover : Theme.canvas)
                    border.width: 1
                    border.color: isSel ? Theme.accent : Theme.hairline

                    Text {
                        id: chLbl
                        anchors.centerIn: parent
                        text: modelData.label
                        color: isSel ? Theme.ink : Theme.inkSoft
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: isSel ? Font.Medium : Font.Normal
                    }
                    MouseArea {
                        id: chOptArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: parent.parent.parent.selected(modelData.value)
                    }
                }
            }
        }
    }

    component SmallBtn: Rectangle {
        property string label: ""
        signal clicked()
        implicitWidth: sbLbl.implicitWidth + 20
        implicitHeight: 32
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        radius: Theme.radiusControl
        color: sbArea.containsMouse ? Theme.panelHover : Theme.canvas
        border.width: 1; border.color: Theme.hairlineStrong
        Text { id: sbLbl; anchors.centerIn: parent; text: parent.label; color: Theme.ink; font.family: Theme.fontBody; font.pixelSize: 13; font.weight: Font.Medium }
        MouseArea { id: sbArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.clicked() }
    }
}
