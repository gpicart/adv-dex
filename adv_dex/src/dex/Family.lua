-- The evolution families: who evolves into whom, and how, in words that
-- follow TRADE EVOS (adv_evos/src/TradeEvos.lua).  Pure Lua over the game's rows.
local Family = {}

-- The engine's evolution methods (src/core/game3/evolution.lua).
local TEXTS = {
  [1] = "HAPPY", [2] = "HAPPY, DAY", [3] = "HAPPY, NIGHT", [5] = "TRADE", [15] = "BEAUTY",
}
local LEVELS = {
  [4] = "LV %d", [8] = "LV %d, ATK>DEF", [9] = "LV %d, ATK=DEF", [10] = "LV %d, ATK<DEF",
  [11] = "LV %d, BY CHANCE", [12] = "LV %d, BY CHANCE", [13] = "LV %d", [14] = "LV %d, FREE SLOT",
}
local TRADE, TRADE_ITEM, ITEM, BEAUTY = 5, 6, 7, 15
local CLOCK_STONES = { [2] = 93, [3] = 94 }
-- What a parent has to hold, by the baby.
Family.INCENSE = { AZURILL = "SEA INCENSE", WYNAUT = "LAX INCENSE" }

-- One row in words.  `rules` = { kanto, tradeEvos, level, item(id) }.
function Family.how(row, rules)
  local method = row.method
  if LEVELS[method] then return LEVELS[method]:format(row.param) end
  if method == ITEM then return rules.item(row.param) end
  if method == TRADE_ITEM then
    return rules.tradeEvos and rules.item(row.param) or "TRADE, " .. rules.item(row.param)
  end
  if rules.tradeEvos then
    if method == TRADE or (method == BEAUTY and rules.kanto) then return "LV " .. rules.level end
    if rules.kanto and CLOCK_STONES[method] then return rules.item(CLOCK_STONES[method]) end
  end
  return TEXTS[method] or "?"
end

-- env: last (the highest species number), evolutions(species), rules(),
-- eggOf(species), species(name).
function Family.new(env)
  local self, before, parents = {}, nil, nil

  local function readBefore()
    before = {}
    for species = 1, env.last do
      for _, row in ipairs(env.evolutions(species)) do
        before[row.target] = before[row.target] or { from = species, row = row }
      end
    end
  end

  -- Who it evolves from, { from, how }; nil for the first of a family.
  function self.from(species)
    if not before then readBefore() end
    local found = before[species]
    return found and { from = found.from, how = Family.how(found.row, env.rules()) }
  end

  function self.first(species)
    local at = species
    for _ = 1, 3 do
      local found = self.from(at)
      if not found then break end
      at = found.from
    end
    return at
  end

  -- The whole family as { from, to, how } steps.
  function self.steps(species)
    local out, rules = {}, env.rules()
    local function walk(from)
      for _, row in ipairs(env.evolutions(from)) do
        out[#out + 1] = { from = from, to = row.target, how = Family.how(row, rules) }
        walk(row.target)
      end
    end
    walk(self.first(species))
    return out
  end

  local function readParents()
    parents = {}
    for species = 1, env.last do
      local egg = env.eggOf(species)
      if egg and egg ~= species and not parents[egg] then parents[egg] = species end
    end
  end

  -- Whose eggs it comes from: { species, note }.
  function self.parent(species)
    if not parents then readParents() end
    if not parents[species] then return nil end
    local note = "DAY CARE"
    for name, incense in pairs(Family.INCENSE) do
      if env.species(name) == species then note = "HOLDING " .. incense end
    end
    return { species = parents[species], note = note }
  end
  return self
end

-- How a page draws `steps`: "line" when each comes from the one before, and
-- then { species, how } one after the other; "fan" when all come from the
-- same one; "tree" for the rest.
function Family.shape(steps)
  local chain, same, line = #steps <= 2, true, { { species = steps[1].from } }
  for i, step in ipairs(steps) do
    chain = chain and (i == 1 or step.from == steps[i - 1].to)
    same = same and step.from == steps[1].from
    line[i + 1] = { species = step.to, how = step.how }
  end
  if chain then return "line", line end
  return same and "fan" or "tree"
end

return Family
