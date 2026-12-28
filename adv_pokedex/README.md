# Advance Pokedex

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A new Pokedex that says how to get each Pokemon in your save: where, at what levels and how often, its family, its stats and its moves. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Dex](https://github.com/gpicart/adv-dex). Its option is on the ADVANCE DEX page of OPTIONS, after BATTLE OPTIONS, with those of the other parts you have. The value belongs to the save; set before a new game, from the title screen, it goes with that new game.

| Option | Values | Default |
| --- | --- | --- |
| DEX STYLE | GAME / DEVICE / NOTEBOOK / DARK (the last two once won) | DEVICE |

## The Pokedex

With DEX STYLE on DEVICE the Pokedex is a new one, in the colour of the game you play. GAME leaves the game's own, with its habitats.

It opens closed, with its list on the cover: 32 miniatures at a time, the ones you have never seen as grey shapes and the caught ones with a ball. A swipes the cover away and shows the entry of the one under the cursor; B brings it back.

**START** or **SELECT** opens the filters, on a page of their own: all, seen, caught or missing; the type; the first letter; the order (by number, by name, or the tallest, smallest, heaviest or lightest first); and, once you have the National Pokedex, which of them is on the cover (in Ruby, Sapphire and Emerald, L and R too). A picks one, a type or a letter picked again is let go, and at the foot you see how many fit and the first of them. The types and letters that would find none are pale. SELECT clears them all and B goes back to the list.

The type and the letter leave the unseen ones out. In an order by name they go last, and by size so do those you have not caught.

| Tab | What it says |
| --- | --- |
| INFO | Category, height, weight, abilities and the game's text; SELECT shows it beside you, each with its size |
| WHERE | How to get it in this save, on the map of the region; SELECT shows it as a list: each place with the way, the levels and how often it appears, and gifts, Eggs, legendaries, tickets, swaps, prizes and who it evolves from |
| STATS | Base stats, catch rate, gender and egg groups |
| EVO | The whole family and how each one evolves |
| MOVES | What it learns by level, with type and power |

- Left and right turn the tabs, up and down go to the next Pokemon you have seen, A shows the next page of a long tab (or plays the cry), and B goes back to the cover.
- On the map of WHERE the places where it is found on land are red, the ones in the water blue, and gifts, swaps and legendaries orange; a dot is a cave or a tower. The one that blinks is told at the foot, and A goes to the next one, the likeliest first. With several regions, L and R change the region, and a red dot by its name says which ones have the Pokemon.
- What [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md)'s WILD put in the game is in orange. A place with several floors is one row, with its best floor's share.
- INFO, STATS and MOVES wait until you catch it; WHERE and EVO help from the moment you see it.

## A new catch

The first time you catch a Pokemon its entry opens here too, marked NEW, before the game asks for a nickname. Left and right turn its tabs, A shows what is left to read and then goes on with the battle, and B goes on at once.

## Other models

The gym leader of your fourth badge, whoever it is, gives you a key item, the **NOTEBOOK**. Use it and the Pokedex becomes a field notebook, with photos of the Pokemon where they live. The **DEX CASE** comes with it: use that one to go back. The leader of your eighth badge gives you the **DARK CASE**: a dark Pokedex in the colours of each Pokemon's types, with its picture twice the size; there, A on INFO shows and hides the game's text. Everything else works the same, and DEX STYLE has each one from then on. If your bag was full, or your save already had the badges, the next gym leader you beat gives you what is waiting, and so does the professor in the lab. The Pokedex says so when you open it.

## With other mods

- **A Tale Across the Sea**: WHERE has its maps. It opens on the region you are in, A goes through the places there, and L and R change the region.
- **Advance Wild**: WHERE counts its guests, its legendaries and its tickets, with both shares of the Pokemon that come out more by day or at night. On NATIONAL the National Pokedex is there from the start; without it, when the game gives it.
- **Advance Evolutions**: EVO and WHERE say how each trade evolution goes with TRADE EVOS on. Without it they say TRADE, as in the game.
- **Advance Moves**: the MOVES tab, the types and the filters use its learnsets, its moves and the Fairy type.
- **[A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea)**, Kanto and Hoenn in one game: a book for each region, the one you are in first, and WHERE with each region's places apart. A book is there once you have been to its region or seen a Pokemon of its own. The badges of every region count for the other models, and any region's leaders or professor give them: in Johto, its eight leaders and PROF. ELM.
- **Advance Challenge**: WHERE shows the levels before WILD SCALING raises them.

None of them is needed. Other mods read the option with `mod.find("adv_pokedex").exports.option("dexStyle")`, and a species' WHERE rows with `exports.where(species)`. A mod that adds regions to a game gives their books in its own `exports.pokedexBooks()` (src/dex/Books.lua).

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
