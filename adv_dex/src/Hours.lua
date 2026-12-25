-- TIME OF DAY (docs/dev/day-night-plan.md, "Wild Pokemon by the hour"): which
-- species are of the night and which of the day, and what each hour does with
-- a map's slots.  Pure Lua.
--
-- At the wrong hour a species keeps half its encounters and those of the
-- right hour, on the same map, take the rest by their own shares.  None of
-- them goes past CAP times what it had: where the only one is rare, the
-- others lose less than half.  Nobody is ever at zero.
local Hours = {}

Hours.CAP = 3

-- By family, evolutions included.  The rest come at any hour.
Hours.NIGHT = [[
  RATTATA RATICATE EKANS ARBOK CLEFFA CLEFAIRY CLEFABLE VULPIX NINETALES IGGLYBUFF JIGGLYPUFF WIGGLYTUFF
  ZUBAT GOLBAT CROBAT ODDISH GLOOM VILEPLUME BELLOSSOM PARAS PARASECT VENONAT VENOMOTH MEOWTH PERSIAN
  POLIWAG POLIWHIRL POLIWRATH POLITOED TENTACOOL TENTACRUEL SHELLDER CLOYSTER GASTLY HAUNTER GENGAR
  DROWZEE HYPNO CUBONE MAROWAK STARYU STARMIE
  HOOTHOOT NOCTOWL SPINARAK ARIADOS CHINCHOU LANTURN WOOPER QUAGSIRE MURKROW MISDREAVUS GLIGAR SNEASEL
  HOUNDOUR HOUNDOOM STANTLER
  POOCHYENA MIGHTYENA SEEDOT NUZLEAF SHIFTRY SHROOMISH BRELOOM VOLBEAT ILLUMISE GULPIN SWALOT
  CARVANHA SHARPEDO CACNEA CACTURNE SEVIPER BARBOACH WHISCASH CORPHISH CRAWDAUNT SHUPPET BANETTE
  DUSKULL DUSCLOPS ABSOL
]]
Hours.DAY = [[
  CATERPIE METAPOD BUTTERFREE WEEDLE KAKUNA BEEDRILL PIDGEY PIDGEOTTO PIDGEOT SPEAROW FEAROW MANKEY PRIMEAPE
  GROWLITHE ARCANINE BELLSPROUT WEEPINBELL VICTREEBEL PONYTA RAPIDASH FARFETCHD DODUO DODRIO KRABBY KINGLER
  HORSEA SEADRA KINGDRA GOLDEEN SEAKING TAUROS
  SENTRET FURRET LEDYBA LEDIAN NATU XATU AZURILL MARILL AZUMARILL HOPPIP SKIPLOOM JUMPLUFF SUNKERN SUNFLORA
  YANMA GIRAFARIG CORSOLA MANTINE SKARMORY MILTANK
  WURMPLE SILCOON BEAUTIFLY CASCOON DUSTOX LOTAD LOMBRE LUDICOLO TAILLOW SWELLOW WINGULL PELIPPER
  SURSKIT MASQUERAIN NUMEL CAMERUPT SPINDA SWABLU ALTARIA ROSELIA ZANGOOSE TROPIUS LUVDISC
]]

-- { [species] = "night" or "day" }; `numberOf(name)` is the engine's.
function Hours.sides(numberOf)
  local out = {}
  for side, names in pairs({ night = Hours.NIGHT, day = Hours.DAY }) do
    for name in names:gmatch("%S+") do
      local species = numberOf(name)
      if species then out[species] = side end
    end
  end
  return out
end

-- What a map's area does at `hour` ("night" or "day"): `chance`, the part of
-- its encounters in which the other half's slots change hands, and the slots
-- that take them, each with its weight.  `rows` = { { slot, weight } ... },
-- every slot anybody can be met in there.  Nil when nothing changes.
function Hours.plan(rows, sides, hour)
  local wrong, right, takers = 0, 0, {}
  for _, row in ipairs(rows) do
    local side = sides[row.slot.species]
    if side == hour then
      right, takers[#takers + 1] = right + row.weight, row
    elseif side then
      wrong = wrong + row.weight
    end
  end
  if wrong == 0 or right == 0 then return nil end
  return { chance = math.min(1 / 2, (Hours.CAP - 1) * right / wrong), takers = takers, total = right, lost = wrong }
end

-- What `weight` of a species becomes under `plan`, at `hour`.
function Hours.weight(plan, side, hour, weight)
  if not (plan and side) then return weight end
  if side ~= hour then return weight * (1 - plan.chance) end
  return weight * (1 + plan.lost * plan.chance / plan.total)
end

-- The slot that takes them this time; `at` from 0 to 1.
function Hours.taker(plan, at)
  local left = at * plan.total
  for _, row in ipairs(plan.takers) do
    left = left - row.weight
    if left < 0 then return row.slot end
  end
  return plan.takers[#plan.takers].slot
end

-- A copy of `slots` where, from `from` to `to`, those of the other half are
-- `taker`.
function Hours.swap(slots, from, to, sides, hour, taker)
  local out = {}
  for i = 1, #slots do
    local side = sides[slots[i].species]
    out[i] = i >= from and i <= to and side and side ~= hour and taker or slots[i]
  end
  return out
end

return Hours
