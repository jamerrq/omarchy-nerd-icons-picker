function parseNerdIcons(raw) {
  try {
    var data = JSON.parse(String(raw || ""))
    return Array.isArray(data) ? data : []
  } catch (e) {
    return []
  }
}

function parseNerdicons(raw) { return parseNerdIcons(raw) }
function parseNerd_icons(raw) { return parseNerdIcons(raw) }
function parseIcons(raw) { return parseNerdIcons(raw) }

function normalizedQuery(query) {
  return String(query || "").trim().toLowerCase()
}

function keywordText(item) {
  return String((item && item.k) || "").toLowerCase()
}

function filterNerdIcons(icons, query, limit) {
  var values = Array.isArray(icons) ? icons : []
  var needle = normalizedQuery(query)
  var max = limit === undefined || limit === null ? 1000 : Number(limit)
  if (isNaN(max)) max = 1000
  max = Math.max(0, max)
  if (max === 0) return []

  var out = []

  for (var i = 0; i < values.length; i++) {
    var item = values[i]
    if (!item || !item.e) continue
    if (!needle || keywordText(item).indexOf(needle) >= 0) {
      out.push(item)
      if (out.length >= max) break
    }
  }

  return out
}

function filterNerdicons(icons, query, limit) {
  return filterNerdIcons(icons, query, limit)
}
function filterNerd_icons(icons, query, limit) {
  return filterNerdIcons(icons, query, limit)
}
function filterIcons(icons, query, limit) {
  return filterNerdIcons(icons, query, limit)
}

if (typeof module !== "undefined") {
  module.exports = {
    parseNerdIcons: parseNerdIcons,
    parseNerdicons: parseNerdicons,
    parseNerd_icons: parseNerd_icons,
    parseIcons: parseIcons,
    normalizedQuery: normalizedQuery,
    filterNerdIcons: filterNerdIcons,
    filterNerdicons: filterNerdicons,
    filterNerd_icons: filterNerd_icons,
    filterIcons: filterIcons,
    // Compatibility aliases for emoji-style callers
    parseEmojis: parseNerdIcons,
    filterEmojis: filterNerdIcons
  }
}
