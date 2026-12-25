-- Ruby and Sapphire's story, written by us over the engine's Emerald helper.

-- Where the mods' checks go: the town mart of each badge (Dewford has none,
-- so Slateport's for the second), and the tutors by badge.
local MARTS = { "RUSTBORO_CITY_MART", "SLATEPORT_CITY_MART", "MAUVILLE_CITY_MART", "LAVARIDGE_TOWN_MART",
  "PETALBURG_CITY_MART", "FORTREE_CITY_MART", "MOSSDEEP_CITY_MART", "SOOTOPOLIS_CITY_MART" }
local TUTORS = {
  [3] = { "VERDANTURF_TOWN_POKEMON_CENTER_1F" },
  [6] = { "FORTREE_CITY_POKEMON_CENTER_1F", "LILYCOVE_CITY_POKEMON_CENTER_1F" },
  [8] = { "SOOTOPOLIS_CITY_POKEMON_CENTER_1F", "EVER_GRANDE_CITY_POKEMON_LEAGUE" },
}

-- No Ground moves: the engine's battle player goes on using them against
-- those who float.
local PARTS = {
  {
    stops = require("tools.story.hoenn.stone"),
    team = { { "COMBUSKEN", 20, "EMBER", "DOUBLE_KICK", "SLASH" } },
  },
  {
    stops = require("tools.story.hoenn.knuckle"),
    town = "RUSTBORO_CITY",
    team = {
      { "COMBUSKEN", 30, "FLAMETHROWER", "DOUBLE_KICK", "SLASH" },
      { "WAILMER", 28, "SURF", "ROLLOUT" },
    },
  },
  {
    stops = require("tools.story.hoenn.dynamo"),
    town = "DEWFORD_TOWN",
    team = {
      { "COMBUSKEN", 34, "FLAMETHROWER", "DOUBLE_KICK", "SLASH" },
      { "WAILMER", 32, "SURF", "ROLLOUT" },
    },
  },
  {
    stops = require("tools.story.hoenn.heat"),
    town = "MAUVILLE_CITY",
    team = {
      { "BLAZIKEN", 44, "FLAMETHROWER", "DOUBLE_KICK", "SLASH", "ROCK_SMASH" },
      { "WAILMER", 42, "SURF", "ROLLOUT" },
    },
  },
  {
    stops = require("tools.story.hoenn.balance"),
    town = "LAVARIDGE_TOWN",
    team = {
      { "BLAZIKEN", 50, "FLAMETHROWER", "DOUBLE_KICK", "SLASH", "ROCK_SMASH" },
      { "WAILMER", 48, "SURF", "ROLLOUT" },
    },
  },
  {
    stops = require("tools.story.hoenn.feather"),
    town = "MAUVILLE_CITY",
    surf = true,
    team = {
      { "BLAZIKEN", 54, "FLAMETHROWER", "DOUBLE_KICK", "SLASH", "ROCK_SMASH" },
      { "WAILORD", 52, "SURF", "ICE_BEAM" },
    },
  },
  {
    stops = require("tools.story.hoenn.mind"),
    town = "FORTREE_CITY",
    surf = true,
    team = {
      { "BLAZIKEN", 60, "FLAMETHROWER", "DOUBLE_KICK", "SLASH", "STRENGTH" },
      { "WAILORD", 58, "SURF", "ICE_BEAM" },
      { "SWELLOW", 56, "FLY", "FACADE" },
    },
  },
  {
    stops = require("tools.story.hoenn.rain"),
    surf = true,
    team = {
      { "BLAZIKEN", 66, "FLAMETHROWER", "ROCK_SMASH", "SLASH", "STRENGTH" },
      { "WAILORD", 64, "SURF", "DIVE", "ICE_BEAM" },
      { "SWELLOW", 62, "FLY", "FACADE" },
    },
  },
  {
    stops = require("tools.story.hoenn.league"),
    town = "SOOTOPOLIS_CITY",
    -- The gym's cracked ice drops the bot a floor on its way out.
    through = { SOOTOPOLIS_CITY_GYM_B1F = "SOOTOPOLIS_CITY_GYM_1F" },
    surf = true,
    team = {
      { "BLAZIKEN", 74, "FLAMETHROWER", "ROCK_SMASH", "SLASH", "STRENGTH" },
      { "WAILORD", 72, "SURF", "WATERFALL", "ICE_BEAM" },
      { "SWELLOW", 70, "FLY", "FACADE" },
    },
  },
}

-- Maps are written here without the game's prefix.
local function prefixed(prefix, maps)
  local out = {}
  for key, map in pairs(maps) do out[key] = prefix .. map end
  return out
end

local function partsOf(prefix)
  local out = {}
  for i, part in ipairs(PARTS) do
    local through = part.through and {}
    for from, to in pairs(part.through or {}) do through[prefix .. from] = prefix .. to end
    out[i] = setmetatable({ town = part.town and prefix .. part.town, through = through }, { __index = part })
  end
  return out
end

return function(version)
  local prefix = version == "ruby" and "RU_" or "SA_"
  local tutors = {}
  for badges, maps in pairs(TUTORS) do tutors[badges] = prefixed(prefix, maps) end
  return {
    version = version,
    helper = "tools.story.hoenn.helper",
    opening = function(game) return require("tools.story.hoenn.opening").run(game) end,
    unsaved = { hall_of_fame = true },
    marts = prefixed(prefix, MARTS),
    tutors = tutors,
    parts = partsOf(prefix),
  }
end
