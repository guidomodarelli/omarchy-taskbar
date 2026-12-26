import QtQuick
import QtTest
import "../WindowData.js" as WindowData

TestCase {
  name: "WindowData"
  function test_rejectInvalidWindowActions() {
    compare(WindowData.actionCommand("0xa;evil", 1, "close"), "")
    compare(WindowData.actionCommand("0xa", 1, "move", 1), "")
    compare(WindowData.actionCommand("0xa", 1, "move", "2"), "")
    compare(WindowData.actionCommand("0xa", 1, "unknown"), "")
  }

  function test_perMonitorWorkspace() {
    const regular = {id: 1}
    const second = {id: 11}
    const special = {id: -99}
    const floating = {workspace: regular, floating: true}
    const fullscreen = {workspace: regular, fullscreen: 1}
    const moved = {workspace: second}
    const minimized = {workspace: special}
    regular.toplevels = {values: [floating, null, moved, minimized, {}, fullscreen]}
    second.toplevels = {values: [moved]}
    special.toplevels = {values: [minimized]}
    compare(WindowData.windowsFor(regular), [floating, fullscreen])
    compare(WindowData.windowsFor(second), [moved])
    compare(WindowData.windowsFor(special), [])
    compare(WindowData.windowsFor(null), [])
    compare(WindowData.windowsFor({id: 1}), [])
  }

  function test_minimizadasPorEscritorio() {
    const primary = {id: 1}
    const other = {id: 11}
    const minimized = {id: -99, name: "special:minimized"}
    const terminal = {workspace: primary, title: "Terminal 1"}
    const secondTerminal = {workspace: minimized, title: "Terminal 2",
      lastIpcObject: {tags: ["omarchy-titlebar*", "omarchy-minimized-from-1"]}}
    const editor = {workspace: primary}
    const browser = {workspace: minimized, lastIpcObject: {tags: ["omarchy-minimized-from-11"]}}
    const scratchpad = {workspace: {id: -98, name: "special:notes"}, lastIpcObject: secondTerminal.lastIpcObject}
    const clients = [terminal, secondTerminal, browser, scratchpad, {workspace: minimized}, editor]
    compare(WindowData.windowsFor(primary, clients), [terminal, secondTerminal, editor])
    compare(WindowData.windowsFor(other, clients), [browser])
    compare(WindowData.windowsFor(minimized, clients), [])
    verify(WindowData.isMinimized(secondTerminal))

    // El dock puede restaurar en otra pantalla y dejar la etiqueta previa.
    secondTerminal.workspace = other
    verify(!WindowData.isMinimized(secondTerminal))
    compare(WindowData.windowsFor(primary, clients), [terminal, editor])
    compare(WindowData.windowsFor(other, clients), [secondTerminal, browser])
  }

  function test_mantieneSuLugarMientrasLleganLasEtiquetas() {
    const origin = {id: 3}
    const previous = {id: 1}
    const minimized = {id: -99, name: "special:minimized"}
    const client = {workspace: origin, lastIpcObject: {workspace: origin, tags: ["omarchy-minimized-from-1"]}}
    const clients = [{workspace: origin}, client, {workspace: origin}]
    compare(WindowData.windowsFor(origin, clients), clients)
    client.workspace = minimized
    compare(WindowData.windowsFor(origin, clients), clients)
    compare(WindowData.windowsFor(previous, clients), [])
    client.lastIpcObject = {workspace: minimized, tags: ["omarchy-minimized-from-3"]}
    compare(WindowData.windowsFor(origin, clients), clients)
    client.workspace = origin
    compare(WindowData.windowsFor(origin, clients), clients)
  }

  function test_descartaRestauracionesInvalidas() {
    for (const value of [null, "", "0", "0x000", "0x1\")", "0xg", "ab\ncd"])
      compare(WindowData.restoreCommand(value, 1), "")
    for (const workspace of [0, -1, 1.5, "1", null, NaN, Infinity])
      compare(WindowData.restoreCommand("0x12", workspace), "")
  }

  function test_iconAndTitleFallbacks() {
    const client = {title: "  ", wayland: {appId: "org.example.App"}, lastIpcObject: {class: "Editor"}}
    compare(WindowData.titleFor(client, "Ventana"), "org.example.App")
    client.wayland = null
    compare(WindowData.applicationId(client), "Editor")
    compare(WindowData.titleFor(client, "Ventana"), "Editor")
    compare(WindowData.titleFor(null, "Ventana"), "Ventana")
    compare(WindowData.titleFor({}, "Window"), "Window")
    for (const appId of ["../icon.svg", "/tmp/icon.png", "https://example.invalid", "file:icon", "a\nb"])
      compare(WindowData.applicationId({wayland: {appId: appId}}), "")
  }

  function test_missingIcons() {
    compare(WindowData.initials("org.gnome.Calculator"), "Ca")
    compare(WindowData.initials("code"), "Co")
    compare(WindowData.initials("X"), "X")
    compare(WindowData.initials("org.example.Árbol"), "Ár")
    compare(WindowData.initials("org.example.東京"), "東京")
    compare(WindowData.initials(""), "▣")
    compare(WindowData.applicationId({wayland: {appId: "x".repeat(2000)}}), "")
  }

  function test_plainDynamicTitle() {
    const client = {title: "  Editor\r\n<img src='archivo'>  "}
    compare(WindowData.titleFor(client, "Ventana"), "Editor ‹img src='archivo'›")
    client.title = "Proyecto 🖥️"
    compare(WindowData.titleFor(client, "Ventana"), client.title)
    const start = "a".repeat(254)
    const end = "b".repeat(255)
    client.title = start + "🖥".repeat(1000) + end
    compare(WindowData.titleFor(client, "Ventana"), start + "…" + end)
  }

  function test_dispatchAddress() {
    for (const value of ["a1B", "0xa1B", " 0Xa1B "]) compare(WindowData.focusAddress(value), "0xa1B")
    for (const value of [null, "", "0", "0x0000", "0x", "0xzz", "0x1\" })", "123\n456"])
      compare(WindowData.focusAddress(value), "")
  }
}
