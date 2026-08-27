import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower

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
    function clockText() {
        const sep = bar.set.clockBlinkSeparator && Math.floor(Number(Qt.formatDateTime(clock.date, "ss")) / 2) % 2 === 0 ? " " : ":";
        if (bar.set.clockFormat === "12h") {
            let t = Qt.formatDateTime(clock.date, bar.set.showSeconds ? "hh:mm:ss AP" : "hh:mm AP");
            if (bar.set.clockBlinkSeparator && !bar.set.showSeconds) t = t.replace(":", sep);
            return t;
        }
        let t = Qt.formatDateTime(clock.date, bar.set.showSeconds ? "HH:mm:ss" : "HH:mm");
        if (bar.set.clockBlinkSeparator && !bar.set.showSeconds) t = t.replace(":", sep);
        return t;
    }
    function dateText() {
        return Qt.formatDateTime(clock.date, bar.set.clockUseShortDate ? "ddd, MMM d" : "dddd, MMMM d");
    }
    function batteryTime() {
        if (!bar.laptopBattery || !bar.set.batteryShowTime) return "";
        const seconds = bar.batteryCharging ? Number(bar.laptopBattery.timeToFull) : Number(bar.laptopBattery.timeToEmpty);
        if (!isFinite(seconds) || seconds <= 0) return "";
        const mins = Math.round(seconds / 60);
        return mins >= 60 ? Math.floor(mins / 60) + "h " + (mins % 60) + "m" : mins + "m";
    }

    exclusiveZone: bar.fs(bar.set.barHeight + 8)
    margins { top: bar.fs(8); left: bar.fs(bar.set.barMargin); right: bar.fs(bar.set.barMargin) }
    implicitHeight: bar.fs(bar.set.barHeight)

    readonly property color bg:      bar.themeColor("bg")
    readonly property color panel:   bar.themeColor("panel")
    readonly property color panel2:  bar.themeColor("panel2")
    readonly property color hover:   bar.themeColor("hover")
    readonly property color line:    bar.themeColor("line")
    readonly property color line2:   bar.themeColor("line2")
    readonly property color text:    bar.themeColor("text")
    readonly property color muted:   Qt.rgba(Qt.color(bar.themeColor("muted")).r, Qt.color(bar.themeColor("muted")).g, Qt.color(bar.themeColor("muted")).b, bar.set ? bar.set.mutedOpacity : 1)
    readonly property color green:   bar.themeColor("green")
    readonly property color cardBg:  Qt.rgba(0, 0, 0, bar.set ? bar.set.panelOpacity : 0.92)
    readonly property string ff:     bar.set ? bar.set.fontFamily : "JetBrainsMono Nerd Font"
    readonly property int   rad:     bar.fs(bar.set.radius === "sm" ? 10 : bar.set.radius === "lg" ? 22 : 16)
    readonly property int   radS:    bar.fs(10)

    // ─── Uniform icon geometry: every icon button shares this exact box + glyph size ───
    readonly property int   iconBox: bar.fs(Math.round(32 * (bar.set ? bar.set.iconSize : 1.0)))
    readonly property int   iconGlyph: bar.fs(Math.round(14 * (bar.set ? bar.set.iconSize : 1.0)))

    // ─── Animation helpers (scale with settings.anim + respect reduceMotion) ───
    readonly property int animFast: bar.set.reduceMotion ? 0 : Math.round(bar.set.anim * 0.6)
    readonly property int animMed:  bar.set.reduceMotion ? 0 : bar.set.anim
    readonly property int animSlow: bar.set.reduceMotion ? 0 : Math.round(bar.set.anim * 1.6)
    readonly property int popupAnimFast: bar.set.reduceMotion ? 0 : Math.round(bar.set.anim * 0.4)
    readonly property int popupAnimMed:  bar.set.reduceMotion ? 0 : Math.round(bar.set.anim * 0.8)
    readonly property int popupAnimSlow: bar.set.reduceMotion ? 0 : Math.round(bar.set.anim * 1.2)
    readonly property var easingType: bar.set && bar.set.easingStyle === "spring" ? Easing.Spring
        : bar.set && bar.set.easingStyle === "crisp" ? Easing.Linear
        : Easing.OutCubic
    function ls(p) { return p * (bar.set ? bar.set.letterSpacing : 1.0); }
    function dotGap(base) {
        const d = bar.set ? bar.set.dotDensity : "normal";
        const m = d === "tight" ? 0.65 : d === "spacious" ? 1.7 : 1.0;
        return bar.fs(base * m);
    }

    // ─── Accent color (settings-driven, falls back to theme default) ───
    function accentColor(k) {
        if (k === "custom") return (bar.set && /^#[0-9a-fA-F]{6}$/.test(bar.set.customAccentHex)) ? bar.set.customAccentHex : bar.themeColor("defaultAccent");
        if (k !== "red") {
            switch (k) {
                case "green":  return "#30d158";
                case "blue":   return "#4aa8ff";
                case "orange": return "#ff9f0a";
                case "purple": return "#bf5af2";
                case "white":  return "#ffffff";
            }
        }
        return bar.themeColor("defaultAccent");
    }
    readonly property color accent: bar.accentColor(bar.set ? bar.set.accent : "red")
    readonly property color accentDim: Qt.rgba(bar.accent.r, bar.accent.g, bar.accent.b, 0.16)

    // ─── Theme palettes: complete color sets per theme ───
    readonly property var themes: ({
        "Nothing": { bg:"#000000", panel:"#050507", panel2:"#0a0a0d", hover:"#14141a", line:"#16161a", line2:"#22222a", text:"#ffffff", muted:"#7e7e85", green:"#30d158", defaultAccent:"#ff3b30" },
        "Nord":    { bg:"#000000", panel:"#0b1016", panel2:"#101820", hover:"#17222d", line:"#1e2a3a", line2:"#2a3a4e", text:"#d8dee9", muted:"#7b8da0", green:"#a3be8c", defaultAccent:"#88c0d0" },
        "Graphite":{ bg:"#000000", panel:"#111214", panel2:"#17181b", hover:"#202125", line:"#2a2b30", line2:"#363740", text:"#e4e4e7", muted:"#8a8a94", green:"#30d158", defaultAccent:"#a1a1aa" },
        "Catppuccin":{ bg:"#11111b", panel:"#1e1e2e", panel2:"#181825", hover:"#313244", line:"#45475a", line2:"#585b70", text:"#cdd6f4", muted:"#6c7086", green:"#a6e3a1", defaultAccent:"#f38ba8" },
        "Dracula": { bg:"#191a21", panel:"#282a36", panel2:"#21222c", hover:"#44475a", line:"#6272a4", line2:"#7283a4", text:"#f8f8f2", muted:"#6272a4", green:"#50fa7b", defaultAccent:"#ff79c6" },
        "TokyoNight":{ bg:"#16161e", panel:"#1a1b26", panel2:"#1f2335", hover:"#292e42", line:"#3b4261", line2:"#545c7e", text:"#c0caf5", muted:"#565f89", green:"#9ece6a", defaultAccent:"#bb9af7" },
        "Rosé Pine":{ bg:"#11111b", panel:"#191724", panel2:"#1f1d2e", hover:"#26233a", line:"#393552", line2:"#56526e", text:"#e0def4", muted:"#908caa", green:"#31748f", defaultAccent:"#eb6f92" },
        "Gruvbox": { bg:"#1d2021", panel:"#282828", panel2:"#292524", hover:"#3c3836", line:"#504945", line2:"#665c54", text:"#ebdbb2", muted:"#928374", green:"#b8bb26", defaultAccent:"#fb4934" }
    })
    function themeColor(key) {
        if (!bar.set) return "#ffffff";
        const t = bar.themes[bar.set.theme] || bar.themes["Nothing"];
        return t[key] || "#ffffff";
    }

    // ─── Persistent settings ───
    property alias set: setObj
    QtObject {
        id: setObj
        property string accent: "red"
        property string customAccentHex: ""
        property real size: 1.0
        property string radius: "md"
        property string clockFormat: "24h"
        property bool showDate: false
        property bool showSeconds: false
        property string fontFamily: "JetBrainsMono Nerd Font"
        property real fontSize: 1.0
        property real letterSpacing: 1.0
        property string workspaceCount: "5"
        property int opacity: 92
        property bool dots: true
        property string dotDensity: "normal"
        property string separator: "line"
        property bool showLogo: true
        property bool showWorkspaces: true
        property bool showClock: true
        property bool showWifi: true
        property bool showBt: true
        property bool showPwr: true
        property int anim: 200
        property bool reduceMotion: false
        property real iconSize: 1.5
        property string hoverStyle: "glow"
        property bool usePassword: false
        property string pin: ""
        property real barHeight: 40
        property real barMargin: 12
        property real barPadding: 8
        property real borderOpacity: 1.0
        property real dotOpacity: 0.05
        // Premium customization — every property below is used by the shell/settings UI.
        property string theme: "Nothing"
        property real panelOpacity: 0.92
        property real borderWidth: 1.0
        property real cornerRadius: 16
        property real moduleGap: 3
        property bool compactMode: false
        property bool showBattery: true
        property bool showWifiSignal: true
        property bool showBluetoothState: true
        property bool showSettingsIcon: true
        property bool showSeparators: true
        property bool showClockIcon: true
        property bool showBatteryPercentage: true
        property bool batteryChargingAccent: true
        property bool batteryLowWarning: true
        property int batteryLowThreshold: 20
        property bool batteryShowTime: false
        property string batteryClickAction: "power"
        property bool clockClickable: true
        property bool clockShowIcon: true
        property bool clockUseShortDate: true
        property bool clockBlinkSeparator: false
        property bool wifiClickable: true
        property bool bluetoothClickable: true
        property bool powerClickable: true
        property bool settingsRotate: true
        property bool hoverAnimations: true
        property bool pressAnimations: true
        property bool popupAnimations: true
        property bool pageAnimations: true
        property real hoverScale: 1.0
        property real pressScale: 0.96
        property string easingStyle: "smooth"
        property real fontWeight: 400
        property real labelOpacity: 1.0
        property real mutedOpacity: 1.0
        property bool uppercaseLabels: false
        property bool showWorkspaceNumbers: true
        property bool workspaceScroll: true
        property bool workspaceClick: true
        property bool workspaceActiveGlow: true
        property bool persistWindowSize: true
        property int settingsWidth: 1180
        property int settingsHeight: 780
        property bool confirmReset: true
        property bool autoSave: true
        property bool safeMode: false
        property bool externalThemeSync: false
        property string barMode: "classic"
        property real pillGap: 6
        property real pillPadding: 4
    }

    function resetSettings() {
        const s = bar.set;
        s.accent = "red"; s.customAccentHex = ""; s.size = 1.0; s.radius = "md";
        s.clockFormat = "24h"; s.showDate = false; s.showSeconds = false;
        s.fontFamily = "JetBrainsMono Nerd Font"; s.fontSize = 1.0; s.letterSpacing = 1.0;
        s.workspaceCount = "5"; s.opacity = 92; s.dots = true; s.dotDensity = "normal";
        s.separator = "line"; s.showLogo = true; s.showWorkspaces = true; s.showClock = true;
        s.showWifi = true; s.showBt = true; s.showPwr = true; s.anim = 200; s.reduceMotion = false;
        s.iconSize = 1.0; s.hoverStyle = "glow"; s.usePassword = false; s.pin = "";
        s.barHeight = 40; s.barMargin = 12; s.barPadding = 8; s.borderOpacity = 1.0; s.dotOpacity = 0.05;
        s.theme="Nothing"; s.panelOpacity=0.92; s.borderWidth=1; s.cornerRadius=16; s.moduleGap=3; s.compactMode=false; s.settingsWidth=1180; s.settingsHeight=780;
        s.showBattery=true; s.showWifiSignal=true; s.showBluetoothState=true; s.showSettingsIcon=true; s.showSeparators=true; s.showClockIcon=true; s.showBatteryPercentage=true;
        s.batteryChargingAccent=true; s.batteryLowWarning=true; s.batteryLowThreshold=20; s.batteryShowTime=false; s.batteryClickAction="power";
        s.clockClickable=true; s.clockShowIcon=true; s.clockUseShortDate=true; s.clockBlinkSeparator=false; s.wifiClickable=true; s.bluetoothClickable=true; s.powerClickable=true; s.settingsRotate=true;
        s.hoverAnimations=true; s.pressAnimations=true; s.popupAnimations=true; s.pageAnimations=true; s.hoverScale=1; s.pressScale=.96; s.easingStyle="smooth";
        s.fontWeight=400; s.labelOpacity=1; s.mutedOpacity=1; s.uppercaseLabels=false; s.showWorkspaceNumbers=true; s.workspaceScroll=true; s.workspaceClick=true; s.workspaceActiveGlow=true;
        s.persistWindowSize=true; s.confirmReset=true; s.autoSave=true; s.safeMode=false; s.externalThemeSync=false;
        s.barMode="classic"; s.pillGap=6; s.pillPadding=4;
        saveSettings();
    }

    function saveSettings() {
        const s = bar.set;
        const obj = {
            accent: s.accent, customAccentHex: s.customAccentHex, size: s.size, radius: s.radius, opacity: s.opacity,
            dots: s.dots, dotDensity: s.dotDensity, separator: s.separator,
            showLogo: s.showLogo, showWorkspaces: s.showWorkspaces,
            showClock: s.showClock, showSeconds: s.showSeconds, showWifi: s.showWifi, showBt: s.showBt,
            showPwr: s.showPwr, anim: s.anim, reduceMotion: s.reduceMotion, iconSize: s.iconSize,
            hoverStyle: s.hoverStyle, fontFamily: s.fontFamily, fontSize: s.fontSize,
            barHeight: s.barHeight, barMargin: s.barMargin, barPadding: s.barPadding, borderOpacity: s.borderOpacity, dotOpacity: s.dotOpacity,
            letterSpacing: s.letterSpacing, workspaceCount: s.workspaceCount, clockFormat: s.clockFormat,
            showDate: s.showDate, usePassword: s.usePassword, pin: s.pin,
            theme:s.theme,panelOpacity:s.panelOpacity,borderWidth:s.borderWidth,cornerRadius:s.cornerRadius,moduleGap:s.moduleGap,compactMode:s.compactMode,
            showBattery:s.showBattery,showWifiSignal:s.showWifiSignal,showBluetoothState:s.showBluetoothState,showSettingsIcon:s.showSettingsIcon,showSeparators:s.showSeparators,showClockIcon:s.showClockIcon,showBatteryPercentage:s.showBatteryPercentage,
            batteryChargingAccent:s.batteryChargingAccent,batteryLowWarning:s.batteryLowWarning,batteryLowThreshold:s.batteryLowThreshold,batteryShowTime:s.batteryShowTime,batteryClickAction:s.batteryClickAction,
            clockClickable:s.clockClickable,clockShowIcon:s.clockShowIcon,clockUseShortDate:s.clockUseShortDate,clockBlinkSeparator:s.clockBlinkSeparator,wifiClickable:s.wifiClickable,bluetoothClickable:s.bluetoothClickable,powerClickable:s.powerClickable,settingsRotate:s.settingsRotate,
            hoverAnimations:s.hoverAnimations,pressAnimations:s.pressAnimations,popupAnimations:s.popupAnimations,pageAnimations:s.pageAnimations,hoverScale:s.hoverScale,pressScale:s.pressScale,easingStyle:s.easingStyle,
            fontWeight:s.fontWeight,labelOpacity:s.labelOpacity,mutedOpacity:s.mutedOpacity,uppercaseLabels:s.uppercaseLabels,showWorkspaceNumbers:s.showWorkspaceNumbers,workspaceScroll:s.workspaceScroll,workspaceClick:s.workspaceClick,workspaceActiveGlow:s.workspaceActiveGlow,
            persistWindowSize:s.persistWindowSize,settingsWidth:s.settingsWidth,settingsHeight:s.settingsHeight,confirmReset:s.confirmReset,autoSave:s.autoSave,safeMode:s.safeMode,externalThemeSync:s.externalThemeSync,
            barMode:s.barMode,pillGap:s.pillGap,pillPadding:s.pillPadding
        };
        const encoded = Qt.btoa(JSON.stringify(obj));
        bar.run("mkdir -p ~/.config/quickshell && printf %s " + encoded + " | base64 -d > ~/.config/quickshell/settings.json");
        bar.initTheme(s.accent);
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
                    bar.initTheme(bar.set.accent);
                } catch (e) {
                }
            }
        }
    }

    property string _pendingAccent: ""
    property var _pendingRGB: ({})
    property string _kittyContent: ""
    property string _firefoxContent: ""
    property bool themeApplyNow: false
    property string _themeHyprContent: ""

    onThemeApplyNowChanged: {
        if (themeApplyNow) {
            themeApplyNow = false;
            kittyRead.running = true;
            firefoxRead.running = true;
            writeFile("hyprland", _themeHyprContent);
            hyprlandWrite.running = true;
            dolphinWrite.running = true;
            gtkWrite.running = true;
        }
    }

    Process {
        id: kittyRead
        command: ["sh", "-c", "cat /home/voer/.config/kitty/kitty.conf"]
        stdout: SplitParser {
            onRead: (line) => { bar._kittyContent += line + "\n" }
        }
        onRunningChanged: {
            if (!running && bar._kittyContent.length > 0) {
                var c = bar._kittyContent.replace(/color1 #[0-9a-fA-F]{6}/g, "color1 " + bar._pendingAccent);
                bar.writeFile("kitty", c);
                bar._kittyContent = "";
            }
        }
    }

    Process {
        id: firefoxRead
        command: ["sh", "-c", "cat /home/voer/.config/nothing-bar/firefox/userChrome.css"]
        stdout: SplitParser {
            onRead: (line) => { bar._firefoxContent += line + "\n" }
        }
        onRunningChanged: {
            if (!running && bar._firefoxContent.length > 0) {
                var c = bar._firefoxContent;
                c = c.replace(/rgba\(255, ?59, ?48/g, "rgba(" + bar._pendingRGB.r + ", " + bar._pendingRGB.g + ", " + bar._pendingRGB.b);
                c = c.replace(/#ff3b30/g, bar._pendingAccent);
                bar.writeFile("firefox", c);
                bar._firefoxContent = "";
            }
        }
    }

    Process {
        id: hyprlandWrite
        command: ["sh", "-c", "hyprctl reload"]
    }

    Process {
        id: dolphinWrite
        command: ["sh", "-c", "mkdir -p /home/voer/.local/share/color-schemes"]
        onRunningChanged: {
            if (!running) {
                var rgb = bar._pendingRGB;
                var scheme = "[Color Scheme]\nName=NothingShell\nColorForeground=" + rgb.r + "," + rgb.g + "," + rgb.b + "\nColorBackground=30,30,30\nColorSelection=" + rgb.r + "," + rgb.g + "," + rgb.b + "\nColorSelectionText=255,255,255\n";
                bar.writeFile("dolphin", scheme);
                bar.run("sh -c 'plasma-apply-color-scheme NothingShell 2>/dev/null || true'");
            }
        }
    }

    Process {
        id: gtkWrite
        command: ["sh", "-c", "mkdir -p /home/voer/.config/gtk-4.0"]
        onRunningChanged: {
            if (!running) {
                var rgb = bar._pendingRGB;
                var css = "@define-color accent_color " + rgb.r + " " + rgb.g + " " + rgb.b + ";\n@define-color accent_bg_color " + rgb.r + " " + rgb.g + " " + rgb.b + ";\n@define-color window_bg_color 30 30 30;\n@define-color headerbar_bg_color 30 30 30;\n";
                bar.writeFile("gtk", css);
            }
        }
    }

    function writeFile(target, content) {
        var path;
        if (target === "kitty") path = "/home/voer/.config/kitty/kitty.conf";
        else if (target === "firefox") path = "/home/voer/.config/nothing-bar/firefox/userChrome.css";
        else if (target === "dolphin") path = "/home/voer/.local/share/color-schemes/NothingShell.colors";
        else if (target === "gtk") path = "/home/voer/.config/gtk-4.0/gtk.css";
        else if (target === "hyprland") path = "/home/voer/.config/nothing-bar/hyprland/overrides.conf";
        else return;
        var encoded = Qt.btoa(content);
        bar.run("sh -c 'printf %s \"" + encoded + "\" | base64 -d > " + path + "'");
    }

    Component.onCompleted: {
        settingsLoad.running = true;
    }

    // ─── Popup state / actions ───
    property int popup: 0
        function close() { popup = 0; if (typeof settingsWindow !== "undefined") settingsWindow.open = false }
    function toggle(id) { popup = popup === id ? 0 : id }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    // ─── Lockscreen state ───
    property bool locked: false
    property string lockPin: ""
    property string storedPassword: readPasswordFile()
    property bool lockErr: false
    function lock() { bar.close(); bar.visible = false; locked = true; lockPin = ""; lockErr = false }
    function unlock() { locked = false; bar.visible = true; lockPin = ""; lockErr = false }
    function readPasswordFile() {
    var result = "";
    try {
        var f = new File("file:///home/voer/.config/quickshell/password");
        if (f.exists) {
            var s = f.read();
            result = s.dataAsString().replace("\n", "");
        }
    } catch (e) {}
    return result;
}

function savePasswordFile(password) {
    try {
        var f = new File("file:///home/voer/.config/quickshell/password");
        f.writeText(password + "\n");
    } catch (e) {}
}

function accentHex(accent) {
    if (accent === "custom") return bar.set && /^#[0-9a-fA-F]{6}$/.test(bar.set.customAccentHex) ? bar.set.customAccentHex : "#ff3b30";
    var accentMap = {green: "#30d158", blue: "#4aa8ff", orange: "#ff9f0a", purple: "#bf5af2", white: "#ffffff"};
    if (accent in accentMap) return accentMap[accent];
    return bar.themeColor("defaultAccent");
}

function hexToRgb(hex) {
    hex = hex.replace("#", "");
    return {
        r: parseInt(hex.substring(0, 2), 16),
        g: parseInt(hex.substring(2, 4), 16),
        b: parseInt(hex.substring(4, 6), 16)
    };
}

function initTheme(accent) {
    var hex = accentHex(accent);
    var rgb = hexToRgb(hex);
    bar._pendingAccent = hex;
    bar._pendingRGB = rgb;
    bar._kittyContent = "";
    bar._firefoxContent = "";
    bar._themeHyprContent = '# Hyprland keyword overrides — Nothing OS theme\n# Do not edit manually; changes will be overwritten.\neval|hl.config({ general = { col = { active_border = { colors = { "rgba(' + rgb.r + ',' + rgb.g + ',' + rgb.b + 'ee)", "rgba(ffffff33)", "rgba(' + rgb.r + ',' + rgb.g + ',' + rgb.b + 'ee)", "rgba(ffffff33)" }, angle = 45 }, inactive_border = "rgba(16161a99)" } } })';
    bar.themeApplyNow = true;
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

    Process {
        id: settingsCheck
        command: ["sh", "-c", "test -f /tmp/qs-settings && echo SETTINGS"]
        stdout: SplitParser {
            onRead: (l) => {
                if (l.trim() === "SETTINGS") {
                    bar.run("rm -f /tmp/qs-settings");
                    settingsWindow.open = !settingsWindow.open;
                }
            }
        }
    }
    Timer {
        interval: 250
        repeat: true
        running: !bar.locked
        onTriggered: { if (!settingsCheck.running) settingsCheck.running = true }
    }

    // ─── Reactivity helpers ───
    property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property var wifiNet: wifiDevice ? wifiDevice.networks.values.find(n => n.connected) ?? null : null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property int wifiSignal: wifiNet ? Math.round(wifiNet.signalStrength) : -1

    // Laptop-only battery detection. UPower exposes isLaptopBattery specifically
    // so desktops with UPS/USB batteries do not get a battery module.
    function detectLaptopBattery() {
        const display = UPower.displayDevice;
        if (display && display.isLaptopBattery) return display;
        const devices = UPower.devices.values;
        for (let i = 0; i < devices.length; ++i) {
            if (devices[i] && devices[i].isLaptopBattery) return devices[i];
        }
        return null;
    }
    readonly property var laptopBattery: bar.detectLaptopBattery()
    readonly property bool hasLaptopBattery: !!bar.laptopBattery && bar.laptopBattery.isPresent !== false
    readonly property int batteryPercent: bar.laptopBattery && bar.laptopBattery.ready ? Math.max(0, Math.min(100, Math.round(Number(bar.laptopBattery.percentage)))) : 0
    readonly property bool batteryCharging: bar.laptopBattery ? (bar.laptopBattery.state === UPowerDeviceState.Charging || bar.laptopBattery.state === UPowerDeviceState.PendingCharge) : false

    readonly property var btAdapter: Bluetooth.defaultAdapter
    readonly property bool btOn: btAdapter?.enabled ?? false

    property int wsVersion: Hyprland.workspaces.values.length
    function wsFor(id) {
        for (const w of Hyprland.workspaces.values)
            if (w.id === id) return w;
        return null;
    }

    // ─── Workspace switch: no orb morph — active pill lights up directly ───

    SystemClock {
        id: clock
        precision: bar.set.showSeconds || bar.set.clockBlinkSeparator ? SystemClock.Seconds : SystemClock.Minutes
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
        const p = id === 1 ? calPop : id === 2 ? wifiPop : id === 3 ? btPop : id === 4 ? pwrPop : null;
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

        readonly property bool showActive: ws.focused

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
            visible: ws.showActive && bar.set.workspaceActiveGlow && !bar.set.reduceMotion

            SequentialAnimation on opacity {
                running: ws.showActive && !bar.set.reduceMotion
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
            scale: wsH.pressed ? 0.88 : ws.showActive ? 1.12 : wsH.containsMouse ? 1.08 : ws.occupied ? 1.04 : 1.0

            Behavior on scale { SpringAnimation { spring: 4; damping: 0.32; mass: 0.6 } }
            Behavior on color { ColorAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            Behavior on border.color { ColorAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }

            Text {
                anchors.centerIn: parent
                text: bar.set.showWorkspaceNumbers ? ws.wsNum : ""
                color: ws.showActive ? "#000000" : ws.urgent ? bar.accent : ws.occupied ? bar.text : bar.muted
                font.pixelSize: bar.fs(11)
                font.weight: ws.showActive ? Font.Bold : Font.Medium
                font.family: bar.ff
                font.letterSpacing: bar.ls(0.5)

                Behavior on color { ColorAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            }
        }

        MouseArea {
            id: wsH
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: bar.set.workspaceScroll || bar.set.workspaceClick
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
        id: setToggle
        property bool on: false
        signal toggled(bool v)
        width: bar.fs(40)
        height: bar.fs(22)
        radius: bar.fs(11)
        color: on ? bar.green : (toggleH.containsMouse ? bar.hover : bar.panel2)
        border.width: 1
        border.color: bar.line2
        scale: toggleH.pressed ? 0.94 : 1.0
        Behavior on color { ColorAnimation { duration: bar.set.hoverAnimations ? bar.animFast : 0 } }
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.4; mass: 0.5 } }
        Rectangle {
            width: bar.fs(16)
            height: bar.fs(16)
            radius: bar.fs(8)
            color: bar.text
            x: parent.on ? parent.width - width - bar.fs(3) : bar.fs(3)
            anchors.verticalCenter: parent.verticalCenter
            Behavior on x { SpringAnimation { spring: 4.5; damping: 0.45; mass: 0.4 } }
        }
        MouseArea {
            id: toggleH
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: toggled(!on)
        }
    }

    component SetChoice: Rectangle {
        id: setChoice
        required property string label
        required property bool selected
        signal chosen()
        width: bar.fs(64)
        height: bar.fs(26)
        radius: bar.radS
        color: selected ? bar.accent : (choiceH.containsMouse ? bar.hover : bar.panel2)
        border.width: 1
        border.color: selected ? "transparent" : bar.line2
        scale: choiceH.pressed ? 0.93 : (selected ? 1.03 : 1.0)
        Behavior on color { ColorAnimation { duration: bar.animFast; easing.type: bar.easingType } }
        Behavior on scale { SpringAnimation { spring: 5; damping: 0.4; mass: 0.5 } }
        Text {
            anchors.centerIn: parent
            text: label
            color: selected ? "#000000" : bar.text
            font.pixelSize: bar.fs(9)
            font.bold: true
            font.family: bar.ff
        }
        MouseArea {
            id: choiceH
            anchors.fill: parent
            hoverEnabled: true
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

    // ─── Bar section separator: Line / Dot / None (settings-driven) ───
    component Sep: Item {
        Layout.fillHeight: true
        Layout.preferredWidth: bar.set.separator === "none" ? 0 : bar.fs(10)
        Layout.topMargin: bar.fs(8)
        Layout.bottomMargin: bar.fs(8)
        Rectangle {
            visible: bar.set.separator === "line"
            anchors.centerIn: parent
            width: 1
            height: parent.height
            color: bar.line
        }
        Rectangle {
            visible: bar.set.separator === "dot"
            anchors.centerIn: parent
            width: bar.fs(3)
            height: bar.fs(3)
            radius: bar.fs(1.5)
            color: bar.line2
        }
    }

    // ═══════════════════════════════════════════════════
    //  UNIFORM ICON BUTTON — every top-bar icon shares this
    //  exact box size + glyph size (bar.iconBox / bar.iconGlyph),
    //  driven by the "Icon Size" setting.
    // ═══════════════════════════════════════════════════

    component IconBtn: Rectangle {
        id: iconBtn
        required property string glyph
        property bool active: false
        property bool accentGlyph: false
        property bool dim: false
        property bool rotateWhenActive: false
        property string extraLabel: ""
        property string iconSource: ""
        property bool clickable: true
        signal activated()
        readonly property int contentWidth: labelText.implicitWidth + (iconBtn.iconSource.length > 0 ? bar.iconGlyph : glyphText.implicitWidth) + bar.fs(20)

        Layout.fillHeight: true
        Layout.preferredWidth: Math.max(bar.iconBox, (iconBtn.iconSource.length > 0 ? bar.iconGlyph : glyphText.implicitWidth) + labelText.implicitWidth + bar.fs(20))
        radius: bar.radS
        color: (bar.set.hoverStyle === "solid" && iconH.containsMouse) ? bar.hover
             : (bar.set.hoverStyle !== "solid" && iconH.containsMouse) ? bar.hover
             : "transparent"
        border.width: (bar.set.hoverStyle === "underline" && (iconH.containsMouse || iconBtn.active)) ? 0 : 0
        scale: iconH.pressed && bar.set.pressAnimations ? bar.set.pressScale : (iconH.containsMouse && bar.set.hoverAnimations ? bar.set.hoverScale : 1.0)

        Behavior on color { ColorAnimation { duration: bar.animFast } }
        Behavior on scale { SpringAnimation { spring: 5.5; damping: 0.4; mass: 0.5 } }

        // glow halo hover style
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: bar.accent
            opacity: (bar.set.hoverStyle === "glow" && (iconH.containsMouse || iconBtn.active)) ? 0.16 : 0
            Behavior on opacity { NumberAnimation { duration: bar.animFast } }
        }

        // underline hover style
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: (bar.set.hoverStyle === "underline" && (iconH.containsMouse || iconBtn.active)) ? parent.width * 0.6 : 0
            height: bar.fs(2)
            radius: 1
            color: bar.accent
            Behavior on width { SpringAnimation { spring: 5; damping: 0.4; mass: 0.4 } }
        }

        Row {
            anchors.centerIn: parent
            spacing: bar.fs(4)
            Image {
                id: iconImage
                visible: iconBtn.iconSource.length > 0
                source: iconBtn.iconSource
                width: bar.iconGlyph
                height: bar.iconGlyph
                sourceSize.width: bar.iconGlyph * 2
                sourceSize.height: bar.iconGlyph * 2
                fillMode: Image.PreserveAspectFit
                smooth: true
                opacity: (iconBtn.active || iconBtn.accentGlyph) ? 1.0 : (iconBtn.dim ? 0.55 : 0.9)
                rotation: (iconBtn.rotateWhenActive && iconBtn.active) ? 90 : 0
                Behavior on opacity { NumberAnimation { duration: bar.animFast } }
                Behavior on rotation { SpringAnimation { spring: 4; damping: 0.5; mass: 0.5 } }
            }
            Text {
                id: glyphText
                visible: iconBtn.iconSource.length === 0
                anchors.verticalCenter: parent.verticalCenter
                text: iconBtn.glyph
                color: (iconBtn.active || iconBtn.accentGlyph) ? bar.accent : (iconBtn.dim ? bar.muted : bar.text)
                font.pixelSize: bar.iconGlyph
                font.family: "JetBrainsMono Nerd Font"
                rotation: (iconBtn.rotateWhenActive && iconBtn.active) ? 90 : 0
                Behavior on color { ColorAnimation { duration: bar.animFast } }
                Behavior on rotation { SpringAnimation { spring: 4; damping: 0.5; mass: 0.5 } }
            }
            Text {
                id: labelText
                anchors.verticalCenter: parent.verticalCenter
                text: bar.set.uppercaseLabels ? iconBtn.extraLabel.toUpperCase() : iconBtn.extraLabel
                visible: text.length > 0
                color: Qt.rgba(bar.text.r, bar.text.g, bar.text.b, bar.set.labelOpacity)
                font.pixelSize: bar.fs(12 * bar.set.fontSize)
                font.weight: bar.set.fontWeight
                font.family: bar.ff
                font.letterSpacing: bar.ls(1)
            }
        }

        MouseArea {
            id: iconH
            enabled: iconBtn.clickable
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: iconBtn.activated()
        }
    }

    // ═══════════════════════════════════════════════════
    //  BAR — supports Classic / Pill / Minimal modes
    // ═══════════════════════════════════════════════════

    readonly property bool isClassic: !bar.set || bar.set.barMode === "classic"
    readonly property bool isPill: bar.set && bar.set.barMode === "pill"
    readonly property bool isMinimal: bar.set && bar.set.barMode === "minimal"

    // ─── Dot-grid canvas (shared by all modes) ───
    component DotGrid: Canvas {
        anchors.fill: parent
        visible: bar.set ? bar.set.dots : true
        onPaint: {
            const ctx = getContext("2d");
            ctx.fillStyle = "rgba(255,255,255," + bar.set.dotOpacity + ")";
            const s = bar.dotGap(16);
            for (let x = bar.fs(8); x < width; x += s)
                for (let y = bar.fs(8); y < height; y += s)
                    ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
        }
    }

    // ═══════════════════════════════════════════════════
    //  CLASSIC MODE — single unified bar (original layout)
    // ═══════════════════════════════════════════════════

    Rectangle {
        visible: bar.isClassic
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            id: classicPill
            anchors.fill: parent
            radius: bar.fs(bar.set.cornerRadius)
            color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, bar.set.panelOpacity)))
            border.width: bar.set.borderWidth
            border.color: Qt.rgba(bar.line2.r, bar.line2.g, bar.line2.b, bar.set.borderOpacity)
            clip: true

            DotGrid {}

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: bar.fs(bar.set.barPadding)
                anchors.rightMargin: bar.fs(bar.set.barPadding)
                spacing: bar.fs(bar.set.moduleGap)

                IconBtn {
                    id: classicLogoBtn
                    visible: bar.set ? bar.set.showLogo : true
                    Layout.preferredWidth: bar.iconBox
                    Layout.minimumWidth: bar.iconBox
                    glyph: "●"
                    accentGlyph: true
                    onActivated: bar.run("rofi -show drun")
                }

                Sep { visible: classicLogoBtn.visible && bar.set.showSeparators }

                Item {
                    id: classicWsArea
                    readonly property int count: parseInt(bar.set.workspaceCount) || 5
                    visible: bar.set ? bar.set.showWorkspaces : true
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: classicWsArea.count * bar.fs(30) - bar.fs(4)
                    Layout.preferredHeight: bar.fs(22)

                    Row {
                        anchors.fill: parent
                        spacing: bar.fs(4)
                        Repeater {
                            model: classicWsArea.count
                            delegate: WsPill { wsNum: index + 1 }
                        }
                    }
                }

                Sep { visible: (bar.set ? bar.set.showWorkspaces : true) && bar.set.showSeparators }
                Item { Layout.fillWidth: true }

                RowLayout {
                    spacing: bar.fs(3)
                    Layout.fillHeight: true
                    Layout.minimumWidth: implicitWidth
                    Layout.preferredWidth: implicitWidth

                    IconBtn {
                        id: clockBtn
                        visible: bar.set ? bar.set.showClock : true
                        Layout.preferredWidth: Math.max(bar.iconBox, clockBtn.contentWidth + bar.fs(8))
                        Layout.minimumWidth: Math.max(bar.iconBox, clockBtn.contentWidth + bar.fs(8))
                        glyph: ""
                        iconSource: bar.set.clockShowIcon ? Qt.resolvedUrl("icons/clock.svg") : ""
                        extraLabel: bar.clockText() + (bar.set.showDate ? " " + bar.dateText() : "")
                        active: bar.popup === 1
                        clickable: bar.set.clockClickable
                        onActivated: bar.toggle(1)
                    }

                    IconBtn {
                        id: wifiBtn
                        visible: bar.set ? bar.set.showWifi : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl(bar.wifiOn ? "icons/wifi.svg" : "icons/wifi-off.svg")
                        extraLabel: (bar.set.showWifiSignal && bar.wifiOn && bar.wifiSignal >= 0) ? (bar.wifiSignal + "%") : ""
                        dim: !(bar.wifiOn && bar.wifiSignal >= 0)
                        active: bar.popup === 2
                        clickable: bar.set.wifiClickable
                        onActivated: bar.toggle(2)
                    }

                    IconBtn {
                        id: batteryBtn
                        visible: bar.hasLaptopBattery && bar.set.showBattery
                        Layout.preferredWidth: Math.max(bar.iconBox, bar.fs(92))
                        Layout.minimumWidth: Math.max(bar.iconBox, bar.fs(92))
                        glyph: ""
                        iconSource: Qt.resolvedUrl("icons/battery.svg")
                        extraLabel: (bar.set.showBatteryPercentage ? (Math.round(Math.max(0, Math.min(100, Number(bar.batteryPercent) || 0))) + "%") : "") + (bar.set.batteryShowTime && bar.batteryTime().length ? " · " + bar.batteryTime() : "")
                        dim: bar.set.batteryLowWarning && bar.batteryPercent <= bar.set.batteryLowThreshold
                        accentGlyph: bar.set.batteryChargingAccent && bar.batteryCharging
                        onActivated: if (bar.set.batteryClickAction === "power") bar.run("systemctl --user status power-profiles-daemon >/dev/null 2>&1 || true")
                    }

                    IconBtn {
                        id: btBtn
                        visible: bar.set ? bar.set.showBt : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl(bar.btOn ? "icons/bluetooth.svg" : "icons/bluetooth-off.svg")
                        dim: bar.set.showBluetoothState ? !bar.btOn : false
                        active: bar.popup === 3
                        clickable: bar.set.bluetoothClickable
                        onActivated: bar.toggle(3)
                    }

                    IconBtn {
                        id: pwrBtn
                        visible: bar.set ? bar.set.showPwr : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl("icons/power.svg")
                        active: bar.popup === 4
                        clickable: bar.set.powerClickable
                        onActivated: bar.toggle(4)
                    }

                    IconBtn {
                        id: setBtn
                        iconSource: Qt.resolvedUrl("icons/settings.svg")
                        glyph: ""
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        active: settingsWindow.open
                        visible: bar.set.showSettingsIcon
                        rotateWhenActive: bar.set.settingsRotate
                        onActivated: { settingsWindow.open = !settingsWindow.open }
                    }
                }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  PILL MODE — separate floating capsules
    // ═══════════════════════════════════════════════════

    // Left pill: Logo + Workspaces
    Rectangle {
        visible: bar.isPill
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        height: bar.fs(bar.set.barHeight)
        width: pillLeftRow.implicitWidth + bar.fs(bar.set.pillPadding * 2)
        radius: bar.fs(bar.set.cornerRadius)
        color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, bar.set.panelOpacity)))
        border.width: bar.set.borderWidth
        border.color: Qt.rgba(bar.line2.r, bar.line2.g, bar.line2.b, bar.set.borderOpacity)

        DotGrid {}

        Row {
            id: pillLeftRow
            anchors.centerIn: parent
            spacing: bar.fs(bar.set.moduleGap)

            IconBtn {
                visible: bar.set ? bar.set.showLogo : true
                Layout.preferredWidth: bar.iconBox
                Layout.minimumWidth: bar.iconBox
                glyph: "●"
                accentGlyph: true
                onActivated: bar.run("rofi -show drun")
            }

            Sep { visible: (bar.set ? bar.set.showLogo : true) && bar.set.showSeparators }

            Item {
                readonly property int count: parseInt(bar.set.workspaceCount) || 5
                visible: bar.set ? bar.set.showWorkspaces : true
                width: count * bar.fs(30) - bar.fs(4)
                height: bar.fs(22)

                Row {
                    anchors.fill: parent
                    spacing: bar.fs(4)
                    Repeater {
                        model: parent.parent.count
                        delegate: WsPill { wsNum: index + 1 }
                    }
                }
            }
        }
    }

    // Center pill: Clock
    Rectangle {
        visible: bar.isPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        height: bar.fs(bar.set.barHeight)
        width: pillCenterRow.implicitWidth + bar.fs(bar.set.pillPadding * 2)
        radius: bar.fs(bar.set.cornerRadius)
        color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, bar.set.panelOpacity)))
        border.width: bar.set.borderWidth
        border.color: Qt.rgba(bar.line2.r, bar.line2.g, bar.line2.b, bar.set.borderOpacity)

        DotGrid {}

        Row {
            id: pillCenterRow
            anchors.centerIn: parent
            spacing: bar.fs(bar.set.moduleGap)

            IconBtn {
                visible: bar.set ? bar.set.showClock : true
                Layout.preferredWidth: Math.max(bar.iconBox, pillClockBtn.contentWidth + bar.fs(8))
                Layout.minimumWidth: Math.max(bar.iconBox, pillClockBtn.contentWidth + bar.fs(8))
                id: pillClockBtn
                glyph: ""
                iconSource: bar.set.clockShowIcon ? Qt.resolvedUrl("icons/clock.svg") : ""
                extraLabel: bar.clockText() + (bar.set.showDate ? " " + bar.dateText() : "")
                active: bar.popup === 1
                clickable: bar.set.clockClickable
                onActivated: bar.toggle(1)
            }
        }
    }

    // Right pill: Modules
    Rectangle {
        visible: bar.isPill
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: bar.fs(bar.set.barHeight)
        width: pillRightRow.implicitWidth + bar.fs(bar.set.pillPadding * 2)
        radius: bar.fs(bar.set.cornerRadius)
        color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, bar.set.panelOpacity)))
        border.width: bar.set.borderWidth
        border.color: Qt.rgba(bar.line2.r, bar.line2.g, bar.line2.b, bar.set.borderOpacity)

        DotGrid {}

        Row {
            id: pillRightRow
            anchors.centerIn: parent
            spacing: bar.fs(bar.set.moduleGap)

            IconBtn {
                visible: bar.set ? bar.set.showWifi : true
                Layout.preferredWidth: bar.iconBox
                Layout.minimumWidth: bar.iconBox
                glyph: ""
                iconSource: Qt.resolvedUrl(bar.wifiOn ? "icons/wifi.svg" : "icons/wifi-off.svg")
                extraLabel: (bar.set.showWifiSignal && bar.wifiOn && bar.wifiSignal >= 0) ? (bar.wifiSignal + "%") : ""
                dim: !(bar.wifiOn && bar.wifiSignal >= 0)
                active: bar.popup === 2
                clickable: bar.set.wifiClickable
                onActivated: bar.toggle(2)
            }

            IconBtn {
                visible: bar.hasLaptopBattery && bar.set.showBattery
                Layout.preferredWidth: Math.max(bar.iconBox, bar.fs(92))
                Layout.minimumWidth: Math.max(bar.iconBox, bar.fs(92))
                glyph: ""
                iconSource: Qt.resolvedUrl("icons/battery.svg")
                extraLabel: (bar.set.showBatteryPercentage ? (Math.round(Math.max(0, Math.min(100, Number(bar.batteryPercent) || 0))) + "%") : "") + (bar.set.batteryShowTime && bar.batteryTime().length ? " · " + bar.batteryTime() : "")
                dim: bar.set.batteryLowWarning && bar.batteryPercent <= bar.set.batteryLowThreshold
                accentGlyph: bar.set.batteryChargingAccent && bar.batteryCharging
                onActivated: if (bar.set.batteryClickAction === "power") bar.run("systemctl --user status power-profiles-daemon >/dev/null 2>&1 || true")
            }

            IconBtn {
                visible: bar.set ? bar.set.showBt : true
                Layout.preferredWidth: bar.iconBox
                Layout.minimumWidth: bar.iconBox
                glyph: ""
                iconSource: Qt.resolvedUrl(bar.btOn ? "icons/bluetooth.svg" : "icons/bluetooth-off.svg")
                dim: bar.set.showBluetoothState ? !bar.btOn : false
                active: bar.popup === 3
                clickable: bar.set.bluetoothClickable
                onActivated: bar.toggle(3)
            }

            IconBtn {
                visible: bar.set ? bar.set.showPwr : true
                Layout.preferredWidth: bar.iconBox
                Layout.minimumWidth: bar.iconBox
                glyph: ""
                iconSource: Qt.resolvedUrl("icons/power.svg")
                active: bar.popup === 4
                clickable: bar.set.powerClickable
                onActivated: bar.toggle(4)
            }

            IconBtn {
                iconSource: Qt.resolvedUrl("icons/settings.svg")
                glyph: ""
                Layout.preferredWidth: bar.iconBox
                Layout.minimumWidth: bar.iconBox
                active: settingsWindow.open
                visible: bar.set.showSettingsIcon
                rotateWhenActive: bar.set.settingsRotate
                onActivated: { settingsWindow.open = !settingsWindow.open }
            }
        }
    }

    // ═══════════════════════════════════════════════════
    //  MINIMAL MODE — compact icons-only bar
    // ═══════════════════════════════════════════════════

    Rectangle {
        visible: bar.isMinimal
        anchors.fill: parent
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: bar.fs(bar.set.cornerRadius)
            color: Qt.rgba(0, 0, 0, Math.max(0, Math.min(1, bar.set.panelOpacity)))
            border.width: bar.set.borderWidth
            border.color: Qt.rgba(bar.line2.r, bar.line2.g, bar.line2.b, bar.set.borderOpacity)
            clip: true
            DotGrid {}

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: bar.fs(bar.set.barPadding)
                anchors.rightMargin: bar.fs(bar.set.barPadding)
                spacing: bar.fs(bar.set.moduleGap)

                IconBtn {
                    id: minLogoBtn
                    visible: bar.set ? bar.set.showLogo : true
                    Layout.preferredWidth: bar.iconBox
                    Layout.minimumWidth: bar.iconBox
                    glyph: "●"
                    accentGlyph: true
                    onActivated: bar.run("rofi -show drun")
                }

                Sep { visible: minLogoBtn.visible && bar.set.showSeparators }

                Item {
                    id: minWsArea
                    readonly property int count: parseInt(bar.set.workspaceCount) || 5
                    visible: bar.set ? bar.set.showWorkspaces : true
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: minWsArea.count * bar.fs(30) - bar.fs(4)
                    Layout.preferredHeight: bar.fs(22)

                    Row {
                        anchors.fill: parent
                        spacing: bar.fs(4)
                        Repeater {
                            model: minWsArea.count
                            delegate: WsPill { wsNum: index + 1 }
                        }
                    }
                }

                Sep { visible: (bar.set ? bar.set.showWorkspaces : true) && bar.set.showSeparators }
                Item { Layout.fillWidth: true }

                RowLayout {
                    spacing: bar.fs(3)
                    Layout.fillHeight: true

                    IconBtn {
                        visible: bar.set ? bar.set.showClock : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: bar.set.clockShowIcon ? Qt.resolvedUrl("icons/clock.svg") : ""
                        extraLabel: ""
                        active: bar.popup === 1
                        clickable: bar.set.clockClickable
                        onActivated: bar.toggle(1)
                    }

                    IconBtn {
                        visible: bar.set ? bar.set.showWifi : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl(bar.wifiOn ? "icons/wifi.svg" : "icons/wifi-off.svg")
                        extraLabel: ""
                        dim: !(bar.wifiOn && bar.wifiSignal >= 0)
                        active: bar.popup === 2
                        clickable: bar.set.wifiClickable
                        onActivated: bar.toggle(2)
                    }

                    IconBtn {
                        visible: bar.hasLaptopBattery && bar.set.showBattery
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl("icons/battery.svg")
                        extraLabel: ""
                        dim: bar.set.batteryLowWarning && bar.batteryPercent <= bar.set.batteryLowThreshold
                        accentGlyph: bar.set.batteryChargingAccent && bar.batteryCharging
                        onActivated: if (bar.set.batteryClickAction === "power") bar.run("systemctl --user status power-profiles-daemon >/dev/null 2>&1 || true")
                    }

                    IconBtn {
                        visible: bar.set ? bar.set.showBt : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl(bar.btOn ? "icons/bluetooth.svg" : "icons/bluetooth-off.svg")
                        extraLabel: ""
                        dim: bar.set.showBluetoothState ? !bar.btOn : false
                        active: bar.popup === 3
                        clickable: bar.set.bluetoothClickable
                        onActivated: bar.toggle(3)
                    }

                    IconBtn {
                        visible: bar.set ? bar.set.showPwr : true
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        glyph: ""
                        iconSource: Qt.resolvedUrl("icons/power.svg")
                        extraLabel: ""
                        active: bar.popup === 4
                        clickable: bar.set.powerClickable
                        onActivated: bar.toggle(4)
                    }

                    IconBtn {
                        iconSource: Qt.resolvedUrl("icons/settings.svg")
                        glyph: ""
                        Layout.preferredWidth: bar.iconBox
                        Layout.minimumWidth: bar.iconBox
                        active: settingsWindow.open
                        visible: bar.set.showSettingsIcon
                        rotateWhenActive: bar.set.settingsRotate
                        onActivated: { settingsWindow.open = !settingsWindow.open }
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
        property bool shown: bar.popup === 1
        property bool closing: false
        visible: calPop.shown || calPop.closing
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(300)
        implicitHeight: calBody.implicitHeight + bar.fs(28)

        onShownChanged: if (!calPop.shown) { calPop.closing = true; calClose.restart() }
        Timer {
            id: calClose
            interval: bar.set.anim + 120
            onTriggered: calPop.closing = false
        }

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
                    const s = bar.dotGap(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: calPop.shown ? 1 : 0
            y: calPop.shown ? 0 : -bar.fs(10)
            scale: calPop.shown ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.popupAnimMed; easing.type: bar.easingType } }
            Behavior on y { NumberAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !bar.set.reduceMotion; SpringAnimation { spring: 3.4; damping: 0.42; mass: 0.5 } }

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
        property bool shown: bar.popup === 2
        property bool closing: false
        visible: wifiPop.shown || wifiPop.closing
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(380)
        implicitHeight: Math.min(wifiBody.implicitHeight + bar.fs(28), bar.fs(420))

        onShownChanged: if (!wifiPop.shown) { wifiPop.closing = true; wifiClose.restart() }
        Timer {
            id: wifiClose
            interval: bar.set.anim + 120
            onTriggered: wifiPop.closing = false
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
                    const s = bar.dotGap(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: wifiPop.shown ? 1 : 0
            y: wifiPop.shown ? 0 : -bar.fs(10)
            scale: wifiPop.shown ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.popupAnimMed; easing.type: bar.easingType } }
            Behavior on y { NumberAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !bar.set.reduceMotion; SpringAnimation { spring: 3.4; damping: 0.42; mass: 0.5 } }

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
                            Behavior on x { NumberAnimation { duration: 200; easing.type: bar.easingType } }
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
        property bool shown: bar.popup === 3
        property bool closing: false
        visible: btPop.shown || btPop.closing
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(380)
        implicitHeight: btBody.implicitHeight + bar.fs(28)

        onShownChanged: if (!btPop.shown) { btPop.closing = true; btClose.restart() }
        Timer {
            id: btClose
            interval: bar.set.anim + 120
            onTriggered: btPop.closing = false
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
                    const s = bar.dotGap(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: btPop.shown ? 1 : 0
            y: btPop.shown ? 0 : -bar.fs(10)
            scale: btPop.shown ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.popupAnimMed; easing.type: bar.easingType } }
            Behavior on y { NumberAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !bar.set.reduceMotion; SpringAnimation { spring: 3.4; damping: 0.42; mass: 0.5 } }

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
                            Behavior on x { NumberAnimation { duration: 200; easing.type: bar.easingType } }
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
                                    font.pixelSize: bar.fs(14)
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
        property bool shown: bar.popup === 4
        property bool closing: false
        visible: pwrPop.shown || pwrPop.closing
        exclusiveZone: 0
        anchors.top: true
        anchors.right: true
        margins.top: 0
        margins.right: bar.fs(12)
        color: "transparent"
        implicitWidth: bar.fs(360)
        implicitHeight: pwrBody.implicitHeight + bar.fs(28)

        onShownChanged: if (!pwrPop.shown) { pwrPop.closing = true; pwrClose.restart() }
        Timer {
            id: pwrClose
            interval: bar.set.anim + 120
            onTriggered: pwrPop.closing = false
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
                    const s = bar.dotGap(18);
                    for (let x = bar.fs(9); x < width; x += s)
                        for (let y = bar.fs(9); y < height; y += s)
                            ctx.beginPath(), ctx.arc(x, y, 1, 0, Math.PI * 2), ctx.fill();
                }
            }

            opacity: pwrPop.shown ? 1 : 0
            y: pwrPop.shown ? 0 : -bar.fs(10)
            scale: pwrPop.shown ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: bar.popupAnimMed; easing.type: bar.easingType } }
            Behavior on y { NumberAnimation { duration: bar.popupAnimMed; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !bar.set.reduceMotion; SpringAnimation { spring: 3.4; damping: 0.42; mass: 0.5 } }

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

    // Settings is a separate top-level FloatingWindow.

}

SettingsWindow {
    id: settingsWindow
    shell: bar
    open: false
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
                    ctx.fillStyle = "rgba(255,255,255," + bar.set.dotOpacity + ")";
                    const s = bar.dotGap(24);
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
                                        if (bar.set.usePassword) {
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
}
