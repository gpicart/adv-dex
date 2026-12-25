-- TRADE EVOS against stand-ins of the engine's modules: run from the
-- repository's root with luajit adv_evos/tests/trade_evos_test.lua.
package.path = "./?.lua;" .. package.path
local TradeEvos = require("adv_evos.src.TradeEvos")
local t = require("shared.tests.kit").new()
local check = t.check

-- The game's rows, as `Pokemon.evolutions` gives them.
local ROWS = {
  ABRA = { { method = 4, param = 16, target = 64 } },
  KADABRA = { { method = 5, param = 0, target = 65 } },
  ONIX = { { method = 6, param = 199, target = 208 } },
  SLOWPOKE = { { method = 4, param = 37, target = 80 }, { method = 6, param = 187, target = 199 } },
  CLAMPERL = { { method = 6, param = 192, target = 374 }, { method = 6, param = 193, target = 375 } },
  EEVEE = {
    { method = 7, param = 96, target = 135 },
    { method = 2, param = 0, target = 196 }, { method = 3, param = 0, target = 197 },
  },
  FEEBAS = { { method = 15, param = 170, target = 329 } },
}
local EVERSTONE = 195
local gameId, on = "emerald", true

local function newEngine()
  local engine = {}
  engine.Pokemon = {
    speciesOf = function(mon) return mon.species end,
    evolutions = function(species) return ROWS[species] or {} end,
  }
  engine.Profile = { active = function() return { id = gameId } end }
  engine.Items = {
    toNumericId = function(id) return ({ METAL_COAT = 199 })[id] end,
    info = function(id) return { holdEffect = id == EVERSTONE and 38 or 0 } end,
    fieldUseKind = function(id) return id == 96 and "evo" or id == 13 and "heal" or "none" end,
  }
  engine.Evolution = {
    -- The game's own: only the plain level and stone rows.
    targetSpecies = function(mon, mode, item)
      for _, row in ipairs(ROWS[mon.species] or {}) do
        if mode == 0 and row.method == 4 and mon.level >= row.param then return row.target, row.param end
        if mode ~= 0 and row.method == 7 and row.param == item then return row.target, row.param end
        if mode == 1 and row.method == 5 then return row.target, row.param end
      end
      return 0, 0
    end,
  }
  return engine
end

local engine = newEngine()
TradeEvos.install(engine, function() return on end)
local LEVEL, TRADE, USE, CHECK = 0, 1, 2, 3
local function into(species, mode, extra)
  extra = extra or {}
  local mon = { species = species, level = extra.level or 50, item = extra.held or 0 }
  return (engine.Evolution.targetSpecies(mon, mode, extra.item))
end

check(into("KADABRA", LEVEL, { level = 36 }) == 0, "Kadabra waits at 36")
check(into("KADABRA", LEVEL, { level = 37 }) == 65, "Kadabra evolves at 37")
check(into("KADABRA", LEVEL, { held = EVERSTONE }) == 0, "not with an Everstone")
check(into("KADABRA", TRADE) == 65, "a real trade still evolves it")
check(into("ABRA", LEVEL, { level = 15 }) == 0 and into("ABRA", LEVEL, { level = 16 }) == 64, "the game's levels stay")

check(into("ONIX", USE, { item = 199 }) == 208, "Metal Coat used on Onix")
check(into("ONIX", USE, { item = "METAL_COAT" }) == 208, "the item by its name")
check(into("ONIX", CHECK, { item = 199, held = EVERSTONE }) == 208, "the party's label ignores the Everstone")
check(into("ONIX", USE, { item = 199, held = EVERSTONE }) == 0, "using it does not")
check(into("ONIX", USE, { item = 187 }) == 0 and into("ONIX", LEVEL) == 0, "nothing else moves Onix")
check(into("ONIX", USE) == 0, "no item, no evolution")
check(into("SLOWPOKE", USE, { item = 187 }) == 199, "King's Rock on Slowpoke")
check(into("SLOWPOKE", LEVEL) == 80, "Slowpoke still becomes Slowbro by level")
check(into("CLAMPERL", USE, { item = 192 }) == 374, "Deep Sea Tooth: Huntail")
check(into("CLAMPERL", USE, { item = 193 }) == 375, "Deep Sea Scale: Gorebyss")

check(into("EEVEE", USE, { item = 93 }) == 0 and into("FEEBAS", LEVEL) == 0, "Hoenn keeps its clock and its Pokeblocks")
gameId = "leafgreen"
check(into("EEVEE", USE, { item = 93 }) == 196, "LeafGreen: Sun Stone, Espeon")
check(into("EEVEE", USE, { item = 94 }) == 197, "LeafGreen: Moon Stone, Umbreon")
check(into("EEVEE", USE, { item = 96 }) == 135, "Thunder Stone stays Jolteon")
check(into("EEVEE", LEVEL) == 0, "Eevee not by level")
check(into("FEEBAS", LEVEL, { level = 36 }) == 0 and into("FEEBAS", LEVEL, { level = 37 }) == 329, "Feebas at 37")

local kind = engine.Items.fieldUseKind
check(kind(199) == "evo" and kind("METAL_COAT") == "evo", "the bag uses a Metal Coat like a stone")
check(kind(13) == "heal" and kind(96) == "evo" and kind(200) == "none", "other items keep their use")

on = false
check(into("KADABRA", LEVEL) == 0 and into("ONIX", USE, { item = 199 }) == 0 and into("EEVEE", USE, { item = 93 }) == 0,
  "OFF: only the game's own")
check(kind(199) == "none", "OFF: the Metal Coat is only held")

t.finish()
