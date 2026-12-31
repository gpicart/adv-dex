# Advance Evolutions

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The evolutions that ask for a trade, without one. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Dex](https://github.com/gpicart/adv-dex). Its option is on the ADVANCE DEX page of OPTIONS, after BATTLE OPTIONS, with those of the other parts you have. The value belongs to the save; set before a new game, from the title screen, it goes with that new game.

| Option | Values | Default |
| --- | --- | --- |
| TRADE EVOS | OFF / ON | ON |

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

The item is spent. An evolution by level happens on a level up, so one already past 37 evolves on its next. An Everstone stops all of them, and a real trade still works. FireRed and LeafGreen keep their own rule: nothing evolves into a species over 151 before the National Dex, unless Advance Wild is there with WILD on NATIONAL.

The clerk who sells the vitamins (Lilycove Department Store 3F, Celadon Department Store 5F) also sells the items: King's Rock, Metal Coat, Dragon Scale, Up-Grade, Deep Sea Tooth, Deep Sea Scale and the evolution stones, at the game's prices. The Moon Stone, which has none, costs what the others do. In a version of A Tale Across the Sea with a clerk for the stones in Lilycove, that clerk has them.

With [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea), Kanto, Hoenn and Johto in one game, the clerks of the three sell them, and the rules are Emerald's.

Other mods read it with `mod.find("adv_evos").exports.option("tradeEvos")`: `"on"` or `"off"`.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
