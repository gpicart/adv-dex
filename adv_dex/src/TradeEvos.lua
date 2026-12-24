-- TRADE EVOS (docs/dev/dex-plan.md, "Evolutions"): the evolutions that ask
-- for a trade, without one.
--
--   * by trade alone (Kadabra, Machoke, Graveler, Haunter): at LEVEL;
--   * by trade with an item (Onix with a Metal Coat ...): the item is used
--     from the bag like a stone, and is spent;
--   * FireRed and LeafGreen only, which have no clock and no Pokeblocks:
--     Eevee takes a Sun Stone (Espeon) or a Moon Stone (Umbreon), and Feebas
--     evolves at LEVEL.
--
-- The rows are the game's own (`Pokemon.evolutions`), so no species is named
-- here.  A real trade is left as it is.  So are the Everstone and FireRed
-- and LeafGreen's stop at species 151, which the engine applies to our answer.
local TradeEvos = {}

TradeEvos.LEVEL = 37

-- The engine's evolution methods (src/core/game3/evolution.lua).
local FRIENDSHIP_DAY, FRIENDSHIP_NIGHT = 2, 3
local TRADE, TRADE_ITEM, BEAUTY = 5, 6, 15
local SUN_STONE, MOON_STONE = 93, 94
local CLOCK_STONES = { [FRIENDSHIP_DAY] = SUN_STONE, [FRIENDSHIP_NIGHT] = MOON_STONE }

-- `Evolution.targetSpecies`'s modes.
local MODE_LEVEL, MODE_TRADE, MODE_ITEM_CHECK = 0, 1, 3
local PREVENT_EVOLVE = 38

-- King's Rock, Deep Sea Tooth and Scale, Metal Coat, Dragon Scale, Up-Grade:
-- the same numbers in the five games.
TradeEvos.ITEMS = { [187] = true, [192] = true, [193] = true, [199] = true, [201] = true, [218] = true }

-- The row that evolves at `level`, nil when none does.  `kanto`: FireRed or
-- LeafGreen.
function TradeEvos.byLevel(rows, level, kanto)
  if (tonumber(level) or 0) < TradeEvos.LEVEL then return nil end
  for _, row in ipairs(rows) do
    if row.method == TRADE or (kanto and row.method == BEAUTY) then return row end
  end
end

-- The row that evolves with `item` (its number) used on it, nil when none does.
function TradeEvos.byItem(rows, item, kanto)
  for _, row in ipairs(rows) do
    if row.method == TRADE_ITEM and row.param == item then return row end
    if kanto and item and CLOCK_STONES[row.method] == item then return row end
  end
end

-- What the engine's modules answer about one Pokemon.
local function newFacts(engine)
  local facts = {}
  function facts.rows(mon)
    return engine.Pokemon.evolutions(engine.Pokemon.speciesOf(mon) or mon.species)
  end
  function facts.itemId(item)
    return item and (tonumber(item) or engine.Items.toNumericId(item))
  end
  function facts.heldBack(mon)
    local held = facts.itemId(mon.item or mon.heldItem)
    local info = held and held ~= 0 and engine.Items.info(held)
    return info and tonumber(info.holdEffect) == PREVENT_EVOLVE
  end
  function facts.kanto()
    local id = engine.Profile.active().id
    return id == "firered" or id == "leafgreen"
  end
  return facts
end

local function ownRow(facts, mon, mode, item)
  if mode == MODE_TRADE then return nil end
  if mode ~= MODE_ITEM_CHECK and facts.heldBack(mon) then return nil end
  if mode == MODE_LEVEL then
    return TradeEvos.byLevel(facts.rows(mon), mon.level, facts.kanto())
  end
  return TradeEvos.byItem(facts.rows(mon), facts.itemId(item), facts.kanto())
end

-- The game's own answer first; ours only when it has none.
local function wrapTarget(Evolution, facts, enabled)
  local target = Evolution.targetSpecies
  function Evolution.targetSpecies(mon, mode, item, ...)
    local species, param = target(mon, mode, item, ...)
    if species ~= 0 or not mon or not enabled() then return species, param end
    local row = ownRow(facts, mon, tonumber(mode) or MODE_LEVEL, item)
    if row then return row.target, row.param end
    return species, param
  end
end

-- The bag and the party screen treat an item of this kind as a stone.
local function wrapItemKind(Items, facts, enabled)
  local kind = Items.fieldUseKind
  function Items.fieldUseKind(id)
    local own = kind(id)
    if own == "none" and TradeEvos.ITEMS[facts.itemId(id)] and enabled() then return "evo" end
    return own
  end
end

-- `engine`: its modules Evolution, Items (items_data), Pokemon and Profile.
-- `enabled()`: whether TRADE EVOS is on.
function TradeEvos.install(engine, enabled)
  local facts = newFacts(engine)
  wrapTarget(engine.Evolution, facts, enabled)
  wrapItemKind(engine.Items, facts, enabled)
end

return TradeEvos
