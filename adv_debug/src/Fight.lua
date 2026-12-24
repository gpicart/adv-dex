-- Starts a test battle from the menu.  A loss does not black out: the
-- party is healed and the player stays where they stood.  After it the game
-- goes back to what it was (src/Snapshot.lua) unless `keep` is on.
--
-- It is what the other pages fight with, through the exports:
--
--   fight:trainer(id, opts)     a trainer of the game, built by the engine
--   fight:start(foe, opts)      a foe as the engine's BattleBridge takes it
--
-- opts: onOver(result), after the game is put back; the rest goes to the
-- engine (wild, double, song...).
local MODULE = ...
local Snapshot = require(MODULE:gsub("Fight$", "Snapshot"))

local Fight = {}
Fight.__index = Fight

-- env = { parts (the engine's modules), menu, log(text) }
function Fight.new(env)
  return setmetatable({ env = env, keep = false }, Fight)
end

-- Why the party cannot fight, or nil.
function Fight.problem(party, double)
  local able = 0
  for _, mon in ipairs(party or {}) do
    if (tonumber(mon.hp) or 0) > 0 and not mon.isEgg then able = able + 1 end
  end
  if able == 0 then return "no Pokemon that can fight" end
  if double and able < 2 then return "a double battle needs two Pokemon" end
end

local CAUGHT = { caught = true, catch = true }

-- What runs when the battle ends, `keep` as it was when it began.
local function ending(self, session, opts)
  local store = self.env.parts.Space.getStore()
  local snap = not self.keep and Snapshot.take(session, store)
  return function(result)
    if snap then Snapshot.restore(snap, session, store, CAUGHT[result]) end
    self.last = result
    if opts.onOver then opts.onOver(result) end
  end
end

function Fight:start(foe, opts)
  local env, parts = self.env, self.env.parts
  local session = parts.Runtime.getSession()
  opts = opts or {}
  local double = not opts.wild and (opts.double or foe.doubleBattle) or nil
  local why = Fight.problem(session.party, double)
  if why then error(why, 0) end
  env.menu.env.touch()
  local send = {}
  for k, v in pairs(opts) do send[k] = v end
  send.onOver, send.double, send.noWhiteout = nil, double, true
  send.done = ending(self, session, opts)
  env.menu:leave()
  local ok, err = parts.BattleBridge.start(parts.Runtime._mod, parts.Runtime._game, foe, send)
  if not ok then env.log("the battle did not start: " .. tostring(err)) end
  return ok, err
end

function Fight:trainer(id, opts)
  local Trainers = self.env.parts.Trainers
  local foe = assert(Trainers.foeFromId(id), "no such trainer")
  local dialogs = Trainers.dialogs(id)
  local send = { trainerId = id, defeatText = dialogs.defeat, victoryText = dialogs.victory }
  for k, v in pairs(opts or {}) do send[k] = v end
  return self:start(foe, send)
end

return Fight
