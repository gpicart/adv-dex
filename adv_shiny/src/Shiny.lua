-- SHINY ODDS (docs/dev/dex-plan.md, "Shiny"): one more roll, on top of the
-- game's 1 in 8192, wherever a Pokemon is made for the player.
--
-- The roll happens once, where the Pokemon is made:
--   * every wild battle, scripted ones too (`BattleBridge.startWild`), but the
--     ones seen on the map before it when they appear there
--     (src/shared/SeenWild.lua);
--   * roaming Pokemon, when they start to roam (`Roamer.init`, `initRse`);
--   * gifts, starters, prizes, fossils and gift Eggs (`Party.giveMon`);
--   * the Day Care's Eggs (`Breeding.setInitialEggData`).
-- Not in trades, the Battle Frontier or the catching tutorial.  How it rolls
-- is in src/shared/ShinyRoll.lua.
local Shiny = {}

-- A roaming Pokemon was rolled when it started to roam.
local function rollsInBattle(encounter, opts)
  if type(encounter) ~= "table" or encounter.roamer then return false end
  return not (opts and (opts.roamer or opts.frontier or opts.oldManTutorial or opts.tutorialKind))
end

-- What rolls for a wild `encounter`, with `extra` more rolls.  `force.shiny`:
-- the next one is shiny, once (`exports.tests`).
function Shiny.wildRoll(maker, force)
  return function(encounter, extra)
    local species = encounter.species or encounter.id
    local shiny = maker.roll(maker.session(), species, encounter.personality, extra, force.shiny)
    force.shiny = nil
    encounter.personality = shiny or encounter.personality
  end
end

local function wrapWild(Bridge, roll, rolled)
  local startWild = Bridge.startWild
  function Bridge.startWild(mod, game, encounter, opts)
    if rollsInBattle(encounter, opts) and not rolled(opts) then roll(encounter, encounter.shinyRolls) end
    return startWild(mod, game, encounter, opts)
  end
end

local function wrapRoamer(Roamer, maker)
  for _, name in ipairs({ "init", "initRse" }) do
    local init = Roamer[name]
    Roamer[name] = function(session, ...)
      local made = init(session, ...)
      local roamer = made and session.roamer
      if roamer then
        roamer.personality = maker.roll(session, roamer.species, roamer.personality) or roamer.personality
      end
      return made
    end
  end
end

-- Trades and Eggs are built on a scratch session, so only the player's own
-- counts here.
local function wrapGifts(Party, maker)
  local giveMon = Party.giveMon
  function Party.giveMon(session, species, level, nickname, opts)
    if session == maker.session() and not (opts and opts.fixedPersonality) then
      local personality = maker.roll(session, tonumber(species) or 1)
      if personality then
        local own = { fixedPersonality = personality }
        for key, value in pairs(opts or {}) do own[key] = value end
        opts = own
      end
    end
    return giveMon(session, species, level, nickname, opts)
  end
end

local function wrapEggs(Breeding, maker)
  local setInitialEggData = Breeding.setInitialEggData
  function Breeding.setInitialEggData(session, species, dc)
    local egg = setInitialEggData(session, species, dc)
    if egg then egg.personality = maker.roll(session, species, egg.personality) or egg.personality end
    return egg
  end
end

-- `engine`: its modules Bridge (battle_bridge), Breeding, Party and Roamer.
-- `maker`: ShinyRoll.maker's, with SHINY ODDS' value.  `roll`: wildRoll's.
-- `rolled(opts)`: whether a battle's Pokemon had its roll on the map.
function Shiny.install(engine, maker, roll, rolled)
  wrapWild(engine.Bridge, roll, rolled)
  wrapRoamer(engine.Roamer, maker)
  wrapGifts(engine.Party, maker)
  wrapEggs(engine.Breeding, maker)
end

return Shiny
