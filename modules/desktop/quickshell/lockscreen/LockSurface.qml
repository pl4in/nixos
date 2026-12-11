import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Item {
    id: root

    required property LockContext context
    required property ShellScreen screen

    // ------------------------------------------------------------
    // Design tokens
    // ------------------------------------------------------------
    // Catppuccin Mocha, matching the rest of the system. `accent` is the
    // one color reused system-wide -- niri's focus ring, the bar, the launcher and
    // here. It's filled in from palette.nix by _package.nix.
    // (Named `colors`, not `palette`: every Item already has a built-in
    // `palette` property, which shadows an id of that name in delegates.)
    QtObject {
        id: colors
        readonly property color ink: "#11111b"      // crust
        readonly property color field: "#73181825"  // mantle @ 45%
        readonly property color edge: "#33cdd6f4"   // text @ 20%, catches light
        readonly property color mist: "#cdd6f4"     // text
        readonly property color fog: "#a6adc8"      // subtext0
        readonly property color dim: "#7f849c"      // overlay1
        readonly property color wire: "#59585b70"   // surface2 @ 35%
        readonly property color accent: "@accent@"  // palette.accent
        readonly property color alert: "#f38ba8"    // red
    }

    readonly property string monoFont: "@monoFont@"
    readonly property string displayFont: "@sansFont@"

    // ------------------------------------------------------------
    // Background: a screenshot of the desktop taken (via grim, in shell.qml)
    // *before* the lock engaged, so there's no race between "capture the
    // desktop" and "the lock surface has already replaced it". It's frosted
    // and darkened below so nothing on it is readable and even a white window
    // turns into a dark backdrop.
    // ------------------------------------------------------------
    required property string backgroundSource

    Image {
        id: wallpaperShot
        anchors.fill: parent
        source: root.backgroundSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // never shown directly: the screenshot fallback must not be readable
        visible: false
        // Caching is fine: each lock is a fresh process, and it means the
        // scenegraph doesn't need to re-read this file from disk if the GPU
        // texture gets invalidated (e.g. across a suspend/resume cycle).

        // Cheap safety net: if a decode ever does fail transiently,
        // retry once after a beat rather than leaving a blank background.
        property int retries: 0
        onStatusChanged: {
            if (status === Image.Error && retries < 3) {
                retries += 1;
                retryTimer.start();
            }
        }
        Timer {
            id: retryTimer
            interval: 150
            onTriggered: {
                wallpaperShot.source = "";
                wallpaperShot.source = root.backgroundSource;
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: colors.ink
    }

    // Frosted background: blurred enough that nothing behind the lock is
    // readable. Lowered contrast squeezes the range toward the middle, so a
    // white window comes down a lot while a dark desktop barely moves; a
    // light tint then settles both onto the palette.
    MultiEffect {
        anchors.fill: parent
        source: wallpaperShot
        visible: wallpaperShot.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        blurMultiplier: 0.8
        contrast: -0.45
        brightness: -0.18
        saturation: -0.1
    }

    Rectangle {
        anchors.fill: parent
        color: colors.ink
        opacity: 0.35
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onPositionChanged: root.context.tryFace(true)
    }

    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ------------------------------------------------------------
    // Off-centre composition across the whole screen: a huge dial whose
    // ring runs off the right edge, the time anchored bottom-left with the
    // prompt under it, and the middle left empty.
    // ------------------------------------------------------------
    Item {
        id: stage
        anchors.fill: parent
        clip: true
        opacity: 0

        readonly property real margin: Math.round(root.height * 0.09)

        // -- The dial: 60 ticks that fill with the accent as the minute
        //    goes by. Centred past the right third, so only an arc shows.
        Item {
            id: dial
            width: Math.round(root.height * 1.16)
            height: width
            x: Math.round(root.width * 0.80 - width / 2)
            y: Math.round((root.height - height) / 2)

            readonly property int second: root.now.getSeconds()

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: colors.accent
                shadowBlur: 0.6
                shadowOpacity: 0.45
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }

            Repeater {
                model: 60
                Rectangle {
                    required property int index
                    readonly property bool major: index % 5 === 0
                    readonly property bool lit: index <= dial.second

                    width: major ? 5 : 3
                    height: major ? 44 : 22
                    radius: width / 2
                    x: (dial.width - width) / 2
                    y: major ? 0 : 11
                    color: lit ? colors.accent : colors.mist
                    opacity: lit ? 1.0 : (major ? 0.32 : 0.16)
                    Behavior on color { ColorAnimation { duration: 300 } }
                    Behavior on opacity { NumberAnimation { duration: 300 } }

                    transform: Rotation {
                        origin.x: width / 2
                        origin.y: dial.height / 2 - y
                        angle: index * 6
                    }
                }
            }
        }

        // -- Header, top-left: who/where and a quiet status line ---------
        Column {
            x: stage.margin
            y: stage.margin * 0.8
            spacing: 6

            Text {
                renderType: Text.NativeRendering
                color: colors.accent
                font.family: root.monoFont
                font.pixelSize: 12
                font.letterSpacing: 4
                leftPadding: 2
                text: "\u{F033E}  LOCKED"
            }

            Text {
                renderType: Text.NativeRendering
                color: colors.mist
                font.family: root.displayFont
                font.pixelSize: 36
                font.weight: Font.Light
                textFormat: Text.StyledText
                text: `${Quickshell.env("USER") ?? ""}<font color="${colors.accent}">@</font>${root.hostname}`
            }

            Text {
                renderType: Text.NativeRendering
                color: colors.dim
                font.family: root.monoFont
                font.pixelSize: 13
                font.letterSpacing: 1
                leftPadding: 2
                text: {
                    const parts = [];
                    if (root.battery >= 0)
                        parts.push(`${root.pluggedIn ? "\u{F140B}" : "\u{F0079}"} ${root.battery}%`);
                    if (root.uptime !== "") parts.push(`up ${root.uptime}`);
                    return parts.join("   ");
                }
            }
        }

        // -- Time, date and prompt, anchored bottom-left ----------------
        Column {
            x: stage.margin
            anchors.bottom: parent.bottom
            anchors.bottomMargin: stage.margin
            spacing: 0

            Text {
                renderType: Text.NativeRendering
                color: colors.fog
                font.family: root.monoFont
                font.pixelSize: 16
                font.letterSpacing: 4
                leftPadding: 6
                text: root.now.toLocaleDateString(Qt.locale(), "dddd d MMMM").toUpperCase()
            }

            Text {
                renderType: Text.NativeRendering
                color: colors.mist
                font.family: root.displayFont
                font.pixelSize: Math.round(root.height * 0.24)
                font.weight: Font.Light
                // trim the font's generous ascent so the date sits close
                topPadding: -Math.round(font.pixelSize * 0.16)
                bottomPadding: -Math.round(font.pixelSize * 0.06)
                // pull the big glyphs' side bearing back onto the margin
                leftPadding: -Math.round(font.pixelSize * 0.04)
                text: {
                    const h = root.now.getHours().toString().padStart(2, "0");
                    const m = root.now.getMinutes().toString().padStart(2, "0");
                    return `${h}:${m}`;
                }
            }

            Item { width: 1; height: 20 }

                    // -- Prompt -------------------------------------------
            Item {
                id: promptWrap
                width: 340
                height: 48

                property real shake: 0
                transform: Translate { x: promptWrap.shake }
                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: promptWrap; property: "shake"; to: -8; duration: 40 }
                    NumberAnimation { target: promptWrap; property: "shake"; to: 8; duration: 40 }
                    NumberAnimation { target: promptWrap; property: "shake"; to: -4; duration: 40 }
                    NumberAnimation { target: promptWrap; property: "shake"; to: 0; duration: 40 }
                }

                readonly property bool failing: root.context.showFailure || root.context.lockedOut
                readonly property color stateColor: failing ? colors.alert : colors.accent

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    color: colors.field
                    border.width: 1
                    border.color: passwordInput.text.length > 0 || promptWrap.failing
                        ? promptWrap.stateColor : colors.edge
                    Behavior on border.color { ColorAnimation { duration: 150 } }
                }

                Text {
                    id: lockGlyph
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                    color: promptWrap.stateColor
                    font.family: root.monoFont
                    font.pixelSize: 16
                    text: "\u{F033E}"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    anchors.left: lockGlyph.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    visible: passwordInput.text.length === 0
                    renderType: Text.NativeRendering
                    color: promptWrap.failing ? colors.alert : colors.dim
                    font.family: root.monoFont
                    font.pixelSize: 14
                    text: {
                        if (root.context.lockedOut)
                            return `wait ${root.context.lockoutSeconds}s`;
                        if (root.context.showFailure)
                            return "wrong password";
                        if (root.context.faceInProgress)
                            return "looking for you";
                        return "password";
                    }
                }

                TextInput {
                    id: passwordInput
                    anchors.left: lockGlyph.right
                    anchors.leftMargin: 12
                    anchors.right: spinner.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    color: colors.mist
                    font.family: root.monoFont
                    font.pixelSize: 14
                    font.letterSpacing: 3
                    echoMode: TextInput.Password
                    passwordCharacter: "\u2022"
                    clip: true

                    focus: true
                    enabled: !root.context.unlockInProgress && !root.context.lockedOut
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText

                    // thin accent caret, only once something is typed, so
                    // the placeholder reads cleanly when empty
                    cursorDelegate: Rectangle {
                        width: 2
                        height: passwordInput.font.pixelSize + 4
                        radius: 1
                        color: colors.accent
                        visible: passwordInput.text.length > 0
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: passwordInput.activeFocus
                            NumberAnimation { from: 1; to: 0.15; duration: 450 }
                            NumberAnimation { from: 0.15; to: 1; duration: 450 }
                        }
                    }

                    onTextChanged: root.context.currentText = this.text
                    onAccepted: root.context.tryUnlock()

                    // still typed: accepted stays false, so the key passes on
                    Keys.onPressed: root.context.tryFace(false)

                    Connections {
                        target: root.context
                        function onCurrentTextChanged() {
                            if (passwordInput.text !== root.context.currentText)
                                passwordInput.text = root.context.currentText;
                        }
                        function onShowFailureChanged() {
                            if (root.context.showFailure) shakeAnim.start();
                        }
                    }
                }

                // Braille-dot spinner while PAM is checking; an enter
                // hint once something is typed.
                Text {
                    id: spinner
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                    color: root.context.unlockInProgress ? colors.accent : colors.dim
                    opacity: root.context.unlockInProgress || passwordInput.text.length > 0 ? 1 : 0
                    font.family: root.monoFont
                    font.pixelSize: 14
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    property var frames: ["\u280B","\u2819","\u2839","\u2838","\u283C","\u2834","\u2826","\u2827","\u2807","\u280F"]
                    property int frame: 0
                    text: root.context.unlockInProgress ? frames[frame] : "\u{F0311}"
                    Timer {
                        interval: 80
                        running: root.context.unlockInProgress
                        repeat: true
                        onTriggered: parent.frame = (parent.frame + 1) % parent.frames.length
                    }
                }
            }
        }
    }

    // Battery for the header, read from sysfs like the bar does (no UPower
    // daemon needed). Stays hidden (-1) on machines without BAT0.
    property int battery: -1
    property bool charging: false
    FileView {
        id: batCapacity
        path: "/sys/class/power_supply/BAT0/capacity"
        onLoaded: root.battery = parseInt(this.text().trim())
    }
    FileView {
        id: batStatus
        path: "/sys/class/power_supply/BAT0/status"
        onLoaded: root.charging = this.text().trim() === "Charging"
    }
    // plugged in comes from the charger, as in the bar: with a charge limit
    // the battery says "Not charging" while the charger is still connected
    property bool pluggedIn: false
    FileView {
        id: acOnline
        path: "/sys/class/power_supply/AC0/online"
        printErrors: false
        onLoaded: root.pluggedIn = this.text().trim() === "1"
    }
    Timer {
        interval: 2000; running: true; repeat: true
        onTriggered: { acOnline.reload(); batStatus.reload(); }
    }
    Timer {
        interval: 30000; running: true; repeat: true
        onTriggered: batCapacity.reload()
    }

    // Uptime for the header, from /proc/uptime (seconds since boot).
    property string uptime: ""
    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: {
            const s = Math.floor(parseFloat(this.text().split(" ")[0]));
            const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = d > 0 ? `${d}d ${h}h` : (h > 0 ? `${h}h ${m}m` : `${m}m`);
        }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: uptimeFile.reload() }

    // Hostname for the header -- read directly from /etc/hostname rather
    // than shelling out to a `hostname` binary, which isn't guaranteed to
    // exist.
    readonly property string hostname: hostnameFile.text().trim()
    FileView {
        id: hostnameFile
        path: "/etc/hostname"
        blockLoading: true
    }

    // Everything fades in as one deliberate moment.
    NumberAnimation {
        running: true
        target: stage; property: "opacity"; to: 1
        duration: 550; easing.type: Easing.OutCubic
    }

    Component.onCompleted: passwordInput.forceActiveFocus()
}
