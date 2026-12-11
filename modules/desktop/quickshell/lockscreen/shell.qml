import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick

// Grabs a screenshot BEFORE locking, then locks. This matters: if we
// capture after (or concurrently with) engaging the lock, there's a race
// between "the compositor still has the real desktop available to
// screencopy" and "the lock surface has already taken over" -- and it's
// easy to lose that race with nothing to show for it. Capturing first,
// while the session is still genuinely unlocked, has no such race.

ShellRoot {
    id: root

    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp"

    // tmpfs, not ~/.cache -- this is a screenshot of your last desktop
    // state; XDG_RUNTIME_DIR is wiped on logout/reboot rather than
    // sitting around indefinitely.
    readonly property string bgPath: root.runtimeDir + "/quickshell-lock-bg.png"

    // Touched the instant we actually engage the lock, removed on unlock.
    // swayidle's before-sleep hook polls for this file so it can wait for
    // the lock to genuinely be up before letting suspend proceed -- see
    // the swayidle config notes. Without this, `loginctl lock-session`
    // returns instantly (it just fires a signal) and suspend can happen
    // before quickshell has even finished starting up, which is exactly
    // the "see the desktop for a second after resume" bug.
    readonly property string markerPath: root.runtimeDir + "/quickshell-lock-active"

    function engageLock() {
        if (lock.locked) return;
        lockContext.lockedAt = Date.now();
        markerTouch.running = true;
        lock.locked = true;
    }

    Process {
        id: markerTouch
        command: ["touch", root.markerPath]
    }

    Process {
        id: markerRemove
        command: ["rm", "-f", root.markerPath]
    }

    // swayidle calls this on resume, so the scan doesn't depend on the
    // compositor re-sending pointer enter when the outputs come back
    IpcHandler {
        target: "lock"
        function face(): void { lockContext.tryFace(false); }
    }

    LockContext {
        id: lockContext
        onUnlocked: {
            markerRemove.running = true;
            lock.locked = false;
            Qt.quit();
        }
    }

    Process {
        id: screenshotProc
        // Requires `grim` (any wlr-screencopy compositor, niri included).
        command: ["grim", "-t", "png", root.bgPath]
        running: true
        onExited: root.engageLock()
    }

    // Fallback so a missing/failed grim can't leave you unable to lock at
    // all -- just locks a beat later with a plain background instead.
    Timer {
        interval: 600
        running: true
        onTriggered: root.engageLock()
    }

    WlSessionLock {
        id: lock

        WlSessionLockSurface {
            id: surface

            LockSurface {
                anchors.fill: parent
                context: lockContext
                screen: surface.screen
                backgroundSource: "file://" + root.bgPath
            }
        }
    }
}
