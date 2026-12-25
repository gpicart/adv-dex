-- The mods of the Advance Dex pack as one (src/Pack.lua), for their page
-- (src/DexPage.lua).
local MODULE = ...
local Pack = require(MODULE:gsub("DexMods$", "Pack"))

local DexMods = {}

DexMods.IDS = { "adv_wild", "adv_dexnav", "adv_pokedex", "adv_evos", "adv_shiny" }

function DexMods.exports(find) return Pack.exports(find, DexMods.IDS) end

return DexMods
