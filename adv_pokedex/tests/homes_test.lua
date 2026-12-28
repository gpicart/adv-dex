-- Who gives the Pokedex's models in each region (src/dex/Homes.lua): run from
-- the repository's root with luajit adv_pokedex/tests/homes_test.lua.
package.path = "./?.lua;" .. package.path
local Homes = require("adv_pokedex.src.dex.Homes")
local t = require("shared.tests.kit").new()
local check = t.check

local Story = { of = function(env, _, id)
  return setmetatable({ region = id, state = function() return id == "hoenn" and { badges = 3 } or nil end,
    mapId = function(name) return "EM_" .. name end,
    flagId = function(name) return name end }, { __index = env })
end }
local johto
local regions = {
  list = function() return { { id = "hoenn" } } end,
  drawnRow = function(id) return id == "johto" and johto or nil end,
}
local env = { state = function() return { badges = 5 } end, has = function() return "bag" end }
local homes = Homes.new(Story, env, regions)

local state = homes.hoenn.state()
check(state.badges == 5 and state.own == 3, "every region's badges, and its own")
check(homes.hoenn.badgeFlag(4) == "FLAG_BADGE04_GET", "a badge's flag")
check(homes.hoenn.professor().name == "BIRCH"
  and homes.hoenn.professor().map == "EM_LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB", "its professor, on the game's map")
check(homes.kanto.state() == nil and homes.johto.state() == nil, "nothing in the regions that are not there")
check(Homes.here(homes, regions) == homes.hoenn, "the player's region")

johto = { id = "johto", badges = function() return 2 end, here = function() return true end }
check(homes.johto.state() == nil and Homes.here(homes, regions) == homes.hoenn,
  "a Johto that does not say who gives there has nobody")
johto.badgeFlag = function(number) return 900 + number end
johto.professor = { name = "ELM", map = "JO_ELMS_LAB", localId = 1 }
state = homes.johto.state()
check(state.badges == 5 and state.own == 2, "Johto's badges")
check(homes.johto.badgeFlag(8) == 908 and homes.johto.professor().name == "ELM", "its leaders and its professor")
check(homes.johto.has() == "bag" and homes.johto.region == "johto", "and the same bag")
check(Homes.here(homes, regions) == homes.johto, "in Johto, Johto's")
johto.here = function() return false end
check(Homes.here(homes, regions) == homes.hoenn, "and elsewhere, the other")
t.finish()
