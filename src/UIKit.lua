-- UIKit: the helpers that apply Swatch.UI's tokens (UI.lua) to the game's frames, fonts and textures. Nothing here
-- runs at load but the definitions and the seal at the end; every client call is inside a function, so the file loads
-- anywhere (tools/test_ui.lua checks it with no game around it).
--
-- An addon that uses them declares `## Dependencies: Swatch`, so Swatch has loaded, and registered its fonts and
-- textures, before the addon's first line runs: a style can be applied at once, at load or later.
--
--   colour   UI.RGBA(c) -> r, g, b, a        UI.RGB(c) -> r, g, b        UI.Hex(c) -> "ffrrggbb"
--            UI.Wrap(text, c) -> "|cffrrggbb" .. text .. "|r"
--            UI.Alpha(c, a) -> r, g, b, a       UI.Mix(c1, c2, t) -> r, g, b, a      (no table made: fine every frame)
--            UI.Color(c) -> a new Color object of the game's (yours to change), or nil without CreateColor
--            UI.ClassColor(classFile) -> r, g, b        UI.QualityColor(quality) -> r, g, b
--   media    UI.Media(texture) -> file, isSwatch        UI.FontFile(family) -> file, isSwatch
--   text     UI.Font(fontString, style, overrides) -> file      UI.FontObject(style) -> a Font (made once, kept up to date)
--   frames   UI.Backdrop(frame, name, overrides) -> frame       UI.Shadow(frame, name) -> true when drawn
--   motion   UI.Ease(name, t) -> 0..1                           UI.Approach(current, target, dt, rate) -> the next value
--   probing  UI.Has(name) -> true when there is such a token (reading a missing one raises: see the seal below)
--            UI.Names() -> every token's name, sorted (a new table each time: Swatch.UI itself cannot be listed with pairs)
--
-- A token is given as the token itself, its full name ("TypeBody") or its short name ("Body", without the category's
-- prefix). A name that is no token is a mistake in the calling addon, so it raises an error naming it. What the game
-- may lack is not: no CreateColor, a font Swatch could not register, a texture file the client does not know yet (new
-- files need a restart) all fall back quietly to the game's own.
--
-- Colours, styles and the other tokens are shared tables: no helper hands one out to be written to, and the caches here
-- (font objects, shadow textures) live in this file's own tables, never on the tokens. Inside this file
-- UI is the table the tokens live in; what addons see as Swatch.UI is a read-only front for it (the seal, at the end).

local _, ns = ...
ns = ns or {}
local UI = ns.UI

local helpers = {} -- name -> what it does, in order (tools/make_ui_md.lua prints them)
ns.uiHelpers = helpers
local function helper(name, about, fn)
    UI[name] = fn
    helpers[#helpers + 1] = { name = name, about = about }
end

local function fail(where, message) error("Swatch.UI." .. where .. ": " .. message, 3) end

-- What each kind of composite token looks like, so a name of the wrong kind is not taken for one ("Background" is a
-- colour, not a backdrop).
local SHAPES = {
    ["text style"] = function(t) return t.font ~= nil and t.size ~= nil end,
    ["font family"] = function(t) return t.kind == "font" end,
    texture = function(t) return t.kind ~= nil and t.kind ~= "font" and t.kind ~= "border" end,
    edge = function(t) return t.kind == "border" end,
    backdrop = function(t) return t.edge ~= nil end,
    shadow = function(t) return t.size ~= nil and t.alpha ~= nil end,
    ["text shadow"] = function(t) return t.x ~= nil and t.color ~= nil end,
    slider = function(t) return t.min ~= nil and t.max ~= nil and t.step ~= nil and t.format ~= nil end,
}

-- A token from a table, a full name or a short name ("Body" with prefix "Type": TypeBody), of the kind asked for. A
-- token that names another (the Radius ones name an edge) is followed.
local function token(value, prefix, where, what)
    local shape = SHAPES[what]
    if type(value) == "table" and shape(value) then return value end
    if type(value) == "string" then
        for _, key in ipairs({ prefix .. value, value }) do
            local found = rawget(UI, key)
            if type(found) == "string" then found = rawget(UI, found) end
            if type(found) == "table" and shape(found) then return found end
        end
    end
    fail(where, ("no %s %s"):format(what, type(value) == "string" and ("'" .. value .. "'") or tostring(value)))
end

local function isColor(c) return type(c) == "table" and type(c[1]) == "number" and type(c.hex) == "string" end

-- A colour from a table or a name. `first`: a prefix tried before the name itself, so that in a text style "Muted" is
-- TextMuted (grey text), not the sunken surface Muted.
local function color(c, where, first)
    local given = c
    if type(c) == "string" then
        local preferred = first and rawget(UI, first .. c)
        c = isColor(preferred) and preferred or rawget(UI, c)
    end
    if not isColor(c) then
        fail(where, ("no colour %s"):format(type(given) == "string" and ("'" .. given .. "'") or tostring(given)))
    end
    return c
end

local function clamp(t) if t < 0 then return 0 elseif t > 1 then return 1 end return t end

--------------------------------------------------------------------------------
-- Colour
--------------------------------------------------------------------------------

helper("RGBA", "a colour's red, green, blue and alpha, as four numbers", function(c)
    c = color(c, "RGBA")
    return c[1], c[2], c[3], c[4]
end)

helper("RGB", "its red, green and blue", function(c)
    c = color(c, "RGB")
    return c[1], c[2], c[3]
end)

helper("Hex", "its escape code without the |c: \"ffrrggbb\"", function(c) return color(c, "Hex").hex end)

helper("Wrap", "text in the colour, for chat and font strings: \"|cffrrggbb\" .. text .. \"|r\"", function(text, c)
    return "|c" .. color(c, "Wrap").hex .. tostring(text) .. "|r"
end)

helper("Alpha", "the colour with another alpha, as four numbers", function(c, a)
    c = color(c, "Alpha")
    return c[1], c[2], c[3], a
end)

helper("Mix", "two colours mixed, t = 0 the first and 1 the second (clamped), as four numbers", function(c1, c2, t)
    c1, c2 = color(c1, "Mix"), color(c2, "Mix")
    t = clamp(t or 0.5)
    local s = 1 - t
    return c1[1] * s + c2[1] * t, c1[2] * s + c2[2] * t, c1[3] * s + c2[3] * t, c1[4] * s + c2[4] * t
end)

helper("Color", "the game's Color object for a colour, a new one each call (yours to change), or nil when the " ..
    "client has none", function(c)
    c = color(c, "Color")
    if not CreateColor then return nil end
    return CreateColor(c[1], c[2], c[3], c[4])
end)

helper("ClassColor", "a class's colour (\"WARRIOR\"), from the game; white for a class it does not know", function(classFile)
    if C_ClassColor and C_ClassColor.GetClassColor then
        local ok, c = pcall(C_ClassColor.GetClassColor, classFile)
        if ok and c and c.GetRGB then return c:GetRGB() end
    end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if c then return c.r, c.g, c.b end
    return UI.RGB(rawget(UI, "TextHighlight"))
end)

local QUALITY = { [0] = "QualityPoor", "QualityCommon", "QualityUncommon", "QualityRare", "QualityEpic", "QualityLegendary",
    "QualityArtifact", "QualityHeirloom" }
helper("QualityColor", "an item quality's colour (0 poor ... 7 heirloom), the game's own when it has one", function(quality)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and type(c.r) == "number" then return c.r, c.g, c.b end
    return UI.RGB(rawget(UI, QUALITY[quality] or "QualityCommon"))
end)

--------------------------------------------------------------------------------
-- Media
--------------------------------------------------------------------------------

-- What Swatch.lua registered, by media type and name. Built from ns.registered when it has grown, so a name Swatch
-- registered is always found and a miss is never remembered.
local index, indexed = {}, -1
local function registered(kind, name)
    local list = ns.registered or {}
    if #list ~= indexed then
        index, indexed = {}, #list
        for _, entry in ipairs(list) do
            index[entry[1]] = index[entry[1]] or {}
            index[entry[1]][entry[2]] = entry[3]
        end
    end
    return index[kind] and index[kind][name]
end

helper("Media", "a texture's file: Swatch's when it registered it (true as the second value), else the Blizzard one", function(t)
    t = token(t, "Texture", "Media", "texture")
    local file = t.name and registered(t.kind, t.name)
    if file then return file, true end
    return t.file, false
end)

helper("FontFile", "a font family's file: Swatch's when it registered it for this client, else the game's own font", function(f)
    f = token(f, "Font", "FontFile", "font family")
    local file = f.name and registered("font", f.name)
    if file then return file, true end
    return STANDARD_TEXT_FONT, false
end)

--------------------------------------------------------------------------------
-- Text
--------------------------------------------------------------------------------

local STYLE_FIELDS = { "font", "size", "outline", "color", "shadow", "leading", "justifyH" }

-- A value of a style that is a number or a flag: a token name (the prefixed one first: "Lg" is FontSizeLg), or the raw
-- value itself (14, "OUTLINE").
local function value(v, prefix)
    if type(v) == "string" then
        local found = rawget(UI, prefix .. v)
        if found == nil then found = rawget(UI, v) end
        if found ~= nil and type(found) ~= "table" then return found end
    end
    return v
end

-- Every part of the style is set, alignment and shadow too, so a font string restyled from one style to another keeps
-- nothing of the first.
local function apply(target, s, where)
    local family = token(s.font, "Font", where, "font family")
    local size = value(s.size, "FontSize")
    local outline = value(s.outline or "OutlineNone", "Outline")
    if type(size) ~= "number" then fail(where, "no font size " .. tostring(s.size)) end
    if type(outline) ~= "string" then fail(where, "no outline " .. tostring(s.outline)) end
    local file = UI.FontFile(family)
    -- (a FontString answers false for a file it cannot load: the game's own font then. A Font answers nothing.)
    if target:SetFont(file, size, outline) == false then
        file = STANDARD_TEXT_FONT
        target:SetFont(file, size, outline)
    end
    target:SetTextColor(UI.RGBA(color(s.color or "TextHighlight", where, "Text")))
    local shadow = token(s.shadow or "ShadowTextNone", "ShadowText", where, "text shadow")
    local sc = color(shadow.color, where)
    target:SetShadowColor(sc[1], sc[2], sc[3], shadow.alpha or sc[4])
    target:SetShadowOffset(shadow.x, shadow.y)
    local leading = value(s.leading or "LeadingNone", "Leading")
    if type(leading) == "number" and target.SetSpacing then target:SetSpacing(leading) end
    if target.SetJustifyH then target:SetJustifyH(s.justifyH or "LEFT") end
    return file
end

local function styled(styleName, overrides, where)
    local s = token(styleName, "Type", where, "text style")
    if not overrides then return s end
    local merged = {}
    for _, field in ipairs(STYLE_FIELDS) do merged[field] = s[field] end
    for field, v in pairs(overrides) do merged[field] = v end
    return merged
end

helper("Font", "sets a font string (or a Font) to a text style: font, size, outline, colour, shadow, leading, alignment; " ..
    "overrides = { size = \"Lg\", color = \"Accent\", ... } changes some of it for this one", function(target, styleName, overrides)
    if type(target) ~= "table" or not target.SetFont then fail("Font", "that is not a font string") end
    return apply(target, styled(styleName, overrides, "Font"), "Font")
end)

-- The full name of a style, for its font object's name: "Body" -> "TypeBody"
local faces -- token table -> the read-only face addons see (the seal, at the end)
local function styleKey(styleName)
    if type(styleName) == "string" then
        if styleName:sub(1, 4) == "Type" and rawget(UI, styleName) ~= nil then return styleName end
        if rawget(UI, "Type" .. styleName) ~= nil then return "Type" .. styleName end
    elseif type(styleName) == "table" then
        for key, v in pairs(UI) do
            if (v == styleName or (faces and faces[v] == styleName)) and key:sub(1, 4) == "Type" then return key end
        end
    end
    fail("FontObject", "no text style " .. tostring(styleName))
end

local fontObjects = {} -- style key -> { object, wanted = the file last asked for }
helper("FontObject", "a Font for a text style, for SetFontObject: made once (named SwatchFont<Style>), kept up to date",
    function(styleName)
        local key = styleKey(styleName)
        local entry = fontObjects[key]
        if not entry then
            if not CreateFont then return nil end
            entry = { object = CreateFont("SwatchFont" .. key:sub(5)) }
            fontObjects[key] = entry
        end
        local s = rawget(UI, key)
        local wanted = UI.FontFile(token(s.font, "Font", "FontObject", "font family"))
        if entry.wanted ~= wanted then
            apply(entry.object, s, "FontObject")
            entry.wanted = wanted -- (what was asked for, not what was used: a refused file is not asked for again)
        end
        return entry.object
    end)

--------------------------------------------------------------------------------
-- Frames
--------------------------------------------------------------------------------

local BACKDROP_FIELDS = { "bg", "edge", "fill", "line", "tile" }

helper("Backdrop", "gives a frame made with BackdropTemplate a backdrop: its ground, edge and colours; overrides = " ..
    "{ fill = \"Card\", edge = \"Bevel\", ... }", function(frame, name, overrides)
    if type(frame) ~= "table" or not frame.SetBackdrop then
        fail("Backdrop", "the frame has no SetBackdrop (make it with the BackdropTemplate)")
    end
    local b = token(name, "Backdrop", "Backdrop", "backdrop")
    if overrides then
        local merged = {}
        for _, field in ipairs(BACKDROP_FIELDS) do merged[field] = b[field] end
        for field, v in pairs(overrides) do merged[field] = v end
        b = merged
    end
    local e = token(b.edge, "Edge", "Backdrop", "edge")
    local edgeFile = e.name and registered("border", e.name)
    local edgeSize = e.size
    if not edgeFile then edgeFile, edgeSize = e.file, e.fileSize end
    -- (a fresh table every time: the client keeps a reference to the one it is given)
    local info = { edgeFile = edgeFile, edgeSize = edgeSize,
        insets = { left = e.inset, right = e.inset, top = e.inset, bottom = e.inset } }
    if b.bg then
        info.bgFile = UI.Media(b.bg)
        if b.tile then info.tile, info.tileSize = true, b.tile end
    end
    frame:SetBackdrop(info)
    if b.fill then frame:SetBackdropColor(UI.RGBA(color(b.fill, "Backdrop"))) end
    if b.line then frame:SetBackdropBorderColor(UI.RGBA(color(b.line, "Backdrop"))) end
    return frame
end)

-- A soft shadow: four corners and four sides around the frame, outside it and touching it, in its own BACKGROUND layer
-- at the back, so it shows, hides, fades and scales with the frame. The two textures are white with an alpha that falls
-- away from the frame (the corner is the top-left one, the side the top one); the rest are the same turned with texture
-- coordinates, and all are tinted black. An offset (a shadow cast downwards) does not move the pieces, which would
-- open a gap between the frame and its shadow: it makes the sides on its way longer and the others shorter.
local SHADOW_PARTS = {
    -- name, its anchors (point on the texture, point on the frame), texture coordinates, which texture, its width and
    -- height (the side of the frame each is measured on)
    { "TopLeft", { { "BOTTOMRIGHT", "TOPLEFT" } }, { 0, 1, 0, 1 }, "corner", "left", "top" },
    { "TopRight", { { "BOTTOMLEFT", "TOPRIGHT" } }, { 1, 0, 0, 1 }, "corner", "right", "top" },
    { "BottomRight", { { "TOPLEFT", "BOTTOMRIGHT" } }, { 1, 0, 1, 0 }, "corner", "right", "bottom" },
    { "BottomLeft", { { "TOPRIGHT", "BOTTOMLEFT" } }, { 0, 1, 1, 0 }, "corner", "left", "bottom" },
    { "Top", { { "BOTTOMLEFT", "TOPLEFT" }, { "BOTTOMRIGHT", "TOPRIGHT" } }, { 0, 1, 0, 1 }, "edge", nil, "top" },
    { "Bottom", { { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }, { 0, 1, 1, 0 }, "edge", nil, "bottom" },
    { "Left", { { "TOPRIGHT", "TOPLEFT" }, { "BOTTOMRIGHT", "BOTTOMLEFT" } }, { 0, 0, 1, 0, 0, 1, 1, 1 }, "edge", "left", nil },
    { "Right", { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }, { 0, 1, 1, 1, 0, 0, 1, 0 }, "edge", "right", nil },
}
ns.uiShadowParts = SHADOW_PARTS
local shadows = setmetatable({}, { __mode = "k" }) -- frame -> its eight textures

local function known(file)
    local isKnown = C_UIFileAsset and C_UIFileAsset.IsKnownFile
    return not isKnown or isKnown(file)
end

helper("Shadow", "draws a soft shadow around a frame (\"Sm\", \"Md\", \"Lg\"; \"None\" takes it away); false when the " ..
    "client does not know the shadow's files yet (a restart)", function(frame, name)
    if type(frame) ~= "table" or not frame.CreateTexture then fail("Shadow", "that is not a frame") end
    local s = token(name, "Shadow", "Shadow", "shadow")
    local parts = shadows[frame]
    local edgeFile, cornerFile = rawget(UI, "TextureShadowEdge").file, rawget(UI, "TextureShadowCorner").file
    if s.size <= 0 or s.alpha <= 0 or not (known(edgeFile) and known(cornerFile)) then
        if parts then for _, texture in pairs(parts) do texture:Hide() end end
        return false
    end
    if not parts then
        parts = {}
        for _, part in ipairs(SHADOW_PARTS) do
            local texture = frame:CreateTexture(nil, rawget(UI, "LayerBackground"), nil, rawget(UI, "SublayerBack"))
            texture:SetTexture(part[4] == "corner" and cornerFile or edgeFile)
            texture:SetTexCoord(unpack(part[3]))
            parts[part[1]] = texture
        end
        shadows[frame] = parts
    end
    -- (x > 0 casts it to the right, y < 0 downwards)
    local side = { left = math.max(0, s.size - s.x), right = math.max(0, s.size + s.x),
        top = math.max(0, s.size + s.y), bottom = math.max(0, s.size - s.y) }
    for _, part in ipairs(SHADOW_PARTS) do
        local texture = parts[part[1]]
        texture:ClearAllPoints()
        for _, anchor in ipairs(part[2]) do texture:SetPoint(anchor[1], frame, anchor[2], 0, 0) end
        if part[5] then texture:SetWidth(side[part[5]]) end
        if part[6] then texture:SetHeight(side[part[6]]) end
        texture:SetVertexColor(0, 0, 0, s.alpha)
        texture:Show()
    end
    return true
end)

-- A ground with no edge, behind something else's edge (a bar's backing: its edge is drawn above the fill, on a frame of
-- its own). The frame is made with BackdropTemplate.
helper("Ground", "gives a frame made with BackdropTemplate a ground only, a texture in a colour, with no edge and no " ..
    "inset: UI.Ground(frame, \"TooltipBackground\", \"BarGround\")", function(frame, ground, fill)
    if type(frame) ~= "table" or not frame.SetBackdrop then
        fail("Ground", "the frame has no SetBackdrop (make it with the BackdropTemplate)")
    end
    local t = token(ground, "Texture", "Ground", "texture")
    local c = color(fill, "Ground")
    frame:SetBackdrop({ bgFile = UI.Media(t), insets = { left = 0, right = 0, top = 0, bottom = 0 } })
    frame:SetBackdropColor(c[1], c[2], c[3], c[4])
    return frame
end)

-- An edge with no ground, laid over something drawn below it (a bar's fill).
helper("Edge", "gives a frame made with BackdropTemplate an edge only, in a colour: Swatch's when registered, else the " ..
    "Blizzard file at its own size: UI.Edge(frame, \"Bevel\", \"BorderSteel\")", function(frame, edgeName, line)
    if type(frame) ~= "table" or not frame.SetBackdrop then
        fail("Edge", "the frame has no SetBackdrop (make it with the BackdropTemplate)")
    end
    local e = token(edgeName, "Edge", "Edge", "edge")
    local c = color(line, "Edge")
    local edgeFile = e.name and registered("border", e.name)
    local edgeSize = e.size
    if not edgeFile then edgeFile, edgeSize = e.file, e.fileSize end
    frame:SetBackdrop({ edgeFile = edgeFile, edgeSize = edgeSize })
    frame:SetBackdropBorderColor(c[1], c[2], c[3], c[4])
    return frame
end)

--------------------------------------------------------------------------------
-- Numbers: rounding, a slider's label, the minimap's rim
--------------------------------------------------------------------------------

helper("Round", "a value to the nearest step (0.05, 10, ...); a step of 1/n is rounded as n parts, so 0.05 gives 0.75 " ..
    "exactly", function(v, step)
    if type(v) ~= "number" or type(step) ~= "number" or step <= 0 then fail("Round", "a number and a step above 0") end
    local parts = 1 / step
    local whole = math.floor(parts + 0.5)
    if math.abs(parts - whole) < 1e-9 then return math.floor(v * whole + 0.5) / whole end
    return math.floor(v / step + 0.5) * step
end)

helper("Format", "a slider preset's label for a value: its format of value times factor, rounded " ..
    "(UI.Format(\"Scale\", 0.75) is \"75%\")", function(preset, v)
    local s = token(preset, "Slider", "Format", "slider")
    if type(v) ~= "number" then fail("Format", "no value " .. tostring(v)) end
    return s.format:format(math.floor(v * (s.factor or 1) + 0.5))
end)

helper("RimPoint", "where a button sits on the minimap's rim, as x, y from its centre: angle in degrees (counter-" ..
    "clockwise from the right), the rim's radius, and true for a square minimap (the button then runs along its edge, " ..
    "MinimapSquareInset in from the corners)", function(angle, radius, square)
    local a = math.rad(angle)
    local x, y = math.cos(a), math.sin(a)
    if square then
        local diagonal = math.sqrt(2 * radius * radius) - rawget(UI, "MinimapSquareInset")
        return math.max(-radius, math.min(x * diagonal, radius)), math.max(-radius, math.min(y * diagonal, radius))
    end
    return x * radius, y * radius
end)

helper("RimAngle", "the angle, in degrees from 0 to 360 counter-clockwise from the right, of a point dx, dy from the " ..
    "minimap's centre (where a dragged button goes)", function(dx, dy)
    return math.deg((math.atan2 or math.atan)(dy, dx)) % 360
end)

--------------------------------------------------------------------------------
-- Motion
--------------------------------------------------------------------------------

local EASE = {
    Linear = function(t) return t end,
    In = function(t) return t * t end,
    Out = function(t) return 1 - (1 - t) * (1 - t) end, -- (Halo's ripple)
    InOut = function(t) if t < 0.5 then return 2 * t * t end return 1 - 2 * (1 - t) * (1 - t) end,
    OutCubic = function(t) local u = 1 - t; return 1 - u * u * u end,
}
ns.uiEases = { "Linear", "In", "Out", "InOut", "OutCubic" }

helper("Ease", "a curve's value at t (0..1, clamped): \"Linear\", \"In\", \"Out\", \"InOut\", \"OutCubic\"", function(name, t)
    local curve = EASE[name]
    if not curve then fail("Ease", "no curve '" .. tostring(name) .. "'") end
    return curve(clamp(t))
end)

helper("Approach", "moves current toward target for a frame of dt seconds, by 1 - e^(-rate dt) of the way (rate: " ..
    "SmoothRate unless given): the smoothing every addon used", function(current, target, dt, rate)
    rate = rate or rawget(UI, "SmoothRate")
    return current + (target - current) * (1 - math.exp(-rate * dt))
end)

helper("Has", "true when there is a token or helper of that name (reading one that is not there raises)", function(name)
    return rawget(UI, name) ~= nil
end)

helper("Names", "every token's name, sorted, in a new table (Swatch.UI cannot be listed with pairs)", function()
    local names = {}
    for key, v in pairs(UI) do
        if type(v) ~= "function" then names[#names + 1] = key end
    end
    table.sort(names)
    return names
end)

--------------------------------------------------------------------------------
-- The seal. Swatch.UI is an empty table that reads through to the tokens and takes no writes: reading a name that is not
-- there, or writing any (one already there too: `UI.TextMuted = ...` would change every addon's look), is a mistake in
-- the calling addon, so it raises where it happens instead of handing nil to SetTextColor. A token that is a table
-- (a colour, a style) is read through a face of its own that takes no writes either (`UI.Accent[1] = 0` would change
-- every addon's accent); an alias reads as the very same face. Being empty, neither can be listed with pairs or #:
-- UI.Names() lists the tokens, and UI.RGBA(c) reads a colour. The global Swatch holds only this; the addon's own
-- namespace (with ns.uiStore, which Swatch's tests and tools/make_ui_md.lua read) is not reachable from outside.
--------------------------------------------------------------------------------

local function readOnly(name) return function(_, key) error(name .. " is read-only (" .. tostring(key) .. ")", 2) end end

faces = {}
local function face(t)
    if type(t) ~= "table" then return t end
    local made = faces[t]
    if made then return made end
    made = setmetatable({}, {
        __index = function(_, key) return face(t[key]) end,
        __newindex = readOnly("a Swatch.UI token"),
        __metatable = false,
    })
    faces[t] = made
    return made
end

local store = UI
ns.uiStore = store
local sealed = setmetatable({}, {
    __index = function(_, key)
        local v = store[key]
        if v == nil then error("Swatch.UI: no token " .. tostring(key), 2) end
        return face(v)
    end,
    __newindex = readOnly("Swatch.UI"),
    __metatable = false, -- (and its metatable can neither be read nor replaced)
})
ns.UI = sealed

-- Swatch.Views, the components (ViewKit.lua and the View*.lua files after it fill ns.viewStore): sealed the same way, so
-- a View that is not there raises where it is asked for, and none can be added or replaced from outside.
local viewStore = {}
ns.viewStore = viewStore
local views = setmetatable({}, {
    __index = function(_, key)
        local v = viewStore[key]
        if v == nil then error("Swatch.Views: no view " .. tostring(key), 2) end
        return v
    end,
    __newindex = readOnly("Swatch.Views"),
    __metatable = false,
})
ns.Views = views

-- the global: Swatch.UI and Swatch.Views, and nothing of the addon's insides
local public = setmetatable({}, { __index = { UI = sealed, Views = views }, __newindex = readOnly("Swatch"),
    __metatable = false })
if _G then _G.Swatch = public end

return sealed
