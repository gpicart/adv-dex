-- Runs the mods' own checks: one file a mod in tools/story/checks/, each a
-- table with any of
--   stop(t, own)            after every stop of the story;
--   visit(t, own, badges)   once a badge, away from the story: the bot is
--                           taken anywhere, and its save read back after.
-- `t` is this inspector and `own` what the mod exports.
local Inspector = {}
Inspector.__index = Inspector

Inspector.CHECKED = { "adv_day", "adv_dexnav", "adv_difficulty", "adv_exp", "adv_items", "adv_movesets",
  "adv_pokedex", "adv_scaling", "adv_shiny", "adv_wild" }

function Inspector.new(game, S, U, places)
  local self = setmetatable({ game = game, S = S, U = U, places = places, battles = {}, mods = {} }, Inspector)
  self.exports = game.mods and game.mods.exports or {}
  for _, id in ipairs(Inspector.CHECKED) do
    if self.exports[id] then self.mods[#self.mods + 1] = { id = id, checks = require("tools.story.checks." .. id) } end
  end
  return self
end

function Inspector:check(ok, what)
  print((ok and "PASS " or "FAIL ") .. self.mod .. ": " .. what)
  if not ok then
    self.shots = (self.shots or 0) + 1
    self.U.shot(self.game, ("%s/failed-%s-%d.png"):format(self.S.d.dir, self.mod, self.shots))
  end
  return ok
end

-- An option of any mod; nil when the mod is not there.
function Inspector:option(id, key)
  local own = self.exports[id]
  return own and own.option and own.option(key)
end

function Inspector:badges()
  local n = 0
  for i = 1, 8 do
    if self.S.flag(("FLAG_BADGE%02d_GET"):format(i)) then n = n + 1 end
  end
  return n
end

function Inspector:champion() return self.S.flag("FLAG_SYS_GAME_CLEAR") end

function Inspector:waitFor(ready, frames)
  for _ = 1, frames or 600 do
    if ready() then return true end
    self.U.wait(1)
  end
  return ready() and true or false
end

-- Straight to a place; only for visits, whose save is read back after.
function Inspector:go(map, x, y, facing)
  local Warp = require("src.core.game3.warp")
  self:waitFor(function() return not Warp.isBusy() end)
  Warp.request(require("src.core.game3.runtime")._mod, self.game, map, x, y, facing, {})
  local there = self:waitFor(function()
    return require("src.core.game3.objects")._mapId == map and not Warp.isBusy()
  end)
  self.U.wait(30)
  return there
end

function Inspector:press(key, times, wait)
  for _ = 1, times or 1 do
    self.U.tap(self.game, key)
    self.U.wait(wait or 8)
  end
end

-- Presses a key until something is so.
function Inspector:pressUntil(key, ready, times)
  for _ = 1, times or 15 do
    if ready() then return true end
    self:press(key, 1, 20)
  end
  return ready() and true or false
end

function Inspector:each(what, ...)
  for _, mod in ipairs(self.mods) do
    self.mod = mod.id
    if mod.checks[what] then
      local ok, err = xpcall(mod.checks[what], debug.traceback, self, self.exports[mod.id], ...)
      if not ok then self:check(false, what .. " raised: " .. tostring(err)) end
    end
  end
end

-- After a stop, unless a scene still holds the player.  A battle's fade may
-- not be over yet; one that never is would leave the player without menus.
function Inspector:stop()
  if not self.S.busy() then
    local Hud = require("src.ui.game3.hud")
    self.mod = "the game"
    if self:waitFor(function() return not Hud.busy() end) then self:each("stop")
    else self:check(false, "the player never gets the menus back") end
  end
  self.battles = {}
end

function Inspector:visit(badges) self:each("visit", badges) end

return Inspector
