-- The town's clerk sells its gym's new TMs, and the tutors are at their posts.
local Shop = require("tools.story.shop")
local Movesets = {}

local function sold(machines, items, badge)
  local due, there = 0, 0
  for number, machine in pairs(machines) do
    if type(machine) == "table" and machine.badge == badge then
      due = due + 1
      if Shop.sells(items, tonumber(number)) then there = there + 1 end
    end
  end
  return there, due
end

function Movesets.mart(t, own, badges)
  local map = t.places.marts[badges]
  if not map then return end
  local there, due = sold(own.machines, Shop.items(t, map, 0), badges)
  t:check(due > 0 and there == due, ("%s: %d of the gym's %d new TMs"):format(map, there, due))
end

function Movesets.tutor(t, own, map)
  local Choice = require("src.ui.game3.choice")
  local place = assert(own.Tutors.at(map), "no tutor's place in " .. map)
  -- At the League the floor below them is open; at the centers, a table.
  local below = map:find("LEAGUE") ~= nil
  t:go(map, place[2] - (below and 0 or 1), place[3] + (below and 1 or 0), below and "up" or "right")
  local asked = t:pressUntil("a", function() return Choice.active end)
  local rows, due = asked and #Choice.options or 0, #own.Tutors.ROWS[place[1]].moves + 1
  t:check(rows == due, ("%s: the tutor offers %d rows, %d due"):format(map, rows, due))
  t:press("b", 30, 20)
end

function Movesets.visit(t, own, badges)
  if not own.newMoves() then return end
  Movesets.mart(t, own, badges)
  for _, map in ipairs(t.places.tutors[badges] or {}) do Movesets.tutor(t, own, map) end
end

return Movesets
