-- The Views' lint: every value a View (src/View*.lua) draws with is a Swatch.UI token. Fails on:
--   - a number other than 0 and 1 (-1 is a minus and a 1), but for an error's level (error(message, 3): a depth in the
--     call stack, not a look). Halves are UI.RatioHalf, rounding is UI.Round, sums of sizes are tokens added.
--   - a string that is a style value: one a token holds (a strata, a layer, a blend, an outline, a template, an art file,
--     an edge file, a slider's format, a tooltip's anchor), markup (|c, |r, |T, |A), a path (Interface\..., Fonts\...), a
--     font object's name (GameFont..., NumberFont..., ChatFont..., SystemFont..., as a string or a global), a template's
--     name, or any string but an anchor point handed to a call that only takes looks (SetFrameStrata, SetTexture, SetFont,
--     SetBlendMode, SetAtlas, SetOwner, CreateTexture ...: SINKS below).
--     Left alone: the anchor points ("TOP" is BarStackPoint's value too), a token's name (the Radius tokens hold names,
--     "EdgeBevel"), and "" (OutlineNone's value, and every `or ""`).
--   - a token read as UI.X that is not there, and a name handed to a helper as a string ("Body") that is no token.
--   - an addon of the set named (a View is everyone's: Garrison or Tally is never written in one), but Atelier and
--     Brassware, which a View offers its parts to and joins.
-- It reads tokens (tools/lex.lua), so comments and the words inside strings are not taken for code.
--   lua5.1 tools/test_views_lint.lua        (from anywhere)

local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local src = here .. "/../src/"
local lex = dofile(here .. "/lex.lua")

local passed, failed = 0, 0
local function check(ok, what) if ok then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end end

-- the tokens, their helpers and the Views, in the toc's order
local env = { string = string, math = math, setmetatable = setmetatable, rawget = rawget, type = type, pairs = pairs,
    ipairs = ipairs, tostring = tostring, tonumber = tonumber, error = error, pcall = pcall, unpack = unpack }
env._G = env
local ns = { registered = {} }
local views = {}
for line in io.lines(src .. "Swatch.toc") do
    local file = line:match("^([%w_]+%.lua)%s*$")
    if file and (file == "UI.lua" or file == "UIKit.lua" or file:find("^View")) then
        local chunk = assert(loadfile(src .. file))
        setfenv(chunk, env)
        chunk("Swatch", ns)
        if file:find("^View") then views[#views + 1] = file end
    end
end
local store = ns.uiStore
check(#views >= 4, "the toc lists the View files (" .. #views .. ")")

local ANCHORS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local ALIGNMENTS = { LEFT = true, RIGHT = true, CENTER = true, MIDDLE = true, TOP = true, BOTTOM = true }
local MEMBERS = { "Almanac", "Automaton", "Garrison", "Halo", "Swatch", "Tally", "Tether", "Toaster" }

-- the style values the tokens hold: a string token's value (not a name of another token, not an anchor, not ""), and the
-- files and formats inside the table tokens
local styleValues = {}
for key, v in pairs(store) do
    if type(v) == "string" then
        if v ~= "" and not ANCHORS[v] and rawget(store, v) == nil then styleValues[v] = key end
    elseif type(v) == "table" then
        for _, field in ipairs({ "file", "format" }) do
            if type(v[field]) == "string" then styleValues[v[field]] = key end
        end
    end
end

-- the calls whose strings are always a look: no literal but an anchor point (or "") may be handed to them
local SINKS = { SetFrameStrata = true, SetDrawLayer = true, SetBlendMode = true, SetAtlas = true, SetNormalAtlas = true,
    SetHighlightAtlas = true, SetPushedAtlas = true, SetTexture = true, SetNormalTexture = true, SetHighlightTexture = true,
    SetPushedTexture = true, SetStatusBarTexture = true, SetFont = true, SetFontObject = true, SetOwner = true,
    SetJustifyH = true, SetJustifyV = true, CreateTexture = true, CreateFontString = true, SetBackdrop = true,
    SetNormalFontObject = true, SetHighlightFontObject = true, SetDisabledFontObject = true }

local PREFIXES = { "", "Type", "Font", "FontSize", "Outline", "Leading", "ShadowText", "Text", "Backdrop", "Edge",
    "Texture", "Shadow", "Slider" }
local function isTokenName(name)
    for _, prefix in ipairs(PREFIXES) do
        if rawget(store, prefix .. name) ~= nil then return true end
    end
    return false
end
-- the helpers that take token names as strings
local TAKES_NAMES = { Font = true, FontObject = true, Backdrop = true, Shadow = true, Media = true, FontFile = true,
    RGBA = true, RGB = true, Hex = true, Wrap = true, Alpha = true, Mix = true, Color = true, Ground = true, Edge = true,
    Format = true }

-- The problems in one file's text, as a list of words.
local function lint(text, where)
    local problems = {}
    local function bad(t, what) problems[#problems + 1] = ("%s:%d: %s"):format(where, t.line, what) end
    local tokens = lex(text)
    local groups = {}    -- the open brackets, each with the name before it ("error", "SetJustifyH", ...)
    for i, t in ipairs(tokens) do
        local before, after = tokens[i - 1], tokens[i + 1]
        if t.type == "op" and (t.value == "(" or t.value == "{" or t.value == "[") then
            groups[#groups + 1] = { opener = t.value, name = before and before.type == "name" and before.value or nil,
                helper = before and before.type == "name" and tokens[i - 2] and tokens[i - 2].value == "."
                    and tokens[i - 3] and tokens[i - 3].value == "UI" and before.value or nil }
        elseif t.type == "op" and (t.value == ")" or t.value == "}" or t.value == "]") then
            groups[#groups] = nil
        end
        local group = groups[#groups]
        if t.type == "number" then
            if t.value ~= 0 and t.value ~= 1 and not (group and group.name == "error") then
                bad(t, "the number " .. tostring(t.value) .. " (a style value: use a token)")
            end
        elseif t.type == "string" then
            local s = t.value
            if styleValues[s] then bad(t, ("the string %q, which is %s's value: use the token"):format(s, styleValues[s])) end
            if s:find("|[cCrRtTaA]") then bad(t, ("the markup in %q (a colour, a texture, an atlas): use UI.Wrap or a token"):format(s)) end
            if group and SINKS[group.name] and not ANCHORS[s] and s ~= "" then
                bad(t, ("the string %q handed to %s: use a token"):format(s, group.name))
            end
            if s:find("Template$") then bad(t, ("the template %q: use a token"):format(s)) end
            if s:find("Interface[\\/]") or s:find("^Fonts[\\/]") then bad(t, ("the path %q: use a token"):format(s)) end
            if s:find("^GameFont") or s:find("^NumberFont") or s:find("^ChatFont") then
                bad(t, ("the font object %q: use UI.Font and a Type style"):format(s))
            end
            if ALIGNMENTS[s] and group and (group.name == "SetJustifyH" or group.name == "SetJustifyV") then
                bad(t, ("the alignment %q: it is a Type style's"):format(s))
            end
            if group and group.helper and TAKES_NAMES[group.helper] and not isTokenName(s) then
                bad(t, ("UI.%s is given %q, which is no token"):format(group.helper, s))
            end
            for _, member in ipairs(MEMBERS) do
                if s == member then bad(t, ("the addon %q: a View is everyone's"):format(s)) end
            end
        elseif t.type == "name" then
            if t.value == "UI" and after and after.value == "." and tokens[i + 2] and tokens[i + 2].type == "name"
                and not (before and (before.value == "." or before.value == ":")) then
                local key = tokens[i + 2].value
                if rawget(store, key) == nil then bad(t, "UI." .. key .. ", which is no token") end
            end
            if (t.value:find("^GameFont") or t.value:find("^NumberFont") or t.value:find("^ChatFont")
                or t.value:find("^SystemFont")) and not (before and (before.value == "." or before.value == ":")) then
                bad(t, ("the font object %s: use UI.Font and a Type style"):format(t.value))
            end
            for _, member in ipairs(MEMBERS) do
                if t.value == member and not (before and (before.value == "." or before.value == ":")) then
                    bad(t, ("the addon %s: a View is everyone's"):format(t.value))
                end
            end
        end
    end
    return problems
end

--------------------------------------------------------------------------------
-- The Views themselves: nothing
--------------------------------------------------------------------------------

for _, file in ipairs(views) do
    local handle = assert(io.open(src .. file, "r"))
    local text = handle:read("*a")
    handle:close()
    local problems = lint(text, file)
    for _, problem in ipairs(problems) do print("  " .. problem) end
    check(#problems == 0, file .. " draws with tokens only (" .. #problems .. " problems)")
end

--------------------------------------------------------------------------------
-- The lint itself: what it must catch, and what it must let be
--------------------------------------------------------------------------------

local CATCHES = {
    { "a colour as numbers", "label:SetTextColor(0.5, 0.5, 0.5)" },
    { "a size", "frame:SetSize(31, 31)" },
    { "an art file", "t:SetTexture(\"Interface\\\\Minimap\\\\MiniMap-TrackingBorder\")" },
    { "a path with slashes", "t:SetTexture(\"Interface/Minimap/POIIcons\")" },
    { "a strata a token holds", "f:SetFrameStrata(\"MEDIUM\")" },
    { "a blend a token holds", "t:SetBlendMode(\"ADD\")" },
    { "an outline", "fs:SetFont(file, size, \"THICKOUTLINE\")" },
    { "a template a token holds", "CreateFrame(\"Frame\", nil, p, \"BackdropTemplate\")" },
    { "a slider's format", "local label = (\"%d px\"):format(v)" },
    { "a colour code", "print(\"|cff55ff55Garrison|r ready\")" },
    { "a font object", "fs:SetFontObject(\"GameFontHighlight\")" },
    { "a font path", "fs:SetFont(\"Fonts\\\\FRIZQT__.TTF\", size)" },
    { "an alignment", "fs:SetJustifyH(\"LEFT\")" },
    { "a token that is not there", "local x = UI.NoSuchToken" },
    { "a name a helper does not know", "UI.Font(fs, \"NoSuchStyle\")" },
    { "an addon named", "local g = rawget(_G, \"Garrison\")" },
    { "an addon's global", "local x = Tally.db" },
    { "a long string", "t:SetTexture([[Interface\\Buttons\\WHITE8X8]])" },
    { "a strata no token holds", "f:SetFrameStrata(\"LOW\")" },
    { "a template no token holds", "CreateFrame(\"Frame\", nil, p, \"TooltipBackdropTemplate\")" },
    { "an atlas", "t:SetAtlas(\"UI-HUD-ActionBar-Frame\")" },
    { "a blend no token holds", "t:SetBlendMode(\"ALPHAKEY\")" },
    { "outline flags in another order", "fs:SetFont(file, size, \"OUTLINE, MONOCHROME\")" },
    { "a font object as a global", "fs:SetFontObject(GameFontNormal)" },
    { "a system font as a global", "fs:SetFontObject(SystemFont_Shadow_Med1)" },
    { "a tooltip anchor written out", "GameTooltip:SetOwner(self, \"ANCHOR_RIGHT\")" },
    { "a texture in the words", "fs:SetText(\"|T136243:0|t ready\")" },
    { "an atlas in the words", "fs:SetText(\"|A:poi-horde:16:16|a Lock\")" },
}
for _, case in ipairs(CATCHES) do
    check(#lint(case[2], "planted") > 0, "the lint catches " .. case[1] .. ": " .. case[2])
end

local LETS_BE = {
    { "an anchor point, though BarStackPoint holds \"TOP\"", "f:SetPoint(\"TOP\", p, \"BOTTOM\", 0, -1)" },
    { "a token's name a Radius token holds", "UI.Edge(f, \"EdgeBevel\", \"BorderSteel\")" },
    { "the empty string", "fs:SetText(bar.label or \"\")" },
    { "an error's level", "error(\"no such view\", 3)" },
    { "numbers and paths in comments", "-- 0.5, 31, \"Interface\\\\x\", |cff00ff00\nlocal a = 1 --[[ 42 ]] local b = 0" },
    { "words in a string", "print(\"drag it 20 times to the TOP of MEDIUM\")" },
    { "token sums", "x = UI.BarGap + y; z = -UI.BarInsetTop; w = UI.Media(\"Bar\")" },
    { "a short token name", "UI.Font(fs, \"BarLabel\"); UI.Ground(f, \"TooltipBackground\", \"BarGround\")" },
    { "a method of a field called UI", "local a = self.UI.whatever" },
    { "mouse buttons and scripts", "b:RegisterForClicks(\"LeftButtonUp\"); b:SetScript(\"OnDragStart\", f)" },
}
for _, case in ipairs(LETS_BE) do
    local problems = lint(case[2], "fine")
    check(#problems == 0, "the lint lets be " .. case[1] .. (problems[1] and (": " .. problems[1]) or ""))
end

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
