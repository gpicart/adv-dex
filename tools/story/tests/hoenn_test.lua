-- Ruby and Sapphire's route, as far as it can be read without a ROM: its
-- maps carry the game's prefix, and the engine's tests still have the
-- helpers the route borrows.
local t = dofile("tools/story/tests/kit.lua").new()
local EnginePart = require("tools.story.engine_part")
local ENGINE = (os.getenv("ENGINE") or ".upstream") .. "/"

local source = 'S.travel(game, { "EM_ROUTE101" }) os.getenv("EM_STORY_FROM") f("EventScript_RockSmash", "emerald")'
t.equal(EnginePart.translate(source, "RU", "ruby"),
  'S.travel(game, { "RU_ROUTE101" }) os.getenv("EM_STORY_FROM") f("S_BreakableRock", "ruby")', "asks Ruby")

package.preload["tests.drivers.util"] = function() return {} end
package.preload["tests.drivers.em_story_util"] = function() return { new = function() return {} end } end
package.preload["src.ui.game3.party_menu"] = function() return {} end
local BORROWED = {
  { 2, "winona", "gateSolve" },
  { 3, "magma_hideout", "fly" },
  { 3, "seafloor_cavern", "diveNear" },
  { 3, "seafloor_cavern", "emerge" },
  { 3, "seafloor_cavern", "seek" },
  { 3, "juan", "icePath" },
  { 4, "victory_road", "toWarp" },
}
for _, one in ipairs(BORROWED) do
  local path = ("%stests/drivers/em_story_seg%d.lua"):format(ENGINE, one[1])
  local found = EnginePart.tool(path, one[2], one[3], { prefix = "SA", version = "sapphire" })
  t.equal(type(found), "function", one[3] .. " is there")
end

local stub = setmetatable({}, { __index = function() return function() end end })
for _, name in ipairs({ "helper", "steps" }) do
  package.preload["tools.story.hoenn." .. name] = function() return stub end
end
local ruby, sapphire = require("tools.story.ruby"), require("tools.story.sapphire")
t.equal(ruby.marts[1] .. " " .. sapphire.marts[1], "RU_RUSTBORO_CITY_MART SA_RUSTBORO_CITY_MART", "each game's marts")
local last = sapphire.parts[#sapphire.parts]
t.equal(last.town, "SA_SOOTOPOLIS_CITY", "and towns")
t.equal(last.through.SA_SOOTOPOLIS_CITY_GYM_B1F, "SA_SOOTOPOLIS_CITY_GYM_1F", "and the floor on the way out")
t.equal(last.stops[#last.stops].id, "hall_of_fame", "to the Hall of Fame")
t.finish()
