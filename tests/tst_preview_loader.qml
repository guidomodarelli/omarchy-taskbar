pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import ".." as Taskbar

TestCase {
  id: testCase
  name: "PreviewLoader"
  when: windowShown

  QtObject { id: first }
  QtObject { id: second }
  property bool ready: true

  Taskbar.PreviewLoader {
    id: preview
    handle: null
    hoverDelay: 40
    captureTimeout: 100
    sourceComponent: QtObject {
      readonly property bool ready: testCase.ready
    }
  }

  SignalSpy { id: loads; target: preview; signalName: "loaded" }

  function init() {
    preview.handle = null
    ready = true
    loads.clear()
  }

  function test_quickCrossing() {
    preview.handle = first
    verify(preview.requested)
    verify(!preview.active)
    preview.handle = null
    wait(preview.hoverDelay * 2)
    compare(loads.count, 0)
    verify(!preview.requested)
    verify(!preview.item)
  }

  function test_oneCaptureUntilExit() {
    preview.handle = first
    tryCompare(loads, "count", 1)
    const original = preview.item
    wait(preview.captureTimeout * 2)
    compare(preview.item, original)
    compare(loads.count, 1)
    preview.handle = null
    verify(!preview.active)
    verify(!preview.item)
  }

  function test_replacedWhileOpen() {
    preview.handle = first
    tryCompare(loads, "count", 1)
    preview.handle = second
    verify(!preview.item)
    tryCompare(loads, "count", 2)
    verify(preview.requested)
  }

  function test_timeoutAndRetryOnReentry() {
    ready = false
    preview.handle = first
    tryCompare(loads, "count", 1)
    tryCompare(preview, "requested", false)
    verify(!preview.item)
    ready = true
    wait(preview.hoverDelay * 2)
    compare(loads.count, 1)
    preview.handle = null
    preview.handle = first
    tryCompare(loads, "count", 2)
    verify(preview.requested)
  }

  function test_captureStopped() {
    preview.handle = first
    tryCompare(loads, "count", 1)
    preview.fallback()
    verify(!preview.active)
    verify(!preview.requested)
    verify(!preview.item)
  }
}
