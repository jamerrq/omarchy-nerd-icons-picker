var DEFAULT_CLIPBOARD_MODE = "insert"
var DEFAULT_RECENTS_SHORTCUTS = "alt"
var MAX_RECENTS = 8
var SHORTCUT_MODES = ["alt", "digits", "off"]

function normalizeClipboardMode(value) {
  return value === "copy" ? "copy" : DEFAULT_CLIPBOARD_MODE
}

function normalizeShortcutMode(value) {
  return SHORTCUT_MODES.indexOf(value) >= 0 ? value : DEFAULT_RECENTS_SHORTCUTS
}

function parseConfig(raw) {
  var config = {
    clipboardMode: DEFAULT_CLIPBOARD_MODE,
    recentsShortcuts: DEFAULT_RECENTS_SHORTCUTS,
    extras: {}
  }
  var parsed
  try {
    parsed = JSON.parse(String(raw || ""))
  } catch (e) {
    return config
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) return config
  config.clipboardMode = normalizeClipboardMode(parsed.clipboardMode)
  config.recentsShortcuts = normalizeShortcutMode(parsed.recentsShortcuts)
  for (var key in parsed) {
    if (key !== "clipboardMode" && key !== "recentsShortcuts") config.extras[key] = parsed[key]
  }
  return config
}

function serializeConfig(clipboardMode, recentsShortcuts, extras) {
  var out = {}
  if (extras && typeof extras === "object" && !Array.isArray(extras)) {
    for (var key in extras) {
      if (key !== "clipboardMode" && key !== "recentsShortcuts") out[key] = extras[key]
    }
  }
  out.clipboardMode = normalizeClipboardMode(clipboardMode)
  out.recentsShortcuts = normalizeShortcutMode(recentsShortcuts)
  return JSON.stringify(out, null, 2) + "\n"
}

function normalizeRecents(list, limit) {
  var values = Array.isArray(list) ? list : []
  var max = limit === undefined || limit === null ? values.length : Number(limit)
  if (!isFinite(max)) max = values.length
  max = Math.max(0, Math.floor(max))
  var out = []
  var seen = {}
  for (var i = 0; i < values.length && out.length < max; i++) {
    var item = values[i]
    if (!item || typeof item !== "object" || typeof item.e !== "string" || item.e === "") continue
    if (seen[item.e]) continue
    seen[item.e] = true
    out.push({ e: item.e, k: typeof item.k === "string" ? item.k : "" })
  }
  return out
}

function parseRecents(raw, limit) {
  var parsed
  try {
    parsed = JSON.parse(String(raw || ""))
  } catch (e) {
    return []
  }
  var list = Array.isArray(parsed)
    ? parsed
    : (parsed && typeof parsed === "object" && Array.isArray(parsed.recents) ? parsed.recents : [])
  return normalizeRecents(list, limit)
}

function serializeRecents(recents, limit) {
  return JSON.stringify({ recents: normalizeRecents(recents, limit) }, null, 2) + "\n"
}

function addRecent(recents, icon, keyword, limit) {
  var current = normalizeRecents(recents, recents && recents.length ? recents.length : MAX_RECENTS)
  if (typeof icon !== "string" || icon === "") return current
  var next = []
  next.push({ e: icon, k: typeof keyword === "string" ? keyword : "" })
  for (var i = 0; i < current.length; i++) {
    if (current[i].e !== icon) next.push(current[i])
  }
  return normalizeRecents(next, limit === undefined ? MAX_RECENTS : limit)
}

function resolveRecents(recents, icons, limit) {
  var byGlyph = {}
  var values = Array.isArray(icons) ? icons : []
  for (var i = 0; i < values.length; i++) {
    var item = values[i]
    if (item && typeof item.e === "string" && item.e !== "") byGlyph["$" + item.e] = item
  }
  var stored = normalizeRecents(recents, limit)
  var out = []
  for (var j = 0; j < stored.length; j++) {
    var match = byGlyph["$" + stored[j].e]
    if (!match) continue
    out.push({ e: match.e, k: typeof match.k === "string" ? match.k : stored[j].k })
  }
  return out
}

if (typeof module !== "undefined") {
  module.exports = {
    DEFAULT_CLIPBOARD_MODE: DEFAULT_CLIPBOARD_MODE,
    DEFAULT_RECENTS_SHORTCUTS: DEFAULT_RECENTS_SHORTCUTS,
    MAX_RECENTS: MAX_RECENTS,
    SHORTCUT_MODES: SHORTCUT_MODES,
    normalizeClipboardMode: normalizeClipboardMode,
    normalizeShortcutMode: normalizeShortcutMode,
    parseConfig: parseConfig,
    serializeConfig: serializeConfig,
    normalizeRecents: normalizeRecents,
    parseRecents: parseRecents,
    serializeRecents: serializeRecents,
    addRecent: addRecent,
    resolveRecents: resolveRecents
  }
}
