-- The foes to hit: a Magikarp, which no type leaves unhurt, that only
-- splashes.  Its stats are made up and go by the level of who hits it, so
-- the hard side takes about ten times less than the soft one at any level.
local Dummies = {}

Dummies.MAGIKARP, Dummies.SPLASH = 129, 150
Dummies.KINDS = {
  defense = { nickname = "HARD DEF", hard = "defense", soft = "spDef" },
  special = { nickname = "HARD SPDEF", hard = "spDef", soft = "defense" },
}

function Dummies.make(kind, level)
  local row = Dummies.KINDS[kind]
  local foe = { species = Dummies.MAGIKARP, nickname = row.nickname, level = level, moves = { Dummies.SPLASH },
    maxHp = 4 * level + 10, attack = 5, spAtk = 5, speed = 1 }
  foe.hp = foe.maxHp
  foe[row.hard], foe[row.soft] = 5 * level + 5, math.floor(level / 2) + 5
  return foe
end

-- One of each, for a double battle, which only trainers have: `trainer` (a
-- foe of the game's) lends its picture and class.
function Dummies.pair(level, trainer)
  return { party = { Dummies.make("defense", level), Dummies.make("special", level) },
    trainerName = "DUMMY", trainerClassName = "DEBUG", trainerClass = trainer.trainerClass,
    trainerPic = trainer.trainerPic, gender = trainer.gender }
end

return Dummies
