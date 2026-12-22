import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../components"

PanelWindow {
    id: shadowWindow
    required property var shellScreen
    required property var controller
    readonly property bool fullscreenActive: HyprlandService.monitorHasFullscreen(shellScreen)
    readonly property string localMode: controller.targetScreenName === shellScreen.name ? controller.mode : "compact"
    readonly property string edge: controller.barEdge
    readonly property string align: controller.barAlign
    readonly property bool vertical: controller.barVertical
    readonly property int thickness: Design.barThickness(controller.config.shell)
    readonly property int edgeMargin: Design.barMargin(controller.config.shell)
    readonly property int shadowInset: Math.min(Design.surfaceShadowExtent, edgeMargin)
    readonly property int screenLength: vertical ? shellScreen.height : shellScreen.width
    readonly property int barLength: Design.barLength(controller.config.shell, screenLength)
    readonly property real alongPosition: align === "start" ? edgeMargin : align === "end" ? screenLength - barLength - edgeMargin : (screenLength - barLength) / 2
    property real shadowOpacity: controller.barVisible && !fullscreenActive && !controller.barFill && localMode === "compact" ? 1 : 0

    screen: shellScreen
    visible: shellScreen !== null
    anchors.top: vertical || edge === "top"
    anchors.bottom: vertical || edge === "bottom"
    anchors.left: !vertical || edge === "left"
    anchors.right: !vertical || edge === "right"
    margins.top: edge === "top" ? edgeMargin - shadowInset : 0
    margins.bottom: edge === "bottom" ? edgeMargin - shadowInset : 0
    margins.left: edge === "left" ? edgeMargin - shadowInset : 0
    margins.right: edge === "right" ? edgeMargin - shadowInset : 0
    implicitWidth: thickness + Design.surfaceShadowExtent * 2
    implicitHeight: thickness + Design.surfaceShadowExtent * 2
    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore
    mask: Region { width: 0; height: 0 }
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "hyprism-shadow"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Behavior on shadowOpacity {
        NumberAnimation { duration: Design.surfaceShadowTransition; easing.type: Design.easingMorph }
    }

    SurfaceShadow {
        x: shadowWindow.vertical ? (shadowWindow.edge === "left" ? shadowWindow.shadowInset : shadowWindow.width - shadowWindow.shadowInset - width) : shadowWindow.alongPosition
        y: shadowWindow.vertical ? shadowWindow.alongPosition : (shadowWindow.edge === "top" ? shadowWindow.shadowInset : shadowWindow.height - shadowWindow.shadowInset - height)
        width: shadowWindow.vertical ? shadowWindow.thickness : shadowWindow.barLength
        height: shadowWindow.vertical ? shadowWindow.barLength : shadowWindow.thickness
        opacity: shadowWindow.shadowOpacity
    }
}
