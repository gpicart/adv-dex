# Advance Wild

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The wild Pokemon your version lacks, the ones of the day and of the night, and every legendary. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Dex](https://github.com/gpicart/adv-dex). Its options are on the ADVANCE DEX page of OPTIONS, after BATTLE OPTIONS, with those of the other parts you have. The values belong to the save; set before a new game, from the title screen, they go with that new game.

| Option | Values | Default |
| --- | --- | --- |
| WILD | GAME / REGION / NATIONAL | REGION |
| TIME OF DAY | OFF / ON | ON |

## Guests

With WILD on REGION, one save meets what every version of its region has: Ruby, Sapphire and Emerald together, or FireRed and LeafGreen together.

- A species that lives on a map in another version of the game is a **guest** there. One encounter in four is a guest, the rest are the game's own; it is the same in grass, caves, water, rocks and with each rod. No species leaves a map.
- Guests come at the levels of that version, and the ones that are common there are common here.
- The Pokemon you did not choose show up around the middle of the game, one encounter in forty on their map (the Safari Zone's, about one in 27 with the Super Rod):

| Region | Where |
| --- | --- |
| Hoenn | Torchic on Route 117, Mudkip on Route 118, Treecko on Route 119, Lileep and Anorith in Route 111's desert |
| Kanto | Squirtle on Route 13, Bulbasaur on Route 14, Hitmonlee on Route 16, Charmander on Route 17, Hitmonchan on Route 18, Omanyte (centre) and Kabuto (east) in the Safari Zone's water with the Super Rod |

- Ruby and Sapphire's Safari Zone also has the Pokemon of the areas Emerald opened there.
- The Pokedex's AREA page shows the guests' places too.

NATIONAL adds the species of the other regions to the same quarter of the encounters, by habitat and level, from the first route on. With the legendaries below and trade evolutions without a trade ([Advance Evolutions](https://github.com/gpicart/adv-dex/blob/main/adv_evos/README.md)), one save reaches the 386 in the five games. The other regions' starters and fossils are rare, on maps of the second to the sixth badge, and in Kanto Johto's and Hoenn's species no longer wait for the Sevii Islands. The Pokedex is the National one from the start, and FireRed and LeafGreen no longer stop evolutions into species over 151. The game's own National Dex flag is not touched, so the story goes as always.

GAME leaves the game's tables alone, and a change of the option counts from the next encounter. Other mods get a map's guests from `exports.guestsOf(table)`, by its encounter table: `{land = slots, water = slots, rocks = slots, fishing = slots}`, or nil. `exports.guests()` has every map's, by `"group:number"`, and `exports.mapsOf(species)` the maps where WILD puts a species.

## Time of day

With TIME OF DAY on, on towns, routes and the sea some Pokemon come out more at night (from 20:00 to 4:00) and others by day. It works with any WILD, GAME too.

- **Night**: Rattata, Oddish, Meowth, Zubat, Tentacool, Hoothoot, Murkrow, Houndour, Poochyena, Seedot, Shuppet and others. **Day**: Pidgey, Spearow, Bellsprout, Ponyta, Sentret, Ledyba, Wurmple, Taillow, Wingull, Lotad and others. The whole list, by family, is in [src/Hours.lua](https://github.com/gpicart/adv-dex/blob/main/adv_wild/src/Hours.lua); the rest come at any hour.
- At the wrong hour a species comes half as often, and those of the right hour on that map take its place, up to three times what they had. None ever disappears.
- Grass, surfing and the three rods. Not caves, buildings, Rock Smash, roaming Pokemon, outbreaks, Feebas's tiles or legendaries.
- The hour is Advance Day's when it is installed; without it, the game's own clock in Ruby, Sapphire and Emerald. FireRed and LeafGreen have none: there the row says NO CLOCK and nothing changes.
- [Advance DexNav](https://github.com/gpicart/adv-dex/blob/main/adv_dexnav/README.md) marks them with a sun or a moon and shows the shares of the hour, with the hour's own mark in its header. [Advance Pokedex](https://github.com/gpicart/adv-dex/blob/main/adv_pokedex/README.md) shows both shares on its WHERE tab, by day and at night; as a notebook or in the dark case, the better one.

## Legendaries

With WILD on REGION or NATIONAL. Only a catch takes one away: faint it, run or lose, and it is still there. The ones the game already has stay where they were.

### Ruby, Sapphire and Emerald

After the League a sailor in Lilycove's harbour hands over the ferry's event tickets, one each time you talk to him:

| Ticket | Island | Who is there | Games | WILD |
| --- | --- | --- | --- | --- |
| Eon Ticket | Southern Island | The Latias or Latios you lack | All three | REGION, NATIONAL |
| Aurora Ticket | Birth Island | Deoxys | Emerald | REGION, NATIONAL |
| Mystic Ticket | Navel Rock | Lugia and Ho-Oh | Emerald | NATIONAL |
| Old Sea Map | Faraway Island | Mew | Emerald | NATIONAL |

The rest stand on the map:

| Pokemon | Level | Where | Games | WILD | From |
| --- | --- | --- | --- | --- | --- |
| Jirachi | 30 | Mossdeep City, the hill by the Space Center | All three | REGION, NATIONAL | League |
| Kyogre (Ruby), Groudon (Sapphire) | 45 | Seafloor Cavern, last room | Ruby, Sapphire | REGION, NATIONAL | League |
| Deoxys | 30 | Meteor Falls B1F | Ruby, Sapphire | REGION, NATIONAL | League |
| Articuno | 45 | Shoal Cave, ice room (low tide) | All three | NATIONAL | 8 badges |
| Zapdos | 45 | New Mauville, by the generator | All three | NATIONAL | 8 badges |
| Moltres | 45 | Fiery Path | All three | NATIONAL | 8 badges |
| Raikou | 45 | Route 118 | All three | NATIONAL | 8 badges |
| Entei | 45 | Mt. Chimney | All three | NATIONAL | 8 badges |
| Suicune | 45 | Route 120, the ponds | All three | NATIONAL | 8 badges |
| Mewtwo | 70 | Victory Road B2F | All three | NATIONAL | League |
| Celebi | 30 | Petalburg Woods, the part behind Cut | All three | NATIONAL | League |
| Mew | 30 | Route 119, tall grass | Ruby, Sapphire | NATIONAL | League |
| Lugia | 70 | Shoal Cave, inner room (low tide) | Ruby, Sapphire | NATIONAL | League |
| Ho-Oh | 70 | Mt. Pyre, the summit | Ruby, Sapphire | NATIONAL | League |

### FireRed and LeafGreen

After the League, with WILD on NATIONAL, a sailor on Vermilion's pier hands over the Mystic Ticket (Navel Rock: Lugia and Ho-Oh) and the Aurora Ticket (Birth Island: Deoxys). The ferry also asks for the Rainbow Pass, as it does for the islands from Four on.

| Pokemon | Level | Where | WILD | From |
| --- | --- | --- | --- | --- |
| Mew | 30 | Pokemon Mansion B1F | REGION, NATIONAL | League |
| Regirock | 45 | Rock Tunnel B1F | NATIONAL | 8 badges |
| Regice | 45 | Seafoam Islands B3F | NATIONAL | 8 badges |
| Registeel | 45 | Power Plant | NATIONAL | 8 badges |
| Latias | 45 | One Island, Treasure Beach | NATIONAL | 8 badges |
| Latios | 45 | Two Island, Cape Brink | NATIONAL | 8 badges |
| Celebi | 30 | Viridian Forest | NATIONAL | League |
| Jirachi | 30 | Mt. Moon B2F | NATIONAL | League |
| Groudon | 45 | Mt. Ember, the Ruby's room | NATIONAL | League |
| Kyogre | 45 | Dotted Hole, the Sapphire's room | NATIONAL | League |
| Rayquaza | 70 | Seven Island, Sevault Canyon | NATIONAL | League |

Raikou, Entei and Suicune roam one after the other, on REGION and NATIONAL: the game lets loose the one that goes with your starter, and when you catch it the next comes out. One that fainted roams again.

The Pokedex's AREA page shows the spots of the tables. A change of WILD counts from the next map.

## Several regions in one game

With [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea) each region has what is written here for its own game: its guests, its legendaries, its sailor, each waiting for that region's badges and League. What lives in another region is left to it, because you can sail there:

- With WILD on NATIONAL, the guests of Hoenn's maps are Johto's species and not Kanto's 151, and those of Kanto's maps are Johto's and not Hoenn's. The others come as often as they do without it. One save still reaches the 386.
- Articuno, Zapdos, Moltres, Mewtwo and Mew are only in Kanto; Regirock, Regice, Registeel, Latias, Latios, Jirachi, Groudon, Kyogre, Rayquaza and Deoxys only in Hoenn. Celebi waits in both, until you catch one; with Johto open it waits in neither, because the GS Ball brings it to Ilex Forest.
- The Mystic Ticket is Vermilion's sailor's and the Aurora Ticket Lilycove's. Raikou, Entei and Suicune stand on Hoenn's map with WILD on NATIONAL; in Kanto they roam one after the other, along Kanto's routes.

## With other mods

- **Advance Day** gives TIME OF DAY its clock, the only one FireRed and LeafGreen have.
- **Advance Challenge**: WILD SCALING raises the guests like the map's own Pokemon.

Other mods read the options with `mod.find("adv_wild").exports.option(key)`: `wild` and `timeOfDay`.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
