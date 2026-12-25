-- The options (docs/dev/dex-plan.md, "Options").
--
-- Each one is kept per save, in the mod's save bucket (`mod.save`), so every
-- playthrough has its own.  The values are plain strings; an unknown or
-- missing value reads as the option's default, so an old or edited save
-- never breaks the game.
--
-- Pure Lua: no engine module.  `store` is anything with
-- `get(self, key, default)` and `set(self, key, value)` (mod.save).
local Settings = {}

local OFF_ON = { { "off", "OFF" }, { "on", "ON" } }

-- GAME, 1/4096, 1/2048 ... 1/2, ALWAYS: stored as "game", "4096" ... "2",
-- "1" (the one in how many).
local function shinyValues()
  local out = { { "game", "GAME" } }
  local n = 4096
  while n >= 2 do
    out[#out + 1] = { tostring(n), "1/" .. n }
    n = n / 2
  end
  out[#out + 1] = { "1", "ALWAYS" }
  return out
end

-- In the order the ADVANCE DEX page shows them.  `values` pairs a stored
-- value with the label the page shows; the first is the default unless
-- `default` names another.
Settings.ROWS = {
  { key = "wild", label = "WILD", default = "region",
    values = { { "game", "GAME" }, { "region", "REGION" }, { "national", "NATIONAL" } } },
  { key = "timeOfDay", label = "TIME OF DAY", default = "on", values = OFF_ON },
  { key = "tradeEvos", label = "TRADE EVOS", default = "on", values = OFF_ON },
  { key = "shinyOdds", label = "SHINY ODDS", default = "512", values = shinyValues() },
  { key = "dexnav", label = "DEXNAV", default = "on", values = OFF_ON },
  { key = "dexnavCall", label = "DEXNAV CALL", default = "on", values = OFF_ON },
  { key = "dexnavChain", label = "DEXNAV CHAIN", default = "on", values = OFF_ON },
  { key = "dexStyle", label = "DEX STYLE", default = "device",
    values = { { "game", "GAME" }, { "device", "DEVICE" }, { "notebook", "NOTEBOOK" }, { "dark", "DARK" } } },
}

-- The save bucket's keys are prefixed, so later parts of the mod can keep
-- their own state in the same bucket without a clash.
Settings.PREFIX = "option."

local byKey = {}
for _, row in ipairs(Settings.ROWS) do
  row.default = row.default or row.values[1][1]
  byKey[row.key] = row
end
Settings.byKey = byKey

local function indexOf(row, value)
  for i, pair in ipairs(row.values) do
    if pair[1] == value then return i end
  end
  return nil
end

-- The option's value as the mod reads it: always one of its values.
function Settings.get(store, key)
  local row = assert(byKey[key], "no Advance Dex option " .. tostring(key))
  local value = store and store:get(Settings.PREFIX .. key, nil)
  if indexOf(row, value) then return value end
  return row.default
end

function Settings.set(store, key, value)
  local row = assert(byKey[key], "no Advance Dex option " .. tostring(key))
  assert(indexOf(row, value), "no value " .. tostring(value) .. " for " .. key)
  store:set(Settings.PREFIX .. key, value)
end

function Settings.label(store, key)
  local row = byKey[key]
  return row.values[indexOf(row, Settings.get(store, key))][2]
end

-- LEFT (dir -1) and RIGHT (dir 1) on a row: the values go round.
-- `allowed(key, value)`, when given, says which ones the save has.
function Settings.step(store, key, dir, allowed)
  local row = byKey[key]
  local n = #row.values
  local i = indexOf(row, Settings.get(store, key))
  repeat
    i = (i - 1 + ((dir and dir < 0) and -1 or 1)) % n + 1
  until not allowed or allowed(key, row.values[i][1])
  Settings.set(store, key, row.values[i][1])
  return true
end

-- Every option's value, for the other parts of the mod.
function Settings.all(store)
  local out = {}
  for _, row in ipairs(Settings.ROWS) do out[row.key] = Settings.get(store, row.key) end
  return out
end

return Settings
