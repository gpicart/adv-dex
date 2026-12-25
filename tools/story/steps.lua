-- What the stops we write ourselves are made of.  Each step does one thing
-- the way a player would, and stops the run with a clear line when it cannot.
local U = require("tests.drivers.util")
local Boulders = require("tools.story.boulders")
local Steps = { PATIENCE = 30000 }

-- The engine's helper for the region played, and what its map names start with.
local S, PREFIX

function Steps.of(helper, prefix)
  S, PREFIX = helper, prefix
  return Steps
end

function Steps.map(name) return PREFIX .. name end

local function here()
  local player = require("src.core.game3.player")
  return ("%s %s,%s"):format(tostring(S.mapNow()), tostring(player.cellX), tostring(player.cellY))
end

function Steps.must(ok, what)
  return ok or error(("could not %s, at %s, script %s"):format(what, here(), S.vmWhere()), 0)
end

-- Answers the questions in order; once the list ends, the last one repeats.
local function answering(answers)
  local n = 0
  return function()
    n = math.min(n + 1, #answers)
    return answers[n]
  end
end

local function settling(answers)
  return { limit = Steps.PATIENCE, choice = answers and answering(answers) or nil }
end

-- How to walk about a map: round its doors and pads, but for the one at x, y.
local function walking(game, answers, x, y)
  local avoid = {}
  for _, warp in ipairs(game.data.maps[S.mapNow()].warps or {}) do avoid[warp.x .. "," .. warp.y] = true end
  if x then avoid[x .. "," .. y] = nil end
  return { settle = settling(answers), avoid = avoid }
end

-- Lets scripts, battles and lines play until the player can move again.
function Steps.settle(game, answers)
  Steps.must(S.settle(game, settling(answers)), "get control back")
end

-- "MT_MOON_B1F#7": into that map by its seventh door, for floors whose doors
-- do not all meet; without a number any way in will do.
local function entry(game, name)
  local map, door = name:match("^([%w_]+)#(%d+)$")
  map = PREFIX .. (map or name)
  if not door then return map, {} end
  local warp = assert(game.data.maps[map].warps[tonumber(door)], name)
  return map, { door = tonumber(door), arrive = { warp.x, warp.y } }
end

-- A pad to another corner of the same map: the one that leads to `door`.
local function pad(game, map, door)
  local warps, target = game.data.maps[map].warps, nil
  for _, warp in ipairs(warps) do
    if tonumber(warp.destWarp) == door and warp.destMap == map then target = warp end
  end
  Steps.must(target, "find the pad to door " .. door)
  local opts = walking(game, nil, target.x, target.y)
  opts.goalBlocked = true
  S.goTo(game, { target.x, target.y }, opts)
  Steps.settle(game)
  local player, to = require("src.core.game3.player"), warps[door]
  -- A mat lets out who walks on past it.
  if player.cellX == target.x and player.cellY == target.y then S.step(game, "down") end
  Steps.settle(game)
  return math.abs(player.cellX - to.x) + math.abs(player.cellY - to.y) <= 1
end

-- Off the pad it came by, which only works when stepped on again.
local function stepOff(game)
  local player = require("src.core.game3.player")
  local x0, y0 = player.cellX, player.cellY
  S.goTo(game, function(x, y) return math.abs(x - x0) + math.abs(y - y0) == 1 end, walking(game))
end

local function goOne(game, name)
  local map, opts = entry(game, name)
  if map == S.mapNow() and opts.door then return pad(game, map, opts.door) end
  local how = { settle = settling(), avoidWarps = true }
  for _ = 1, 2 do
    if S.travel(game, { { map, arrive = opts.arrive } }, how) and S.mapNow() == map then return true end
    stepOff(game)
  end
  return false
end

-- Walks from map to map; the names go without their prefix.
function Steps.go(game, ...)
  for _, name in ipairs({ ... }) do Steps.must(goOne(game, name), "walk to " .. name) end
end

-- Out through `door`, where a scene takes over and leaves the player in `to`.
function Steps.carried(game, door, to)
  S.exitTo(game, PREFIX .. door, { settle = settling(), avoidWarps = true })
  Steps.settle(game)
  Steps.must(S.mapNow() == PREFIX .. to, "be carried to " .. to)
end

function Steps.reached(map) S.d.check(S.mapNow() == Steps.map(map), "taken to " .. map) end

function Steps.at(game, x, y)
  local map = S.mapNow()
  local ok = S.goTo(game, { x, y }, walking(game, nil, x, y))
  Steps.settle(game)
  Steps.must(ok or S.mapNow() ~= map or S.busy() == false, ("reach %d,%d"):format(x, y))
end

-- Talks to a person or takes what lies there, by its number on the map.  It
-- is looked for again if that fails: just after a save is read the map's
-- people are made twice.
function Steps.talk(game, id, answers)
  local function try() return S.talkTo(game, Steps.must(S.object(id), "find object " .. id), walking(game, answers)) end
  Steps.must(try() or try(), "talk to object " .. id)
  Steps.settle(game, answers)
end

-- Takes what lies at x, y.
function Steps.pick(game, x, y)
  local ball = Steps.must(require("src.core.game3.objects").at(x, y), ("find what lies at %d,%d"):format(x, y))
  Steps.talk(game, ball.localId)
end

-- Over the map's edge at x, y.  Steps.go turns back when it lands in a
-- corner shut by a tree; this stays there, to cut it.
function Steps.cross(game, x, y, direction, map)
  Steps.at(game, x, y)
  S.step(game, direction)
  Steps.settle(game)
  Steps.must(S.mapNow() == PREFIX .. map, "cross to " .. map)
end

local function standing(id)
  local object = S.object(id)
  return object and object.visible and not object.hidden
end

-- Cuts the tree (or smashes the rock) with that number, if it is there.
function Steps.clear(game, id)
  if standing(id) then Steps.talk(game, id) end
  Steps.must(not standing(id), "clear the way of object " .. id)
end

-- The floor as it is without that boulder; nobody walks over a door.
local function floorWithout(game, boulder, doors)
  local Collision = require("src.core.game3.collision")
  local x0, y0 = boulder.cellX, boulder.cellY
  return function(x, y, tx, ty, dir)
    if doors[tx .. "," .. ty] then return false end
    if Collision.ledgeLanding(game, x, y, dir) then return false end
    local ok, why = Collision.canEnter(game, tx, ty, { fromX = x, fromY = y, dir = dir,
      elevation = Collision.elevationAt(x, y) })
    return ok or (why == "entity" and tx == x0 and ty == y0)
  end
end

-- One push, tried again when a wild Pokemon comes in between.
local function pushOnce(game, id, push, way)
  local boulder = S.object(id)
  local x0, y0 = boulder.cellX, boulder.cellY
  for _ = 1, 4 do
    S.goTo(game, { push.x, push.y }, way)
    S.face(game, push.dir)
    U.hold(game, push.dir, 20)
    U.wait(40)
    Steps.settle(game)
    if boulder.cellX ~= x0 or boulder.cellY ~= y0 or not standing(id) then return true end
  end
  return false
end

-- Pushes the boulder with that number to x, y.  `mat` is a door that may be
-- stepped on: a mat only lets out who walks on past it.
function Steps.push(game, id, x, y, mat)
  local boulder, player = Steps.must(S.object(id), "find boulder " .. id), require("src.core.game3.player")
  local way = mat and walking(game, nil, mat[1], mat[2]) or walking(game)
  Steps.talk(game, id)
  local path = Boulders.solve({ boulder.cellX, boulder.cellY }, { player.cellX, player.cellY }, { x, y },
    floorWithout(game, boulder, way.avoid))
  Steps.must(path, ("see a way to push boulder %d to %d,%d"):format(id, x, y))
  for _, push in ipairs(path) do Steps.must(pushOnce(game, id, push, way), "push boulder " .. id) end
end

local function boulders(script)
  local Objects, labels = require("src.core.game3.objects"), require("src.core.game3.scripting.space").bundle.labels
  local out = {}
  for _, id in ipairs(Objects.listActive()) do
    local object = Objects.find(id)
    if standing(id) and object.scriptKey == labels[script] then out[#out + 1] = object end
  end
  return out
end

local function floorUnder(game, objects, doors)
  local at, floors = {}, {}
  for i, object in ipairs(objects) do
    at[object.cellX .. "," .. object.cellY] = i
    floors[i] = floorWithout(game, object, doors)
  end
  -- Asked thousands of times, and the floor does not change.
  local known = {}
  return function(x, y, tx, ty, dir)
    local cell, key = tx .. "," .. ty, tx .. "," .. ty .. dir
    if known[key] == nil then known[key] = floors[at[cell] or 1](x, y, tx, ty, dir) and true or false end
    return known[key]
  end
end

-- Pushes the room's boulders (those of that script) until x, y can be
-- walked to.
function Steps.open(game, script, x, y)
  local Objects, player = require("src.core.game3.objects"), require("src.core.game3.player")
  local objects, way, cells = boulders(script), walking(game), {}
  for i, object in ipairs(objects) do cells[i] = { object.cellX, object.cellY } end
  local path = Boulders.open(cells, { player.cellX, player.cellY }, { x, y }, floorUnder(game, objects, way.avoid))
  Steps.must(path, ("see a way through the boulders to %d,%d"):format(x, y))
  for i, push in ipairs(path) do
    S.goTo(game, { push.x, push.y }, way)
    local dx = push.dir == "left" and -1 or push.dir == "right" and 1 or 0
    local dy = push.dir == "up" and -1 or push.dir == "down" and 1 or 0
    local boulder = Steps.must(Objects.at(push.x + dx, push.y + dy), "find the boulder to push")
    if i == 1 then Steps.talk(game, boulder.localId) end
    Steps.must(pushOnce(game, boulder.localId, push, way), "push boulder " .. boulder.localId)
  end
end

-- A lift: its panel at x, y, the floor by its label, and out to `map`.
function Steps.lift(game, x, y, floor, map)
  Steps.press(game, x, y, { floor })
  local warps = game.data.maps[S.mapNow()].warps
  local door = warps[#warps]
  S.goTo(game, { door.x, door.y }, walking(game, nil, door.x, door.y))
  if S.mapNow() ~= PREFIX .. map then S.step(game, "down") end
  Steps.settle(game)
  Steps.must(S.mapNow() == PREFIX .. map, "ride the lift to " .. floor)
end

-- Presses A in front of a cell: signs, machines, doors.  From below when it
-- can: most of them answer to that side only.
function Steps.press(game, x, y, answers)
  local below = S.goTo(game, { x, y + 1 }, walking(game))
  if below then
    Steps.settle(game)
    S.face(game, "up")
    U.tap(game, "a")
    U.wait(4)
  end
  Steps.must(below or S.talkAt(game, x, y, walking(game)), ("stand by %d,%d"):format(x, y))
  U.wait(10)
  Steps.settle(game, answers)
end

-- Presses A while the screen `isOpen` says is up; true once it has closed.
function Steps.sitThrough(game, isOpen)
  for _ = 1, 40000 do
    if not isOpen() then return true end
    U.tap(game, "a")
    U.wait(5)
  end
  return false
end

function Steps.flag(name) S.d.check(S.flag(name), "flag " .. name) end
function Steps.var(name, value)
  S.d.check(S.var(name) == value, ("%s is %s, %s due"):format(name, S.var(name), value))
end
function Steps.item(name) S.d.check(S.hasItem(name), "in the bag: " .. name) end
function Steps.beat(name) S.d.check(S.trainerBeaten(name), "won against " .. name) end

return Steps
