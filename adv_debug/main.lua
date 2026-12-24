-- Advance Debug: a debug menu to test Advance Moves, Advance Challenge and
-- Advance Dex by hand (docs/dev/debug-plan.md).  A development tool: it
-- changes the save and is never part of a Release.
--
-- This file hands each part of the menu what it needs of the engine; the
-- menu itself is src/Menu.lua.
local MODULES = {
  "Backup", "Battle", "Catalog", "Clock", "DexPage", "Fight", "Heal", "Items", "Menu", "ModPage", "Party",
  "Story", "Switches", "Warp", "World",
}

local ENGINE = {
  Audio = "core.game3.audio",
  Bag = "core.game3.bag",
  BattleBridge = "core.game3.battle_bridge",
  Collision = "core.game3.collision",
  Constants = "core.game3.constants",
  Dex = "core.game3.dex",
  Encounters = "core.game3.encounters",
  Field = "core.game3.field",
  Flags = "core.game3.scripting.flags",
  Gen3Compat = "mods.Gen3Compat",
  ItemsData = "core.game3.items_data",
  Mail = "core.game3.mail",
  Map = "core.game3.map",
  Mapsec = "ui.game3.rse.mapsec",
  ModRuntime = "mods.Runtime",
  MoveLearn = "core.game3.move_learn",
  Party = "core.game3.party",
  Player = "core.game3.player",
  PokedexData = "core.game3.pokedex_data",
  Pokemon = "core.game3.pokemon",
  Profile = "core.game3.profile",
  Rng = "core.game3.rng",
  Rtc = "core.game3.rtc",
  Runtime = "core.game3.runtime",
  SaveData = "core.SaveData",
  Sections = "import.gba.map_sections_extract",
  Sounds = "core.game3.se_ids",
  Space = "core.game3.scripting.space",
  Stack = "ui.game3.stack",
  StartMenu = "ui.game3.start_menu",
  SummaryData = "core.game3.summary_data",
  Tiles = "core.CollPermissions",
  TrainerSight = "core.game3.trainer_sight",
  Trainers = "core.game3.scripting.trainers",
  Types = "core.game3.battle.types",
  Warp = "core.game3.warp",
}

local function load(names, prefix)
  local out = {}
  for key, name in pairs(names) do out[type(key) == "number" and name or key] = require(prefix .. name) end
  return out
end

local function newMenu(m, parts, world)
  return m.Menu.new({
    open = function(layer, screen) parts.Stack.push(layer, screen, { hideBelow = true, fullscreen = true }) end,
    close = parts.Stack.pop,
    leave = function() parts.StartMenu.close(true) end,
    sound = function(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end,
    touch = world.touch, tabKey = world.tabKey,
  })
end

local function newTouch(mod, m, parts)
  return m.Backup.new(function()
    return parts.SaveData.persistenceFs(), parts.SaveData.saveFilename(parts.Runtime.getSession().version)
  end, function(text) mod.log:info("%s", text) end)
end

-- The Battle page; answers what the other pages fight with.
local function installBattle(mod, m, ctx)
  ctx.fight = m.Fight.new({ parts = ctx.parts, menu = ctx.menu,
    log = function(text) mod.log:info("%s", text) end })
  m.Battle.install(ctx)
  return ctx.fight
end

return function(mod)
  local m = load(MODULES, mod.path:gsub("[/\\]", ".") .. ".src.")
  local parts = load(ENGINE, "src.")
  local world = m.World.new(parts)
  world.touch = newTouch(mod, m, parts)
  local menu, catalog = newMenu(m, parts, world), m.Catalog.new(parts)
  m.Warp.install(menu, world)
  local party = m.Party.install(menu, parts, catalog)
  m.Items.install(menu, parts, catalog)
  local fight = installBattle(mod, m, { menu = menu, parts = parts, catalog = catalog, world = world })
  local switches = m.Switches.install(menu, parts)
  local story = m.Story.install(menu, parts, world.touch)
  m.Clock.install(menu, parts, world.touch)
  m.Heal.install(menu, parts, world.touch)
  m.ModPage.install(menu, mod.find, world.touch, m.DexPage.new(menu, parts, world))
  menu:install(mod.hooks)
  mod.exports = mod.exports or {}
  local exports = mod.exports
  exports.menu, exports.world, exports.switches, exports.party = menu, world, switches, party
  exports.story = story
  exports.fight = fight
end
