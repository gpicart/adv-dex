# Releasing

The launcher reads the version from the Release's tag, and looks for each mod's `<id>-<version>.zip` in it: `adv_dex`, `adv_wild`, `adv_dexnav`, `adv_pokedex`, `adv_shiny` and `adv_evos` share one version and one Release.

1. A pull request sets the version in the six `manifest.json`, and in adv_dex's dependencies, and turns the CHANGELOG's "Unreleased" heading into the version with the day's date.
2. Before it merges: `scripts/preflight.sh`, and every driver in the mods' `tests/drivers/` on the five games (CONTRIBUTING.md), with the mods taken from the built zips. `tools/combinations.sh`, once a game, tries each mod alone and the five minus one:

       tools/release.sh dist/
       for zip in dist/*.zip; do unzip -o "$zip" -d <folder>; done
       DRIVER_MODS=none tools/driver.sh <driver> <folder>/adv_dex <folder>/adv_wild <folder>/adv_dexnav <folder>/adv_pokedex <folder>/adv_shiny <folder>/adv_evos

3. After the merge, from a fresh clone of `main`: `tools/release.sh --github dist/`. It writes the zips, `sha256sums.txt` and a `dist/index-listing/mods/gpicart@<id>/` each.
4. The Release is created as a **draft**: tag `v<version>` on the merge commit, not a pre-release, with the zips and `sha256sums.txt`. The owner publishes it. It also takes `advance-dex-pictures.png`, the sheet of screenshots the README links: it is only in the Release, never in the repository.
5. Once it is public, a pull request to the mod index sends the folders of `index-listing/mods/`. Their fixed fields and descriptions live in `docs/dev/index-listing/<id>/`.
