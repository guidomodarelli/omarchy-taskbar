import QtQuick
import QtTest
import ".." as Taskbar

TestCase {
  name: "WindowTransition"
  visible: true
  width: 96
  height: 96
  when: windowShown

  Taskbar.WindowTransition {
    id: strip
    workspaceId: 1
    vertical: false
    entries: []
    slotSize: 24
    barSize: 26
    duration: 0
    windowDelegate: Rectangle {
      readonly property var holder: parent
      objectName: holder.entry.icon
      color: objectName
    }
  }

  // ListModel fija los roles al crear la fila. La barra siempre incluye
  // minimized, también en las ventanas que todavía están visibles.
  function entry(icon, workspaceId, minimized = false) {
    return {key: icon, icon, window: workspaceId, minimized}
  }

  function changeWorkspace(id, icons) {
    strip.workspaceId = id
    strip.entries = icons.map(icon => entry(icon, id))
    tryCompare(strip, "displayedWorkspace", id)
    tryCompare(strip, "count", icons.length)
    if (strip.duration > 0) tryVerify(() => strip.progress > 0 && strip.progress < 1)
  }

  function init() {
    strip.duration = 0
    strip.vertical = false
    strip.entries = [entry("red", 1), entry("blue", 1)]
    strip.workspaceId = 1
    strip.sync()
    compare(strip.width, 48)
    strip.duration = 300
  }

  function test_reverseDuringTransition() {
    changeWorkspace(2, ["green"])
    const previous = findChild(strip, "red")
    const current = findChild(strip, "green")
    verify(!previous.enabled)
    verify(current.enabled)
    verify(previous.mapToItem(strip, 0, 0).x < 0)
    verify(current.mapToItem(strip, 0, 0).x > 0)
    verify(strip.width < 48 && strip.width > 24)
    changeWorkspace(1, ["blue"])
    verify(findChild(strip, "blue").mapToItem(strip, 0, 0).x < 0)
    tryVerify(() => strip.outgoing.length === 0)
    compare(strip.progress, 1)
    compare(strip.width, 24)
    verify(!findChild(strip, "green"))
  }

  function test_verticalEmptyDesktop() {
    strip.vertical = true
    changeWorkspace(3, [])
    verify(findChild(strip, "red").mapToItem(strip, 0, 0).y < 0)
    tryCompare(strip, "height", 0)
    changeWorkspace(4, ["blue"])
    tryCompare(strip, "height", 24)
    compare(strip.width, 26)
  }

  function test_motionDisabled() {
    strip.duration = 0
    changeWorkspace(2, ["green"])
    compare(strip.progress, 1)
    compare(strip.outgoing.length, 0)
    compare(strip.width, 24)
  }

  function test_monitorUnavailable() {
    strip.workspaceId = -1
    strip.entries = []
    strip.sync()
    compare(strip.width, 0)
    verify(!findChild(strip, "red"))
  }

  function test_disableDuringSlide() {
    changeWorkspace(2, ["green"])
    strip.duration = 0
    compare(strip.width, 24)
    compare(strip.progress, 1)
    verify(!findChild(strip, "red"))
  }

  function test_interruptPreservesWidth() {
    changeWorkspace(2, ["green"])
    const intermediate = strip.width
    strip.workspaceId = 1
    strip.entries = [entry("red", 1), entry("blue", 1)]
    strip.sync()
    compare(strip.width, intermediate)
    tryCompare(strip, "width", 48)
  }

  function test_resizeWhileClosing() {
    const remaining = findChild(strip, "blue")
    strip.entries = [strip.entries[1]]
    strip.sync()
    tryVerify(() => strip.width > 24 && strip.width < 48)
    verify(remaining.mapToItem(strip, 0, 0).x > 0)
    verify(!findChild(strip, "red"))
    compare(findChild(strip, "blue"), remaining)
    tryCompare(strip, "width", 24)
    tryVerify(() => remaining.mapToItem(strip, 0, 0).x === 0)
  }

  function test_reversePreservesPosition() {
    const original = strip.entries
    changeWorkspace(2, ["green"])
    const before = findChild(strip, "red").mapToItem(strip, 0, 0).x
    strip.workspaceId = 1
    strip.entries = original
    strip.sync()
    fuzzyCompare(findChild(strip, "red").mapToItem(strip, 0, 0).x, before, 0.01)
    tryVerify(() => strip.progress === 1 && strip.outgoing.length === 0)
  }

  function test_snapshotWithoutWindow() {
    changeWorkspace(2, ["green"])
    verify(!findChild(strip, "red").parent.entry.window)
    compare(findChild(strip, "green").parent.entry.window, 2)
    strip.workspaceId = 0
    strip.sync()
    compare(strip.width, 0)
    compare(strip.count, 0)
    verify(!findChild(strip, "green"))
    verify(!findChild(strip, "red"))
  }

  function test_skipUnpaintedWorkspace() {
    strip.workspaceId = 2
    strip.entries = [entry("green", 2)]
    strip.sync()
    strip.workspaceId = 3
    strip.entries = [entry("yellow", 3)]
    strip.sync()
    verify(!!findChild(strip, "red"))
    verify(!findChild(strip, "green"))
    tryVerify(() => strip.progress === 1 && strip.outgoing.length === 0)
    verify(findChild(strip, "yellow").enabled)
    verify(!findChild(strip, "red"))
  }

  function test_emptyToEmpty() {
    strip.duration = 0
    changeWorkspace(2, [])
    strip.duration = 300
    strip.workspaceId = 3
    strip.sync()
    compare(strip.width, 0)
    compare(strip.progress, 1)
  }

  function test_reuseUnaffectedWindow() {
    const first = findChild(strip, "red")
    const second = findChild(strip, "blue")
    strip.entries = [strip.entries[1], entry("green", 1), strip.entries[0]]
    strip.sync()
    compare(findChild(strip, "red"), first)
    compare(findChild(strip, "blue"), second)
  }

  function test_minimizarSinRecrearElBoton() {
    const original = findChild(strip, "blue")
    const initialPosition = original.mapToItem(strip, 0, 0)
    for (const minimized of [true, false, true]) {
      strip.entries = [strip.entries[0], entry("blue", 1, minimized)]
      strip.sync()
      compare(findChild(strip, "blue"), original)
      compare(original.parent.entry.minimized, minimized)
      compare(original.mapToItem(strip, 0, 0), initialPosition)
      compare(strip.width, 48)
    }
    changeWorkspace(2, ["green"])
    const outgoing = findChild(strip, "blue")
    verify(outgoing.parent.entry.minimized)
    verify(!outgoing.enabled)
    verify(!outgoing.parent.entry.window)
  }
}
