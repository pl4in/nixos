import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

Scope {
    id: root

    signal unlocked()

    // Shared UI state -- read/written by every LockSurface instance.
    property string currentText: ""
    property bool unlockInProgress: false
    property bool showFailure: false
    property int failedAttempts: 0

    // Simple brute-force throttle: after 5 wrong attempts, force a short
    // cooldown before another attempt is allowed. This is a UX nicety only
    // -- PAM itself (via pam_faillock/pam_tally2 if you configure it) is
    // what actually enforces this at the system level.
    property bool lockedOut: false
    property int lockoutSeconds: 0

    Timer {
        id: lockoutTimer
        interval: 1000
        repeat: true
        running: root.lockedOut
        onTriggered: {
            root.lockoutSeconds -= 1;
            if (root.lockoutSeconds <= 0) {
                root.lockedOut = false;
            }
        }
    }

    onCurrentTextChanged: root.showFailure = false

    readonly property bool faceInProgress: face.active

    // Wall-clock times (Date.now()): QML timers stop during suspend.
    // Set by shell.qml when the lock engages.
    property real lockedAt: Date.now()
    property real faceStartedAt: 0
    property real faceRetryAt: 0

    // passive: the pointer entering the lock surface, which also happens when
    // it's drawn under the pointer; ignored at first, or locking by hand
    // would match you before you walk away.
    // After a miss, wait before lighting the camera again, or typing the
    // password would keep restarting scans.
    function tryFace(passive) {
        const now = Date.now();
        if (face.active || root.unlockInProgress || now < root.faceRetryAt) return;
        if (passive && now - root.lockedAt < 3000) return;

        // howdy aborts with the lid closed, which would count as a miss;
        // just after resume the lid can still read closed, so wait it out
        if (root.lidClosed()) {
            console.log("face: lid reads closed, waiting for it to open");
            lidWait.ticks = 0;
            lidWait.start();
            return;
        }

        root.faceStartedAt = now;
        face.start();
    }

    function lidClosed() {
        lidState.reload();
        return lidState.text().includes("closed");
    }

    Timer {
        id: lidWait
        property int ticks: 0
        interval: 250
        repeat: true
        onTriggered: {
            ticks += 1;
            if (!root.lidClosed()) {
                stop();
                root.tryFace(false);
            } else if (ticks >= 12) {
                stop();
            }
        }
    }

    FileView {
        id: lidState
        path: "/proc/acpi/button/lid/LID/state"
        blockLoading: true
        printErrors: false
    }

    // Separate from the password context so both run at once: typing the
    // password never waits on the camera, and a face match doesn't wait
    // for Enter.
    PamContext {
        id: face
        configDirectory: "pam"
        config: "face.conf"

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.unlocked();
            } else if (Date.now() - root.faceStartedAt > 10000) {
                // far past howdy's 4s timeout: a suspend froze it mid-scan,
                // and it timed out on waking without having looked
                Qt.callLater(root.tryFace, false);
            } else {
                root.faceRetryAt = Date.now() + 10000;
            }
        }
    }

    function tryUnlock() {
        if (root.currentText === "" || root.unlockInProgress || root.lockedOut) return;

        root.unlockInProgress = true;
        pam.start();
    }

    PamContext {
        id: pam

        // Use a dedicated PAM service file (see pam/password.conf) instead
        // of the system default. This avoids accidentally depending on
        // pam rules meant for login/sudo that don't fit a lock-screen flow
        // (e.g. rules that prompt for things this UI doesn't handle).
        configDirectory: "pam"
        config: "password.conf"

        onPamMessage: {
            // pam_unix's only prompt is the password request; respond with
            // whatever's currently typed.
            if (this.responseRequired) {
                this.respond(root.currentText);
            }
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.unlocked();
            } else {
                root.currentText = "";
                root.showFailure = true;
                root.failedAttempts += 1;

                if (root.failedAttempts >= 5) {
                    root.failedAttempts = 0;
                    root.lockedOut = true;
                    root.lockoutSeconds = 15;
                }
            }

            root.unlockInProgress = false;
        }
    }
}
