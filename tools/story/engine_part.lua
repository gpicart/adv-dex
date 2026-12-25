-- Reads one of the engine's story tests and hands back its stops, without
-- running its own loop (which starts from flags set by hand).
local EnginePart = {}

local function rowName(row)
  if type(row) == "table" then return row.action or row.label or row.id or "?" end
  return row
end

-- The rows as names.  The tests look a row up by its name ("FLY"), but a row
-- is a table once a mod adds its own to the party menu.
function EnginePart.names(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = rowName(row) end
  return out
end

-- The globals the test sees: ours, but the party menu's rows read as names.
-- `menuRows()` answers the menu's rows as they are now.
function EnginePart.globals(menuRows)
  local function named(list)
    return list ~= nil and list == menuRows() and EnginePart.names(list) or list
  end
  local tables = setmetatable({
    concat = function(list, ...) return table.concat(named(list), ...) end,
  }, { __index = table })
  return setmetatable({
    ipairs = function(list) return ipairs(named(list)) end,
    table = tables,
  }, { __index = _G, __newindex = _G })
end

local function upvalue(fn, wanted)
  for i = 1, 60 do
    local name, value = debug.getupvalue(fn, i)
    if not name then return nil end
    if name == wanted then return value end
  end
end

-- What Emerald calls the script of a boulder and of a rock, and the others.
local SCRIPTS = { EventScript_StrengthBoulder = "S_PushableBoulder", EventScript_RockSmash = "S_BreakableRock" }

-- A test written for Emerald, as Lua source for another game: its map names
-- and its flags are asked of that game instead.
function EnginePart.translate(source, prefix, version)
  source = source:gsub('"EM_(%u)', function(first) return '"' .. prefix .. "_" .. first end)
  source = source:gsub('"(EventScript_%w+)"', function(name) return '"' .. (SCRIPTS[name] or name) .. '"' end)
  source = source:gsub('"' .. prefix .. "_STORY_", '"EM_STORY_')
  return (source:gsub('"emerald"', '"' .. version .. '"'))
end

-- Reads a test as it is, or translated for `game` ({ prefix, version }).
function EnginePart.load(path, game)
  if not game then return assert(loadfile(path)) end
  local file = assert(io.open(path))
  local source = file:read("*a")
  file:close()
  return assert(loadstring(EnginePart.translate(source, game.prefix, game.version), "@" .. path))
end

-- The test's stops, in order: { id = , run = function(game) }.
function EnginePart.stops(path, menuRows, game)
  local chunk = EnginePart.load(path, game)
  setfenv(chunk, EnginePart.globals(menuRows))
  local stops = upvalue(chunk(), "BEATS")
  assert(type(stops) == "table" and stops[1], path .. ": no list of stops (BEATS); did the engine change its tests?")
  assert(stops[1].id == "start", path .. ": its first stop is " .. tostring(stops[1].id) .. ", not \"start\"")
  return stops
end

local function partyRows() return require("src.ui.game3.party_menu").ACTIONS end

-- A helper of the test's own, by its name: `stop` is one that uses it.
function EnginePart.tool(path, stop, name, game)
  for _, one in ipairs(EnginePart.stops(path, partyRows, game)) do
    if one.id == stop then return assert(upvalue(one.run, name), path .. ": no " .. name .. " in " .. stop) end
  end
  error(path .. ": no stop " .. stop)
end

return EnginePart
