/**
 * Normalizes Hyprland and Wayland data for the taskbar.
 * @module WindowData
 */
.pragma library

/** Limit the work done by Qt's text layout on client-supplied titles. */
const maxTitleLength = 512
/** Bound a desktop entry name before attempting an icon lookup. */
const maxAppIdLength = 255

/** Espacio especial y etiqueta que usa omarchy-hyprland-window-minimize. */
const minimizedWorkspace = "special:minimized"
const originTag = "omarchy-minimized-from-"

/**
 * Omarchy conserva la etiqueta después de restaurar. El escritorio actual
 * determina si sigue minimizada.
 * @param {?Object} client - Ventana de Hyprland.
 * @returns {boolean} Si la ventana espera en el escritorio de minimizadas.
 */
function isMinimized(client) {
  return client?.workspace?.name === minimizedWorkspace
}

/**
 * Conserva el orden global de las ventanas al minimizar o restaurar. Durante el
 * traslado, Quickshell actualiza el escritorio antes que las etiquetas de IPC.
 * @param {?Object} workspace - Escritorio activo en el monitor de esta barra.
 * @param {Object[]} clients - Ventanas de todos los escritorios.
 * @returns {Object[]} Ventanas normales y minimizadas de este escritorio.
 */
function windowsFor(workspace, clients = workspace?.toplevels?.values ?? []) {
  if (!(workspace?.id > 0)) return []
  const origin = originTag + workspace.id
  return clients.filter(client => {
    if (!isMinimized(client)) return client?.workspace?.id === workspace.id
    const details = client.lastIpcObject
    if (details?.workspace?.id > 0) return details.workspace.id === workspace.id
    return details?.tags?.includes(origin) ?? false
  })
}

/**
 * Restaura una sola ventana. El compositor vuelve a comprobar el origen y el
 * escritorio visible por si cambiaron entre el clic y el despacho.
 * @param {string} address - Dirección de la ventana pulsada.
 * @param {number} workspaceId - Escritorio de la barra donde se hizo clic.
 * @returns {string} Operación de Hyprland o cadena vacía si faltan datos válidos.
 */
function restoreCommand(address, workspaceId) {
  const target = focusAddress(address)
  if (!target || !Number.isSafeInteger(workspaceId) || workspaceId < 1) return ""
  return `function()
    local window = hl.get_window("address:${target}")
    local workspace = hl.get_workspace(${workspaceId})
    if not window or not window.mapped or window.hidden or not window.workspace
        or window.workspace.name ~= "${minimizedWorkspace}" then return end
    if not workspace or not workspace.monitor or not workspace.monitor.active_workspace
        or workspace.monitor.active_workspace.id ~= ${workspaceId} then return end
    for _, tag in ipairs(window.tags or {}) do
      if tag == "${originTag}${workspaceId}" then
        hl.dispatch(hl.dsp.window.move({ window = window, workspace = "${workspaceId}", follow = false }))
        if window.workspace and window.workspace.id == ${workspaceId} then
          hl.dispatch(hl.dsp.focus({ window = window }))
          hl.dispatch(hl.dsp.window.alter_zorder({ window = window, mode = "top" }))
        end
        return
      end
    end
  end`
}

/**
 * Resolves the icon identifier without treating a client ID as a path or URL.
 * @param {?Object} client - Hyprland toplevel, possibly missing its Wayland handle.
 * @returns {string} Desktop ID or an empty string for the generic icon.
 */
function applicationId(client) {
  const appId = String(client?.wayland?.appId || "").trim() || String(client?.lastIpcObject?.class || "").trim()
  return appId.length > maxAppIdLength || /[\\/:\x00-\x1f]/.test(appId) ? "" : appId
}

/**
 * Distinguishes missing icons using the app name in a reverse DNS identifier.
 * @param {string} appId - Desktop ID or class supplied by applicationId.
 * @returns {string} Up to two characters, or a neutral window glyph.
 */
function initials(appId) {
  const name = appId.split(".").pop().replace(/^[\s_-]+/, "")
  const characters = Array.from(name)
  return characters.length ? characters[0].toUpperCase() + (characters[1] || "") : "▣"
}

/**
 * Builds a single line safe to pass to a shared tooltip across shell versions.
 * @param {?Object} client - Toplevel providing a live title or application ID.
 * @param {string} fallback - Localized label for an untitled window.
 * @returns {string} Bounded plain text, with markup delimiters neutralized.
 */
function titleFor(client, fallback) {
  const title = String(client?.title || "").trim() || applicationId(client) || fallback
  let bounded = title
  if (title.length > maxTitleLength) {
    // Keep both the document and the application name. Avoid splitting UTF-16
    // pairs at either boundary before Qt elides the middle to the screen width.
    const head = Math.floor((maxTitleLength - 1) / 2)
    const tail = maxTitleLength - head - 1
    bounded = title.slice(0, head).replace(/[\uD800-\uDBFF]$/, "") + "…"
      + title.slice(-tail).replace(/^[\uDC00-\uDFFF]/, "")
  }
  return bounded.replace(/[\x00-\x1f\x7f\u2028\u2029]+/g, " ").replace(/</g, "‹").replace(/>/g, "›")
}

/**
 * Accepts only hexadecimal addresses before building a Hyprland Lua dispatcher.
 * @param {string} address - Raw client address with or without a hexadecimal prefix.
 * @returns {string} Normalized address or an empty string for Wayland activation.
 */
function focusAddress(address) {
  const value = String(address || "").trim().replace(/^0x/i, "")
  return /^[a-f\d]+$/i.test(value) && !/^0+$/.test(value) ? "0x" + value : ""
}

/**
 * Genera una operación dirigida a la ventana del menú, aunque haya cambiado
 * el foco. Solo admite direcciones hexadecimales y escritorios existentes.
 * @param {string} address Dirección de la ventana.
 * @param {number} workspaceId Escritorio de origen.
 * @param {string} action Acción elegida en el menú.
 * @param {number} destination Escritorio de destino si se está moviendo.
 * @returns {string} Despacho Lua o cadena vacía si los datos no son válidos.
 */
function actionCommand(address, workspaceId, action, destination) {
  const target = focusAddress(address)
  if (!target || !Number.isSafeInteger(workspaceId) || workspaceId <= 0) return ""
  let operation
  switch (action) {
    case "minimize":
      operation = `if window.pinned then return end
        for _, tag in ipairs(window.tags or {}) do
          if tag:match("^omarchy%-minimized%-from%-%d+$") or tag:match("^spaces%-desktop%-%d+$") then
            hl.dispatch(hl.dsp.window.tag({window=window, tag="-" .. tag}))
          end
        end
        hl.dispatch(hl.dsp.window.tag({window=window, tag="+${originTag}${workspaceId}"}))
        hl.dispatch(hl.dsp.window.move({window=window, workspace="${minimizedWorkspace}", follow=false}))`
      break
    case "close": operation = "hl.dispatch(hl.dsp.window.close({window=window}))"; break
    case "pin": operation = "if window.floating then hl.dispatch(hl.dsp.window.pin({window=window})) end"; break
    case "maximize": operation = 'hl.dispatch(hl.dsp.window.fullscreen({window=window, mode="maximized", action="toggle"}))'; break
    case "move":
      if (!Number.isSafeInteger(destination) || destination <= 0 || destination === workspaceId) return ""
      operation = `if not window.pinned and hl.get_workspace(${destination}) then
        hl.dispatch(hl.dsp.window.move({window=window, workspace="${destination}", follow=false}))
      end`
      break
    default: return ""
  }
  return `function()
    local window = hl.get_window("address:${target}")
    if not window or not window.mapped or window.hidden or not window.workspace
        or window.workspace.id ~= ${workspaceId} then return end
    ${operation}
  end`
}
