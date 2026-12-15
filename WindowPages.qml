import QtQuick

// La página manual dura hasta el próximo cambio de foco en este monitor.
// Una ventana enfocada en otra pantalla no interrumpe la navegación local.
QtObject {
  required property int workspaceId
  required property var windows
  required property var focusedWindow
  required property int availableLength
  required property int slotSize
  required property int maxSlots

  readonly property int minimumSlots: 3
  readonly property int capacity: Math.max(minimumSlots,
    Math.min(maxSlots, Math.floor(availableLength / Math.max(1, slotSize))))
  readonly property bool paged: windows.length > capacity
  readonly property int pageSize: paged ? capacity - 1 : capacity
  readonly property int pageCount: Math.max(1, Math.ceil(windows.length / pageSize))
  readonly property int focusedIndex: paged && focusedWindow ? windows.indexOf(focusedWindow) : -1
  property int requestedPage: 0
  readonly property int page: Math.min(requestedPage, pageCount - 1)
  readonly property var visibleWindows: paged ? windows.slice(page * pageSize, (page + 1) * pageSize) : windows

  function showFocus() {
    wheelDelta = 0
    requestedPage = Math.max(0, Math.floor(focusedIndex / pageSize))
  }

  // Al crear la barra, Qt puede resolver pageSize mientras evalúa
  // visibleWindows. Cambiar la página dentro de esa lectura genera un ciclo.
  onWorkspaceIdChanged: {
    wheelDelta = 0
    Qt.callLater(showFocus)
  }
  onFocusedIndexChanged: if (focusedIndex >= 0) Qt.callLater(showFocus)
  onPageSizeChanged: Qt.callLater(showFocus)
  onPageCountChanged: if (requestedPage >= pageCount) Qt.callLater(clampPage)

  function clampPage() {
    requestedPage = page
  }

  function turn(step) {
    wheelDelta = 0
    if (paged) requestedPage = (page + step + pageCount) % pageCount
  }

  // Una muesca de rueda son 120 unidades. El touchpad entrega fracciones.
  readonly property int wheelStep: 120
  property int wheelDelta: 0
  function wheel(delta) {
    if (!paged || !delta) return
    if (wheelDelta * delta < 0) wheelDelta = 0
    wheelDelta += delta
    if (Math.abs(wheelDelta) < wheelStep) return
    turn(wheelDelta < 0 ? 1 : -1)
  }
}
