-- The bot: plays a game's stops one after another in one game.
local EnginePart = require("tools.story.engine_part")
local Inspector = require("tools.story.inspector")
local Options = require("tools.story.options")
local Reopen = require("tools.story.reopen")
local Route = require("tools.story.route")
local Trials = require("tools.story.fair.trials")
local Witness = require("tools.story.witness")
local Bot = {}
Bot.__index = Bot

local function menuRows() return require("src.ui.game3.party_menu").ACTIONS end

function Bot.new(game, story, report, env)
  local self = setmetatable({ game = game, story = story, report = report, env = env }, Bot)
  self.U = require("tests.drivers.util")
  self.S = require(story.helper)
  self.fair = env.team == "fair"
  self.team = self.fair and require("tools.story.fair.team").new(self.S, env.version, game.mods and game.mods.exports)
    or require("tools.story.sturdy").new(self.S)
  report.ignores = self.team.IGNORES
  return self
end

-- Emerald's opening is a test of the engine, which closes the game at its end.
local function engineOpening(path, game)
  local quit, code = love.event.quit, nil
  love.event.quit = function(exit) code = exit or 0 end
  assert(loadfile(path))()(game)
  love.event.quit = quit
  return code == 0
end

function Bot:opening()
  local opening = self.story.opening
  local play = type(opening) == "string" and function(game) return engineOpening(opening, game) end or opening
  local passed = play(self.game)
  -- Its battles were fought before the options were set.
  self.inspector.battles = {}
  for _, what in ipairs(Options.apply(self.env.options, self.inspector.exports)) do self.report:gave(what) end
  return passed
end

-- One helper for every part, so a failure and a battle are counted once.
function Bot:prepare()
  local S, U = self.S, self.U
  local d = S.new("story", self.env.out)
  S.new = function() return d end
  self.inspector = Inspector.new(self.game, S, U, self.story)
  require("tools.story.battles").install(S, U, self.team, function(record)
    table.insert(self.inspector.battles, record)
    local row = self.report.row
    if record.trainer and row then row.foe = math.max(row.foe or 0, Witness.top(record.foes)) end
  end)
  require("tools.story.answers").install(S, U)
  require("tools.story.gifts").watch(S, self.report)
end

function Bot:route()
  local parts = {}
  for i, part in ipairs(self.story.parts) do parts[i] = part.stops or EnginePart.stops(part.file, menuRows) end
  return Route.join({ id = "opening", run = function() return self:opening() end }, parts)
end

-- Out of the gym the last part ended in, on foot.
function Bot:walkTo(part)
  local S = self.S
  for _ = 1, 4 do
    local here = S.mapNow()
    if not part.town or here == part.town then return end
    local floor = part.through and part.through[here]
    S.travel(self.game, floor and { floor, part.town } or { part.town })
  end
  assert(S.mapNow() == part.town, "could not walk to " .. part.town .. ", still at " .. tostring(S.mapNow()))
end

function Bot:enter(number)
  local part = self.story.parts[number]
  if self.team.enter then self.team:enter(part) end
  self.S.canSurf = part.surf or false
  self:walkTo(part)
  self.S.canSurf = part.surf or false
end

-- Back to a save, in the same game.  The map is left first: the engine writes
-- the flags in hand as it leaves it, by then to the save just read, and does
-- not read them when the save is on the same map.
function Bot:load(id)
  require("src.core.game3.scripting.space").deactivate()
  assert(self.S.loadCheckpoint(self.game, id), "no save after " .. id .. " in " .. self.env.saves)
end

-- Goes on after the stop `id`: from the bot's own save, or, when the game
-- was closed on purpose, with CONTINUE.
function Bot:resume(id)
  self.inspector:waitFor(function() return self.game.phase == "boot" and self.game.boot end, 900)
  if self.env.reopened then self:continue() else self:load(id) end
  self.saved = id
  self.S.canSurf = self.S.hasItem("ITEM_HM03")
  self.badges = self.inspector:badges()
end

local function snapshot(self) return Reopen.snapshot(self.S.session(), self.game.mods and self.game.mods.modSave) end

-- What was saved has to be there; what moves by itself (the clock) may not be.
function Bot:continue()
  self.report:open("continue")
  local started = os.time()
  Reopen.continue(self.game, self.S, self.U)
  local lost = Reopen.missing(Reopen.read(self.env.out .. "/before-closing.txt"), snapshot(self))
  for _, line in ipairs(lost) do
    if not line:find("^mods/adv_day/") then self.report:fail("not there after CONTINUE: " .. line) end
  end
  if #lost == 0 or #self.report.row.failed == 0 then self.report:pass() end
  print("[story] " .. self.report:close(os.time() - started, self:state()))
end

-- Saves the game and leaves word for the run that opens it again.
function Bot:closeGame(nextStop)
  assert(self.game:saveGame(), "the game did not save")
  Reopen.write(self.env.out .. "/before-closing.txt", snapshot(self))
  Reopen.write(self.env.out .. "/next-stop.txt", { nextStop })
  self.report:keep(self.env.out .. "/report.lua")
end

function Bot:state()
  local state = { memory = math.floor(collectgarbage("count") / 1024) }
  local session = self.S.session()
  if not session then return state end
  state.map, state.badges = session.map, self.inspector:badges()
  state.level = session.party[1] and session.party[1].level
  if self.fair then state.team = self.team:describe() end
  return state
end

-- Unknown commands and errors that scripts only write to the log.
function Bot:readLogs()
  local logs = self.S.d.vmLogs
  for i = (self.logsRead or 0) + 1, #logs do self.report:fail("log: " .. logs[i]) end
  self.logsRead = #logs
end

-- The mods' own checks where the story stopped.  A new badge also takes the
-- bot to the marts and tutors, and back to its save.
function Bot:inspect(stop)
  if self.story.unsaved[stop.id] or not self.S.session() then return end
  self.S.saveCheckpoint(self.game, stop.id)
  self.saved = stop.id
  self.inspector:stop()
  local badges = self.inspector:badges()
  self.newBadge = badges > (self.badges or 0)
  self.badges = badges
  if not self.newBadge then return end
  self.inspector:visit(badges)
  self:load(stop.id)
end

-- One go at a stop; false when the story cannot go on after it.
function Bot:attempt(stop)
  local report = self.report
  local ok, result = xpcall(function()
    if stop.enters then self:enter(stop.enters) end
    return stop.run(self.game)
  end, debug.traceback)
  if self.team.lost then return false end
  if not ok then report:fail(tostring(result)) end
  local goesOn = ok and result ~= false
  if ok and not goesOn then report:fail("the story stopped here; script " .. tostring(self.S.vmWhere())) end
  return goesOn
end

function Bot:play(stop)
  local report, started = self.report, os.time()
  report:open(stop.id)
  -- Not in the opening nor back at the title, where there is no team.
  local tries = self.fair and self.saved and self.S.session()
  local goesOn
  if tries then goesOn = Trials.play(self, stop) else goesOn = self:attempt(stop) end
  self.newBadge = false
  if goesOn then self:inspect(stop) end
  self:readLogs()
  if #report.row.failed > 0 then self.U.shot(self.game, self.env.out .. "/failed-" .. stop.id .. ".png") end
  print("[story] " .. report:close(os.time() - started, self:state()))
  return goesOn
end

-- True when all went well, "again" to be opened again, or false.
function Bot:run()
  self:prepare()
  local stops = self:route()
  local first, last = Route.range(stops, self.env.from, self.env.to, self.story.unsaved)
  if first > 1 then self:resume(stops[first - 1].id) end
  for i = first, last do
    if not self:play(stops[i]) then return false end
    if self.newBadge and self.env.reopen and i < last then
      self:closeGame(stops[i + 1].id)
      return "again"
    end
  end
  return self.report.failures == 0
end

return Bot
