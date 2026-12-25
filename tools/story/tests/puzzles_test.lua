-- The routes' pieces that need no game: boulders and arrow floors.
local t = dofile("tools/story/tests/kit.lua").new()
local Boulders = require("tools.story.boulders")

-- A floor drawn with # walls: free(x, y, tx, ty) as the bot gives it.
local function floor(...)
  local rows = { ... }
  return function(_, _, x, y)
    local cell = rows[y + 1] and rows[y + 1]:sub(x + 1, x + 1) or ""
    return cell == "."
  end
end

local function told(pushes)
  local out = {}
  for _, push in ipairs(pushes) do out[#out + 1] = ("%s from %d,%d"):format(push.dir, push.x, push.y) end
  return table.concat(out, ", ")
end

local room = floor("#######", "#.....#", "#.....#", "#.....#", "#######")
t.equal(told(Boulders.solve({ 2, 2 }, { 1, 2 }, { 4, 2 }, room)), "right from 1,2, right from 2,2", "straight on")
t.equal(told(Boulders.solve({ 2, 2 }, { 1, 2 }, { 3, 1 }, room)):match("right from 1,2") ~= nil, true,
  "round the boulder to push it the other way")
t.equal(Boulders.solve({ 1, 1 }, { 3, 3 }, { 3, 1 }, room), nil, "a boulder in a corner stays there")
local corridor = floor("######", "#....#", "######")
t.equal(Boulders.solve({ 3, 1 }, { 1, 1 }, { 2, 1 }, corridor), nil, "nobody walks through the boulder")

t.equal(Boulders.open({ { 2, 1 } }, { 1, 1 }, { 4, 1 }, corridor), nil, "a boulder shuts a corridor for good")
local rows = floor("#######", "#..#..#", "#.....#", "#..#..#", "#######")
t.equal(told(Boulders.open({ { 3, 2 } }, { 1, 2 }, { 5, 1 }, rows)), "right from 2,2, right from 3,2", "out of the way")
t.equal(Boulders.open({ { 2, 1 }, { 3, 1 } }, { 1, 1 }, { 4, 1 }, corridor), nil, "two in a row do not move")

local Spinners = require("tools.story.spinners")
local arrows, stop = { ["1,1"] = "right", ["3,1"] = "down" }, { ["3,3"] = true }
local function turn(x, y) return arrows[x .. "," .. y] end
local function stops(x, y) return stop[x .. "," .. y] == true end
local function free() return true end
local x, y = Spinners.slide(1, 1, turn, stops, free)
t.equal(x .. "," .. y, "3,3", "from one arrow to the next, until the stop")
x, y = Spinners.slide(1, 1, turn, stops, function(_, _, tx) return tx < 3 end)
t.equal(x .. "," .. y, "2,1", "or until something is in the way")
t.finish()
