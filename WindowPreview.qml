import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons as Commons
import qs.Ui

// Una sola imagen por visita. La superficie no toma el foco ni recibe clics.
PopupWindow {
  id: popup
  required property Item target
  required property QtObject handle
  required property string position
  required property string title
  signal unavailable()

  readonly property int padding: Commons.Style.space(8)
  readonly property int gap: Commons.Style.space(6)
  readonly property int maxWidth: Math.round(Math.min(Commons.Style.space(300), target.Screen.width * 0.7))
  readonly property int maxHeight: Math.round(Math.min(Commons.Style.space(190), target.Screen.height * 0.45))
  readonly property real fit: Math.min(maxWidth / Math.max(1, frame.sourceSize.width),
    maxHeight / Math.max(1, frame.sourceSize.height), 1)
  readonly property var tooltipColors: Commons.Color.tooltip
  readonly property var captionFont: Commons.Style.font
  readonly property var edge: position === "bottom" ? Edges.Top
    : position === "left" ? Edges.Right : position === "right" ? Edges.Left : Edges.Bottom

  // La primera captura necesita que Quickshell inicialice la superficie.
  // Esperar hasContent para mapearla impediría que llegue esa primera imagen.
  visible: !!handle
  readonly property bool ready: frame.hasContent && frame.sourceSize.width > 0 && frame.sourceSize.height > 0
  implicitWidth: Math.max(frame.width, Math.min(maxWidth, Commons.Style.space(140))) + padding * 2
  implicitHeight: frame.height + caption.implicitHeight + padding * 2 + gap
  color: "transparent"
  mask: Region {}

  anchor {
    item: popup.target
    edges: popup.edge
    gravity: popup.edge
    // El descriptor de Quickshell publica un enum para un campo de flags.
    // qmllint disable incompatible-type
    adjustment: PopupAdjustment.Slide
    // qmllint enable incompatible-type
    // Los márgenes negativos expanden el rectángulo de anclaje.
    margins { top: -popup.gap; bottom: -popup.gap; left: -popup.gap; right: -popup.gap }
  }

  BorderSurface {
    anchors.fill: parent
    color: popup.tooltipColors.background
    borderSpec: Commons.Border.surfaceSpec("tooltip", "border", popup.tooltipColors.border, 1)
    radius: Commons.Style.cornerRadius
    opacity: popup.ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(120); easing.type: Easing.OutCubic } }

    ScreencopyView {
      id: frame
      anchors.horizontalCenter: parent.horizontalCenter
      y: popup.padding
      width: Math.max(1, Math.round(sourceSize.width * popup.fit))
      height: Math.max(1, Math.round(sourceSize.height * popup.fit))
      constraintSize: Qt.size(popup.maxWidth, popup.maxHeight)
      live: false
      paintCursor: false
      captureSource: popup.handle
      onStopped: popup.unavailable()
    }

    Text {
      id: caption
      anchors.horizontalCenter: parent.horizontalCenter
      y: frame.y + frame.height + popup.gap
      width: parent.width - popup.padding * 2
      text: popup.title
      textFormat: Text.PlainText
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideMiddle
      maximumLineCount: 1
      color: popup.tooltipColors.text
      font.family: popup.captionFont.family
      font.pixelSize: popup.captionFont.body
    }
  }
}
