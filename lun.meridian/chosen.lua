-- What was chosen in Meridian's settings, for Hyprland's half of it: chosen(name, start)
-- gives the value and whether it was chosen at all. The starts are those of
-- model/Settings.js, which model_test.js compares, along with the limits kept here.
local function decode(text)
  local at = 1
  local value
  local function skip() at = text:find("%S", at) or #text + 1 end
  local function word()
    local out, from = {}, at + 1
    while true do
      local stop = text:find('["\\]', from)
      if not stop then error("open string") end
      out[#out + 1] = text:sub(from, stop - 1)
      if text:sub(stop, stop) == '"' then at = stop + 1; return table.concat(out) end
      out[#out + 1] = text:sub(stop + 1, stop + 1)
      from = stop + 2
    end
  end
  local function list(close, each)
    at = at + 1; skip()
    if text:sub(at, at) == close then at = at + 1; return end
    while true do
      each(); skip()
      local mark = text:sub(at, at); at = at + 1
      if mark == close then return elseif mark ~= "," then error("no comma") end
      skip()
    end
  end
  function value()
    skip()
    local first = text:sub(at, at)
    if first == '"' then return word() end
    if first == "{" then local out = {}; list("}", function() skip(); local key = word(); skip(); at = at + 1; out[key] = value() end); return out end
    if first == "[" then local out = {}; list("]", function() out[#out + 1] = value() end); return out end
    local from, to = text:find("^[%w%.%+%-]+", at)
    if not from then error("no value") end
    at = to + 1
    local bare = text:sub(from, to)
    if bare == "true" then return true elseif bare == "false" then return false end
    return tonumber(bare)
  end
  return value()
end

local values = {}
local file = io.open(os.getenv("HOME") .. "/.config/omarchy/meridian.json", "r")
if file then
  local read, found = pcall(decode, file:read("a"))
  if read and type(found) == "table" then values = found end
  file:close()
end

return function(name, start, from, to)
  local value = values[name]
  if type(value) ~= type(start) then return start, false end
  if from then value = math.floor(math.max(from, math.min(to, value)) + 0.5) end
  return value, value ~= start
end
