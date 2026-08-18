import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth

// =====================================================================
//  Nothing OS Bar — Quickshell port of the Nothing Phone aesthetic
//  Pure black, dot-grid, mono labels, red #ff3b30 accent
//  Rounded floating bar. Popups: calendar / wifi / bluetooth / power
// =====================================================================

ShellRoot {
PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    exclusiveZone: 48
    margins { top: 8; left: 12; right: 12 }
    implicitHeight: 40
    color: "transparent"

    readonly property color bg:      "#000000"
    readonly property color panel:   "#050507"
    readonly property color panel2:  "#0a0a0d"
    readonly property color hover:   "#14141a"
    readonly property color line:    "#16161a"
    readonly property color line2:   "#22222a"
    readonly property color text:    "#ffffff"
    readonly property color muted:   "#7e7e86"
    readonly property color red:     "#ff3b30"
    readonly property color redDim:  "#3a1210"
    readonly property color green:   "#30d158"
    readonly property color cardBg:  Qt.rgba(0, 0, 0, 0.94)
    readonly property string ff:     "JetBrainsMono Nerd Font"
    readonly property int   rad:     16
    readonly property int   radS:    10

    property int popup: 0
        function close() { popup = 0 }
    function toggle(id) { popup = popup === id ? 0 : id }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // ─── Reactivity helpers ───
    property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property var wifiNet: wifiDevice ? wifiDevice.networks.values.find(n => n.connected) ?? null : null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property int wifiSignal: wifiNet ? Math.round(wifiNet.signalStrength) : -1

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter?.enabled ?? false

    property int wsVersion: Hyprland.workspaces.values.length
    function wsFor(id) {
        for (const w of Hyprland.workspaces.values)
            if (w.id === id) return w;
        return null;
    }

    // ─── Desktop switch white orb state ───
    property int focusedWs: Hyprland.focusedWorkspace?.id ?? 1
    property int prevFocusedWs: focusedWs
    property bool morphing: false
    property real morphT: 0
    property real morphX1: 13
    property real morphX2: 13
    onFocusedWsChanged: {
        if (focusedWs !== prevFocusedWs && focusedWs >= 1 && prevFocusedWs >= 1) {
            morphX1 = (prevFocusedWs - 1) * 30 + 13;
            morphX2 = (focusedWs - 1) * 30 + 13;
            morphT = 0;
            morphing = true;
            morphAnim.restart();
        }
        prevFocusedWs = focusedWs;
    }
    onMorphTChanged: if (morphing) morphCanvas.requestPaint()

    SequentialAnimation {
        id: morphAnim
        NumberAnimation {
            target: bar; property: "morphT"; from: 0; to: 1
            duration: 420
            easing.type: Easing.OutQuart
        }
        ScriptAction { script: bar.morphing = false }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ─── Mouse-leave close (ports waybar_popup.py zone logic) ───
    Process {
        id: cursorProc
        command: ["sh", "-c", "hyprctl cursorpos -j | tr -d '\\n'"]
        stdout: SplitParser {
            onRead: (l) => {
                try {
                    const pos = JSON.parse(l);
                    bar.checkZone(pos);
                } catch (e) {}
            }
        }
    }

    Timer {
        id: cursorTimer
        interval: 120
        repeat: true
        running: bar.popup !== 0
        onTriggered: {
            if (!cursorProc.running)
                cursorProc.running = true;
        }
    }

    function checkZone(pos) {
        const id = popup;
        if (id === 0) return;
        const p = id === 1 ? calPop : id === 2 ? wifiPop : id === 3 ? btPop : id === 4 ? pwrPop : null;
        if (!p) return;
        const sw = bar.screen.width;
        const left = sw - p.width - 12;
        const top = 56;
        const x = pos.x, y = pos.y;
        const inside = left <= x && x <= sw && 0 <= y && y <= top + p.height + 8;
        if (!inside)
            popup = 0;
    }

    // ═══════════════════════════════════════════════════
    //  WORKSPACE PILL COMPONENT
    // ═══════════════════════════════════════════════════

    component WsPill: Item {
        id: ws
        required property int wsNum
        required property int index
        property int version: bar.wsVersion
        property var w: {
            version; // re-evaluate when workspace list changes
            return bar.wsFor(wsNum);
        }
        readonly property bool focused: w?.focused ?? false
        readonly property bool occupied: (w?.toplevels.values.length ?? 0) > 0
        readonly property bool urgent: w?.urgent ?? false

        readonly property bool showActive: ws.focused && !bar.morphing

        implicitWidth: 26
        implicitHeight: 22

        // red glow halo behind active pill
        Rectangle {
            id: glow
            anchors.centerIn: parent
            width: parent.width
            height: parent.height
            radius: height / 2
            color: bar.red
            opacity: 0
            scale: 1.35
            visible: ws.showActive

            SequentialAnimation on opacity {
                running: ws.showActive
                loops: Animation.Infinite
                NumberAnimation { from: 0.20; to: 0.45; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.45; to: 0.20; duration: 1400; easing.type: Easing.InOutSine }
            }
        }

        Rectangle {
            id: pillRect
            anchors.fill: parent
            radius: height / 2
            border.width: 1
            border.color: ws.showActive ? bar.text
                       : ws.urgent ? bar.red
                       : ws.occupied ? Qt.rgba(1, 1, 1, 0.35)
                       : bar.line2
            color: ws.showActive ? bar.text
                 : ws.urgent ? bar.redDim
                 : "transparent"
            scale: ws.showActive ? 1.12 : ws.occupied ? 1.04 : 1.0

            Behavior on scale { SpringAnimation { spring: 3; damping: 0.22; mass: 1 } }
            Behavior on color { ColorAnimation { duration: 320; easing.type: Easing.OutBack } }
            Behavior on border.color { ColorAnimation { duration: 320; easing.type: Easing.OutBack } }

            Text {
                anchors.centerIn: parent
                text: ws.wsNum
                color: ws.showActive ? "#000000" : ws.urgent ? bar.red : ws.occupied ? bar.text : bar.muted
                font.pixelSize: 11
                font.weight: ws.showActive ? Font.Bold : Font.Medium
                font.family: bar.ff
                font.letterSpacing: 0.5

                Behavior on color { ColorAnimation { duration: 320; easing.type: Easing.OutBack } }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onWheel: (e) => {
                bar.run("hyprctl dispatch 'hl.dsp.focus({ workspace = \"" + (e.angleDelta.y > 0 ? "e+1" : "e-1") + "\" })'");
            }
            onClicked: {
                if (ws.w)
                    ws.w.activate();
                else
                    bar.run("hyprctl dispatch 'hl.dsp.focus({ workspace = " + ws.wsNum + " })'");
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  BAR PILL
    // ═══════════════════════════════════════════════════

    Rectangle {
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            id: pill
            anchors.fill: parent
            radius: bar.rad
            color: Qt.rgba(0, 0, 0, 0.92)
            border.width: 1
            border.color: bar.line2
            clip: true

            // Dot-grid overlay
            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.05)";
                    const s = 16;
                    for (let x = 8; x < width; x += s)
                        for (let y = 8; y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 4

                // ─── Logo ───
                Rectangle {
                    id: logoBtn
                    Layout.fillHeight: true
                    Layout.preferredWidth: 30
                    radius: bar.radS
                    color: lgH.containsMouse ? bar.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "●"
                        color: bar.red
                        font.pixelSize: 10
                        font.family: bar.ff
                    }
                    MouseArea {
                        id: lgH
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.run("rofi -show drun")
                    }
                }

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    color: bar.line
                }

                // ─── Workspaces (5 persistent pills) ───
                Item {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 5 * 30 - 4
                    Layout.preferredHeight: 22

                    Canvas {
                        id: morphCanvas
                        anchors.fill: parent
                        visible: bar.morphing
                        onVisibleChanged: if (visible) requestPaint()
                        onPaint: {
                            if (!bar.morphing) return;
                            const ctx = getContext("2d");
                            ctx.clearRect(0, 0, width, height);
                            const cy = height / 2;
                            const t = bar.morphT;
                            const R = 11, L = 2;
                            const x1 = bar.morphX1, x2 = bar.morphX2;
                            const r1 = R * Math.cos(Math.min(t, 1) * Math.PI / 2);
                            const r2 = R * Math.sin(Math.min(t, 1) * Math.PI / 2);
                            ctx.fillStyle = "#ffffff";
                            ctx.globalAlpha = 0.95;
                            ctx.beginPath();
                            if (r1 > 0.5) {
                                const h = L * (r1 / R);
                                ctx.arc(x1 - h, cy, r1, 0, Math.PI * 2);
                                ctx.arc(x1 + h, cy, r1, 0, Math.PI * 2);
                            }
                            if (r2 > 0.5) {
                                const h = L * (r2 / R);
                                ctx.arc(x2 - h, cy, r2, 0, Math.PI * 2);
                                ctx.arc(x2 + h, cy, r2, 0, Math.PI * 2);
                            }
                            const dx = Math.abs(x2 - x1);
                            if (dx > 2) {
                                const w = Math.sin(t * Math.PI) * Math.min(dx * 0.45, 10);
                                if (w > 0.8) ctx.arc((x1 + x2) / 2, cy, w, 0, Math.PI * 2);
                            }
                            ctx.fill();
                        }
                    }

                    Row {
                        anchors.fill: parent
                        spacing: 4
                        Repeater {
                            model: 5
                            delegate: WsPill {
                                id: wsId
                                wsNum: index + 1
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.topMargin: 8
                    Layout.bottomMargin: 8
                    color: bar.line
                }

                Item { Layout.fillWidth: true }

                // ─── Right side ───
                RowLayout {
                    spacing: 3
                    Layout.fillHeight: true

                    Rectangle {
                        id: clockBtn
                        Layout.fillHeight: true
                        Layout.preferredWidth: clockLabel.width + 26
                        radius: bar.radS
                        color: clH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            id: clockLabel
                            anchors.centerIn: parent
                            text: Qt.formatDateTime(clock.date, "HH:mm")
                            color: bar.text
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            font.family: bar.ff
                            font.letterSpacing: 1
                        }
                        MouseArea {
                            id: clH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.toggle(1)
                        }
                    }

                    Rectangle {
                        id: wifiBtn
                        Layout.fillHeight: true
                        Layout.preferredWidth: wifiLabel.width + 22
                        radius: bar.radS
                        color: wfH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            id: wifiLabel
                            anchors.centerIn: parent
                            text: {
                                if (!bar.wifiOn) return "󰤮";
                                return bar.wifiSignal >= 0 ? "󰤨 " + bar.wifiSignal + "%" : "󰤮";
                            }
                            color: bar.wifiOn && bar.wifiSignal >= 0 ? bar.text : bar.muted
                            font.pixelSize: 12
                            font.family: "JetBrainsMono Nerd Font"
                        }
                        MouseArea {
                            id: wfH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.toggle(2)
                        }
                    }

                    Rectangle {
                        id: btBtn
                        Layout.fillHeight: true
                        Layout.preferredWidth: 36
                        radius: bar.radS
                        color: btH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: bar.btOn ? "󰂯" : "󰂲"
                            color: bar.btOn ? bar.text : bar.muted
                            font.pixelSize: 13
                            font.family: "JetBrainsMono Nerd Font"
                        }
                        MouseArea {
                            id: btH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.toggle(3)
                        }
                    }

                    Rectangle {
                        id: pwrBtn
                        Layout.fillHeight: true
                        Layout.preferredWidth: 38
                        radius: bar.radS
                        color: pwH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "⏻"
                            color: pwH.containsMouse ? bar.red : bar.text
                            font.pixelSize: 15
                            font.family: "JetBrainsMono Nerd Font"
                        }
                        MouseArea {
                            id: pwH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.toggle(4)
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════

    //  CALENDAR POPUP
    // ═══════════════════════════════════════════════════

    PanelWindow {
        id: calPop
        property var btn: clockBtn
        visible: bar.popup === 1
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: 12
        color: "transparent"
        implicitWidth: 300
        implicitHeight: calBody.implicitHeight + 28

        property var now: new Date()
        property int monthOffset: 0
        property var viewDate: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)
        property int daysIn: new Date(viewDate.getFullYear(), viewDate.getMonth() + 1, 0).getDate()
        property int mondayStart: (new Date(viewDate.getFullYear(), viewDate.getMonth(), 1).getDay() + 6) % 7
        property int gridDays: 42
        property var dayNames: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
        property var dayCells: {
            const cells = [];
            for (let i = 0; i < gridDays; i++) {
                const dayNum = i - mondayStart + 1;
                const inMonth = dayNum >= 1 && dayNum <= daysIn;
                cells.push({
                    day: inMonth ? dayNum : "",
                    inMonth,
                    isToday: monthOffset === 0 && dayNum === now.getDate(),
                    isSunday: (i + 1) % 7 === 0
                });
            }
            return cells;
        }

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = 18;
                    for (let x = 9; x < width; x += s)
                        for (let y = 9; y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: calPop.visible ? 1 : 0
            y: calPop.visible ? 0 : -10
            scale: calPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: calBody
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    Text {
                        text: "‹"
                        width: 16
                        height: 14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        color: calPop.monthOffset <= 0 ? bar.muted : bar.text
                        font.pixelSize: 12
                        font.family: bar.ff

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (calPop.monthOffset > -1200) calPop.monthOffset--
                        }
                    }

                    Text {
                        text: Qt.formatDateTime(calPop.viewDate, "MMMM yyyy")
                        color: bar.text
                        font.pixelSize: 11
                        font.bold: true
                        font.family: bar.ff
                        width: 100
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        text: "›"
                        width: 16
                        height: 14
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        color: calPop.monthOffset >= 1200 ? bar.muted : bar.text
                        font.pixelSize: 12
                        font.family: bar.ff

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (calPop.monthOffset < 1200) calPop.monthOffset++
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: bar.line2
                }

                Grid {
                    columns: 7
                    spacing: 2
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: calPop.dayNames
                        Text {
                            text: modelData
                            color: bar.muted
                            font.pixelSize: 8
                            font.family: bar.ff
                            width: 34
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Repeater {
                        model: calPop.dayCells
                        Rectangle {
                            width: 34
                            height: 24
                            radius: 5
                            color: modelData.isToday ? bar.red : "transparent"
                            scale: modelData.isToday ? 1.1 : 1.0
                            Behavior on scale { SpringAnimation { spring: 3; damping: 0.2; mass: 1 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.isToday ? "#000000"
                                     : !modelData.inMonth ? Qt.rgba(0.4, 0.4, 0.44, 0.6)
                                     : modelData.isSunday ? bar.green
                                     : bar.text
                                font.pixelSize: 9
                                font.bold: modelData.isToday
                                font.family: bar.ff
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  WIFI POPUP
    // ═══════════════════════════════════════════════════

    PanelWindow {
        id: wifiPop
        property var btn: wifiBtn
        visible: bar.popup === 2
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: 12
        color: "transparent"
        implicitWidth: 380
        implicitHeight: Math.min(wifiBody.implicitHeight + 28, 420)

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = 18;
                    for (let x = 9; x < width; x += s)
                        for (let y = 9; y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: wifiPop.visible ? 1 : 0
            y: wifiPop.visible ? 0 : -10
            scale: wifiPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: wifiBody
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: "WiFi"
                    color: bar.muted
                    font.pixelSize: 10
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Row {
                    width: parent.width
                    spacing: 8

                    // toggle
                    Rectangle {
                        width: 40
                        height: 22
                        radius: 11
                        color: bar.wifiOn ? bar.green : bar.panel2
                        border.width: 1
                        border.color: bar.line2
                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            color: bar.text
                            x: bar.wifiOn ? parent.width - width - 3 : 3
                            anchors.verticalCenter: parent.verticalCenter
                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                    }

                    Text {
                        text: bar.wifiOn ? "On" : "Off"
                        color: bar.wifiOn ? bar.green : bar.muted
                        font.pixelSize: 10
                        font.family: bar.ff
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: 1; height: 1; Layout.fillWidth: true }

                    Rectangle {
                        width: 110
                        height: 24
                        radius: bar.radS
                        color: edH.containsMouse ? bar.hover : bar.panel2
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "OPEN EDITOR"
                            color: bar.text
                            font.pixelSize: 8
                            font.bold: true
                            font.family: bar.ff
                            font.letterSpacing: 1
                        }
                        MouseArea {
                            id: edH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { bar.close(); bar.run("nm-connection-editor"); }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Text {
                    text: "NETWORKS"
                    color: bar.muted
                    font.pixelSize: 8
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Column {
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: bar.wifiDevice ? bar.wifiDevice.networks : null

                        Rectangle {
                            width: wifiBody.width
                            height: 34
                            radius: bar.radS
                            color: nwH.containsMouse ? bar.hover : bar.panel2
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Column {
                                    width: parent.width - 90
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text {
                                        text: modelData?.name ?? ""
                                        color: modelData?.connected ? bar.text : (modelData?.known ? bar.text : bar.muted)
                                        font.pixelSize: 10
                                        font.family: bar.ff
                                        width: parent.width
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData?.connected ? "Connected" : (modelData?.security ?? "Open")
                                        color: modelData?.connected ? bar.green : bar.muted
                                        font.pixelSize: 8
                                        font.family: bar.ff
                                    }
                                }

                                Row {
                                    spacing: 2
                                    anchors.verticalCenter: parent.verticalCenter
                                    Repeater {
                                        model: 4
                                        Rectangle {
                                            width: 3
                                            height: 4 + index * 3
                                            radius: 1
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: index < Math.ceil((modelData?.signalStrength ?? 0) / 25) ? bar.red : Qt.rgba(1, 1, 1, 0.12)
                                        }
                                    }
                                }

                                Text {
                                    text: Math.round(modelData?.signalStrength ?? 0) + "%"
                                    color: bar.muted
                                    font.pixelSize: 9
                                    font.family: bar.ff
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: nwH
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData?.connected) return;
                                    bar.run("nmcli dev wifi connect '" + (modelData?.name ?? "").replace(/'/g, "'\\''") + "'");
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  BLUETOOTH POPUP
    // ═══════════════════════════════════════════════════

    PanelWindow {
        id: btPop
        property var btn: btBtn
        visible: bar.popup === 3
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: 12
        color: "transparent"
        implicitWidth: 380
        implicitHeight: btBody.implicitHeight + 28

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = 18;
                    for (let x = 9; x < width; x += s)
                        for (let y = 9; y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: btPop.visible ? 1 : 0
            y: btPop.visible ? 0 : -10
            scale: btPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: btBody
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: "BLUETOOTH"
                    color: bar.muted
                    font.pixelSize: 10
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Row {
                    width: parent.width
                    spacing: 8

                    Rectangle {
                        width: 40
                        height: 22
                        radius: 11
                        color: bar.btOn ? bar.green : bar.panel2
                        border.width: 1
                        border.color: bar.line2
                        Rectangle {
                            width: 16
                            height: 16
                            radius: 8
                            color: bar.text
                            x: bar.btOn ? parent.width - width - 3 : 3
                            anchors.verticalCenter: parent.verticalCenter
                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = bar.btAdapter;
                                if (a) a.enabled = !a.enabled;
                            }
                        }
                    }

                    Text {
                        text: bar.btOn ? "On" : "Off"
                        color: bar.btOn ? bar.green : bar.muted
                        font.pixelSize: 10
                        font.family: bar.ff
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: 1; height: 1; Layout.fillWidth: true }

                    Rectangle {
                        width: 110
                        height: 24
                        radius: bar.radS
                        color: bmH.containsMouse ? bar.hover : bar.panel2
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "BLUEMAN"
                            color: bar.text
                            font.pixelSize: 8
                            font.bold: true
                            font.family: bar.ff
                            font.letterSpacing: 1
                        }
                        MouseArea {
                            id: bmH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { bar.close(); bar.run("blueman-manager"); }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Text {
                    text: "DEVICES"
                    color: bar.muted
                    font.pixelSize: 8
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Column {
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: bar.btAdapter ? bar.btAdapter.devices : null

                        Rectangle {
                            width: btBody.width
                            height: 34
                            radius: bar.radS
                            color: bdH.containsMouse ? bar.hover : bar.panel2
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: "󰂯"
                                    color: modelData?.connected ? bar.green : bar.muted
                                    font.pixelSize: 12
                                    font.family: "JetBrainsMono Nerd Font"
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: modelData?.name ?? "Unknown"
                                    color: modelData?.connected ? bar.text : bar.muted
                                    font.pixelSize: 10
                                    font.family: bar.ff
                                    anchors.verticalCenter: parent.verticalCenter
                                    Layout.fillWidth: true
                                }

                                Item { width: 1; height: 1; Layout.fillWidth: true }

                                Text {
                                    text: modelData?.connected ? "Connected" : "Disconnected"
                                    color: modelData?.connected ? bar.green : bar.muted
                                    font.pixelSize: 8
                                    font.family: bar.ff
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: bdH
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const d = modelData;
                                    if (!d) return;
                                    if (d.connected) d.disconnect();
                                    else if (d.paired) d.connect();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  POWER POPUP
    // ═══════════════════════════════════════════════════

    PanelWindow {
        id: pwrPop
        property var btn: pwrBtn
        visible: bar.popup === 4
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: 12
        color: "transparent"
        implicitWidth: 360
        implicitHeight: pwrBody.implicitHeight + 28

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = 18;
                    for (let x = 9; x < width; x += s)
                        for (let y = 9; y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: pwrPop.visible ? 1 : 0
            y: pwrPop.visible ? 0 : -10
            scale: pwrPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: pwrBody
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: "POWER"
                    color: bar.muted
                    font.pixelSize: 10
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Repeater {
                    model: [
                        { label: "Lock",     cmd: "loginctl lock-session",         icon: "󰌾", danger: false },
                        { label: "Logout",   cmd: "hyprctl dispatch 'hl.dsp.exit()'", icon: "󰍃", danger: true },
                        { label: "Sleep",    cmd: "systemctl suspend",             icon: "󰤄", danger: false },
                        { label: "Restart",  cmd: "systemctl reboot",              icon: "󰜉", danger: true },
                        { label: "Shut Down", cmd: "systemctl poweroff",           icon: "⏻",  danger: true }
                    ]

                    Rectangle {
                        width: pwrBody.width
                        height: 38
                        radius: bar.radS
                        color: pwH.containsMouse ? (modelData.danger ? bar.redDim : bar.hover) : bar.panel2
                        border.width: 1
                        border.color: modelData.danger ? bar.red : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            Text {
                                text: modelData.icon
                                color: modelData.danger ? bar.red : bar.text
                                font.pixelSize: 14
                                font.family: "JetBrainsMono Nerd Font"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: modelData.label
                                color: modelData.danger ? bar.red : bar.text
                                font.pixelSize: 11
                                font.family: bar.ff
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: pwH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { bar.close(); bar.run(modelData.cmd); }
                        }
                    }
                }
            }
        }
    }
}
}
