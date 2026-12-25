-- The options that are still this mod's (docs/dev/dex-plan.md, "Options"):
-- the rows src/shared/Settings.lua and src/shared/OptionsPage.lua read.
-- Places 1 to 7 are the other mods' of the pack.
return {
  { key = "dexStyle", label = "DEX STYLE", place = 8, default = "device",
    values = { { "game", "GAME" }, { "device", "DEVICE" }, { "notebook", "NOTEBOOK" }, { "dark", "DARK" } } },
}
