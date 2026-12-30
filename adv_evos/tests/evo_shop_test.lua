-- The evolution items on sale, with the engine's modules stood in for: run
-- from the repository's root with luajit adv_evos/tests/evo_shop_test.lua.
package.path = "./?.lua;" .. package.path
local EvoShop = require("adv_evos.src.EvoShop")
local t = require("shared.tests.kit").new()
local check = t.check

local vitamins, potions = { 64, 67, 65, 70, 66, 63 }, { 13, 22 }
local id, johto, clerks = "hoenn", false, {}
local posters = { 62, 63, 64, 65, 66, 67, 68, 69, 70 }
local Marts = { itemsFor = function(key)
  if key == "d" then return posters, { items = posters, martType = "DECOR2" } end
  return key == "v" and vitamins or key == "p" and potions or nil
end }
local on = true
EvoShop.install({
  Marts = Marts, Map = {}, regions = {
    of = function() return id and { id = id } end, drawn = function(name) return johto and name == "johto" end,
  }, hasStoneClerk = function(region) return clerks[region] == true end,
}, function() return on end)
check(#Marts.itemsFor("v") == 18 and #vitamins == 6, "Hoenn: twelve more, and the game's list untouched")
check(Marts.itemsFor("p") == potions and Marts.itemsFor("x") == nil, "the other clerks as they were")
check(Marts.itemsFor("d") == posters, "decorations with the numbers of the vitamins are no vitamins")
id = "kanto"
check(#Marts.itemsFor("v") == 14, "Kanto: without the stones Celadon already sells")
id = nil
check(#Marts.itemsFor("v") == 18, "a region nobody says: all of them")
johto, clerks = true, { johto = true, hoenn = true }
check(#Marts.itemsFor("v") == 12, "Johto: without the six stones, which have their own clerk")
id = "hoenn"
check(#Marts.itemsFor("v") == 12, "Hoenn: the same, beside A Tale Across the Sea")
id = "kanto"
check(#Marts.itemsFor("v") == 14, "and Kanto as it was")
on = false
check(Marts.itemsFor("v") == vitamins, "off: the game's list")

t.finish()
