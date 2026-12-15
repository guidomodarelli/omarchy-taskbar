import QtQuick
import QtTest
import "../WindowData.js" as WindowData

TestCase {
  name: "WindowData"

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
