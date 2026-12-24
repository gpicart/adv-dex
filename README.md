# Advance Dex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The whole Pokedex in one save, without trades, for the Gen 3 games (Ruby, Sapphire, Emerald, FireRed, LeafGreen): trade evolutions without a trade, wild Pokemon of the other versions or of every region, a DexNav, shiny odds, and a Pokedex that knows all of it.

Work in progress: the options are there, but none of them changes the game yet. The plan is [docs/dev/dex-plan.md](docs/dev/dex-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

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
