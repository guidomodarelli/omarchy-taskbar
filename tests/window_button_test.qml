import QtQuick
import QtTest
import Quickshell
import qs.Ui
import "Taskbar" as Taskbar

// Quickshell registra sus tipos al iniciar. El runner de Qt solo no puede
// cargar WidgetButton ni el contrato real de la barra de Omarchy.
ShellRoot {
  id: root
  property bool ready: false
  Component.onCompleted: Qt.callLater(() => root.ready = true)

  PluginBarApi {
    id: barApi
    moduleName: "gmodarelli.taskbar"
    pluginId: moduleName
    barSize: 26
    fontFamily: "monospace"
    property string shown: ""
    property var registered: null
    _registerClickTarget: target => registered = target
    _unregisterClickTarget: target => { if (registered === target) registered = null }
    _showTooltip: (target, text) => { if (target.tooltipHovered) shown = text }
    _hideTooltip: target => shown = ""
  }

  QtObject {
    id: client
    property string title: "Editor"
    property QtObject wayland: null
  }

  FloatingWindow {
    implicitWidth: 160
    implicitHeight: 50

    Taskbar.BarWidget {
      id: taskbar
      bar: barApi
    }

    Taskbar.WindowButton {
      id: button
      width: 24
      height: 26
      appId: "prueba.sin.icono"
      bar: interactive ? barApi : null
      toplevel: client
      previewsEnabled: true
      untitled: "Ventana"
      restoreLabel: "Restaurar %1"
      iconSize: 16
      highlighted: !minimized
    }

    SignalSpy { id: clicks; target: button; signalName: "pressed" }

    TestCase {
      name: "WindowButton"
      when: root.ready

      function test_pointer() {
        mouseMove(button, 10, 10)
        const start = barApi.shown
        barApi.sessionLocked = true
        const locked = barApi.shown
        barApi.sessionLocked = false
        barApi.barHidden = true
        const hidden = barApi.shown
        barApi.barHidden = false
        barApi.activePopout = taskbar
        const otherPopup = barApi.shown
        barApi.activePopout = null
        client.title = "Editor\n<b>nuevo</b>"
        const updated = barApi.shown
        mouseClick(button, 10, 10, Qt.LeftButton)
        const afterClick = barApi.shown
        mouseMove(button, 50, 15)
        mouseMove(button, 10, 10)
        const reentered = barApi.shown
        mouseMove(button, 50, 15)
        const afterExit = barApi.shown
        client.title = "Terminal 2"
        button.minimized = true
        mouseMove(button, 10, 10)
        const minimized = {
          tooltip: barApi.shown, name: button.Accessible.name, focused: button.Accessible.focused,
          registered: barApi.registered === button
        }
        mouseClick(button, 10, 10, Qt.LeftButton)
        const afterRestoreClick = barApi.shown
        button.minimized = false
        const restoredName = button.Accessible.name
        mouseMove(button, 50, 15)
        client.title = "Inicio " + "a".repeat(2000) + " Final"
        mouseMove(button, 10, 10)
        const longTitle = barApi.shown
        const registered = barApi.registered === button
        button.toplevel = null
        mouseClick(button, 10, 10, Qt.LeftButton)
        console.log("RESULTADO", JSON.stringify({
          start, updated, afterClick, reentered, afterExit, registered, longTitle,
          locked, hidden, otherPopup, minimized, afterRestoreClick, restoredName,
          emptyBar: !taskbar.visible && taskbar.implicitWidth === 0 && taskbar.implicitHeight === 0,
          afterClose: barApi.shown,
          detached: barApi.registered === null, clicks: clicks.count
        }))
      }
    }
  }
}
