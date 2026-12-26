-- NATIONAL's Pokedex, with the engine's modules stood in for: run from the repository's root with
-- luajit adv_wild/tests/national_test.lua.
package.path = "./?.lua;" .. package.path
local NationalDex = require("adv_wild.src.NationalDex")
local t = require("shared.tests.kit").new()
local check = t.check

local on = true
local Dex = { nationalEnabled = function() return false end }
local PokedexData = { isNationalUnlocked = function() return false end }
local function both(a, b) return a and b end
local function ask() return Dex.nationalEnabled(), PokedexData.isNationalUnlocked() end
local engine = {
  Dex = Dex, PokedexData = PokedexData,
  Evolution = { nationalAllows = function(target) return target <= 151 end },
  HoennDex = { show = ask, showCaughtMon = ask },
  KantoDex = { show = ask, showRegistration = ask, handleInput = function() error("broken") end, draw = ask },
  Summary = { dexNumber = ask }, RubySummary = { draw = ask },
}
Dex.registerEncounter, Dex.registerCapture = ask, ask
NationalDex.install(engine, function() return on end)
check(both(engine.HoennDex.show()) and both(engine.KantoDex.draw()) and both(engine.Summary.dexNumber()),
  "the screens see the National Pokedex")
check(both(Dex.registerEncounter()) and both(Dex.registerCapture()), "and one met or caught is written down")
check(not both(ask()), "nobody else does")
check(not pcall(engine.KantoDex.handleInput) and not both(ask()), "nor after a screen that fails")
check(engine.Evolution.nationalAllows(169), "evolutions past 151")
on = false
check(not both(engine.HoennDex.show()) and not engine.Evolution.nationalAllows(169), "off: the game's answers")

t.finish()
