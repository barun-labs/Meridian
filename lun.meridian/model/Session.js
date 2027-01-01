// Only transitions create a snapshot. The bar and every panel read the same deadline.
function start(minutes, rest, now) {
  var duration = Math.round(Math.max(1, Math.min(120, Number(minutes) || 1))) * 60
  return { duration: duration, end: now + duration * 1000, left: 0, rest: !!rest }
}
function remaining(session, now) {
  if (!session) return 0
  return session.end ? Math.min(session.duration, Math.max(0, Math.ceil((session.end - now) / 1000))) : session.left
}
function adjust(session, action, now, minutes) {
  var left = remaining(session, now)
  if (!left || action === "finish") return null
  var running = action === "resume" || action !== "pause" && session.end > 0
  var extra = action === "extend" ? Math.min(86400 - session.duration, Math.round(Math.max(0, Number(minutes) || 0)) * 60) : 0
  left += extra
  return { duration: session.duration + extra, end: running ? now + left * 1000 : 0, left: running ? 0 : left, rest: session.rest }
}
function read(text, now) {
  var s
  try { s = JSON.parse(text) } catch (_) { return null }
  if (!s || !Number.isInteger(s.duration) || s.duration < 1 || s.duration > 86400 ||
      !Number.isSafeInteger(s.end) || s.end < 0 || s.end > now + s.duration * 1000 ||
      !Number.isInteger(s.left) || s.left < 0 || s.left > s.duration || !!s.left === !!s.end) return null
  return { duration: s.duration, end: s.end, left: s.left, rest: !!s.rest }
}
function display(seconds) {
  var minutes = Math.floor(seconds / 60)
  return (minutes < 10 ? "0" : "") + minutes + ":" + ("0" + seconds % 60).slice(-2)
}
// A calendar distance, independent of DST and the current time of day.
function days(date, year, month, day) {
  if (!/^[1-9]\d{3}-\d{2}-\d{2}$/.test(date)) return null
  var parts = date.split("-").map(Number), target = new Date(Date.UTC(parts[0], parts[1] - 1, parts[2]))
  if (target.getUTCMonth() !== parts[1] - 1 || target.getUTCDate() !== parts[2]) return null
  return (target.getTime() - Date.UTC(year, month, day)) / 86400000
}
if (typeof module !== "undefined") module.exports = { start, remaining, adjust, read, display, days }
