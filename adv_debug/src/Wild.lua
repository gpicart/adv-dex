-- The Wild tab: a Pokemon made to measure and the fight with it.  It is
-- exactly the one asked for: no mod's wild scaling or shiny roll on it.
local MODULE = ...
local List = require(MODULE:gsub("Wild$", "List"))
local Number = require(MODULE:gsub("Wild$", "Number"))
local Pickers = require(MODULE:gsub("Wild$", "Pickers"))

local Wild = {}

Wild.PIKACHU, Wild.SLOTS = 25, 4
local WORD = 65536

function Wild.new() return { species = Wild.PIKACHU, level = 50, shiny = false, moves = nil } end

-- A personality that is shiny for the player's two ID halves.
function Wild.shinyPersonality(id, secret, random)
  local low = random() % WORD
  return bit.bxor(bit.bxor(id % WORD, secret % WORD), low) * WORD + low
end

-- The foe as the engine takes it.
function Wild.foe(state, parts)
  local session = parts.Runtime.getSession()
  local foe = { species = state.species, level = state.level, moves = state.moves }
  if state.shiny then
    foe.personality = Wild.shinyPersonality(session.trainerId, parts.Pokemon.playerSecretId(session),
      parts.Rng.Random)
  end
  return foe
end

local function shownMoves(ctx, state)
  return state.moves or (ctx.parts.Pokemon.movesAtLevel(state.species, state.level))
end

-- A slot's change: the moves it has now with that one in it, or without it.
local function setMove(ctx, state, slot, id)
  local moves = {}
  for i, move in ipairs(shownMoves(ctx, state)) do moves[i] = move end
  if id then moves[slot] = id else table.remove(moves, slot) end
  state.moves = moves
end

local function pickMove(ctx, state, slot, removable)
  Pickers.move(ctx.menu, ctx.catalog, state.species, "Move " .. slot, removable, function(id)
    setMove(ctx, state, slot, id)
    ctx.menu:back()
  end)
end

local function openMoves(ctx, state)
  ctx.menu:push(List.new({ title = "Moves", hint = "A: change   B: back", rows = function()
    local shown = shownMoves(ctx, state)
    local rows = { { label = "The ones of its level", value = state.moves and "No" or "Yes",
      action = function() state.moves = nil end } }
    for slot = 1, math.min(Wild.SLOTS, #shown + 1) do
      local id = shown[slot]
      rows[#rows + 1] = { label = "Move " .. slot, value = id and ctx.catalog:move(id) or "None",
        action = function() pickMove(ctx, state, slot, id ~= nil and #shown > 1) end }
    end
    return rows
  end }))
end

local function openSpecies(ctx, state)
  Pickers.species(ctx.menu, ctx.catalog, "Species", function(id)
    state.species, state.moves = id, nil
    ctx.menu:back()
  end)
end

local function openLevel(ctx, state)
  ctx.menu:push(Number.new({ title = "Level", label = "Level", min = 1, max = 100, value = state.level,
    onSet = function(level) state.level = level end }))
end

function Wild.rows(ctx, state)
  local name = ctx.catalog:species(state.species)
  return {
    { label = "Species", value = name, action = function() openSpecies(ctx, state) end },
    { label = "Level", value = tostring(state.level), action = function() openLevel(ctx, state) end },
    { label = "Moves", value = state.moves and #state.moves .. " chosen" or "Of its level",
      action = function() openMoves(ctx, state) end },
    { label = "Shiny", value = state.shiny and "Yes" or "No", colour = state.shiny and "gold" or nil,
      action = function() state.shiny = not state.shiny end },
    { label = "Fight", value = ("%s Lv %d"):format(name, state.level), colour = "green",
      action = function() ctx.fight:start(Wild.foe(state, ctx.parts), { wild = true }) end },
  }
end

return Wild
