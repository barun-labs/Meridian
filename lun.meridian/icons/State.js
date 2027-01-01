// Small, side-effect-free rules shared by the pack picker and its fixture tests.
function has(list, value) { return Array.isArray(list) && list.indexOf(value) !== -1 }

function effectivePack(preference, available) {
  if (preference === "omarchy") return ""
  if (!preference) return "hicolor"
  return has(available, preference) ? preference : "hicolor"
}

function repairedPreference(preference, available) {
  return preference && preference !== "omarchy" && preference !== "hicolor" && !has(available, preference) ? "" : preference
}

function everywhere(enabled, preference, available) {
  if (!enabled) return ""
  var pack = effectivePack(preference, available)
  return pack && pack !== "hicolor" ? pack : ""
}

// Decide whether Meridian may change the system theme. A restore is allowed
// only while the live value still equals the value this record says it set.
function globalPlan(record, actual, target) {
  var tracked = record && typeof record.previous === "string" && typeof record.applied === "string" ? record : null
  if (target) {
    if (actual === target) return { action: "none", record: tracked && tracked.applied === actual ? tracked : null }
    return {
      action: "set",
      value: target,
      record: { previous: tracked && actual === tracked.applied ? tracked.previous : actual, applied: target }
    }
  }
  if (tracked && actual === tracked.applied) return { action: "set", value: tracked.previous, record: null }
  return { action: "none", record: null }
}

function grouped(catalog, owners) {
  var lookup = {}, result = [], positions = {}
  ;(owners || []).forEach(function(owner) {
    ;(owner.themes || []).forEach(function(theme) { lookup[theme] = owner.family })
  })
  ;(catalog || []).forEach(function(pack) {
    if (!pack || !pack.id) return
    var family = lookup[pack.id] || "theme:" + pack.id
    var at = positions[family]
    if (at === undefined) {
      at = result.length
      positions[family] = at
      result.push({ family: family, name: lookup[pack.id] ? (owners.find(function(owner) { return owner.family === family }).name) : pack.name,
        id: pack.id, themeIds: [], files: [], owners: [] })
    }
    var group = result[at]
    group.themeIds.push(pack.id)
    ;(pack.files || []).forEach(function(file) { if (group.files.indexOf(file) < 0) group.files.push(file) })
  })
  ;(owners || []).forEach(function(owner) {
    var at = positions[owner.family]
    if (at !== undefined) result[at].owners.push(owner)
  })
  result.forEach(function(group) {
    if (group.family !== "Tela-circle") return
    var order = { "Tela-circle": 0, "Tela-circle-light": 1, "Tela-circle-dark": 2 }
    group.themeIds.sort(function(a, b) { return (order[a] === undefined ? 9 : order[a]) - (order[b] === undefined ? 9 : order[b]) })
    if (group.themeIds.indexOf("Tela-circle") >= 0) group.id = "Tela-circle"
    else group.id = group.themeIds[0]
  })
  return result
}

if (typeof module !== "undefined") module.exports = { has: has, effectivePack: effectivePack, repairedPreference: repairedPreference,
  everywhere: everywhere, globalPlan: globalPlan, grouped: grouped }
