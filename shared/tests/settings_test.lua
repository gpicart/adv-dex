-- The options of the pack's mods and their save buckets (shared/Settings.lua):
-- run from the repository's root with luajit shared/tests/settings_test.lua.
package.path = "./?.lua;" .. package.path
local Shared = require("shared.Settings")
local Mods = require("shared.tests.mods")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

local rows, labels = Mods.rows(), {}
for i, row in ipairs(rows) do
  labels[i] = row.label
  check(row.place == i, row.key .. " has the place " .. i)
end
local Settings = Shared.new(rows)
check(table.concat(labels, ",") == "WILD,TIME OF DAY,TRADE EVOS,SHINY ODDS,DEXNAV,DEXNAV CALL,DEXNAV CHAIN,DEX STYLE",
  "rows in order: " .. table.concat(labels, ","))

local s = Kit.bucket()
local want = { wild = "region", timeOfDay = "on", tradeEvos = "on", shinyOdds = "512", dexnav = "on", dexnavCall = "on",
  dexnavChain = "on", dexStyle = "device" }
for key, value in pairs(Settings.all(s)) do check(value == want[key], key .. " defaults to " .. tostring(want[key])) end
check(next(s.data) == nil, "reading never writes the save")

-- Every label fits both columns of the three OPTIONS screens.
for _, row in ipairs(Settings.ROWS) do
  check(#row.label <= 13, row.key .. " label fits")
  for _, pair in ipairs(row.values) do check(#pair[2] <= 9, row.key .. " value " .. pair[2] .. " fits") end
end

-- SHINY ODDS: GAME, the twelve halves from 1/4096 to 1/2, ALWAYS.
local shiny = {}
for _, pair in ipairs(Settings.byKey.shinyOdds.values) do shiny[#shiny + 1] = pair[1] .. "=" .. pair[2] end
check(table.concat(shiny, " ") == "game=GAME 4096=1/4096 2048=1/2048 1024=1/1024 512=1/512 256=1/256 128=1/128 "
  .. "64=1/64 32=1/32 16=1/16 8=1/8 4=1/4 2=1/2 1=ALWAYS", "SHINY ODDS values: " .. table.concat(shiny, " "))

-- RIGHT and LEFT go round.
Settings.step(s, "wild", 1)
check(Settings.get(s, "wild") == "national", "RIGHT: REGION -> NATIONAL")
Settings.step(s, "wild", 1)
check(Settings.get(s, "wild") == "game", "RIGHT: NATIONAL -> GAME")
Settings.step(s, "wild", -1)
check(Settings.label(s, "wild") == "NATIONAL", "LEFT: GAME -> NATIONAL")
Settings.step(s, "shinyOdds", 1)
check(Settings.label(s, "shinyOdds") == "1/256", "RIGHT: 1/512 -> 1/256")
check(s.data["option.shinyOdds"] == "256", "stored under option.shinyOdds")

-- A value the mod does not know reads as the default.
local bad = Kit.bucket()
bad.data["option.wild"] = "galaxy"
bad.data["option.shinyOdds"] = 7
check(Settings.get(bad, "wild") == "region", "unknown WILD reads REGION")
check(Settings.get(bad, "shinyOdds") == "512", "a number reads as the default")
check(Settings.get(nil, "wild") == "region", "no save: defaults")
check(not pcall(Settings.get, s, "nope"), "unknown key refused")
check(not pcall(Settings.set, s, "wild", "galaxy"), "unknown value refused")

-- What another mod reads.
local exports, own = {}, Kit.bucket()
Settings.export(exports, own)
exports.setOption("wild", "game")
check(exports.option("wild") == "game" and exports.options().wild == "game" and own.data["option.wild"] == "game",
  "set and read through the exports")
t.finish()
