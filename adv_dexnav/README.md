# Advance DexNav

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

What lives on the map you are standing on, how often and at what levels; call one to battle it, and chain it to make the next one better. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Dex](https://github.com/gpicart/adv-dex). Its options are on the ADVANCE DEX page of OPTIONS, after BATTLE OPTIONS, with those of the other parts you have. The values belong to the save; set before a new game, from the title screen, they go with that new game.

| Option | Values | Default |
| --- | --- | --- |
| DEXNAV | OFF / ON | ON |
| DEXNAV CALL | OFF / ON | ON |
| DEXNAV CHAIN | OFF / ON | ON |

## The DexNav

With DEXNAV on, the START menu has a DEXNAV row once you have the Pokedex. It opens on the wild Pokemon of the map you are standing on. In Hoenn the row moves into the PokeNav's menu, above SWITCH OFF, as soon as you are given one.

**On SELECT**: START inside the DexNav assigns it to the map's SELECT, and its START mark lights up green; from then on SELECT on the map opens it. The button holds one thing, as in the game: the DexNav takes the registered item's place, registering an item takes it back, and START inside the DexNav frees the button.

**Day and night**: with Advance Wild's TIME OF DAY on, SELECT inside the DexNav shows who comes at the other half of the day, and how often. It is only to look: the game's hour, underlined at the top, stays as it is. Where the hour changes nothing, as in the caves, the sun and the moon are not there.

- A line for each way of meeting them: grass, cave or inside a building, SURF, ROCK SMASH and the three rods. The likeliest come first; the ones you have never seen are grey shapes, the caught ones carry a ball, and [Advance Wild](https://github.com/gpicart/adv-dex/blob/main/adv_wild/README.md)'s guests an orange corner.
- At the foot, the one under the cursor: its levels and how often it appears that way, guests counted in.
- A opens its card, with every way of meeting it on that map. Left and right go to the next one.

It lists what the map's tables give: not Feebas's own tiles, outbreaks, roaming Pokemon or the legendaries that stand on the map.

## The call

With DEXNAV CALL on, A on the card starts a battle with that Pokemon, at one of the levels shown, as often as you like. You have to be where it is met, and the card's foot says what is missing: on foot for the grass, caves and buildings, surfing for the water, facing the water with that rod in the bag, or facing a rock with Rock Smash and its badge.

Where Advance Scaling's WILD SCALING evolves the ones that live on the map, SELECT on the card calls the **base**: the one that lives there, at the raised level but not evolved. It is the small one at the top of the card.

## The chain

With DEXNAV CHAIN on, beat or catch the same species again and again on one map, called or not, and the next one is better. Running away, losing, another species or leaving the map ends the chain; the card shows it.

| Chain | The next one has |
| --- | --- |
| 5 | one IV of 31 and one more shiny roll |
| 10 | two IVs of 31 and two more shiny rolls |
| 15 | three IVs of 31 and three more shiny rolls |
| 20 | the same IVs, one of its egg moves and four more shiny rolls |
| 25, 30, 35 | five, six and seven more shiny rolls, which is the most |

The rolls are made at the game's odds. With [Advance Shiny](https://github.com/gpicart/adv-dex/blob/main/adv_shiny/README.md) each of them is also made at SHINY ODDS'. With Vivid Worlds, the Pokemon on the map get theirs when they appear.

## With other mods

- **Advance Wild**: its guests are listed too, and with TIME OF DAY on a sun or a moon marks who comes out more at the hour on view, with the shares of the hour.
- **Advance Challenge**: WILD SCALING raises the one you call like any other, and a chain's egg move and IVs stay on the raised one. The DexNav shows the Pokemon you will fight, evolved and at their raised levels, with a small picture of the one that lives there on the card. Both count on the same chain. It needs the Advance Scaling of Advance Challenge 1.3.0 or later; with an older one it shows the map's own.
- **Advance Moves**: the types it shows are its own, Fairy included.

- **[A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea)**, Kanto, Hoenn and Johto in one game: it works on the maps of the three, with each one's guests and rocks. Johto has a list of its own for the morning, the day and the night, also without Advance Wild: SELECT goes through the three, and whoever does not come at this hour cannot be called.

None of them is needed. Other mods read the options with `mod.find("adv_dexnav").exports.option(key)`: `dexnav`, `dexnavCall` and `dexnavChain`.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
