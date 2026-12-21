pragma ComponentBehavior: Bound
import QtQuick

// Solo la fila actual conserva referencias a Hyprland. La que sale contiene
// nombres de íconos, incluso si se cierra una ventana durante el movimiento.
Item {
  id: strip
  required property int workspaceId
  required property var entries
  required property bool vertical
  required property int slotSize
  required property int barSize
  required property int duration
  required property Component windowDelegate

  property int displayedWorkspace: -1
  property int previousWorkspace: -1
  property var outgoing: []
  property int direction: 1
  property real progress: 1
  property real initialBlend: 0
  readonly property real blend: initialBlend + (1 - initialBlend) * progress
  readonly property int count: live.count
  property real shownSlots: 0
  readonly property int extent: Math.ceil(slotSize * shownSlots)
  implicitWidth: vertical ? barSize : extent
  implicitHeight: vertical ? extent : barSize
  clip: true

  ListModel { id: live }

  // Un Repeater sobre un array reconstruye todos los botones al cambiar una
  // ventana. Con claves estables, incluso un cambio de orden conserva el hover.
  function reconcile(items) {
    for (let i = 0; i < items.length; ++i) {
      const entry = items[i]
      let found = i
      while (found < live.count && live.get(found).key !== entry.key) ++found
      if (found === live.count) {
        live.insert(i, entry)
      } else {
        if (found !== i) live.move(found, i, 1)
        live.set(i, entry)
      }
    }
    if (live.count > items.length) live.remove(items.length, live.count - items.length)
  }

  function settle() {
    slide.stop()
    resize.stop()
    progress = 1
    outgoing = []
    shownSlots = live.count
  }

  // Hyprland puede anunciar el monitor y sus ventanas en distinto orden.
  // Agrupamos el lote de eventos y retomamos el ancho que se está viendo.
  function sync() {
    if (workspaceId <= 0) {
      live.clear()
      displayedWorkspace = -1
      settle()
      return
    }
    const animate = displayedWorkspace > 0 && duration > 0
    const switched = displayedWorkspace !== workspaceId
    const nextDirection = workspaceId > displayedWorkspace ? 1 : -1
    // Si el siguiente gesto llega antes de ver la fila intermedia, que siga
    // saliendo la original. Mostrar la intermedia al 100 % produce un destello.
    const continuing = slide.running && direction === nextDirection && blend < 0.5
    const startSlide = switched && animate && !continuing
    if (startSlide) {
      const reversing = previousWorkspace === workspaceId && slide.running
      const start = reversing ? 1 - blend : 0
      slide.stop()
      const snapshot = []
      for (let i = 0; i < live.count; ++i) snapshot.push({icon: live.get(i).icon, minimized: !!live.get(i).minimized})
      outgoing = snapshot
      previousWorkspace = displayedWorkspace
      direction = nextDirection
      initialBlend = start
      progress = 0
    }
    displayedWorkspace = workspaceId
    reconcile(entries)
    if (!animate || (!live.count && !outgoing.length)) {
      settle()
      return
    }
    if (startSlide) slide.start()
    if (resize.running && resize.to === live.count) return
    resize.stop()
    if (shownSlots !== live.count) {
      resize.to = live.count
      resize.start()
    }
  }

  Component.onCompleted: Qt.callLater(sync)
  onEntriesChanged: Qt.callLater(sync)
  onWorkspaceIdChanged: Qt.callLater(sync)
  onDurationChanged: if (duration === 0) settle()

  NumberAnimation {
    id: resize
    target: strip
    property: "shownSlots"
    duration: strip.duration
    easing.type: Easing.OutCubic
  }
  NumberAnimation {
    id: slide
    target: strip
    property: "progress"
    to: 1
    duration: strip.duration
    easing.type: Easing.OutCubic
    onFinished: strip.outgoing = []
  }

  Repeater {
    model: 2
    Grid {
      id: row
      required property int index
      readonly property bool leaving: index === 0
      readonly property real offset: strip.direction * strip.slotSize * (leaving ? -strip.blend : 1 - strip.blend)
      x: strip.vertical ? 0 : offset
      y: strip.vertical ? offset : 0
      opacity: leaving ? 1 - strip.blend : strip.blend
      enabled: !leaving && strip.workspaceId === strip.displayedWorkspace
      columns: strip.vertical ? 1 : Math.max(1, icons.count)

      // La fila completa ya se mueve en un cambio de escritorio.
      move: Transition {
        enabled: !row.leaving && !slide.running && strip.duration > 0
        NumberAnimation { properties: "x,y"; duration: strip.duration; easing.type: Easing.OutCubic }
      }
      add: Transition {
        enabled: !row.leaving && !slide.running && strip.duration > 0
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: strip.duration; easing.type: Easing.OutCubic }
      }

      Repeater {
        id: icons
        model: row.leaving ? strip.outgoing : live
        delegate: Loader {
          required property var model
          // Qt invalida el modelo antes de destruir el Loader al quitar una fila.
          readonly property var entry: row.leaving ? model?.modelData : ({
            icon: model?.icon ?? "", window: model?.window, minimized: !!model?.minimized
          })
          width: strip.vertical ? strip.barSize : strip.slotSize
          height: strip.vertical ? strip.slotSize : strip.barSize
          sourceComponent: strip.windowDelegate
        }
      }
    }
  }
}
