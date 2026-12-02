-- UI: Swatch.UI, the design tokens every Brassware addon draws from (pure data; tools/test_ui.lua checks it, and
-- UI.md is printed from it by tools/make_ui_md.lua). The helpers that apply them are in UIKit.lua.
--
-- One flat table of PascalCase names, in the manner of shadcn's theme: semantic roles first (Background, Foreground,
-- Primary, Muted, Border, Ring ...), then the game's own domains (factions, item qualities, power), then scales
-- (FontSize*, Space*, Opacity*, Duration* ...) and composites that name other tokens (Type*, Backdrop*, Radius*).
-- An addon that uses them declares `## Dependencies: Swatch`, so Swatch (and the media it registers) has loaded first:
--   local UI = Swatch.UI
--   label:SetTextColor(UI.RGBA(UI.TextMuted))       UI.Font(label, "Body")       UI.Backdrop(frame, "Panel")
--
-- The values unify what the set's addons wrote by hand before (twelve muted greys became TextMuted, and so on); each
-- token's note says what it is for and where its value came from. Nothing here calls the game: a colour is a table
-- { r, g, b, a, hex = "ffrrggbb" }, and a texture or a font names Swatch's own media, with a Blizzard file to use when
-- Swatch could not register it (UIKit.lua resolves it). Addons read the tokens through Swatch.UI, a read-only face
-- (UIKit.lua's seal): c[1] and c.hex read as here, but unpack, # and pairs see nothing, so a colour is read with
-- UI.RGBA(c) and the tokens are listed with UI.Names().
--
-- Shapes:
--   colour        { r, g, b, a, hex }                  an alias is the very same table (TextLink = Accent)
--   font family   { kind = "font", name = <Swatch font name> | nil }   nil: the game's own font (STANDARD_TEXT_FONT)
--   texture       { kind = <LibSharedMedia type>, name = <Swatch name> | nil, file = <fallback path> | nil }
--   edge          { kind = "border", name, size, inset, file, fileSize }   size/inset for Swatch's edge, fileSize for the fallback
--   text style    { font, size, outline, color, shadow, leading, justifyH }   each a token name (justifyH: "LEFT"/"RIGHT"/nil)
--   text shadow   { x, y, color, alpha }                color: a token name
--   backdrop      { bg, edge, fill, line, tile }        token names (bg and fill may be nil)
--   shadow        { size, alpha, x, y }                 a soft shadow drawn around a frame (UIKit.lua's UI.Shadow)

local _, ns = ...
ns = ns or {} -- (brassware/scripts/tests/test_media.lua loads this file with no game around it)
-- (the global Swatch, which holds only Swatch.UI, is made in UIKit.lua once the tokens are sealed)

local UI = {}
ns.UI = UI

-- The documentation of every token, in order: { { title, intro, tokens = { { name, use, source } } } }. Every token is
-- defined through def(), so none can go undocumented; tools/make_ui_md.lua prints UI.md from it.
local docs = {}
ns.uiDocs = docs
local section

local function begin(title, intro)
    section = { title = title, intro = intro, tokens = {} }
    docs[#docs + 1] = section
end

local function def(name, value, use, source)
    UI[name] = value
    section.tokens[#section.tokens + 1] = { name = name, use = use, source = source }
    return value
end

local function byte(v) return math.floor(v * 255 + 0.5) end

local function rgb(r, g, b, a)
    return { r, g, b, a or 1, hex = string.format("ff%02x%02x%02x", byte(r), byte(g), byte(b)) }
end

local function hex(code) -- "55ff55" -> a colour
    local function part(i) return tonumber(code:sub(i, i + 1), 16) / 255 end
    return rgb(part(1), part(3), part(5))
end

local WHITE8X8 = "Interface\\Buttons\\WHITE8X8"
local TOOLTIP_BORDER = "Interface\\Tooltips\\UI-Tooltip-Border"
local DIALOG_BORDER = "Interface\\DialogFrame\\UI-DialogBox-Border"
local STATUSBAR = "Interface\\TargetingFrame\\UI-StatusBar"
local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local TOOLTIP_BACKGROUND = "Interface\\Tooltips\\UI-Tooltip-Background"
local OURS = "Interface\\AddOns\\Swatch\\Media\\Textures\\"

--------------------------------------------------------------------------------
-- Colours
--------------------------------------------------------------------------------

begin("Surfaces", "The dark grounds things are drawn on, each with the colour of what is drawn on it.")
def("Background", rgb(0.06, 0.06, 0.09, 0.96), "a window's ground", "Almanac, Brassware's flyout and Swatch's gallery")
def("Foreground", rgb(1, 1, 1), "text and icons on Background", "the game's highlight white")
def("Card", rgb(0.09, 0.09, 0.10), "a raised panel inside a window", "Toaster's settings cards")
def("CardForeground", rgb(1, 1, 1), "text on a Card", "")
def("Popover", rgb(0.04, 0.04, 0.05, 0.92), "a floating surface: a picker, a bar's backing", "Atelier's picker, the bars' backing")
def("PopoverForeground", rgb(1, 1, 1), "text on a Popover", "")
def("Muted", rgb(0.05, 0.05, 0.07), "a sunken well: a preview, a tab's box", "Atelier's preview well, Toaster's tabbed box")
def("MutedForeground", rgb(0.60, 0.60, 0.64), "secondary text: subtitles, hints, labels of lesser things",
    "Toaster's muted; one grey for the twelve the addons used")
def("Well", UI.Muted, "alias of Muted", "")
def("Canvas", rgb(0.03, 0.03, 0.04, 0.95), "the deepest ground: a stage things are previewed on", "Atelier's studio")
def("Trough", rgb(0.05, 0.06, 0.12), "behind a bar's fill", "Garrison's and Tally's bars")

begin("Actions and status", "Roles for what a thing means, each with the colour of text drawn on it.")
def("Primary", rgb(0.70, 0.60, 0.35), "the set's own colour: window edges, the main action", "the windows' brass border")
def("PrimaryForeground", rgb(0.06, 0.06, 0.09), "text on Primary", "")
def("Brass", UI.Primary, "alias of Primary", "")
def("Secondary", rgb(0.17, 0.19, 0.25, 0.9), "a quieter action, a bar's frame", "Garrison's steel bar border")
def("SecondaryForeground", rgb(0.80, 0.82, 0.88), "text on Secondary", "Toaster's default")
def("Steel", UI.Secondary, "alias of Secondary", "")
def("Accent", rgb(0.35, 0.75, 1), "hover and focus, links, a selected thing", "Atelier's accent")
def("AccentForeground", rgb(0.06, 0.06, 0.09), "text on Accent", "")
def("Destructive", rgb(0.92, 0.33, 0.33), "errors and actions that delete", "Toaster's error")
def("DestructiveForeground", rgb(1, 1, 1), "text on Destructive", "")
def("Success", rgb(0.30, 0.78, 0.45), "done, gained, on", "Toaster's success (and Atelier's \"overridden\" green)")
def("SuccessForeground", rgb(0.06, 0.06, 0.09), "text on Success", "")
def("Warning", rgb(0.96, 0.72, 0.22), "needs attention soon", "Toaster's warning, Swatch's amber")
def("WarningForeground", rgb(0.06, 0.06, 0.09), "text on Warning", "")
def("Amber", UI.Warning, "alias of Warning", "")
def("Info", rgb(0.35, 0.62, 0.95), "neutral news, running status", "Toaster's info")
def("InfoForeground", rgb(0.06, 0.06, 0.09), "text on Info", "")
def("Loading", rgb(0.55, 0.62, 0.78), "something still on its way", "Toaster's loading")

begin("Borders and rings", "Lines around and between things, and the ring that marks focus.")
def("Border", rgb(0.30, 0.24, 0.16), "the usual line: a box's edge, a section's rule", "the inner bronze line")
def("BronzeDark", UI.Border, "alias of Border", "")
def("BorderStrong", rgb(0.43, 0.34, 0.22), "a stronger line: a box's outer edge", "the outer bronze line")
def("Bronze", UI.BorderStrong, "alias of BorderStrong", "")
def("BorderBrass", UI.Primary, "a window's edge (alias of Primary)", "")
def("BorderSteel", UI.Secondary, "a bar's edge (alias of Secondary)", "")
def("BorderSubtle", rgb(0.30, 0.30, 0.35), "a hairline that should barely show", "Atelier's hairlines")
def("Input", UI.BorderSubtle, "an input's edge (alias of BorderSubtle)", "")
def("Ring", rgb(0.35, 0.75, 1, 0.8), "the outline of the focused or chosen thing", "Accent, a little see-through")

begin("Text", "Text colours in the game's own convention: gold for what is normal, white for what stands out.")
def("TextNormal", rgb(1, 0.82, 0), "headings, titles, button labels", "the game's gold (GameFontNormal)")
def("Gold", UI.TextNormal, "alias of TextNormal", "")
def("TextHighlight", rgb(1, 1, 1), "labels and values", "the game's white (GameFontHighlight)")
def("TextMuted", UI.MutedForeground, "subtitles and hints (alias of MutedForeground)", "")
def("TextDisabled", rgb(0.5, 0.5, 0.5), "what cannot be used now", "the game's grey (GameFontDisable)")
def("TextPale", rgb(0.89, 0.81, 0.56), "gold words that should not shout", "Garrison's gold text")
def("TextLink", UI.Accent, "a clickable word (alias of Accent)", "")

begin("States and scrims", "Overlays laid over a thing as it is pointed at or chosen, and the dark laid over what is behind.")
def("StateHover", rgb(1, 1, 1, 0.12), "under the pointer", "Brassware's flyout rows")
def("StateSelected", rgb(1, 1, 1, 0.15), "chosen", "the addons' row highlights")
def("StatePressed", rgb(1, 1, 1, 0.06), "held down", "")
def("StateGloss", rgb(1, 1, 1, 0.10), "light along a bar's top", "the bars' plain gloss")
def("StateTint", rgb(1, 1, 1, 0.03), "every other row of a list", "Atelier's preset list")
def("Scrim", rgb(0, 0, 0, 0.6), "darkens what is behind: a track, a dimmed ground", "Toaster's progress track")
def("ScrimStrong", rgb(0, 0, 0, 0.8), "darkens it more", "")
def("Black", rgb(0, 0, 0), "black", "")
def("White", rgb(1, 1, 1), "white", "")

begin("Charts", "Five colours for series that must be told apart.")
def("Chart1", UI.Info, "first series (alias of Info)", "")
def("Chart2", UI.Success, "second series (alias of Success)", "")
def("Chart3", UI.Warning, "third series (alias of Warning)", "")
def("Chart4", rgb(0.58, 0.35, 0.90), "fourth series", "Toaster's experience purple")
def("Chart5", UI.Destructive, "fifth series (alias of Destructive)", "")

begin("Factions and reactions", "The sides of the world, and how a unit stands toward the player.")
def("FactionAlliance", rgb(0.25, 0.50, 1), "the Alliance", "Garrison")
def("FactionHorde", rgb(0.90, 0.25, 0.20), "the Horde", "Garrison")
def("FactionNeutral", rgb(0.85, 0.70, 0.30), "no side, or both", "Garrison")
def("FactionUnknown", rgb(0.50, 0.50, 0.56), "a side that cannot be told", "Garrison")
def("ReactionHostile", rgb(1, 0.22, 0.18), "an enemy", "Halo")
def("ReactionNeutral", rgb(1, 0.84, 0.20), "neither friend nor foe", "Halo")
def("ReactionFriendly", rgb(0.30, 0.95, 0.42), "a friend", "Halo")
def("ReactionDead", rgb(0.5, 0.5, 0.5), "dead", "Halo")
def("ReactionObject", rgb(0.35, 0.85, 1), "a thing, not a unit", "Halo")
def("CastBar", rgb(1, 0.82, 0.30), "a spell being cast", "Halo")
def("CastChannel", rgb(0.40, 0.80, 1), "a spell being channelled", "Halo")

begin("Items, power and progress",
    "Item qualities (UI.QualityColor prefers the client's own table), power types, and the progress bars of a character.")
def("QualityPoor", rgb(0.62, 0.62, 0.62), "poor (grey) items, junk", "the game; Toaster's junk")
def("QualityCommon", rgb(1, 1, 1), "common (white) items", "the game")
def("QualityUncommon", rgb(0.12, 1, 0), "uncommon (green) items", "the game")
def("QualityRare", rgb(0, 0.44, 0.87), "rare (blue) items", "the game")
def("QualityEpic", rgb(0.64, 0.21, 0.93), "epic (purple) items", "the game")
def("QualityLegendary", rgb(1, 0.5, 0), "legendary (orange) items", "the game")
def("QualityArtifact", rgb(0.90, 0.80, 0.50), "artifacts", "the game")
def("QualityHeirloom", rgb(0, 0.8, 1), "heirlooms", "the game")
def("PowerMana", rgb(0.25, 0.55, 1), "mana", "Toaster's readable blue, not the game's pure 0, 0, 1")
def("PowerRage", rgb(1, 0, 0), "rage", "the game")
def("PowerEnergy", rgb(1, 1, 0), "energy", "the game")
def("PowerFocus", rgb(1, 0.5, 0.25), "focus", "the game")
def("PowerRunicPower", rgb(0, 0.82, 1), "runic power", "the game")
def("ProgressXp", rgb(0.58, 0.35, 0.90), "experience", "Toaster (Tally's was 0.58, 0, 0.55)")
def("ProgressRested", rgb(0.25, 0.55, 1), "rested experience", "Toaster")
def("ProgressReputation", rgb(0, 0.6, 0.1), "reputation", "Tally")
def("ProgressHonor", rgb(1, 0.24, 0), "honor", "Tally")
def("ProgressGold", UI.TextNormal, "gold (alias of TextNormal)", "Tally")

begin("Chat and dispel", "Colours for words written to the chat, and for the kinds of debuff that can be dispelled.")
def("ChatPrefix", hex("55ff55"), "an addon's name before its chat line", "six addons' |cff55ff55")
def("ChatWarning", hex("ff9933"), "a warning written to the chat", "Atelier")
def("ChatError", hex("ff5555"), "an error written to the chat", "Atelier")
def("ChatWhisper", rgb(1, 0.5, 1), "a whisper", "Toaster")
def("ChatBnet", rgb(0, 0.8, 1), "a Battle.net message", "Toaster")
def("ChatChannel", rgb(0.25, 1, 0.25), "a channel message", "Toaster")
def("DispelMagic", rgb(0.20, 0.60, 1), "magic", "Toaster")
def("DispelCurse", rgb(0.60, 0, 1), "curse", "Toaster")
def("DispelDisease", rgb(0.60, 0.40, 0), "disease", "Toaster")
def("DispelPoison", rgb(0, 0.60, 0), "poison", "Toaster")

--------------------------------------------------------------------------------
-- Typography
--------------------------------------------------------------------------------

local function font(name) return { kind = "font", name = name } end

begin("Font families",
    "Swatch's fonts by role. WoW has no font weight, so the weight is the family's own file. A font Swatch could not " ..
    "register (a client whose script it does not cover: Cinzel, Barlow and Rajdhani are Latin only, none of them " ..
    "cover Korean or Chinese) falls back to the game's font.")
def("FontGame", font(nil), "the client's own font, whatever its language", "STANDARD_TEXT_FONT")
def("FontSans", font("Fira Sans Medium"), "the set's sans: body text", "Swatch (Medium: the regular weight is thin in WoW)")
def("FontSansThin", font("Fira Sans"), "the regular weight, for large sizes only", "Swatch")
def("FontSansSemiBold", font("Fira Sans SemiBold"), "headings", "Swatch")
def("FontSansBold", font("Fira Sans Bold"), "titles and bars", "Swatch; Garrison's and Tally's bars")
def("FontMono", font("Fira Mono Medium"), "code and fixed-width text", "Swatch")
def("FontMonoThin", font("Fira Mono"), "the regular mono weight", "Swatch")
def("FontMonoBold", font("Fira Mono Bold"), "bold mono", "Swatch")
def("FontNeutral", font("Inter Medium"), "a neutral, very legible sans", "Swatch")
def("FontNeutralSemiBold", font("Inter SemiBold"), "Inter's headings", "Swatch")
def("FontNeutralBold", font("Inter Bold"), "Inter's titles", "Swatch")
def("FontHumanist", font("Alegreya Sans Medium"), "a bookish humanist sans", "Swatch")
def("FontHumanistBold", font("Alegreya Sans Bold"), "its bold", "Swatch")
def("FontNumber", font("JetBrains Mono Bold"), "numbers that must line up", "Swatch")
def("FontDisplay", font("Cinzel Bold"), "engraved capitals for names (Latin only)", "Swatch")
def("FontCondensed", font("Barlow Condensed SemiBold"), "narrow technical text (Latin only)", "Swatch")
def("FontCondensedBold", font("Barlow Condensed Bold"), "its bold (Latin only)", "Swatch")
def("FontTech", font("Rajdhani SemiBold"), "squared, futuristic text (Latin only)", "Swatch")
def("FontTechBold", font("Rajdhani Bold"), "its bold (Latin only)", "Swatch")
def("FontBody", UI.FontSans, "body text and labels (alias of FontSans)", "the user's choice")
def("FontHeading", UI.FontSansSemiBold, "headings (alias of FontSansSemiBold)", "")
def("FontTitle", UI.FontSansBold, "titles (alias of FontSansBold)", "")
def("FontBar", UI.FontSansBold, "words on bars (alias of FontSansBold)", "Garrison, Tally")
def("FontCode", UI.FontMono, "code (alias of FontMono)", "")

begin("Font sizes",
    "In the game's UI units. Xs, Base and Xl are the sizes of the game's own Small, Normal and Large fonts; 10 to 16 are " ..
    "the ones the addons use.")
def("FontSize2xs", 9, "the smallest that still reads", "the game's tiny font")
def("FontSizeXs", 10, "small print, bar text", "GameFontNormalSmall; the bars")
def("FontSizeSm", 11, "compact body text", "Toaster's toast body")
def("FontSizeBase", 12, "body text and labels", "GameFontNormal")
def("FontSizeMd", 13, "a little larger", "Tally")
def("FontSizeLg", 14, "a toast's title", "Toaster")
def("FontSizeXl", 16, "a window's title", "GameFontNormalLarge")
def("FontSize2xl", 18, "a large heading", "the game's Large2")
def("FontSize3xl", 20, "a display line", "GameFontNormalHuge")
def("FontSize4xl", 24, "a big number", "the game's Huge2")
def("FontSize5xl", 32, "the largest", "")

begin("Outlines, leading and text shadows",
    "How text is drawn. WoW has no letter spacing (tracking), so there are no tracking tokens.")
def("OutlineNone", "", "no outline", "")
def("OutlineThin", "OUTLINE", "a thin outline", "Atelier's presets")
def("OutlineThick", "THICKOUTLINE", "a thick outline: text on bars", "Garrison, Tally")
def("OutlineMono", "MONOCHROME", "no anti-aliasing: crisp pixel text", "Atelier's editor")
def("OutlineMonoThin", "MONOCHROME, OUTLINE", "crisp, with a thin outline", "Atelier's editor")
def("LeadingNone", 0, "lines touching (SetSpacing)", "")
def("LeadingTight", 1, "a little space between lines", "")
def("LeadingNormal", 2, "body text", "Toaster")
def("LeadingRelaxed", 3, "more air", "Atelier's picker")
def("LeadingLoose", 4, "the most", "")
def("ShadowTextNone", { x = 0, y = 0, color = "Black", alpha = 0 }, "no shadow", "")
def("ShadowTextSm", { x = 1, y = -1, color = "Black", alpha = 1 }, "the usual drop shadow under text", "the bars, the game's fonts")
def("ShadowTextMd", { x = 2, y = -2, color = "Black", alpha = 0.9 }, "a deeper one, for large text", "")

local function style(fontName, size, outline, color, leading, justifyH)
    return { font = fontName, size = size, outline = outline or "OutlineNone", color = color, shadow = "ShadowTextSm",
        leading = leading or "LeadingNone", justifyH = justifyH or "LEFT" }
end

begin("Text styles",
    "Font, size, outline, colour, shadow, leading and alignment together, for UI.Font(fontString, \"Body\"). Each takes " ..
    "the place of one of the game's font objects or a hand-set font.")
def("TypeTitle", style("FontTitle", "FontSizeXl", nil, "TextNormal"), "a window's or page's title", "GameFontNormalLarge")
def("TypeSubtitle", style("FontBody", "FontSizeXs", nil, "TextMuted"), "the line under a title", "GameFontHighlightSmall, muted")
def("TypeHeading", style("FontHeading", "FontSizeBase", nil, "TextNormal"), "a section's heading", "GameFontNormal")
def("TypeLabel", style("FontBody", "FontSizeBase", nil, "TextHighlight"), "a control's label", "GameFontHighlight")
def("TypeBody", style("FontBody", "FontSizeBase", nil, "TextHighlight", "LeadingNormal"), "running text", "GameFontHighlight")
def("TypeButton", style("FontHeading", "FontSizeBase", nil, "TextNormal", nil, "CENTER"), "a button's label", "UIPanelButtonTemplate")
def("TypeButtonHighlight", style("FontHeading", "FontSizeBase", nil, "TextHighlight", nil, "CENTER"),
    "a button's label under the pointer", "UIPanelButtonTemplate's highlight")
def("TypeButtonDisabled", style("FontHeading", "FontSizeBase", nil, "TextDisabled", nil, "CENTER"),
    "a button's label when it cannot be used", "UIPanelButtonTemplate's disabled")
def("TypeHint", style("FontBody", "FontSizeXs", nil, "TextMuted"), "a hint, help text", "GameFontDisableSmall")
def("TypeNumber", style("FontNumber", "FontSizeBase", nil, "TextHighlight", nil, "RIGHT"), "numbers in a column", "NumberFontNormal")
def("TypeCode", style("FontCode", "FontSizeSm", nil, "TextHighlight"), "code, paths, names to type", "")
def("TypeBarLabel", style("FontBar", "FontSizeXs", "OutlineThick", "TextHighlight"), "a bar's name", "Garrison, Tally")
def("TypeBarValue", style("FontBar", "FontSizeXs", "OutlineThick", "TextHighlight", nil, "RIGHT"), "a bar's value or time", "Garrison, Tally")
def("TypeCaption", style("FontBody", "FontSizeXs", nil, "TextHighlight", nil, "CENTER"), "small words on a handle or a strip", "GameFontHighlightSmall")
def("TypeBadge", style("FontBar", "FontSizeXs", "OutlineThin", "TextHighlight"), "a count on an icon", "Atelier, Toaster's badge")
def("TypeToastTitle", style("FontTitle", "FontSizeLg", nil, "TextNormal"), "a toast's title", "Toaster")
def("TypeToastBody", style("FontBody", "FontSizeBase", nil, "TextHighlight", "LeadingRelaxed"), "a toast's description", "Toaster")

--------------------------------------------------------------------------------
-- Space and size
--------------------------------------------------------------------------------

begin("Spacing",
    "Tailwind's scale: a step is 4 UI units, so Space4 is 16. Half steps are written Half (Space1Half is 6), which keeps " ..
    "every name PascalCase and next to its whole step.")
def("Space0", 0, "none", "")
def("SpacePx", 1, "one unit: a hairline's offset", "")
def("SpaceHalf", 2, "half a step", "the space between checkboxes")
def("Space1", 4, "one step", "title to subtitle")
def("Space1Half", 6, "a step and a half", "heading to control; the flyout's inset")
def("Space2", 8, "two steps", "Atelier's GAP; the flyout's padding")
def("Space2Half", 10, "two and a half", "Atelier's INSET; a toast's padding")
def("Space3", 12, "three steps", "")
def("Space3Half", 14, "three and a half", "the windows' scroll inset")
def("Space4", 16, "four steps", "a page's margin; Atelier's GROUP")
def("Space5", 20, "five steps", "")
def("Space6", 24, "six steps", "")
def("Space8", 32, "eight steps", "")
def("Space10", 40, "ten steps", "")
def("Space12", 48, "twelve steps", "")
def("Space16", 64, "sixteen steps", "")

begin("Gaps, padding and margins", "The spacing scale by purpose, and the rhythm of a settings page.")
def("GapXs", 2, "between things that belong together: a stack of checkboxes", "")
def("GapSm", 4, "between a label and its control", "")
def("Gap", 8, "between controls", "Atelier's GAP")
def("GapLg", 16, "between groups", "Atelier's GROUP")
def("PaddingXs", 6, "inside a tight box", "the flyout's inset")
def("PaddingSm", 8, "inside a small box", "the flyout's padding")
def("Padding", 10, "inside a box", "Atelier's INSET, a toast")
def("PaddingLg", 16, "inside a page or a window", "the settings pages")
def("MarginPage", 16, "a page's margin", "the settings pages' PAD")
def("MarginSection", 16, "between a page's sections", "Atelier's GROUP")
def("Inset", 10, "a boxed area's inner padding", "Atelier's INSET")
def("InsetEdge", 3, "a backdrop's inset from its edge", "the windows' backdrop")
def("RhythmTitleSubtitle", 4, "a page's title to its subtitle", "the settings pages")
def("RhythmHeadingControl", 6, "a heading to its first control", "the settings pages")
def("RhythmCheckbox", 2, "one checkbox to the next", "the settings pages")
def("RhythmLabelSlider", 4, "a slider's label to the slider", "the settings pages")

begin("Sizes", "Heights and widths of the controls, rows, bars, icons and windows the addons draw.")
def("ControlHeightSm", 20, "a compact control", "Toaster's lock button, Atelier's search box")
def("ControlHeight", 22, "a button, an input", "Atelier's CONTROL, the settings pages")
def("ControlHeightLg", 28, "a large control", "")
def("ButtonMinWidth", 80, "the narrowest a button should be", "new")
def("CheckboxSize", 24, "a checkbox", "the settings pages")
def("SliderHeight", 20, "a slider", "MinimalSliderWithSteppersTemplate")
def("SliderHolderHeight", 26, "a slider with its steppers", "the settings pages")
def("CloseButtonSize", 22, "a window's close button", "Almanac, Swatch")
def("RowHeightSm", 20, "a compact row", "Almanac")
def("RowHeight", 22, "a row", "Swatch's gallery")
def("RowHeightLg", 28, "a roomy row", "Atelier's editor; Halo's and Toaster's 30")
def("RowHeightXl", 34, "a row with an icon", "Brassware's flyout")
def("RowHeight2xl", 48, "a row with a preview", "Atelier's preset list; its 46")
def("BarHeightSm", 12, "a bar's header, a thin bar", "Garrison")
def("BarHeight", 14, "a small bar", "Garrison")
def("BarHeightLg", 18, "a bar", "Garrison")
def("BarGap", 3, "between stacked bars", "Garrison")
def("IconSizeXs", 14, "an icon in a bar or a line of text", "Garrison")
def("IconSizeSm", 20, "a small icon", "the minimap buttons")
def("IconSize", 26, "an icon", "Brassware's button")
def("IconSizeLg", 28, "an icon in a row", "")
def("IconSizeXl", 34, "a large icon", "Toaster's toasts")
def("IconCropMin", 0.07, "where a game icon's crop starts (its border is cut off)", "Toaster")
def("IconCropMax", 0.93, "where it ends", "Toaster")
def("MinimapButtonSize", 31, "an addon's minimap button", "the ten minimap buttons")
def("MinimapBackgroundSize", 24, "the dark disc behind its icon", "the minimap buttons")
def("MinimapIconSize", 20, "its icon", "the minimap buttons")
def("MinimapBorderSize", 50, "its ring", "the minimap buttons")
def("MinimapRimOffset", 5, "how far outside the minimap's edge it sits", "the minimap buttons")
def("MinimapSquareInset", 10, "the inset on a square minimap", "Swatch's SQUARE_INSET")
def("MinimapHubSize", 40, "Brassware's own, larger button", "Brassware")
def("MinimapHubIconSize", 26, "its icon", "Brassware")
def("WindowWidthSm", 460, "a small window's width", "Almanac")
def("WindowHeightSm", 480, "a small window's height", "Almanac")
def("WindowWidth", 480, "a window's width", "Swatch's gallery")
def("WindowHeight", 520, "a window's height", "Swatch's gallery")
def("ToastWidth", 330, "a toast's width", "Toaster")

--------------------------------------------------------------------------------
-- Edges, textures, backdrops, shadows
--------------------------------------------------------------------------------

local function edge(name, size, inset, file, fileSize)
    return { kind = "border", name = name, size = size, inset = inset, file = file, fileSize = fileSize }
end

begin("Edges and radius",
    "WoW has no border radius: the roundness of a box is whatever its edge texture draws. So the radius tokens name " ..
    "edges, and RadiusFull names the round mask. An edge is Swatch's when Swatch registered it, else a Blizzard one at " ..
    "its own size.")
def("EdgeHairline", edge(nil, 1, 0, WHITE8X8, 1), "a one-unit line", "Atelier's boxes")
def("EdgeThin", edge("Swatch Thin", 8, 2, TOOLTIP_BORDER, 10), "a fine metal line", "Swatch")
def("EdgeBevel", edge("Swatch Bevel", 8, 2, TOOLTIP_BORDER, 10), "a bevelled edge: bars", "Swatch; Garrison's and Tally's bars")
def("EdgeTooltip", edge(nil, 14, 3, TOOLTIP_BORDER, 14), "the tooltip's rounded edge: windows", "Almanac, Brassware, Swatch")
def("EdgeDialog", edge(nil, 16, 4, DIALOG_BORDER, 16), "the dialog's heavy edge", "Toaster's toasts")
def("EdgeThick", edge("Swatch Thick", 16, 4, DIALOG_BORDER, 16), "a thick metal frame", "Swatch")
def("EdgeFrame", edge("Swatch Frames", 16, 4, TOOLTIP_BORDER, 14), "a fine metal frame", "Swatch")
def("EdgeTooltipSm", edge(nil, 10, 0, TOOLTIP_BORDER, 10), "the tooltip's edge, small: a drag handle", "Garrison")
def("RadiusNone", "EdgeHairline", "square corners", "")
def("RadiusSm", "EdgeBevel", "slightly rounded", "")
def("RadiusMd", "EdgeTooltip", "rounded", "")
def("RadiusLg", "EdgeDialog", "heavily rounded", "")
def("RadiusFull", "MaskCircle", "a circle (a mask, not an edge)", "the minimap buttons")
def("RingWidth", 1, "a focus ring's width", "")
def("RingWidthStrong", 2, "a stronger one", "")
def("RingOffset", 1, "its gap from the thing", "")

local function texture(kind, name, file) return { kind = kind, name = name, file = file } end

begin("Textures",
    "Fills, grounds, sparks and masks. A token names Swatch's media and a Blizzard file for when Swatch could not " ..
    "register it (a file the client does not know yet: new files need a restart).")
def("TextureWhite", texture("texture", nil, WHITE8X8), "plain white, tinted to any colour", "the game")
def("TextureBar", texture("statusbar", "Swatch Satin", STATUSBAR), "a bar's fill", "Swatch; Garrison, Tally")
def("TextureBarFlat", texture("statusbar", "Swatch Flat Bright", WHITE8X8), "a flat fill: exactly the bar's colour", "Swatch")
def("TextureBarStriped", texture("statusbar", "Swatch Striped", STATUSBAR), "a fill with fine diagonal lines", "Swatch")
def("TextureBarBrushed", texture("statusbar", "Swatch Brushed", STATUSBAR), "a brushed-metal fill", "Swatch")
def("TextureBarGlass", texture("statusbar", "Swatch Glass", STATUSBAR), "a glassy fill", "Swatch")
def("TextureBarMatte", texture("statusbar", "Swatch Matte", STATUSBAR), "a nearly flat fill with rounded ends", "Swatch")
def("TextureTrough", texture("background", "Swatch Inset", TOOLTIP_BACKGROUND), "the ground behind a bar's fill", "Swatch")
def("TextureSheen", texture("swatchsheen", "Swatch Sheen", nil), "light and shade over a fill (none without Swatch)", "Swatch")
def("TextureSpark", texture("swatchglint", "Swatch Glint", SPARK), "the glow at a fill's leading edge", "Swatch")
def("TextureGlow", texture("swatchglint", "Swatch Edge Glow", SPARK), "a soft round glow", "Swatch")
def("TextureEdgeLine", texture("swatchglint", "Swatch Edge Line", SPARK), "a thin bright line", "Swatch")
def("TextureTooltipBackground", texture("texture", nil, TOOLTIP_BACKGROUND), "the tooltip's ground", "the game")
def("TextureDialogBackground", texture("texture", nil, "Interface\\DialogFrame\\UI-DialogBox-Background"),
    "the dialog's ground", "the game; Toaster")
def("TextureShadowEdge", texture("texture", nil, OURS .. "Swatch-ShadowEdge.tga"), "a soft shadow's side", "Swatch (UI.Shadow)")
def("TextureShadowCorner", texture("texture", nil, OURS .. "Swatch-ShadowCorner.tga"), "a soft shadow's corner", "Swatch (UI.Shadow)")
def("MaskCircle", texture("texture", nil, "Interface\\CharacterFrame\\TempPortraitAlphaMask"), "a round mask", "the minimap buttons")
def("TexturePoi", texture("texture", nil, "Interface/Minimap/POIIcons"), "the map's icon sheet", "Garrison")
def("AtlasCheck", "common-icon-checkmark", "a check mark (an atlas)", "Toaster")
def("AtlasCross", "common-icon-redx", "a red cross (an atlas)", "Toaster")
def("BlendNormal", "BLEND", "the usual blend", "")
def("BlendAdd", "ADD", "adds light: sparks, glows", "the bars, Swatch's gallery")
def("BlendMod", "MOD", "darkens by multiplying", "")
def("BlendOff", "DISABLE", "no blending", "")

local function backdrop(bg, edgeName, fill, line, tile)
    return { bg = bg, edge = edgeName, fill = fill, line = line, tile = tile }
end

begin("Backdrops", "A ground, an edge and their colours together, for UI.Backdrop(frame, \"Panel\").")
def("BackdropPanel", backdrop("TextureWhite", "EdgeTooltip", "Background", "BorderBrass"), "a window", "Almanac, Brassware, Swatch")
def("BackdropCard", backdrop("TextureWhite", "EdgeHairline", "Card", "Border"), "a card inside a window", "Toaster's settings")
def("BackdropPopover", backdrop("TextureWhite", "EdgeTooltip", "Popover", "BorderStrong"), "a floating surface", "Atelier's picker")
def("BackdropInset", backdrop("TextureWhite", "EdgeHairline", "Well", "Border"), "a sunken box", "Atelier, Toaster's tabs")
def("BackdropBar", backdrop("TextureTrough", "EdgeBevel", "Popover", "BorderSteel"), "behind a bar", "Garrison, Tally")
def("BackdropHandle", backdrop("TextureTooltipBackground", "EdgeTooltipSm", "BarHandle", "White"), "a drag handle", "Garrison")
def("BackdropHairline", backdrop(nil, "EdgeHairline", nil, "BorderSubtle"), "only a hairline around", "Atelier")
def("BackdropDialog", backdrop("TextureDialogBackground", "EdgeDialog", "White", "BorderStrong", 32), "a dialog", "the game")
def("BackdropToast", backdrop("TextureDialogBackground", "EdgeDialog", "Black", "BorderStrong", 32), "a toast", "Toaster")

begin("Shadows",
    "Box shadows, which WoW does not have: UI.Shadow draws one as four soft sides and four soft corners around a frame " ..
    "(Swatch's own two textures), on the frame itself, so it shows, hides and fades with it.")
def("ShadowNone", { size = 0, alpha = 0, x = 0, y = 0 }, "no shadow", "")
def("ShadowSm", { size = 4, alpha = 0.35, x = 0, y = 0 }, "a light lift", "")
def("ShadowMd", { size = 8, alpha = 0.45, x = 0, y = -1 }, "a panel's shadow", "")
def("ShadowLg", { size = 16, alpha = 0.55, x = 0, y = -2 }, "a floating window's shadow", "")

--------------------------------------------------------------------------------
-- Depth, opacity, motion
--------------------------------------------------------------------------------

begin("Depth", "Frame strata, frame levels and draw layers, lowest first.")
def("StrataBase", "MEDIUM", "bars, minimap buttons", "Garrison, Tally, the minimap buttons")
def("StrataRaised", "HIGH", "above the game's frames", "")
def("StrataOverlay", "DIALOG", "windows", "Almanac, Brassware's flyout, Swatch")
def("StrataPopover", "FULLSCREEN_DIALOG", "toasts", "Toaster")
def("StrataTop", "TOOLTIP", "pickers over everything", "Atelier")
def("LevelBase", 1, "a frame's own level", "")
def("LevelRaised", 10, "above its neighbours", "Tally's bar over the game's")
def("LevelOverlay", 100, "above a whole frame", "Halo")
def("LevelPopover", 500, "a drag handle, a popover", "Toaster")
def("LevelTop", 9000, "over everything in its stratum", "Atelier's picker")
def("LevelStep", 4, "between stacked things", "Toaster's stack")
def("LayerBackground", "BACKGROUND", "the lowest draw layer", "")
def("LayerBorder", "BORDER", "edges", "")
def("LayerArtwork", "ARTWORK", "the usual layer", "")
def("LayerOverlay", "OVERLAY", "text and things over art", "")
def("LayerHighlight", "HIGHLIGHT", "shown while pointed at", "")
def("SublayerBack", -8, "the back of a layer", "")
def("SublayerMid", 0, "the middle", "")
def("SublayerFront", 7, "the front", "")

begin("Opacity", "A scale, and the values for what they mean.")
def("Opacity0", 0, "invisible", "")
def("Opacity5", 0.05, "", "")
def("Opacity10", 0.10, "", "")
def("Opacity20", 0.20, "", "")
def("Opacity30", 0.30, "", "")
def("Opacity40", 0.40, "", "")
def("Opacity50", 0.50, "", "")
def("Opacity60", 0.60, "", "")
def("Opacity70", 0.70, "", "")
def("Opacity80", 0.80, "", "")
def("Opacity90", 0.90, "", "")
def("Opacity100", 1, "opaque", "")
def("OpacityDisabled", 0.5, "a control that cannot be used", "one value for the 0.45, 0.5 and 0.55 the addons used")
def("OpacityHover", 0.12, "a hover overlay", "")
def("OpacityGhost", 0.3, "a faint ghost of a thing", "")
def("OpacityScrim", 0.6, "a scrim", "")
def("OpacitySubdued", 0.7, "something quieter than it is", "Toaster's settings")
def("OpacityStack1", 1, "the first of a stack", "Toaster")
def("OpacityStack2", 0.6, "the second", "Toaster")
def("OpacityStack3", 0.3, "the third", "Toaster")

begin("Motion",
    "Durations in seconds, the shared smoothing rate (UI.Approach), and how often things are checked. UI.Ease names the " ..
    "curves.")
def("DurationInstant", 0, "no animation", "")
def("DurationFast", 0.15, "a quick fade", "Tether")
def("DurationNormal", 0.25, "a snap into place", "Halo")
def("DurationSlow", 0.45, "a flash", "Halo")
def("DurationSlower", 1.6, "a slow ripple", "Halo")
def("SmoothRate", 14, "how fast UI.Approach closes in: 1 - e^(-14 dt) a frame", "Toaster, Halo")
def("PulseRate", 1.1, "pulses a second", "Halo")
def("SlideDistance", 20, "how far a thing slides in", "Toaster")
def("ScaleStep", 0.05, "one step of a scale slider", "Toaster")
def("LifetimeToast", 5, "how long a toast stays", "Toaster")
def("DelayClose", 0.8, "how long before a menu left by the pointer closes", "Brassware's flyout")
def("PollFast", 0.05, "a check twenty times a second", "")
def("PollNormal", 0.25, "four times a second", "Garrison's redraws")
def("PollSlow", 1, "once a second", "Garrison's reads")

--------------------------------------------------------------------------------
-- Components: what the Views (ViewBars.lua, ViewPage.lua, ViewMinimap.lua) draw with. A View holds no value of its own,
-- so every size, colour, offset and file it uses is one of these, or one of the general tokens above.
--------------------------------------------------------------------------------

begin("Bars",
    "A stack of small status bars (Views.BarStack): framed rows with a fill, and rows of words. The values are Garrison's " ..
    "own, so its bars look as they did before the Views. Heights are BarHeightSm (a header), BarHeight (a line, a note) " ..
    "and BarHeightLg (a bar), BarGap apart.")
def("BarGround", rgb(0.04, 0.04, 0.06, 0.92), "a framed row's backing", "Garrison")
def("BarLabel", rgb(0.94, 0.94, 0.97), "a bar's name", "Garrison")
def("BarValue", UI.White, "a bar's time or count (alias of White)", "Garrison")
def("BarValueBound", rgb(0.77, 0.78, 0.83), "a time that is only an upper limit: a shade off white", "Garrison")
def("BarWords", UI.TextPale, "a line of words and a note (alias of TextPale)", "Garrison")
def("BarHeaderCount", rgb(0.56, 0.58, 0.65), "the count beside a group's header", "Garrison")
def("BarHeaderTint", 0.45, "how far a header's side colour is mixed toward white, to read on the dark", "Garrison")
def("BarHandle", rgb(0.2, 0.2, 0.3, 0.85), "the drag handle's ground", "Garrison")
def("BarFillFull", 1, "a fill's alpha: a timer, a score", "Garrison")
def("BarFillStrong", 0.75, "a capture the enemy is making", "Garrison")
def("BarFillSoft", 0.45, "a capture our side is making", "Garrison")
def("BarFillIndeterminate", 0.15, "a full, dim fill for a time not known", "Garrison")
def("BarSparkMin", 0.002, "below this fraction the spark hides", "Garrison")
def("BarSparkMax", 0.998, "above this one too", "Garrison")
def("BarSparkWidth", 5, "the spark's width, Swatch's glint", "Garrison")
def("BarSparkHeight", 18, "its height", "Garrison")
def("BarSparkWidthPlain", 12, "the spark's width, the game's own", "Garrison")
def("BarSparkHeightPlain", 22, "its height", "Garrison")
def("BarInsetLeft", 1, "the fill and face inside the row's edge: left", "Garrison")
def("BarInsetRight", 2, "right", "Garrison")
def("BarInsetTop", 1, "top", "Garrison")
def("BarInsetBottom", 2, "bottom", "Garrison")
def("BarGlossInsetLeft", 2, "the game's plain gloss line: from the left", "Garrison")
def("BarGlossInsetRight", 3, "from the right", "Garrison")
def("BarGlossInsetTop", 2, "from the top", "Garrison")
def("BarGlossHeight", 1, "its height", "Garrison")
def("BarIconInset", 5, "a map icon from the row's left", "Garrison")
def("BarTextInset", 6, "a name and a value from the row's sides, and from each other", "Garrison")
def("BarTextInsetIcon", 23, "a name from the left when an icon is there", "Garrison")
def("BarWordsInset", 2, "the words of a row of words from its sides", "Garrison")
def("BarLevelRow", 1, "a row above the stack, in frame levels", "Garrison")
def("BarLevelFill", 1, "a fill above its row", "Garrison")
def("BarLevelOverlay", 3, "the edge, gloss, spark, icon and words above the row", "Garrison")
def("BarSublayerFace", 1, "the face in the row's BACKGROUND layer", "Garrison")
def("BarSublayerGloss", 1, "the gloss in the overlay's BACKGROUND layer", "Garrison")
def("BarSublayerSpark", 2, "the spark in the ARTWORK layer", "Garrison")
def("BarSublayerIcon", 3, "the icon above it", "Garrison")
def("BarStackWidth", 240, "a stack's width before a size is chosen", "Garrison")
def("BarStackScale", 1, "its scale", "Garrison")
def("BarStackPoint", "TOP", "where it sits on the screen: the point, of the stack and the screen alike", "Garrison")
def("BarStackX", 0, "its offset from there, across", "Garrison")
def("BarStackY", -190, "and down", "Garrison")
def("BarStackHandleHeight", 14, "the drag handle the rows hang from", "Garrison")

begin("Settings pages",
    "A settings page in the game's Settings panel (Views.SettingsPage). The rhythm is the Gaps section's; the controls " ..
    "are the game's own templates, named here, with their words set in the Type styles. A slider preset is " ..
    "{ min, max, step, format, factor }: the label shows format of the value times factor, rounded.")
def("SliderScale", { min = 0.5, max = 2, step = 0.05, format = "%d%%", factor = 100 }, "a size, as a percentage", "Garrison")
def("SliderStackWidth", { min = 160, max = 400, step = 10, format = "%d px", factor = 1 }, "a stack's width in pixels",
    "Garrison")
def("SliderWidth", 260, "a slider's width", "the settings pages")
def("ButtonWidthLg", 160, "a wide button", "the settings pages")
def("TemplateCheck", "UICheckButtonTemplate", "a checkbox", "the game")
def("TemplateButton", "UIPanelButtonTemplate", "a button", "the game")
def("TemplateSlider", "MinimalSliderWithSteppersTemplate", "the slider the Settings panel uses", "the game")
def("TemplateSliderPlain", "OptionsSliderTemplate", "the older slider, where the client lacks that one", "the game")
def("TemplateBackdrop", "BackdropTemplate", "a frame that can have a backdrop", "the game")

begin("Minimap buttons",
    "An addon's button on the minimap's rim (Views.MinimapButton), or in Brassware's flyout when Brassware takes it. " ..
    "Each member of the set has its own place on the rim, so they do not sit on each other.")
def("MinimapLevel", 8, "the button's frame level", "the minimap buttons")
def("MinimapPressDip", 1, "how far the icon dips while pressed, right and down", "the game's own minimap buttons")
def("MinimapIconPath", "Interface\\AddOns\\%s\\Media\\%s", "an addon's icon: its folder, then its name", "the set's icons")
def("TextureMinimapHighlight", texture("texture", nil, "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"),
    "the glow while pointed at", "the game")
def("TextureMinimapBackground", texture("texture", nil, "Interface\\Minimap\\UI-Minimap-Background"),
    "the dark disc behind the icon", "the game")
def("TextureMinimapBorder", texture("texture", nil, "Interface\\Minimap\\MiniMap-TrackingBorder"), "the ring", "the game")
def("MaskWrap", "CLAMPTOBLACKADDITIVE", "how the round mask wraps", "the minimap buttons")
def("MinimapAngleGarrison", 20, "Garrison's place: degrees, counter-clockwise from the right", "Garrison")
def("MinimapAngleAlmanac", 110, "Almanac's", "Almanac")
def("MinimapAngleSwatch", 155, "Swatch's", "Swatch")
def("MinimapAngleToaster", 200, "Toaster's", "Toaster")
def("MinimapAngleBrassware", 225, "Brassware's own", "Brassware")
def("MinimapAngleAtelier", 245, "Atelier's", "Atelier")
def("MinimapAngleTally", 290, "Tally's", "Tally")
def("MinimapAngleAutomaton", 320, "Automaton's", "Automaton")
def("MinimapAngleHalo", 340, "Halo's", "Halo")
def("MinimapAngleTether", 350, "Tether's", "Tether")

begin("Glyphs, anchors and ratios", "Signs a View writes, where its tooltips open, and the ratios it measures with.")
def("AnchorTooltip", "ANCHOR_RIGHT", "where a control's tooltip opens", "the settings pages")
def("AnchorTooltipMinimap", "ANCHOR_LEFT", "where a minimap button's tooltip opens (toward the screen)", "the minimap buttons")
def("GlyphAtMost", "\226\137\164", "\"at most\" before an upper limit (only Swatch's fonts are sure to have it)", "Garrison")
def("GlyphAtMostPlain", "<", "the same in the game's own font", "Garrison")
def("RatioHalf", 0.5, "a half: a radius from a width", "")

--------------------------------------------------------------------------------
-- Scales: each in its rising order (tools/test_ui.lua checks they rise)
--------------------------------------------------------------------------------

ns.uiScales = {
    Space = { "Space0", "SpacePx", "SpaceHalf", "Space1", "Space1Half", "Space2", "Space2Half", "Space3", "Space3Half",
        "Space4", "Space5", "Space6", "Space8", "Space10", "Space12", "Space16" },
    FontSize = { "FontSize2xs", "FontSizeXs", "FontSizeSm", "FontSizeBase", "FontSizeMd", "FontSizeLg", "FontSizeXl",
        "FontSize2xl", "FontSize3xl", "FontSize4xl", "FontSize5xl" },
    Leading = { "LeadingNone", "LeadingTight", "LeadingNormal", "LeadingRelaxed", "LeadingLoose" },
    Gap = { "GapXs", "GapSm", "Gap", "GapLg" },
    Padding = { "PaddingXs", "PaddingSm", "Padding", "PaddingLg" },
    ControlHeight = { "ControlHeightSm", "ControlHeight", "ControlHeightLg" },
    RowHeight = { "RowHeightSm", "RowHeight", "RowHeightLg", "RowHeightXl", "RowHeight2xl" },
    BarHeight = { "BarHeightSm", "BarHeight", "BarHeightLg" },
    IconSize = { "IconSizeXs", "IconSizeSm", "IconSize", "IconSizeLg", "IconSizeXl" },
    Level = { "LevelBase", "LevelRaised", "LevelOverlay", "LevelPopover", "LevelTop" },
    Sublayer = { "SublayerBack", "SublayerMid", "SublayerFront" },
    Opacity = { "Opacity0", "Opacity5", "Opacity10", "Opacity20", "Opacity30", "Opacity40", "Opacity50", "Opacity60",
        "Opacity70", "Opacity80", "Opacity90", "Opacity100" },
    Duration = { "DurationInstant", "DurationFast", "DurationNormal", "DurationSlow", "DurationSlower" },
    Poll = { "PollFast", "PollNormal", "PollSlow" },
}

return UI
