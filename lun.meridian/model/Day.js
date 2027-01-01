// Time arithmetic for the day line and the day panel. Pure functions, tested by
// model_test.js. A "minute" is a minute of the day here, 0 to 1440; an offset is
// a time zone's distance from UTC in minutes.

var DAY = 1440
var WORK = [9 * 60, 18 * 60]
var AWAKE = [7 * 60, 23 * 60]

function wrap(minute) { return ((minute % DAY) + DAY) % DAY }

function clockText(minute, halves) {
  var m = wrap(Math.round(minute))
  var pad = function(n) { return (n < 10 ? "0" : "") + n }
  if (halves) return (Math.floor(m / 60) % 12 || 12) + ":" + pad(m % 60) + (m < 720 ? " AM" : " PM")
  return pad(Math.floor(m / 60)) + ":" + pad(m % 60)
}

// "+0530" as `date +%z` prints it; null for anything else.
function parseOffset(text) {
  var match = String(text).match(/^([+-])(\d\d)(\d\d)$/)
  return match ? (match[1] === "-" ? -1 : 1) * (Number(match[2]) * 60 + Number(match[3])) : null
}

function parseOffsets(text) {
  var out = {}
  String(text).split("\n").forEach(function(line) {
    var fields = line.split(" ")
    var offset = fields.length === 2 ? parseOffset(fields[1]) : null
    if (offset !== null) out[fields[0]] = offset
  })
  return out
}

function hereCity(list, offsets, hereOffset) {
  return list.filter(function(city) { return offsets[city.zone] === hereOffset && city.lat !== null })[0] || null
}

// How many of the cities are at work in each half hour of the day here.
function workCounts(offsets, hereOffset, work) {
  work = work || WORK
  var counts = []
  for (var slot = 0; slot < 48; slot++) {
    counts.push(offsets.filter(function(offset) {
      var local = wrap(slot * 30 + 15 - hereOffset + offset)
      return local >= work[0] && local < work[1]
    }).length)
  }
  return counts
}

// What a city's clock says when it is `minute` here, and on which day.
function there(minute, offset, hereOffset) {
  var local = minute - hereOffset + offset
  return { minute: wrap(local), days: Math.floor(local / DAY) }
}

function offsetText(offset, hereOffset) {
  var apart = offset - hereOffset
  if (apart === 0) return ""
  var size = Math.abs(apart)
  return (apart < 0 ? "−" : "+") + Math.floor(size / 60) + (size % 60 ? ":" + (size % 60 < 10 ? "0" : "") + size % 60 : "") + "h"
}

function isoWeek(year, month, day) {
  var date = new Date(Date.UTC(year, month, day))
  date.setUTCDate(date.getUTCDate() + 4 - (date.getUTCDay() || 7))
  return Math.ceil(((date - Date.UTC(date.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7)
}

function dayOfYear(year, month, day) {
  return Math.round((Date.UTC(year, month, day) - Date.UTC(year, 0, 1)) / 86400000) + 1
}

function weekday(year, month, day, shift) {
  return new Date(year, month, day + (shift || 0), 12).getDay()
}

// Keep the saved order intact. Wide cards take a whole row; adjacent compact
// cards share a row only when the panel has room for both minimum widths.
function rowPlan(parts, wide, pair) {
  var ids = Array.isArray(parts) ? parts.slice() : String(parts || "").trim().split(/\s+/).filter(Boolean)
  var expanded = Array.isArray(wide) ? wide : String(wide || "").trim().split(/\s+/).filter(Boolean)
  var rows = []
  for (var i = 0; i < ids.length; i++) {
    var id = ids[i], full = id === "cities" || id === "calendar" || expanded.indexOf(id) >= 0
    if (!full && pair && i + 1 < ids.length) {
      var next = ids[i + 1]
      if (next !== "cities" && next !== "calendar" && expanded.indexOf(next) < 0) {
        rows.push({ ids: [id, next], full: false })
        i++
        continue
      }
    }
    rows.push({ ids: [id], full: full })
  }
  return rows
}

function cardHeight(id) {
  return ({ focus: 142, pins: 128, song: 128, load: 150, overlap: 154, daylight: 132, levels: 146, countdown: 128 })[id] || 128
}

function workingAt(absoluteMinute, zoneOffset, homeOffset, work, year, month, day) {
  var local = absoluteMinute - homeOffset + zoneOffset
  var offsetDays = Math.floor(local / DAY), minute = wrap(local)
  var weekDay = weekday(year, month, day, offsetDays)
  return weekDay !== 0 && weekDay !== 6 && minute >= work[0] && minute < work[1]
}

// Search only the rest of the current local date, using the zone offsets already
// confirmed for today. A result is an exact interval for today's work windows.
function nextOverlap(rows, homeOffset, nowMinute, work, duration, year, month, day) {
  if (!rows || !rows.length) return null
  var startAt = Math.ceil(nowMinute / 15) * 15
  for (var start = startAt; start + duration <= DAY; start += 15) {
    var fits = true
    for (var cursor = start; cursor < start + duration; cursor += 15) {
      if (!workingAt(cursor, homeOffset, homeOffset, work, year, month, day)) { fits = false; break }
      for (var i = 0; i < rows.length; i++) {
        if (!workingAt(cursor, rows[i].offset, homeOffset, work, year, month, day)) { fits = false; break }
      }
      if (!fits) break
    }
    if (fits) return { cities: rows.slice(), start: start, end: start + duration, duration: duration }
  }
  return null
}

// Six weeks of a month as day numbers, 0 for the cells outside it. `months` is
// how far from the given month; `firstDay` is 0 for Sunday.
function month(year, monthIndex, months, firstDay) {
  var first = new Date(Date.UTC(year, monthIndex + months, 1))
  var length = new Date(Date.UTC(first.getUTCFullYear(), first.getUTCMonth() + 1, 0)).getUTCDate()
  var lead = (first.getUTCDay() - firstDay + 7) % 7
  var days = []
  for (var cell = 0; cell < 42; cell++) days.push(cell >= lead && cell < lead + length ? cell - lead + 1 : 0)
  return { year: first.getUTCFullYear(), month: first.getUTCMonth(), days: days }
}

if (typeof module !== "undefined") module.exports = {
  clockText: clockText, parseOffsets: parseOffsets, hereCity: hereCity,
  workCounts: workCounts, there: there, offsetText: offsetText, isoWeek: isoWeek, dayOfYear: dayOfYear, month: month,
  weekday: weekday, rowPlan: rowPlan, cardHeight: cardHeight, nextOverlap: nextOverlap, WORK: WORK
}
