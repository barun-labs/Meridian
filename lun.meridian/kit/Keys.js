// Which control an arrow key goes to next: the nearest one that way, by where
// things are on the screen, so no panel keeps a list. Rectangles are { x, y, w, h }.
function next(rects, from, dx, dy) {
  if (!rects.length) return -1
  if (from < 0) return dy < 0 ? rects.length - 1 : 0
  var here = rects[from], best = -1, least = Infinity
  rects.forEach(function(rect, index) {
    if (index === from) return
    var ahead = dx > 0 ? rect.x - (here.x + here.w) : dx < 0 ? here.x - (rect.x + rect.w) : dy > 0 ? rect.y - (here.y + here.h) : here.y - (rect.y + rect.h)
    if (ahead < -2) return
    var a = dx ? [here.y, here.y + here.h, rect.y, rect.y + rect.h] : [here.x, here.x + here.w, rect.x, rect.x + rect.w]
    var gap = Math.max(0, a[2] - a[1], a[0] - a[3])                      // 0 when they overlap
    var drift = Math.abs((a[0] + a[1]) - (a[2] + a[3])) / 2
    if (dx && gap > 0) return                                            // sideways stays in its row
    var cost = ahead + gap * 4 + drift * 0.2
    if (cost < least) { least = cost; best = index }
  })
  return best
}

if (typeof module !== "undefined") module.exports = { next: next }
