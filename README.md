# Swatch

A World of Warcraft addon for the Forever client (Interface 16001). It registers four fonts with LibSharedMedia-3.0,
so every addon that offers LibSharedMedia fonts in its settings lists them:

| Name           | File                   |
| -------------- | ---------------------- |
| Fira Sans      | `FiraSans-Regular.ttf` |
| Fira Sans Bold | `FiraSans-Bold.ttf`    |
| Fira Mono      | `FiraMono-Regular.ttf` |
| Fira Mono Bold | `FiraMono-Bold.ttf`    |

The fonts are registered for western and Russian clients (Fira covers Latin, Cyrillic and Greek).

It also gives its dependents `Swatch.Style(fontString, size, numbers)`: Fira Sans Bold (Fira Mono Bold with
`numbers`), outlined, with a black shadow down and right, at `size` or the font string's own. It does nothing to a
font string that is so already.

Its page in the game's Settings (under AddOns) shows each font in its own face, and its line in the game's Addon
Compartment (the button by the minimap) opens that page. Lint: `luacheck .`; the compartment line:
`lua5.1 tools/check_compartment.lua swatch` from `wow/`.

## Install

Put `src/` in the game's `Interface/AddOns/` folder under the name `Swatch` (the font paths name that folder), then
restart the game: the client only sees new files at a restart, not on `/reload`.

## License

MIT. See [LICENSE](LICENSE). Copyright (c) 2026 Christoffer Hallas.

If you send a pull request or other contribution, you agree to the [CLA](CLA.md).

Fonts: SIL Open Font License 1.1 (`src/Media/Fonts/OFL-*.txt`). Bundled libraries: see `src/Libs/NOTICE.txt`.
