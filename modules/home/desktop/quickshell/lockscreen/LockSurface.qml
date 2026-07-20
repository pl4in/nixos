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
    // Catppuccin Mocha, matching the rest of the system. `accent` (blue) is
    // the one color reused system-wide -- niri's focus ring, waybar's
    // active workspace, and here -- so the lock screen reads as part of
    // the same system rather than a one-off.
    QtObject {
        id: palette
        readonly property color ink: "#11111b"      // crust
        readonly property color mist: "#cdd6f4"     // text
        readonly property color fog: "#a6adc8"      // subtext0
        readonly property color wire: "#33585b70"   // surface2 @ ~20%
        readonly property color accent: "#89b4fa"   // blue
        readonly property color alert: "#f38ba8"    // red
    }

    readonly property string monoFont: "FiraCode"
    readonly property string sansFont: "FiraCode"

    // ------------------------------------------------------------
    // Background: a screenshot taken (via grim, in shell.qml) *before*
    // the lock engaged, so there's no race between "capture the desktop"
    // and "the lock surface has already replaced it."
    // ------------------------------------------------------------
    required property string backgroundSource

    Image {
        id: wallpaperShot
        anchors.fill: parent
        source: root.backgroundSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // No `cache: false` here (unlike the first attempt at this) --
        // each lock is a fresh process with a freshly-captured
        // screenshot, so there's no stale-content risk from caching, and
        // caching means the scenegraph doesn't need to re-read this file
        // from disk if the GPU texture gets invalidated (e.g. across a
        // suspend/resume cycle), which was intermittently racing with
        // something and throwing decode errors on wake.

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

    MultiEffect {
    anchors.fill: parent

    source: wallpaperShot
    visible: wallpaperShot.status === Image.Ready

    blurEnabled: true

    // 0–1 in Qt6 instead of a large pixel radius.
    blurMax: 64
    blur: 1.0
}

    // Flat scrim for legibility everywhere...
    Rectangle {
        anchors.fill: parent
        color: palette.ink
        opacity: wallpaperShot.status === Image.Ready ? 0.4 : 1.0
        Behavior on opacity { NumberAnimation { duration: 250 } }
    }

    // ------------------------------------------------------------
    // Hostname (for the prompt line) -- read directly from
    // /etc/hostname rather than shelling out to a `hostname` binary,
    // which isn't guaranteed to exist.
    // ------------------------------------------------------------
    readonly property string hostname: hostnameFile.text().trim()
    FileView {
        id: hostnameFile
        path: "/etc/hostname"
        blockLoading: true
    }

    // ------------------------------------------------------------
    // The whole composition, animated in as one deliberate moment
    // rather than piece by piece.
    // ------------------------------------------------------------
    Column {
        id: composition
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -parent.height * 0.04
        spacing: 28

        opacity: 0
        property real entranceOffset: 16
        transform: Translate { y: composition.entranceOffset }

        Component.onCompleted: entrance.start()
        ParallelAnimation {
            id: entrance
            NumberAnimation { target: composition; property: "opacity"; to: 1; duration: 550; easing.type: Easing.OutCubic }
            NumberAnimation { target: composition; property: "entranceOffset"; to: 0; duration: 550; easing.type: Easing.OutCubic }
        }

        // -- Readout: clock + date --------------------------------
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            property var now: new Date()
            Timer { interval: 1000; running: true; repeat: true; onTriggered: parent.now = new Date() }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                renderType: Text.NativeRendering
                color: palette.mist
                font.family: root.monoFont
                font.pixelSize: 92
                font.weight: Font.Light
                text: {
                    const h = parent.now.getHours().toString().padStart(2, "0");
                    const m = parent.now.getMinutes().toString().padStart(2, "0");
                    return `${h}:${m}`;
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                renderType: Text.NativeRendering
                color: palette.fog
                font.family: root.sansFont
                font.pixelSize: 14
                font.letterSpacing: 2
                text: parent.now.toLocaleDateString(Qt.locale(), "ddd \u00B7 d MMM").toUpperCase()
            }
        }

        // -- Divider: separates readout from the interactive prompt --
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 48
            height: 1
            color: palette.wire
        }

        // -- Prompt row: styled as a real shell prompt ------------
        Item {
            id: promptWrap
            anchors.horizontalCenter: parent.horizontalCenter
            width: promptRow.width
            height: promptRow.height + 10

            property real shake: 0
            anchors.horizontalCenterOffset: shake
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: promptWrap; property: "shake"; to: -8; duration: 40 }
                NumberAnimation { target: promptWrap; property: "shake"; to: 8; duration: 40 }
                NumberAnimation { target: promptWrap; property: "shake"; to: -4; duration: 40 }
                NumberAnimation { target: promptWrap; property: "shake"; to: 0; duration: 40 }
            }

            Row {
                id: promptRow
                spacing: 10

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                    color: palette.fog
                    font.family: root.monoFont
                    font.pixelSize: 17
                    text: `${Quickshell.env("USER") ?? ""}@${root.hostname}`
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    renderType: Text.NativeRendering
                    color: root.context.showFailure ? palette.alert : palette.accent
                    font.family: root.monoFont
                    font.pixelSize: 17
                    font.bold: true
                    text: "\u276F"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                TextInput {
                    id: passwordInput
                    anchors.verticalCenter: parent.verticalCenter
                    width: 220
                    color: palette.mist
                    font.family: root.monoFont
                    font.pixelSize: 17
                    echoMode: TextInput.Password
                    passwordCharacter: "\u2022"
                    clip: true

                    focus: true
                    enabled: !root.context.unlockInProgress && !root.context.lockedOut
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText

                    // Block cursor instead of the default thin caret --
                    // reads as a terminal prompt, not a form field.
                    cursorDelegate: Rectangle {
                        width: 9
                        height: passwordInput.font.pixelSize + 2
                        color: palette.accent
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: passwordInput.activeFocus
                            NumberAnimation { from: 1; to: 0.15; duration: 450 }
                            NumberAnimation { from: 0.15; to: 1; duration: 450 }
                        }
                    }

                    onTextChanged: root.context.currentText = this.text
                    onAccepted: root.context.tryUnlock()

                    Connections {
                        target: root.context
                        function onCurrentTextChanged() {
                            if (passwordInput.text !== root.context.currentText)
                                passwordInput.text = root.context.currentText;
                        }
                    }
                }

                // Braille-dot spinner while PAM is checking, instead of a
                // generic widget spinner.
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.context.unlockInProgress
                    color: palette.accent
                    font.family: root.monoFont
                    font.pixelSize: 17

                    property var frames: ["\u280B","\u2819","\u2839","\u2838","\u283C","\u2834","\u2826","\u2827","\u2807","\u280F"]
                    property int frame: 0
                    text: frames[frame]
                    Timer {
                        interval: 80
                        running: root.context.unlockInProgress
                        repeat: true
                        onTriggered: parent.frame = (parent.frame + 1) % parent.frames.length
                    }
                }
            }

            // Baseline rule under the prompt -- the "input field" reads
            // as a line, not a boxed pill.
            Rectangle {
                anchors.top: promptRow.bottom
                anchors.topMargin: 8
                anchors.left: promptRow.left
                width: promptRow.width
                height: 1
                color: passwordInput.activeFocus
                    ? (root.context.showFailure ? palette.alert : palette.accent)
                    : palette.wire
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        // -- Status line: always present, content/color changes ---
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            renderType: Text.NativeRendering
            font.family: root.monoFont
            font.pixelSize: 12
            font.letterSpacing: 1
            color: root.context.lockedOut || root.context.showFailure ? palette.alert : palette.fog
            text: {
                if (root.context.lockedOut)
                    return `TOO MANY ATTEMPTS \u2014 RETRY IN ${root.context.lockoutSeconds}S`;
                if (root.context.showFailure)
                    return "INCORRECT PASSWORD";
                return "RETURN TO UNLOCK";
            }

            property bool wasFailure: false
            onTextChanged: {
                if (root.context.showFailure && !wasFailure) shakeAnim.start();
                wasFailure = root.context.showFailure;
            }
        }
    }

    Component.onCompleted: passwordInput.forceActiveFocus()
}
