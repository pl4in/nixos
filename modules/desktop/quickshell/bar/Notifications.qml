import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick

// The notification daemon. It lives in the bar, which shows one
// notification at a time in place of its clock (Readout.qml). Every app is
// unknown until you decide: its first notification waits behind a question
// to allow or mute it, and the answer is kept in a state file, so it never
// asks again. The sudo request isn't a notification: it comes from a
// root-owned file no app can write.
//
// While you're away (fullscreen, or idle) and for low urgency, notifications
// skip the line and gather as missed, one entry per app, counted in place of
// the date; coming back shows a one-line recap of them. Bursts from one app
// fold into a single entry that shows the latest.
Scope {
    id: root

    // ------------------------------------------------------------
    // Decisions: app key -> "allow" | "mute"; editable by hand or over IPC:
    //   quickshell ipc -c bar call apps allow|mute|forget <app>
    // ------------------------------------------------------------
    property var apps: ({})

    FileView {
        id: stateFile
        // created by the service before quickshell starts (default.nix)
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
            + "/quickshell-notifications.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.apps = JSON.parse(this.text()) ?? {}; } catch (e) { root.apps = {}; }
        }
    }

    // a decision made over IPC or in the file applies to what's queued too
    onAppsChanged: {
        for (const e of root.entries) {
            const verdict = root.apps[e.key];
            if (verdict === "mute" || (verdict === "allow" && e.kind === "ask")) root.close(e, verdict);
        }
        for (const e of root.missed.filter(e => root.apps[e.key] === "mute")) {
            root.missed = root.missed.filter(x => x !== e);
            root.settle(e, "mute");
        }
    }

    function decide(key, verdict) {
        if (root.apps[key] === (verdict ?? undefined)) return;
        const a = Object.assign({}, root.apps);
        if (verdict) a[key] = verdict;
        else delete a[key];
        root.apps = a;
        stateFile.setText(JSON.stringify(a, null, 2) + "\n");
    }

    IpcHandler {
        target: "apps"
        function allow(app: string): void { root.decide(app.toLowerCase(), "allow"); }
        function mute(app: string): void { root.decide(app.toLowerCase(), "mute"); }
        function forget(app: string): void { root.decide(app.toLowerCase(), null); }
        function list(): string {
            return Object.keys(root.apps).sort().map(k => root.apps[k] + "\t" + k).join("\n");
        }
    }

    // ------------------------------------------------------------
    // The queue, oldest first; the front one is on show
    // ------------------------------------------------------------
    component Entry: QtObject {
        property string kind: "note"    // note | ask
        property var n: null            // the Notification; for an ask, the one waiting
        property var ns: []             // every one folded in, latest last
        readonly property int count: ns.length
        property string key
        property string name
        property string icon
        property real at: Date.now()
    }
    Component { id: entryComponent; Entry {} }

    readonly property int maxQueue: 8
    property var entries: []
    readonly property var front: root.entries[0] ?? null

    // screen name -> whether a fullscreen window covers it (set by the bars)
    property var covered: ({})
    readonly property bool fullscreen: Object.values(root.covered).some(c => c)
    function setCovered(screen, value) {
        if (!!root.covered[screen] === value) return;
        const c = Object.assign({}, root.covered);
        c[screen] = value;
        root.covered = c;
    }

    // no input for a minute; a video that holds off idle counts as watched
    IdleMonitor { id: idleMonitor; timeout: 60 }
    readonly property bool idle: idleMonitor.isIdle
    readonly property bool away: root.fullscreen || root.idle

    // what's on show can't be seen behind a fullscreen window
    onFullscreenChanged: if (root.fullscreen) {
        for (const e of root.entries.filter(e => e.kind === "note" && !root.isCritical(e))) {
            root.entries = root.entries.filter(x => x !== e);
            root.miss(e);
        }
    }
    onAwayChanged: if (!root.away && root.missedFresh) { root.missedFresh = false; root.recapPending = true; }

    function isCritical(e) { return e?.kind === "note" && e.n.urgency === NotificationUrgency.Critical; }

    // On show: the front of the queue, or over a fullscreen window only the
    // first critical one; the rest wait, their time not running, until the
    // fullscreen ends
    readonly property var current: root.fullscreen ? (root.entries.find(e => root.isCritical(e)) ?? null) : root.front

    // behind what's on show; while sudo has the line, that's all of them
    readonly property int waiting: Math.max(0, root.entries.length - (root.sudo === null && root.current ? 1 : 0))

    // desktop-entry is the steadier name, when the app sends one
    function keyOf(n) { return (n.desktopEntry || n.appName || "unknown").toLowerCase(); }

    function iconOf(n) {
        // some senders put their icon in the picture instead (notify-send -i)
        if (!n.appIcon && n.image.startsWith("image://icon/")) return n.image;
        const i = n.appIcon;
        if (i.startsWith("/")) return "file://" + i;
        if (i.includes("://")) return i;
        const named = i ? Quickshell.iconPath(i, true) : "";
        if (named) return named;
        // none at all rather than a stand-in: the readout closes up the space
        const de = n.desktopEntry ? DesktopEntries.byId(n.desktopEntry) : null;
        return de?.icon ? Quickshell.iconPath(de.icon, true) : "";
    }

    function make(kind, n) {
        return entryComponent.createObject(root, {
            kind, n, ns: [n], key: root.keyOf(n), name: n.appName || n.desktopEntry || "unknown", icon: root.iconOf(n),
        });
    }

    function push(e) {
        const list = [...root.entries, e];
        // past the cap the oldest waiting give way; the one on show stays
        const over = [];
        while (list.length > root.maxQueue) over.push(list.splice(1, 1)[0]);
        root.entries = list;
        for (const old of over) root.settle(old, "expire");
    }

    // where an allowed notification goes: folded into its app's entry if one
    // waits, else the queue; when away or low urgency, the missed
    function route(n) {
        const crit = n.urgency === NotificationUrgency.Critical;
        if (n.urgency === NotificationUrgency.Low || (root.away && !crit)) return root.miss(root.make("note", n));
        const same = root.entries.find(e => e.kind === "note" && e.key === root.keyOf(n) && root.isCritical(e) === crit);
        if (same) root.fold(same, same.ns.concat([n]));
        else root.push(root.make("note", n));
    }

    function fold(e, ns) {
        const latest = ns[ns.length - 1];
        if (latest !== e.n) e.at = Date.now();
        e.ns = ns;
        e.n = latest;
        e.icon = root.iconOf(latest);
        // the latest gets the full time
        if (e === root.current) root.restart();
    }

    // ------------------------------------------------------------
    // Missed: one entry per app, oldest first
    // ------------------------------------------------------------
    property var missed: []
    readonly property int missedCount: root.missed.reduce((s, e) => s + e.count, 0)
    // something came in while away, to recap on coming back
    property bool missedFresh: false
    property bool recapPending: false
    // the recap takes the line once nothing else is on show
    readonly property bool recap: root.recapPending && root.missed.length > 0 && !root.current && !root.away

    function miss(e) {
        const same = root.missed.find(x => x.key === e.key);
        if (same) {
            root.fold(same, same.ns.concat(e.ns));
            e.destroy(1000);
        } else {
            root.missed = [...root.missed, e];
        }
        if (root.away) root.missedFresh = true;
    }

    // back into the queue, to go through one app at a time
    function replay() {
        const list = root.missed;
        root.missed = [];
        root.recapPending = false;
        for (const e of list) {
            const same = root.entries.find(x => x.kind === "note" && x.key === e.key && !root.isCritical(x));
            if (same) { root.fold(same, same.ns.concat(e.ns)); e.destroy(1000); }
            else root.push(e);
        }
    }

    function clearMissed() {
        const list = root.missed;
        root.missed = [];
        root.recapPending = false;
        for (const e of list) root.settle(e, "dismiss");
    }

    IpcHandler {
        target: "missed"
        function replay(): void { root.replay(); }
        function clear(): void { root.clearMissed(); }
        function count(): int { return root.missedCount; }
    }

    function end(n, how) {
        try { how === "dismiss" ? n.dismiss() : n.expire(); } catch (err) {}
    }

    // how: "expire" (ran out), "dismiss" (you closed it), "allow" or "mute"
    function close(e, how) {
        if (!e || !root.entries.includes(e)) return;
        root.entries = root.entries.filter(x => x !== e);
        root.settle(e, how);
    }

    function settle(e, how) {
        if (how === "mute") root.decide(e.key, "mute");
        if (e.kind === "note") {
            for (const n of e.ns) root.end(n, how === "mute" ? "dismiss" : how);
        } else {
            const held = root.held[e.key];
            delete root.held[e.key];
            if (how === "allow") root.decide(e.key, "allow");
            if (how === "allow" && held) root.route(held);
            else if (held) root.end(held, "expire");
        }
        e.destroy(1000);
    }

    function invoke(e, action) {
        if (!e || e.kind !== "note") return;
        const n = e.n;
        action = action ?? n.actions.find(a => a.identifier === "default");
        if (action) action.invoke();
        // the action can't raise the app's window without an activation
        // token, so focus it here; niri's app-id is the desktop entry
        if (n.desktopEntry) focuser.find(n.desktopEntry);
        if (root.missed.includes(e)) {
            root.missed = root.missed.filter(x => x !== e);
            root.settle(e, "dismiss");
        } else {
            root.close(e, "dismiss");
        }
    }

    // Mod+N: to the app of what's on show, else of the latest missed
    function go() {
        if (root.sudo) return;
        const latest = root.missed.reduce((a, e) => !a || e.at > a.at ? e : a, null);
        root.invoke(root.current?.kind === "note" ? root.current : latest);
    }

    // Mod+Shift+N: away with what's on show, else everything missed
    function hush() {
        if (root.sudo) return;
        if (root.current) root.close(root.current, "dismiss");
        else root.clearMissed();
    }

    IpcHandler {
        target: "notifications"
        function go(): void { root.go(); }
        function hush(): void { root.hush(); }
    }

    // per app, the latest notification waiting behind its question
    property var held: ({})

    function receive(n) {
        const key = root.keyOf(n);
        const verdict = root.apps[key];
        // left untracked, it's dropped as soon as this returns
        if (verdict === "mute") return;
        n.tracked = true;
        n.closed.connect(() => root.gone(n));

        if (verdict === "allow") return root.route(n);

        const before = root.held[key];
        root.held[key] = n;
        if (before) root.end(before, "expire");
        else root.push(root.make("ask", n));
    }

    // closed by the app, or after we ended it
    function gone(n) {
        const drop = list => list.filter(e => {
            if (e.kind !== "note" || !e.ns.includes(n)) return true;
            const ns = e.ns.filter(x => x !== n);
            if (ns.length === 0) { e.destroy(1000); return false; }
            // an older one going leaves what's on show alone
            if (e.n === n) root.fold(e, ns); else e.ns = ns;
            return true;
        });
        const left = drop(root.entries);
        if (left.length !== root.entries.length) root.entries = left;
        const stillMissed = drop(root.missed);
        if (stillMissed.length !== root.missed.length) root.missed = stillMissed;
        for (const k in root.held) if (root.held[k] === n) delete root.held[k];
    }

    // a notification replaced in place is updated, not announced again, so
    // its new text gets the full time from here
    Connections {
        target: root.current?.kind === "note" ? root.current.n : null
        function onSummaryChanged() { root.restart(); }
        function onBodyChanged() { root.restart(); }
    }

    NotificationServer {
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            // replaced in place (replaces_id): its time starts over
            const queued = root.entries.find(e => e.kind === "note" && e.ns.includes(n));
            const missed = root.missed.some(e => e.ns.includes(n));
            if (!queued && !missed) root.receive(n);
            else if (queued === root.current && queued.n === n) root.restart();
        }
    }

    Process {
        id: focuser
        property string appId
        function find(id) { appId = id.toLowerCase(); running = true; }
        command: ["@niri@", "msg", "-j", "windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const w = JSON.parse(this.text).find(w => (w.app_id ?? "").toLowerCase() === focuser.appId);
                    if (w) { focus.command = ["@niri@", "msg", "action", "focus-window", "--id", String(w.id)]; focus.running = true; }
                } catch (e) {}
            }
        }
    }
    Process { id: focus }

    // ------------------------------------------------------------
    // Time on show. One clock for every screen's readout; it holds while
    // one is hovered, sudo has the line, or you're idle.
    // ------------------------------------------------------------
    property int hovers: 0
    // set by the readouts: how long the line takes to scroll through once
    property real scrollTime: 0
    readonly property bool holding: root.hovers > 0 || root.sudo !== null || root.idle

    // ms; 0 stays until dismissed. Apps that leave it to the server get 5s,
    // critical ones stay, as the spec asks; never shorter than the scroll
    readonly property real timeout: {
        const e = root.current;
        if (!e) return root.recap ? 5000 : 0;
        if (e.kind === "ask") return 15000;
        const t = e.n.expireTimeout;
        const base = t > 0 ? t : (t === 0 || e.n.urgency === NotificationUrgency.Critical ? 0 : 5000);
        return base > 0 ? Math.max(base, root.scrollTime + 1500) : 0;
    }
    property real elapsed: 0
    readonly property real remaining: root.timeout > 0 ? Math.max(0, 1 - root.elapsed / root.timeout) : 1

    signal restarted()
    function restart() { root.elapsed = 0; root.restarted(); }
    onCurrentChanged: root.restart()
    onRecapChanged: root.restart()

    Timer {
        interval: 50
        repeat: true
        running: root.timeout > 0 && !root.holding
        onTriggered: {
            root.elapsed += interval;
            if (root.elapsed < root.timeout) return;
            if (root.current) root.close(root.current, "expire");
            else root.recapPending = false;
        }
    }

    // ------------------------------------------------------------
    // sudo waiting on the Copilot key, from howdy's intent helper
    // ------------------------------------------------------------
    property var sudo: null

    FileView {
        // written only by root (modules/system/howdy); empty when nothing waits
        path: "/run/howdy-intent.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try { root.sudo = JSON.parse(this.text()); } catch (e) { root.sudo = null; }
        }
        onLoadFailed: root.sudo = null
    }

    // a helper killed outright leaves its request behind
    Timer {
        interval: 500
        repeat: true
        running: root.sudo !== null
        onTriggered: if (Date.now() > root.sudo.deadline + 1000) root.sudo = null
    }
}
