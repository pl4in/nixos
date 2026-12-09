//@ pragma IconTheme Papirus-Dark
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// App launcher, kept running as a user service (see default.nix) so it opens
// instantly. Toggle it with:  quickshell ipc -c launcher call launcher toggle
ShellRoot {
    id: root

    property bool open: Quickshell.env("LAUNCHER_OPEN") === "1"

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.open = !root.open; }
        function show(): void { root.open = true; }
        function hide(): void { root.open = false; }
    }

    // Recreated on every open, so it always starts with an empty search.
    LazyLoader {
        active: root.open

        PanelWindow {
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
}
