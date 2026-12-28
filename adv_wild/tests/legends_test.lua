-- The legendaries on the map and the event islands' tickets, with the
-- engine's modules stood in for: run from the repository's root with
-- luajit adv_wild/tests/legends_test.lua.
package.path = "./?.lua;" .. package.path
local Legends = require("adv_wild.src.Legends")
local LegendArt = require("adv_wild.src.LegendArt")
local Tickets = require("adv_wild.src.Tickets")
local ScriptRows = require("shared.ScriptRows")
local Hoenn = require("adv_wild.src.legends.Hoenn")
local Kanto = require("adv_wild.src.legends.Kanto")
local Beasts = require("adv_wild.src.Beasts")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

local state = { game = "emerald", wild = "region", badges = 0, league = false }
local flags, caught = {}, {}
local Objects = { runtimeByMap = {} }
function Objects.addRuntimeObject(mapId, def, owner)
  local row = { id = mapId .. def.scriptKey, owner = owner, scriptKey = def.scriptKey, x = def.x }
  Objects.runtimeByMap[mapId] = Objects.runtimeByMap[mapId] or {}
  table.insert(Objects.runtimeByMap[mapId], row)
end
function Objects.removeRuntimeObject(id)
  for _, defs in pairs(Objects.runtimeByMap) do
    for i = #defs, 1, -1 do if defs[i].id == id then table.remove(defs, i) end end
  end
end
-- Emerald alone; `joined`, with Kanto in it.
local johto = false -- open, with its own CELEBI
local joined, shift, Kanto151 = false, 0, { MEW = true, MEWTWO = true, ARTICUNO = true, ZAPDOS = true, MOLTRES = true }
local bundle = { events = { EM_LILYCOVE_CITY_HARBOR = {} }, scripts = {}, text = {} }
for _, spot in ipairs(Hoenn.SPOTS) do bundle.events["EM_" .. spot.map] = {} end
local env = {
  Objects = Objects, save = Kit.bucket(), ScriptRows = ScriptRows, called = {},
  bundle = function() return bundle end,
  state = function() return state end,
  species = function(name) return #name end,
  mapId = function(name) return "EM_" .. name end,
  graphicsId = LegendArt.graphicsId,
  toText = function(ascii) return ascii end,
  flagId = function(flag) return flag end,
  getFlag = function(flag) return flags[flag] == true end,
  clearFlag = function(flag) flags[flag] = nil end,
  caught = function(name) return caught[name] == true end,
  sprite = function(picture) return picture + shift end,
  across = function(name) return joined and (Kanto151[name] or name == "CELEBI" and johto) == true end,
  joined = function() return joined end,
}
local handlers = {}
local events = {}
function events.on(_, name, fn)
  handlers[name] = handlers[name] or {}
  table.insert(handlers[name], fn)
end
local function emit(name, event) for _, fn in ipairs(handlers[name] or {}) do fn(event or {}) end end
local function standing(map) return #(Objects.runtimeByMap["EM_" .. map] or {}) end

-- Who stands where, and when.
local function eachHasItsOwn(region)
  local names, cells = {}, {}
  for _, spot in ipairs(region.SPOTS) do
    check(not names[spot.name], spot.name .. " has one spot")
    names[spot.name] = true
    local cell = spot.map .. spot.x .. "," .. spot.y
    check(not cells[cell] or spot.only ~= nil, spot.name .. " has its cell to itself")
    cells[cell] = true
  end
end
eachHasItsOwn(Hoenn)
eachHasItsOwn(Kanto)
Legends.install(env, events, Hoenn.SPOTS)
Tickets.install(env, events, Hoenn)
emit("map.entered")
check(standing("ROUTE118") == 0 and standing("MOSSDEEP_CITY") == 0, "a new game has none")
state.badges = 8
emit("map.entered")
check(standing("ROUTE118") == 0, "REGION never has Raikou")
state.wild = "national"
emit("map.entered")
emit("map.entered")
check(standing("ROUTE118") == 1, "Raikou with eight badges, once")
check(standing("VICTORY_ROAD_B2F") == 0 and standing("LILYCOVE_CITY_HARBOR") == 0, "Mewtwo and the sailor wait")
state.league = true
emit("map.entered")
check(standing("VICTORY_ROAD_B2F") == 1 and standing("LILYCOVE_CITY_HARBOR") == 1, "after the League both are there")
check(standing("ROUTE119") == 0, "Emerald's Mew has an island, not a spot")

-- Only a catch takes one away.
local function battle(name, result)
  emit("script.started", { key = Legends.OWNER .. ":" .. name })
  emit("battle.ended", { result = result })
end
battle("RAIKOU", "win")
battle("RAIKOU", "run")
check(standing("ROUTE118") == 1, "fainted or left, it stays")
emit("script.started", { key = "another script" })
emit("battle.ended", { result = "catch" })
check(standing("ROUTE118") == 1, "another catch does not count")
battle("RAIKOU", "catch")
check(standing("ROUTE118") == 0, "caught, it goes")
emit("map.entered")
check(standing("ROUTE118") == 0, "and does not come back")

-- What a test asks for.
Legends.forget(env, Hoenn.SPOTS)
emit("map.entered")
check(standing("ROUTE118") == 1, "forgotten: Raikou is back")
state.badges, state.league = 0, false
emit("map.entered")
check(standing("ROUTE118") == 0, "but waits for its badges")
battle("RAIKOU", "catch")
local called = Legends.call(env, Hoenn.SPOTS, "RAIKOU")
emit("map.entered")
check(called.map == "ROUTE118" and standing("ROUTE118") == 1, "called: there, caught before and with no badges")
battle("RAIKOU", "catch")
check(standing("ROUTE118") == 0, "and a catch takes it away as ever")
check(not pcall(Legends.call, env, Hoenn.SPOTS, "PIDGEY"), "nobody without a spot")
env.called, state.badges, state.league = {}, 8, true
emit("map.entered")

-- The tickets, one each time.
local function run()
  local key, given = Tickets.OWNER .. ":hoenn:start", nil
  while key do
    local vars, equal, following = {}, false, nil
    for _, row in ipairs(bundle.scripts[key]) do
      if row.op == "checkflag" then equal = flags[row.flag] == true end
      if row.op == "setvar" then vars[row[1]] = row[2] end
      if row.op == "callstd" and row.std == 0 then given, vars[0x800D] = vars[0x8000], 1 end
      if row.op == "compare_var_to_value" then equal = vars[row.var] == row.value end
      if row.op == "setflag" then flags[row.flag] = true end
      if row.op == "goto" or (row.op == "goto_if" and equal) then following = row.target break end
    end
    key = following
  end
  return given
end
check(run() == 275 and run() == 371 and run() == 370 and run() == 376, "NATIONAL: the four tickets in order")
check(run() == nil, "and no more")
flags, state.wild = {}, "region"
emit("map.entered")
check(run() == 275 and run() == 371 and run() == nil, "REGION: only the region's two")
for name, text in pairs(bundle.text) do
  for line in (text .. "\\n"):gmatch("(.-)\\[nlp]") do check(#line <= 36, name .. ": a line fits: " .. line) end
end

local _, kantoTexts, start = Tickets.build(ScriptRows, Kanto, Kanto.TICKETS.firered, env.flagId)
check(start == Tickets.OWNER .. ":kanto:start", "each region's giver has scripts of their own")
for name, text in pairs(kantoTexts) do
  for line in (text .. "\\n"):gmatch("(.-)\\[nlp]") do
    check(#line <= 36, "Kanto, " .. name .. ": a line fits: " .. line)
  end
end
check(kantoTexts[Tickets.OWNER .. ":kanto:ticket1"]:find("RAINBOW PASS", 1, true), "Kanto's ferry asks for the pass")

-- With Kanto in the same game, what lives there is left to it.
local function spotsNow()
  local out = {}
  for _, spot in ipairs(Legends.spots(env, Hoenn.SPOTS)) do out[spot.name] = spot.map end
  return out
end
flags, state.wild = {}, "national"
check(spotsNow().MEWTWO == "EM_VICTORY_ROAD_B2F" and spotsNow().RAIKOU, "alone: Hoenn's spots, by the map's id")
joined, state.across = true, env.across
emit("map.entered")
check(not spotsNow().MEWTWO and not spotsNow().ZAPDOS and spotsNow().RAIKOU, "joined: Kanto's own are in Kanto")
check(standing("VICTORY_ROAD_B2F") == 0 and standing("MT_CHIMNEY") == 1, "on the map too")
check(run() == 275 and run() == 371 and run() == nil, "and Hoenn's sailor has only Hoenn's tickets")

-- With Johto open, CELEBI is left to its story there.
state.league = true
emit("map.entered")
check(standing("PETALBURG_WOODS") == 1 and spotsNow().CELEBI, "Johto closed: CELEBI is in the woods")
johto = true
emit("map.entered")
check(standing("PETALBURG_WOODS") == 0 and not spotsNow().CELEBI, "Johto opens: the one left standing goes")
check(standing("MT_CHIMNEY") == 1 and spotsNow().ENTEI, "and nobody else does")
check(env.save:get("legend.CELEBI") == nil, "it is not taken for caught")
johto = false
emit("map.entered")
check(standing("PETALBURG_WOODS") == 1, "without Johto it is back")
env.save:set("legend.CELEBI", true)
for _, isOpen in ipairs({ true, false }) do
  johto = isOpen
  emit("map.entered")
  check(standing("PETALBURG_WOODS") == 0, "one that was caught does not come again")
end
env.save:set("legend.CELEBI", nil)
joined, flags = false, {}
emit("map.entered")

-- A region the game has not got.
local nowhere = setmetatable({ state = function() end }, { __index = env })
Legends.refresh(nowhere, Kanto.SPOTS)
Tickets.refresh(nowhere, Kanto)
check(#Legends.spots(nowhere, Kanto.SPOTS) == 0, "a region that is not there has none")

-- The islands' own come back unless caught.
flags.FLAG_DEFEATED_MEW = true
emit("map.entered")
check(not flags.FLAG_DEFEATED_MEW, "Emerald: a fainted Mew is back")
state.game, flags[206] = "ruby", true
emit("map.entered")
check(not flags[206], "Ruby: Latias too")
flags[206], caught.LATIAS = true, true
emit("map.entered")
check(flags[206], "Ruby: not once caught")

-- GAME takes all of it away.
state.game, state.wild = "emerald", "game"
emit("map.entered")
check(standing("VICTORY_ROAD_B2F") == 0 and standing("LILYCOVE_CITY_HARBOR") == 0, "GAME: none")

-- Kanto's beasts, one after the other.
local BEASTS, had, begun = { ENTEI = 244, RAIKOU = 243, SUICUNE = 245 }, {}, {}
local session, world, isHere = {}, { wild = "region" }, true
local Roamer = { init = function(s, starter)
  begun[#begun + 1] = starter
  s.roamer = { active = true, species = ({ [0] = 244, 243, 245 })[starter] }
end }
Beasts.install({
  state = function() return world end, isHere = function() return isHere end, session = function() return session end,
  species = function(name) return BEASTS[name] end, caught = function(name) return had[name] == true end,
}, events, Roamer)
local function roams()
  emit("map.entered")
  return session.roamer and session.roamer.active and session.roamer.species
end
check(not roams(), "none before the story lets the first one loose")
session.roamer = { active = true, species = 243 }
check(roams() == 243 and #begun == 0, "the first one is the game's")
session.roamer.active = false
check(roams() == 243, "fainted, it roams again")
session.roamer.active, had.RAIKOU = false, true
check(roams() == 244, "caught, the next")
session.roamer.active, had.ENTEI = false, true
check(roams() == 245, "and the last")
session.roamer.active, had.SUICUNE = false, true
check(not roams(), "the three caught: no more")
had.SUICUNE, world.wild = nil, "game"
check(not roams(), "GAME: only the game's")
world.wild, isHere = "region", false
check(not roams(), "with the player in Hoenn, its roamer is left alone")
world, isHere = nil, true
check(not roams(), "nor in a game without Kanto")

-- Their look.
local now, asked = 0, {}
local OwSprites = {
  get = function(id) asked[#asked + 1] = id return "game" end,
  prefetch = function(id) asked[#asked + 1] = id end,
  peekDraw = function() return "game" end,
}
local Space = {}
function Space.resolveObjectGraphicsId(object) return object.graphicsId > 255 and 5 or object.graphicsId end
local icon = { image = {}, w = 32, h = 32, frames = 2, quads = { [0] = "a", [1] = "b" } }
LegendArt.install({ OwSprites = OwSprites, Space = Space, Pokemon = { icon = function() return icon end } },
  function() return now end)
local id = LegendArt.graphicsId(150)
check(Space.resolveObjectGraphicsId({ graphicsId = id }) == id, "the engine keeps the number")
check(Space.resolveObjectGraphicsId({ graphicsId = 300 }) == 5, "and still mends a wrong one")
local sprite = OwSprites.get(id)
check(sprite.image == icon.image and sprite.width == 32 and sprite.quads[0] == "a", "the icon's first frame")
now = 0.25
check(sprite.quads[0] == "b" and OwSprites.peekDraw(id) == sprite, "then the second")
OwSprites.prefetch(id)
check(#asked == 0 and OwSprites.get(7) == "game" and OwSprites.peekDraw(7) == "game", "the game's own are the game's")
check(OwSprites.get(30012) == "game" and OwSprites.peekDraw(30012) == "game",
  "and another mod's region has its own people")
check(Space.resolveObjectGraphicsId({ graphicsId = 30012 }) == 5, "not legendaries")

t.finish()
