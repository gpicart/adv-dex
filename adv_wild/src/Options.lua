-- This mod's options (docs/dev/dex-plan.md, "Options"): the rows
-- src/shared/Settings.lua and src/shared/OptionsPage.lua read.
return {
  { key = "wild", label = "WILD", place = 1, default = "region",
    values = { { "game", "GAME" }, { "region", "REGION" }, { "national", "NATIONAL" } } },
  { key = "timeOfDay", label = "TIME OF DAY", place = 2, default = "on",
    values = { { "off", "OFF" }, { "on", "ON" } } },
}
