# Swatch.UI: design tokens

<!-- Printed by tools/make_ui_md.lua from src/UI.lua and src/UIKit.lua: edit those (each token's value, use and
source sit beside it there), then run `lua5.1 tools/make_ui_md.lua`. tools/test_ui.lua fails if this is out of date. -->

One vocabulary for how every Brassware addon looks, in the manner of shadcn's theme: colours named for what they
do (`Background`, `Primary`, `Muted`, `Border`, `Ring` ...), then the game's own domains (factions, item qualities,
power), then scales (`FontSize*`, `Space*`, `Opacity*`, `Duration*` ...), and composites that put tokens together
(`Type*` text styles, `Backdrop*`, `Shadow*`). The values gather what the addons used to write by hand: twelve greys
for muted text became `TextMuted`, nine dark panels became the surfaces below, and so on.

## Using them

An addon that uses the tokens declares Swatch as a dependency, so Swatch, and the fonts and textures it registers,
has loaded before the addon's first line, and a style can be applied at once:

```
## Dependencies: Swatch
```

```lua
local UI = Swatch.UI
title:SetTextColor(UI.RGBA(UI.TextNormal))     -- a colour, as four numbers
UI.Font(label, "Body")                         -- a text style: font, size, outline, colour, shadow, leading
UI.Backdrop(window, "Panel")                   -- a frame made with BackdropTemplate
UI.Shadow(window, "Md")                        -- a soft shadow around it
print(UI.Wrap("Garrison:", "ChatPrefix") .. " ready")
```

- Names are flat PascalCase. A helper takes a token, its full name (`TypeBody`) or its short name (`Body`).
- `Swatch.UI` is sealed: reading a name that is not there, or writing any, raises an error where it happens. Use
  `UI.Has(name)` to ask whether a token exists.
- Tokens are shared and read-only: a colour reads as `c[1]` and `c.hex`, but `unpack`, `#` and `pairs` see nothing
  in a token, so read a colour with `UI.RGBA(c)` and list the tokens with `UI.Names()`. The helpers hand out
  numbers or fresh tables, never a token.
- An addon that does not use the tokens needs nothing from Swatch.

## What WoW cannot do

- **No border radius.** A box's roundness is whatever its edge texture draws, so the `Radius*` tokens name edges
  (`RadiusMd` is the tooltip's rounded edge), and `RadiusFull` names the round mask.
- **No font weight.** The weight is the font file, so it is part of the family: `FontSans`, `FontSansSemiBold`,
  `FontSansBold`.
- **No letter spacing (tracking).** There are no tracking tokens.
- **No box shadow.** `UI.Shadow` draws one from two soft textures of Swatch's own. Text shadows are the game's.
- **Fonts depend on the client's language.** Swatch registers a font only for the clients whose script it covers:
  Cinzel, Barlow Condensed and Rajdhani are Latin only, and none of the fonts cover Korean or Chinese. Where a font is
  missing, the helpers use the game's own (`STANDARD_TEXT_FONT`).
- **New files need a restart.** A texture or font the client has not seen since it started is not registered, and
  its token falls back to a Blizzard file until the next restart.

## Contents

- [Surfaces](#surfaces)
- [Actions and status](#actions-and-status)
- [Borders and rings](#borders-and-rings)
- [Text](#text)
- [States and scrims](#states-and-scrims)
- [Charts](#charts)
- [Factions and reactions](#factions-and-reactions)
- [Items, power and progress](#items-power-and-progress)
- [Chat and dispel](#chat-and-dispel)
- [Font families](#font-families)
- [Font sizes](#font-sizes)
- [Outlines, leading and text shadows](#outlines-leading-and-text-shadows)
- [Text styles](#text-styles)
- [Spacing](#spacing)
- [Gaps, padding and margins](#gaps-padding-and-margins)
- [Sizes](#sizes)
- [Edges and radius](#edges-and-radius)
- [Textures](#textures)
- [Backdrops](#backdrops)
- [Shadows](#shadows)
- [Depth](#depth)
- [Opacity](#opacity)
- [Motion](#motion)
- [Bars](#bars)
- [Settings pages](#settings-pages)
- [Minimap buttons](#minimap-buttons)
- [Glyphs, anchors and ratios](#glyphs-anchors-and-ratios)
- [Helpers](#helpers)
- [Views](#views)
- [Atelier](#atelier)
- [Moving an addon onto the tokens](#moving-an-addon-onto-the-tokens)

## Surfaces

The dark grounds things are drawn on, each with the colour of what is drawn on it.

| Token | Value | Use | Source |
|---|---|---|---|
| `Background` | 0.06, 0.06, 0.09 @ 0.96 (#0f0f17) | a window's ground | Almanac, Brassware's flyout and Swatch's gallery |
| `Foreground` | 1, 1, 1 (#ffffff) | text and icons on Background | the game's highlight white |
| `Card` | 0.09, 0.09, 0.1 (#17171a) | a raised panel inside a window | Toaster's settings cards |
| `CardForeground` | 1, 1, 1 (#ffffff) | text on a Card |  |
| `Popover` | 0.04, 0.04, 0.05 @ 0.92 (#0a0a0d) | a floating surface: a picker, a bar's backing | Atelier's picker, the bars' backing |
| `PopoverForeground` | 1, 1, 1 (#ffffff) | text on a Popover |  |
| `Muted` | 0.05, 0.05, 0.07 (#0d0d12) | a sunken well: a preview, a tab's box | Atelier's preview well, Toaster's tabbed box |
| `MutedForeground` | 0.6, 0.6, 0.64 (#9999a3) | secondary text: subtitles, hints, labels of lesser things | Toaster's muted; one grey for the twelve the addons used |
| `Well` | = `Muted` | alias of Muted |  |
| `Canvas` | 0.03, 0.03, 0.04 @ 0.95 (#08080a) | the deepest ground: a stage things are previewed on | Atelier's studio |
| `Trough` | 0.05, 0.06, 0.12 (#0d0f1f) | behind a bar's fill | Garrison's and Tally's bars |

## Actions and status

Roles for what a thing means, each with the colour of text drawn on it.

| Token | Value | Use | Source |
|---|---|---|---|
| `Primary` | 0.7, 0.6, 0.35 (#b39959) | the set's own colour: window edges, the main action | the windows' brass border |
| `PrimaryForeground` | 0.06, 0.06, 0.09 (#0f0f17) | text on Primary |  |
| `Brass` | = `Primary` | alias of Primary |  |
| `Secondary` | 0.17, 0.19, 0.25 @ 0.9 (#2b3040) | a quieter action, a bar's frame | Garrison's steel bar border |
| `SecondaryForeground` | 0.8, 0.82, 0.88 (#ccd1e0) | text on Secondary | Toaster's default |
| `Steel` | = `Secondary` | alias of Secondary |  |
| `Accent` | 0.35, 0.75, 1 (#59bfff) | hover and focus, links, a selected thing | Atelier's accent |
| `AccentForeground` | 0.06, 0.06, 0.09 (#0f0f17) | text on Accent |  |
| `Destructive` | 0.92, 0.33, 0.33 (#eb5454) | errors and actions that delete | Toaster's error |
| `DestructiveForeground` | 1, 1, 1 (#ffffff) | text on Destructive |  |
| `Success` | 0.3, 0.78, 0.45 (#4dc773) | done, gained, on | Toaster's success (and Atelier's "overridden" green) |
| `SuccessForeground` | 0.06, 0.06, 0.09 (#0f0f17) | text on Success |  |
| `Warning` | 0.96, 0.72, 0.22 (#f5b838) | needs attention soon | Toaster's warning, Swatch's amber |
| `WarningForeground` | 0.06, 0.06, 0.09 (#0f0f17) | text on Warning |  |
| `Amber` | = `Warning` | alias of Warning |  |
| `Info` | 0.35, 0.62, 0.95 (#599ef2) | neutral news, running status | Toaster's info |
| `InfoForeground` | 0.06, 0.06, 0.09 (#0f0f17) | text on Info |  |
| `Loading` | 0.55, 0.62, 0.78 (#8c9ec7) | something still on its way | Toaster's loading |

## Borders and rings

Lines around and between things, and the ring that marks focus.

| Token | Value | Use | Source |
|---|---|---|---|
| `Border` | 0.3, 0.24, 0.16 (#4d3d29) | the usual line: a box's edge, a section's rule | the inner bronze line |
| `BronzeDark` | = `Border` | alias of Border |  |
| `BorderStrong` | 0.43, 0.34, 0.22 (#6e5738) | a stronger line: a box's outer edge | the outer bronze line |
| `Bronze` | = `BorderStrong` | alias of BorderStrong |  |
| `BorderBrass` | = `Primary` | a window's edge (alias of Primary) |  |
| `BorderSteel` | = `Secondary` | a bar's edge (alias of Secondary) |  |
| `BorderSubtle` | 0.3, 0.3, 0.35 (#4d4d59) | a hairline that should barely show | Atelier's hairlines |
| `Input` | = `BorderSubtle` | an input's edge (alias of BorderSubtle) |  |
| `Ring` | 0.35, 0.75, 1 @ 0.8 (#59bfff) | the outline of the focused or chosen thing | Accent, a little see-through |

## Text

Text colours in the game's own convention: gold for what is normal, white for what stands out.

| Token | Value | Use | Source |
|---|---|---|---|
| `TextNormal` | 1, 0.82, 0 (#ffd100) | headings, titles, button labels | the game's gold (GameFontNormal) |
| `Gold` | = `TextNormal` | alias of TextNormal |  |
| `TextHighlight` | 1, 1, 1 (#ffffff) | labels and values | the game's white (GameFontHighlight) |
| `TextMuted` | = `MutedForeground` | subtitles and hints (alias of MutedForeground) |  |
| `TextDisabled` | 0.5, 0.5, 0.5 (#808080) | what cannot be used now | the game's grey (GameFontDisable) |
| `TextPale` | 0.89, 0.81, 0.56 (#e3cf8f) | gold words that should not shout | Garrison's gold text |
| `TextLink` | = `Accent` | a clickable word (alias of Accent) |  |

## States and scrims

Overlays laid over a thing as it is pointed at or chosen, and the dark laid over what is behind.

| Token | Value | Use | Source |
|---|---|---|---|
| `StateHover` | 1, 1, 1 @ 0.12 (#ffffff) | under the pointer | Brassware's flyout rows |
| `StateSelected` | 1, 1, 1 @ 0.15 (#ffffff) | chosen | the addons' row highlights |
| `StatePressed` | 1, 1, 1 @ 0.06 (#ffffff) | held down |  |
| `StateGloss` | 1, 1, 1 @ 0.1 (#ffffff) | light along a bar's top | the bars' plain gloss |
| `StateTint` | 1, 1, 1 @ 0.03 (#ffffff) | every other row of a list | Atelier's preset list |
| `Scrim` | 0, 0, 0 @ 0.6 (#000000) | darkens what is behind: a track, a dimmed ground | Toaster's progress track |
| `ScrimStrong` | 0, 0, 0 @ 0.8 (#000000) | darkens it more |  |
| `Black` | 0, 0, 0 (#000000) | black |  |
| `White` | 1, 1, 1 (#ffffff) | white |  |

## Charts

Five colours for series that must be told apart.

| Token | Value | Use | Source |
|---|---|---|---|
| `Chart1` | = `Info` | first series (alias of Info) |  |
| `Chart2` | = `Success` | second series (alias of Success) |  |
| `Chart3` | = `Warning` | third series (alias of Warning) |  |
| `Chart4` | 0.58, 0.35, 0.9 (#9459e6) | fourth series | Toaster's experience purple |
| `Chart5` | = `Destructive` | fifth series (alias of Destructive) |  |

## Factions and reactions

The sides of the world, and how a unit stands toward the player.

| Token | Value | Use | Source |
|---|---|---|---|
| `FactionAlliance` | 0.25, 0.5, 1 (#4080ff) | the Alliance | Garrison |
| `FactionHorde` | 0.9, 0.25, 0.2 (#e64033) | the Horde | Garrison |
| `FactionNeutral` | 0.85, 0.7, 0.3 (#d9b34d) | no side, or both | Garrison |
| `FactionUnknown` | 0.5, 0.5, 0.56 (#80808f) | a side that cannot be told | Garrison |
| `ReactionHostile` | 1, 0.22, 0.18 (#ff382e) | an enemy | Halo |
| `ReactionNeutral` | 1, 0.84, 0.2 (#ffd633) | neither friend nor foe | Halo |
| `ReactionFriendly` | 0.3, 0.95, 0.42 (#4df26b) | a friend | Halo |
| `ReactionDead` | 0.5, 0.5, 0.5 (#808080) | dead | Halo |
| `ReactionObject` | 0.35, 0.85, 1 (#59d9ff) | a thing, not a unit | Halo |
| `CastBar` | 1, 0.82, 0.3 (#ffd14d) | a spell being cast | Halo |
| `CastChannel` | 0.4, 0.8, 1 (#66ccff) | a spell being channelled | Halo |

## Items, power and progress

Item qualities (UI.QualityColor prefers the client's own table), power types, and the progress bars of a character.

| Token | Value | Use | Source |
|---|---|---|---|
| `QualityPoor` | 0.62, 0.62, 0.62 (#9e9e9e) | poor (grey) items, junk | the game; Toaster's junk |
| `QualityCommon` | 1, 1, 1 (#ffffff) | common (white) items | the game |
| `QualityUncommon` | 0.12, 1, 0 (#1fff00) | uncommon (green) items | the game |
| `QualityRare` | 0, 0.44, 0.87 (#0070de) | rare (blue) items | the game |
| `QualityEpic` | 0.64, 0.21, 0.93 (#a336ed) | epic (purple) items | the game |
| `QualityLegendary` | 1, 0.5, 0 (#ff8000) | legendary (orange) items | the game |
| `QualityArtifact` | 0.9, 0.8, 0.5 (#e6cc80) | artifacts | the game |
| `QualityHeirloom` | 0, 0.8, 1 (#00ccff) | heirlooms | the game |
| `PowerMana` | 0.25, 0.55, 1 (#408cff) | mana | Toaster's readable blue, not the game's pure 0, 0, 1 |
| `PowerRage` | 1, 0, 0 (#ff0000) | rage | the game |
| `PowerEnergy` | 1, 1, 0 (#ffff00) | energy | the game |
| `PowerFocus` | 1, 0.5, 0.25 (#ff8040) | focus | the game |
| `PowerRunicPower` | 0, 0.82, 1 (#00d1ff) | runic power | the game |
| `ProgressXp` | 0.58, 0.35, 0.9 (#9459e6) | experience | Toaster (Tally's was 0.58, 0, 0.55) |
| `ProgressRested` | 0.25, 0.55, 1 (#408cff) | rested experience | Toaster |
| `ProgressReputation` | 0, 0.6, 0.1 (#00991a) | reputation | Tally |
| `ProgressHonor` | 1, 0.24, 0 (#ff3d00) | honor | Tally |
| `ProgressGold` | = `TextNormal` | gold (alias of TextNormal) | Tally |

## Chat and dispel

Colours for words written to the chat, and for the kinds of debuff that can be dispelled.

| Token | Value | Use | Source |
|---|---|---|---|
| `ChatPrefix` | 0.33, 1, 0.33 (#55ff55) | an addon's name before its chat line | six addons' |cff55ff55 |
| `ChatWarning` | 1, 0.6, 0.2 (#ff9933) | a warning written to the chat | Atelier |
| `ChatError` | 1, 0.33, 0.33 (#ff5555) | an error written to the chat | Atelier |
| `ChatWhisper` | 1, 0.5, 1 (#ff80ff) | a whisper | Toaster |
| `ChatBnet` | 0, 0.8, 1 (#00ccff) | a Battle.net message | Toaster |
| `ChatChannel` | 0.25, 1, 0.25 (#40ff40) | a channel message | Toaster |
| `DispelMagic` | 0.2, 0.6, 1 (#3399ff) | magic | Toaster |
| `DispelCurse` | 0.6, 0, 1 (#9900ff) | curse | Toaster |
| `DispelDisease` | 0.6, 0.4, 0 (#996600) | disease | Toaster |
| `DispelPoison` | 0, 0.6, 0 (#009900) | poison | Toaster |

## Font families

Swatch's fonts by role. WoW has no font weight, so the weight is the family's own file. A font Swatch could not register (a client whose script it does not cover: Cinzel, Barlow and Rajdhani are Latin only, none of them cover Korean or Chinese) falls back to the game's font.

| Token | Value | Use | Source |
|---|---|---|---|
| `FontGame` | the game's font | the client's own font, whatever its language | STANDARD_TEXT_FONT |
| `FontSans` | "Fira Sans Medium" | the set's sans: body text | Swatch (Medium: the regular weight is thin in WoW) |
| `FontSansThin` | "Fira Sans" | the regular weight, for large sizes only | Swatch |
| `FontSansSemiBold` | "Fira Sans SemiBold" | headings | Swatch |
| `FontSansBold` | "Fira Sans Bold" | titles and bars | Swatch; Garrison's and Tally's bars |
| `FontMono` | "Fira Mono Medium" | code and fixed-width text | Swatch |
| `FontMonoThin` | "Fira Mono" | the regular mono weight | Swatch |
| `FontMonoBold` | "Fira Mono Bold" | bold mono | Swatch |
| `FontNeutral` | "Inter Medium" | a neutral, very legible sans | Swatch |
| `FontNeutralSemiBold` | "Inter SemiBold" | Inter's headings | Swatch |
| `FontNeutralBold` | "Inter Bold" | Inter's titles | Swatch |
| `FontHumanist` | "Alegreya Sans Medium" | a bookish humanist sans | Swatch |
| `FontHumanistBold` | "Alegreya Sans Bold" | its bold | Swatch |
| `FontNumber` | "JetBrains Mono Bold" | numbers that must line up | Swatch |
| `FontDisplay` | "Cinzel Bold" | engraved capitals for names (Latin only) | Swatch |
| `FontCondensed` | "Barlow Condensed SemiBold" | narrow technical text (Latin only) | Swatch |
| `FontCondensedBold` | "Barlow Condensed Bold" | its bold (Latin only) | Swatch |
| `FontTech` | "Rajdhani SemiBold" | squared, futuristic text (Latin only) | Swatch |
| `FontTechBold` | "Rajdhani Bold" | its bold (Latin only) | Swatch |
| `FontBody` | = `FontSans` | body text and labels (alias of FontSans) | the user's choice |
| `FontHeading` | = `FontSansSemiBold` | headings (alias of FontSansSemiBold) |  |
| `FontTitle` | = `FontSansBold` | titles (alias of FontSansBold) |  |
| `FontBar` | = `FontSansBold` | words on bars (alias of FontSansBold) | Garrison, Tally |
| `FontCode` | = `FontMono` | code (alias of FontMono) |  |

## Font sizes

In the game's UI units. Xs, Base and Xl are the sizes of the game's own Small, Normal and Large fonts; 10 to 16 are the ones the addons use.

| Token | Value | Use | Source |
|---|---|---|---|
| `FontSize2xs` | 9 | the smallest that still reads | the game's tiny font |
| `FontSizeXs` | 10 | small print, bar text | GameFontNormalSmall; the bars |
| `FontSizeSm` | 11 | compact body text | Toaster's toast body |
| `FontSizeBase` | 12 | body text and labels | GameFontNormal |
| `FontSizeMd` | 13 | a little larger | Tally |
| `FontSizeLg` | 14 | a toast's title | Toaster |
| `FontSizeXl` | 16 | a window's title | GameFontNormalLarge |
| `FontSize2xl` | 18 | a large heading | the game's Large2 |
| `FontSize3xl` | 20 | a display line | GameFontNormalHuge |
| `FontSize4xl` | 24 | a big number | the game's Huge2 |
| `FontSize5xl` | 32 | the largest |  |

## Outlines, leading and text shadows

How text is drawn. WoW has no letter spacing (tracking), so there are no tracking tokens.

| Token | Value | Use | Source |
|---|---|---|---|
| `OutlineNone` | "" | no outline |  |
| `OutlineThin` | "OUTLINE" | a thin outline | Atelier's presets |
| `OutlineThick` | "THICKOUTLINE" | a thick outline: text on bars | Garrison, Tally |
| `OutlineMono` | "MONOCHROME" | no anti-aliasing: crisp pixel text | Atelier's editor |
| `OutlineMonoThin` | "MONOCHROME, OUTLINE" | crisp, with a thin outline | Atelier's editor |
| `LeadingNone` | 0 | lines touching (SetSpacing) |  |
| `LeadingTight` | 1 | a little space between lines |  |
| `LeadingNormal` | 2 | body text | Toaster |
| `LeadingRelaxed` | 3 | more air | Atelier's picker |
| `LeadingLoose` | 4 | the most |  |
| `ShadowTextNone` | 0, 0, `Black` @ 0 | no shadow |  |
| `ShadowTextSm` | 1, -1, `Black` @ 1 | the usual drop shadow under text | the bars, the game's fonts |
| `ShadowTextMd` | 2, -2, `Black` @ 0.9 | a deeper one, for large text |  |

## Text styles

Font, size, outline, colour, shadow, leading and alignment together, for UI.Font(fontString, "Body"). Each takes the place of one of the game's font objects or a hand-set font.

| Token | Value | Use | Source |
|---|---|---|---|
| `TypeTitle` | `FontTitle` · `FontSizeXl` · `TextNormal` · LEFT | a window's or page's title | GameFontNormalLarge |
| `TypeSubtitle` | `FontBody` · `FontSizeXs` · `TextMuted` · LEFT | the line under a title | GameFontHighlightSmall, muted |
| `TypeHeading` | `FontHeading` · `FontSizeBase` · `TextNormal` · LEFT | a section's heading | GameFontNormal |
| `TypeLabel` | `FontBody` · `FontSizeBase` · `TextHighlight` · LEFT | a control's label | GameFontHighlight |
| `TypeBody` | `FontBody` · `FontSizeBase` · `TextHighlight` · `LeadingNormal` · LEFT | running text | GameFontHighlight |
| `TypeButton` | `FontHeading` · `FontSizeBase` · `TextNormal` · CENTER | a button's label | UIPanelButtonTemplate |
| `TypeButtonHighlight` | `FontHeading` · `FontSizeBase` · `TextHighlight` · CENTER | a button's label under the pointer | UIPanelButtonTemplate's highlight |
| `TypeButtonDisabled` | `FontHeading` · `FontSizeBase` · `TextDisabled` · CENTER | a button's label when it cannot be used | UIPanelButtonTemplate's disabled |
| `TypeHint` | `FontBody` · `FontSizeXs` · `TextMuted` · LEFT | a hint, help text | GameFontDisableSmall |
| `TypeNumber` | `FontNumber` · `FontSizeBase` · `TextHighlight` · RIGHT | numbers in a column | NumberFontNormal |
| `TypeCode` | `FontCode` · `FontSizeSm` · `TextHighlight` · LEFT | code, paths, names to type |  |
| `TypeBarLabel` | `FontBar` · `FontSizeXs` · `TextHighlight` · `OutlineThick` · LEFT | a bar's name | Garrison, Tally |
| `TypeBarValue` | `FontBar` · `FontSizeXs` · `TextHighlight` · `OutlineThick` · RIGHT | a bar's value or time | Garrison, Tally |
| `TypeCaption` | `FontBody` · `FontSizeXs` · `TextHighlight` · CENTER | small words on a handle or a strip | GameFontHighlightSmall |
| `TypeBadge` | `FontBar` · `FontSizeXs` · `TextHighlight` · `OutlineThin` · LEFT | a count on an icon | Atelier, Toaster's badge |
| `TypeToastTitle` | `FontTitle` · `FontSizeLg` · `TextNormal` · LEFT | a toast's title | Toaster |
| `TypeToastBody` | `FontBody` · `FontSizeBase` · `TextHighlight` · `LeadingRelaxed` · LEFT | a toast's description | Toaster |

## Spacing

Tailwind's scale: a step is 4 UI units, so Space4 is 16. Half steps are written Half (Space1Half is 6), which keeps every name PascalCase and next to its whole step.

| Token | Value | Use | Source |
|---|---|---|---|
| `Space0` | 0 | none |  |
| `SpacePx` | 1 | one unit: a hairline's offset |  |
| `SpaceHalf` | 2 | half a step | the space between checkboxes |
| `Space1` | 4 | one step | title to subtitle |
| `Space1Half` | 6 | a step and a half | heading to control; the flyout's inset |
| `Space2` | 8 | two steps | Atelier's GAP; the flyout's padding |
| `Space2Half` | 10 | two and a half | Atelier's INSET; a toast's padding |
| `Space3` | 12 | three steps |  |
| `Space3Half` | 14 | three and a half | the windows' scroll inset |
| `Space4` | 16 | four steps | a page's margin; Atelier's GROUP |
| `Space5` | 20 | five steps |  |
| `Space6` | 24 | six steps |  |
| `Space8` | 32 | eight steps |  |
| `Space10` | 40 | ten steps |  |
| `Space12` | 48 | twelve steps |  |
| `Space16` | 64 | sixteen steps |  |

## Gaps, padding and margins

The spacing scale by purpose, and the rhythm of a settings page.

| Token | Value | Use | Source |
|---|---|---|---|
| `GapXs` | 2 | between things that belong together: a stack of checkboxes |  |
| `GapSm` | 4 | between a label and its control |  |
| `Gap` | 8 | between controls | Atelier's GAP |
| `GapLg` | 16 | between groups | Atelier's GROUP |
| `PaddingXs` | 6 | inside a tight box | the flyout's inset |
| `PaddingSm` | 8 | inside a small box | the flyout's padding |
| `Padding` | 10 | inside a box | Atelier's INSET, a toast |
| `PaddingLg` | 16 | inside a page or a window | the settings pages |
| `MarginPage` | 16 | a page's margin | the settings pages' PAD |
| `MarginSection` | 16 | between a page's sections | Atelier's GROUP |
| `Inset` | 10 | a boxed area's inner padding | Atelier's INSET |
| `InsetEdge` | 3 | a backdrop's inset from its edge | the windows' backdrop |
| `RhythmTitleSubtitle` | 4 | a page's title to its subtitle | the settings pages |
| `RhythmHeadingControl` | 6 | a heading to its first control | the settings pages |
| `RhythmCheckbox` | 2 | one checkbox to the next | the settings pages |
| `RhythmLabelSlider` | 4 | a slider's label to the slider | the settings pages |

## Sizes

Heights and widths of the controls, rows, bars, icons and windows the addons draw.

| Token | Value | Use | Source |
|---|---|---|---|
| `ControlHeightSm` | 20 | a compact control | Toaster's lock button, Atelier's search box |
| `ControlHeight` | 22 | a button, an input | Atelier's CONTROL, the settings pages |
| `ControlHeightLg` | 28 | a large control |  |
| `ButtonMinWidth` | 80 | the narrowest a button should be | new |
| `CheckboxSize` | 24 | a checkbox | the settings pages |
| `SliderHeight` | 20 | a slider | MinimalSliderWithSteppersTemplate |
| `SliderHolderHeight` | 26 | a slider with its steppers | the settings pages |
| `CloseButtonSize` | 22 | a window's close button | Almanac, Swatch |
| `RowHeightSm` | 20 | a compact row | Almanac |
| `RowHeight` | 22 | a row | Swatch's gallery |
| `RowHeightLg` | 28 | a roomy row | Atelier's editor; Halo's and Toaster's 30 |
| `RowHeightXl` | 34 | a row with an icon | Brassware's flyout |
| `RowHeight2xl` | 48 | a row with a preview | Atelier's preset list; its 46 |
| `BarHeightSm` | 12 | a bar's header, a thin bar | Garrison |
| `BarHeight` | 14 | a small bar | Garrison |
| `BarHeightLg` | 18 | a bar | Garrison |
| `BarGap` | 3 | between stacked bars | Garrison |
| `IconSizeXs` | 14 | an icon in a bar or a line of text | Garrison |
| `IconSizeSm` | 20 | a small icon | the minimap buttons |
| `IconSize` | 26 | an icon | Brassware's button |
| `IconSizeLg` | 28 | an icon in a row |  |
| `IconSizeXl` | 34 | a large icon | Toaster's toasts |
| `IconCropMin` | 0.07 | where a game icon's crop starts (its border is cut off) | Toaster |
| `IconCropMax` | 0.93 | where it ends | Toaster |
| `MinimapButtonSize` | 31 | an addon's minimap button | the ten minimap buttons |
| `MinimapBackgroundSize` | 24 | the dark disc behind its icon | the minimap buttons |
| `MinimapIconSize` | 20 | its icon | the minimap buttons |
| `MinimapBorderSize` | 50 | its ring | the minimap buttons |
| `MinimapRimOffset` | 5 | how far outside the minimap's edge it sits | the minimap buttons |
| `MinimapSquareInset` | 10 | the inset on a square minimap | Swatch's SQUARE_INSET |
| `MinimapHubSize` | 40 | Brassware's own, larger button | Brassware |
| `MinimapHubIconSize` | 26 | its icon | Brassware |
| `WindowWidthSm` | 460 | a small window's width | Almanac |
| `WindowHeightSm` | 480 | a small window's height | Almanac |
| `WindowWidth` | 480 | a window's width | Swatch's gallery |
| `WindowHeight` | 520 | a window's height | Swatch's gallery |
| `ToastWidth` | 330 | a toast's width | Toaster |

## Edges and radius

WoW has no border radius: the roundness of a box is whatever its edge texture draws. So the radius tokens name edges, and RadiusFull names the round mask. An edge is Swatch's when Swatch registered it, else a Blizzard one at its own size.

| Token | Value | Use | Source |
|---|---|---|---|
| `EdgeHairline` | WHITE8X8 @ 1 | a one-unit line | Atelier's boxes |
| `EdgeThin` | "Swatch Thin" @ 8, else UI-Tooltip-Border @ 10 | a fine metal line | Swatch |
| `EdgeBevel` | "Swatch Bevel" @ 8, else UI-Tooltip-Border @ 10 | a bevelled edge: bars | Swatch; Garrison's and Tally's bars |
| `EdgeTooltip` | UI-Tooltip-Border @ 14 | the tooltip's rounded edge: windows | Almanac, Brassware, Swatch |
| `EdgeDialog` | UI-DialogBox-Border @ 16 | the dialog's heavy edge | Toaster's toasts |
| `EdgeThick` | "Swatch Thick" @ 16, else UI-DialogBox-Border @ 16 | a thick metal frame | Swatch |
| `EdgeFrame` | "Swatch Frames" @ 16, else UI-Tooltip-Border @ 14 | a fine metal frame | Swatch |
| `EdgeTooltipSm` | UI-Tooltip-Border @ 10 | the tooltip's edge, small: a drag handle | Garrison |
| `RadiusNone` | `EdgeHairline` | square corners |  |
| `RadiusSm` | `EdgeBevel` | slightly rounded |  |
| `RadiusMd` | `EdgeTooltip` | rounded |  |
| `RadiusLg` | `EdgeDialog` | heavily rounded |  |
| `RadiusFull` | `MaskCircle` | a circle (a mask, not an edge) | the minimap buttons |
| `RingWidth` | 1 | a focus ring's width |  |
| `RingWidthStrong` | 2 | a stronger one |  |
| `RingOffset` | 1 | its gap from the thing |  |

## Textures

Fills, grounds, sparks and masks. A token names Swatch's media and a Blizzard file for when Swatch could not register it (a file the client does not know yet: new files need a restart).

| Token | Value | Use | Source |
|---|---|---|---|
| `TextureWhite` | WHITE8X8 | plain white, tinted to any colour | the game |
| `TextureBar` | "Swatch Satin", else UI-StatusBar | a bar's fill | Swatch; Garrison, Tally |
| `TextureBarFlat` | "Swatch Flat Bright", else WHITE8X8 | a flat fill: exactly the bar's colour | Swatch |
| `TextureBarStriped` | "Swatch Striped", else UI-StatusBar | a fill with fine diagonal lines | Swatch |
| `TextureBarBrushed` | "Swatch Brushed", else UI-StatusBar | a brushed-metal fill | Swatch |
| `TextureBarGlass` | "Swatch Glass", else UI-StatusBar | a glassy fill | Swatch |
| `TextureBarMatte` | "Swatch Matte", else UI-StatusBar | a nearly flat fill with rounded ends | Swatch |
| `TextureTrough` | "Swatch Inset", else UI-Tooltip-Background | the ground behind a bar's fill | Swatch |
| `TextureSheen` | "Swatch Sheen", else none | light and shade over a fill (none without Swatch) | Swatch |
| `TextureSpark` | "Swatch Glint", else UI-CastingBar-Spark | the glow at a fill's leading edge | Swatch |
| `TextureGlow` | "Swatch Edge Glow", else UI-CastingBar-Spark | a soft round glow | Swatch |
| `TextureEdgeLine` | "Swatch Edge Line", else UI-CastingBar-Spark | a thin bright line | Swatch |
| `TextureTooltipBackground` | UI-Tooltip-Background | the tooltip's ground | the game |
| `TextureDialogBackground` | UI-DialogBox-Background | the dialog's ground | the game; Toaster |
| `TextureShadowEdge` | Swatch-ShadowEdge.tga | a soft shadow's side | Swatch (UI.Shadow) |
| `TextureShadowCorner` | Swatch-ShadowCorner.tga | a soft shadow's corner | Swatch (UI.Shadow) |
| `MaskCircle` | TempPortraitAlphaMask | a round mask | the minimap buttons |
| `TexturePoi` | POIIcons | the map's icon sheet | Garrison |
| `AtlasCheck` | "common-icon-checkmark" | a check mark (an atlas) | Toaster |
| `AtlasCross` | "common-icon-redx" | a red cross (an atlas) | Toaster |
| `BlendNormal` | "BLEND" | the usual blend |  |
| `BlendAdd` | "ADD" | adds light: sparks, glows | the bars, Swatch's gallery |
| `BlendMod` | "MOD" | darkens by multiplying |  |
| `BlendOff` | "DISABLE" | no blending |  |

## Backdrops

A ground, an edge and their colours together, for UI.Backdrop(frame, "Panel").

| Token | Value | Use | Source |
|---|---|---|---|
| `BackdropPanel` | `TextureWhite` · `EdgeTooltip` · `Background` · `BorderBrass` | a window | Almanac, Brassware, Swatch |
| `BackdropCard` | `TextureWhite` · `EdgeHairline` · `Card` · `Border` | a card inside a window | Toaster's settings |
| `BackdropPopover` | `TextureWhite` · `EdgeTooltip` · `Popover` · `BorderStrong` | a floating surface | Atelier's picker |
| `BackdropInset` | `TextureWhite` · `EdgeHairline` · `Well` · `Border` | a sunken box | Atelier, Toaster's tabs |
| `BackdropBar` | `TextureTrough` · `EdgeBevel` · `Popover` · `BorderSteel` | behind a bar | Garrison, Tally |
| `BackdropHandle` | `TextureTooltipBackground` · `EdgeTooltipSm` · `BarHandle` · `White` | a drag handle | Garrison |
| `BackdropHairline` | `EdgeHairline` · `BorderSubtle` | only a hairline around | Atelier |
| `BackdropDialog` | `TextureDialogBackground` · `EdgeDialog` · `White` · `BorderStrong` · tiled 32 | a dialog | the game |
| `BackdropToast` | `TextureDialogBackground` · `EdgeDialog` · `Black` · `BorderStrong` · tiled 32 | a toast | Toaster |

## Shadows

Box shadows, which WoW does not have: UI.Shadow draws one as four soft sides and four soft corners around a frame (Swatch's own two textures), on the frame itself, so it shows, hides and fades with it.

| Token | Value | Use | Source |
|---|---|---|---|
| `ShadowNone` | 0, alpha 0, offset 0, 0 | no shadow |  |
| `ShadowSm` | 4, alpha 0.35, offset 0, 0 | a light lift |  |
| `ShadowMd` | 8, alpha 0.45, offset 0, -1 | a panel's shadow |  |
| `ShadowLg` | 16, alpha 0.55, offset 0, -2 | a floating window's shadow |  |

## Depth

Frame strata, frame levels and draw layers, lowest first.

| Token | Value | Use | Source |
|---|---|---|---|
| `StrataBase` | "MEDIUM" | bars, minimap buttons | Garrison, Tally, the minimap buttons |
| `StrataRaised` | "HIGH" | above the game's frames |  |
| `StrataOverlay` | "DIALOG" | windows | Almanac, Brassware's flyout, Swatch |
| `StrataPopover` | "FULLSCREEN_DIALOG" | toasts | Toaster |
| `StrataTop` | "TOOLTIP" | pickers over everything | Atelier |
| `LevelBase` | 1 | a frame's own level |  |
| `LevelRaised` | 10 | above its neighbours | Tally's bar over the game's |
| `LevelOverlay` | 100 | above a whole frame | Halo |
| `LevelPopover` | 500 | a drag handle, a popover | Toaster |
| `LevelTop` | 9000 | over everything in its stratum | Atelier's picker |
| `LevelStep` | 4 | between stacked things | Toaster's stack |
| `LayerBackground` | "BACKGROUND" | the lowest draw layer |  |
| `LayerBorder` | "BORDER" | edges |  |
| `LayerArtwork` | "ARTWORK" | the usual layer |  |
| `LayerOverlay` | "OVERLAY" | text and things over art |  |
| `LayerHighlight` | "HIGHLIGHT" | shown while pointed at |  |
| `SublayerBack` | -8 | the back of a layer |  |
| `SublayerMid` | 0 | the middle |  |
| `SublayerFront` | 7 | the front |  |

## Opacity

A scale, and the values for what they mean.

| Token | Value | Use | Source |
|---|---|---|---|
| `Opacity0` | 0 | invisible |  |
| `Opacity5` | 0.05 |  |  |
| `Opacity10` | 0.1 |  |  |
| `Opacity20` | 0.2 |  |  |
| `Opacity30` | 0.3 |  |  |
| `Opacity40` | 0.4 |  |  |
| `Opacity50` | 0.5 |  |  |
| `Opacity60` | 0.6 |  |  |
| `Opacity70` | 0.7 |  |  |
| `Opacity80` | 0.8 |  |  |
| `Opacity90` | 0.9 |  |  |
| `Opacity100` | 1 | opaque |  |
| `OpacityDisabled` | 0.5 | a control that cannot be used | one value for the 0.45, 0.5 and 0.55 the addons used |
| `OpacityHover` | 0.12 | a hover overlay |  |
| `OpacityGhost` | 0.3 | a faint ghost of a thing |  |
| `OpacityScrim` | 0.6 | a scrim |  |
| `OpacitySubdued` | 0.7 | something quieter than it is | Toaster's settings |
| `OpacityStack1` | 1 | the first of a stack | Toaster |
| `OpacityStack2` | 0.6 | the second | Toaster |
| `OpacityStack3` | 0.3 | the third | Toaster |

## Motion

Durations in seconds, the shared smoothing rate (UI.Approach), and how often things are checked. UI.Ease names the curves.

| Token | Value | Use | Source |
|---|---|---|---|
| `DurationInstant` | 0 | no animation |  |
| `DurationFast` | 0.15 | a quick fade | Tether |
| `DurationNormal` | 0.25 | a snap into place | Halo |
| `DurationSlow` | 0.45 | a flash | Halo |
| `DurationSlower` | 1.6 | a slow ripple | Halo |
| `SmoothRate` | 14 | how fast UI.Approach closes in: 1 - e^(-14 dt) a frame | Toaster, Halo |
| `PulseRate` | 1.1 | pulses a second | Halo |
| `SlideDistance` | 20 | how far a thing slides in | Toaster |
| `ScaleStep` | 0.05 | one step of a scale slider | Toaster |
| `LifetimeToast` | 5 | how long a toast stays | Toaster |
| `DelayClose` | 0.8 | how long before a menu left by the pointer closes | Brassware's flyout |
| `PollFast` | 0.05 | a check twenty times a second |  |
| `PollNormal` | 0.25 | four times a second | Garrison's redraws |
| `PollSlow` | 1 | once a second | Garrison's reads |

## Bars

A stack of small status bars (Views.BarStack): framed rows with a fill, and rows of words. The values are Garrison's own, so its bars look as they did before the Views. Heights are BarHeightSm (a header), BarHeight (a line, a note) and BarHeightLg (a bar), BarGap apart.

| Token | Value | Use | Source |
|---|---|---|---|
| `BarGround` | 0.04, 0.04, 0.06 @ 0.92 (#0a0a0f) | a framed row's backing | Garrison |
| `BarLabel` | 0.94, 0.94, 0.97 (#f0f0f7) | a bar's name | Garrison |
| `BarValue` | = `White` | a bar's time or count (alias of White) | Garrison |
| `BarValueBound` | 0.77, 0.78, 0.83 (#c4c7d4) | a time that is only an upper limit: a shade off white | Garrison |
| `BarWords` | = `TextPale` | a line of words and a note (alias of TextPale) | Garrison |
| `BarHeaderCount` | 0.56, 0.58, 0.65 (#8f94a6) | the count beside a group's header | Garrison |
| `BarHeaderTint` | 0.45 | how far a header's side colour is mixed toward white, to read on the dark | Garrison |
| `BarHandle` | 0.2, 0.2, 0.3 @ 0.85 (#33334d) | the drag handle's ground | Garrison |
| `BarFillFull` | 1 | a fill's alpha: a timer, a score | Garrison |
| `BarFillStrong` | 0.75 | a capture the enemy is making | Garrison |
| `BarFillSoft` | 0.45 | a capture our side is making | Garrison |
| `BarFillIndeterminate` | 0.15 | a full, dim fill for a time not known | Garrison |
| `BarSparkMin` | 0 | below this fraction the spark hides | Garrison |
| `BarSparkMax` | 1 | above this one too | Garrison |
| `BarSparkWidth` | 5 | the spark's width, Swatch's glint | Garrison |
| `BarSparkHeight` | 18 | its height | Garrison |
| `BarSparkWidthPlain` | 12 | the spark's width, the game's own | Garrison |
| `BarSparkHeightPlain` | 22 | its height | Garrison |
| `BarInsetLeft` | 1 | the fill and face inside the row's edge: left | Garrison |
| `BarInsetRight` | 2 | right | Garrison |
| `BarInsetTop` | 1 | top | Garrison |
| `BarInsetBottom` | 2 | bottom | Garrison |
| `BarGlossInsetLeft` | 2 | the game's plain gloss line: from the left | Garrison |
| `BarGlossInsetRight` | 3 | from the right | Garrison |
| `BarGlossInsetTop` | 2 | from the top | Garrison |
| `BarGlossHeight` | 1 | its height | Garrison |
| `BarIconInset` | 5 | a map icon from the row's left | Garrison |
| `BarTextInset` | 6 | a name and a value from the row's sides, and from each other | Garrison |
| `BarTextInsetIcon` | 23 | a name from the left when an icon is there | Garrison |
| `BarWordsInset` | 2 | the words of a row of words from its sides | Garrison |
| `BarLevelRow` | 1 | a row above the stack, in frame levels | Garrison |
| `BarLevelFill` | 1 | a fill above its row | Garrison |
| `BarLevelOverlay` | 3 | the edge, gloss, spark, icon and words above the row | Garrison |
| `BarSublayerFace` | 1 | the face in the row's BACKGROUND layer | Garrison |
| `BarSublayerGloss` | 1 | the gloss in the overlay's BACKGROUND layer | Garrison |
| `BarSublayerSpark` | 2 | the spark in the ARTWORK layer | Garrison |
| `BarSublayerIcon` | 3 | the icon above it | Garrison |
| `BarStackWidth` | 240 | a stack's width before a size is chosen | Garrison |
| `BarStackScale` | 1 | its scale | Garrison |
| `BarStackPoint` | "TOP" | where it sits on the screen: the point, of the stack and the screen alike | Garrison |
| `BarStackX` | 0 | its offset from there, across | Garrison |
| `BarStackY` | -190 | and down | Garrison |
| `BarStackHandleHeight` | 14 | the drag handle the rows hang from | Garrison |

## Settings pages

A settings page in the game's Settings panel (Views.SettingsPage). The rhythm is the Gaps section's; the controls are the game's own templates, named here, with their words set in the Type styles. A slider preset is { min, max, step, format, factor }: the label shows format of the value times factor, rounded.

| Token | Value | Use | Source |
|---|---|---|---|
| `SliderScale` | 0.5 to 2, step 0.05, "%d%%" of 100 times it | a size, as a percentage | Garrison |
| `SliderStackWidth` | 160 to 400, step 10, "%d px" of 1 times it | a stack's width in pixels | Garrison |
| `SliderWidth` | 260 | a slider's width | the settings pages |
| `ButtonWidthLg` | 160 | a wide button | the settings pages |
| `TemplateCheck` | "UICheckButtonTemplate" | a checkbox | the game |
| `TemplateButton` | "UIPanelButtonTemplate" | a button | the game |
| `TemplateSlider` | "MinimalSliderWithSteppersTemplate" | the slider the Settings panel uses | the game |
| `TemplateSliderPlain` | "OptionsSliderTemplate" | the older slider, where the client lacks that one | the game |
| `TemplateBackdrop` | "BackdropTemplate" | a frame that can have a backdrop | the game |

## Minimap buttons

An addon's button on the minimap's rim (Views.MinimapButton), or in Brassware's flyout when Brassware takes it. Each member of the set has its own place on the rim, so they do not sit on each other.

| Token | Value | Use | Source |
|---|---|---|---|
| `MinimapLevel` | 8 | the button's frame level | the minimap buttons |
| `MinimapPressDip` | 1 | how far the icon dips while pressed, right and down | the game's own minimap buttons |
| `MinimapIconPath` | "Interface\AddOns\%s\Media\%s" | an addon's icon: its folder, then its name | the set's icons |
| `TextureMinimapHighlight` | UI-Minimap-ZoomButton-Highlight | the glow while pointed at | the game |
| `TextureMinimapBackground` | UI-Minimap-Background | the dark disc behind the icon | the game |
| `TextureMinimapBorder` | MiniMap-TrackingBorder | the ring | the game |
| `MaskWrap` | "CLAMPTOBLACKADDITIVE" | how the round mask wraps | the minimap buttons |
| `MinimapAngleGarrison` | 20 | Garrison's place: degrees, counter-clockwise from the right | Garrison |
| `MinimapAngleAlmanac` | 110 | Almanac's | Almanac |
| `MinimapAngleSwatch` | 155 | Swatch's | Swatch |
| `MinimapAngleToaster` | 200 | Toaster's | Toaster |
| `MinimapAngleBrassware` | 225 | Brassware's own | Brassware |
| `MinimapAngleAtelier` | 245 | Atelier's | Atelier |
| `MinimapAngleTally` | 290 | Tally's | Tally |
| `MinimapAngleAutomaton` | 320 | Automaton's | Automaton |
| `MinimapAngleHalo` | 340 | Halo's | Halo |
| `MinimapAngleTether` | 350 | Tether's | Tether |

## Glyphs, anchors and ratios

Signs a View writes, where its tooltips open, and the ratios it measures with.

| Token | Value | Use | Source |
|---|---|---|---|
| `AnchorTooltip` | "ANCHOR_RIGHT" | where a control's tooltip opens | the settings pages |
| `AnchorTooltipMinimap` | "ANCHOR_LEFT" | where a minimap button's tooltip opens (toward the screen) | the minimap buttons |
| `GlyphAtMost` | "≤" | "at most" before an upper limit (only Swatch's fonts are sure to have it) | Garrison |
| `GlyphAtMostPlain` | "<" | the same in the game's own font | Garrison |
| `RatioHalf` | 0.5 | a half: a radius from a width |  |

## Helpers

| Helper | What it does |
|---|---|
| `UI.RGBA` | a colour's red, green, blue and alpha, as four numbers |
| `UI.RGB` | its red, green and blue |
| `UI.Hex` | its escape code without the |c: "ffrrggbb" |
| `UI.Wrap` | text in the colour, for chat and font strings: "|cffrrggbb" .. text .. "|r" |
| `UI.Alpha` | the colour with another alpha, as four numbers |
| `UI.Mix` | two colours mixed, t = 0 the first and 1 the second (clamped), as four numbers |
| `UI.Color` | the game's Color object for a colour, a new one each call (yours to change), or nil when the client has none |
| `UI.ClassColor` | a class's colour ("WARRIOR"), from the game; white for a class it does not know |
| `UI.QualityColor` | an item quality's colour (0 poor ... 7 heirloom), the game's own when it has one |
| `UI.Media` | a texture's file: Swatch's when it registered it (true as the second value), else the Blizzard one |
| `UI.FontFile` | a font family's file: Swatch's when it registered it for this client, else the game's own font |
| `UI.Font` | sets a font string (or a Font) to a text style: font, size, outline, colour, shadow, leading, alignment; overrides = { size = "Lg", color = "Accent", ... } changes some of it for this one |
| `UI.FontObject` | a Font for a text style, for SetFontObject: made once (named SwatchFont<Style>), kept up to date |
| `UI.Backdrop` | gives a frame made with BackdropTemplate a backdrop: its ground, edge and colours; overrides = { fill = "Card", edge = "Bevel", ... } |
| `UI.Shadow` | draws a soft shadow around a frame ("Sm", "Md", "Lg"; "None" takes it away); false when the client does not know the shadow's files yet (a restart) |
| `UI.Ground` | gives a frame made with BackdropTemplate a ground only, a texture in a colour, with no edge and no inset: UI.Ground(frame, "TooltipBackground", "BarGround") |
| `UI.Edge` | gives a frame made with BackdropTemplate an edge only, in a colour: Swatch's when registered, else the Blizzard file at its own size: UI.Edge(frame, "Bevel", "BorderSteel") |
| `UI.Round` | a value to the nearest step (0.05, 10, ...); a step of 1/n is rounded as n parts, so 0.05 gives 0.75 exactly |
| `UI.Format` | a slider preset's label for a value: its format of value times factor, rounded (UI.Format("Scale", 0.75) is "75%") |
| `UI.RimPoint` | where a button sits on the minimap's rim, as x, y from its centre: angle in degrees (counter-clockwise from the right), the rim's radius, and true for a square minimap (the button then runs along its edge, MinimapSquareInset in from the corners) |
| `UI.RimAngle` | the angle, in degrees from 0 to 360 counter-clockwise from the right, of a point dx, dy from the minimap's centre (where a dragged button goes) |
| `UI.Ease` | a curve's value at t (0..1, clamped): "Linear", "In", "Out", "InOut", "OutCubic" |
| `UI.Approach` | moves current toward target for a frame of dt seconds, by 1 - e^(-rate dt) of the way (rate: SmoothRate unless given): the smoothing every addon used |
| `UI.Has` | true when there is a token or helper of that name (reading one that is not there raises) |
| `UI.Names` | every token's name, sorted, in a new table (Swatch.UI cannot be listed with pairs) |

## Views

Swatch.Views are the set's components: an addon hands a View data, words and callbacks, and the View draws, every
value it draws with a token above. An addon that uses them keeps only its models and controllers: it makes no frame
that shows and holds no colour, size, font or file (brassware/scripts/tests/test_mvc.lua checks Garrison for that;
tools/test_views_lint.lua checks the Views use nothing but tokens).

```lua
local Views = Swatch.Views
local stack = Views.BarStack{ owner = "Garrison", layout = function() return GarrisonDB.layout end }
stack:Create()                        -- at login
stack:Show({ { key = "gate", kind = "timer", label = "Battle begins", text = "0:36", fraction = 0.6 } })
```

- Options are checked: an unknown one, a missing one or one of the wrong type raises where it is written. There are
  no style options; a View takes what a thing is, never how it looks.
- A View is an object of methods, called with a colon. Its frames cannot be reached; what it shows is read through
  its own accessors (`BarStack:Rows()`, `SettingsPage:Items()`).
- Making a View makes no frame: it makes them when asked (`Create`, `Register`, `Show`).
- With an owner, a View offers its parts to Atelier on the owner's behalf, as `@<owner>/<key>`.

### Views.Chat

An addon's lines in the chat frame: its name in the ChatPrefix colour, then the words.

| Option | Type | Needed | What it is |
|---|---|---|---|
| `owner` | string | yes | the addon's name, written before each line |

| Method | What it does |
|---|---|
| `:Say(text)` | one line: the owner's name, then the text |
| `:Line(text)` | a line under the last one, indented, without the name |

### Views.BarStack

A movable stack of small status bars, from a list of bars (data: see ViewBars.lua), with its place and size kept in a layout table the addon saves.

| Option | Type | Needed | What it is |
|---|---|---|---|
| `owner` | string | yes | the addon's name: the frame is <owner>Frame, Atelier's items @<owner>/... |
| `layout` | function | yes | returns the saved layout table: { point, rel, x, y, scale, width, up, locked } |
| `sample` | function or nil | no | returns a list of sample bars, for Atelier's studio |

| Method | What it does |
|---|---|
| `:Create()` | makes the frame (once, at login) and puts it where the layout says |
| `:Show(bars)` | draws the list, a row per bar, in order |
| `:Hide()` | takes every row down |
| `:Layout()` | puts the stack where the layout table says (after the addon changed or reset it) |
| `:SetScale(scale)` | a new size, the stack staying where it is on the screen |
| `:SetWidth(width)` | a new width |
| `:SetUp(up)` | true: the rows rise above the handle; false: they hang below it |
| `:SetLocked(locked)` | false: a handle shows and the stack can be dragged |
| `:IsLocked()` | whether it is locked |
| `:IsUp()` | whether it grows upwards |
| `:Scale()` | its scale |
| `:Width()` | its width |
| `:Rows()` | what is drawn, as data, a new table each call: { key, kind, label, text (as drawn), framed, height, bound, labelColor, textColor (token names), icon (its crop), fillValue, fillTone, fillAlpha, rightValue, rightTone, spark } |
| `:State()` | the frame as data: { created, locked, up, scale, width, point, rel, x, y, mouse, handleShown, clamp = { left, right, top, bottom } } |

### Views.SettingsPage

An addon's page in the game's Settings panel: a title, a subtitle, then headings, checkboxes, sliders and buttons in order, each control with a getter and a setter.

| Option | Type | Needed | What it is |
|---|---|---|---|
| `owner` | string | yes | the addon's name: the page's title and its name in the Settings panel |
| `subtitle` | string or nil | no | a line under the title |
| `onDefault` | function or nil | no | called by the panel's Defaults button, before the controls read again |

| Method | What it does |
|---|---|
| `:Heading(text)` | a heading over the controls after it |
| `:Check{ text, tooltip, get, set }` | a checkbox |
| `:Slider{ label, preset, get, set }` | a slider with steppers, its label above it |
| `:Button{ text, tooltipTitle, tooltip, onClick }` | a button |
| `:Register()` | builds the page and adds it to the Settings panel; false when the client has none |
| `:Open()` | opens the Settings panel at this page |
| `:Refresh()` | every control reads its getter again |
| `:IsRegistered()` | whether the page is in the Settings panel |
| `:Items()` | what is on the page, in order, as the addon handed it over: { kind, text, label, preset, tooltip, tooltipTitle, get, set, onClick } |

### Views.MinimapButton

An addon's button on the minimap's rim (or in Brassware's flyout): its icon, a click, a tooltip, dragged round the rim; where it sits and whether it shows are kept in a table the addon saves.

| Option | Type | Needed | What it is |
|---|---|---|---|
| `owner` | string | yes | the addon's name: the title, the icon (MinimapIconPath: the owner's own, in its Media folder), the place to start from (the token MinimapAngle<owner>) and the frame's name (<owner>MinimapButton) |
| `state` | function | yes | returns the saved table { hide, angle }, asked each time it is needed |
| `onClick` | function | yes | called with the mouse button when it is clicked |
| `lines` | table | yes | the tooltip's lines under the title ("Left-click: settings") |

| Method | What it does |
|---|---|
| `:Create()` | at login: joins Brassware, or makes the button on the rim |
| `:SetShown(on)` | shows or hides it, wherever it lives, and keeps the choice |
| `:IsShown()` | whether it is to show (the saved switch) |
| `:Refresh()` | after a reset: back to the saved place and switch |
| `:IsGrouped()` | whether Brassware holds it |

## Atelier

Atelier, the set's restyler, lets a look override what an addon draws; its Reset goes back to the addon's own
values. Once an addon draws with the tokens, the tokens are those values. They map onto Atelier's properties so:

| Atelier kind | Property | From |
|---|---|---|
| FontString | fontFile, fontSize, fontOutline | a `Type*` style's `font`, `size`, `outline` |
| FontString | textColor, shadowColor, shadowOffset, justifyH | its `color`, `shadow`, `justifyH` |
| Frame | edgeFile, edgeSize, borderColor, bgColor | a `Backdrop*`'s `edge`, `line`, `fill` |
| StatusBar | barTexture, barColor | a `TextureBar*`, any colour |
| Texture | file, color, blend | a `Texture*`, any colour, a `Blend*` |

## Moving an addon onto the tokens

1. Add `## Dependencies: Swatch` to its toc, and `local UI = Swatch.UI` where it draws.
2. Replace literal colours with tokens, file by file (`SetTextColor(0.6, 0.6, 0.65)` becomes
   `SetTextColor(UI.RGBA(UI.TextMuted))`; `|cff55ff55` becomes `UI.Wrap(text, "ChatPrefix")`).
3. Replace font objects and hand-set fonts with `UI.Font(fontString, "Label")`, and backdrop tables with
   `UI.Backdrop(frame, "Panel")`.
4. Replace spacing and sizes with `Space*`, `Gap*`, `Padding*`, `RowHeight*`, `ControlHeight*` and the rest.
5. Drop the copies that are no longer needed (a local MEDIA table, a fallback for when Swatch is absent).
6. Run brassware/scripts/run_tests.sh: scripts/tests/test_tokens.lua checks every token it uses exists and that the
   toc declares the dependency.
