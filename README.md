# Swatch

Part of **Brassware**, our set of World of Warcraft addons (Almanac, Atelier, Automaton, Brassware, Garrison, Halo, Swatch, Tally, Tether, Toaster). With the Brassware addon installed, this addon's
minimap button is shown in its flyout instead of on the minimap's rim.

Registers our fonts, status bar, glow and border textures with LibSharedMedia-3.0, and holds **Swatch.UI**: the design
tokens every Brassware addon draws from, and **Swatch.Views**: the components built from them.

## Swatch.UI: design tokens

One vocabulary for how the set looks, in the manner of shadcn's theme: over 330 flat PascalCase tokens for colours by role
(`Background`, `Primary`, `Muted`, `Border`, `Ring` ...), the game's own colours (factions, item qualities, power), fonts
and text styles, spacing, sizes, edges, textures, backdrops, soft shadows, depth, opacity and motion, and helpers that
apply them:

```lua
local UI = Swatch.UI
UI.Font(label, "Body")                       -- Fira Sans Medium 12, white, the usual shadow
UI.Backdrop(window, "Panel")                 -- the set's window: dark ground, brass edge
UI.Shadow(window, "Md")                      -- a soft shadow around it
label:SetTextColor(UI.RGBA(UI.TextMuted))    -- one grey for muted text
```

The full reference, with every token's value, use and source, is [UI.md](UI.md) (printed from the code by
`tools/make_ui_md.lua`).

### For addons: depending on Swatch

An addon that uses `Swatch.UI` declares Swatch as a **required** dependency, so Swatch, and the fonts and textures it
registers, load first:

```
## Dependencies: Swatch
```

It then uses the tokens directly, with no copies and no fallback for when Swatch is missing (the game will not load the
addon without it). An addon that does not use the tokens needs nothing from Swatch. `Swatch.UI` is read-only: reading a
name that is not there, or writing any, raises an error where it happens; `UI.Has(name)` asks, `UI.Names()` lists them.
`brassware/scripts/tests/test_tokens.lua` checks every addon that uses the tokens: the dependency is declared, every name
it reads exists, and it writes none.

## Swatch.Views: components

The set's components: an addon hands a View data, words and callbacks, and the View draws. "Swatch has Views; the addon
has controllers and models." Every value a View draws with is a token (`tools/test_views_lint.lua` fails on a number, a
colour, a path, a font or a strata written in a View), and an addon on the Views makes no frame that shows and holds no
style value of its own (`brassware/scripts/tests/test_mvc.lua`). Garrison is the first.

```lua
local Views = Swatch.Views
local stack = Views.BarStack{ owner = "Garrison", layout = function() return GarrisonDB.layout end }
stack:Create()                                         -- at login: GarrisonFrame
stack:Show(bars)                                       -- data: { key, kind, label, text, side, fraction, ... }
Views.Chat{ owner = "Garrison" }:Say("ready")          -- "Garrison" in ChatPrefix's green, then the words
```

| View | What it is |
|---|---|
| `Chat` | an addon's lines in the chat |
| `BarStack` | a movable stack of small status bars; its place and size are kept in a layout table the addon saves |
| `SettingsPage` | a page in the game's Settings panel: headings, checkboxes, sliders (from `Slider*` presets) and buttons |
| `MinimapButton` | a button on the minimap's rim, or in Brassware's flyout; its place to start from is `MinimapAngle<owner>` |

Options are checked (an unknown, missing or wrongly typed one raises where it is written), and there are no style
options. A View's frames are out of the addon's reach; it reads what a View shows through the View's accessors
(`BarStack:Rows()`, `SettingsPage:Items()`). With an owner, a View offers its parts to Atelier as `@<owner>/<key>`. The
options and methods of each are in [UI.md](UI.md#views).

The fonts keep their own licences (SIL OFL 1.1, see `src/Media/Fonts/OFL-*.txt`); LibStub, CallbackHandler-1.0 and LibSharedMedia-3.0 are bundled in `src/Libs` (see `src/Libs/NOTICE.txt`).

## Installing

For the Forever client (interface 16001). Download `Swatch-<version>.zip` from the
[latest release](https://github.com/csfh/swatch/releases/latest) and unzip it into the game's `Interface/AddOns` folder (the zip
holds the `Swatch` folder). Or, from a checkout, copy `src` into `Interface/AddOns` and name the copy `Swatch`.

## Tests

Offline, from the repository root: `lua5.1 tools/test_<name>.lua` (`test_gallery.lua`: the gallery and minimap button;
`test_ui.lua`: Swatch.UI's tokens and helpers, and that UI.md is up to date; `test_views.lua`: the Views against a stub
game; `test_views_lint.lua`: the Views draw with tokens only, read through `tools/lex.lua`, a Lua lexer). `python3 tools/make_shadows.py` redraws the
soft shadow's two textures; `lua5.1 tools/make_ui_md.lua` reprints UI.md. `brassware/scripts/run_tests.sh` (the brassware repository,
with the repositories side by side) runs the tests of every addon. `luacheck src tools` lints the code, with the settings in
`.luacheckrc`.

## Licence

MIT, see [LICENSE](LICENSE).
