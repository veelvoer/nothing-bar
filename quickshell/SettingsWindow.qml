import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: root
    required property var shell
    property bool open: false
    property string category: "Appearance"
    property string search: ""
    property bool resetArmed: false

    title: "Nothing Shell Settings"
    visible: open
    color: "transparent"
    width: shell && shell.set.persistWindowSize ? shell.set.settingsWidth : 1180
    height: shell && shell.set.persistWindowSize ? shell.set.settingsHeight : 780
    minimumSize: Qt.size(920, 640)
    maximumSize: Qt.size(1800, 1200)

    // ---------------------------------------------------------------
    // Design tokens — single source of truth for color / spacing / radius
    // ---------------------------------------------------------------
    readonly property color cBg: "#08090c"
    readonly property color cPanel: "#0e1015"
    readonly property color cCard: "#111318"
    readonly property color cInput: "#15181f"
    readonly property color cHover: "#181b22"
    readonly property color cBorder: "#1c2028"
    readonly property color cBorderStrong: "#262a34"
    readonly property color cBorderInput: "#252a34"
    readonly property color cText: "#f5f5f7"
    readonly property color cTextBright: "#ffffff"
    readonly property color cTextSecondary: "#d1d4db"
    readonly property color cTextMuted: "#82868f"
    readonly property color cTextFaint: "#5a5f6a"
    readonly property color cDangerBg: "#1d1215"
    readonly property color cDangerBorder: "#542329"
    readonly property color cDangerArmed: "#4a151a"

    readonly property int s1: 4
    readonly property int s2: 8
    readonly property int s3: 12
    readonly property int s4: 16
    readonly property int s5: 20
    readonly property int s6: 28

    readonly property int rSm: 10
    readonly property int rMd: 14
    readonly property int rLg: 18
    readonly property int rXl: 20
    readonly property int rXxl: 24

    // Single source of truth for category metadata + search keywords,
    // used by both the sidebar list and the card visibility/search logic.
    readonly property var categoryDefs: [
        { name: "Appearance", subtitle: "Visual system", keywords: ["appearance","theme","accent","surface","opacity","radius","border","dots","density","scale","blur","compact","catppuccin","dracula","tokyo","rosé","pine","gruvbox","nothing","nord","graphite","colors"] },
        { name: "Bar", subtitle: "Layout & surface", keywords: ["bar","height","margin","padding","gap","border","separator","logo","scale","compact","mode","pill","minimal","classic","capsule","floating"] },
        { name: "Modules", subtitle: "What appears", keywords: ["modules","logo","wifi","bluetooth","battery","power","settings","clock","workspaces","signal"] },
        { name: "Clock", subtitle: "Time display", keywords: ["clock","time","date","seconds","format","icon","click","short"] },
        { name: "Icons", subtitle: "Icon system", keywords: ["icons","icon","size","hover","style","scale"] },
        { name: "Animations", subtitle: "Motion & feedback", keywords: ["animations","animation","speed","motion","spring","easing","hover","press","popup","page"] },
        { name: "Typography", subtitle: "Text system", keywords: ["typography","font","size","spacing","weight","labels"] },
        { name: "Workspaces", subtitle: "Workspace behavior", keywords: ["workspace","workspaces","count","scroll","active","numbers","click"] },
        { name: "Battery", subtitle: "Laptop power", keywords: ["battery","laptop","percentage","charging","warning","threshold","time","click","power"] },
        { name: "Behavior", subtitle: "Interaction", keywords: ["behavior","click","wifi","bluetooth","power","settings","rotate","autosave","hover"] },
        { name: "Advanced", subtitle: "Safety & reset", keywords: ["advanced","reset","confirm","safe","defaults","export","import"] }
    ]

    function save() { if (shell && shell.set.autoSave) shell.saveSettings() }

    function matches() {
        if (search.trim() === "") return true;
        const q = search.toLowerCase();
        for (let i = 0; i < arguments.length; ++i)
            if (String(arguments[i]).toLowerCase().indexOf(q) !== -1) return true;
        return false;
    }

    function keywordsFor(name) {
        for (let i = 0; i < categoryDefs.length; ++i)
            if (categoryDefs[i].name === name) return categoryDefs[i].keywords;
        return [];
    }

    // Single check used by every Card's `visible` binding — keeps the
    // "is this category showing" and "did search find anything" logic
    // from ever drifting apart.
    function categoryVisible(name) {
        return (category === name || search.length > 0) && matches.apply(null, keywordsFor(name));
    }

    function hasAnyResults() {
        if (search.trim() === "") return true;
        for (let i = 0; i < categoryDefs.length; ++i)
            if (matches.apply(null, categoryDefs[i].keywords)) return true;
        return false;
    }

    function chooseCategory(name) { category = name; scroll.contentY = 0 }

    // ---------------------------------------------------------------
    // Reusable pieces
    // ---------------------------------------------------------------

    component Toggle: Rectangle {
        id: t
        required property bool checked
        signal toggled(bool value)
        width: 46; height: 26; radius: height / 2
        color: checked ? root.shell.accent : root.cInput
        border.width: 1
        border.color: checked ? root.shell.accent : (ma.containsMouse ? root.cBorderStrong : root.cBorder)
        Behavior on color { ColorAnimation { duration: root.shell.animFast } }
        Rectangle {
            width: 20; height: 20; radius: 10
            y: 3
            x: t.checked ? t.width - width - 3 : 3
            color: "#ffffff"
            Behavior on x { NumberAnimation { duration: root.shell.animFast; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: t.toggled(!t.checked)
        }
    }

    component Choice: Rectangle {
        id: c
        required property string label
        required property bool selected
        signal chosen()
        implicitWidth: Math.max(48, txt.implicitWidth + 22)
        implicitHeight: 30
        radius: root.rSm
        color: selected ? root.shell.accent : (ma.containsMouse ? root.cHover : root.cInput)
        border.width: 1
        border.color: selected ? root.shell.accent : root.cBorder
        Behavior on color { ColorAnimation { duration: root.shell.animFast } }
        Text {
            id: txt
            anchors.centerIn: parent
            text: c.label
            color: c.selected ? "#0a0a0a" : root.cTextSecondary
            font.pixelSize: 10
            font.bold: true
            font.family: root.shell.ff
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: c.chosen()
        }
    }

    component Eyebrow: Text {
        color: root.cTextMuted
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 1.6
        font.family: root.shell.ff
    }

    component Divider: Rectangle {
        height: 1
        width: parent ? parent.width : 0
        color: root.cBorder
    }

    // Label + single fixed-size control (Toggle / ComboBox), right-aligned.
    // The control slot is never width-constrained by a magic number, so it
    // can never overflow into neighboring rows — it just sizes to its child.
    component SettingRow: RowLayout {
        id: r
        required property string title
        property string description: ""
        property string note: ""
        default property alias content: controlSlot.data
        width: parent ? parent.width : implicitWidth
        spacing: root.s5

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 160
            spacing: 3
            Text {
                text: r.title
                color: root.cText
                font.pixelSize: 12
                font.family: root.shell.ff
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
            Text {
                visible: r.description.length > 0
                text: r.description
                color: root.cTextMuted
                font.pixelSize: 10
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Text {
                visible: r.note.length > 0
                text: r.note
                color: root.shell.accent
                font.pixelSize: 9
                font.italic: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        RowLayout {
            id: controlSlot
            Layout.alignment: Qt.AlignVCenter
            spacing: root.s2
        }
    }

    // Label on top, then a Flow of chips underneath that wraps at any
    // window width instead of overflowing a fixed-width column.
    component ChipGroupRow: ColumnLayout {
        id: g
        required property string title
        property string description: ""
        property string note: ""
        default property alias content: chipFlow.data
        width: parent ? parent.width : implicitWidth
        spacing: root.s2

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text {
                text: g.title
                color: root.cText
                font.pixelSize: 12
                font.family: root.shell.ff
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
            Text {
                visible: g.description.length > 0
                text: g.description
                color: root.cTextMuted
                font.pixelSize: 10
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Text {
                visible: g.note.length > 0
                text: g.note
                color: root.shell.accent
                font.pixelSize: 9
                font.italic: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        Flow {
            id: chipFlow
            Layout.fillWidth: true
            Layout.preferredHeight: childrenRect.height
            spacing: root.s2
        }
    }

    component SliderRow: ColumnLayout {
        id: s
        required property string title
        required property real value
        required property real from
        required property real to
        property string suffix: ""
        property int decimals: 0
        property string description: ""
        signal changed(real value)
        width: parent ? parent.width : implicitWidth
        spacing: root.s2

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: s.title
                color: root.cText
                font.pixelSize: 12
                font.family: root.shell.ff
                Layout.fillWidth: true
            }
            Text {
                text: (s.decimals ? Number(s.value).toFixed(s.decimals) : Math.round(s.value)) + s.suffix
                color: root.shell.accent
                font.pixelSize: 11
                font.bold: true
                font.family: root.shell.ff
            }
        }
        Text {
            visible: s.description.length > 0
            text: s.description
            color: root.cTextMuted
            font.pixelSize: 10
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        Slider {
            Layout.fillWidth: true
            from: s.from
            to: s.to
            value: s.value
            onMoved: s.changed(value)
        }
    }

    // FIX: the default property now lives directly on Card (the Rectangle)
    // and points at the padded, top-anchored inner Column. Previously it was
    // declared on the *inner* Column itself, which meant it never actually
    // captured a Card's children — they landed as unpadded, unclipped
    // siblings instead, so every Card rendered ~28px tall while its real
    // content silently overflowed and overlapped the next card down.
    // That was the source of the overlap you were seeing.
    component Card: Rectangle {
        id: card
        default property alias contentData: col.data
        color: root.cCard
        radius: root.rLg
        border.width: 1
        border.color: root.cBorder
        width: parent ? parent.width : 0
        implicitHeight: col.implicitHeight + root.s5 * 2
        clip: true

        Column {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.s5
            spacing: root.s3
        }
    }

    component Header: Column {
        required property string title
        property string subtitle: ""
        width: parent.width
        spacing: 4
        Text { text: parent.title; color: root.cTextBright; font.pixelSize: 25; font.bold: true; font.family: root.shell.ff }
        Text { visible: parent.subtitle.length > 0; text: parent.subtitle; color: root.cTextMuted; font.pixelSize: 10; font.family: root.shell.ff }
    }

    // ---------------------------------------------------------------
    // Layout
    // ---------------------------------------------------------------

    Rectangle {
        anchors.fill: parent
        color: root.cBg; radius: root.rXxl; border.width: 1; border.color: root.cBorderStrong; clip: true

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.s4
            spacing: root.s4

            // ---------------- Sidebar ----------------
            Rectangle {
                Layout.preferredWidth: 260
                Layout.fillHeight: true
                color: root.cPanel; radius: root.rXl; border.width: 1; border.color: root.cBorder

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: root.s4
                    spacing: root.s3

                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { text: "NOTHING SHELL"; color: root.cTextBright; font.pixelSize: 16; font.bold: true; font.family: root.shell.ff }
                            Text { text: "Control center"; color: root.cTextFaint; font.pixelSize: 9; font.family: root.shell.ff }
                        }
                        Rectangle { width: 8; height: 8; radius: 4; color: root.shell.accent }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 38
                        radius: root.rMd
                        color: root.cInput
                        border.width: 1
                        border.color: searchBox.activeFocus ? root.shell.accent : root.cBorderInput
                        Behavior on border.color { ColorAnimation { duration: root.shell.animFast } }

                        TextField {
                            id: searchBox
                            anchors.fill: parent
                            anchors.rightMargin: clearBtn.visible ? 28 : 0
                            verticalAlignment: TextInput.AlignVCenter
                            placeholderText: "Search 80+ settings…"
                            text: root.search
                            onTextChanged: root.search = text
                            color: "#eee"
                            placeholderTextColor: root.cTextFaint
                            font.family: root.shell.ff
                            font.pixelSize: 11
                            leftPadding: 12
                            rightPadding: 8
                            background: null
                            Keys.onEscapePressed: { text = ""; focus = false }
                        }
                        Text {
                            id: clearBtn
                            visible: searchBox.text.length > 0
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: "✕"
                            color: root.cTextMuted
                            font.pixelSize: 11
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: searchBox.text = "" }
                        }
                    }

                    ListView {
                        id: categories
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 4
                        clip: true
                        model: root.categoryDefs
                        delegate: Rectangle {
                            id: delegateRoot
                            required property var modelData
                            required property int index
                            readonly property bool active: root.category === modelData.name
                            width: ListView.view.width
                            height: 48
                            radius: root.rMd
                            color: active ? root.shell.accent : (ma.containsMouse ? root.cHover : "transparent")
                            Behavior on color { ColorAnimation { duration: root.shell.animFast } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    radius: 6
                                    color: delegateRoot.active ? "#0a0a0a22" : root.cInput
                                    border.width: 1
                                    border.color: delegateRoot.active ? "transparent" : root.cBorder
                                    Text {
                                        anchors.centerIn: parent
                                        text: String(delegateRoot.index + 1).padStart(2, "0")
                                        color: delegateRoot.active ? "#0a0a0a" : root.cTextFaint
                                        font.pixelSize: 8
                                        font.bold: true
                                        font.family: root.shell.ff
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: delegateRoot.modelData.name
                                        color: delegateRoot.active ? "#0a0a0a" : root.cTextSecondary
                                        font.pixelSize: 11
                                        font.bold: true
                                        font.family: root.shell.ff
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: delegateRoot.modelData.subtitle
                                        color: delegateRoot.active ? "#1a1a1a" : root.cTextFaint
                                        font.pixelSize: 8
                                        font.family: root.shell.ff
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.chooseCategory(delegateRoot.modelData.name)
                            }
                        }
                    }

                    Divider {}

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.shell.hasLaptopBattery ? "LAPTOP · " + root.shell.batteryPercent + "%" : "DESKTOP"
                            color: root.cTextFaint; font.pixelSize: 8; font.family: root.shell.ff
                            Layout.fillWidth: true
                        }
                        Text { text: "v5"; color: root.cTextFaint; font.pixelSize: 8; font.family: root.shell.ff }
                    }
                }
            }

            // ---------------- Content ----------------
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: root.cPanel
                radius: root.rXl
                border.width: 1
                border.color: root.cBorder

                Flickable {
                    id: scroll
                    anchors.fill: parent
                    anchors.margins: root.s5
                    clip: true
                    contentHeight: page.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    Column {
                        id: page
                        width: scroll.width
                        spacing: root.s4

                        Header {
                            title: root.search.length ? "Search results" : root.category
                            subtitle: root.search.length ? "Every result below is a live setting." : "Fine control without filler settings."
                        }

                        // APPEARANCE — 10
                        Card {
                            visible: root.categoryVisible("Appearance")
                            Eyebrow { text: "THEME & SURFACE" }
                            ChipGroupRow {
                                title: "Theme"
                                description: "Choose the base visual system. Applies to bar, popups, and settings."
                                Choice { label: "Nothing"; selected: root.shell.set.theme === "Nothing"; onChosen: { root.shell.set.theme = "Nothing"; root.save() } }
                                Choice { label: "Nord"; selected: root.shell.set.theme === "Nord"; onChosen: { root.shell.set.theme = "Nord"; root.save() } }
                                Choice { label: "Graphite"; selected: root.shell.set.theme === "Graphite"; onChosen: { root.shell.set.theme = "Graphite"; root.save() } }
                                Choice { label: "Catppuccin"; selected: root.shell.set.theme === "Catppuccin"; onChosen: { root.shell.set.theme = "Catppuccin"; root.save() } }
                                Choice { label: "Dracula"; selected: root.shell.set.theme === "Dracula"; onChosen: { root.shell.set.theme = "Dracula"; root.save() } }
                                Choice { label: "Tokyo Night"; selected: root.shell.set.theme === "TokyoNight"; onChosen: { root.shell.set.theme = "TokyoNight"; root.save() } }
                                Choice { label: "Rosé Pine"; selected: root.shell.set.theme === "Rosé Pine"; onChosen: { root.shell.set.theme = "Rosé Pine"; root.save() } }
                                Choice { label: "Gruvbox"; selected: root.shell.set.theme === "Gruvbox"; onChosen: { root.shell.set.theme = "Gruvbox"; root.save() } }
                            }
                            ChipGroupRow {
                                title: "Accent"
                                Repeater {
                                    model: ["red", "green", "blue", "orange", "purple", "white"]
                                    delegate: Choice {
                                        required property string modelData
                                        label: modelData.toUpperCase()
                                        selected: root.shell.set.accent === modelData
                                        onChosen: { root.shell.set.accent = modelData; root.save() }
                                    }
                                }
                            }
                            SliderRow { title: "UI scale"; value: root.shell.set.size; from: .8; to: 1.25; decimals: 2; suffix: "×"; description: "Also set from Bar → Bar size preset."; onChanged: { root.shell.set.size = value; root.save() } }
                            SliderRow { title: "Panel opacity"; value: root.shell.set.panelOpacity; from: .55; to: 1; decimals: 2; onChanged: { root.shell.set.panelOpacity = value; root.save() } }
                            SliderRow { title: "Corner radius"; value: root.shell.set.cornerRadius; from: 8; to: 30; suffix: " px"; onChanged: { root.shell.set.cornerRadius = value; root.save() } }
                            SliderRow { title: "Border width"; value: root.shell.set.borderWidth; from: 0; to: 3; decimals: 1; suffix: " px"; onChanged: { root.shell.set.borderWidth = value; root.save() } }
                            SliderRow { title: "Dot opacity"; value: root.shell.set.dotOpacity; from: 0; to: .16; decimals: 2; onChanged: { root.shell.set.dotOpacity = value; root.save() } }
                            SettingRow { title: "Dot grid"; Toggle { checked: root.shell.set.dots; onToggled: { root.shell.set.dots = value; root.save() } } }
                            ChipGroupRow {
                                title: "Dot density"
                                Choice { label: "TIGHT"; selected: root.shell.set.dotDensity === "tight"; onChosen: { root.shell.set.dotDensity = "tight"; root.save() } }
                                Choice { label: "NORMAL"; selected: root.shell.set.dotDensity === "normal"; onChosen: { root.shell.set.dotDensity = "normal"; root.save() } }
                                Choice { label: "SPACED"; selected: root.shell.set.dotDensity === "spacious"; onChosen: { root.shell.set.dotDensity = "spacious"; root.save() } }
                            }
                            SettingRow { title: "Compact mode"; description: "Reduces module geometry for smaller displays."; Toggle { checked: root.shell.set.compactMode; onToggled: { root.shell.set.compactMode = value; root.save() } } }
                        }

                        // BAR — 8
                        Card {
                            visible: root.categoryVisible("Bar")
                            Eyebrow { text: "BAR MODE" }
                            ChipGroupRow {
                                title: "Bar mode"
                                description: "Classic = single unified strip. Pill = floating capsules. Minimal = icons only."
                                Choice { label: "CLASSIC"; selected: root.shell.set.barMode === "classic"; onChosen: { root.shell.set.barMode = "classic"; root.save() } }
                                Choice { label: "PILL"; selected: root.shell.set.barMode === "pill"; onChosen: { root.shell.set.barMode = "pill"; root.save() } }
                                Choice { label: "MINIMAL"; selected: root.shell.set.barMode === "minimal"; onChosen: { root.shell.set.barMode = "minimal"; root.save() } }
                            }
                            SettingRow { title: "External theme sync"; description: "Apply accent to terminal, browser, file manager, and window borders."; note: "In Behavior → External theme sync."; Toggle { checked: root.shell.set.externalThemeSync; onToggled: { root.shell.set.externalThemeSync = value; root.save() } } }
                            Eyebrow { text: "BAR LAYOUT" }
                            SliderRow { title: "Bar height"; value: root.shell.set.barHeight; from: 30; to: 64; suffix: " px"; onChanged: { root.shell.set.barHeight = value; root.save() } }
                            SliderRow { title: "Outer margin"; value: root.shell.set.barMargin; from: 0; to: 32; suffix: " px"; onChanged: { root.shell.set.barMargin = value; root.save() } }
                            SliderRow { title: "Inner padding"; value: root.shell.set.barPadding; from: 2; to: 18; suffix: " px"; onChanged: { root.shell.set.barPadding = value; root.save() } }
                            SliderRow { title: "Module gap"; value: root.shell.set.moduleGap; from: 0; to: 12; suffix: " px"; onChanged: { root.shell.set.moduleGap = value; root.save() } }
                            SliderRow { title: "Border opacity"; value: root.shell.set.borderOpacity; from: 0; to: 1; decimals: 2; onChanged: { root.shell.set.borderOpacity = value; root.save() } }
                            SettingRow { title: "Separators"; Toggle { checked: root.shell.set.showSeparators; onToggled: { root.shell.set.showSeparators = value; root.save() } } }
                            ChipGroupRow {
                                title: "Separator style"
                                Choice { label: "LINE"; selected: root.shell.set.separator === "line"; onChosen: { root.shell.set.separator = "line"; root.save() } }
                                Choice { label: "DOT"; selected: root.shell.set.separator === "dot"; onChosen: { root.shell.set.separator = "dot"; root.save() } }
                                Choice { label: "NONE"; selected: root.shell.set.separator === "none"; onChosen: { root.shell.set.separator = "none"; root.save() } }
                            }
                            ChipGroupRow {
                                title: "Bar size preset"
                                description: "Quick presets for the same value as Appearance → UI scale."
                                Choice { label: "COMPACT"; selected: root.shell.set.size < .95; onChosen: { root.shell.set.size = .9; root.save() } }
                                Choice { label: "BALANCED"; selected: root.shell.set.size >= .95 && root.shell.set.size < 1.1; onChosen: { root.shell.set.size = 1; root.save() } }
                                Choice { label: "LARGE"; selected: root.shell.set.size >= 1.1; onChosen: { root.shell.set.size = 1.15; root.save() } }
                            }
                            SliderRow { title: "Pill gap"; value: root.shell.set.pillGap; from: 0; to: 20; suffix: " px"; description: "Spacing between pills in Pill mode."; onChanged: { root.shell.set.pillGap = value; root.save() } }
                            SliderRow { title: "Pill padding"; value: root.shell.set.pillPadding; from: 2; to: 12; suffix: " px"; description: "Inner padding per pill in Pill mode."; onChanged: { root.shell.set.pillPadding = value; root.save() } }
                        }

                        // MODULES — 10
                        Card {
                            visible: root.categoryVisible("Modules")
                            Eyebrow { text: "MODULE VISIBILITY" }
                            SettingRow { title: "Logo"; Toggle { checked: root.shell.set.showLogo; onToggled: { root.shell.set.showLogo = value; root.save() } } }
                            SettingRow { title: "Workspaces"; Toggle { checked: root.shell.set.showWorkspaces; onToggled: { root.shell.set.showWorkspaces = value; root.save() } } }
                            SettingRow { title: "Clock"; Toggle { checked: root.shell.set.showClock; onToggled: { root.shell.set.showClock = value; root.save() } } }
                            SettingRow { title: "Wi-Fi"; Toggle { checked: root.shell.set.showWifi; onToggled: { root.shell.set.showWifi = value; root.save() } } }
                            SettingRow { title: "Wi-Fi signal percentage"; Toggle { checked: root.shell.set.showWifiSignal; onToggled: { root.shell.set.showWifiSignal = value; root.save() } } }
                            SettingRow { title: "Bluetooth"; Toggle { checked: root.shell.set.showBt; onToggled: { root.shell.set.showBt = value; root.save() } } }
                            SettingRow { title: "Bluetooth state"; Toggle { checked: root.shell.set.showBluetoothState; onToggled: { root.shell.set.showBluetoothState = value; root.save() } } }
                            SettingRow { title: "Laptop battery"; description: "Automatically hidden on desktops."; note: "Also in Battery → Battery module."; Toggle { checked: root.shell.set.showBattery; onToggled: { root.shell.set.showBattery = value; root.save() } } }
                            SettingRow { title: "Power"; Toggle { checked: root.shell.set.showPwr; onToggled: { root.shell.set.showPwr = value; root.save() } } }
                            SettingRow { title: "Settings button"; Toggle { checked: root.shell.set.showSettingsIcon; onToggled: { root.shell.set.showSettingsIcon = value; root.save() } } }
                        }

                        // CLOCK — 7
                        Card {
                            visible: root.categoryVisible("Clock")
                            Eyebrow { text: "CLOCK" }
                            ChipGroupRow {
                                title: "Time format"
                                Choice { label: "24H"; selected: root.shell.set.clockFormat === "24h"; onChosen: { root.shell.set.clockFormat = "24h"; root.save() } }
                                Choice { label: "12H"; selected: root.shell.set.clockFormat === "12h"; onChosen: { root.shell.set.clockFormat = "12h"; root.save() } }
                            }
                            SettingRow { title: "Show seconds"; Toggle { checked: root.shell.set.showSeconds; onToggled: { root.shell.set.showSeconds = value; root.save() } } }
                            SettingRow { title: "Show date"; Toggle { checked: root.shell.set.showDate; onToggled: { root.shell.set.showDate = value; root.save() } } }
                            SettingRow { title: "Clock icon"; note: "Also in Icons → Show clock icon."; Toggle { checked: root.shell.set.clockShowIcon; onToggled: { root.shell.set.clockShowIcon = value; root.save() } } }
                            SettingRow { title: "Clock clickable"; Toggle { checked: root.shell.set.clockClickable; onToggled: { root.shell.set.clockClickable = value; root.save() } } }
                            SettingRow { title: "Short date"; Toggle { checked: root.shell.set.clockUseShortDate; onToggled: { root.shell.set.clockUseShortDate = value; root.save() } } }
                            SettingRow { title: "Blink separator"; Toggle { checked: root.shell.set.clockBlinkSeparator; onToggled: { root.shell.set.clockBlinkSeparator = value; root.save() } } }
                        }

                        // ICONS — 5
                        Card {
                            visible: root.categoryVisible("Icons")
                            Eyebrow { text: "ICON SYSTEM" }
                            SliderRow { title: "Icon size"; value: root.shell.set.iconSize; from: .75; to: 1.5; decimals: 2; suffix: "×"; onChanged: { root.shell.set.iconSize = value; root.save() } }
                            ChipGroupRow {
                                title: "Hover style"
                                Choice { label: "GLOW"; selected: root.shell.set.hoverStyle === "glow"; onChosen: { root.shell.set.hoverStyle = "glow"; root.save() } }
                                Choice { label: "SOLID"; selected: root.shell.set.hoverStyle === "solid"; onChosen: { root.shell.set.hoverStyle = "solid"; root.save() } }
                                Choice { label: "UNDERLINE"; selected: root.shell.set.hoverStyle === "underline"; onChosen: { root.shell.set.hoverStyle = "underline"; root.save() } }
                            }
                            SettingRow { title: "Hover animation"; Toggle { checked: root.shell.set.hoverAnimations; onToggled: { root.shell.set.hoverAnimations = value; root.save() } } }
                            SliderRow { title: "Hover scale"; value: root.shell.set.hoverScale; from: .95; to: 1.08; decimals: 2; suffix: "×"; description: "Same value as Animations → Hover scale."; onChanged: { root.shell.set.hoverScale = value; root.save() } }
                            SettingRow { title: "Show clock icon"; note: "Also in Clock → Clock icon."; Toggle { checked: root.shell.set.clockShowIcon; onToggled: { root.shell.set.clockShowIcon = value; root.save() } } }
                        }

                        // ANIMATIONS — 10
                        Card {
                            visible: root.categoryVisible("Animations")
                            Eyebrow { text: "MOTION SYSTEM" }
                            SliderRow { title: "Global duration"; value: root.shell.set.anim; from: 0; to: 500; suffix: " ms"; description: "Base duration used by most standard transitions."; onChanged: { root.shell.set.anim = value; root.save() } }
                            ChipGroupRow {
                                title: "Easing"
                                Choice { label: "SMOOTH"; selected: root.shell.set.easingStyle === "smooth"; onChosen: { root.shell.set.easingStyle = "smooth"; root.save() } }
                                Choice { label: "SPRING"; selected: root.shell.set.easingStyle === "spring"; onChosen: { root.shell.set.easingStyle = "spring"; root.save() } }
                                Choice { label: "CRISP"; selected: root.shell.set.easingStyle === "crisp"; onChosen: { root.shell.set.easingStyle = "crisp"; root.save() } }
                            }
                            SettingRow { title: "Hover animations"; note: "Also in Icons → Hover animation."; Toggle { checked: root.shell.set.hoverAnimations; onToggled: { root.shell.set.hoverAnimations = value; root.save() } } }
                            SettingRow { title: "Press animations"; Toggle { checked: root.shell.set.pressAnimations; onToggled: { root.shell.set.pressAnimations = value; root.save() } } }
                            SettingRow { title: "Popup animations"; Toggle { checked: root.shell.set.popupAnimations; onToggled: { root.shell.set.popupAnimations = value; root.save() } } }
                            SettingRow { title: "Page animations"; Toggle { checked: root.shell.set.pageAnimations; onToggled: { root.shell.set.pageAnimations = value; root.save() } } }
                            SettingRow { title: "Reduce motion"; description: "Removes motion instead of merely slowing it down."; Toggle { checked: root.shell.set.reduceMotion; onToggled: { root.shell.set.reduceMotion = value; root.save() } } }
                            SliderRow { title: "Hover scale"; value: root.shell.set.hoverScale; from: .95; to: 1.08; decimals: 2; suffix: "×"; description: "Same value as Icons → Hover scale."; onChanged: { root.shell.set.hoverScale = value; root.save() } }
                            SliderRow { title: "Press scale"; value: root.shell.set.pressScale; from: .9; to: 1; decimals: 2; suffix: "×"; onChanged: { root.shell.set.pressScale = value; root.save() } }
                        }

                        // TYPOGRAPHY — 5
                        Card {
                            visible: root.categoryVisible("Typography")
                            Eyebrow { text: "TYPE SYSTEM" }
                            SettingRow {
                                title: "Font family"
                                ComboBox {
                                    Layout.preferredWidth: 220
                                    model: ["JetBrains Mono", "Iosevka", "Inter", "Noto Sans", "monospace"]
                                    currentIndex: Math.max(0, model.indexOf(root.shell.set.fontFamily))
                                    onActivated: { root.shell.set.fontFamily = currentText; root.save() }
                                }
                            }
                            SliderRow { title: "Font scale"; value: root.shell.set.fontSize; from: .8; to: 1.4; decimals: 2; suffix: "×"; onChanged: { root.shell.set.fontSize = value; root.save() } }
                            SliderRow { title: "Letter spacing"; value: root.shell.set.letterSpacing; from: .5; to: 2; decimals: 2; suffix: "×"; onChanged: { root.shell.set.letterSpacing = value; root.save() } }
                            SliderRow { title: "Font weight"; value: root.shell.set.fontWeight; from: 300; to: 700; onChanged: { root.shell.set.fontWeight = value; root.save() } }
                            SliderRow { title: "Muted text opacity"; value: root.shell.set.mutedOpacity; from: .4; to: 1; decimals: 2; onChanged: { root.shell.set.mutedOpacity = value; root.save() } }
                        }

                        // WORKSPACES — 5
                        Card {
                            visible: root.categoryVisible("Workspaces")
                            Eyebrow { text: "WORKSPACE CONTROL" }
                            ChipGroupRow {
                                title: "Workspace count"
                                Choice { label: "3"; selected: root.shell.set.workspaceCount === "3"; onChosen: { root.shell.set.workspaceCount = "3"; root.save() } }
                                Choice { label: "5"; selected: root.shell.set.workspaceCount === "5"; onChosen: { root.shell.set.workspaceCount = "5"; root.save() } }
                                Choice { label: "7"; selected: root.shell.set.workspaceCount === "7"; onChosen: { root.shell.set.workspaceCount = "7"; root.save() } }
                                Choice { label: "9"; selected: root.shell.set.workspaceCount === "9"; onChosen: { root.shell.set.workspaceCount = "9"; root.save() } }
                            }
                            SettingRow { title: "Workspace numbers"; Toggle { checked: root.shell.set.showWorkspaceNumbers; onToggled: { root.shell.set.showWorkspaceNumbers = value; root.save() } } }
                            SettingRow { title: "Mouse wheel switching"; Toggle { checked: root.shell.set.workspaceScroll; onToggled: { root.shell.set.workspaceScroll = value; root.save() } } }
                            SettingRow { title: "Click to switch"; Toggle { checked: root.shell.set.workspaceClick; onToggled: { root.shell.set.workspaceClick = value; root.save() } } }
                            SettingRow { title: "Active workspace glow"; Toggle { checked: root.shell.set.workspaceActiveGlow; onToggled: { root.shell.set.workspaceActiveGlow = value; root.save() } } }
                        }

                        // BATTERY — 8
                        Card {
                            visible: root.categoryVisible("Battery")
                            Eyebrow { text: "LAPTOP POWER" }
                            Text {
                                text: root.shell.hasLaptopBattery ? "Internal laptop battery detected · " + root.shell.batteryPercent + "%" : "No internal laptop battery detected · desktop mode"
                                color: root.shell.hasLaptopBattery ? root.shell.accent : root.cTextMuted
                                font.pixelSize: 11
                                font.family: root.shell.ff
                            }
                            SettingRow { title: "Battery module"; description: "Only appears when UPower reports an internal laptop battery."; note: "Also in Modules → Laptop battery."; Toggle { checked: root.shell.set.showBattery; onToggled: { root.shell.set.showBattery = value; root.save() } } }
                            SettingRow { title: "Show percentage"; Toggle { checked: root.shell.set.showBatteryPercentage; onToggled: { root.shell.set.showBatteryPercentage = value; root.save() } } }
                            SettingRow { title: "Charging accent"; Toggle { checked: root.shell.set.batteryChargingAccent; onToggled: { root.shell.set.batteryChargingAccent = value; root.save() } } }
                            SettingRow { title: "Low battery warning"; Toggle { checked: root.shell.set.batteryLowWarning; onToggled: { root.shell.set.batteryLowWarning = value; root.save() } } }
                            SliderRow { title: "Warning threshold"; value: root.shell.set.batteryLowThreshold; from: 5; to: 40; suffix: "%"; description: "Battery percentage at which the low-battery warning appears."; onChanged: { root.shell.set.batteryLowThreshold = value; root.save() } }
                            SettingRow { title: "Show remaining time"; Toggle { checked: root.shell.set.batteryShowTime; onToggled: { root.shell.set.batteryShowTime = value; root.save() } } }
                            ChipGroupRow {
                                title: "Click action"
                                Choice { label: "POWER"; selected: root.shell.set.batteryClickAction === "power"; onChosen: { root.shell.set.batteryClickAction = "power"; root.save() } }
                                Choice { label: "NONE"; selected: root.shell.set.batteryClickAction === "none"; onChosen: { root.shell.set.batteryClickAction = "none"; root.save() } }
                            }
                        }

                        // BEHAVIOR — 8
                        Card {
                            visible: root.categoryVisible("Behavior")
                            Eyebrow { text: "INTERACTION" }
                            SettingRow { title: "Wi-Fi clickable"; Toggle { checked: root.shell.set.wifiClickable; onToggled: { root.shell.set.wifiClickable = value; root.save() } } }
                            SettingRow { title: "Bluetooth clickable"; Toggle { checked: root.shell.set.bluetoothClickable; onToggled: { root.shell.set.bluetoothClickable = value; root.save() } } }
                            SettingRow { title: "Power clickable"; Toggle { checked: root.shell.set.powerClickable; onToggled: { root.shell.set.powerClickable = value; root.save() } } }
                            SettingRow { title: "Settings rotation"; Toggle { checked: root.shell.set.settingsRotate; onToggled: { root.shell.set.settingsRotate = value; root.save() } } }
                            SettingRow { title: "Auto-save"; description: "Save changes immediately to the shell state file."; Toggle { checked: root.shell.set.autoSave; onToggled: { root.shell.set.autoSave = value; root.shell.saveSettings() } } }
                            SettingRow { title: "Persist window size"; Toggle { checked: root.shell.set.persistWindowSize; onToggled: { root.shell.set.persistWindowSize = value; root.save() } } }
                            SettingRow { title: "Safe mode"; description: "Keeps external integrations from being changed when editing appearance."; note: "Also in Advanced → Safe mode."; Toggle { checked: root.shell.set.safeMode; onToggled: { root.shell.set.safeMode = value; root.save() } } }
                            SettingRow { title: "External theme sync"; description: "Apply the accent to supported external applications."; Toggle { checked: root.shell.set.externalThemeSync; onToggled: { root.shell.set.externalThemeSync = value; root.save() } } }
                        }

                        // ADVANCED — 5
                        Card {
                            visible: root.categoryVisible("Advanced")
                            Eyebrow { text: "MAINTENANCE" }
                            SettingRow { title: "Confirm reset"; Toggle { checked: root.shell.set.confirmReset; onToggled: { root.shell.set.confirmReset = value; root.save() } } }
                            SettingRow { title: "Safe mode"; note: "Also in Behavior → Safe mode."; Toggle { checked: root.shell.set.safeMode; onToggled: { root.shell.set.safeMode = value; root.save() } } }

                            Rectangle {
                                width: parent.width
                                height: 48
                                radius: root.rMd
                                color: root.resetArmed ? root.cDangerArmed : root.cDangerBg
                                border.width: 1
                                border.color: root.cDangerBorder
                                Behavior on color { ColorAnimation { duration: root.shell.animFast } }
                                Text {
                                    anchors.centerIn: parent
                                    text: root.resetArmed ? "CLICK AGAIN TO RESET EVERYTHING" : "RESET ALL SETTINGS"
                                    color: root.shell.accent
                                    font.pixelSize: 10
                                    font.bold: true
                                    font.family: root.shell.ff
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.shell.set.confirmReset && !root.resetArmed) {
                                            root.resetArmed = true
                                            resetTimer.restart()
                                        } else {
                                            root.shell.resetSettings()
                                            root.resetArmed = false
                                        }
                                    }
                                }
                            }
                            Text {
                                text: "All controls in this window map to real shell properties. No decorative-only settings are included."
                                color: root.cTextFaint
                                font.pixelSize: 9
                                wrapMode: Text.WordWrap
                                width: parent.width
                            }
                        }

                        // Empty search state
                        Column {
                            visible: root.search.length > 0 && !root.hasAnyResults()
                            width: parent.width
                            spacing: 4
                            topPadding: root.s4
                            Text { text: "No matching settings"; color: root.cTextSecondary; font.pixelSize: 13; font.bold: true; font.family: root.shell.ff }
                            Text { text: "Try a different search term, or browse a category on the left."; color: root.cTextFaint; font.pixelSize: 10; font.family: root.shell.ff }
                        }

                        Item { width: 1; height: root.s4 }
                    }
                }
            }
        }
    }

    Timer { id: resetTimer; interval: 2500; onTriggered: root.resetArmed = false }

    onOpenChanged: if (open) { search = ""; resetArmed = false; searchBox.forceActiveFocus(); searchBox.selectAll() }
    onVisibleChanged: {
        if (!visible) {
            if (shell && shell.set.persistWindowSize) {
                shell.set.settingsWidth = Math.round(width)
                shell.set.settingsHeight = Math.round(height)
                shell.saveSettings()
            }
            root.open = false
        }
    }
}
