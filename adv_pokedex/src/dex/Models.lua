-- The new Pokedex's other models are won: the gym leader who makes it a
-- number of badges gives a key item for each, and using it changes DEX STYLE.
-- The professor keeps the ones that did not fit in the bag, or that a save
-- from before the mod had the badges for.  With the first of them comes the
-- DEX CASE, for the look it had.
local Models = {}

Models.OWNER = "adv_pokedex:models"

-- The numbers are fixed and the same in the five games: a save holds an item
-- by its number, so a row never changes its own.  Advance Moves' mods
-- have 700 to 710, and TMs from 751.
Models.ROWS = {
  { style = "notebook", item = "FIELD_NOTEBOOK", number = 900, name = "NOTEBOOK", badges = 4,
    description = "A notebook for\nthe POKéDEX. Use\nit for its look.",
    used = "The POKéDEX now looks like the\nNOTEBOOK!" },
  { style = "dark", item = "DARK_CASE", number = 901, name = "DARK CASE", badges = 8,
    description = "A dark case for\nthe POKéDEX. Use\nit for its look.",
    used = "The POKéDEX is now in its\nDARK CASE!" },
}
Models.CASE = { style = "device", item = "DEX_CASE", number = 902, name = "DEX CASE",
  description = "The POKéDEX's own\ncase. Use it for\nits first look.",
  used = "The POKéDEX is back in its\nown case!" }

Models.EFFECT = "ADV_DEX_MODEL"

local PROFESSORS = {
  rse = { map = "LITTLEROOT_TOWN_PROFESSOR_BIRCHS_LAB", localId = 2, name = "BIRCH" },
  frlg = { map = "OAKS_LAB", localId = 4, name = "OAK" },
}
Models.PROFESSORS = PROFESSORS

local TEXT = {
  leader = "That makes %d BADGES! You've earned\\nthis, too.",
  professor = "%d BADGES already! There is something\\nI have been keeping for you.",
  after = "Use it from your BAG and the POKéDEX\\nwill take its look.",
  case = "And this is the POKéDEX's own case.\\nUse it when you want to go back.",
  already = "The POKéDEX looks like that already.",
  leaderFull = "Oh, your BAG is full. PROF. %s\\nwill keep it for you.",
  professorFull = "Your BAG is full.\\nCome back when there's room.",
}

-- Two joined regions have leaders and a professor each, so the keys say whose
-- they are.
local function key(env, name) return ("%s:%s:%s"):format(Models.OWNER, env.region, name) end

local byNumber, byStyle = {}, {}
for _, row in ipairs(Models.ROWS) do byNumber[row.number], byStyle[row.style] = row, row end
byNumber[Models.CASE.number] = Models.CASE

-- What using one does: its look.  Who has no DEX CASE yet goes back with the
-- one in use.
--   env            has(number), as in `owns`
--   style(value)   DEX STYLE's value, set first when `value` is given
function Models.use(env, style, number)
  local row = byNumber[number]
  if not row then return "failed" end
  if style() == row.style then
    if row == Models.CASE or env.has(Models.CASE.number) then return "kept", { TEXT.already } end
    row = Models.CASE
  end
  style(row.style)
  return "kept", { row.used }
end

-- The key items, in `content` (mod.content); `env` and `style` as in `use`.
-- Returns the ids refused.
function Models.register(content, env, style)
  local refused = {}
  content.item_effects:register(Models.EFFECT, {
    field = true, battle = false, use = function(ctx) return Models.use(env, style, ctx.item.id) end,
  })
  for _, row in ipairs(Models.items()) do
    local ok, reason = content.items:register(row.item, { name = row.name, index = row.number, price = 0,
      pocket = "KEY_ITEMS", effect = Models.EFFECT, description = row.description })
    if not ok then refused[#refused + 1] = row.item .. " (" .. tostring(reason) .. ")" end
  end
  return refused
end

-- The rows of every item, the DEX CASE's with them.
function Models.items()
  local out = { Models.CASE }
  for _, row in ipairs(Models.ROWS) do out[#out + 1] = row end
  return out
end

-- Whether the save has a style: those with no item, always.
--   env.has(number)   in the bag now;   env.save   the mod's bucket.
function Models.owns(env, style)
  local row = byStyle[style]
  return not row or env.save:get("model." .. style) == true or env.has(row.number)
end

-- For a test (src/Tests.lua): the save has a style, or never had it.
--   env.put(number, on)   in the bag, or out of it;   style   as in `use`.
function Models.set(env, style, on, look)
  local row = assert(byStyle[style], "no model " .. tostring(style))
  env.save:set("model." .. style, on or nil)
  env.put(row.number, on)
  if on then env.put(Models.CASE.number, true) end
  if not on and look() == style then look("device") end
end

-- Those that so many badges give and the save has not.
function Models.due(env, badges)
  local out = {}
  for _, row in ipairs(Models.ROWS) do
    if badges >= row.badges and not Models.owns(env, row.style) then out[#out + 1] = row end
  end
  return out
end

-- Those that badge number `count` itself wins: a leader says how many it
-- makes, so what an earlier one won is left for the professor.
function Models.earned(env, count)
  local out = {}
  for _, row in ipairs(Models.due(env, count)) do
    if row.badges == count then out[#out + 1] = row end
  end
  return out
end

-- What the Pokedex tells when the professor of `env`'s region has one, or nil.
function Models.news(env)
  local state = env.state()
  if #Models.due(env, state.badges) == 0 then return nil end
  return "PROF. " .. PROFESSORS[state.family].name .. " HAS A GIFT FOR YOU"
end

-- The scripts by key that give `rows`, one at a time, and the first one's.
--   who = { name, start, stop, after }: "leader" or "professor", the rows
--   around the talk, and the script to go on to with nothing to give.
-- The DEX CASE goes last, to who has none; with no room it comes later
-- (`giveCase`).
function Models.build(R, env, rows, who)
  local scripts, first, full = {}, who.after, key(env, who.name .. "Full")
  scripts[full] = R.append(R.say(full), who.stop)
  local case, done = key(env, who.name .. "Case"), key(env, who.name .. "Done")
  scripts[done] = R.append({}, who.stop)
  scripts[case] = R.append(R.ifHas(Models.CASE.number, done), R.say(key(env, "case")))
  R.append(R.append(scripts[case], R.give(Models.CASE.number, done)), who.stop)
  for i = #rows, 1, -1 do
    local row, name = rows[i], key(env, who.name .. "." .. rows[i].style)
    local script = R.append(R.ifHas(row.number, first), who.start)
    R.append(script, R.say(name))
    R.append(script, R.give(row.number, full))
    R.append(script, R.say(key(env, "after")))
    scripts[name], first = R.append(script, R.jump(case)), name
  end
  return scripts, first
end

local function writeTexts(env, bundle)
  local texts = { after = TEXT.after, case = TEXT.case, professorFull = TEXT.professorFull,
    leaderFull = TEXT.leaderFull:format(PROFESSORS[env.state().family].name) }
  for _, row in ipairs(Models.ROWS) do
    for _, who in ipairs({ "leader", "professor" }) do texts[who .. "." .. row.style] = TEXT[who]:format(row.badges) end
  end
  for name, text in pairs(texts) do bundle.text[key(env, name)] = env.toText(text) end
end

-- Where a script ends, past the jumps it always makes.
local function lastOf(scripts, name)
  for _ = 1, 8 do
    local onward
    for _, row in ipairs(scripts[name]) do
      if row.op == "goto" then onward = row.target end
    end
    if not (onward and scripts[onward]) then return name end
    name = onward
  end
  return name
end

local function sets(rows, flags)
  for _, row in ipairs(rows) do
    if row.op == "setflag" and flags[row.flag] then return true end
  end
  return false
end

-- Every leader calls `leader`, a script, as their talk ends, after the badge and
-- the TM.  Answers how many do.
function Models.hookLeaders(scripts, flags, leader)
  local ends, count = {}, 0
  for name, rows in pairs(scripts) do
    if sets(rows, flags) then ends[lastOf(scripts, name)] = true end
  end
  for name in pairs(ends) do
    local rows, at = {}, nil
    for i, row in ipairs(scripts[name]) do
      rows[i] = row
      if row.op == "release" then at = i end
    end
    if at then
      table.insert(rows, at, { op = "call", leader, target = leader })
      scripts[name], count = rows, count + 1
    end
  end
  return count
end

local function professorsTalk(env, bundle)
  local professor = PROFESSORS[env.state().family]
  local map = bundle.events and bundle.events[env.mapId(professor.map)]
  for _, object in ipairs(map and map.objects or {}) do
    if object.localId == professor.localId then return object.scriptKey end
  end
end

-- Once for each time the game reads its scripts.
local function prepare(env, bundle, talk)
  if bundle.scripts[key(env, "own")] then return end
  bundle.scripts[key(env, "own")] = bundle.scripts[talk]
  bundle.scripts[key(env, "return")] = { { op = "return" } }
  local flags = {}
  for i = 1, 8 do flags[env.flagId(("FLAG_BADGE%02d_GET"):format(i)) or 0] = true end
  Models.hookLeaders(bundle.scripts, flags, key(env, "leader"))
  writeTexts(env, bundle)
end

-- The DEX CASE for a save that has another model and not that one: from before
-- there was one, or with the bag full.
local function giveCase(env)
  if env.has(Models.CASE.number) then return end
  for _, row in ipairs(Models.ROWS) do
    if env.has(row.number) then return env.put(Models.CASE.number, true) end
  end
end

-- What the leaders and the professor have to give now.  A leader's badge is
-- counted before it is won: nobody else's talk gets there.
function Models.refresh(R, env)
  for _, row in ipairs(Models.ROWS) do
    if env.has(row.number) then env.save:set("model." .. row.style, true) end
  end
  giveCase(env)
  local bundle = env.state() and env.bundle()
  local talk = bundle and bundle.scripts and professorsTalk(env, bundle)
  if not talk or not bundle.scripts[talk] then return end
  prepare(env, bundle, talk)
  local function put(name, rows, who)
    local scripts, first = Models.build(R, env, rows, who)
    for id, script in pairs(scripts) do bundle.scripts[id] = script end
    bundle.scripts[name] = first == who.after and bundle.scripts[first] or R.jump(first)
  end
  local badges = env.state().badges
  put(key(env, "leader"), Models.earned(env, badges + 1), { name = "leader", start = {}, stop = { { op = "return" } },
    after = key(env, "return") })
  put(talk, Models.due(env, badges), { name = "professor", start = { { op = "lock" }, { op = "faceplayer" } },
    stop = R.finish(), after = key(env, "own") })
end

-- env = Legends', of one region, and { has(number) }; state().badges are
-- every region's.
function Models.install(R, env, events)
  local function refresh() Models.refresh(R, env) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Models
