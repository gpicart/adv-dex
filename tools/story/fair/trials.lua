-- Plays a stop with the fair team as often as it takes.  After a loss the bot
-- goes back to its last save, puts the best against that foe in front and
-- fights again; from the third go on, with levels it did not win.  They are
-- what a player would have to train for.  When that is not enough the stop is
-- played with the sturdy team, so the story goes on, and the report says so.
local Trials = { GOES = 12, STEP = 2 }

-- Levels added before a go, on what the save has.
function Trials.levels(go) return math.max(0, go - 2) * Trials.STEP end

local function name(record)
  local info = record.trainer and require("src.core.game3.scripting.trainers").info(record.trainer)
  if not info then return "a wild " .. require("src.core.game3.pokemon").name(record.foes[1].species) end
  return ("%s %s (%d)"):format(info.className or "", info.name or "", record.trainer)
end

local function foeLevels(record)
  local out = {}
  for i, foe in ipairs(record.foes) do out[i] = foe.level end
  return table.concat(out, "/")
end

local function goBack(bot, surf)
  bot:load(bot.saved)
  bot.S.canSurf = surf
  bot.logsRead = #bot.S.d.vmLogs
  bot.inspector.battles = {}
  bot.report:restart()
end

function Trials.play(bot, stop)
  local team, row, surf = bot.team, bot.report.row, bot.S.canSurf
  for go = 1, Trials.GOES + 1 do
    team.easy = go > Trials.GOES
    row.sturdy = team.easy and 1 or 0
    team:ready(bot.badges or 0)
    row.trained = go > 1 and team:train(team.lost, team.easy and 0 or Trials.levels(go)) or 0
    team.lost = nil
    local goesOn = bot:attempt(stop)
    if not team.lost then
      team.easy = false
      return goesOn
    end
    row.lost[#row.lost + 1] =
      ("go %d, to %s with %s: %s"):format(go, name(team.lost), foeLevels(team.lost), team:describe())
    goBack(bot, surf)
  end
  error("the sturdy team lost at " .. stop.id)
end

return Trials
