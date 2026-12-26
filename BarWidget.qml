pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons as Commons
import qs.Ui
import "WindowData.js" as WindowData

BarWidget {
  id: root
  moduleName: "gmodarelli.taskbar"

  Commons.Translations { id: translations; directory: Qt.resolvedUrl("i18n") }

  readonly property real iconRatio: 0.62
  readonly property int iconSize: Math.max(12, Math.round(barSize * iconRatio))
  readonly property int slotSize: iconSize + Commons.Style.space(8)
  readonly property int separatorGap: Commons.Style.space(15)
  readonly property real screenShare: 0.2
  readonly property int screenLength: vertical ? Screen.height : Screen.width
  readonly property int defaultSlots: 12
  readonly property var surface: root.QsWindow.window
  readonly property var monitor: surface?.screen ? Hyprland.monitorFor(surface.screen) : Hyprland.focusedMonitor
  readonly property var workspace: monitor?.activeWorkspace
  readonly property int workspaceId: workspace?.id ?? -1
  readonly property var windows: WindowData.windowsFor(workspace, Hyprland.toplevels.values)
  readonly property var host: root.bar
  readonly property bool previewsEnabled: String(setting("previews", true)) === "true"
  // Al iniciar el shell, Wayland puede conocer el foco antes del primer evento
  // de Hyprland. La página y el resaltado deben elegir la misma ventana.
  readonly property var focusedWindow: Hyprland.activeToplevel
    ?? windows.find(client => client.wayland?.activated) ?? null

  // Al abrir una ventana, Quickshell puede omitir lastIpcObject. Leer el
  // origen ahora evita perder el botón al minimizar mientras llegan los tags.
  // Todas las barras del mismo ciclo comparten la consulta a Hyprland.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "openwindow" || event.name === "movewindowv2")
        Qt.callLater(Hyprland.refreshToplevels)
    }
  }

  WindowPages {
    id: pages
    onVisibleWindowsChanged: if (root.menuClient && !visibleWindows.includes(root.menuClient)) root.close()
    workspaceId: root.workspaceId
    windows: root.windows
    focusedWindow: root.focusedWindow
    availableLength: Math.floor(root.screenLength * root.screenShare) - root.separatorGap
    slotSize: root.slotSize
    maxSlots: {
      const value = Number(root.setting("maxSlots", root.defaultSlots))
      return Number.isSafeInteger(value) && value > 0 ? Math.min(value, root.screenLength) : root.defaultSlots
    }
  }

  // Como el dock de Omarchy, además de enfocar hay que subir las flotantes.
  // Una ventana que se movió o cerró entre la pulsación y el clic ya no vale.
  function bringForward(client) {
    if (!client || !windows.includes(client) || workspaceId <= 0) return
    if (WindowData.isMinimized(client)) {
      const restore = WindowData.restoreCommand(client.address, workspaceId)
      if (restore) Hyprland.dispatch(restore)
      return
    }
    if (client.workspace?.id !== workspaceId) return
    const address = WindowData.focusAddress(client.address)
    if (!address) {
      if (client.wayland) client.wayland.activate()
      return
    }
    const target = 'window = "address:' + address + '"'
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch('hl.dsp.window.alter_zorder({ mode = "top", ' + target + " })")
  }

  property var menuButton: null
  property var menuClient: null
  function close() { menuClient = null; menuButton = null }
  onWorkspaceIdChanged: close()
  readonly property bool sessionLocked: !!host?.sessionLocked
  onSessionLockedChanged: if (sessionLocked) close()

  function perform(client, action, destination) {
    if (!client || !windows.includes(client)) return
    const command = WindowData.actionCommand(client.address, workspaceId, action, destination)
    if (command) Hyprland.dispatch(command)
  }

  // Crear la superficie de teclado solo al primer clic derecho. Conservarla
  // permite interrumpir el fundido de salida al abrir otro menú enseguida.
  Loader { id: menu }
  onMenuClientChanged: {
    if (menuClient && !menu.item) {
      menu.setSource("WindowMenu.qml", {
        owner: root, strings: translations,
        bar: Qt.binding(() => root.host),
        anchorItem: Qt.binding(() => root.menuButton ?? root),
        client: Qt.binding(() => root.menuClient),
        workspaceId: Qt.binding(() => root.workspaceId)
      })
      // Una segunda carga fallida conserva el mismo estado de error.
      if (menu.status === Loader.Error) root.close()
    }
  }
  Connections {
    target: menu.item
    function onChosen(action, destination) {
      root.perform(root.menuClient, action, destination)
      root.close()
    }
  }

  visible: strip.count > 0 || strip.outgoing.length > 0
  implicitWidth: visible ? windowGrid.implicitWidth : 0
  implicitHeight: visible ? windowGrid.implicitHeight : 0

  Grid {
    id: windowGrid
    anchors.centerIn: parent
    columns: root.vertical ? 1 : 3

    WindowSeparator {
      vertical: root.vertical
      barSize: root.barSize
      gap: root.separatorGap
      foreground: root.host?.barForeground ?? Commons.Color.foreground
    }

    // El control queda junto al separador para que la página más corta no lo
    // mueva debajo del puntero. La rueda también funciona sobre los íconos.
    WidgetButton {
      id: pager
      visible: pages.paged
      bar: visible ? root.host : null
      fixedWidth: root.vertical ? root.barSize : root.slotSize
      fixedHeight: root.vertical ? root.slotSize : root.barSize
      readonly property string current: Commons.I18n.formatNumber(pages.page + 1)
      readonly property string total: Commons.I18n.formatNumber(pages.pageCount)
      text: pages.pageCount < 10 ? translations.t("page.number").arg(current).arg(total) : "…"
      fontSize: Math.round(root.iconSize * 0.68)
      tooltipText: translations.t("page.navigation").arg(current).arg(total)
      onTooltipTextChanged: if (bar && tooltipHovered) bar.showTooltip(pager, tooltipText)
      Accessible.role: Accessible.Button
      Accessible.name: tooltipText
      Accessible.onPressAction: pages.turn(1)
      onPressed: button => {
        if (button === Qt.LeftButton) pages.turn(1)
        if (button === Qt.RightButton) pages.turn(-1)
      }
      onWheelMoved: delta => pages.wheel(delta)
    }

    WindowTransition {
      id: strip
      workspaceId: root.workspaceId
      entries: pages.visibleWindows.map((client, index) => ({
        key: String(client.address || index), window: client, icon: WindowData.applicationId(client),
        minimized: WindowData.isMinimized(client)
      }))
      vertical: root.vertical
      barSize: root.barSize
      slotSize: root.slotSize
      duration: Commons.Style.duration(180)

      windowDelegate: WindowButton {
        id: slot
        readonly property var holder: parent
        toplevel: holder?.entry?.window ?? null
        appId: holder?.entry?.icon ?? ""
        iconSize: root.iconSize
        previewsEnabled: root.previewsEnabled && !root.underFullscreen
          && root.workspaceId === strip.displayedWorkspace && toplevel?.workspace?.id === root.workspaceId
        untitled: translations.t("window.untitled")
        minimized: holder?.entry?.minimized ?? false
        restoreLabel: translations.t("window.restore")
        highlighted: !minimized && !!toplevel && toplevel === root.focusedWindow
        bar: interactive ? root.host : null
        onWheelMoved: delta => pages.wheel(delta)
        onPressed: button => {
          if (root.sessionLocked || !slot.interactive || !slot.toplevel) return
          const client = slot.toplevel
          const wasOpen = root.menuClient === client
          root.close()
          if (button === Qt.RightButton && !wasOpen && !slot.minimized) {
            root.menuButton = slot
            root.menuClient = client
            Hyprland.refreshToplevels()
          } else if (button === Qt.LeftButton) {
            if (slot.highlighted && !client.lastIpcObject?.pinned) root.perform(client, "minimize", 0)
            else root.bringForward(client)
          }
        }
      }
    }
  }
}
