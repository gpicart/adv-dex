-- What the DexNav's call needs of the field: what is around the player, and
-- the way from the menus to a wild battle.
local Field = {}

local AHEAD = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local function canFight(party)
  for _, mon in ipairs(party or {}) do
    if not mon.isEgg and not mon.egg and (tonumber(mon.hp) or 0) > 0 then return true end
  end
  return false
end

-- The number of the rocks' picture on this map.
local function rockPicture(parts)
  local added = parts.regions.added(parts.Map.current)
  return added and added.sprite("OBJ_EVENT_GFX_ROCK_SMASH_ROCK") or parts.FieldMoves.GFX_IDS.ROCK_SMASH_ROCK
end

local function rockAhead(parts)
  local Player, wanted = parts.Player, rockPicture(parts)
  local step = AHEAD[Player.facing] or AHEAD.down
  local object = parts.Objects.at(Player.cellX + step[1], Player.cellY + step[2])
  local def = object and object.def
  return def ~= nil and (def.graphicsId == wanted or def.gfx == wanted)
end

-- Around the player, as Call.refusal reads it.  `parts`: the engine's
-- Bag, FieldMoves, ItemUse, Map, Objects, Player, Runtime and Space, and
-- `regions` (shared/Regions.lua); `rods`: the rods' items by key.
function Field.around(parts, rods)
  local session = parts.Runtime.getSession()
  local asked = { party = session.party, store = parts.Space.getStore(), session = session }
  local out = {
    canFight = canFight(session.party),
    swimming = (parts.Player.surfing or parts.Player.underwater) == true,
    canFish = parts.ItemUse.canFish(),
    rock = rockAhead(parts),
    smash = parts.FieldMoves.tryRockSmashOW(asked).ok == true,
    rods = {},
  }
  for key, item in pairs(rods) do out.rods[key] = parts.Bag.has(session.bag, item) end
  return out
end

-- Closes the DexNav's layer, the PokeNav if it was opened there and the START
-- menu, and starts the battle.
-- Answers false when the engine refuses it.
function Field.fight(parts, layer, encounter)
  parts.Stack.pop(layer)
  for _, nav in ipairs({ parts.EmeraldNav, parts.RubyNav }) do
    if nav.isOpen() then nav.reset() end
  end
  parts.StartMenu.close(true)
  local Runtime = parts.Runtime
  return (parts.Bridge.startWild(Runtime._mod, Runtime._game, encounter, {})) and true or false
end

return Field
