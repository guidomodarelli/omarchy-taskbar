pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import ".." as Taskbar

TestCase {
  id: testCase
  name: "Taskbar"
  visible: true
  width: 48
  height: 24
  when: windowShown

  property int focusedIndex: 0

  Row {
    Repeater {
      id: highlights
      model: 2
      Taskbar.WindowHighlight {
        required property int index
        highlighted: index === testCase.focusedIndex
        width: 24
        height: 24
      }
    }
  }

  Taskbar.WindowSeparator {
    id: separator
    vertical: false
    barSize: 26
    gap: 15
    foreground: "white"
  }

  function test_separatorOrientation() {
    compare(separator.width, separator.gap)
    compare(separator.height, separator.barSize)
    separator.vertical = true
    compare(separator.width, separator.barSize)
    compare(separator.height, separator.gap)
  }

  function test_windowFocus() {
    const first = highlights.itemAt(0) as Rectangle
    const second = highlights.itemAt(1)
    verify(first.visible)
    verify(!second.visible)
    compare(first.color.r, first.color.g)
    compare(first.color.g, first.color.b)
    verify(first.color.a > 0 && first.color.a < 1)
    focusedIndex = 1
    verify(!first.visible)
    verify(second.visible)
    focusedIndex = -1
    verify(!second.visible)
  }
}
