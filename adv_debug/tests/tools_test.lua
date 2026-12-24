-- The save's copy, the switches' wraps and the heal.
local Kit = dofile("adv_debug/tests/kit.lua")
local t = Kit.new()
local Backup, Switches, Heal = Kit.module("Backup"), Kit.module("Switches"), Kit.module("Heal")

local function disk(files)
  return { files = files, getInfo = function(p) return files[p] and {} or nil end,
    read = function(p) return files[p] end, write = function(p, body) files[p] = body return true end }
end
local fs, logged = disk({ ["save.lua"] = "one" }), 0
local touch = Backup.new(function() return fs, "save.lua" end, function() logged = logged + 1 end)
touch()
t.equal(fs.files["save.lua.pre-debug"], "one", "the first change copies the save")
fs.files["save.lua"] = "two"
touch()
t.equal(logged, 1, "once a session")
Backup.new(function() return fs, "save.lua" end, function() end)()
t.equal(fs.files["save.lua.pre-debug"], "one", "an earlier copy is never overwritten")
t.equal(Backup.copyOnce(disk({}), "save.lua"), "none", "a game never saved has nothing to copy")
fs = disk({ ["save.lua"] = "one" })
fs.write = function() return false end
t.check(not pcall(Backup.copyOnce, fs, "save.lua"), "a copy that cannot be written stops the change")

local parts = {
  Player = { cellX = 5, cellY = 6 },
  Encounters = { onStep = function() return "wild" end },
  Collision = { canEnter = function(_, x) if x < 0 then return false, "bounds" end return false, "tile" end },
  TrainerSight = { check = function() return true end },
}
local on = {}
Switches.wrap(parts, on)
local mine, other = { fromX = 5, fromY = 6 }, { fromX = 1, fromY = 1 }
t.equal(parts.Encounters.onStep(), "wild", "off, encounters go on")
t.equal(select(2, parts.Collision.canEnter({}, 5, 7, mine)), "tile", "off, a wall is a wall, and says so")
t.equal(parts.TrainerSight.check(), true, "off, trainers see")
on.noWild, on.walls, on.blind = true, true, true
t.equal(parts.Encounters.onStep(), nil, "no wild encounters")
t.equal(parts.Collision.canEnter({}, 5, 7, mine), true, "the player walks through walls")
t.equal(parts.Collision.canEnter({}, -1, 7, mine), false, "not out of the map")
t.equal(parts.Collision.canEnter({}, 5, 7, other), false, "nor do other people")
t.equal(parts.Collision.canEnter({}, 5, 7), false, "nor a question with no step")
t.equal(parts.TrainerSight.check(), false, "trainers do not see")

local row, healed, touched
local party = {}
Heal.install({ add = function(_, entry) row = entry end }, {
  Runtime = { getSession = function() return { party = party } end },
  Party = { healAll = function(list) healed = list end },
}, function() touched = true end)
local list = { say = function(self, text) self.said = text end }
row.action(list)
t.equal(list.said, "No Pokemon to heal", "no party, nothing to heal")
t.equal(touched, nil, "and the save is not touched")
party[1] = {}
row.action(list)
t.check(healed == party and touched, "heals the party, after the save's copy")
t.finish()
