import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications

// One notification at a time, in place of the bar's clock: the app, then a
// line that scrolls once if it's too long, over ticks that drain toward the
// middle the way the clock's strips fill. Hovering holds it and widens the
// line with the rest: how long ago it came, the whole message looping and
// the app's actions. Click: its default action;
// right-click: dismiss. The recap of what was missed reads the same way;
// click replays it, right-click clears it.
//
// It unfolds from the centre and folds back into it, the way its ticks
// drain. What it shows is held while it folds, since the notification
// itself is gone by then; one taking another's place waits for the fold.
Item {
    id: card

    required property var notifications    // Notifications.qml
    readonly property var sudo: notifications?.sudo ?? null
    readonly property var entry: sudo ? null : (notifications?.current ?? null)
    readonly property var n: entry?.n ?? null
    readonly property bool ask: entry?.kind === "ask"
    readonly property bool recap: !sudo && !entry && (notifications?.recap ?? false)
    readonly property bool active: sudo !== null || entry !== null || recap
    readonly property bool critical: n !== null && !ask && n.urgency === NotificationUrgency.Critical
    readonly property bool open: hover.hovered && active
    readonly property int waiting: notifications?.waiting ?? 0

    // ------------------------------------------------------------
    // What's drawn: a copy of the live state, taken while it's the same
    // thing on show, kept as it was once it isn't
    // ------------------------------------------------------------
    readonly property var key: sudo ? "sudo" : recap ? "recap" : entry
    property var shownKey: null
    readonly property var head: ({
        sudo: sudo !== null, recap, ask,
        name: sudo ? "SUDO" : recap ? "MISSED" : (entry?.name ?? "").toUpperCase(),
        count: entry?.count ?? 0,
        icon: sudo ? "" : (entry?.icon ?? ""),
        at: entry?.at ?? 0,
        // a themed icon passed as the picture (notify-send -i) is an icon,
        // tinted like the rest (Notifications.iconOf); only real image
        // data is the sender's
        picture: (n?.image ?? "").startsWith("image://icon/") ? "" : (n?.image ?? ""),
    })
    property var shownHead: ({ sudo: false, recap: false, ask: false, name: "", count: 0, icon: "", at: 0, picture: "" })
    property var shownSegments: []
    property color shownTone: colors.accent
    property real shownLevel: 1
    property int shownWaiting: 0
    property bool shownOpen: false

    // read from the daemon itself, not this card's bindings, which can lag
    // a step behind while a change goes through them
    function liveKey() {
        const d = notifications;
        if (!d) return null;
        return d.sudo !== null ? "sudo" : d.current ? d.current : d.recap ? "recap" : null;
    }
    function live() { return liveKey() !== null; }
    function current() { return live() && liveKey() === shownKey; }
    onHeadChanged: if (current()) shownHead = head
    onSegmentsChanged: if (current()) shownSegments = segments
    onToneChanged: if (current()) shownTone = tone
    onLevelChanged: if (current()) shownLevel = level
    onWaitingChanged: if (current()) shownWaiting = waiting
    onOpenChanged: { if (current()) shownOpen = open; restartPhase(); }

    function adopt() {
        shownKey = liveKey();
        shownHead = head;
        shownSegments = segments;
        shownTone = tone;
        shownLevel = level;
        shownWaiting = waiting;
        shownOpen = open;
        restartPhase();
    }

    // 0 folded into the centre, 1 open
    property real reveal: 0
    // the clock only comes back once nothing is on its way
    readonly property bool clockShown: !active && reveal < 0.3

    NumberAnimation {
        id: fold
        target: card; property: "reveal"; to: 0
        duration: 300; easing.type: Easing.InOutCubic
        onFinished: card.step()
    }
    SequentialAnimation {
        id: unfold
        // from the clock, after it has faded
        PauseAnimation { id: wait; duration: 0 }
        NumberAnimation { target: card; property: "reveal"; to: 1; duration: 420; easing.type: Easing.OutCubic }
    }

    function step() {
        if (live() && liveKey() === shownKey) {
            if (card.reveal < 1 && !unfold.running) { fold.stop(); wait.duration = 0; unfold.start(); }
        } else if (card.reveal > 0) {
            if (!fold.running) { unfold.stop(); fold.start(); }
        } else if (live()) {
            adopt();
            wait.duration = rested ? 160 : 0;
            rested = false;
            unfold.start();
        } else {
            rested = true;
        }
    }
    onKeyChanged: step()
    onActiveChanged: step()
    // folded with nothing after it, so the clock is back and the next line
    // waits for it to fade
    property bool rested: true

    QtObject {
        id: colors
        readonly property color mist: "#cdd6f4"     // text
        readonly property color fog: "#a6adc8"      // subtext0
        readonly property color dim: "#7f849c"      // overlay1
        readonly property color accent: "@accent@"  // palette.accent
        readonly property color warn: "#fab387"     // peach
        readonly property color alert: "#f38ba8"    // red
    }
    readonly property string monoFont: "@monoFont@"

    // hugs what it shows, so it stays centred on the clock; longer lines
    // scroll within the cap
    // the gap before the right side only when there is one, so the line
    // sits centred; even, so centring it lands on a whole pixel
    readonly property real tailGap: tail.implicitWidth > 0 ? 14 : 0
    readonly property real natural: lead.implicitWidth + 14 + line.implicitWidth + tailGap + tail.implicitWidth
    readonly property real target: 2 * Math.ceil(Math.min(shownOpen ? 820 : 560, natural) / 2)
    // what rounding up to even added, split either side so the content
    // itself sits on the centre
    readonly property real inset: Math.max(0, target - natural) / 2
    width: target
    // not while folded: a new line starts at its own width
    Behavior on width { enabled: card.reveal > 0; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property real now: Date.now()
    Timer {
        interval: card.sudo ? 50 : 1000
        repeat: true
        running: card.sudo !== null || card.open
        triggeredOnStart: true
        onTriggered: card.now = Date.now()
    }

    readonly property real level: sudo
        ? Math.max(0, Math.min(1, (sudo.deadline - now) / sudo.timeout))
        : (notifications?.remaining ?? 1)
    readonly property color tone: sudo ? (level < 0.3 ? colors.warn : colors.accent)
        : critical ? colors.alert : colors.accent

    HoverHandler {
        id: hover
        onHoveredChanged: if (card.notifications) card.notifications.hovers += hovered ? 1 : -1
    }
    TapHandler {
        enabled: (card.entry !== null && !card.ask) || card.recap
        onTapped: card.recap ? card.notifications.replay() : card.notifications.invoke(card.entry)
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: card.entry !== null || card.recap
        onTapped: card.recap ? card.notifications.clearMissed() : card.notifications.close(card.entry, "dismiss")
    }

    // ------------------------------------------------------------
    // What the line says, as segments: [text, colour]
    // ------------------------------------------------------------
    // some apps send markup even though the server says it takes none
    function flat(s) {
        return (s ?? "").replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
            .replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&")
            .replace(/\s+/g, " ").trim();
    }
    readonly property var segments: {
        if (sudo) {
            const s = [[sudo.job || sudo.command, colors.mist]];
            if (!open) return s;
            if (sudo.job) s.push(["as root", colors.dim], [sudo.command.replace(/^sudo /, ""), colors.fog]);
            if ((sudo.from ?? []).length) s.push(["from", colors.dim], [sudo.from.join(" ← "), colors.fog]);
            if ((sudo.env ?? []).length) s.push(["env", colors.dim], [sudo.env.join(" "), colors.fog]);
            return s;
        }
        if (recap) return card.notifications.missed.map(e => [e.count + " " + e.name.toLowerCase(), colors.mist]);
        if (ask) return [["wants to notify", colors.mist]];
        if (!n) return [];
        return [[flat(n.summary), colors.mist], [flat(n.body), colors.fog]].filter(s => s[0] !== "");
    }

    function ago(t) {
        const s = Math.max(0, Math.round((card.now - t) / 1000));
        return s < 60 ? "now" : s < 3600 ? Math.floor(s / 60) + "m" : Math.floor(s / 3600) + "h";
    }

    // the content, clipped to a span that opens from the centre; the
    // inner item keeps it laid out at full width while the span grows
    Item {
        id: body
        anchors.horizontalCenter: parent.horizontalCenter
        // even, like the card, so the clip lands on whole pixels
        width: 2 * Math.round(card.width * card.reveal / 2)
        height: card.height
        clip: true
        opacity: Math.max(0, Math.min(1, (card.reveal - 0.3) / 0.3))

        Item {
            id: inner
            x: (body.width - card.width) / 2
            width: card.width
            height: card.height

            // ------------------------------------------------------------
            // Left: the sender's picture, or the app's icon; app; age
            // ------------------------------------------------------------
            Row {
                id: lead
                x: card.inset
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -6
                spacing: 9

                Item {
                    id: art
                    // collapses when there's nothing to show, so the line stays centred
                    visible: !card.shownHead.sudo && (art.showPicture || card.shownHead.icon !== "")
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16
                    readonly property string picture: card.shownHead.picture
                    // only a picture that actually loaded: some senders pass an image
                    // reference that draws nothing
                    readonly property bool showPicture: picture !== "" && pictureImage.status === Image.Ready
                        && pictureImage.implicitWidth > 0

                    Image {
                        id: icon
                        anchors.fill: parent
                        visible: !art.showPicture
                        sourceSize: Qt.size(32, 32)
                        source: card.shownHead.icon
                        layer.enabled: true
                        // lifted first: tinting keeps an icon's lightness, so a dark
                        // one would come out a muddy shade of the accent
                        layer.effect: MultiEffect { brightness: 0.45; colorization: 1.0; colorizationColor: card.shownTone }
                    }
                    Image {
                        id: pictureImage
                        anchors.fill: parent
                        visible: false
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(32, 32)
                        source: art.picture
                    }
                    Rectangle { id: round; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                    MultiEffect {
                        anchors.fill: parent
                        visible: art.showPicture
                        source: pictureImage
                        maskEnabled: true
                        maskSource: round
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: card.shownTone
                    font.family: card.monoFont
                    font.pixelSize: 11
                    font.letterSpacing: 1
                    font.weight: Font.Bold
                    text: card.shownHead.name
                }
                // a burst folded into one
                Text {
                    visible: card.shownHead.count > 1
                    anchors.verticalCenter: parent.verticalCenter
                    color: colors.dim
                    font.family: card.monoFont
                    font.pixelSize: 11
                    text: "×" + card.shownHead.count
                }
                Text {
                    visible: card.shownOpen && card.shownHead.at > 0
                    anchors.verticalCenter: parent.verticalCenter
                    color: colors.dim
                    font.family: card.monoFont
                    font.pixelSize: 11
                    text: card.ago(card.shownHead.at)
                }
            }

            // ------------------------------------------------------------
            // Right: what you can do, or what's waiting
            // ------------------------------------------------------------
            Row {
                id: tail
                anchors.right: parent.right
                anchors.rightMargin: card.inset
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -6
                spacing: 14

                Text {
                    visible: card.shownHead.sudo
                    color: colors.dim
                    font.family: card.monoFont
                    font.pixelSize: 11
                    textFormat: Text.StyledText
                    text: "<font color='" + colors.mist + "'>copilot</font> face"
                        + (card.shownOpen ? "  ·  <font color='" + colors.mist + "'>other</font> password" : "")
                }
                Repeater {
                    model: card.shownOpen && card.open && card.n && !card.ask ? card.n.actions.filter(a => a.identifier !== "default") : []
                    Btn {
                        required property var modelData
                        label: modelData.text.toLowerCase()
                        tone: colors.mist
                        onClicked: card.notifications.invoke(card.entry, modelData)
                    }
                }
                Btn {
                    visible: card.shownHead.ask
                    label: "allow"
                    tone: colors.accent
                    onClicked: card.notifications.close(card.entry, "allow")
                }
                Btn {
                    visible: card.shownHead.ask || (card.shownOpen && !card.shownHead.sudo && !card.shownHead.recap)
                    label: "mute"
                    tone: colors.fog
                    onClicked: card.notifications.close(card.entry, "mute")
                }
                Text {
                    visible: card.shownWaiting > 0 && !card.shownOpen
                    color: colors.dim
                    font.family: card.monoFont
                    font.pixelSize: 11
                    text: "+" + card.shownWaiting
                }
            }

            Item {
                id: view
                anchors.left: lead.right
                anchors.leftMargin: 14
                anchors.right: tail.left
                anchors.rightMargin: card.tailGap
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                clip: true

                Row {
                    id: strip
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -6
                    x: -card.scroll
                    spacing: 48
                    Line { id: line }
                    Line { visible: card.looping }
                }
            }

            // ------------------------------------------------------------
            // Ticks along the bottom, draining toward the middle
            // ------------------------------------------------------------
            Row {
                id: ticks
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 9
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2
                // from the target width, not the animating one, so the ticks aren't
                // rebuilt every frame; never so few that a short line's time is
                // unreadable
                readonly property int mid: Math.floor((Math.max(card.target, 240) - 4) / 8)
                Repeater {
                    model: ticks.mid * 2 + 1
                    Rectangle {
                        required property int index
                        readonly property int off: Math.abs(index - ticks.mid)
                        readonly property bool lit: off / ticks.mid <= card.shownLevel
                        anchors.bottom: parent.bottom
                        width: 2
                        height: off % 15 === 0 ? 4 : 2
                        radius: 1
                        color: lit ? card.shownTone : colors.mist
                        opacity: lit ? 0.85 : 0.12
                    }
                }
            }
        }
    }

    component Btn: Text {
        id: btn
        property string label
        property color tone
        signal clicked()
        color: hov.hovered ? tone : Qt.rgba(tone.r, tone.g, tone.b, 0.6)
        font.family: card.monoFont
        font.pixelSize: 11
        font.letterSpacing: 1
        text: label
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: btn.clicked() }
    }

    // ------------------------------------------------------------
    // The line: scrolls once at rest; loops while open
    // ------------------------------------------------------------
    component Line: Row {
        spacing: 10
        Repeater {
            model: card.shownSegments
            Text {
                required property var modelData
                required property int index
                textFormat: Text.PlainText
                color: modelData[1]
                font.family: card.monoFont
                font.pixelSize: 13
                text: (index > 0 && modelData[1] !== colors.dim && card.shownSegments[index - 1][1] !== colors.dim ? "·  " : "") + modelData[0]
            }
        }
    }

    // against the width it's heading to: the scroll is measured as it starts,
    // which can be while the width is still animating
    readonly property real room: target - 2 * card.inset - lead.implicitWidth - 14 - card.tailGap - tail.implicitWidth
    // sub-pixel leftovers of the measuring aren't worth a scroll
    readonly property real overflow: line.implicitWidth - room > 1 ? line.implicitWidth - room : 0
    readonly property bool looping: shownOpen && overflow > 0
    onOverflowChanged: if (!open && notifications) notifications.scrollTime = overflow > 0 ? pause + overflow * msPerPx : 0

    // The scroll is worked out from how long the current phase has run, not
    // kept in animations: hovering on and off, or a new line, only restarts
    // the phase, so there's no animation left half-run to go wrong.
    readonly property real pause: 1200
    readonly property real msPerPx: 22
    property real phaseStart: Date.now()
    property real tick: Date.now()
    function restartPhase() { phaseStart = Date.now(); tick = phaseStart; }
    Connections {
        target: card.notifications
        // only for what's drawn; the next one's starts as it unfolds
        function onRestarted() { if (card.current()) card.restartPhase(); }
    }
    FrameAnimation {
        running: card.active && card.overflow > 0
        onTriggered: card.tick = Date.now()
    }
    readonly property real scroll: {
        if (overflow <= 0) return 0;
        const t = tick - phaseStart;
        if (looping) return (t / msPerPx) % (line.implicitWidth + strip.spacing);
        const p = Math.max(0, Math.min(1, (t - pause) / (overflow * msPerPx)));
        return overflow * (1 - Math.cos(Math.PI * p)) / 2;
    }
}
