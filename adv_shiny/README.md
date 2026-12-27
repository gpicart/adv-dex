# Advance Shiny

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

One more shiny roll for every Pokemon created for you, at the odds you choose. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Dex](https://github.com/gpicart/adv-dex). Its option is on the ADVANCE DEX page of OPTIONS, after BATTLE OPTIONS, with those of the other parts you have. The value belongs to the save; set before a new game, from the title screen, it goes with that new game.

| Option | Values | Default |
| --- | --- | --- |
| SHINY ODDS | GAME, 1/4096, 1/2048 ... 1/2, ALWAYS | 1/512 |

SHINY ODDS is one more roll, on top of the game's 1 in 8192, made once when a Pokemon is created for you: every wild and scripted battle, roaming Pokemon (rolled when they start to roam), gifts, starters, prizes, fossils and Eggs. GAME turns it off.

With [Vivid Worlds](https://github.com/poooooby/wilds-of-hoenn), which shows wild Pokemon on the map, they get their roll when they appear there and not in the battle: a shiny one is seen shiny before you touch it, at the same odds.

A Pokemon it makes shiny is shiny for good, also in the PC and without the mod. Its nature, gender, ability and Unown letter are the ones the game drew. Left alone: trades, the Battle Frontier, trainers' Pokemon, the first battle and the catching lessons.

Other mods read it with `mod.find("adv_shiny").exports.option("shinyOdds")`: `"game"` or the one in how many, `"512"`, `"1"` for ALWAYS. A mod that starts a wild battle can ask for more rolls with `encounter.shinyRolls`.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
