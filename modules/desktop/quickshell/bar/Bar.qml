import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire

// An instrument-panel bar in the same motif as the lockscreen dial and the
// launcher ring: workspaces are ticks with a sliding marker, the hour fills
// a strip of 60 ticks around the clock, and volume, wifi and battery are
// small dials.
Item {
    id: root

    property string screenName: ""
    // logical size of the screen, to tell a fullscreen window by its size
    property int screenWidth: 0
    property int screenHeight: 0
    // Notifications.qml, shared by every screen's bar
    property var notifications: null

    // ------------------------------------------------------------
    // Design tokens -- Catppuccin Mocha, accent from palette.nix
    // ------------------------------------------------------------
    QtObject {
        id: colors
        readonly property color glass: "#cc1e1e2e"  // base @ 80%, over blur
        readonly property color mist: "#cdd6f4"     // text
        readonly property color fog: "#a6adc8"      // subtext0
        readonly property color dim: "#7f849c"      // overlay1
        readonly property color edge: "#33cdd6f4"   // text @ 20%
        readonly property color accent: "@accent@"  // palette.accent
        readonly property color warn: "#fab387"     // peach
        readonly property color alert: "#f38ba8"    // red
    }

    readonly property string monoFont: "@monoFont@"

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: colors.glass
        border.width: 1
        border.color: colors.edge
    }

    // ------------------------------------------------------------
    // niri: workspaces and the focused window, from its event stream
    // ------------------------------------------------------------
    property var workspaces: []
    property var windows: ({})

    readonly property var myWorkspaces: root.workspaces
        .filter(w => root.screenName === "" || w.output === root.screenName)
        .sort((a, b) => a.idx - b.idx)
    readonly property var focusedWindow: Object.values(root.windows).find(w => w.is_focused) ?? null

    // niri reports no fullscreen state; a fullscreen window is the one the
    // size of the whole screen (a maximized one stops at the gaps)
    readonly property bool covered: {
        const ws = root.myWorkspaces.find(w => w.is_active);
        const size = ws ? root.windows[ws.active_window_id]?.layout?.window_size : null;
        return !!size && size[0] >= root.screenWidth && size[1] >= root.screenHeight;
    }
    onCoveredChanged: if (root.notifications) root.notifications.setCovered(root.screenName, root.covered)
    onNotificationsChanged: if (root.notifications) root.notifications.setCovered(root.screenName, root.covered)

    function occupied(wsId) {
        return Object.values(root.windows).some(w => w.workspace_id === wsId);
    }

    function handle(ev) {
        if (ev.WorkspacesChanged) {
            root.workspaces = ev.WorkspacesChanged.workspaces;
        } else if (ev.WorkspaceActivated) {
            const { id, focused } = ev.WorkspaceActivated;
            const out = root.workspaces.find(w => w.id === id)?.output;
            root.workspaces = root.workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === out ? w.id === id : w.is_active,
                is_focused: focused ? w.id === id : w.is_focused,
            }));
        } else if (ev.WorkspaceUrgencyChanged) {
            const { id, urgent } = ev.WorkspaceUrgencyChanged;
            root.workspaces = root.workspaces.map(w => w.id === id ? Object.assign({}, w, { is_urgent: urgent }) : w);
        } else if (ev.WindowsChanged) {
            const m = {};
            for (const w of ev.WindowsChanged.windows) m[w.id] = w;
            root.windows = m;
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window;
            const m = Object.assign({}, root.windows);
            if (w.is_focused) for (const k in m) m[k] = Object.assign({}, m[k], { is_focused: false });
            m[w.id] = w;
            root.windows = m;
        } else if (ev.WindowLayoutsChanged) {
            const m = Object.assign({}, root.windows);
            for (const [id, layout] of ev.WindowLayoutsChanged.changes)
                if (m[id]) m[id] = Object.assign({}, m[id], { layout });
            root.windows = m;
        } else if (ev.WorkspaceActiveWindowChanged) {
            const { workspace_id, active_window_id } = ev.WorkspaceActiveWindowChanged;
            root.workspaces = root.workspaces.map(w => w.id === workspace_id ? Object.assign({}, w, { active_window_id }) : w);
        } else if (ev.WindowClosed) {
            const m = Object.assign({}, root.windows);
            delete m[ev.WindowClosed.id];
            root.windows = m;
        } else if (ev.WindowFocusChanged) {
            const id = ev.WindowFocusChanged.id;
            const m = {};
            for (const k in root.windows) m[k] = Object.assign({}, root.windows[k], { is_focused: root.windows[k].id === id });
            root.windows = m;
        }
    }

    Process {
        id: events
        command: ["@niri@", "msg", "-j", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => { try { root.handle(JSON.parse(line)); } catch (e) {} }
        }
        // niri restarted or the stream dropped: reconnect
        onExited: restart.start()
    }
    Timer { id: restart; interval: 1000; onTriggered: events.running = true }

    Process { id: niriAction }
    function niri(...args) {
        niriAction.command = ["@niri@", "msg", "action", ...args];
        niriAction.running = true;
    }

    Process {
        id: launcherToggle
        command: ["@quickshell@", "ipc", "-c", "launcher", "call", "launcher", "toggle"]
    }

    // ------------------------------------------------------------
    // Clock, battery, audio, wifi
    // ------------------------------------------------------------
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    property int battery: -1
    property bool charging: false
    // plugged in is read from the charger, not the battery: with a charge
    // limit the battery reports "Not charging" once it's reached, while the
    // charger is still connected
    property bool pluggedIn: false
    FileView { id: batCap; path: "/sys/class/power_supply/BAT0/capacity"; printErrors: false; onLoaded: root.battery = parseInt(this.text().trim()) }
    FileView { id: batSt; path: "/sys/class/power_supply/BAT0/status"; printErrors: false; onLoaded: root.charging = this.text().trim() === "Charging" }
    FileView { id: acOnline; path: "/sys/class/power_supply/AC0/online"; printErrors: false; onLoaded: root.pluggedIn = this.text().trim() === "1" }
    // sysfs files don't announce changes, so poll: the cheap plug state
    // often, so (un)plugging shows within a couple of seconds
    Timer { interval: 2000; running: true; repeat: true; onTriggered: { acOnline.reload(); batSt.reload(); } }
    Timer { interval: 20000; running: true; repeat: true; onTriggered: batCap.reload() }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }
    readonly property real volume: root.sink?.audio?.volume ?? 0
    readonly property bool muted: root.sink?.audio?.muted ?? false

    // What the sound is going through, from the sink's PipeWire properties:
    // bluetooth (bluez), wired (a headphone/headset jack or a USB DAC),
    // hdmi, or the built-in speakers.
    readonly property string output: {
        const s = root.sink;
        if (!s) return "speaker";
        const p = s.properties ?? {};
        const desc = [s.name, s.description, p["device.profile.description"], p["device.form-factor"]].join(" ");
        if (p["device.api"] === "bluez5" || (s.name ?? "").startsWith("bluez_output")) return "bluetooth";
        if (/hdmi|displayport/i.test(desc)) return "hdmi";
        if (/head(phone|set)|earbud|hands-?free/i.test(desc) || p["device.bus"] === "usb") return "wired";
        return "speaker";
    }
    readonly property var outputGlyphs: ({
        speaker: "󰕾",
        wired: "󰋋",
        bluetooth: "󰂯",
        hdmi: "󰍹",
    })

    // Quickshell looks for NetworkManager once, when Networking is first used,
    // and never again; a system switch can start the bar while it's down
    property bool nmReady: false
    Process {
        running: true
        command: ["@gdbus@", "wait", "--system", "org.freedesktop.NetworkManager"]
        onExited: code => root.nmReady = code === 0
    }
    readonly property var wifiNet: {
        if (!root.nmReady) return null;
        for (const d of Networking.devices.values)
            for (const n of (d.networks?.values ?? []))
                if (n.connected) return n;
        return null;
    }

    // ------------------------------------------------------------
    // Left: logo, workspace ticks, window title
    // ------------------------------------------------------------
    Row {
        id: leftRow
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 18

        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: colors.accent
            font.family: root.monoFont
            font.pixelSize: 20
            text: ""
            TapHandler { onTapped: launcherToggle.running = true }
        }

        Item {
            id: wsStrip
            anchors.verticalCenter: parent.verticalCenter
            readonly property int count: root.myWorkspaces.length
            readonly property int slot: 16
            readonly property int activeIndex: Math.max(0, root.myWorkspaces.findIndex(w => w.is_active))
            width: count * slot
            height: 26

            // The model is a plain count, so tick items persist across niri
            // events and their changes can animate instead of being rebuilt.
            Repeater {
                model: wsStrip.count
                Item {
                    id: ws
                    required property int index
                    readonly property var info: root.myWorkspaces[index] ?? null
                    readonly property bool active: index === wsStrip.activeIndex
                    readonly property bool busy: info ? root.occupied(info.id) : false
                    readonly property bool urgent: info?.is_urgent ?? false
                    x: index * wsStrip.slot
                    width: wsStrip.slot
                    height: wsStrip.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        // even, like the bar, so they centre on a whole pixel
                        height: ws.busy || ws.urgent ? 14 : 6
                        radius: 1.5
                        color: ws.urgent ? colors.alert : colors.mist
                        // the sliding marker covers the active slot
                        opacity: ws.active ? 0 : (ws.urgent ? 1 : (ws.busy ? 0.5 : 0.22))
                        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    }
                    TapHandler { onTapped: if (ws.info) root.niri("focus-workspace", String(ws.info.idx)) }
                }
            }

            // The active marker slides between slots. Its leading edge moves
            // faster than its trailing edge, so it stretches into a short pill
            // in transit and settles back into a tick.
            Rectangle {
                id: marker
                readonly property real target: wsStrip.activeIndex * wsStrip.slot + (wsStrip.slot - 4) / 2
                property real lead: target
                property real trail: target
                Behavior on lead { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on trail { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

                readonly property real stretch: Math.abs(lead - trail)
                x: Math.min(lead, trail)
                width: 4 + stretch
                height: 22 - Math.min(10, stretch * 0.4)
                y: (wsStrip.height - height) / 2
                radius: 2
                color: colors.accent
            }
        }

        Text {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            // and short of the readout, which is wider than the clock
            width: Math.max(0, Math.min(implicitWidth, root.width * 0.28,
                readout.reveal > 0 ? readout.x - leftRow.x - title.x - 24 : Infinity))
            elide: Text.ElideRight
            color: colors.fog
            font.family: root.monoFont
            font.pixelSize: 14
            text: root.focusedWindow?.title ?? ""
        }
    }

    // ------------------------------------------------------------
    // Centre: the clock, flanked by the hour as 60 ticks that fill up
    // ------------------------------------------------------------
    component HourTicks: Row {
        id: ht
        property int from: 0
        property int count: 60
        property int tickHeight: 4
        spacing: 2
        Repeater {
            model: ht.count
            Rectangle {
                required property int index
                readonly property int minute: ht.from + index
                readonly property bool lit: minute <= root.now.getMinutes()
                anchors.bottom: parent.bottom
                width: 2
                height: minute % 15 === 0 ? ht.tickHeight + 5 : ht.tickHeight
                radius: 1
                color: lit ? colors.accent : colors.mist
                opacity: lit ? 0.95 : 0.16
            }
        }
    }

    // The clock: time over date in one column at the exact centre of the
    // bar, with the hour strips the same distance out on either side.
    Column {
        id: clock
        anchors.centerIn: parent
        spacing: 0
        // out before the readout unfolds, back once it has folded away
        opacity: readout.clockShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: colors.mist
            font.family: root.monoFont
            font.pixelSize: 15
            font.weight: Font.Bold
            lineHeight: 0.9
            text: Qt.formatTime(root.now, "HH:mm")
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int missed: root.notifications?.missedCount ?? 0
            // as wide as the date whatever it shows, so the strips either
            // side don't move
            width: dateWidth.implicitWidth
            horizontalAlignment: Text.AlignHCenter
            Text {
                id: dateWidth
                visible: false
                font: parent.font
                text: root.now.toLocaleDateString(Qt.locale(), "ddd d MMM").toUpperCase()
            }
            // what was missed stands in for the date, centred under the
            // time like it. Click: replay them; right-click: clear
            color: missed > 0 ? colors.accent : colors.fog
            font.family: root.monoFont
            font.pixelSize: 11
            font.letterSpacing: 1
            lineHeight: 0.9
            text: missed > 0 ? missed + " MISSED" : root.now.toLocaleDateString(Qt.locale(), "ddd d MMM").toUpperCase()
        }

        TapHandler { onTapped: root.notifications?.replay() }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: root.notifications?.clearMissed() }
    }

    // Ticks fill through the hour, the dots under them through the minute;
    // each dot sits under the tick of the same number, so the two read as
    // one scale.
    component ClockStrip: Column {
        id: cs
        property int from: 0
        spacing: 3
        HourTicks { from: cs.from; count: 30; tickHeight: 9 }
        Row {
            spacing: 2
            Repeater {
                model: 30
                Rectangle {
                    required property int index
                    readonly property int second: cs.from + index
                    readonly property int now: root.now.getSeconds()
                    width: 2
                    height: 2
                    radius: 1
                    color: second <= now ? colors.accent : colors.mist
                    // the leading dot is the brightest, so motion reads at a glance
                    opacity: second === now ? 1 : (second < now ? 0.5 : 0.14)
                }
            }
        }
    }

    // the strips are an odd height in the even bar; the half pixel down lands
    // them on the clock's centre instead of a pixel above it
    ClockStrip {
        anchors.right: clock.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 0.5
        from: 0
        opacity: clock.opacity
    }

    ClockStrip {
        anchors.left: clock.right
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 0.5
        from: 30
        opacity: clock.opacity
    }

    // a notification takes the clock's place while it's on show
    Readout {
        id: readout
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        notifications: root.notifications
    }

    // ------------------------------------------------------------
    // Right: dial meters
    // ------------------------------------------------------------
    component Meter: Row {
        id: meter
        property string glyph
        property real value: 0          // 0..1
        property string label
        property color tone: colors.accent
        property bool off: false
        // breathe the arc, for something in progress (charging)
        property bool pulse: false
        // past full: 0..1 of a second lap drawn over the ring in overTone,
        // for volume boosted above 100%
        property real overflow: 0
        property color overTone: colors.warn
        property real shownOver: off ? 0 : Math.max(0, Math.min(1, overflow))
        Behavior on shownOver { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        readonly property color glyphTone: shownOver > 0 ? overTone : tone
        // the narrow battery and bolt glyphs are already centred across; the rest sit left
        property real glyphNudgeX: 1
        property real shown: off ? 0 : Math.max(0, Math.min(1, value))
        Behavior on shown { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        spacing: 9

        // the icon inside a small ring whose arc fills to the level -- a tiny
        // version of the lockscreen dial and launcher ring
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(colors.mist.r, colors.mist.g, colors.mist.b, 0.16)
                    strokeWidth: 2
                    fillColor: "transparent"
                    PathAngleArc { centerX: 14; centerY: 14; radiusX: 12.5; radiusY: 12.5; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    id: arc
                    property real breath: 1
                    strokeColor: Qt.rgba(meter.tone.r, meter.tone.g, meter.tone.b, breath)
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 14; centerY: 14; radiusX: 12.5; radiusY: 12.5; startAngle: -90; sweepAngle: 360 * meter.shown }
                }
                // the second lap, a touch thicker so it reads as laid on top
                ShapePath {
                    id: overArc
                    property real glow: 1
                    strokeColor: Qt.rgba(meter.overTone.r, meter.overTone.g, meter.overTone.b, glow)
                    strokeWidth: 2.5
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 14; centerY: 14; radiusX: 12.5; radiusY: 12.5; startAngle: -90; sweepAngle: 360 * meter.shownOver }
                }
            }

            // the overflow glows while it lasts
            SequentialAnimation {
                running: meter.shownOver > 0
                loops: Animation.Infinite
                NumberAnimation { target: overArc; property: "glow"; to: 0.55; duration: 700; easing.type: Easing.InOutSine }
                NumberAnimation { target: overArc; property: "glow"; to: 1; duration: 700; easing.type: Easing.InOutSine }
                onRunningChanged: if (!running) overArc.glow = 1
            }

            SequentialAnimation {
                running: meter.pulse
                loops: Animation.Infinite
                NumberAnimation { target: arc; property: "breath"; to: 0.35; duration: 1400; easing.type: Easing.InOutSine }
                NumberAnimation { target: arc; property: "breath"; to: 1; duration: 1400; easing.type: Easing.InOutSine }
                // settle back to full when charging stops
                onRunningChanged: if (!running) arc.breath = 1
            }
            Text {
                anchors.centerIn: parent
                // the icon glyphs sit a pixel up and left of their box's
                // centre; nudge them onto the middle of the ring
                anchors.horizontalCenterOffset: meter.glyphNudgeX
                anchors.verticalCenterOffset: 1
                color: meter.off ? colors.dim : meter.glyphTone
                font.family: root.monoFont
                font.pixelSize: 14
                text: meter.glyph
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            // the font's box reserves room for descenders, so centring the box
            // leaves the digits sitting a pixel high; nudge them onto the line
            anchors.verticalCenterOffset: 1
            // whole pixels, so the rings to its left sit on the pixel grid and
            // their glyphs stay centred whatever the label says
            width: Math.ceil(implicitWidth)
            color: meter.off ? colors.dim : (meter.shownOver > 0 ? meter.overTone : colors.fog)
            font.family: root.monoFont
            font.pixelSize: 14
            text: meter.label
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 22

        Meter {
            visible: root.sink !== null
            // the icon names the output; muting greys the ring and says so,
            // and on the speakers swaps in the crossed-out speaker
            glyph: root.muted && root.output === "speaker" ? "󰝟" : root.outputGlyphs[root.output]
            value: Math.min(root.volume, 1)
            // boosted past 100% (up to the 150% cap): a peach second lap.
            // Judged on the shown percentage, since stepping the volume
            // leaves float dust (100% can be 1.0000000002)
            overflow: Math.max(0, Math.min(Math.round(root.volume * 100), 150) - 100) / 50
            off: root.muted
            label: root.muted ? "muted" : Math.round(root.volume * 100) + "%"
        }

        Meter {
            glyph: root.wifiNet ? "󰖩" : "󰖪"
            value: root.wifiNet?.signalStrength ?? 0
            off: root.wifiNet === null
            label: root.wifiNet?.name ?? "offline"
        }

        Meter {
            glyphNudgeX: 0
            visible: root.battery >= 0
            // a bolt whenever the charger is connected; the ring breathes
            // while power is actually going in, and holds still once the
            // charge limit is reached
            glyph: root.pluggedIn ? "󱐋" : "󰁹"
            pulse: root.charging
            value: root.battery / 100
            tone: root.pluggedIn ? colors.accent
                : (root.battery <= 15 ? colors.alert : (root.battery <= 30 ? colors.warn : colors.accent))
            label: root.battery + "%"
        }
    }
}
