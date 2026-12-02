-- Offline test for Swatch.UI: the design tokens (src/UI.lua) and the helpers that apply them (src/UIKit.lua).
--   lua5.1 tools/test_ui.lua        (from anywhere)
--
--   1. the two files load with nothing of the game around them, and build nothing as they do
--   2. names: every key is PascalCase, every token is documented in exactly one section, every function is a helper
--   3. colours are four numbers in 0..1 and their hex matches; the scales rise; composites name real tokens of the right kind
--   4. the helpers, against the stub game (tools/world.lua) with Swatch.lua's real registration: media, fonts (and their
--      fallbacks: a client whose script a font does not cover, a file the client does not know, SetFont refusing),
--      font objects, backdrops, the soft shadow, the colour helpers, easing
--   5. mistakes raise, naming the name; the table is sealed; no helper changes a token
--   6. UI.md is exactly what tools/make_ui_md.lua prints

local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local src = here .. "/../src/"
local W = dofile(here .. "/world.lua")

local passed, failed = 0, 0
local function check(ok, what) if ok then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end end
local function is(got, want, what) check(got == want, what .. " (got " .. tostring(got) .. ", want " .. tostring(want) .. ")") end
local function near(got, want, what)
    check(type(got) == "number" and math.abs(got - want) < 1e-6, what .. " (got " .. tostring(got) .. ", want " .. tostring(want) .. ")")
end
local function raises(fn, words, what)
    local ok, err = pcall(fn)
    check(not ok and tostring(err):find(words, 1, true) ~= nil, what .. " (got " .. tostring(err) .. ")")
end

--------------------------------------------------------------------------------
-- 1. Loading: nothing of the game is needed, nothing is built
--------------------------------------------------------------------------------

local bare = { string = string, math = math, setmetatable = setmetatable, rawget = rawget, type = type, pairs = pairs,
    ipairs = ipairs, tostring = tostring, tonumber = tonumber, error = error, pcall = pcall, unpack = unpack }
bare._G = bare
local ns = { registered = {} }
-- the tokens, their helpers and the Views, in the toc's order
local files = {}
for line in io.lines(src .. "Swatch.toc") do
    local file = line:match("^([%w_]+%.lua)%s*$")
    if file and (file == "UI.lua" or file == "UIKit.lua" or file:find("^View")) then files[#files + 1] = file end
end
check(#files >= 6, "the toc lists UI.lua, UIKit.lua and the View files (" .. #files .. ")")
for _, file in ipairs(files) do
    local chunk = assert(loadfile(src .. file))
    setfenv(chunk, bare)
    local ok, err = pcall(chunk, "Swatch", ns)
    check(ok, file .. " loads with nothing of the game around it: " .. tostring(err))
end
local UI = ns.uiStore -- (the tokens themselves; Swatch.UI is their read-only front)
check(type(UI) == "table" and type(ns.UI) == "table" and ns.UI ~= UI, "Swatch.UI is there, a front for the tokens")
check(next(ns.UI) == nil, "the front is empty: everything is read through it")
-- the global holds Swatch.UI and nothing of the addon's insides
check(bare.Swatch ~= nil and bare.Swatch.UI == ns.UI, "the global Swatch holds Swatch.UI")
check(bare.Swatch.uiStore == nil and bare.Swatch.registered == nil and bare.Swatch.uiDocs == nil,
    "and not the writable store, the media list or the docs")
check(next(bare.Swatch) == nil and not pcall(function() bare.Swatch.UI = {} end), "and it cannot be changed")

--------------------------------------------------------------------------------
-- 2. Names and documentation
--------------------------------------------------------------------------------

local documented, helperNames = {}, {}
for _, section in ipairs(ns.uiDocs) do
    check(type(section.title) == "string" and section.title ~= "", "a section has a title")
    for _, entry in ipairs(section.tokens) do
        check(documented[entry.name] == nil, entry.name .. " is documented once")
        documented[entry.name] = section.title
        check(type(entry.use) == "string" and type(entry.source) == "string", entry.name .. " has a use and a source")
    end
end
for _, h in ipairs(ns.uiHelpers) do helperNames[h.name] = true end

local tokens, helpers = 0, 0
for key, value in pairs(UI) do
    check(type(key) == "string" and key:find("^%u%w*$") ~= nil, tostring(key) .. " is a PascalCase name")
    if type(value) == "function" then
        helpers = helpers + 1
        check(helperNames[key], key .. " is a listed helper")
    else
        tokens = tokens + 1
        check(documented[key] ~= nil, key .. " is in a documented section")
    end
end
for name in pairs(documented) do check(rawget(UI, name) ~= nil, name .. " is documented and defined") end
check(tokens >= 250, "a comprehensive set (" .. tokens .. " tokens)")
is(helpers, #ns.uiHelpers, "every helper is listed once")

--------------------------------------------------------------------------------
-- 3. Values: colours, scales, composites
--------------------------------------------------------------------------------

local function isColor(v) return type(v) == "table" and v.hex ~= nil end
local colours = 0
for key, value in pairs(UI) do
    if isColor(value) then
        colours = colours + 1
        local ok = #value == 4
        for i = 1, 4 do ok = ok and type(value[i]) == "number" and value[i] >= 0 and value[i] <= 1 end
        check(ok, key .. " is four numbers in 0..1")
        local function byte(v) return math.floor(v * 255 + 0.5) end
        is(value.hex, ("ff%02x%02x%02x"):format(byte(value[1]), byte(value[2]), byte(value[3])), key .. "'s hex")
    end
end
check(colours >= 90, "colours: " .. colours)
check(rawget(UI, "Well") == rawget(UI, "Muted") and rawget(UI, "TextMuted") == rawget(UI, "MutedForeground"),
    "an alias is the very same table")

for name, scale in pairs(ns.uiScales) do
    for i, key in ipairs(scale) do
        local v = rawget(UI, key)
        check(type(v) == "number", name .. " scale: " .. key .. " is a number")
        if i > 1 then
            local before = rawget(UI, scale[i - 1])
            check(type(v) == "number" and type(before) == "number" and v > before, name .. " scale rises at " .. key)
        end
    end
end

local function kindOf(v)
    if isColor(v) then return "colour" end
    if type(v) ~= "table" then return type(v) end
    if v.kind == "font" then return "font" end
    if v.kind == "border" then return "edge" end
    if v.kind then return "texture" end
    if v.font then return "style" end
    if v.edge then return "backdrop" end
    if v.size and v.alpha then return "shadow" end
    if v.x and v.color then return "textshadow" end
    if v.min and v.step then return "slider" end
    return "table"
end
local function names(key, field, want)
    local v = rawget(UI, key)[field]
    local target = type(v) == "string" and rawget(UI, v)
    check(target ~= nil and kindOf(target) == want, key .. "." .. field .. " names a " .. want .. " (" .. tostring(v) .. ")")
end
for key, value in pairs(UI) do
    local kind = kindOf(value)
    if kind == "style" then
        names(key, "font", "font"); names(key, "size", "number"); names(key, "outline", "string")
        names(key, "color", "colour"); names(key, "shadow", "textshadow"); names(key, "leading", "number")
        check(value.justifyH == nil or value.justifyH == "LEFT" or value.justifyH == "RIGHT" or value.justifyH == "CENTER",
            key .. "'s alignment")
    elseif kind == "backdrop" then
        names(key, "edge", "edge"); names(key, "line", "colour")
        if value.bg then names(key, "bg", "texture") end
        if value.fill then names(key, "fill", "colour") end
    elseif kind == "textshadow" then
        names(key, "color", "colour")
    elseif kind == "edge" then
        check(type(value.size) == "number" and type(value.inset) == "number" and type(value.file) == "string"
            and type(value.fileSize) == "number", key .. " is a whole edge")
    elseif kind == "texture" then
        check(value.name ~= nil or value.file ~= nil or key == "TextureSheen", key .. " has a name or a file")
    elseif kind == "slider" then
        check(type(value.min) == "number" and type(value.max) == "number" and value.min < value.max
            and type(value.step) == "number" and value.step > 0 and type(value.format) == "string"
            and type(value.factor) == "number", key .. " is a whole slider preset")
    elseif kind == "table" then
        check(false, key .. " is a table of no known shape")
    end
end
for _, key in ipairs({ "RadiusNone", "RadiusSm", "RadiusMd", "RadiusLg" }) do
    check(kindOf(rawget(UI, rawget(UI, key))) == "edge", key .. " names an edge")
end
check(kindOf(rawget(UI, rawget(UI, "RadiusFull"))) == "texture", "RadiusFull names the round mask")

--------------------------------------------------------------------------------
-- 4. The helpers, with Swatch.lua's real registration in the stub game
--------------------------------------------------------------------------------

local function boot(config)
    local world = W.boot(config, src)
    return world, world.ns.UI, world.env
end

local function fontString(refuse)
    local fs = W.newObject("fontstring")
    local calls = 0
    -- (the stub records the call; a real font string answers false for a file it cannot load)
    local set = fs.SetFont
    rawset(fs, "SetFont", function(self, file, ...)
        calls = calls + 1
        set(self, file, ...)
        if refuse and calls == 1 then return false end
        return true
    end)
    return fs
end

-- snapshot every token, to show the helpers change none
local function snapshot(t, seen)
    seen = seen or {}
    if type(t) ~= "table" then return tostring(t) end
    if seen[t] then return "<seen>" end
    seen[t] = true
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do
        local v = t[k] == nil and t[tonumber(k)] or t[k]
        if type(v) ~= "function" then parts[#parts + 1] = k .. "=" .. snapshot(v, seen) end
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

do
    local created = {}
    local world, ui = boot({ globals = {
        CreateFont = function(name) local f = W.newObject("font"); f.name = name; created[#created + 1] = f; return f end,
    } })
    local store = world.ns.uiStore
    local before = snapshot(store)
    local frames = #world.frames

    -- media
    local file, mine = ui.Media("Bar")
    is(file, "Interface\\AddOns\\Swatch\\Media\\Textures\\Swatch-Satin.tga", "Media: Swatch's satin when it registered it")
    is(mine, true, "Media: and says it is Swatch's")
    file, mine = ui.Media(ui.TextureWhite)
    is(file, "Interface\\Buttons\\WHITE8X8", "Media: a texture with no Swatch name is its own file"); is(mine, false, "(not Swatch's)")
    is(ui.Media("MaskCircle"), "Interface\\CharacterFrame\\TempPortraitAlphaMask", "Media: a token named without the prefix")
    is(ui.FontFile("Body"), "Interface\\AddOns\\Swatch\\Media\\Fonts\\FiraSans-Medium.ttf", "FontFile: body text is Fira Sans Medium")
    is(ui.FontFile("Game"), "Fonts\\FRIZQT__.TTF", "FontFile: FontGame is the client's own font")
    is(ui.FontFile("Display"), "Interface\\AddOns\\Swatch\\Media\\Fonts\\Cinzel-Bold.ttf", "FontFile: a Latin font on a western client")

    -- text
    local fs = fontString()
    local used = ui.Font(fs, "Body")
    is(used, "Interface\\AddOns\\Swatch\\Media\\Fonts\\FiraSans-Medium.ttf", "Font: the file it used")
    local f = W.last(fs, "SetFont")
    check(f[1] == used and f[2] == 12 and f[3] == "", "Font: Body is Fira Sans Medium 12, no outline")
    local c = W.last(fs, "SetTextColor"); check(c[1] == 1 and c[2] == 1 and c[3] == 1 and c[4] == 1, "Font: white")
    local sc, so = W.last(fs, "SetShadowColor"), W.last(fs, "SetShadowOffset")
    check(sc[1] == 0 and sc[4] == 1 and so[1] == 1 and so[2] == -1, "Font: the small black shadow")
    is(W.last(fs, "SetSpacing")[1], 2, "Font: Body's leading")
    fs = fontString()
    ui.Font(fs, "TypeBarValue")
    f = W.last(fs, "SetFont")
    check(f[1]:find("FiraSans%-Bold") and f[2] == 10 and f[3] == "THICKOUTLINE", "Font: bar values are Fira Bold 10, thick outline")
    is(W.last(fs, "SetJustifyH")[1], "RIGHT", "Font: and right-aligned")
    fs = fontString()
    ui.Font(fs, "Body", { size = "Lg", color = "Accent", outline = "OUTLINE" })
    f = W.last(fs, "SetFont")
    check(f[2] == 14 and f[3] == "OUTLINE", "Font: overrides by token name or raw value")
    near(W.last(fs, "SetTextColor")[1], 0.35, "Font: an overridden colour")
    is(ui.TypeBody.size, "FontSizeBase", "Font: an override does not change the style")
    fs = fontString(true)
    used = ui.Font(fs, "Body")
    is(used, "Fonts\\FRIZQT__.TTF", "Font: when SetFont refuses the file, the game's own font")
    is(W.count(fs, "SetFont"), 2, "Font: tried twice")

    -- font objects
    local object = ui.FontObject("Title")
    check(object ~= nil and object.name == "SwatchFontTitle", "FontObject: made, and named after the style")
    check(ui.FontObject("TypeTitle") == object and #created == 1, "FontObject: made once")
    local sets = W.count(object, "SetFont")
    ui.FontObject("Title")
    is(W.count(object, "SetFont"), sets, "FontObject: not set again when nothing changed")
    local fira
    for i, entry in ipairs(world.ns.registered) do if entry[2] == "Fira Sans Bold" then fira = i end end
    local saved = table.remove(world.ns.registered, fira)
    ui.FontObject("Title")
    is(W.last(object, "SetFont")[1], "Fonts\\FRIZQT__.TTF", "FontObject: follows a font that went away")
    table.insert(world.ns.registered, fira, saved)
    ui.FontObject("Title")
    check(W.last(object, "SetFont")[1]:find("FiraSans%-Bold"), "FontObject: and one that came (a miss is never remembered)")
    -- a font the client refuses is not asked for on every call after
    for i, entry in ipairs(world.ns.registered) do if entry[2] == "Fira Sans Bold" then fira = i end end
    saved = table.remove(world.ns.registered, fira)
    ui.FontObject("Title") -- (now the game's font is wanted)
    table.insert(world.ns.registered, fira, saved)
    local tries = 0
    rawset(object, "SetFont", function() tries = tries + 1; return false end)
    ui.FontObject("Title")
    ui.FontObject("Title")
    ui.FontObject("Title")
    is(tries, 2, "FontObject: a refused font is tried once (then the game's), not again on every call")

    -- backdrops
    local frame = W.newObject("frame")
    ui.Backdrop(frame, "Bar")
    local b = W.last(frame, "SetBackdrop")[1]
    check(b.edgeFile:find("Swatch%-Bevel") and b.edgeSize == 8, "Backdrop: Swatch's bevel at its own size")
    check(b.bgFile:find("Swatch%-Inset") and b.insets.left == 2, "Backdrop: Swatch's trough, the edge's inset")
    local bc = W.last(frame, "SetBackdropBorderColor"); near(bc[1], 0.17, "Backdrop: the steel line")
    ui.Backdrop(frame, "Bar")
    check(W.last(frame, "SetBackdrop")[1] ~= b, "Backdrop: a fresh table each time (the client keeps the one it gets)")
    ui.Backdrop(frame, "Panel", { fill = "Card" })
    b = W.last(frame, "SetBackdrop")[1]
    check(b.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and b.edgeSize == 14 and b.insets.top == 3,
        "Backdrop: a window's tooltip edge")
    near(W.last(frame, "SetBackdropColor")[1], 0.09, "Backdrop: an overridden fill")
    ui.Backdrop(frame, "Toast")
    b = W.last(frame, "SetBackdrop")[1]
    check(b.tile == true and b.tileSize == 32, "Backdrop: a tiled ground")
    ui.Backdrop(frame, "Hairline")
    b = W.last(frame, "SetBackdrop")[1]
    check(b.bgFile == nil and b.edgeSize == 1, "Backdrop: only a hairline")

    -- the soft shadow. Each piece is checked by what it shows: the corner texture is opaque at its texture coordinate
    -- (1, 1) and the edge texture along v = 1 (tools/make_shadows.py), so from each piece's texture coordinates the
    -- opaque corner or side of the piece is found, and it must be the one against the frame.
    local box = W.newObject("frame")
    is(ui.Shadow(box, "Md"), true, "Shadow: drawn")
    local textures = {}
    for _, o in ipairs(W.created) do if o.parent == box and o.kind == "texture" then textures[#textures + 1] = o end end
    is(#textures, 8, "Shadow: four corners and four sides")
    local layer = W.last(box, "CreateTexture")
    check(layer[2] == "BACKGROUND" and layer[4] == -8, "Shadow: on the frame itself, at the back of its BACKGROUND layer")
    local function cornersOf(tc) -- texture coordinates at each corner of the piece
        if #tc == 4 then
            return { UL = { tc[1], tc[3] }, UR = { tc[2], tc[3] }, LL = { tc[1], tc[4] }, LR = { tc[2], tc[4] } }
        end
        return { UL = { tc[1], tc[2] }, LL = { tc[3], tc[4] }, UR = { tc[5], tc[6] }, LR = { tc[7], tc[8] } }
    end
    -- what each piece must be: its anchor (on the piece, on the frame), its texture, the piece corner(s) against the
    -- frame, and its width and height for Md (size 8, cast 1 down: top 7, bottom 9, left and right 8)
    local WANT = {
        TopLeft = { { "BOTTOMRIGHT", "TOPLEFT" }, "Corner", { "LR" }, 8, 7 },
        TopRight = { { "BOTTOMLEFT", "TOPRIGHT" }, "Corner", { "LL" }, 8, 7 },
        BottomRight = { { "TOPLEFT", "BOTTOMRIGHT" }, "Corner", { "UL" }, 8, 9 },
        BottomLeft = { { "TOPRIGHT", "BOTTOMLEFT" }, "Corner", { "UR" }, 8, 9 },
        Top = { { "BOTTOMLEFT", "TOPLEFT" }, "Edge", { "LL", "LR" }, nil, 7 },
        Bottom = { { "TOPLEFT", "BOTTOMLEFT" }, "Edge", { "UL", "UR" }, nil, 9 },
        Left = { { "TOPRIGHT", "TOPLEFT" }, "Edge", { "UR", "LR" }, 8, nil },
        Right = { { "TOPLEFT", "TOPRIGHT" }, "Edge", { "UL", "LL" }, 8, nil },
    }
    local found = {}
    for _, t in ipairs(textures) do
        local p = t.calls.SetPoint[1]
        local name
        for key, want in pairs(WANT) do if want[1][1] == p[1] and want[1][2] == p[3] then name = key end end
        check(name ~= nil and p[2] == box and p[4] == 0 and p[5] == 0, "Shadow: a piece anchored to the frame, touching it")
        if name then
            found[name] = true
            local want = WANT[name]
            check(W.last(t, "SetTexture")[1]:find("Shadow" .. want[2]) ~= nil, "Shadow: " .. name .. " uses the " .. want[2] .. " texture")
            local at = cornersOf(t.calls.SetTexCoord[1])
            for _, corner in ipairs(want[3]) do
                local uv = at[corner]
                if want[2] == "Corner" then
                    check(uv[1] == 1 and uv[2] == 1, "Shadow: " .. name .. "'s opaque corner is against the frame")
                else
                    check(uv[2] == 1, "Shadow: " .. name .. "'s opaque side is against the frame")
                end
            end
            if want[4] then is(W.last(t, "SetWidth")[1], want[4], "Shadow: " .. name .. "'s width") end
            if want[5] then is(W.last(t, "SetHeight")[1], want[5], "Shadow: " .. name .. "'s height (cast downwards)") end
            local v = W.last(t, "SetVertexColor"); check(v[1] == 0 and v[4] == 0.45, "Shadow: " .. name .. " black at Md's alpha")
        end
    end
    for key in pairs(WANT) do check(found[key], "Shadow: there is a " .. key .. " piece") end
    local first = textures[1]
    ui.Shadow(box, "Lg")
    local count = 0
    for _, o in ipairs(W.created) do if o.parent == box and o.kind == "texture" then count = count + 1 end end
    is(count, 8, "Shadow: the same textures are used again")
    is(ui.Shadow(box, "None"), false, "Shadow: None")
    check(not first.shown, "Shadow: None hides it")

    -- colour helpers
    local r, g, bl, a = ui.RGBA("TextMuted")
    check(r == 0.60 and g == 0.60 and bl == 0.64 and a == 1, "RGBA: four numbers")
    is(select("#", ui.RGB(ui.Accent)), 3, "RGB: three")
    is(ui.Hex("ChatPrefix"), "ff55ff55", "Hex")
    is(ui.Wrap("Garrison", "ChatPrefix"), "|cff55ff55Garrison|r", "Wrap")
    local _, _, _, alpha = ui.Alpha("Background", 0.5); is(alpha, 0.5, "Alpha")
    r = ui.Mix("Black", "White", 0.25); near(r, 0.25, "Mix")
    r = ui.Mix("Black", "White", 7); is(r, 1, "Mix clamps t")
    is(ui.Color("Accent"), nil, "Color: nil without the game's CreateColor")

    -- restyling keeps nothing of the style before; names that would be traps
    fs = fontString()
    ui.Font(fs, "BarValue")
    ui.Font(fs, "Body")
    is(W.last(fs, "SetJustifyH")[1], "LEFT", "Font: a style without an alignment is left-aligned (not the last style's)")
    ui.Font(fs, "Body", { shadow = "None" })
    is(W.last(fs, "SetShadowOffset")[1], 0, "Font: shadow None takes the shadow away")
    ui.Font(fs, "Body", { color = "Muted" })
    near(W.last(fs, "SetTextColor")[1], 0.60, "Font: color Muted is the muted text grey, not the sunken surface")
    ui.Font(fs, "Body", { color = "Background" })
    near(W.last(fs, "SetTextColor")[1], 0.06, "Font: a colour with no Text one is itself")
    raises(function() ui.Font(fs, "Body", { shadow = "ShadowSm" }) end, "text shadow", "Font: a box shadow is no text shadow")
    ui.Backdrop(frame, "Panel", { edge = "RadiusSm" })
    check(W.last(frame, "SetBackdrop")[1].edgeFile:find("Swatch%-Bevel"), "Backdrop: a Radius token names its edge")
    is(ui.QualityColor(4), 0.64, "QualityColor: the token without the game's table")
    is(select(1, ui.ClassColor("WARRIOR")), 1, "ClassColor: white without the game's tables")

    -- motion
    for _, name in ipairs(world.ns.uiEases) do
        is(ui.Ease(name, 0), 0, "Ease " .. name .. " starts at 0")
        near(ui.Ease(name, 1), 1, "Ease " .. name .. " ends at 1")
        local last, rising = -1, true
        for i = 0, 20 do local v = ui.Ease(name, i / 20); if v < last then rising = false end; last = v end
        check(rising, "Ease " .. name .. " only rises")
        is(ui.Ease(name, 2), ui.Ease(name, 1), "Ease " .. name .. " clamps t")
    end
    near(ui.Ease("Out", 0.5), 0.75, "Ease Out is Halo's ease-out-quad")
    is(ui.Approach(10, 20, 0), 10, "Approach: no time, no move")
    near(ui.Approach(0, 1, 0.1), 1 - math.exp(-1.4), "Approach: 1 - e^(-14 dt) of the way")
    near(ui.Approach(0, 1, 0.1, 5), 1 - math.exp(-0.5), "Approach: at a rate given")

    -- 5. mistakes, the seal, nothing changed
    raises(function() ui.Font(fontString(), "Bodyy") end, "Bodyy", "a style that is not there raises, naming it")
    raises(function() ui.Backdrop(W.newObject("frame"), "Background") end, "'Background'", "a colour is not a backdrop")
    raises(function() ui.Backdrop({}, "Panel") end, "BackdropTemplate", "a frame without a backdrop is told so")
    raises(function() ui.RGBA("Nope") end, "Nope", "a colour that is not there raises")
    raises(function() ui.Ease("Wobble", 0.5) end, "Wobble", "a curve that is not there raises")
    raises(function() return ui.TextMutd end, "TextMutd", "reading a token that is not there raises")
    raises(function() ui.TextMuted = 1 end, "read-only", "writing a token raises")
    raises(function() ui.Accent[1] = 0.99 end, "read-only", "and writing into one")
    raises(function() ui.TypeBody.size = "FontSizeXl" end, "read-only", "a style too")
    check(ui.Accent == ui.TextLink and ui.Accent[1] == 0.35 and ui.Accent.hex == "ff59bfff",
        "a token reads through its face, and an alias is the same face")
    raises(function() ui.Brand = 1 end, "read-only", "and adding one")
    raises(function() setmetatable(ui, {}) end, "protected", "its metatable cannot be replaced")
    is(getmetatable(ui), false, "nor read")
    local list = ui.Names()
    check(#list >= 250 and list[1] < list[2], "Names: every token, sorted")
    list[1] = "changed"
    check(ui.Names()[1] ~= "changed", "Names: a new table each time")
    is(ui.Has("TextMuted"), true, "Has: a token"); is(ui.Has("TextMutd"), false, "Has: not a token")
    is(ui.Has("Font"), true, "Has: a helper")
    is(snapshot(store), before, "no helper changed a token")
    is(#world.frames, frames, "the helpers made no frame")
end

-- the game's own colour objects, class and quality colours, when the client has them
do
    local made = 0
    local _, ui = boot({ globals = {
        CreateColor = function(r, g, b, a) made = made + 1; return { r, g, b, a, GetRGB = function() return r, g, b end } end,
        C_ClassColor = { GetClassColor = function(class)
            if class == "MAGE" then return { GetRGB = function() return 0.25, 0.78, 0.92 end } end
        end },
        RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 0.99 } },
        ITEM_QUALITY_COLORS = { [4] = { r = 0.6, g = 0.2, b = 0.9 } },
    } })
    local c = ui.Color("Accent")
    check(c ~= nil and c[1] == 0.35, "Color: the game's Color object")
    local again = ui.Color(ui.TextLink)
    check(again ~= c and again[1] == c[1] and made == 2, "Color: a new one each call (so a caller may change its own)")
    near(select(1, ui.ClassColor("MAGE")), 0.25, "ClassColor: from C_ClassColor")
    near(select(3, ui.ClassColor("PRIEST")), 0.99, "ClassColor: from RAID_CLASS_COLORS")
    near(select(1, ui.QualityColor(4)), 0.6, "QualityColor: the game's own")
    near(select(3, ui.QualityColor(3)), 0.87, "QualityColor: the token where the game has none")
end

-- a Russian client: the Latin-only fonts are not registered, so they are the game's own
do
    local _, ui = boot({ localeMask = W.LOCALE_BIT_ruRU })
    check(ui.FontFile("Body"):find("FiraSans%-Medium"), "ruRU: Fira Sans covers Cyrillic")
    is(ui.FontFile("Display"), "Fonts\\FRIZQT__.TTF", "ruRU: Cinzel does not, so the game's font")
    is(ui.FontFile("Tech"), "Fonts\\FRIZQT__.TTF", "ruRU: nor Rajdhani")
end

-- a Korean client, or the first start after Swatch's files arrived: nothing is registered, everything falls back
do
    local _, ui = boot({ localeMask = 0, knownFiles = false })
    is(ui.FontFile("Body"), "Fonts\\FRIZQT__.TTF", "no Swatch font: the game's own")
    is(ui.Media("Bar"), "Interface\\TargetingFrame\\UI-StatusBar", "no Swatch texture: the game's status bar")
    local frame = W.newObject("frame")
    ui.Backdrop(frame, "Bar")
    local b = W.last(frame, "SetBackdrop")[1]
    check(b.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border" and b.edgeSize == 10, "no Swatch edge: the tooltip's at its own size")
    is(ui.Shadow(W.newObject("frame"), "Md"), false, "a shadow file the client does not know yet: no shadow")
end

--------------------------------------------------------------------------------
-- 6. UI.md is what tools/make_ui_md.lua prints
--------------------------------------------------------------------------------

do
    local make = assert(loadfile(here .. "/make_ui_md.lua"))
    local text = make(true) -- (returns the text instead of writing it)
    local handle = io.open(here .. "/../UI.md", "r")
    check(handle ~= nil, "UI.md is there")
    if handle then
        local onDisk = handle:read("*a")
        handle:close()
        check(onDisk == text, "UI.md is up to date (run: lua5.1 tools/make_ui_md.lua)")
    end
    for name in pairs(documented) do
        check(text:find("`" .. name .. "`", 1, true) ~= nil, "UI.md lists " .. name)
    end
    for _, h in ipairs(ns.uiHelpers) do check(text:find("UI." .. h.name, 1, true) ~= nil, "UI.md lists UI." .. h.name) end
end

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
