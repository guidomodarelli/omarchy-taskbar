pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Hyprland
import qs.Commons as Commons
import qs.Ui

KeyboardPanel {
  id: menu
  required property var client
  required property int workspaceId
  required property var strings
  property bool moving: false
  readonly property bool pinned: client?.lastIpcObject?.pinned ?? false
  readonly property var destinations: Hyprland.workspaces.values.map(item => item.id)
    .filter(id => id > 0 && id !== workspaceId).sort((first, second) => first - second)
  signal chosen(string action, int destination)
  contentWidth: fittedContentWidth(Commons.Style.space(235))
  contentHeight: fittedContentHeight(rows.implicitHeight)
  open: !!client && !!owner?.menuButton && owner.visible
  onClientChanged: moving = false

  focusTarget: actions
  Flickable {
    id: actions
    Connections {
      target: actions.Window.window
      function onActiveChanged() {
        if (menu.open && !target.active) menu.close()
      }
    }
    Keys.onEscapePressed: menu.close()
    anchors.fill: parent
    clip: true
    contentHeight: rows.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    Column {
      id: rows
      width: parent.width
      Repeater {
        model: menu.moving ? ["back", ...menu.destinations] :
          [...(menu.client?.lastIpcObject?.floating ? [menu.pinned ? "unpin" : "pin"] : []), "maximize", ...(!menu.pinned ? ["minimize"] : []),
           ...(!menu.pinned && menu.destinations.length ? ["move"] : []), "close"]
        delegate: PopupMenuRow {
          required property var modelData
          text: typeof modelData === "number" ? menu.strings.t("window.desktop").arg(modelData)
            : menu.strings.t("window." + modelData)
          submenu: modelData === "move"
          onTriggered: {
            if (modelData === "move" || modelData === "back") menu.moving = modelData === "move"
            else if (typeof modelData === "number") menu.chosen("move", modelData)
            else menu.chosen(modelData === "unpin" ? "pin" : modelData, 0)
          }
        }
      }
    }
  }
}
