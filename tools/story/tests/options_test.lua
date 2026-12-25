-- The option sets, on two made-up mods.
local t = dofile("tools/story/tests/kit.lua").new()
local Options = require("tools.story.options")

local function mods()
  local set = {}
  local function mod(rows)
    return { Settings = { ROWS = rows }, setOption = function(key, value) set[key] = value end }
  end
  return { adv_a = mod({ { key = "difficulty", values = { { "normal", "NORMAL" }, { "ultra", "ULTRA" } } } }),
    adv_b = mod({ { key = "wild", values = { { "game", "GAME" }, { "national", "NATIONAL" } } } }),
    adv_c = { note = "no options" }, adv_d = true }, set
end

local exports, set = mods()
t.equal(#Options.apply("default", exports), 0, "default changes nothing")
t.equal(next(set), nil, "nothing set")
t.equal(table.concat(Options.apply("all", exports), "; "), "adv_a.difficulty = ultra; adv_b.wild = national",
  "all: the last value of each")
exports, set = mods()
Options.apply("ultra", exports)
t.check(set.difficulty == "ultra" and set.wild == nil, "ultra: only the trainers")
t.raises(function() Options.apply("hard", exports) end, "default, all or ultra", "a wrong set")
t.finish()
