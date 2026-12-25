-- This mod's option (docs/dev/dex-plan.md, "Options"): the row
-- src/shared/Settings.lua and src/shared/OptionsPage.lua read.
return {
  { key = "dexStyle", label = "DEX STYLE", place = 8, default = "device",
    values = { { "game", "GAME" }, { "device", "DEVICE" }, { "notebook", "NOTEBOOK" }, { "dark", "DARK" } } },
}
