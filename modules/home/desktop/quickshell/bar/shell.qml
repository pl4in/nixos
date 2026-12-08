import Quickshell
import Quickshell.Wayland
import QtQuick

// The bar, kept running as a user service (see default.nix).
ShellRoot {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            // a floating frosted panel on the same 12px grid as the windows;
            // niri blurs the wallpaper behind it (layer-rule "bar", niri.nix)
            WlrLayershell.namespace: "bar"
            WlrLayershell.layer: WlrLayer.Top
            anchors { top: true; left: true; right: true }
            margins { top: 12; left: 12; right: 12 }
            implicitHeight: 42
            color: "transparent"

            Bar {
                anchors.fill: parent
                screenName: modelData.name
            }
        }
    }
}
