import QtQuick

// El identificador de Wayland solo se entrega mientras el puntero sigue
// sobre una ventana válida. Cada cambio descarta la captura anterior.
Loader {
  id: preview
  required property QtObject handle
  property int hoverDelay: 400
  property int captureTimeout: 700
  property bool failed: false
  readonly property bool requested: !!handle && !failed
  readonly property var popup: item
  active: false

  onHandleChanged: {
    active = false
    failed = false
    if (handle) hover.restart()
    else hover.stop()
  }

  function fallback() {
    if (!active) return
    failed = true
    active = false
  }

  onStatusChanged: if (status === Loader.Error) fallback()

  Timer {
    id: hover
    interval: preview.hoverDelay
    onTriggered: preview.active = preview.requested
  }

  // Un compositor puede dejar la petición sin imagen y sin señal de error.
  Timer {
    interval: preview.captureTimeout
    running: preview.active && !preview.popup?.ready
    onTriggered: preview.fallback()
  }
}
