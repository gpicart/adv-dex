-- The engine's own story tests, as the bot reads them: a new engine that
-- moves a stop or renames their list is caught here, without a ROM.
local t = dofile("tools/story/tests/kit.lua").new()
local EnginePart = require("tools.story.engine_part")
local Route = require("tools.story.route")
local story = require("tools.story.emerald")
local ENGINE = (os.getenv("ENGINE") or ".upstream") .. "/"

local rows = { "SUMMARY", { action = "FLY" }, { label = "RELEARN" } }
local globals = EnginePart.globals(function() return rows end)
local names = {}
for _, name in globals.ipairs(rows) do names[#names + 1] = name end
t.equal(table.concat(names, " "), "SUMMARY FLY RELEARN", "the menu's rows read as names")
t.equal(globals.table.concat(rows, ","), "SUMMARY,FLY,RELEARN", "joined too")
t.equal(globals.table.concat({ "a", "b" }, "-"), "a-b", "any other list as always")
t.equal(globals.table.insert, table.insert, "the rest of table is there")

package.preload["tests.drivers.util"] = function() return {} end
package.preload[story.helper] = function() return { new = function() return {} end } end
local parts = {}
for i, part in ipairs(story.parts) do parts[i] = EnginePart.stops(ENGINE .. part.file, function() end) end
local stops = Route.join({ id = "opening" }, parts)
local ids = " " .. table.concat(Route.ids(stops), " ") .. " "
t.check(#stops > 60, "the whole story is there: " .. #stops .. " stops")
for _, id in ipairs({ "roxanne", "wattson", "norman", "juan", "champion", "hall_of_fame", "post_game" }) do
  t.check(ids:find(" " .. id .. " ", 1, true), "no stop called " .. id)
end
for id in pairs(story.unsaved) do t.check(ids:find(" " .. id .. " ", 1, true), "unsaved stop " .. id .. " is gone") end
local opening = io.open(ENGINE .. story.opening)
t.check(opening, "the opening is there")
t.finish()
