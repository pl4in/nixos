import QtQuick
import Quickshell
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
