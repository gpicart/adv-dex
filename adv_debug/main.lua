-- Advance Debug: a debug menu to test Advance Moves, Advance Challenge and
-- Advance Dex by hand (docs/dev/debug-plan.md).  A development tool: it
-- changes the save and is never part of a Release.
--
-- This file hands each part of the menu what it needs of the engine; the
-- menu itself is src/Menu.lua.
local MODULES = { "Backup", "Heal", "Menu", "Switches", "Warp", "World" }

local ENGINE = {
  Audio = "core.game3.audio",
  Collision = "core.game3.collision",
  Encounters = "core.game3.encounters",
  Field = "core.game3.field",
  Map = "core.game3.map",
  Mapsec = "ui.game3.rse.mapsec",
  Party = "core.game3.party",
  Player = "core.game3.player",
  Profile = "core.game3.profile",
  Runtime = "core.game3.runtime",
  SaveData = "core.SaveData",
  Sections = "import.gba.map_sections_extract",
  Sounds = "core.game3.se_ids",
  Stack = "ui.game3.stack",
  StartMenu = "ui.game3.start_menu",
  Tiles = "core.CollPermissions",
  TrainerSight = "core.game3.trainer_sight",
  Warp = "core.game3.warp",
}

local function load(names, prefix)
  local out = {}
  for key, name in pairs(names) do out[type(key) == "number" and name or key] = require(prefix .. name) end
  return out
end

local function newMenu(m, parts)
  return m.Menu.new({
    open = function(layer, screen) parts.Stack.push(layer, screen, { hideBelow = true, fullscreen = true }) end,
    close = parts.Stack.pop,
    leave = function() parts.StartMenu.close(true) end,
    sound = function(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end,
  })
end

local function newTouch(mod, m, parts)
  return m.Backup.new(function()
    return parts.SaveData.persistenceFs(), parts.SaveData.saveFilename(parts.Runtime.getSession().version)
  end, function(text) mod.log:info("%s", text) end)
end

return function(mod)
  local m = load(MODULES, mod.path:gsub("[/\\]", ".") .. ".src.")
  local parts = load(ENGINE, "src.")
  local menu, world = newMenu(m, parts), m.World.new(parts)
  world.touch = newTouch(mod, m, parts)
  m.Warp.install(menu, world)
  local switches = m.Switches.install(menu, parts)
  m.Heal.install(menu, parts, world.touch)
  menu:install(mod.hooks)
  mod.exports = mod.exports or {}
  mod.exports.menu, mod.exports.world, mod.exports.switches = menu, world, switches
end
