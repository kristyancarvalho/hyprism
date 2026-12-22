import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: window
    required property var shellScreen
    required property var controller
    required property var theme
    readonly property bool fullscreenActive: HyprlandService.monitorHasFullscreen(shellScreen)
    readonly property string edge: controller.barEdge
    readonly property bool vertical: controller.barVertical
    readonly property int thickness: Design.barThickness(controller.config.shell)
    readonly property int edgeMargin: Design.barMargin(controller.config.shell)
    screen: shellScreen
    visible: shellScreen !== null && controller.barVisible && !fullscreenActive
    anchors.top: edge === "top"
    anchors.bottom: edge === "bottom"
    anchors.left: edge === "left"
    anchors.right: edge === "right"
    margins.top: edge === "top" ? edgeMargin : 0
    margins.bottom: edge === "bottom" ? edgeMargin : 0
    margins.left: edge === "left" ? edgeMargin : 0
    margins.right: edge === "right" ? edgeMargin : 0
    implicitWidth: vertical ? thickness : 1
    implicitHeight: vertical ? 1 : thickness
    color: "transparent"
    surfaceFormat.opaque: false
    exclusiveZone: !controller.barVisible || fullscreenActive ? 0 : thickness + Design.compactGap(controller.config.shell)
    mask: Region { width: 0; height: 0 }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
}
