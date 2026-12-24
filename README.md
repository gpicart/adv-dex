# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The whole Pokedex in one save, without trades, for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

Work in progress: TRADE EVOS and SHINY ODDS work; the other options are there but change nothing yet. The plan is [docs/dev/dex-plan.md](docs/dev/dex-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

## Options

OPTIONS has an ADVANCE DEX page, after BATTLE OPTIONS. Its values belong to the save: each playthrough keeps its own. Set before a new game (from the title screen's OPTIONS), they go with that new game.

| Option | Values | Default |
| --- | --- | --- |
| WILD | GAME / REGION / NATIONAL | REGION |
| TRADE EVOS | OFF / ON | ON |
| SHINY ODDS | GAME, 1/4096, 1/2048 ... 1/2, ALWAYS | 1/512 |
| DEXNAV | OFF / ON | ON |
| DEXNAV CALL | OFF / ON | ON |
| DEXNAV CHAIN | OFF / ON | ON |

Other mods read them with `mod.find("adv_dex").exports.option(key)` (`wild`, `tradeEvos`, `shinyOdds`, `dexnav`, `dexnavCall`, `dexnavChain`). `shinyOdds` answers `"game"` or the one in how many: `"512"`, `"1"` for ALWAYS.

## Trade evolutions

With TRADE EVOS on ON:

| Pokemon | How it evolves |
| --- | --- |
| Kadabra, Machoke, Graveler, Haunter | At level 37 |
| Poliwhirl, Slowpoke | King's Rock, used from the bag like a stone |
| Onix, Scyther | Metal Coat |
| Seadra | Dragon Scale |
| Porygon | Up-Grade |
| Clamperl | Deep Sea Tooth (Huntail) or Deep Sea Scale (Gorebyss) |
| Eevee, only in FireRed and LeafGreen | Sun Stone (Espeon) or Moon Stone (Umbreon) |
| Feebas, only in FireRed and LeafGreen | At level 37 |

The item is spent. An evolution by level happens on a level up, so one already past 37 evolves on its next. An Everstone stops all of them, and a real trade still works. FireRed and LeafGreen keep their own rule: nothing evolves into a species over 151 before the National Dex.

## Shiny odds

SHINY ODDS is one more roll, on top of the game's 1 in 8192, made once when a Pokemon is created for you: every wild and scripted battle, roaming Pokemon (rolled when they start to roam), gifts, starters, prizes, fossils and Eggs. GAME turns it off.

A Pokemon it makes shiny is shiny for good, also in the PC and without the mod. Its nature, gender, ability and Unown letter are the ones the game drew. Left alone: trades, the Battle Frontier, trainers' Pokemon, the first battle and the catching lessons.
