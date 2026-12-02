# Swatch

Part of **Brassware**, our set of World of Warcraft addons (Almanac, Atelier, Automaton, Brassware, Garrison, Halo, Swatch, Tally, Tether, Toaster). With the Brassware addon installed, this addon's
minimap button is shown in its flyout instead of on the minimap's rim.

Registers our fonts, status bar, glow and border textures with LibSharedMedia-3.0.

The fonts keep their own licences (SIL OFL 1.1, see `src/Media/Fonts/OFL-*.txt`); LibStub, CallbackHandler-1.0 and LibSharedMedia-3.0 are bundled in `src/Libs` (see `src/Libs/NOTICE.txt`).

## Installing

For the Forever client (interface 16001). Download `Swatch-<version>.zip` from the
[latest release](https://github.com/csfh/swatch/releases/latest) and unzip it into the game's `Interface/AddOns` folder (the zip
holds the `Swatch` folder). Or, from a checkout, copy `src` into `Interface/AddOns` and name the copy `Swatch`.

## Tests

Offline, from the repository root: `lua5.1 tools/test_<name>.lua`. `brassware/scripts/run_tests.sh` (the brassware repository,
with the repositories side by side) runs the tests of every addon. `luacheck src tools` lints the code, with the settings in
`.luacheckrc`.

## Licence

MIT, see [LICENSE](LICENSE).
