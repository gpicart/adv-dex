-- FireRed and LeafGreen's story, written by us: the engine has no story test
-- for Kanto.  Both games share it.

-- Where the mods' checks go, by badges held.  Celadon has no town mart, so
-- none for the fourth.
local MARTS = { [1] = "FR_PEWTER_CITY_MART", [2] = "FR_CERULEAN_CITY_MART", [3] = "FR_VERMILION_CITY_MART",
  [5] = "FR_FUCHSIA_CITY_MART", [6] = "FR_SAFFRON_CITY_MART", [7] = "FR_CINNABAR_ISLAND_MART",
  [8] = "FR_VIRIDIAN_CITY_MART" }
local TUTORS = {
  [4] = { "FR_LAVENDER_TOWN_POKEMON_CENTER_1F" },
  [5] = { "FR_FUCHSIA_CITY_POKEMON_CENTER_1F", "FR_SAFFRON_CITY_POKEMON_CENTER_1F" },
  [8] = { "FR_VIRIDIAN_CITY_POKEMON_CENTER_1F", "FR_INDIGO_PLATEAU_POKEMON_CENTER_1F" },
}

-- No Ground moves: the engine's battle player goes on using them against
-- those who float.
local PARTS = {
  {
    stops = require("tools.story.kanto.boulder"),
    team = { { "CHARMELEON", 20, "EMBER", "METAL_CLAW", "SCRATCH" } },
  },
  {
    stops = require("tools.story.kanto.cascade"),
    town = "FR_PEWTER_CITY",
    team = {
      { "CHARMELEON", 30, "FLAMETHROWER", "CUT", "SLASH" },
      { "WARTORTLE", 28, "WATER_GUN", "BITE" },
    },
  },
  {
    stops = require("tools.story.kanto.thunder"),
    town = "FR_CERULEAN_CITY",
    team = {
      { "CHARMELEON", 36, "FLAMETHROWER", "CUT", "DRAGON_CLAW" },
      { "WARTORTLE", 34, "SURF", "BITE" },
    },
  },
  {
    stops = require("tools.story.kanto.rainbow"),
    town = "FR_VERMILION_CITY",
    team = {
      { "CHARIZARD", 44, "FLAMETHROWER", "CUT", "DRAGON_CLAW", "AERIAL_ACE" },
      { "WARTORTLE", 42, "SURF", "BITE" },
    },
  },
  {
    stops = require("tools.story.kanto.soul"),
    town = "FR_CELADON_CITY",
    team = {
      { "CHARIZARD", 54, "FLAMETHROWER", "CUT", "DRAGON_CLAW", "AERIAL_ACE" },
      { "BLASTOISE", 52, "SURF", "STRENGTH", "BITE", "ICE_BEAM" },
    },
  },
  {
    stops = require("tools.story.kanto.marsh"),
    team = {
      { "CHARIZARD", 60, "FLAMETHROWER", "CUT", "DRAGON_CLAW", "AERIAL_ACE" },
      { "BLASTOISE", 58, "SURF", "STRENGTH", "BITE", "ICE_BEAM" },
    },
  },
  {
    stops = require("tools.story.kanto.volcano"),
    team = {
      { "CHARIZARD", 66, "FLAMETHROWER", "CUT", "DRAGON_CLAW", "AERIAL_ACE" },
      { "BLASTOISE", 64, "SURF", "STRENGTH", "BITE", "ICE_BEAM" },
    },
  },
  {
    stops = require("tools.story.kanto.plateau"),
    surf = true,
    team = {
      { "CHARIZARD", 72, "FLAMETHROWER", "CUT", "DRAGON_CLAW", "AERIAL_ACE" },
      { "BLASTOISE", 70, "SURF", "STRENGTH", "WATERFALL", "ICE_BEAM" },
      { "JOLTEON", 68, "THUNDERBOLT", "SHADOW_BALL", "BITE" },
    },
  },
}

return function(version)
  return {
    version = version,
    helper = "tools.story.kanto.helper",
    opening = function(game) return require("tools.story.kanto.opening").run(game) end,
    unsaved = { hall_of_fame = true },
    marts = MARTS,
    tutors = TUTORS,
    parts = PARTS,
  }
end
