-- ViewBars: Views.BarStack, a movable stack of small status bars. The addon hands it a list of bars (data, below); the
-- View draws them, one row each, hanging from a small handle, and keeps the stack's place and size in a layout table the
-- addon saves. Every value it draws with is a Swatch.UI token (the Bars section and the general ones).
--
--   local stack = Swatch.Views.BarStack{ owner = "Garrison", layout = function() return GarrisonDB.layout end,
--       sample = function() return Tracker.sample() end }
--   stack:Create()           at login: the frame, named <owner>Frame
--   stack:Show(bars)         stack:Hide()
--
-- A bar is a table of data, nothing of how it looks (an unknown field raises):
--   key       a name for it, unique in the list          kind    "capture", "timer", "score", "note" (framed rows),
--   label     its name, on the left                              "header", "line" (rows of words only)
--   text      its time or count, on the right                side    "alliance", "horde", "neutral", "unknown": the
--   fraction  0..1, how full (nil: no fill)                          colour of its fill (FactionAlliance ...)
--   leftFraction, rightFraction   a two-sided bar: the Alliance's fill from the left, the Horde's from the right
--   indeterminate   a full, dim fill: not known yet         bound   the time is an upper limit: "≤" before it
--   icon      the game's map icon (an AreaPOI textureIndex), on a capture       strong  a capture at full strength
--
-- The layout table (the addon's to save; the View fills in and corrects what is missing or wrong, from tokens):
--   { point, rel, x, y, scale, width, up, locked }       up: the rows rise above the handle; locked: no handle, no mouse
--
-- With Atelier installed, the framed rows' parts are restylable as "@<owner>/fill", face, border, gloss, spark, label and
-- text, and Atelier's studio gets a sample stack from `sample`. The map icon and the rows of words are not offered.

local _, ns = ...
ns = ns or {}
local UI = ns.UI
local kit = ns.viewKit

local TONES = { alliance = "FactionAlliance", horde = "FactionHorde", neutral = "FactionNeutral",
    unknown = "FactionUnknown" }
local function toneName(side) return TONES[side] or TONES.neutral end

local POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true } -- (where a frame can be anchored: a saved point must be one)
local KINDS = { capture = true, timer = true, score = true, note = true, header = true, line = true }
local WORDS = { header = true, line = true }
local HEIGHTS = { header = "BarHeightSm", line = "BarHeight", note = "BarHeight" }
local FIELDS = { key = "string", kind = "string", label = "string", text = "string", side = "string", fraction = "number",
    leftFraction = "number", rightFraction = "number", indeterminate = "boolean", bound = "boolean", icon = "number",
    strong = "boolean" }

-- key, label, Atelier's kind and type (Atelier's Types.lua)
local PARTS = {
    { "fill", "Fill", "StatusBar", "bar" },
    { "face", "Face", "Texture", "background" },
    { "border", "Border", "Frame", "boxEdge" },
    { "gloss", "Gloss", "Texture", "texture" },
    { "spark", "Spark", "Texture", "glow" },
    { "label", "Label", "FontString", "label" },
    { "text", "Time or count", "FontString", "barText" },
}

local function height(kind) return UI[HEIGHTS[kind] or "BarHeightLg"] end

-- What is wrong with a bar, or nil (the caller raises it where the addon handed it over).
local function problem(bar, i)
    if type(bar) ~= "table" then return "Swatch.Views.BarStack: bar " .. i .. " is not a table" end
    for field, v in pairs(bar) do
        local want = FIELDS[field]
        if not want then return "Swatch.Views.BarStack: bar " .. i .. " has no field " .. tostring(field) end
        if type(v) ~= want then
            return "Swatch.Views.BarStack: bar " .. i .. "'s " .. field .. " is a " .. want .. ", not a " .. type(v)
        end
    end
    if not KINDS[bar.kind] then return "Swatch.Views.BarStack: bar " .. i .. " has no kind " .. tostring(bar.kind) end
end

-- The place of a map icon on the game's icon sheet, or nil (no such call, a secret, an index it does not know).
local function iconCoords(index)
    if type(index) ~= "number" or not (C_Minimap and C_Minimap.GetPOITextureCoords) then return nil end
    local ok, x1, x2, y1, y2 = pcall(C_Minimap.GetPOITextureCoords, index)
    if not ok then return nil end
    for _, v in ipairs({ x1, x2, y1, y2 }) do
        if type(v) ~= "number" or kit.secret(v) then return nil end
    end
    if x1 == x2 or y1 == y2 then return nil end
    return x1, x2, y1, y2
end

--------------------------------------------------------------------------------
-- One row
--------------------------------------------------------------------------------

-- the fill and the face, inside the row's edge
local function inset(region, frame)
    region:ClearAllPoints()
    region:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", UI.BarInsetLeft, UI.BarInsetBottom)
    region:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -UI.BarInsetRight, -UI.BarInsetTop)
end

-- A bar's words: Swatch's bold, outlined. True when the font is the game's own, which may lack the "at most" sign.
local function barFont(fontString, style)
    local wanted, ours = UI.FontFile("Bar")
    local used = UI.Font(fontString, style)
    fontString:SetWordWrap(false)
    return not ours or used ~= wanted
end

local function buildRow(state, parent)
    local frame = CreateFrame("Frame", nil, parent, UI.TemplateBackdrop)
    frame:SetFrameLevel(parent:GetFrameLevel() + UI.BarLevelRow)
    UI.Ground(frame, "TooltipBackground", "BarGround")
    local row = { frame = frame, data = {} }

    row.face = frame:CreateTexture(nil, UI.LayerBackground, nil, UI.BarSublayerFace)
    inset(row.face, frame)
    local face, faceOurs = UI.Media("Trough")
    if faceOurs then row.face:SetTexture(face) else row.face:SetColorTexture(UI.RGBA(UI.Trough)) end

    local level = frame:GetFrameLevel()
    local fill = UI.Media("Bar")
    local function newBar()
        local bar = CreateFrame("StatusBar", nil, frame)
        bar:SetFrameLevel(level + UI.BarLevelFill)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        bar:SetStatusBarTexture(fill)
        bar:Hide()
        return bar
    end
    row.fill = newBar()   -- the one fill, or the left half of a two-sided bar
    inset(row.fill, frame)
    row.right = newBar()  -- the right half of a two-sided bar, growing leftwards
    row.right:SetReverseFill(true)

    local overlay = CreateFrame("Frame", nil, frame, UI.TemplateBackdrop)
    overlay:SetAllPoints(frame)
    overlay:SetFrameLevel(level + UI.BarLevelOverlay)
    UI.Edge(overlay, "Bevel", "BorderSteel")
    row.overlay = overlay

    row.gloss = overlay:CreateTexture(nil, UI.LayerBackground, nil, UI.BarSublayerGloss)
    local gloss, glossOurs = UI.Media("Sheen")
    if glossOurs then
        row.gloss:SetTexture(gloss)
        inset(row.gloss, frame)
    else -- (a line of light along the top)
        row.gloss:SetColorTexture(UI.RGBA(UI.StateGloss))
        row.gloss:SetPoint("TOPLEFT", frame, "TOPLEFT", UI.BarGlossInsetLeft, -UI.BarGlossInsetTop)
        row.gloss:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -UI.BarGlossInsetRight, -UI.BarGlossInsetTop)
        row.gloss:SetHeight(UI.BarGlossHeight)
    end

    row.spark = overlay:CreateTexture(nil, UI.LayerArtwork, nil, UI.BarSublayerSpark)
    local spark, sparkOurs = UI.Media("Spark")
    row.spark:SetTexture(spark)
    if sparkOurs then
        row.spark:SetSize(UI.BarSparkWidth, UI.BarSparkHeight)
    else
        row.spark:SetSize(UI.BarSparkWidthPlain, UI.BarSparkHeightPlain)
    end
    row.spark:SetBlendMode(UI.BlendAdd)
    row.spark:Hide()

    row.icon = overlay:CreateTexture(nil, UI.LayerArtwork, nil, UI.BarSublayerIcon)
    row.icon:SetSize(UI.IconSizeXs, UI.IconSizeXs)
    row.icon:SetPoint("LEFT", frame, "LEFT", UI.BarIconInset, 0)
    local sheet = UI.Media("Poi")
    row.icon:SetTexture(sheet)
    row.icon:Hide()

    row.label = overlay:CreateFontString(nil, UI.LayerOverlay)
    row.text = overlay:CreateFontString(nil, UI.LayerOverlay)
    row.plain = barFont(row.label, "BarLabel")
    barFont(row.text, "BarValue")

    -- the parts, to restyle (not the map icon: a crop of the game's own sheet, which a look would break)
    local objects = { fill = row.fill, face = row.face, border = row.overlay, gloss = row.gloss, spark = row.spark,
        label = row.label, text = row.text }
    for _, part in ipairs(PARTS) do
        local key = unpack(part)
        kit.offer(state.owner, key, objects[key])
    end
    kit.offer(state.owner, "fill", row.right) -- (the right half is the same item)
    return row
end

-- A row of words only: a group's header ("Losing  4") or a line. A plain frame with no backdrop, and not offered to
-- Atelier, so no look can put a frame around it.
local function buildText(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetFrameLevel(parent:GetFrameLevel() + UI.BarLevelRow)
    local row = { frame = frame, words = true, data = {} }
    row.label = frame:CreateFontString(nil, UI.LayerOverlay)
    row.text = frame:CreateFontString(nil, UI.LayerOverlay)
    row.plain = barFont(row.label, "BarLabel")
    barFont(row.text, "BarValue")
    row.label:SetPoint("LEFT", frame, "LEFT", UI.BarWordsInset, 0)
    row.label:SetPoint("RIGHT", row.text, "LEFT", -UI.BarTextInset, 0)
    row.text:SetPoint("RIGHT", frame, "RIGHT", -UI.BarWordsInset, 0)
    return row
end

-- What a row shows, as data (BarStack:Rows()): the words as drawn, and the colours by token name.
local function note(row, bar, label, text, labelColor, textColor)
    local d = row.data
    d.key, d.kind, d.label, d.text, d.framed = bar.key, bar.kind, label, text, not row.words
    d.height, d.bound, d.labelColor, d.textColor = height(bar.kind), bar.bound == true, labelColor, textColor
    d.icon, d.fillValue, d.fillTone, d.fillAlpha, d.rightValue, d.rightTone, d.spark = nil, nil, nil, nil, nil, nil, false
    return d
end

local function drawText(row, bar)
    row.frame:SetHeight(height(bar.kind))
    local label, text = bar.label or "", bar.text or ""
    row.label:SetText(label)
    row.text:SetText(text)
    if bar.kind == "header" then
        -- a group's title in its side's colour, lightened to read on the dark; its count muted
        row.label:SetTextColor(UI.Mix(UI[toneName(bar.side)], UI.White, UI.BarHeaderTint))
        row.text:SetTextColor(UI.RGBA(UI.BarHeaderCount))
        note(row, bar, label, text, toneName(bar.side), "BarHeaderCount")
    else
        row.label:SetTextColor(UI.RGBA(UI.BarWords))
        row.text:SetTextColor(UI.RGBA(UI.BarWords))
        note(row, bar, label, text, "BarWords", "BarWords")
    end
end

local function drawRow(row, bar)
    local kind = bar.kind
    local tone = toneName(bar.side)
    local c = UI[tone]
    row.frame:SetHeight(height(kind))

    -- the map icon
    local x1, x2, y1, y2
    if kind == "capture" then x1, x2, y1, y2 = iconCoords(bar.icon) end
    if x1 then row.icon:SetTexCoord(x1, x2, y1, y2); row.icon:Show() else row.icon:Hide() end

    -- the words
    row.text:ClearAllPoints()
    row.text:SetPoint("RIGHT", row.frame, "RIGHT", -UI.BarTextInset, 0)
    row.label:ClearAllPoints()
    row.label:SetPoint("LEFT", row.frame, "LEFT", x1 and UI.BarTextInsetIcon or UI.BarTextInset, 0)
    row.label:SetPoint("RIGHT", row.text, "LEFT", -UI.BarTextInset, 0)
    local label, text = bar.label or "", bar.text or ""
    if bar.bound then text = (row.plain and UI.GlyphAtMostPlain or UI.GlyphAtMost) .. " " .. text end
    row.label:SetText(label)
    row.text:SetText(text)
    local d
    if kind == "note" then
        row.label:SetTextColor(UI.RGBA(UI.BarWords))
        row.text:SetTextColor(UI.RGBA(UI.BarWords))
        d = note(row, bar, label, text, "BarWords", "BarWords")
    else
        local value = bar.bound and "BarValueBound" or "BarValue"
        row.label:SetTextColor(UI.RGBA(UI.BarLabel))
        row.text:SetTextColor(UI.RGBA(UI[value]))
        d = note(row, bar, label, text, "BarLabel", value)
    end
    if x1 then d.icon = { x1, x2, y1, y2 } end

    -- the fills
    row.spark:Hide()
    row.fill:Hide()
    row.right:Hide()
    if kind == "note" then return end
    local width = row.frame:GetWidth()
    -- the enemy taking ours at full strength, our side's softer; timers and scores whole
    local strength = kind ~= "capture" and UI.BarFillFull or bar.strong and UI.BarFillStrong or UI.BarFillSoft
    if bar.leftFraction then
        row.fill:ClearAllPoints()
        row.fill:SetPoint("BOTTOMLEFT", row.frame, "BOTTOMLEFT", UI.BarInsetLeft, UI.BarInsetBottom)
        row.fill:SetPoint("TOPRIGHT", row.frame, "TOP", 0, -UI.BarInsetTop)
        row.right:ClearAllPoints()
        row.right:SetPoint("BOTTOMRIGHT", row.frame, "BOTTOMRIGHT", -UI.BarInsetRight, UI.BarInsetBottom)
        row.right:SetPoint("TOPLEFT", row.frame, "TOP", 0, -UI.BarInsetTop)
        row.fill:SetStatusBarColor(UI.Alpha(UI.FactionAlliance, UI.BarFillFull))
        row.fill:SetValue(bar.leftFraction)
        row.fill:Show()
        row.right:SetStatusBarColor(UI.Alpha(UI.FactionHorde, UI.BarFillFull))
        row.right:SetValue(bar.rightFraction or 0)
        row.right:Show()
        d.fillValue, d.fillTone, d.fillAlpha = bar.leftFraction, "FactionAlliance", UI.BarFillFull
        d.rightValue, d.rightTone = bar.rightFraction or 0, "FactionHorde"
    elseif bar.indeterminate then
        inset(row.fill, row.frame)
        row.fill:SetStatusBarColor(UI.Alpha(c, UI.BarFillIndeterminate))
        row.fill:SetValue(1)
        row.fill:Show()
        d.fillValue, d.fillTone, d.fillAlpha = 1, tone, UI.BarFillIndeterminate
    elseif bar.fraction then -- (a known time, or the least an upper limit can have done: the same plain fill)
        inset(row.fill, row.frame)
        row.fill:SetStatusBarColor(UI.Alpha(c, strength))
        row.fill:SetValue(bar.fraction)
        row.fill:Show()
        d.fillValue, d.fillTone, d.fillAlpha = bar.fraction, tone, strength
        local edge = row.fill:GetStatusBarTexture()
        if edge and bar.fraction > UI.BarSparkMin and bar.fraction < UI.BarSparkMax and width and width > 0 then
            row.spark:ClearAllPoints()
            row.spark:SetPoint("CENTER", edge, "RIGHT", 0, 0)
            row.spark:SetVertexColor(UI.RGB(c))
            row.spark:Show()
            d.spark = true
        end
    end
end

local function draw(row, bar)
    row.frame:Show()
    if row.words then drawText(row, bar) else drawRow(row, bar) end
end

--------------------------------------------------------------------------------
-- The stack
--------------------------------------------------------------------------------

local function finite(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function within(v, range, default)
    if not finite(v) then return default end
    return math.max(range.min, math.min(range.max, v))
end

-- The layout table, with whatever is missing or of the wrong type put back to the tokens' values, in place.
local function current(state)
    local L = state.layout()
    if type(L) ~= "table" then error("Swatch.Views.BarStack: layout() gave no table") end
    if not POINTS[L.point] then L.point = UI.BarStackPoint end
    if not POINTS[L.rel] then L.rel = L.point end
    if not finite(L.x) then L.x = UI.BarStackX end
    if not finite(L.y) then L.y = UI.BarStackY end
    L.scale = within(L.scale, UI.SliderScale, UI.BarStackScale)
    L.width = within(L.width, UI.SliderStackWidth, UI.BarStackWidth)
    if type(L.up) ~= "boolean" then L.up = false end
    if type(L.locked) ~= "boolean" then L.locked = true end
    return L
end

-- Where the frame sits. Only when something changed it (Create, a setting, a reset), never while the stack is redrawn: a
-- frame being dragged must not be put back every time it is drawn.
local function place(state)
    local container = state.container
    if not container then return end
    local L = current(state)
    container:SetScale(L.scale)
    container:SetWidth(L.width)
    container:ClearAllPoints()
    container:SetPoint(L.point, UIParent, L.rel, L.x, L.y)
    local unlocked = not L.locked
    container:EnableMouse(unlocked)
    state.handle:SetShown(unlocked)
    state.mouse = unlocked
end

-- The rows, one under the other (or over, when it grows upwards).
local function stack(state)
    local container = state.container
    if not container then return end
    local L = current(state)
    local y = 0
    for _, row in ipairs(state.drawn) do
        row.frame:ClearAllPoints()
        row.frame:SetWidth(L.width)
        if L.up then
            row.frame:SetPoint("BOTTOMLEFT", container, "TOPLEFT", 0, UI.BarGap + y)
        else
            row.frame:SetPoint("TOPLEFT", container, "BOTTOMLEFT", 0, -(UI.BarGap + y))
        end
        y = y + row.frame:GetHeight() + UI.BarGap
    end
    -- the rows hang outside the frame, so the clamp to the screen takes them in too. An inset moves the clamp edge the way
    -- an anchor offset moves it: the bottom edge widens with a negative value, the top edge with a positive one (the
    -- client's own frames: SharedTooltipTemplates' title above, Blizzard_PTRFeedback's survey below)
    local clamp = { left = 0, right = 0, top = 0, bottom = 0 }
    if L.up then clamp.top = y else clamp.bottom = -y end
    state.clamp = clamp
    if container.SetClampRectInsets then container:SetClampRectInsets(clamp.left, clamp.right, clamp.top, clamp.bottom) end
end

local function layout(state)
    place(state)
    stack(state)
end

local function create(state)
    if state.container then return end
    local container = CreateFrame("Frame", state.owner .. "Frame", UIParent, UI.TemplateBackdrop)
    container:SetSize(UI.BarStackWidth, UI.BarStackHandleHeight)
    container:SetFrameStrata(UI.StrataBase)
    container:SetClampedToScreen(true)
    container:SetMovable(true)
    container:RegisterForDrag("LeftButton")
    container:SetScript("OnDragStart", function(self) self:StartMoving() end)
    container:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint()
        local L = current(state)
        L.point, L.rel, L.x, L.y = point or UI.BarStackPoint, rel or point or UI.BarStackPoint, x or 0, y or 0
    end)
    state.container = container

    local handle = CreateFrame("Frame", nil, container, UI.TemplateBackdrop)
    handle:SetAllPoints(container)
    UI.Backdrop(handle, "Handle")
    local title = handle:CreateFontString(nil, UI.LayerOverlay)
    UI.Font(title, "Caption")
    title:SetPoint("CENTER")
    title:SetText(state.owner .. " - drag to move")
    handle:Hide()
    state.handle = handle
    layout(state)
end

local function hide(state)
    for _, row in ipairs(state.rows) do row.frame:Hide() end
    for _, row in ipairs(state.texts) do row.frame:Hide() end
    state.drawn = {}
    stack(state)
end

-- The rows for `bars`, a row each, reusing what is there.
local function show(state, bars)
    if type(bars) ~= "table" then error("Swatch.Views.BarStack: Show takes a list of bars", 3) end
    for i, bar in ipairs(bars) do
        local wrong = problem(bar, i)
        if wrong then error(wrong, 3) end
    end
    if not state.container then return end
    state.drawn = {}
    local framed, words = 0, 0
    local width = current(state).width
    for i, bar in ipairs(bars) do
        local row
        if WORDS[bar.kind] then
            words = words + 1
            state.texts[words] = state.texts[words] or buildText(state.container)
            row = state.texts[words]
        else
            framed = framed + 1
            state.rows[framed] = state.rows[framed] or buildRow(state, state.container)
            row = state.rows[framed]
        end
        row.frame:SetWidth(width)
        draw(row, bar)
        state.drawn[i] = row
    end
    for i = framed + 1, #state.rows do state.rows[i].frame:Hide() end
    for i = words + 1, #state.texts do state.texts[i].frame:Hide() end
    stack(state)
end

local function copy(d)
    local out = {}
    for k, v in pairs(d) do out[k] = v end
    if d.icon then out.icon = { unpack(d.icon) } end
    return out
end

kit.define("BarStack", {
    about = "a movable stack of small status bars, from a list of bars (data: see ViewBars.lua), with its place and " ..
        "size kept in a layout table the addon saves",
    options = {
        { "owner", "string", true, "the addon's name: the frame is <owner>Frame, Atelier's items @<owner>/..." },
        { "layout", "function", true, "returns the saved layout table: { point, rel, x, y, scale, width, up, locked }" },
        { "sample", "function|nil", false, "returns a list of sample bars, for Atelier's studio" },
    },
    methods = {
        { "Create", "()", "makes the frame (once, at login) and puts it where the layout says", create },
        { "Show", "(bars)", "draws the list, a row per bar, in order", show },
        { "Hide", "()", "takes every row down", hide },
        { "Layout", "()", "puts the stack where the layout table says (after the addon changed or reset it)", layout },
        { "SetScale", "(scale)", "a new size, the stack staying where it is on the screen", function(state, scale)
            local L = current(state)
            local old = L.scale
            scale = within(scale, UI.SliderScale, old)
            L.x, L.y = L.x * old / scale, L.y * old / scale
            L.scale = scale
            layout(state)
        end },
        { "SetWidth", "(width)", "a new width", function(state, width)
            current(state).width = within(width, UI.SliderStackWidth, current(state).width)
            layout(state)
        end },
        { "SetUp", "(up)", "true: the rows rise above the handle; false: they hang below it", function(state, up)
            current(state).up = up and true or false
            layout(state)
        end },
        { "SetLocked", "(locked)", "false: a handle shows and the stack can be dragged", function(state, locked)
            current(state).locked = locked and true or false
            layout(state)
        end },
        { "IsLocked", "()", "whether it is locked", function(state) return current(state).locked end },
        { "IsUp", "()", "whether it grows upwards", function(state) return current(state).up end },
        { "Scale", "()", "its scale", function(state) return current(state).scale end },
        { "Width", "()", "its width", function(state) return current(state).width end },
        { "Rows", "()", "what is drawn, as data, a new table each call: { key, kind, label, text (as drawn), framed, " ..
            "height, bound, labelColor, textColor (token names), icon (its crop), fillValue, fillTone, fillAlpha, " ..
            "rightValue, rightTone, spark }", function(state)
            local out = {}
            for i, row in ipairs(state.drawn) do out[i] = copy(row.data) end
            return out
        end },
        { "State", "()", "the frame as data: { created, locked, up, scale, width, point, rel, x, y, mouse, " ..
            "handleShown, clamp = { left, right, top, bottom } }", function(state)
            local L = current(state)
            local clamp = state.clamp or { left = 0, right = 0, top = 0, bottom = 0 }
            return { created = state.container ~= nil, locked = L.locked, up = L.up, scale = L.scale, width = L.width,
                point = L.point, rel = L.rel, x = L.x, y = L.y, mouse = state.mouse == true,
                handleShown = state.handle ~= nil and state.handle:IsShown() == true,
                clamp = { left = clamp.left, right = clamp.right, top = clamp.top, bottom = clamp.bottom } }
        end },
    },
    new = function(state, opts)
        state.owner, state.layout = opts.owner, opts.layout
        state.rows, state.texts, state.drawn = {}, {}, {}
        local owner = opts.owner
        for _, part in ipairs(PARTS) do
            local key, label, kind, kindType = unpack(part)
            kit.declare(owner, key, { area = owner .. " -> Bars", label = label, kind = kind, type = kindType })
        end
        local api = kit.atelier()
        if api and api.Template and opts.sample then
            -- a stack of its own in the studio, outside the real one: nothing can click it and it listens to nothing
            api.Template(owner, "sample", { label = owner .. ": bars", build = function(parent)
                local frame = CreateFrame("Frame", nil, parent)
                local width, y = UI.BarStackWidth, 0
                for i, bar in ipairs(opts.sample()) do
                    local wrong = problem(bar, i)
                    if wrong then error(wrong) end
                    local row = WORDS[bar.kind] and buildText(frame) or buildRow(state, frame)
                    row.frame:SetWidth(width)
                    draw(row, bar)
                    row.frame:ClearAllPoints()
                    row.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -y)
                    y = y + row.frame:GetHeight() + UI.BarGap
                end
                frame:SetSize(width, y)
                return frame
            end })
        end
    end,
})
