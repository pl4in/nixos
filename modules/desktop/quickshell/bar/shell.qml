//@ pragma IconTheme Papirus-Dark
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects

// The bar, kept running as a user service (see default.nix). It is also
// the notification daemon, showing them in place of its clock.
ShellRoot {
    Notifications { id: daemon }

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
                screenWidth: modelData.width
                screenHeight: modelData.height
                notifications: daemon
            }
        }
    }

    // Over a fullscreen window the bar is hidden, so what must still be seen
    // (sudo, critical) shows bare at the top edge. On this 16:10 screen a
    // 16:9 video leaves a 60px black band there, which it's centred in; the
    // halo keeps it readable over video that fills the screen.
    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            visible: !!daemon.covered[modelData.name] && (stripReadout.active || stripReadout.reveal > 0)
            WlrLayershell.namespace: "notification-strip"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true }
            color: "transparent"
            // fixed: a surface resized every frame shakes, as the compositor
            // applies each size a frame late
            implicitWidth: 900
            implicitHeight: 60
            mask: Region { item: stripReadout }

            Readout {
                id: stripReadout
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - height) / 2
                height: 42
                notifications: daemon
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: "#11111b"  // crust
                    shadowBlur: 0.7
                    shadowOpacity: 1.0
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                    blurMax: 24
                }
            }
        }
    }
}
