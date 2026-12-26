import QtQuick
import QtTest
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Ui
import "Taskbar" as Taskbar

// Prueba optativa en Hyprland. La única ventana que se minimiza y se cierra
// es la terminal creada aquí con un identificador exclusivo de esta ejecución.
ShellRoot {
  id: root
  readonly property string appId: "taskbar-test-" + Date.now()
  readonly property var client: Hyprland.toplevels.values.find(window => window.wayland?.appId === appId) ?? null
  readonly property var button: barApi.clickTargets.find(target => target.toplevel === client) ?? null

  Process {
    id: terminal
    command: ["foot", "-c", "/dev/null", "-a", root.appId, "-e", "sleep", "30"]
  }

  PluginBarApi {
    id: barApi
    moduleName: "gmodarelli.taskbar"
    pluginId: moduleName
    barSize: 26
    fontFamily: "monospace"
    _registerClickTarget: target => clickTargets = clickTargets.concat([target])
    _unregisterClickTarget: target => clickTargets = clickTargets.filter(item => item !== target)
  }

  PanelWindow {
    id: panel
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    implicitWidth: 480
    implicitHeight: 26

    Taskbar.BarWidget { id: taskbar; bar: barApi }

    TestCase {
      name: "RestaurarVentana"
      when: panel.visible

      function test_restaurarConUnClic() {
        terminal.running = true
        tryVerify(() => root.client && root.button && !root.button.minimized)
        const original = root.button
        const origin = root.client.workspace.id
        verify(origin > 0)
        tryVerify(() => root.button.highlighted)
        tryVerify(() => root.button.interactive && root.button.width > 0 && root.button.visible)
        tryVerify(() => root.button.parent.opacity === 1 && root.button.mapToItem(panel.contentItem, 0, 0).x >= 0)
        mouseClick(root.button, root.button.width / 2, root.button.height / 2, Qt.RightButton)
        tryVerify(() => taskbar.menuClient === root.client)
        tryVerify(() => Qt.application.state === Qt.ApplicationActive)
        keyClick(Qt.Key_Escape)
        tryCompare(taskbar, "menuClient", null)
        mouseClick(root.button, root.button.width / 2, root.button.height / 2, Qt.RightButton)
        tryVerify(() => taskbar.menuClient === root.client)
        barApi.sessionLocked = true
        compare(taskbar.menuClient, null)
        barApi.sessionLocked = false
        tryVerify(() => root.button.parent.opacity === 1 && root.button.mapToItem(panel.contentItem, 0, 0).x >= 0)
        mouseClick(root.button, root.button.width / 2, root.button.height / 2, Qt.LeftButton)
        tryVerify(() => root.client?.workspace?.name === "special:minimized" && root.button?.minimized)
        compare(root.button, original)
        verify(!root.button.highlighted)
        tryVerify(() => root.button.parent.opacity === 1 && root.button.mapToItem(panel.contentItem, 0, 0).x >= 0)
        mouseClick(root.button, root.button.width / 2, root.button.height / 2, Qt.LeftButton)
        tryVerify(() => root.button?.highlighted && !root.button.minimized && root.client === Hyprland.activeToplevel)
        console.log("RESULTADO", JSON.stringify({
          origin, destination: root.client.workspace.id, sameButton: root.button === original
        }))
      }

      function cleanup() {
        terminal.running = false
      }
    }
  }
}
