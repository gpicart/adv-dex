-- The Pokedex's models: their items, who gives them, the option's row and
-- what the notebook decides (src/dex/Models.lua, Notebook.lua,
-- Family.lua, Skins.lua): run from the repository's root with
-- luajit adv_pokedex/tests/models_test.lua.
package.path = "./?.lua;" .. package.path
local Models = require("adv_pokedex.src.dex.Models")
local Notebook = require("adv_pokedex.src.dex.Notebook")
local Family = require("adv_pokedex.src.dex.Family")
local R = require("shared.ScriptRows")
local ItemArt = require("adv_pokedex.src.ItemArt")
local Settings = require("shared.Settings").new(require("adv_pokedex.src.Options"))
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

-- The items: registered, drawn, and a value of DEX STYLE each.
local styles, items = {}, {}
for _, pair in ipairs(Settings.byKey.dexStyle.values) do styles[pair[1]] = true end
local current, effect = "device", nil
local function style(value) current = value or current; return current end
local held = {}
local refused = Models.register({
  item_effects = { register = function(_, id, record) effect = record; return id == Models.EFFECT end },
  items = { register = function(_, id, record) items[id] = record; return true end },
}, { has = function(number) return held[number] == true end }, style)
check(#refused == 0, "none refused")
for _, row in ipairs(Models.items()) do
  local item, art = items[row.item], ItemArt.PICTURES[row.item]
  check(item.index == row.number and item.pocket == "KEY_ITEMS", row.item .. " is a key item")
  check(styles[row.style] ~= nil, row.style .. " is a DEX STYLE")
  check(art and #art.rows == 24, row.item .. " has its picture")
  for y, line in ipairs(art.rows) do
    check(#line == 24, row.item .. " row " .. y .. " is 24 wide")
    for c in line:gmatch("[^.]") do if not art.colors[c] then check(false, "no colour " .. c) end end
  end
end

-- Using it, and again.
local result, said = effect.use({ item = { id = 900 } })
check(result == "kept" and current == "notebook" and said[1]:find("NOTEBOOK"), "used: the notebook")
effect.use({ item = { id = 900 } })
check(current == "device", "again, without the DEX CASE: the device")
held[902] = true
effect.use({ item = { id = 900 } })
result, said = effect.use({ item = { id = 900 } })
check(result == "kept" and current == "notebook" and said[1]:find("already"), "again, with it: nothing changes")
effect.use({ item = { id = 901 } })
check(current == "dark", "the other one over it: the dark")
effect.use({ item = { id = 902 } })
check(current == "device", "the DEX CASE: the device")
style("game")
effect.use({ item = { id = 902 } })
check(current == "device", "and from the game's own too")

-- Who gives it.  Two leaders: one's talk ends in the script of the badge, the
-- other's in the one it jumps to.
local bag, state, flags = {}, { badges = 2, own = 2 }, {}
local own = { { op = "lock" }, { op = "end" } }
local bundle = {
  events = { EM_LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB = { objects = { { localId = 2, scriptKey = "birch" } } } },
  scripts = {
    birch = own, other = { { op = "setflag", 1, flag = 1 }, { op = "release" }, { op = "end" } },
    flannery = { { op = "setflag", 104, flag = 104 }, { op = "release" }, { op = "end" } },
    roxanne = { { op = "setflag", 101, flag = 101 }, { op = "goto", "tm", target = "tm" }, { op = "end" } },
    tm = { { op = "callstd", 4 }, { op = "release" }, { op = "end" } },
    -- As A Tale Across the Sea writes Johto's.
    whitney = { { op = "setflag", 103 }, { op = "goto", "talk", target = "talk" } },
    talk = { { op = "closemessage" }, { op = "releaseall" }, { op = "end" } },
  },
  text = {},
}
local scripts, handlers = bundle.scripts, {}
local env = {
  region = "hoenn", save = Kit.bucket(), state = function() return state end, bundle = function() return bundle end,
  professor = function() return { name = "BIRCH", map = "EM_LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB", localId = 2 } end,
  toText = function(text) return text end,
  badgeFlag = function(number) return 100 + number end, getFlag = function(flag) return flags[flag] == true end,
  has = function(number) return bag[number] == true end,
  put = function(number, on) bag[number] = on or nil end,
}
local function enter() handlers["map.entered"]() end
Models.install(R, env, { on = function(_, name, fn) handlers[name] = fn end })
enter()
enter()
local LEADER = "adv_pokedex:models:hoenn:leader"
-- Where a leader's script goes once their badge is given, or nil.
local function gives(number)
  local rows = scripts[LEADER .. number]
  if rows[1].op == "return" then return nil end
  check(rows[1].op == "checkflag" and rows[1][1] == 100 + number and rows[3].op == "return", "not before the badge")
  return scripts[rows[2].target]
end
local function win(count)
  state.badges, state.own = count, count
  enter()
end
check(scripts.flannery[2].target == LEADER .. 4 and scripts.flannery[3].op == "release" and #scripts.flannery == 4,
  "a leader calls it once, before letting go")
check(scripts.tm[2].target == LEADER .. 1 and #scripts.roxanne == 3, "after the TM, when that is another script")
check(#scripts.other == 3, "and nobody else does")
check(scripts.talk[1].target == LEADER .. 3 and scripts.talk[2].op == "closemessage" and #scripts.talk == 4,
  "in Johto too, before the words are closed")
check(gives(4)[1].op == "return" and scripts.birch == own, "the third badge gives nothing")

win(3)
local gift = gives(4)
check(gift[1].op == "checkitem" and gift[1][1] == 900, "the fourth does, once")
local case = scripts[gift[#gift].target]
check(case[1][1] == 902 and case[6][2] == 902 and case[#case].op == "return",
  "and the DEX CASE after it, to who has none")
check(not bag[902], "nobody has it before")
check(gift[4].op == "loadword" and gift[4].value == LEADER .. ".notebook"
  and bundle.text[LEADER .. ".notebook"]:find("4 BADGES"), "the leader says why")
flags[103] = true
enter()
check(gives(3) == nil and gives(4)[1][1] == 900, "who gave their badge already has nothing")
check(scripts.birch == own and not Models.news(env), "nothing at the professor's before")
check(not Models.owns(env, "notebook") and Models.owns(env, "device") and Models.owns(env, "game"), "not won yet")

win(4)
gift = scripts[scripts.birch[1].target]
check(gift[3].target == "adv_pokedex:models:hoenn:own" and scripts[gift[3].target] == own,
  "missed it: the professor has it")
gift = gives(5)
check(gift[1][1] == 900 and gift[4].value == "adv_pokedex:models:hoenn:late", "and so does the fifth leader")
check(Models.news(env) == "THE NEXT GYM LEADER HAS A GIFT", "and the Pokedex tells")
state.own = 8
check(Models.news(env) == "PROF. BIRCH HAS A GIFT FOR YOU", "of the professor, with no leader left in the region")

bag[900] = true
check(not Models.news(env), "collected")
enter()
bag[900] = nil
enter()
check(bag[902], "a save with the NOTEBOOK has the DEX CASE")
check(Models.owns(env, "notebook") and scripts.birch == own and gives(5)[1].op == "return",
  "once had, not given twice, wherever it is")

win(7)
gift = gives(8)
check(gift[1][1] == 901 and scripts.birch == own, "the eighth gives the dark one")
env.save:set("model.notebook", false)
win(8)
check(#Models.due(env, 8) == 2 and scripts.birch[1].target == "adv_pokedex:models:hoenn:professor.notebook"
  and scripts["adv_pokedex:models:hoenn:professor.notebook"][3].target == "adv_pokedex:models:hoenn:professor.dark",
  "a save with the eight: the professor has both, one after the other")

local both = scripts["adv_pokedex:models:hoenn:professor.notebook"]
check(both[#both].target == "adv_pokedex:models:hoenn:professor.dark", "and in the same talk")

-- What a test asks for.
style("notebook")
Models.set(env, "notebook", true, style)
check(Models.owns(env, "notebook") and bag[900], "a test has the notebook")
Models.set(env, "notebook", false, style)
check(not Models.owns(env, "notebook") and not bag[900] and current == "device", "and never had it: the device's look")

-- DEX STYLE goes past the ones not won.
local store = Kit.bucket()
local function allowed(_, value) return value == "device" or value == "game" end
Settings.step(store, "dexStyle", 1, allowed)
check(Settings.get(store, "dexStyle") == "game", "RIGHT from DEVICE: past both to GAME")
Settings.step(store, "dexStyle", -1, allowed)
check(Settings.get(store, "dexStyle") == "device", "LEFT: back past them")
Settings.step(store, "dexStyle", 1)
check(Settings.get(store, "dexStyle") == "notebook", "won: NOTEBOOK")

-- The notebook's photos and its EVO page.
check(Notebook.sceneOf({}) == "land" and Notebook.sceneOf({ { icon = "gift" } }) == "land", "nowhere wild: land")
check(Notebook.sceneOf({ { icon = "cave" }, { icon = "old" }, { icon = "good" } }) == "water",
  "where more of them live")
check(Family.shape({ { from = 1, to = 2 }, { from = 2, to = 3 } }) == "line", "one after the other")
check(Family.shape({ { from = 1, to = 2 }, { from = 1, to = 3 } }) == "fan", "two from the same one")
check(Family.shape({ { from = 1, to = 2 }, { from = 2, to = 3 }, { from = 2, to = 4 } }) == "tree", "both")
t.finish()
