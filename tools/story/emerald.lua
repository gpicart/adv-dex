-- Emerald's story: which of the engine's own story tests are its parts, in
-- order, and what the bot does between one and the next.
--
-- Each part starts, in the engine, from flags set by hand (its "start" stop).
-- Here it goes on from the game the part before it left, so that stop is
-- skipped and only the team is given: badges, flags and items are the story's.
local DRIVERS = "tests/drivers/"

return {
  version = "emerald",
  helper = "tests.drivers.em_story_util",
  opening = DRIVERS .. "em_story_opening.lua",
  -- The game goes back to the title after the Hall of Fame: no save of ours.
  unsaved = { hall_of_fame = true, post_game = true },
  -- Where the mods' checks go: the town mart of each badge (Dewford has
  -- none, so Slateport's for the second), and the tutors by the badge at
  -- which they are visited.
  marts = { "EM_RUSTBORO_CITY_MART", "EM_SLATEPORT_CITY_MART", "EM_MAUVILLE_CITY_MART", "EM_LAVARIDGE_TOWN_MART",
    "EM_PETALBURG_CITY_MART", "EM_FORTREE_CITY_MART", "EM_MOSSDEEP_CITY_MART", "EM_SOOTOPOLIS_CITY_MART" },
  tutors = {
    [3] = { "EM_VERDANTURF_TOWN_POKEMON_CENTER_1F" },
    [6] = { "EM_FORTREE_CITY_POKEMON_CENTER_1F", "EM_LILYCOVE_CITY_POKEMON_CENTER_1F" },
    [8] = { "EM_SOOTOPOLIS_CITY_POKEMON_CENTER_1F", "EM_EVER_GRANDE_CITY_POKEMON_LEAGUE_1F" },
  },
  parts = {
    {
      file = DRIVERS .. "em_story_seg1.lua",
      team = {
        { "TORCHIC", 20, "SCRATCH", "GROWL", "FOCUS_ENERGY", "EMBER" },
      },
    },
    {
      file = DRIVERS .. "em_story_seg2.lua",
      town = "EM_MAUVILLE_CITY",
      team = {
        { "BLAZIKEN", 50, "SLASH", "DOUBLE_KICK", "EMBER" },
        { "AZUMARILL", 45, "BUBBLE_BEAM", "ROLLOUT", "DEFENSE_CURL" },
      },
    },
    {
      file = DRIVERS .. "em_story_seg3.lua",
      town = "EM_FORTREE_CITY",
      surf = true,
      team = {
        { "BLAZIKEN", 70, "SKY_UPPERCUT", "FLAMETHROWER", "STRENGTH", "ROCK_SMASH" },
        { "AZUMARILL", 68, "SURF", "ICE_BEAM", "BODY_SLAM" },
        { "SWELLOW", 64, "FLY", "AERIAL_ACE", "QUICK_ATTACK" },
        { "MANECTRIC", 66, "THUNDERBOLT", "CRUNCH", "QUICK_ATTACK" },
      },
    },
    {
      file = DRIVERS .. "em_story_seg4.lua",
      town = "EM_SOOTOPOLIS_CITY",
      -- The gym's cracked ice drops the bot a floor on its way out.
      through = { EM_SOOTOPOLIS_CITY_GYM_B1F = "EM_SOOTOPOLIS_CITY_GYM_1F" },
      surf = true,
      team = {
        { "MANECTRIC", 80, "THUNDERBOLT", "CRUNCH", "QUICK_ATTACK", "FLASH" },
        { "BLAZIKEN", 80, "SKY_UPPERCUT", "FLAMETHROWER", "STRENGTH", "ROCK_SMASH" },
        { "AZUMARILL", 78, "SURF", "ICE_BEAM", "DIVE", "WATERFALL" },
        { "SWELLOW", 74, "FLY", "AERIAL_ACE", "QUICK_ATTACK" },
      },
    },
  },
}
