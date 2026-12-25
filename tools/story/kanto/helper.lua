-- The engine's story helper (walking, talking, fighting), written for
-- Emerald, reading the names of FireRed and LeafGreen's flags instead.
local S = require("tests.drivers.em_story_util")

local function flags() return require("src.core.game3.scripting.flags") end
local function names() return flags().forVersion("firered") end
local function store() return require("src.core.game3.scripting.space").store end

function S.C() return require("src.core.game3.constants").of("firered") end

function S.flag(name) return flags().getFlag(store(), nil, assert(names().IDS[name], name)) == true end
function S.setFlag(name, on) flags().setFlag(store(), nil, assert(names().IDS[name], name), on ~= false) end
function S.var(name) return tonumber(flags().getVar(store(), nil, assert(names().VAR_IDS[name], name))) or 0 end
function S.setVar(name, value) flags().setVar(store(), nil, assert(names().VAR_IDS[name], name), value) end

function S.trainerBeaten(name)
  local id = S.C():require("trainers", name)
  return flags().getFlag(store(), nil, names().TRAINER_FLAGS_START + id) == true
end

require("tools.story.spinners").install(S)

return S
