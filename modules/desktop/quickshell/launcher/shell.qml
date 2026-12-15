//@ pragma IconTheme Papirus-Dark
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// App launcher, kept running as a user service (see default.nix) so it opens
// instantly. Mod+D touches $XDG_RUNTIME_DIR/quickshell-launcher-toggle, which
// costs ~5ms against ~65ms for starting a `quickshell ipc` client; IPC still
// works:  quickshell ipc -c launcher call launcher toggle
ShellRoot {
    id: root

    property bool open: Quickshell.env("LAUNCHER_OPEN") === "1"

    function toggle() {
        if (!root.open) launcher.reset();
        root.open = !root.open;
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle(); }
        function show(): void { if (!root.open) root.toggle(); }
        function hide(): void { root.open = false; }
    }

    // created by the service before quickshell starts (default.nix)
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-launcher-toggle"
        watchChanges: true
        printErrors: false
        onFileChanged: root.toggle()
    }

    // Kept instantiated and only hidden: recreating it on every open cost
    // ~30ms before the first frame.
    PanelWindow {
        visible: root.open

        // No anchors: the compositor centres the surface. The surface is
        // exactly the card, so niri's blur and shadow follow its shape
        // (layer-rule on namespace "launcher" in niri.nix).
        WlrLayershell.namespace: "launcher"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        implicitWidth: launcher.implicitWidth
        implicitHeight: launcher.implicitHeight

        Launcher {
            id: launcher
            onClosed: root.open = false
        }
    }
}
