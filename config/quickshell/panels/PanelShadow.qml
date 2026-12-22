import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../components"

PanelWindow {
    id: shadowWindow
    required property var overlay

    screen: overlay.shellScreen
    visible: overlay.visible
    anchors.top: overlay.anchorTop
    anchors.bottom: overlay.anchorBottom
    anchors.left: overlay.anchorLeft
    anchors.right: overlay.anchorRight
    margins.top: overlay.margins.top
    margins.bottom: overlay.margins.bottom
    margins.left: overlay.margins.left
    margins.right: overlay.margins.right
    implicitWidth: overlay.implicitWidth
    implicitHeight: overlay.implicitHeight
    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore
    mask: Region { width: 0; height: 0 }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprism-shadow"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    SurfaceShadow {
        x: overlay.surfaceItem.x
        y: overlay.surfaceItem.y
        width: overlay.morphWidthRounded
        height: overlay.morphHeightRounded
        opacity: overlay.localMode === "compact" ? 0 : 1

        Behavior on opacity {
            NumberAnimation { duration: Design.surfaceShadowTransition; easing.type: Design.easingMorph }
        }
    }
}
