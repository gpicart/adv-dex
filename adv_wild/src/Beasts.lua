-- Raikou, Entei and Suicune in Kanto: the game lets loose
-- only the one that goes with the starter.  Once that one is out of the way
-- the next starts to roam, until the three are caught; one that fainted
-- roams again.
local Beasts = {}

-- By the starter the engine's `Roamer.init` takes for each.
local BY_STARTER = { [0] = "ENTEI", [1] = "RAIKOU", [2] = "SUICUNE" }

-- The starter's number for the beast to let loose now, nil for none.
-- `roamer`: the save's, nil until the story starts it.
function Beasts.due(roamer, species, caught)
  if type(roamer) ~= "table" or roamer.active then return nil end
  local free
  for starter = 0, 2 do
    local name = BY_STARTER[starter]
    if not caught(name) then
      if species(name) == roamer.species then return starter end
      free = free or starter
    end
  end
  return free
end

-- env = { state(), isHere(), species(name), caught(name), session() }: Kanto's
-- state, nil in a game without it, and whether the player is there.  Where
-- Hoenn is in the same game, the session's roamer is of the player's region.
function Beasts.refresh(env, Roamer)
  local state = env.state()
  if not state or state.wild == "game" or not env.isHere() then return end
  local session = env.session()
  local starter = session and Beasts.due(session.roamer, env.species, env.caught)
  if starter then Roamer.init(session, starter) end
end

function Beasts.install(env, events, Roamer)
  events:on("map.entered", function() Beasts.refresh(env, Roamer) end)
end

return Beasts
