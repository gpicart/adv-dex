-- What the entry's tabs say about one Pokemon, in words and numbers.  Pure
-- Lua over the engine's `Pokemon` tables, which main.lua hands it.
local Facts = {}

local EGG_GROUPS = {
  "MONSTER", "WATER 1", "BUG", "FLYING", "FIELD", "FAIRY", "GRASS", "HUMAN-LIKE", "WATER 3", "MINERAL",
  "AMORPHOUS", "WATER 2", "DITTO", "DRAGON", "NO EGGS",
}
local ONE_GENDER = { [0] = "MALE", [254] = "FEMALE", [255] = "NO GENDER" }
local NOTHING = "?????"

-- Decimetres in feet and inches, as the games round them.
function Facts.height(decimetres)
  local inches = math.floor(decimetres * 100 / 25.4 + 0.5)
  return ("%d'%02d\""):format(math.floor(inches / 12), inches % 12)
end

-- Hectograms in pounds.
function Facts.weight(hectograms)
  return ("%.1f lbs."):format(math.floor(hectograms * 2.2046226 + 0.5) / 10)
end

function Facts.gender(ratio)
  if ONE_GENDER[ratio] then return ONE_GENDER[ratio] end
  local percent = (ratio + 1) / 256 * 100
  return (percent % 1 == 0 and "%d%% FEMALE" or "%.1f%% FEMALE"):format(percent)
end

function Facts.eggGroups(first, second)
  local text = EGG_GROUPS[first] or "?"
  if second ~= first and EGG_GROUPS[second] then text = text .. "/" .. EGG_GROUPS[second] end
  return text
end

-- `text` in lines of up to `limit`, as `width(text)` measures.
function Facts.wrap(text, limit, width)
  local lines, line = {}, ""
  for word in text:gsub("[%c]", " "):gmatch("%S+") do
    local longer = line == "" and word or line .. " " .. word
    if width(longer) > limit then
      lines[#lines + 1], line = line, word
    else
      line = longer
    end
  end
  lines[#lines + 1] = line
  return lines
end

local function abilities(Pokemon, species)
  local pair = Pokemon.abilities(species)
  local text = Pokemon.abilityName(pair[1])
  if pair[2] ~= 0 and pair[2] ~= pair[1] then text = text .. " / " .. Pokemon.abilityName(pair[2]) end
  return text
end

-- The INFO tab.  Until it is caught the Pokedex knows its number alone.
--   env = { Pokemon, state(species), text(species) }
function Facts.info(env, species)
  if env.state(species) ~= "caught" then
    return { category = NOTHING .. " POKéMON", height = NOTHING, weight = NOTHING, abilities = NOTHING,
      text = "Catch it to fill in its entry." }
  end
  local entry = env.Pokemon.dexEntry(species)
  return {
    category = entry.category .. " POKéMON", height = Facts.height(entry.height),
    weight = Facts.weight(entry.weight), abilities = abilities(env.Pokemon, species), text = env.text(species),
  }
end

-- What goes beside the player (SizePage.lua).  `env.compare(species)`: the
-- games' scales and the player's picture; `scale(number)` reads one.
function Facts.compare(env, species, scale)
  local own, entry = env.compare(species), env.Pokemon.dexEntry(species)
  return { mon = scale(own.mon), player = scale(own.player), picture = own.picture, name = own.name,
    height = Facts.height(entry.height), weight = Facts.weight(entry.weight) }
end

-- The STATS tab: { stats, total, catch, gender, eggs }.
function Facts.stats(env, species)
  local stats, meta, total = env.Pokemon.stats(species), env.Pokemon.speciesMeta(species), 0
  for _, key in ipairs({ "hp", "atk", "def", "spe", "spa", "spd" }) do total = total + stats[key] end
  return { stats = stats, total = total, catch = meta.catchRate, gender = Facts.gender(meta.genderRatio),
    eggs = Facts.eggGroups(meta.eggGroup1, meta.eggGroup2) }
end

-- The MOVES tab: { level, name, type, power, accuracy } by level; nil for
-- one with no power, or that never misses.  `env.learnset(species)`: its
-- rows by level.
function Facts.moves(env, species)
  local out = {}
  for i, row in ipairs(env.learnset(species)) do
    local id = row.move or row[2]
    local move = env.Pokemon.battleMove(id)
    out[i] = { level = row.level or row[1], name = env.Pokemon.moveName(id), type = move.type,
      power = move.power > 1 and move.power or nil, accuracy = move.accuracy > 0 and move.accuracy or nil }
  end
  return out
end

return Facts
