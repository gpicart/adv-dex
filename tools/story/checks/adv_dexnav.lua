-- The DexNav opens once the Pokedex is in hand, from the START menu or, in
-- Hoenn, from the PokeNav when the player has it; and it knows of some
-- Pokemon wherever the map has them.
local DexNav = {}

local function top()
  local layer = require("src.ui.game3.stack").top()
  return layer and layer.id
end

-- Opens a START row; false when it is not there.
local function openRow(t, id)
  local StartMenu = require("src.ui.game3.start_menu")
  for i, entry in ipairs(StartMenu.ENTRIES) do
    if entry.id == id then
      for _ = 1, #StartMenu.ENTRIES do if StartMenu.cursor ~= i then t:press("down") end end
      t:press("a")
      return true
    end
  end
  return false
end

-- Emerald's MATCH CALL comes with its lesson; Ruby and Sapphire have
-- TRAINER'S EYES in its place from the start.
local function hasThirdRow(t)
  return t.places.version ~= "emerald" or t.S.flag("FLAG_ADDED_MATCH_CALL_TO_POKENAV")
end

-- Its row in the PokeNav: the last but one, below MAP, CONDITION, the third
-- row and RIBBONS, when the player has them.
local function throughPokeNav(t)
  if not openRow(t, "pokenav") then return end
  t.U.wait(260)
  local above = 2
  if hasThirdRow(t) then above = above + 1 end
  if t.S.flag("FLAG_SYS_RIBBON_GET") then above = above + 1 end
  t:press("down", above, 40)
  t:press("a", 1, 60)
end

local function open(t)
  t:press("start")
  if not t:waitFor(function() return top() == "start" end, 200) then return false end
  if not openRow(t, "dexnav") then throughPokeNav(t) end
  return top() == "adv_dexnav"
end

local function close(t)
  for _ = 1, 10 do
    if not top() then return true end
    t:press("b", 1, 120)
  end
  return not top()
end

function DexNav.stop(t, own)
  if own.option("dexnav") ~= "on" or not t.S.flag("FLAG_SYS_POKEDEX_GET") then return end
  local map = t.S.mapNow()
  t:check(open(t), map .. ": the DexNav opens")
  t:check(close(t), map .. ": and closes")
  -- The map's own table: tableFor answers the route's for a building on it.
  local header = require("src.core.game3.encounters")._tables[map]
  if header and header.land then
    t:check(#own.tests.species() > 0, ("%s: %d species in the DexNav"):format(map, #own.tests.species()))
  end
end

return DexNav
