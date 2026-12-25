-- The story bot's driver: tools/story/run.sh runs it (POKEPORT_DRIVER).
local ROOT = assert(os.getenv("ADV_MODS_ROOT"), "run it with tools/story/run.sh")
package.path = ROOT .. "/?.lua;" .. package.path

local Bot = require("tools.story.bot")
local Report = require("tools.story.report")

local function environment()
  return {
    version = os.getenv("ADV_DRIVER_VERSION"),
    from = os.getenv("STORY_FROM"),
    to = os.getenv("STORY_TO"),
    out = assert(os.getenv("POKEPORT_SHOT_DIR")),
    saves = assert(os.getenv("EM_STORY_CKPT")),
  }
end

local function modNames(game)
  local ids = {}
  for id in pairs(game.mods and game.mods.exports or {}) do ids[#ids + 1] = id end
  table.sort(ids)
  return #ids > 0 and table.concat(ids, ", ") or "no mods"
end

-- Every line printed goes past the report, which counts the checks in them.
local function listen(report)
  local original = print
  print = function(...) -- luacheck: ignore 121
    report:read(tostring((...)))
    return original(...)
  end
end

return function(game)
  io.stdout:setvbuf("line")
  local env = environment()
  local report = Report.new(env.out .. "/report.md", ("%s, with %s"):format(env.version, modNames(game)))
  listen(report)
  local story = require("tools.story." .. env.version)
  local ok, result = xpcall(function() return Bot.new(game, story, report, env):run() end, debug.traceback)
  if not ok then print("[story] " .. tostring(result)) end
  local good = ok and result
  print(("[story] %s: %s"):format(good and "passed" or "FAILED", report:summary()))
  love.event.quit(good and 0 or 1)
end
