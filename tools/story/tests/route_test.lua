-- The list of stops, and which of them a run plays.
local t = dofile("tools/story/tests/kit.lua").new()
local Route = require("tools.story.route")

local function part(...)
  local list = { { id = "start" } }
  for _, id in ipairs({ ... }) do list[#list + 1] = { id = id } end
  return list
end

local stops = Route.join({ id = "opening" }, { part("woods", "roxanne"), part("league", "title") })
t.equal(table.concat(Route.ids(stops), " "), "opening woods roxanne league title", "the parts' own starts are left out")
t.equal(stops[2].enters, 1, "the first part is entered at its first stop")
t.equal(stops[3].enters, nil, "and not at the second")
t.equal(stops[4].enters, 2, "the second part is entered at its first stop")
t.equal(stops[5].part, 2, "a stop knows its part")

local function range(from, to) return Route.range(stops, from, to, { league = true }) end
local first, last = range()
t.equal(first .. "-" .. last, "1-5", "the whole story by default")
first, last = range("", "")
t.equal(first .. "-" .. last, "1-5", "empty names are the default too")
first, last = range("woods", "roxanne")
t.equal(first .. "-" .. last, "2-3", "from one stop to another")
t.raises(function() range("brock") end, "opening woods roxanne", "a wrong name lists the stops")
t.raises(function() range("roxanne", "woods") end, "comes after", "the end cannot come first")
t.raises(function() range("title") end, "nothing is saved after league", "no start where nothing was saved")
t.raises(function() Route.join({ id = "opening" }, { part("woods"), part("woods") }) end, "two stops", "a name twice")
t.finish()
