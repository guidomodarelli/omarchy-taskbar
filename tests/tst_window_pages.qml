import QtQuick
import QtTest
import ".." as Taskbar

TestCase {
  name: "WindowPages"

  Taskbar.WindowPages {
    id: pages
    workspaceId: 1
    windows: []
    focusedWindow: null
    slotSize: 24
    availableLength: 96
    maxSlots: 12
  }

  function init() {
    pages.workspaceId = 1
    pages.windows = []
    pages.focusedWindow = null
    pages.availableLength = 96
    pages.maxSlots = 12
    pages.windows = [1, 2, 3, 4, 5, 6, 7]
    wait(0)
  }

  function test_allWindowsAndWrap() {
    compare(pages.visibleWindows, [1, 2, 3])
    pages.turn(-1)
    compare(pages.visibleWindows, [7])
    pages.turn(1)
    compare(pages.visibleWindows, [1, 2, 3])
    pages.turn(1)
    compare(pages.visibleWindows, [4, 5, 6])
  }

  function test_focusAndManualNavigation() {
    pages.focusedWindow = 7
    tryCompare(pages, "visibleWindows", [7])
    pages.turn(-1)
    compare(pages.visibleWindows, [4, 5, 6])
    pages.focusedWindow = 99
    compare(pages.visibleWindows, [4, 5, 6])
    pages.focusedWindow = 1
    tryCompare(pages, "visibleWindows", [1, 2, 3])
    pages.turn(1)
    pages.workspaceId = 2
    tryCompare(pages, "page", 0)
  }

  function test_focusLeavesMonitor() {
    pages.focusedWindow = 7
    tryCompare(pages, "visibleWindows", [7])
    pages.focusedWindow = null
    compare(pages.visibleWindows, [7])
    pages.workspaceId = 3
    tryCompare(pages, "visibleWindows", [1, 2, 3])
  }

  function test_partialWheelStaysOnWorkspace() {
    pages.wheel(-70)
    pages.workspaceId = 2
    pages.wheel(-50)
    compare(pages.page, 0)
  }

  Component {
    id: startup
    Taskbar.WindowPages {
      workspaceId: 1
      windows: [1, 2, 3, 4, 5, 6, 7, 8]
      focusedWindow: 8
      availableLength: 84
      maxSlots: 12
      slotSize: 24
    }
  }

  function test_initialFocusOnLastPage() {
    failOnWarning(/Binding loop/)
    const initial = createTemporaryObject(startup, this)
    tryCompare(initial, "visibleWindows", [7, 8], 300)
    compare(initial.page, 3)
  }

  function test_attachToNarrowScreenWithFocus() {
    failOnWarning(/Binding loop/)
    pages.availableLength = 480
    pages.focusedWindow = 7
    compare(pages.visibleWindows, pages.windows)
    pages.availableLength = 84
    tryCompare(pages, "visibleWindows", [7])
    compare(pages.page, 3)
  }

  function test_shrinkAndResize() {
    pages.turn(-1)
    pages.windows = [1, 2, 3, 4, 5]
    compare(pages.visibleWindows, [4, 5])
    pages.windows = [1, 2, 3, 4]
    verify(!pages.paged)
    compare(pages.visibleWindows, [1, 2, 3, 4])
    pages.availableLength = 95
    verify(pages.paged)
    tryCompare(pages, "visibleWindows", [1, 2])
    pages.availableLength = 500
    verify(!pages.paged)
    pages.maxSlots = 3
    compare(pages.visibleWindows, [1, 2])
    pages.windows = []
    compare(pages.visibleWindows, [])
  }

  function test_wheelAndTouchpad() {
    pages.wheel(-60)
    compare(pages.page, 0)
    pages.wheel(-60)
    compare(pages.page, 1)
    pages.wheel(-40)
    pages.wheel(120)
    compare(pages.page, 0)
    pages.wheel(120)
    compare(pages.page, 2)
  }

  function test_everyWindowReachable() {
    pages.windows = Array.from({length: 100}, (_, index) => index + 1)
    for (const length of [0, 48, 97, 140, 180, 900]) {
      pages.availableLength = length
      const visited = []
      for (let i = 0; i < pages.pageCount; ++i) {
        verify(pages.visibleWindows.length + 1 <= pages.capacity)
        visited.push(...pages.visibleWindows)
        pages.turn(1)
      }
      compare(visited, pages.windows)
    }
  }
}
