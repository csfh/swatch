-- Prints UI.md, the reference of Swatch.UI's design tokens, from the tokens themselves (src/UI.lua: each token's value,
-- use and source) and the helpers (src/UIKit.lua). The prose around the tables is written here. tools/test_ui.lua
-- checks UI.md is what this prints, so the reference cannot drift from the code.
--   lua5.1 tools/make_ui_md.lua        (from anywhere; writes UI.md beside src/)

local returnOnly = ... == true -- (tools/test_ui.lua calls it with true to get the text)
local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
if returnOnly then here = debug and debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or here end
local src = here .. "/../src/"

local env = { string = string, math = math, setmetatable = setmetatable, rawget = rawget, type = type, pairs = pairs,
    ipairs = ipairs, tostring = tostring, tonumber = tonumber, error = error, pcall = pcall, unpack = unpack }
env._G = env
local ns = { registered = {} }
-- the tokens, their helpers and the Views, in the toc's order (UI.lua, UIKit.lua, View*.lua)
local files = {}
for line in io.lines(src .. "Swatch.toc") do
    local file = line:match("^([%w_]+%.lua)%s*$")
    if file and (file == "UI.lua" or file == "UIKit.lua" or file:find("^View")) then files[#files + 1] = file end
end
for _, file in ipairs(files) do
    local chunk = assert(loadfile(src .. file))
    setfenv(chunk, env)
    chunk("Swatch", ns)
end
local UI = ns.uiStore -- (the tokens themselves; Swatch.UI is their read-only front)

local function num(v)
    local s = ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "")
    return s
end

local seen = {} -- a token table -> the first name it was documented under (a later name for it is an alias)

local function describe(name, v)
    if type(v) == "number" then return num(v) end
    if type(v) == "string" then
        if type(rawget(UI, v)) == "table" then return "`" .. v .. "`" end -- (a token naming another: the Radius ones)
        return '"' .. v .. '"'
    end
    if type(v) ~= "table" then return tostring(v) end
    if seen[v] and seen[v] ~= name then return "= `" .. seen[v] .. "`" end
    if v.hex then
        local rgb = num(v[1]) .. ", " .. num(v[2]) .. ", " .. num(v[3])
        if v[4] < 1 then rgb = rgb .. " @ " .. num(v[4]) end
        return rgb .. " (#" .. v.hex:sub(3) .. ")"
    end
    if v.kind == "font" then return v.name and ('"' .. v.name .. '"') or "the game's font" end
    if v.kind == "border" then
        local own = v.file:match("[^\\]+$") .. " @ " .. v.fileSize
        if v.name then return '"' .. v.name .. '" @ ' .. v.size .. ", else " .. own end
        return own
    end
    if v.kind then
        local own = v.file and v.file:match("[^\\/]+$") or "none"
        if v.name then return '"' .. v.name .. '", else ' .. own end
        return own
    end
    if v.font then
        local parts = { "`" .. v.font .. "`", "`" .. v.size .. "`", "`" .. v.color .. "`" }
        if v.outline ~= "OutlineNone" then parts[#parts + 1] = "`" .. v.outline .. "`" end
        if v.leading ~= "LeadingNone" then parts[#parts + 1] = "`" .. v.leading .. "`" end
        if v.justifyH then parts[#parts + 1] = v.justifyH end
        return table.concat(parts, " · ")
    end
    if v.edge then
        local parts = {}
        for _, field in ipairs({ "bg", "edge", "fill", "line" }) do
            if v[field] then parts[#parts + 1] = "`" .. v[field] .. "`" end
        end
        if v.tile then parts[#parts + 1] = "tiled " .. v.tile end
        return table.concat(parts, " · ")
    end
    if v.size and v.alpha then
        return ("%s, alpha %s, offset %s, %s"):format(num(v.size), num(v.alpha), num(v.x), num(v.y))
    end
    if v.x and v.color then return ("%s, %s, `%s` @ %s"):format(num(v.x), num(v.y), v.color, num(v.alpha)) end
    if v.min and v.step then
        return ("%s to %s, step %s, \"%s\" of %s times it"):format(num(v.min), num(v.max), num(v.step), v.format,
            num(v.factor or 1))
    end
    return "a table"
end

local out = {}
local function line(text) out[#out + 1] = text or "" end

line("# Swatch.UI: design tokens")
line()
line("<!-- Printed by tools/make_ui_md.lua from src/UI.lua and src/UIKit.lua: edit those (each token's value, use and")
line("source sit beside it there), then run `lua5.1 tools/make_ui_md.lua`. tools/test_ui.lua fails if this is out of date. -->")
line()
line("One vocabulary for how every Brassware addon looks, in the manner of shadcn's theme: colours named for what they")
line("do (`Background`, `Primary`, `Muted`, `Border`, `Ring` ...), then the game's own domains (factions, item qualities,")
line("power), then scales (`FontSize*`, `Space*`, `Opacity*`, `Duration*` ...), and composites that put tokens together")
line("(`Type*` text styles, `Backdrop*`, `Shadow*`). The values gather what the addons used to write by hand: twelve greys")
line("for muted text became `TextMuted`, nine dark panels became the surfaces below, and so on.")
line()
line("## Using them")
line()
line("An addon that uses the tokens declares Swatch as a dependency, so Swatch, and the fonts and textures it registers,")
line("has loaded before the addon's first line, and a style can be applied at once:")
line()
line("```")
line("## Dependencies: Swatch")
line("```")
line()
line("```lua")
line("local UI = Swatch.UI")
line("title:SetTextColor(UI.RGBA(UI.TextNormal))     -- a colour, as four numbers")
line("UI.Font(label, \"Body\")                         -- a text style: font, size, outline, colour, shadow, leading")
line("UI.Backdrop(window, \"Panel\")                   -- a frame made with BackdropTemplate")
line("UI.Shadow(window, \"Md\")                        -- a soft shadow around it")
line("print(UI.Wrap(\"Garrison:\", \"ChatPrefix\") .. \" ready\")")
line("```")
line()
line("- Names are flat PascalCase. A helper takes a token, its full name (`TypeBody`) or its short name (`Body`).")
line("- `Swatch.UI` is sealed: reading a name that is not there, or writing any, raises an error where it happens. Use")
line("  `UI.Has(name)` to ask whether a token exists.")
line("- Tokens are shared and read-only: a colour reads as `c[1]` and `c.hex`, but `unpack`, `#` and `pairs` see nothing")
line("  in a token, so read a colour with `UI.RGBA(c)` and list the tokens with `UI.Names()`. The helpers hand out")
line("  numbers or fresh tables, never a token.")
line("- An addon that does not use the tokens needs nothing from Swatch.")
line()
line("## What WoW cannot do")
line()
line("- **No border radius.** A box's roundness is whatever its edge texture draws, so the `Radius*` tokens name edges")
line("  (`RadiusMd` is the tooltip's rounded edge), and `RadiusFull` names the round mask.")
line("- **No font weight.** The weight is the font file, so it is part of the family: `FontSans`, `FontSansSemiBold`,")
line("  `FontSansBold`.")
line("- **No letter spacing (tracking).** There are no tracking tokens.")
line("- **No box shadow.** `UI.Shadow` draws one from two soft textures of Swatch's own. Text shadows are the game's.")
line("- **Fonts depend on the client's language.** Swatch registers a font only for the clients whose script it covers:")
line("  Cinzel, Barlow Condensed and Rajdhani are Latin only, and none of the fonts cover Korean or Chinese. Where a font is")
line("  missing, the helpers use the game's own (`STANDARD_TEXT_FONT`).")
line("- **New files need a restart.** A texture or font the client has not seen since it started is not registered, and")
line("  its token falls back to a Blizzard file until the next restart.")
line()
line("## Contents")
line()
for _, section in ipairs(ns.uiDocs) do
    local anchor = section.title:lower():gsub("[^%w ]", ""):gsub(" ", "-")
    line(("- [%s](#%s)"):format(section.title, anchor))
end
line("- [Helpers](#helpers)")
line("- [Views](#views)")
line("- [Atelier](#atelier)")
line("- [Moving an addon onto the tokens](#moving-an-addon-onto-the-tokens)")

for _, section in ipairs(ns.uiDocs) do
    line()
    line("## " .. section.title)
    line()
    line(section.intro)
    line()
    line("| Token | Value | Use | Source |")
    line("|---|---|---|---|")
    for _, entry in ipairs(section.tokens) do
        local v = rawget(UI, entry.name)
        local value = describe(entry.name, v)
        if type(v) == "table" and not seen[v] then seen[v] = entry.name end
        line(("| `%s` | %s | %s | %s |"):format(entry.name, value, entry.use, entry.source))
    end
end

line()
line("## Helpers")
line()
line("| Helper | What it does |")
line("|---|---|")
for _, h in ipairs(ns.uiHelpers) do line(("| `UI.%s` | %s |"):format(h.name, h.about)) end

line()
line("## Views")
line()
line("Swatch.Views are the set's components: an addon hands a View data, words and callbacks, and the View draws, every")
line("value it draws with a token above. An addon that uses them keeps only its models and controllers: it makes no frame")
line("that shows and holds no colour, size, font or file (brassware/scripts/tests/test_mvc.lua checks Garrison for that;")
line("tools/test_views_lint.lua checks the Views use nothing but tokens).")
line()
line("```lua")
line("local Views = Swatch.Views")
line("local stack = Views.BarStack{ owner = \"Garrison\", layout = function() return GarrisonDB.layout end }")
line("stack:Create()                        -- at login")
line("stack:Show({ { key = \"gate\", kind = \"timer\", label = \"Battle begins\", text = \"0:36\", fraction = 0.6 } })")
line("```")
line()
line("- Options are checked: an unknown one, a missing one or one of the wrong type raises where it is written. There are")
line("  no style options; a View takes what a thing is, never how it looks.")
line("- A View is an object of methods, called with a colon. Its frames cannot be reached; what it shows is read through")
line("  its own accessors (`BarStack:Rows()`, `SettingsPage:Items()`).")
line("- Making a View makes no frame: it makes them when asked (`Create`, `Register`, `Show`).")
line("- With an owner, a View offers its parts to Atelier on the owner's behalf, as `@<owner>/<key>`.")
for _, view in ipairs(ns.viewDocs) do
    line()
    line("### Views." .. view.name)
    line()
    line(view.about:sub(1, 1):upper() .. view.about:sub(2) .. ".")
    line()
    line("| Option | Type | Needed | What it is |")
    line("|---|---|---|---|")
    for _, o in ipairs(view.options) do
        line(("| `%s` | %s | %s | %s |"):format(o[1], o[2]:gsub("|", " or "), o[3] and "yes" or "no", o[4]))
    end
    line()
    line("| Method | What it does |")
    line("|---|---|")
    for _, m in ipairs(view.methods) do line(("| `:%s%s` | %s |"):format(m.name, m.args, m.about)) end
end

line()
line("## Atelier")
line()
line("Atelier, the set's restyler, lets a look override what an addon draws; its Reset goes back to the addon's own")
line("values. Once an addon draws with the tokens, the tokens are those values. They map onto Atelier's properties so:")
line()
line("| Atelier kind | Property | From |")
line("|---|---|---|")
line("| FontString | fontFile, fontSize, fontOutline | a `Type*` style's `font`, `size`, `outline` |")
line("| FontString | textColor, shadowColor, shadowOffset, justifyH | its `color`, `shadow`, `justifyH` |")
line("| Frame | edgeFile, edgeSize, borderColor, bgColor | a `Backdrop*`'s `edge`, `line`, `fill` |")
line("| StatusBar | barTexture, barColor | a `TextureBar*`, any colour |")
line("| Texture | file, color, blend | a `Texture*`, any colour, a `Blend*` |")
line()
line("## Moving an addon onto the tokens")
line()
line("1. Add `## Dependencies: Swatch` to its toc, and `local UI = Swatch.UI` where it draws.")
line("2. Replace literal colours with tokens, file by file (`SetTextColor(0.6, 0.6, 0.65)` becomes")
line("   `SetTextColor(UI.RGBA(UI.TextMuted))`; `|cff55ff55` becomes `UI.Wrap(text, \"ChatPrefix\")`).")
line("3. Replace font objects and hand-set fonts with `UI.Font(fontString, \"Label\")`, and backdrop tables with")
line("   `UI.Backdrop(frame, \"Panel\")`.")
line("4. Replace spacing and sizes with `Space*`, `Gap*`, `Padding*`, `RowHeight*`, `ControlHeight*` and the rest.")
line("5. Drop the copies that are no longer needed (a local MEDIA table, a fallback for when Swatch is absent).")
line("6. Run brassware/scripts/run_tests.sh: scripts/tests/test_tokens.lua checks every token it uses exists and that the")
line("   toc declares the dependency.")

local text = table.concat(out, "\n") .. "\n"
if returnOnly then return text end
local handle = assert(io.open(here .. "/../UI.md", "w"))
handle:write(text)
handle:close()
print("wrote UI.md")
