import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

// Orbit launcher: a frosted disc. Your most-used apps sit on a ring inside a
// rim of 60 ticks (the same dial as the lockscreen); the ticks around the
// selected app light up. Typing narrows down what's on the ring; arrows or
// Tab move around it, Enter launches, Esc closes.
Item {
    id: root

    signal closed()

    // ------------------------------------------------------------
    // Design tokens -- Catppuccin Mocha, accent from palette.nix (filled in
    // by _package.nix). Same glass as the lockscreen, bar and terminal.
    // ------------------------------------------------------------
    QtObject {
        id: colors
        readonly property color glass: "#9e1e1e2e"  // base @ 62%, over blur
        readonly property color mist: "#cdd6f4"     // text
        readonly property color fog: "#a6adc8"      // subtext0
        readonly property color dim: "#7f849c"      // overlay1
        readonly property color edge: "#33cdd6f4"   // text @ 20%
        readonly property color accent: "@accent@"  // palette.accent
        readonly property color tint: Qt.rgba(accent.r, accent.g, accent.b, 0.18)
    }

    readonly property string monoFont: "@monoFont@"
    // icon treatment: "mono" tints every icon into the palette; "focus" does
    // the same but lets the selected app keep its own colours
    readonly property string iconStyle: Quickshell.env("LAUNCHER_ICONS") || "mono"
    readonly property string displayFont: "@sansFont@"

    // niri clips the blur and shadow to a circle of this size (niri.nix)
    implicitWidth: 480
    implicitHeight: 480

    // ------------------------------------------------------------
    // Apps and usage. Launch counts live in a small JSON file so the most
    // used apps take the ring.
    // ------------------------------------------------------------
    readonly property string statePath: Quickshell.env("LAUNCHER_STATE")
        || (Quickshell.env("HOME") + "/.local/state/quickshell-launcher.json")
    property var usage: ({})

    FileView {
        id: usageFile
        path: root.statePath
        blockLoading: true
        printErrors: false
        onLoaded: {
            try { root.usage = JSON.parse(this.text()); } catch (e) { root.usage = {}; }
        }
    }

    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay)

    function uses(e) { return root.usage[e.id] ?? 0; }

    function score(e, q) {
        const name = e.name.toLowerCase();
        let s = 0;
        if (name.startsWith(q)) s = 100;
        else if (name.split(/[\s-]+/).some(w => w.startsWith(q))) s = 70;
        else if ([e.genericName, e.comment, ...(e.keywords ?? [])].join(" ").toLowerCase().includes(q)) s = 40;
        else {
            // characters in order (fuzzy), e.g. "lbw" -> LibreWolf
            let i = 0;
            for (const ch of name) if (ch === q[i]) i++;
            if (i === q.length) s = 20;
        }
        return s > 0 ? s + Math.log(1 + root.uses(e)) * 6 : 0;
    }

    property string query: Quickshell.env("LAUNCHER_QUERY") ?? ""
    readonly property var results: {
        const q = root.query.trim().toLowerCase();
        if (q === "")
            return root.apps.slice().sort((a, b) => root.uses(b) - root.uses(a) || a.name.localeCompare(b.name));
        return root.apps
            .map(e => ({ e, s: root.score(e, q) }))
            .filter(r => r.s > 0)
            .sort((a, b) => b.s - a.s)
            .map(r => r.e);
    }

    readonly property var ring: root.results.slice(0, 10)
    property int selected: 0
    onQueryChanged: selected = 0

    function launch(e) {
        if (!e) return;
        const u = Object.assign({}, root.usage);
        u[e.id] = (u[e.id] ?? 0) + 1;
        root.usage = u;
        usageFile.setText(JSON.stringify(u));
        // in a scope of its own: a child left in the launcher's service
        // would die whenever the launcher restarts (every config change)
        if (e.runInTerminal) e.execute();
        else Quickshell.execDetached({
            command: ["@systemdRun@", "--user", "--scope", "--collect", "--quiet", "--", ...e.command],
            workingDirectory: e.workingDirectory,
        });
        root.closed();
    }

    function move(delta) {
        const n = root.ring.length;
        if (n > 0) root.selected = (root.selected + delta + n) % n;
    }

    // ------------------------------------------------------------
    // The disc
    // ------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: colors.glass
        border.width: 1
        border.color: colors.edge
    }

    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real step: ring.length > 0 ? 360 / ring.length : 0
    // angle (degrees, clockwise from 12 o'clock) of the selected app
    readonly property real selAngle: selected * step

    // rim ticks; the ones facing the selected app light up
    Repeater {
        model: 60
        Rectangle {
            required property int index
            readonly property real tickAngle: index * 6
            readonly property real dist: Math.abs(((tickAngle - root.selAngle) % 360 + 540) % 360 - 180)
            readonly property bool lit: root.ring.length > 0 && dist < root.step / 2
            readonly property bool major: index % 5 === 0
            width: major ? 3 : 2
            height: lit ? 16 : (major ? 12 : 7)
            radius: width / 2
            x: root.cx - width / 2
            y: 12
            color: lit ? colors.accent : colors.mist
            opacity: lit ? 1.0 : (major ? 0.3 : 0.14)
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on height { NumberAnimation { duration: 180 } }
            transform: Rotation { origin.x: width / 2; origin.y: root.cy - 12; angle: tickAngle }
        }
    }

    // apps on the ring
    Repeater {
        model: root.ring
        Item {
            id: sat
            required property var modelData
            required property int index
            readonly property real a: (index * root.step - 90) * Math.PI / 180
            readonly property bool active: index === root.selected
            width: 68; height: 68
            x: root.cx + Math.cos(a) * 168 - width / 2
            y: root.cy + Math.sin(a) * 168 - height / 2

            Rectangle {
                anchors.centerIn: parent
                width: 64; height: 64
                radius: 32
                color: colors.tint
                border.width: 1
                border.color: Qt.rgba(colors.accent.r, colors.accent.g, colors.accent.b, 0.55)
                opacity: sat.active ? 1 : 0
                scale: sat.active ? 1 : 0.8
                Behavior on opacity { NumberAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }
            Image {
                id: icon
                anchors.centerIn: parent
                width: sat.active ? 44 : 38; height: width
                sourceSize: Qt.size(88, 88)
                source: Quickshell.iconPath(sat.modelData?.icon ?? "", "application-x-executable")
                opacity: sat.active ? 1 : 0.75
                Behavior on width { NumberAnimation { duration: 150 } }
                Behavior on opacity { NumberAnimation { duration: 150 } }

                // pull the icon into the palette: keep its shading, swap its hues
                readonly property bool tinted: root.iconStyle === "mono" || !sat.active
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: icon.tinted ? 1.0 : 0.0
                    colorizationColor: sat.active ? colors.accent : colors.fog
                    brightness: icon.tinted && !sat.active ? 0.05 : 0.0
                    Behavior on colorization { NumberAnimation { duration: 150 } }
                }
            }
            HoverHandler { onHoveredChanged: if (hovered) root.selected = sat.index }
            TapHandler { onTapped: root.launch(sat.modelData) }
        }
    }

    // the hub: search line, then the selected app
    Column {
        anchors.centerIn: parent
        width: 250
        spacing: 12

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: colors.accent
            font.family: root.monoFont
            font.pixelSize: 22
            text: ""
        }

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: input.height

            Text {
                anchors.centerIn: parent
                visible: input.text.length === 0
                color: colors.dim
                font.family: root.monoFont
                font.pixelSize: 15
                text: "type to search"
            }

            TextInput {
                id: input
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, parent.width)
                color: colors.mist
                font.family: root.monoFont
                font.pixelSize: 17
                horizontalAlignment: TextInput.AlignHCenter
                clip: true
                focus: true
                text: root.query
                onTextChanged: root.query = text

                cursorDelegate: Rectangle {
                    width: 2
                    height: input.font.pixelSize + 4
                    radius: 1
                    color: colors.accent
                    visible: input.text.length > 0
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) root.closed();
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        root.launch(root.ring[root.selected]);
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                        root.move(1);
                    else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                        root.move(-1);
                    else return;
                    event.accepted = true;
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 36; height: 1
            color: colors.edge
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: root.ring.length > 0 ? colors.accent : colors.dim
            font.family: root.displayFont
            font.pixelSize: 22
            text: root.ring[root.selected]?.name ?? "nothing matches"
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: colors.fog
            font.family: root.monoFont
            font.pixelSize: 12
            font.letterSpacing: 1
            text: (root.ring[root.selected]?.genericName ?? "").toUpperCase()
        }
    }

    // the window is reused across opens, so each one starts from scratch here
    function reset() {
        input.text = "";
        root.selected = 0;
        input.forceActiveFocus();
    }

    Component.onCompleted: input.forceActiveFocus()
}
