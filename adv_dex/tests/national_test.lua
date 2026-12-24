-- NATIONAL's Pokedex and the evolution items on sale, with the engine's
-- modules stood in for: run from the repository's root with
-- luajit adv_dex/tests/national_test.lua.
package.path = "./?.lua;" .. package.path
local NationalDex = require("adv_dex.src.NationalDex")
local EvoShop = require("adv_dex.src.EvoShop")
local t = require("adv_dex.tests.kit").new()
local check = t.check

local on = true
local Dex = { nationalEnabled = function() return false end }
local PokedexData = { isNationalUnlocked = function() return false end }
local function ask() return Dex.nationalEnabled(), PokedexData.isNationalUnlocked() end
local engine = {
  Dex = Dex, PokedexData = PokedexData,
  Evolution = { nationalAllows = function(target) return target <= 151 end },
  HoennDex = { show = ask, showCaughtMon = ask },
  KantoDex = { show = ask, showRegistration = ask, handleInput = function() error("broken") end, draw = ask },
  Summary = { dexNumber = ask }, RubySummary = { draw = ask },
}
NationalDex.install(engine, function() return on end)
local function both(a, b) return a and b end
check(both(engine.HoennDex.show()) and both(engine.KantoDex.draw()) and both(engine.Summary.dexNumber()),
  "the screens see the National Pokedex")
check(not both(ask()), "nobody else does")
check(not pcall(engine.KantoDex.handleInput) and not both(ask()), "nor after a screen that fails")
check(engine.Evolution.nationalAllows(169), "evolutions past 151")
on = false
check(not both(engine.HoennDex.show()) and not engine.Evolution.nationalAllows(169), "off: the game's answers")

local vitamins, potions = { 64, 67, 65, 70, 66, 63 }, { 13, 22 }
local id = "emerald"
local Marts = { itemsFor = function(key) return key == "v" and vitamins or key == "p" and potions or nil end }
on = true
EvoShop.install({ Marts = Marts, Profile = { active = function() return { id = id } end } }, function() return on end)
check(#Marts.itemsFor("v") == 18 and #vitamins == 6, "Hoenn: twelve more, and the game's list untouched")
check(Marts.itemsFor("p") == potions and Marts.itemsFor("x") == nil, "the other clerks as they were")
id = "firered"
check(#Marts.itemsFor("v") == 14, "Kanto: without the stones Celadon already sells")
on = false
check(Marts.itemsFor("v") == vitamins, "off: the game's list")

t.finish()
