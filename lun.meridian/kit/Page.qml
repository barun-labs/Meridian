import QtQuick
import qs.Ui as Ui
import "../state"
import "Keys.js" as Nearest

// The keyboard's side of a panel: the arrows move Meridian.cursor to the nearest
// control that way, or turn the one under it when it can be turned.
Ui.PanelKeyCatcher {
  id: root
  signal leave()   // Escape
  signal bare()    // Enter, with nothing chosen
  property Item entry: root   // where the arrows start
  property Item asked: null   // or here, when one thing on it was asked for
  property bool customNavigation: false

  function stops(item, found) {
    for (var i = 0; i < item.children.length; i++) {
      var child = item.children[i]
      if (!child.visible) continue
      if (child.stop === true) found.push(child)
      stops(child, found)
    }
    return found
  }
  function inside(item) { for (var up = item; up; up = up.parent) { if (!up.visible) return false; if (up === root) return true } return false }
  function go(dx, dy) {
    var here = Meridian.cursor
    if (here && dx && typeof here.nudge === "function") { here.nudge(dx * (root.shiftHeld ? 5 : 1)); return }
    if (!here) { var first = stops(asked && inside(asked) ? asked : entry || root, []); Meridian.cursor = first[dy < 0 ? first.length - 1 : 0] || null; return }
    var all = stops(root, [])
    var rects = all.map(function(item) { var at = item.mapToItem(root, 0, 0); return { x: at.x, y: at.y, w: item.width, h: item.height } })
    var next = Nearest.next(rects, all.indexOf(here), dx, dy)
    if (next >= 0) Meridian.cursor = all[next]
  }
  reorderableSideways: true
  onReorderSidewaysRequested: function(dx) { if (Meridian.cursor && typeof Meridian.cursor.carry === "function") Meridian.cursor.carry(dx) }
  onDeleteRequested: if (Meridian.cursor && typeof Meridian.cursor.away === "function") Meridian.cursor.away()
  onCloseRequested: root.leave()
  onMoveRequested: function(dx, dy) { if (!customNavigation) go(dx, dy) }
  onActivateRequested: Meridian.cursor ? Meridian.cursor.press() : root.bare()
}
