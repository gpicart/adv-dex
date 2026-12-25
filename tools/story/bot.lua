-- The bot: plays a game's stops one after another in one game.
local EnginePart = require("tools.story.engine_part")
local Route = require("tools.story.route")
local Bot = {}
Bot.__index = Bot

local function menuRows() return require("src.ui.game3.party_menu").ACTIONS end

function Bot.new(game, story, report, env)
  local self = setmetatable({ game = game, story = story, report = report, env = env }, Bot)
  self.U = require("tests.drivers.util")
  self.S = require(story.helper)
  return self
end

-- The opening is a whole test of its own, which closes the game at its end.
function Bot:opening()
  local quit, code = love.event.quit, nil
  love.event.quit = function(exit) code = exit or 0 end
  assert(loadfile(self.story.opening))()(self.game)
  love.event.quit = quit
  return code == 0
end

-- One helper for every part, so a failure and a battle are counted once.
function Bot:prepare()
  local S, U = self.S, self.U
  local d = S.new("story", self.env.out)
  S.new = function() return d end
  require("tools.story.battles").install(S, U)
  require("tools.story.answers").install(S, U)
  require("tools.story.gifts").watch(S, self.report)
end

function Bot:route()
  local parts = {}
  for i, part in ipairs(self.story.parts) do parts[i] = EnginePart.stops(part.file, menuRows) end
  return Route.join({ id = "opening", run = function() return self:opening() end }, parts)
end

function Bot:giveTeam(team)
  self.S.session().party = {}
  for _, row in ipairs(team) do
    local moves = {}
    for i = 3, #row do moves[#moves + 1] = "MOVE_" .. row[i] end
    self.S.giveMon("SPECIES_" .. row[1], row[2], moves)
  end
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
  self:giveTeam(part.team)
  self.S.canSurf = part.surf or false
  self:walkTo(part)
  self.S.canSurf = part.surf or false
end

function Bot:resume(id)
  for _ = 1, 900 do
    if self.game.phase == "boot" and self.game.boot then break end
    self.U.wait(1)
  end
  assert(self.S.loadCheckpoint(self.game, id), "no save after " .. id .. " in " .. self.env.saves)
end

function Bot:badges()
  local n = 0
  for i = 1, 8 do
    if self.S.flag(("FLAG_BADGE%02d_GET"):format(i)) then n = n + 1 end
  end
  return n
end

function Bot:state()
  local state = { memory = math.floor(collectgarbage("count") / 1024) }
  local session = self.S.session()
  if not session then return state end
  state.map, state.badges = session.map, self:badges()
  state.level = session.party[1] and session.party[1].level
  return state
end

-- Unknown commands and errors that scripts only write to the log.
function Bot:readLogs()
  local logs = self.S.d.vmLogs
  for i = (self.logsRead or 0) + 1, #logs do self.report:fail("log: " .. logs[i]) end
  self.logsRead = #logs
end

-- Plays one stop; false when the story cannot go on after it.
function Bot:play(stop)
  local report, started = self.report, os.time()
  report:open(stop.id)
  local ok, result = xpcall(function()
    if stop.enters then self:enter(stop.enters) end
    return stop.run(self.game)
  end, debug.traceback)
  if not ok then report:fail(tostring(result)) end
  local goesOn = ok and result ~= false
  if ok and not goesOn then report:fail("the story stopped here; script " .. tostring(self.S.vmWhere())) end
  self:readLogs()
  if goesOn and not self.story.unsaved[stop.id] then self.S.saveCheckpoint(self.game, stop.id) end
  if #report.row.failed > 0 then self.U.shot(self.game, self.env.out .. "/failed-" .. stop.id .. ".png") end
  print("[story] " .. report:close(os.time() - started, self:state()))
  return goesOn
end

function Bot:run()
  self:prepare()
  local stops = self:route()
  local first, last = Route.range(stops, self.env.from, self.env.to, self.story.unsaved)
  if first > 1 then
    self:resume(stops[first - 1].id)
    self.S.canSurf = self.S.hasItem("ITEM_HM03")
  end
  for i = first, last do
    if not self:play(stops[i]) then return false end
  end
  return self.report.failures == 0
end

return Bot
