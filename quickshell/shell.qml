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
//  Rounded floating bar. Popups: calendar / wifi / bluetooth / power /
//  settings. Responsive (percent-scaled), persistent settings, lockscreen.
// =====================================================================

ShellRoot {
PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    color: "transparent"

    // ─── Responsive scaling: everything is a % of the reference 1080p size ───
    readonly property real baseScale: Math.min(Math.max((bar.screen ? bar.screen.height : 1080) / 1080, 0.55), 1.6)
    readonly property real scale: bar.baseScale * (bar.set ? bar.set.size : 1)
    function fs(p) { return Math.round(p * bar.scale) }

    exclusiveZone: bar.fs(48)
    margins { top: bar.fs(8); left: bar.fs(12); right: bar.fs(12) }
    implicitHeight: bar.fs(40)

    readonly property color bg:      "#000000"
    readonly property color panel:   "#050507"
    readonly property color panel2:  "#0a0a0d"
    readonly property color hover:   "#14141a"
    readonly property color line:    "#16161a"
    readonly property color line2:   "#22222a"
    readonly property color text:    "#ffffff"
    readonly property color muted:   "#7e7e86"
    readonly property color green:   "#30d158"
    readonly property color cardBg:  Qt.rgba(0, 0, 0, (bar.set ? bar.set.opacity : 92) / 100)
    readonly property string ff:     "JetBrainsMono Nerd Font"
    readonly property int   rad:     bar.fs(bar.set.radius === "sm" ? 10 : bar.set.radius === "lg" ? 22 : 16)
    readonly property int   radS:    bar.fs(10)

    // ─── Accent color (settings-driven) ───
    function accentColor(k) {
        switch (k) {
            case "green":  return "#30d158";
            case "blue":   return "#4aa8ff";
            case "orange": return "#ff9f0a";
            case "purple": return "#bf5af2";
            case "white":  return "#ffffff";
            default:       return "#ff3b30";
        }
    }
    readonly property color accent: bar.accentColor(bar.set ? bar.set.accent : "red")
    readonly property color accentDim: Qt.rgba(bar.accent.r, bar.accent.g, bar.accent.b, 0.16)

    // ─── Persistent settings ───
    property alias set: setObj
    QtObject {
        id: setObj
        property string accent: "red"
        property real size: 1.0
        property string radius: "md"
        property string clockFormat: "24h"
        property bool showDate: true
        property string fontFamily: "JetBrainsMono Nerd Font"
        property real fontSize: 1.0
        property string workspaceCount: "5" 
        property int opacity: 92
        property bool dots: true
        property bool showLogo: true
        property bool showWorkspaces: true
        property bool showClock: true
        property bool showWifi: true
        property bool showBt: true
        property bool showPwr: true
        property int anim: 200
        property string pin: ""
    }

    function saveSettings() {
        const s = bar.set;
        const obj = {
            accent: s.accent, size: s.size, radius: s.radius, opacity: s.opacity,
            dots: s.dots, showLogo: s.showLogo, showWorkspaces: s.showWorkspaces,
            showClock: s.showClock, showWifi: s.showWifi, showBt: s.showBt,
            showPwr: s.showPwr, anim: s.anim, pin: s.pin
        };
        bar.run("mkdir -p ~/.config/quickshell && echo '" + JSON.stringify(obj) + "' > ~/.config/quickshell/settings.json");
        initTheme(s.accent);
    }

    Process {
        id: settingsLoad
        command: ["sh", "-c", "cat ~/.config/quickshell/settings.json 2>/dev/null"]
        stdout: SplitParser {
            onRead: (l) => {
                try {
                    const obj = JSON.parse(l);
                    for (const k in obj)
                        if (k in bar.set) bar.set[k] = obj[k];
                } catch (e) {}
            }
        }
    }
    Component.onCompleted: settingsLoad.running = true

    // ─── Popup state / actions ───
    property int popup: 0
        function close() { popup = 0 }
    function toggle(id) { popup = popup === id ? 0 : id }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // ─── Lockscreen state ───
    property bool locked: false
    property string lockPin: ""
    property string storedPassword: readPasswordFile()
    property bool usePassword: false
    property bool lockErr: false
    function lock() { bar.close(); bar.visible = false; locked = true; lockPin = ""; lockErr = false }
    function unlock() { locked = false; bar.visible = true; lockPin = ""; lockErr = false }
    function readPasswordFile() {
    var result = "";
    try {
        var f = new File("file:///home/warre/.config/quickshell/password");
        if (f.exists) {
            var s = f.read();
            result = s.dataAsString().replace("\n", "");
        }
    } catch (e) {}
    return result;
}

function savePasswordFile(password) {
    try {
        var f = new File("file:///home/warre/.config/quickshell/password");
        f.writeText(password + "\n");
    } catch (e) {}
}

function accentHex(accent) {
    var accentMap = {red: "#ff3b30", green: "#30d158", blue: "#4aa8ff", orange: "#ff9f0a", purple: "#bf5af2", white: "#ffffff"};
    return accent in accentMap ? accentMap[accent] : accent;
}

function updateKittyAccent(accentHex) {
    var kittyPath = "/home/warre/.config/kitty/kitty.conf";
    var f = new File("file:///home/warre/.config/kitty/kitty.conf");
    var content = f.read();
    content = content.replace("color1 #ff3b30", "color1 " + accentHex);
    f.writeText(content);
}

function updateFirefoxAccent(accentHex) {
    var firefoxPath = "/home/warre/.config/mozilla/firefox/0lxo1cys.default-release/chrome/userChrome.css";
    try {
        var f = new File("file:///home/warre/.config/mozilla/firefox/0lxo1cys.default-release/chrome/userChrome.css");
        if (f.exists) {
            var content = f.read();
            content = content.replace(/#ff3b30/g, accentHex);
            f.writeText(content);
        }
    } catch (e) {}
}

function updateHyprlandBorder(accentHex) {
    bar.run("hyprctl keyword general:col.active_border " + accentHex);
    bar.run("hyprctl reload");
}

function initTheme(accent) {
    var hex = accentHex(accent);
    updateKittyAccent(hex);
    updateFirefoxAccent(hex);
    updateHyprlandBorder(hex);
}



// Poll for external lock trigger (e.g. a hyprland keybind touching /tmp/qs-lock)
    Process {
        id: lockCheck
        command: ["sh", "-c", "test -f /tmp/qs-lock && echo LOCK"]
        stdout: SplitParser {
            onRead: (l) => {
                if (l.trim() === "LOCK") {
                    bar.run("rm -f /tmp/qs-lock");
                    bar.lock();
                }
            }
        }
    }
    Timer {
        interval: 250
        repeat: true
        running: !bar.locked
        onTriggered: { if (!lockCheck.running) lockCheck.running = true }
    }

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
    property real morphX1: bar.fs(13)
    property real morphX2: bar.fs(13)
    onFocusedWsChanged: {
        if (focusedWs !== prevFocusedWs && focusedWs >= 1 && prevFocusedWs >= 1) {
            morphX1 = (prevFocusedWs - 1) * bar.fs(30) + bar.fs(13);
            morphX2 = (focusedWs - 1) * bar.fs(30) + bar.fs(13);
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

    // ─── Mouse-leave close ───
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
        const p = id === 1 ? calPop : id === 2 ? wifiPop : id === 3 ? btPop : id === 4 ? pwrPop : id === 5 ? setPop : null;
        if (!p) return;
        const sw = bar.screen.width;
        const left = sw - p.width - bar.fs(12);
        const top = bar.fs(56);
        const x = pos.x, y = pos.y;
        const inside = left <= x && x <= sw && 0 <= y && y <= top + p.height + bar.fs(8);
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

        implicitWidth: bar.fs(26)
        implicitHeight: bar.fs(22)

        // accent glow halo behind active pill
        Rectangle {
            id: glow
            anchors.centerIn: parent
            width: parent.width
            height: parent.height
            radius: height / 2
            color: bar.accent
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
                       : ws.urgent ? bar.accent
                       : ws.occupied ? Qt.rgba(1, 1, 1, 0.35)
                       : bar.line2
            color: ws.showActive ? bar.text
                 : ws.urgent ? bar.accentDim
                 : "transparent"
            scale: ws.showActive ? 1.12 : ws.occupied ? 1.04 : 1.0

            Behavior on scale { SpringAnimation { spring: 3; damping: 0.22; mass: 1 } }
            Behavior on color { ColorAnimation { duration: 320; easing.type: Easing.OutBack } }
            Behavior on border.color { ColorAnimation { duration: 320; easing.type: Easing.OutBack } }

            Text {
                anchors.centerIn: parent
                text: ws.wsNum
                color: ws.showActive ? "#000000" : ws.urgent ? bar.accent : ws.occupied ? bar.text : bar.muted
                font.pixelSize: bar.fs(11)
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
    //  SETTINGS CONTROL COMPONENTS
    // ═══════════════════════════════════════════════════

    component SetToggle: Rectangle {
        property bool on: false
        signal toggled(bool v)
        width: bar.fs(40)
        height: bar.fs(22)
        radius: bar.fs(11)
        color: on ? bar.green : bar.panel2
        border.width: 1
        border.color: bar.line2
        Rectangle {
            width: bar.fs(16)
            height: bar.fs(16)
            radius: bar.fs(8)
            color: bar.text
            x: parent.on ? parent.width - width - bar.fs(3) : bar.fs(3)
            anchors.verticalCenter: parent.verticalCenter
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: toggled(!on)
        }
    }

    component SetChoice: Rectangle {
        required property string label
        required property bool selected
        signal chosen()
        width: bar.fs(64)
        height: bar.fs(26)
        radius: bar.radS
        color: selected ? bar.accent : bar.panel2
        border.width: 1
        border.color: selected ? "transparent" : bar.line2
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: label
            color: selected ? "#000000" : bar.text
            font.pixelSize: bar.fs(9)
            font.bold: true
            font.family: bar.ff
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: chosen()
        }
    }

    component SetRow: Item {
        required property string label
        default property alias content: row.data
        Layout.fillWidth: true
        implicitHeight: bar.fs(30)
        RowLayout {
            id: row
            anchors.fill: parent
            spacing: bar.fs(8)
            Text {
                text: label
                color: bar.text
                font.pixelSize: bar.fs(10)
                font.family: bar.ff
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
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
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.05)";
                    const s = bar.fs(16);
                    for (let x = bar.fs(8); x < width; x += s)
                        for (let y = bar.fs(8); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: bar.fs(8)
                anchors.rightMargin: bar.fs(8)
                spacing: bar.fs(4)

                // ─── Logo ───
                Rectangle {
                    id: logoBtn
                    visible: bar.set ? bar.set.showLogo : true
                    Layout.fillHeight: true
                    Layout.preferredWidth: bar.fs(30)
                    radius: bar.radS
                    color: lgH.containsMouse ? bar.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Text {
                        anchors.centerIn: parent
                        text: "●"
                        color: bar.accent
                        font.pixelSize: bar.fs(10)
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
                    visible: logoBtn.visible
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.topMargin: bar.fs(8)
                    Layout.bottomMargin: bar.fs(8)
                    color: bar.line
                }

                // ─── Workspaces (5 persistent pills) ───
                Item {
                    visible: bar.set ? bar.set.showWorkspaces : true
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: 5 * bar.fs(30) - bar.fs(4)
                    Layout.preferredHeight: bar.fs(22)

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
                            const R = bar.fs(11), L = bar.fs(2);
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
                        spacing: bar.fs(4)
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
                    visible: bar.set ? bar.set.showWorkspaces : true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    Layout.topMargin: bar.fs(8)
                    Layout.bottomMargin: bar.fs(8)
                    color: bar.line
                }

                Item { Layout.fillWidth: true }

                // ─── Right side ───
                RowLayout {
                    spacing: bar.fs(3)
                    Layout.fillHeight: true

                    Rectangle {
                        id: clockBtn
                        visible: bar.set ? bar.set.showClock : true
                        Layout.fillHeight: true
                        Layout.preferredWidth: clockLabel.width + bar.fs(26)
                        radius: bar.radS
                        color: clH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            id: clockLabel
                            anchors.centerIn: parent
                            text: bar.set.clockFormat === "12h" 
                                ? Qt.formatDateTime(clock.date, "hh:mm:ss AP")
                                : Qt.formatDateTime(clock.date, "HH:mm")
                                + (bar.set.showDate ? " " + Qt.formatDateTime(clock.date, "dddd, MMMM d") : "")
                            color: bar.text
                            font.pixelSize: bar.fs(13)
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
                        visible: bar.set ? bar.set.showWifi : true
                        Layout.fillHeight: true
                        Layout.preferredWidth: wifiLabel.width + bar.fs(22)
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
                            font.pixelSize: bar.fs(12)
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
                        visible: bar.set ? bar.set.showBt : true
                        Layout.fillHeight: true
                        Layout.preferredWidth: bar.fs(36)
                        radius: bar.radS
                        color: btH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: bar.btOn ? "󰂯" : "󰂲"
                            color: bar.btOn ? bar.text : bar.muted
                            font.pixelSize: bar.fs(13)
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
                        visible: bar.set ? bar.set.showPwr : true
                        Layout.fillHeight: true
                        Layout.preferredWidth: bar.fs(38)
                        radius: bar.radS
                        color: pwH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "⏻"
                            color: pwH.containsMouse ? bar.accent : bar.text
                            font.pixelSize: bar.fs(15)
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

                    Rectangle {
                        id: setBtn
                        Layout.fillHeight: true
                        Layout.preferredWidth: bar.fs(36)
                        radius: bar.radS
                        color: stH.containsMouse ? bar.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "⚙"
                            color: bar.popup === 5 ? bar.accent : bar.text
                            font.pixelSize: bar.fs(13)
                            font.family: "JetBrainsMono Nerd Font"
                        }
                        MouseArea {
                            id: stH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.toggle(5)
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
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(300)
        implicitHeight: calBody.implicitHeight + bar.fs(28)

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
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = bar.fs(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: calPop.visible ? 1 : 0
            y: calPop.visible ? 0 : -bar.fs(10)
            scale: calPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.set.anim; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: calBody
                anchors.fill: parent
                anchors.margins: bar.fs(14)
                spacing: bar.fs(10)

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: bar.fs(10)

                    Text {
                        text: "‹"
                        width: bar.fs(16)
                        height: bar.fs(14)
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        color: calPop.monthOffset <= 0 ? bar.muted : bar.text
                        font.pixelSize: bar.fs(12)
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
                        font.pixelSize: bar.fs(11)
                        font.bold: true
                        font.family: bar.ff
                        width: bar.fs(100)
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        text: "›"
                        width: bar.fs(16)
                        height: bar.fs(14)
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        color: calPop.monthOffset >= 1200 ? bar.muted : bar.text
                        font.pixelSize: bar.fs(12)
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
                    spacing: bar.fs(2)
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: calPop.dayNames
                        Text {
                            text: modelData
                            color: bar.muted
                            font.pixelSize: bar.fs(8)
                            font.family: bar.ff
                            width: bar.fs(34)
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Repeater {
                        model: calPop.dayCells
                        Rectangle {
                            width: bar.fs(34)
                            height: bar.fs(24)
                            radius: bar.fs(5)
                            color: modelData.isToday ? bar.accent : "transparent"
                            scale: modelData.isToday ? 1.1 : 1.0
                            Behavior on scale { SpringAnimation { spring: 3; damping: 0.2; mass: 1 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.isToday ? "#000000"
                                     : !modelData.inMonth ? Qt.rgba(0.4, 0.4, 0.44, 0.6)
                                     : modelData.isSunday ? bar.green
                                     : bar.text
                                font.pixelSize: bar.fs(9)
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
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(380)
        implicitHeight: Math.min(wifiBody.implicitHeight + bar.fs(28), bar.fs(420))

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = bar.fs(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: wifiPop.visible ? 1 : 0
            y: wifiPop.visible ? 0 : -bar.fs(10)
            scale: wifiPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.set.anim; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: wifiBody
                anchors.fill: parent
                anchors.margins: bar.fs(14)
                spacing: bar.fs(8)

                Text {
                    text: "WiFi"
                    color: bar.muted
                    font.pixelSize: bar.fs(10)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Row {
                    width: parent.width
                    spacing: bar.fs(8)

                    // toggle
                    Rectangle {
                        width: bar.fs(40)
                        height: bar.fs(22)
                        radius: bar.fs(11)
                        color: bar.wifiOn ? bar.green : bar.panel2
                        border.width: 1
                        border.color: bar.line2
                        Rectangle {
                            width: bar.fs(16)
                            height: bar.fs(16)
                            radius: bar.fs(8)
                            color: bar.text
                            x: bar.wifiOn ? parent.width - width - bar.fs(3) : bar.fs(3)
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
                        font.pixelSize: bar.fs(10)
                        font.family: bar.ff
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: 1; height: 1; Layout.fillWidth: true }

                    Rectangle {
                        width: bar.fs(110)
                        height: bar.fs(24)
                        radius: bar.radS
                        color: edH.containsMouse ? bar.hover : bar.panel2
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "OPEN EDITOR"
                            color: bar.text
                            font.pixelSize: bar.fs(8)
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
                    font.pixelSize: bar.fs(8)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Column {
                    width: parent.width
                    spacing: bar.fs(2)

                    Repeater {
                        model: bar.wifiDevice ? bar.wifiDevice.networks : null

                        Rectangle {
                            width: wifiBody.width
                            height: bar.fs(34)
                            radius: bar.radS
                            color: nwH.containsMouse ? bar.hover : bar.panel2
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: bar.fs(10)
                                anchors.rightMargin: bar.fs(10)
                                spacing: bar.fs(8)

                                Column {
                                    width: parent.width - bar.fs(90)
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text {
                                        text: modelData?.name ?? ""
                                        color: modelData?.connected ? bar.text : (modelData?.known ? bar.text : bar.muted)
                                        font.pixelSize: bar.fs(10)
                                        font.family: bar.ff
                                        width: parent.width
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData?.connected ? "Connected" : (modelData?.security ?? "Open")
                                        color: modelData?.connected ? bar.green : bar.muted
                                        font.pixelSize: bar.fs(8)
                                        font.family: bar.ff
                                    }
                                }

                                Row {
                                    spacing: bar.fs(2)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Repeater {
                                        model: 4
                                        Rectangle {
                                            width: bar.fs(3)
                                            height: bar.fs(4) + index * bar.fs(3)
                                            radius: 1
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: index < Math.ceil((modelData?.signalStrength ?? 0) / 25) ? bar.accent : Qt.rgba(1, 1, 1, 0.12)
                                        }
                                    }
                                }

                                Text {
                                    text: Math.round(modelData?.signalStrength ?? 0) + "%"
                                    color: bar.muted
                                    font.pixelSize: bar.fs(9)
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
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(380)
        implicitHeight: btBody.implicitHeight + bar.fs(28)

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = bar.fs(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: btPop.visible ? 1 : 0
            y: btPop.visible ? 0 : -bar.fs(10)
            scale: btPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.set.anim; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: btBody
                anchors.fill: parent
                anchors.margins: bar.fs(14)
                spacing: bar.fs(8)

                Text {
                    text: "BLUETOOTH"
                    color: bar.muted
                    font.pixelSize: bar.fs(10)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Row {
                    width: parent.width
                    spacing: bar.fs(8)

                    Rectangle {
                        width: bar.fs(40)
                        height: bar.fs(22)
                        radius: bar.fs(11)
                        color: bar.btOn ? bar.green : bar.panel2
                        border.width: 1
                        border.color: bar.line2
                        Rectangle {
                            width: bar.fs(16)
                            height: bar.fs(16)
                            radius: bar.fs(8)
                            color: bar.text
                            x: bar.btOn ? parent.width - width - bar.fs(3) : bar.fs(3)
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
                        font.pixelSize: bar.fs(10)
                        font.family: bar.ff
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item { width: 1; height: 1; Layout.fillWidth: true }

                    Rectangle {
                        width: bar.fs(110)
                        height: bar.fs(24)
                        radius: bar.radS
                        color: bmH.containsMouse ? bar.hover : bar.panel2
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: "BLUEMAN"
                            color: bar.text
                            font.pixelSize: bar.fs(8)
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
                    font.pixelSize: bar.fs(8)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Column {
                    width: parent.width
                    spacing: bar.fs(2)

                    Repeater {
                        model: bar.btAdapter ? bar.btAdapter.devices : null

                        Rectangle {
                            width: btBody.width
                            height: bar.fs(34)
                            radius: bar.radS
                            color: bdH.containsMouse ? bar.hover : bar.panel2
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: bar.fs(10)
                                anchors.rightMargin: bar.fs(10)
                                spacing: bar.fs(8)

                                Text {
                                    text: "󰂯"
                                    color: modelData?.connected ? bar.green : bar.muted
                                    font.pixelSize: bar.fs(12)
                                    font.family: "JetBrainsMono Nerd Font"
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: modelData?.name ?? "Unknown"
                                    color: modelData?.connected ? bar.text : bar.muted
                                    font.pixelSize: bar.fs(10)
                                    font.family: bar.ff
                                    anchors.verticalCenter: parent.verticalCenter
                                    Layout.fillWidth: true
                                }

                                Item { width: 1; height: 1; Layout.fillWidth: true }

                                Text {
                                    text: modelData?.connected ? "Connected" : "Disconnected"
                                    color: modelData?.connected ? bar.green : bar.muted
                                    font.pixelSize: bar.fs(8)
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
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(360)
        implicitHeight: pwrBody.implicitHeight + bar.fs(28)

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = bar.fs(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: pwrPop.visible ? 1 : 0
            y: pwrPop.visible ? 0 : -bar.fs(10)
            scale: pwrPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.set.anim; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Column {
                id: pwrBody
                anchors.fill: parent
                anchors.margins: bar.fs(14)
                spacing: bar.fs(8)

                Text {
                    text: "POWER"
                    color: bar.muted
                    font.pixelSize: bar.fs(10)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Rectangle { width: parent.width; height: 1; color: bar.line2 }

                Repeater {
                    model: [
                        { label: "Lock",     action: "lock",         icon: "󰌾", danger: false },
                        { label: "Logout",   cmd: "hyprctl dispatch 'hl.dsp.exit()'", icon: "󰍃", danger: true },
                        { label: "Sleep",    cmd: "systemctl suspend",             icon: "󰤄", danger: false },
                        { label: "Restart",  cmd: "systemctl reboot",              icon: "󰜉", danger: true },
                        { label: "Shut Down", cmd: "systemctl poweroff",           icon: "⏻",  danger: true }
                    ]

                    Rectangle {
                        width: pwrBody.width
                        height: bar.fs(38)
                        radius: bar.radS
                        color: pwH.containsMouse ? (modelData.danger ? bar.accentDim : bar.hover) : bar.panel2
                        border.width: 1
                        border.color: modelData.danger ? bar.accent : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: bar.fs(12)
                            anchors.rightMargin: bar.fs(12)
                            spacing: bar.fs(12)

                            Text {
                                text: modelData.icon
                                color: modelData.danger ? bar.accent : bar.text
                                font.pixelSize: bar.fs(14)
                                font.family: "JetBrainsMono Nerd Font"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: modelData.label
                                color: modelData.danger ? bar.accent : bar.text
                                font.pixelSize: bar.fs(11)
                                font.family: bar.ff
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: pwH
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                bar.close();
                                if (modelData.action === "lock") bar.lock();
                                else bar.run(modelData.cmd);
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  SETTINGS POPUP
    // ═══════════════════════════════════════════════════

    PanelWindow {
        id: setPop
        property var btn: setBtn
        visible: bar.popup === 5
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(320)
        implicitHeight: Math.min(setBody.implicitHeight + bar.fs(28), bar.fs(620))

        Rectangle {
            anchors.fill: parent
            color: bar.cardBg
            radius: bar.rad
            border.width: 1
            border.color: bar.line2
            clip: true

            Canvas {
                anchors.fill: parent
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.045)";
                    const s = bar.fs(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: setPop.visible ? 1 : 0
            y: setPop.visible ? 0 : -bar.fs(10)
            scale: setPop.visible ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.set.anim; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

            Flickable {
                id: setScroll
                anchors.fill: parent
                anchors.margins: bar.fs(14)
                contentHeight: setBody.implicitHeight
                clip: true

                Column {
                    id: setBody
                    width: parent.width
                    spacing: bar.fs(10)

                    Text {
                        text: "SETTINGS"
                        color: bar.muted
                        font.pixelSize: bar.fs(10)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "ACCENT"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(8)
                        Repeater {
                            model: [["red","#ff3b30"],["green","#30d158"],["blue","#4aa8ff"],["orange","#ff9f0a"],["purple","#bf5af2"],["white","#ffffff"]]
                            Rectangle {
                                width: bar.fs(24)
                                height: bar.fs(24)
                                radius: bar.fs(12)
                                color: modelData[1]
                                border.width: bar.set.accent === modelData[0] ? 2 : 1
                                border.color: bar.set.accent === modelData[0] ? bar.text : "transparent"
                                Behavior on border.width { NumberAnimation { duration: 120 } }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { bar.set.accent = modelData[0]; bar.saveSettings() }
                                }
                            }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "BAR SIZE"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(6)
                        SetChoice { label: "SMALL";   selected: bar.set.size === 0.85; onChosen: { bar.set.size = 0.85; bar.saveSettings() } }
                        SetChoice { label: "DEFAULT"; selected: bar.set.size === 1.0;  onChosen: { bar.set.size = 1.0;  bar.saveSettings() } }
                        SetChoice { label: "LARGE";   selected: bar.set.size === 1.2;  onChosen: { bar.set.size = 1.2;  bar.saveSettings() } }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "CORNER RADIUS"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(6)
                        SetChoice { label: "SMALL";   selected: bar.set.radius === "sm"; onChosen: { bar.set.radius = "sm"; bar.saveSettings() } }
                        SetChoice { label: "DEFAULT"; selected: bar.set.radius === "md"; onChosen: { bar.set.radius = "md"; bar.saveSettings() } }
                        SetChoice { label: "LARGE";   selected: bar.set.radius === "lg"; onChosen: { bar.set.radius = "lg"; bar.saveSettings() } }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "BACKGROUND"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(6)
                        SetChoice { label: "80%";  selected: bar.set.opacity === 80; onChosen: { bar.set.opacity = 80;  bar.saveSettings() } }
                        SetChoice { label: "92%";  selected: bar.set.opacity === 92; onChosen: { bar.set.opacity = 92;  bar.saveSettings() } }
                        SetChoice { label: "100%"; selected: bar.set.opacity === 100; onChosen: { bar.set.opacity = 100; bar.saveSettings() } }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "ANIMATION SPEED"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(6)
                        SetChoice { label: "FAST";   selected: bar.set.anim === 120; onChosen: { bar.set.anim = 120; bar.saveSettings() } }
                        SetChoice { label: "NORMAL"; selected: bar.set.anim === 200; onChosen: { bar.set.anim = 200; bar.saveSettings() } }
                        SetChoice { label: "SLOW";   selected: bar.set.anim === 320; onChosen: { bar.set.anim = 320; bar.saveSettings() } }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "SHOW"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    SetRow {
                        label: "Logo"
                        SetToggle { on: bar.set.showLogo; onToggled: (v) => { bar.set.showLogo = v; bar.saveSettings() } }
                    }
                    SetRow {
                        label: "Workspaces"
                        SetToggle { on: bar.set.showWorkspaces; onToggled: (v) => { bar.set.showWorkspaces = v; bar.saveSettings() } }
                    }
SetRow {
                    label: "Clock"
                    SetToggle { on: bar.set.showClock; onToggled: (v) => { bar.set.showClock = v; bar.saveSettings() } }
                }
                SetRow {
                    label: "Clock format"
                    SetChoice { label: "24h";   selected: bar.set.clockFormat !== "12h"; onChosen: { bar.set.clockFormat = "24h"; bar.saveSettings() } }
                    SetChoice { label: "12h";   selected: bar.set.clockFormat === "12h"; onChosen: { bar.set.clockFormat = "12h"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Show date"
                    SetToggle { on: bar.set.showDate; onToggled: (v) => { bar.set.showDate = v; bar.saveSettings() } }
                }
                SetRow {
                    label: "WiFi"
                        SetToggle { on: bar.set.showWifi; onToggled: (v) => { bar.set.showWifi = v; bar.saveSettings() } }
                    }
                    SetRow {
                        label: "Bluetooth"
                        SetToggle { on: bar.set.showBt; onToggled: (v) => { bar.set.showBt = v; bar.saveSettings() } }
                    }
                    SetRow {
                        label: "Power"
                        SetToggle { on: bar.set.showPwr; onToggled: (v) => { bar.set.showPwr = v; bar.saveSettings() } }
                    }
SetRow {
                    label: "Use password"
                SetRow {
                    label: "Font size"
                    SetChoice { label: "SMALL";   selected: bar.set.fontSize === 0.85; onChosen: { bar.set.fontSize = 0.85; bar.saveSettings() } }
                    SetChoice { label: "DEFAULT"; selected: bar.set.fontSize === 1.0;  onChosen: { bar.set.fontSize = 1.0;  bar.saveSettings() } }
                    SetChoice { label: "LARGE";   selected: bar.set.fontSize === 1.2;  onChosen: { bar.set.fontSize = 1.2;  bar.saveSettings() } }
                }
                SetRow {
                    label: "Workspace count"
                    SetChoice { label: "3";     selected: bar.set.workspaceCount === "3"; onChosen: { bar.set.workspaceCount = "3"; bar.saveSettings() } }
                    SetChoice { label: "5";     selected: bar.set.workspaceCount === "5"; onChosen: { bar.set.workspaceCount = "5"; bar.saveSettings() } }
                    SetChoice { label: "7";     selected: bar.set.workspaceCount === "7"; onChosen: { bar.set.workspaceCount = "7"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Accent color"
                    SetChoice { label: "RED";     selected: bar.set.accent === "red"; onChosen: { bar.set.accent = "red"; bar.saveSettings() } }
                    SetChoice { label: "GREEN";   selected: bar.set.accent === "green"; onChosen: { bar.set.accent = "green"; bar.saveSettings() } }
                    SetChoice { label: "BLUE";    selected: bar.set.accent === "blue"; onChosen: { bar.set.accent = "blue"; bar.saveSettings() } }
                    SetChoice { label: "ORANGE";  selected: bar.set.accent === "orange"; onChosen: { bar.set.accent = "orange"; bar.saveSettings() } }
                    SetChoice { label: "PURPLE";  selected: bar.set.accent === "purple"; onChosen: { bar.set.accent = "purple"; bar.saveSettings() } }
                    SetChoice { label: "WHITE";   selected: bar.set.accent === "white"; onChosen: { bar.set.accent = "white"; bar.saveSettings() } }
                }
                    SetToggle { on: bar.set.usePassword; onToggled: (v) => { bar.set.usePassword = v; bar.saveSettings() } }
                }
                SetRow {
                    label: "Dot grid"
                    SetToggle { on: bar.set.dots; onToggled: (v) => { bar.set.dots = v; bar.saveSettings() } }
                }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Text {
                        text: "LOCKSCREEN PIN"
                        color: bar.muted
                        font.pixelSize: bar.fs(8)
                        font.bold: true
                        font.family: bar.ff
                        font.letterSpacing: 2
                    }

                    Row {
                        spacing: bar.fs(8)
                        Text {
                            text: "PIN (numbers only, blank = no pin)"
                            color: bar.muted
                            font.pixelSize: bar.fs(9)
                            font.family: bar.ff
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            width: bar.fs(80)
                            height: bar.fs(24)
                            radius: bar.radS
                            color: bar.panel2
                            border.width: 1
                            border.color: bar.line2
                            TextInput {
                                anchors.fill: parent
                                anchors.leftMargin: bar.fs(6)
                                verticalAlignment: Text.AlignVCenter
                                color: bar.text
                                font.pixelSize: bar.fs(10)
                                font.family: bar.ff
                                inputMethodHints: Qt.ImhDigitsOnly
                                maximumLength: 6
                                echoMode: TextInput.Password
                                text: bar.set.pin
                                onEditingFinished: { bar.set.pin = text; bar.saveSettings() }
                            }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: bar.line2 }

                    Rectangle {
                        width: parent.width
                        height: bar.fs(30)
                        radius: bar.radS
                        color: bar.panel2
                        border.width: 1
                        border.color: bar.line2
                        Text {
                            anchors.centerIn: parent
                            text: "RESET DEFAULTS"
                            color: bar.accent
                            font.pixelSize: bar.fs(9)
                            font.bold: true
                            font.family: bar.ff
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const s = bar.set;
                                s.accent = "red"; s.size = 1.0; s.radius = "md"; s.opacity = 92; s.dots = true;
                                s.showLogo = true; s.showWorkspaces = true; s.showClock = true;
                                s.showWifi = true; s.showBt = true; s.showPwr = true; s.anim = 200; s.pin = "";
                                bar.saveSettings();
                            }
                        }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  LOCKSCREEN
    // ═══════════════════════════════════════════════════

}

    PanelWindow {
        id: lockWin
        anchors { top: true; left: true; right: true; bottom: true }
        exclusiveZone: 0
        aboveWindows: true
        focusable: true
        visible: bar.locked
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: "#000000"

            Canvas {
                anchors.fill: parent
                visible: bar.set ? bar.set.dots : true
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.fillStyle = "rgba(255,255,255,0.05)";
                    const s = bar.fs(24);
                    for (let x = bar.fs(12); x < width; x += s)
                        for (let y = bar.fs(12); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: bar.fs(10)

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: bar.set.clockFormat === "12h" ? Qt.formatDateTime(clock.date, "hh:mm:ss AP") : Qt.formatDateTime(clock.date, "HH:mm") + (bar.set.showDate ? " " + Qt.formatDateTime(clock.date, "dddd, MMMM d") : "")
                    color: bar.text
                    font.pixelSize: bar.fs(64)
                    font.weight: Font.Light
                    font.family: bar.ff
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: bar.set.clockFormat === "12h" ? Qt.formatDateTime(clock.date, "dddd, MMMM d") : Qt.formatDateTime(clock.date, "dddd, MMMM d")
                    color: bar.muted
                    font.pixelSize: bar.fs(12)
                    font.family: bar.ff
                }

                Rectangle { width: bar.fs(160); height: 1; color: bar.line2; anchors.horizontalCenter: parent.horizontalCenter }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: bar.lockErr ? "WRONG PIN" : (bar.set.pin === "" ? "NO PIN SET — TAP TO UNLOCK" : "ENTER PIN")
                    color: bar.lockErr ? bar.accent : bar.muted
                    font.pixelSize: bar.fs(10)
                    font.bold: true
                    font.family: bar.ff
                    font.letterSpacing: 2
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: bar.fs(10)
                    Repeater {
                        model: bar.set.pin === "" ? 0 : 6
                        Rectangle {
                            width: bar.fs(12)
                            height: bar.fs(12)
                            radius: bar.fs(6)
                            color: bar.lockPin.length > index ? bar.accent : bar.line2
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }
                    }
                }

                Grid {
                    anchors.horizontalCenter: parent.horizontalCenter
                    columns: 3
                    spacing: bar.fs(8)
                    Repeater {
                        model: ["1","2","3","4","5","6","7","8","9","0","⌫","OK"]
                        Rectangle {
                            width: bar.fs(72)
                            height: bar.fs(52)
                            radius: bar.fs(12)
                            color: kpH.containsMouse ? bar.hover : bar.panel2
                            border.width: 1
                            border.color: modelData === "OK" ? bar.accent : bar.line2
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Text {
                                anchors.centerIn: parent
                                text: modelData
                                color: modelData === "OK" ? bar.accent
                                     : modelData === "⌫" ? bar.muted
                                     : bar.text
                                font.pixelSize: bar.fs(13)
                                font.family: bar.ff
                            }
                            MouseArea {
                                id: kpH
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData === "⌫") bar.lockPin = bar.lockPin.slice(0, -1);
                                    else if (modelData === "OK") {
                                        if (bar.usePassword) {
                                            if (bar.storedPassword === "") {
                                                bar.storedPassword = bar.lockPin;
                                                savePasswordFile(bar.lockPin);
                                                bar.unlock();
                                            } else if (bar.storedPassword === bar.lockPin) {
                                                bar.unlock();
                                            } else {
                                                bar.lockErr = true; bar.lockPin = ""
                                            }
                                        } else {
                                            if (bar.set.pin === "") bar.unlock();
                                            else {
                                                bar.lockPin += modelData;
                                                if (bar.lockPin.length >= 6) bar.unlock();
                                            }
                                        }
                                    }
                                    else {
                                        if (modelData === "⌫") bar.lockPin = bar.lockPin.slice(0, -1);
                                        else {
                                            if (bar.set.pin === "") bar.unlock();
                                            else {
                                                bar.lockPin += modelData;
                                                if (bar.lockPin.length >= 6) bar.unlock();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Click anywhere outside the pad to unlock when no PIN is set"
                    color: bar.set.pin === "" ? bar.muted : "transparent"
                    font.pixelSize: bar.fs(8)
                    font.family: bar.ff
                }
            }

            // Click anywhere to unlock when no PIN is set
            MouseArea {
                anchors.fill: parent
                visible: bar.set.pin === ""
                onClicked: bar.unlock()
            }
        }
    }


                // MASSIVE CUSTOMIZATION PAGE
                // ==========================
                
                SetRow {
                    label: "Panel Style"
                    SetChoice { label: "Default";   selected: bar.set.panelStyle === "default"; onChosen: { bar.set.panelStyle = "default"; bar.saveSettings() } }
                    SetChoice { label: "Minimal";   selected: bar.set.panelStyle === "minimal"; onChosen: { bar.set.panelStyle = "minimal"; bar.saveSettings() } }
                    SetChoice { label: "Floating";  selected: bar.set.panelStyle === "floating"; onChosen: { bar.set.panelStyle = "floating"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Dot Grid Density"
                    SetChoice { label: "Tight";     selected: bar.set.dotDensity === "tight"; onChosen: { bar.set.dotDensity = "tight"; bar.saveSettings() } }
                    SetChoice { label: "Normal";    selected: bar.set.dotDensity === "normal"; onChosen: { bar.set.dotDensity = "normal"; bar.saveSettings() } }
                    SetChoice { label: "Spacious";  selected: bar.set.dotDensity === "spacious"; onChosen: { bar.set.dotDensity = "spacious"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Separator Style"
                    SetChoice { label: "None";      selected: bar.set.separator === "none"; onChosen: { bar.set.separator = "none"; bar.saveSettings() } }
                    SetChoice { label: "Line";      selected: bar.set.separator === "line"; onChosen: { bar.set.separator = "line"; bar.saveSettings() } }
                    SetChoice { label: "Dot";       selected: bar.set.separator === "dot"; onChosen: { bar.set.separator = "dot"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Mouse Action"
                    SetChoice { label: "Focus";     selected: bar.set.mouseAction === "focus"; onChosen: { bar.set.mouseAction = "focus"; bar.saveSettings() } }
                    SetChoice { label: "Activate";  selected: bar.set.mouseAction === "activate"; onChosen: { bar.set.mouseAction = "activate"; bar.saveSettings() } }
                    SetChoice { label: "None";      selected: bar.set.mouseAction === "none"; onChosen: { bar.set.mouseAction = "none"; bar.saveSettings() } }
                }
                SetRow {
                    label: "Behavior"
                    SetChoice { label: "Smart";     selected: bar.set.behavior === "smart"; onChosen: { bar.set.behavior = "smart"; bar.saveSettings() } }
                    SetChoice { label: "Classic";   selected: bar.set.behavior === "classic"; onChosen: { bar.set.behavior = "classic"; bar.saveSettings() } }
                    SetChoice { label: "Minimal";   selected: bar.set.behavior === "minimal"; onChosen: { bar.set.behavior = "minimal"; bar.saveSettings() } }
                }
                
                // Appearance presets
                SetRow {
                    label: "Theme Preset"
                    SetChoice { label: "Default";     selected: bar.set.themePreset === "default"; onChosen: { bar.set.themePreset = "default"; bar.saveSettings() } }
                    SetChoice { label: "Dark";        selected: bar.set.themePreset === "dark"; onChosen: { bar.set.themePreset = "dark"; bar.saveSettings() } }
                    SetChoice { label: "Neon";        selected: bar.set.themePreset === "neon"; onChosen: { bar.set.themePreset = "neon"; bar.saveSettings() } }
                    SetChoice { label: "High Contrast"; selected: bar.set.themePreset === "highcontrast"; onChosen: { bar.set.themePreset = "highcontrast"; bar.saveSettings() } }
                }

}
