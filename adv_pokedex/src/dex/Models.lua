-- The new Pokedex's other models are won: the gym leader who makes it a
-- number of badges gives a key item for each, and using it changes DEX STYLE.
-- The ones that did not fit in the bag, or that a save from before the mod had
-- the badges for, come from the next leader who is beaten, or from the
-- professor.  With the first of them comes the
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

local LEADERS = 8 -- of a region

local TEXT = {
  leader = "That makes %d BADGES! You've earned\\nthis, too.",
  late = "You had earned this before we met.\\nIt has been waiting for you.",
  professor = "%d BADGES already! There is something\\nI have been keeping for you.",
  after = "Use it from your BAG and the POKéDEX\\nwill take its look.",
  case = "And this is the POKéDEX's own case.\\nUse it when you want to go back.",
  already = "The POKéDEX looks like that already.",
  leaderFull = "Oh, your BAG is full. PROF. %s\\nwill keep it for you.",
  professorFull = "Your BAG is full.\\nCome back when there's room.",
}

local NEWS = { leader = "THE NEXT GYM LEADER HAS A GIFT", professor = "PROF. %s HAS A GIFT FOR YOU" }

-- Joined regions have leaders and a professor each, so the keys say whose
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

-- What the Pokedex tells when there is one to collect in `env`'s region
-- (src/dex/Homes.lua), or nil: who is the first to give it.
function Models.news(env)
  local state = env.state()
  if #Models.due(env, state.badges) == 0 then return nil end
  return state.own < LEADERS and NEWS.leader or NEWS.professor:format(env.professor().name)
end

-- The scripts by key that give `rows`, one after the other, and the first one's.
--   who = { name, start, stop, after, says(row) }: "leader" or "professor",
--   the rows around the talk, the script to go on to with nothing to give, and
--   the name of the text for each one ("<name>.<style>" without it).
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
    R.append(script, R.say(who.says and key(env, who.says(row)) or name))
    R.append(script, R.give(row.number, full))
    if i == #rows then R.append(script, R.say(key(env, "after"))) end
    scripts[name], first = R.append(script, R.jump(i == #rows and case or first)), name
  end
  return scripts, first
end

local function writeTexts(env, bundle)
  local texts = { after = TEXT.after, case = TEXT.case, late = TEXT.late, professorFull = TEXT.professorFull,
    leaderFull = TEXT.leaderFull:format(env.professor().name) }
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

-- The badge that a script gives, by its flag.
local function badgeOf(rows, flags)
  for _, row in ipairs(rows) do
    local number = row.op == "setflag" and flags[row.flag or row[1]]
    if number then return number end
  end
end

-- Where a talk is over: the row that lets the player go, or the one before it
-- that closes the words.
local function overAt(rows)
  for i = #rows, 1, -1 do
    if rows[i].op == "release" or rows[i].op == "releaseall" then
      return i > 1 and rows[i - 1].op == "closemessage" and i - 1 or i
    end
  end
end

-- Every leader calls a script as their talk ends, after the badge and the TM.
--   flags      the number of each badge, by its flag
--   leader(n)  the script of who gives badge `n`
-- Answers how many do.
function Models.hookLeaders(scripts, flags, leader)
  local ends, count = {}, 0
  for name, rows in pairs(scripts) do
    local number = badgeOf(rows, flags)
    if number then ends[lastOf(scripts, name)] = number end
  end
  for name, number in pairs(ends) do
    local at = overAt(scripts[name])
    if at then
      local rows, target = { unpack(scripts[name]) }, leader(number)
      table.insert(rows, at, { op = "call", target, target = target })
      scripts[name], count = rows, count + 1
    end
  end
  return count
end

local function professorsTalk(env, bundle)
  local professor = env.professor()
  local map = bundle.events and bundle.events[professor.map]
  for _, object in ipairs(map and map.objects or {}) do
    if object.localId == professor.localId then return object.scriptKey end
  end
end

local function leaderKey(env, number) return key(env, "leader" .. number) end

-- Once for each time the game reads its scripts.
local function prepare(env, bundle, talk)
  if bundle.scripts[key(env, "own")] then return end
  bundle.scripts[key(env, "own")] = bundle.scripts[talk]
  bundle.scripts[key(env, "return")] = { { op = "return" } }
  local flags = {}
  for i = 1, LEADERS do flags[env.badgeFlag(i) or 0] = i end
  Models.hookLeaders(bundle.scripts, flags, function(number) return leaderKey(env, number) end)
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

-- What each leader does: their gift, `first`, once their badge has been given.
-- A talk may end where that leader's other ones do (WHITNEY's in Johto), so
-- before the badge there is nothing, nor from who had given it already.
local function putLeaders(R, env, scripts, first)
  for number = 1, LEADERS do
    local flag = env.badgeFlag(number)
    scripts[leaderKey(env, number)] = R.append(env.getFlag(flag) and {} or R.ifFlag(flag, first), { { op = "return" } })
  end
end

-- What the leaders and the professor have to give now.  A leader's badge is
-- counted before it is won.
function Models.refresh(R, env)
  for _, row in ipairs(Models.ROWS) do
    if env.has(row.number) then env.save:set("model." .. row.style, true) end
  end
  giveCase(env)
  local bundle = env.state() and env.bundle()
  local talk = bundle and bundle.scripts and professorsTalk(env, bundle)
  if not talk or not bundle.scripts[talk] then return end
  prepare(env, bundle, talk)
  local badges = env.state().badges
  local function put(rows, who)
    local scripts, first = Models.build(R, env, rows, who)
    for id, script in pairs(scripts) do bundle.scripts[id] = script end
    return first
  end
  putLeaders(R, env, bundle.scripts, put(Models.due(env, badges + 1), { name = "leader", start = {},
    stop = { { op = "return" } }, after = key(env, "return"),
    says = function(row) return row.badges == badges + 1 and "leader." .. row.style or "late" end }))
  local own = key(env, "own")
  local first = put(Models.due(env, badges), { name = "professor", start = { { op = "lock" }, { op = "faceplayer" } },
    stop = R.finish(), after = own })
  bundle.scripts[talk] = first == own and bundle.scripts[own] or R.jump(first)
end

-- env = a home of src/dex/Homes.lua, with { has(number), put(number, on) }.
function Models.install(R, env, events)
  local function refresh() Models.refresh(R, env) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Models
