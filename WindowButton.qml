pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui
import "WindowData.js" as WindowData

// WidgetButton aporta el registro de clics, el estado de pulsación y el
// contrato tooltipHovered que la barra comprueba antes de mostrar el título.
WidgetButton {
  id: button
  required property var toplevel
  required property string appId
  required property int iconSize
  required property bool highlighted
  required property string untitled
  property bool minimized: false
  property string restoreLabel: "%1"
  property bool previewsEnabled: false
  property bool dismissed: false
  readonly property bool canShow: tooltipHovered && !!bar && !dismissed
    && !bar.sessionLocked && !bar.barHidden && !bar.activePopout && !bar.traySectionDragActive
  readonly property string windowTitle: WindowData.titleFor(toplevel, untitled)
  readonly property string title: minimized ? restoreLabel.arg(windowTitle) : windowTitle

  hasVisualContent: true
  labelVisible: false
  interactive: enabled && !!toplevel
  pressFeedbackButtons: Qt.LeftButton
  Accessible.role: Accessible.Button
  Accessible.name: title
  Accessible.focused: highlighted
  Accessible.ignored: !interactive
  Accessible.onPressAction: if (interactive) triggerPress(Qt.LeftButton)

  TextMetrics {
    id: metrics
    text: button.canShow && !preview.requested ? button.title : ""
    font.family: button.fontFamily
    font.pixelSize: button.fontSize
    elide: Qt.ElideMiddle
    elideWidth: Math.min(Commons.Style.space(520), button.Screen.width * 0.8)
  }
  tooltipText: metrics.elidedText
  onTooltipTextChanged: {
    if (!bar || !tooltipHovered) return
    if (tooltipText) bar.showTooltip(button, tooltipText)
    else bar.hideTooltip(button)
  }
  onTooltipHoveredChanged: if (!tooltipHovered) dismissed = false
  onPressed: if (tooltipHovered) dismissed = true
  onHeldButtonsChanged: if (tooltipHovered && heldButtons !== Qt.NoButton) dismissed = true

  PreviewLoader {
    id: preview
    handle: button.canShow && !button.minimized && button.previewsEnabled ? button.toplevel?.wayland ?? null : null
    sourceComponent: WindowPreview {
      target: button
      handle: preview.handle
      position: button.bar?.position ?? "top"
      title: button.title
      onUnavailable: preview.fallback()
    }
  }

  Component.onDestruction: if (bar) bar.hideTooltip(button)

  // Solo una entrada de escritorio instalada puede aportar una ruta local.
  // El identificador de la ventana se usa exclusivamente como nombre de tema.
  function iconFor(identifier) {
    const entry = identifier ? DesktopEntries.heuristicLookup(identifier) : null
    const name = String(entry?.icon || "")
    if (name.startsWith("/")) return Commons.Util.fileUrl(name)
    const themed = name ? Quickshell.iconPath(name, true) : ""
    return themed || (identifier ? Quickshell.iconPath(identifier, true) : "")
  }

  WindowHighlight {
    highlighted: button.highlighted
    anchors.centerIn: parent
    width: Math.max(0, Math.min(button.width, button.height) - Commons.Style.space(2))
    height: width
  }

  Image {
    id: image
    anchors.centerIn: parent
    width: button.iconSize
    height: width
    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    source: button.iconFor(button.appId)
    fillMode: Image.PreserveAspectFit
    smooth: true
    opacity: button.highlighted || button.tooltipHovered ? 1 : (button.minimized ? 0.42 : 0.6)
    scale: button.pressScale
    Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(120); easing.type: Easing.OutCubic } }
  }

  // Con varios íconos ausentes, dos letras permiten distinguir aplicaciones.
  Text {
    anchors.centerIn: parent
    textFormat: Text.PlainText
    visible: image.status === Image.Error || image.status === Image.Null
    text: visible ? WindowData.initials(button.appId) : ""
    font.family: button.fontFamily
    font.pixelSize: Math.round(button.iconSize * 0.75)
    font.bold: true
    color: button.foreground
    opacity: image.opacity
    scale: image.scale
  }

  // La misma señal amarilla de la barra de título. El signo menos también
  // distingue la minimizada cuando no se percibe el cambio de color.
  Rectangle {
    id: minimizeMark
    readonly property int diameter: Math.max(9, Math.round(button.iconSize * 0.54))
    x: Math.min(button.width - width, image.x + image.width - width * 0.7)
    y: Math.min(button.height - height, image.y + image.height - height * 0.7)
    width: diameter
    height: diameter
    radius: width / 2
    color: "#febc2e"
    border.color: "#80000000"
    opacity: button.minimized ? 1 : 0
    scale: button.pressScale
    Behavior on opacity { NumberAnimation { duration: Commons.Style.duration(120); easing.type: Easing.OutCubic } }
    Rectangle {
      anchors.centerIn: parent
      width: Math.round(parent.width * 0.55)
      height: 2
      radius: height / 2
      color: "#432b00"
    }
  }
}
