# Story bot: plan

A bot that plays a Gen 3 game's story by itself, on foot, from NEW GAME to the Hall of Fame, with the Advance mods installed. It is for finding what a check made at a hand-set state misses: a crash halfway, a scene that does not start, badges counted wrong, a clerk who never shows up.

Status: approved by gpicart (2026-12-25). Coded.

It does not say whether the game is fun or well balanced.

## What was tried (2026-12-25, gen1recomp v0.4.20)

The engine's own tests already walk Emerald's story: `tests/drivers/em_story_opening.lua` and `em_story_seg1.lua` to `em_story_seg4.lua`, with a path finder, talking, battles and gym puzzles (`em_story_util.lua`). They are separate: each segment starts from flags set by hand, so what one breaks the next one hides. There is no such route for FireRed, LeafGreen, Ruby or Sapphire.

A prototype joined them into one game and kept its state from one segment to the next.

| Run | Result |
| --- | --- |
| Emerald without mods | NEW GAME to the Hall of Fame, in stretches that go on from each other's save |
| Emerald with the 16 Advance mods, options as they come | NEW GAME to the Hall of Fame without a stop, 451 checks, none failed |
| The same with every option on (ULTRA, scaling, level cap, national) | NEW GAME to the Hall of Fame with the sturdy team, no check failed; in stretches, while the bot was being fixed |

About ten minutes a game with another one running beside it. Nothing that stopped the prototype was a bug of the mods or of the engine. It got stuck once, in Tabitha's battle on Mt. Chimney: the bot did not see that a line was waiting for A, and a player would have gone on. The tests were behind the game in three places: the PokeNav tutorial now opens from the START menu, the Space Center's "choose three" screen was not answered, and party menu rows are tables once a mod adds one.

## Decisions

- **Two kinds of team.** *Sturdy*, the default: the bot's Pokemon do not faint and long battles are cut short, so the story is always covered, on ULTRA too. *Fair*: only what a player would have, and the levels its battles gave. Stopping at the first loss would never have gone past the first gym or two, so where it loses it trains and tries again, and the report counts the levels it took. The second one says something about difficulty, and comes last.
- **Raising the bot's levels is not the way to be sturdy**: with LEVEL SCALING the trainers rise with it (a Lv 50 lead met Lv 45 on Route 102 before the first badge).
- **It lives here**, in `tools/story/`, development only like `adv_debug`: no Release packs it. The other repositories run it with their mods as folders.
- **It reads the engine's tests from `.upstream/`**, never a copy of them. What is behind the game is answered in our own layer.
- **What the bot is given** (its team, HMs, repels) is written in the log. Badges, flags and story items are never given: the story has to give them.

## What it checks

Always, at every step: Lua errors, a script that never ends, unknown script commands, a scene that did not leave the flag it should.

At every stop of the story (about 70 in Emerald), each mod's own checks, from one file a mod in `tools/story/checks/`:

| Mod | Check |
| --- | --- |
| adv_exp | the level cap is the one of the badges in hand; EXP is cut above it |
| adv_scaling, adv_difficulty | badges counted; the level and team of the boss just fought |
| adv_items, adv_moves | the marts' new rows and the tutors, at each town |
| adv_wild, adv_dexnav | the map's wild table answers; the DexNav opens after its call |
| adv_day, adv_pokedex, adv_shiny | the clock moves; the Pokedex opens and its count is right; SHINY ODDS over thousands of battles |

The game is saved, closed and continued once a badge, so what a mod keeps in the save is tried too. What was in the save is compared with what comes back.

Marts and tutors are away from the story's path: once a badge the bot is taken to them and back to its save. `adv_split`, `adv_fairy`, `adv_learn` and `adv_evos` have no check of their own yet: they are only there while the story is played.

## Pull requests

1. `tools/story/`: the runner, Emerald in one game, sturdy team, a report a stop (time, badges, map, what failed). Resume from any stop.
2. The mods' checks, and three option sets: as they come, all on, ULTRA.
3. FireRed and LeafGreen: Kanto's route, written from zero. The longest one. It is also what the two-region mod needs.
4. Ruby and Sapphire: Emerald's route with their own scenes (the Magma and Aqua parts, no Battle Frontier).
5. The fair team, and its table of levels a badge.

Kanto's route is one file a badge in `tools/story/kanto/`, over the engine's Hoenn helper with FireRed's names. Its puzzles: the bins and the gates by their switches, the arrow floors of the Rocket Hideout (`spinners.lua`), and Strength's boulders, whose pushes are searched for, not written down (`boulders.lua`). Celadon has no town mart, so the fourth badge has no mart check. The Sevii Islands are left out: the story does not need them.

Ruby and Sapphire's route is one file a badge in `tools/story/hoenn/`. Their flags and people are not Emerald's, so its tests do not play there: the stops are ours, on the engine's helper with the names changed as it is read (`engine_part.lua`), and only a few of the tests' tools are borrowed (the turning gates in Fortree, FLY, DIVE, the ice in Sootopolis). The two games share everything but the team's hideout in Lilycove.

After each engine update, a run without mods first says whether a failure is the engine's or ours.
