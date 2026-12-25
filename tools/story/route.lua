-- A game's story as one list of stops, and which of them a run plays.
local Route = {}

-- `parts` are the lists of stops of each part.  A "start" of its own (the
-- engine's tests have one) is left out.  The first stop of a part carries the part's number in
-- `enters`: the bot is handed over there.
function Route.join(opening, parts)
  local stops = { opening }
  local seen = { [opening.id] = true }
  for number, list in ipairs(parts) do
    local first = list[1].id == "start" and 2 or 1
    for i = first, #list do
      local id = list[i].id
      assert(not seen[id], "two stops are called " .. id)
      seen[id] = true
      stops[#stops + 1] = { id = id, run = list[i].run, enters = i == first and number or nil, part = number }
    end
  end
  return stops
end

function Route.ids(stops)
  local out = {}
  for i, stop in ipairs(stops) do out[i] = stop.id end
  return out
end

local function position(stops, id, default)
  if not id or id == "" then return default end
  for i, stop in ipairs(stops) do
    if stop.id == id then return i end
  end
  error("no stop called " .. id .. "; they are: " .. table.concat(Route.ids(stops), " "), 0)
end

-- First and last stop of the run, by name; empty means the whole story.
-- `unsaved` are the stops with no save after them to go on from.
function Route.range(stops, from, to, unsaved)
  local first, last = position(stops, from, 1), position(stops, to, #stops)
  if first > last then error(from .. " comes after " .. to, 0) end
  local before = stops[first - 1]
  if before and unsaved[before.id] then
    error("cannot start at " .. from .. ": nothing is saved after " .. before.id, 0)
  end
  return first, last
end

return Route
