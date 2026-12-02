-- Offline test for Swatch.Views (src/ViewKit.lua, ViewBars.lua, ViewPage.lua, ViewMinimap.lua) against the stub game
-- (tools/world.lua), with Swatch's real registration. What it can show: the seal, the strict options, nothing made before
-- it is asked for, what each View draws and with which tokens, what it saves, and what it offers Atelier and Brassware.
-- What it cannot: how it looks, or that the client accepts a call. (Its look is checked by tools/test_views_lint.lua:
-- nothing but tokens.)
--   lua5.1 tools/test_views.lua        (from anywhere)

local here = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local addon = here .. "/../src/"
local W = dofile(here .. "/world.lua")

local passed, failed = 0, 0
local function check(ok, what) if ok then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end end
local function is(got, want, what) check(got == want, what .. " (got " .. tostring(got) .. ", want " .. tostring(want) .. ")") end
local function near(got, want, what)
    check(type(got) == "number" and math.abs(got - want) < 1e-6, what .. " (got " .. tostring(got) .. ", want " .. want .. ")")
end
local function raises(fn, words, what)
    local ok, err = pcall(fn)
    check(not ok and tostring(err):find(words, 1, true) ~= nil, what .. " (" .. tostring(err) .. ")")
end

-- the C_Minimap the game has: a made-up crop per icon index, an unknown index (0) as a zero-sized crop, a secret one (13)
local SECRET = -987654.321
local function minimapApi()
    return { GetPOITextureCoords = function(index)
        if index == 0 then return 0, 0, 0, 0 end
        if index == 13 then return SECRET, 0.1, 0, 0.1 end
        return index / 1000, (index + 1) / 1000, 0, 0.1
    end }
end

local function boot(config)
    config = config or {}
    config.globals = config.globals or {}
    if config.globals.C_Minimap == nil then config.globals.C_Minimap = minimapApi() end
    config.globals.issecretvalue = function(v) return v == SECRET end
    local world = W.boot(config, addon)
    return world, world.env.Swatch.Views, world.ns.uiStore
end

-- what the world made, by name
local function named(world, name)
    for _, f in ipairs(world.frames) do if f.name == name then return f end end
end
local function framesNow(world) return #world.frames end

--------------------------------------------------------------------------------
-- The seal and the options
--------------------------------------------------------------------------------

do
    local world, Views = boot()
    check(type(world.env.Swatch.Views) == "table", "the global Swatch holds Swatch.Views")
    check(next(Views) == nil, "Swatch.Views is a front: nothing can be listed in it")
    raises(function() return Views.NoSuchView end, "no view NoSuchView", "a View that is not there raises")
    raises(function() Views.Mine = function() end end, "read-only", "no View can be added")
    raises(function() Views.Chat = function() end end, "read-only", "nor replaced")
    for _, name in ipairs({ "Chat", "BarStack", "SettingsPage", "MinimapButton" }) do
        check(type(Views[name]) == "function", "Views." .. name .. " is there")
    end
    local names = {}
    for _, doc in ipairs(world.ns.viewDocs) do names[#names + 1] = doc.name end
    is(table.concat(names, " "), "Chat BarStack SettingsPage MinimapButton", "each View is documented, in the toc's order")

    -- strict options
    raises(function() Views.Chat{ owner = "Garrison", color = "red" } end, "no option color", "an unknown option raises")
    raises(function() Views.Chat{} end, "owner is needed", "a missing one raises")
    raises(function() Views.Chat{ owner = 7 } end, "owner is a string, not a number", "one of the wrong type raises")
    raises(function() Views.Chat("Garrison") end, "give it a table of options", "options are a table")
    local ok, err = pcall(function() Views.Chat{ owner = "Garrison", size = 12 } end)
    check(not ok and tostring(err):find("test_views.lua", 1, true) ~= nil, "the error points at the caller's line: " .. tostring(err))
    raises(function() Views.BarStack{ owner = "Garrison", layout = function() return {} end, sample = "yes" } end,
        "sample is a function|nil, not a string", "an optional option of the wrong type raises")

    -- a View object
    local before = framesNow(world)
    local chat = Views.Chat{ owner = "Garrison" }
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return {} end }
    local page = Views.SettingsPage{ owner = "Garrison" }
    local button = Views.MinimapButton{ owner = "Garrison", state = function() return {} end, onClick = function() end,
        lines = {} }
    is(framesNow(world), before, "making Views makes no frame")
    check(next(stack) == nil and next(page) == nil, "a View object holds nothing that can be listed (its frames are out of reach)")
    raises(function() stack.frame = 1 end, "read-only", "a View object takes no writes")
    raises(function() stack.Show({}) end, "with a colon", "a method called with a dot says so")
    raises(function() return getmetatable(stack).__index end, "attempt to index", "its metatable cannot be read")
    check(button ~= nil and chat ~= nil, "every View is made")

    -- Chat
    chat:Say("ready")
    chat:Line("a detail")
    is(world.printed[#world.printed - 1], "|cff55ff55Garrison|r ready", "Chat:Say writes the owner's name in ChatPrefix's colour")
    is(world.printed[#world.printed], "  a detail", "Chat:Line writes an indented line")
end

--------------------------------------------------------------------------------
-- The component tokens hold what Garrison 0.3.1 drew by hand, so moving it onto the Views changed nothing on the
-- screen (regenerating UI.md would bless any value; this would not)
--------------------------------------------------------------------------------

do
    local _, _, store = boot()
    local COLOURS = {
        BarGround = { 0.04, 0.04, 0.06, 0.92 }, BarLabel = { 0.94, 0.94, 0.97, 1 }, BarValue = { 1, 1, 1, 1 },
        BarValueBound = { 0.77, 0.78, 0.83, 1 }, BarWords = { 0.89, 0.81, 0.56, 1 }, BarHeaderCount = { 0.56, 0.58, 0.65, 1 },
        BarHandle = { 0.2, 0.2, 0.3, 0.85 }, BorderSteel = { 0.17, 0.19, 0.25, 0.9 }, Trough = { 0.05, 0.06, 0.12, 1 },
        StateGloss = { 1, 1, 1, 0.10 }, FactionAlliance = { 0.25, 0.50, 1, 1 }, FactionHorde = { 0.90, 0.25, 0.20, 1 },
        FactionNeutral = { 0.85, 0.70, 0.30, 1 }, FactionUnknown = { 0.50, 0.50, 0.56, 1 }, ChatPrefix = { 0x55 / 255, 1, 0x55 / 255, 1 },
    }
    for name, want in pairs(COLOURS) do
        local c = store[name]
        local ok = true
        for i = 1, 4 do ok = ok and math.abs(c[i] - want[i]) < 1e-9 end
        check(ok, name .. " is Garrison 0.3.1's colour")
    end
    local NUMBERS = {
        BarHeightSm = 12, BarHeight = 14, BarHeightLg = 18, BarGap = 3, IconSizeXs = 14, BarHeaderTint = 0.45,
        BarFillFull = 1, BarFillStrong = 0.75, BarFillSoft = 0.45, BarFillIndeterminate = 0.15, BarSparkMin = 0.002,
        BarSparkMax = 0.998, BarSparkWidth = 5, BarSparkHeight = 18, BarSparkWidthPlain = 12, BarSparkHeightPlain = 22,
        BarInsetLeft = 1, BarInsetRight = 2, BarInsetTop = 1, BarInsetBottom = 2, BarGlossInsetLeft = 2,
        BarGlossInsetRight = 3, BarGlossInsetTop = 2, BarGlossHeight = 1, BarIconInset = 5, BarTextInset = 6,
        BarTextInsetIcon = 23, BarWordsInset = 2, BarLevelRow = 1, BarLevelFill = 1, BarLevelOverlay = 3,
        BarSublayerFace = 1, BarSublayerGloss = 1, BarSublayerSpark = 2, BarSublayerIcon = 3, BarStackWidth = 240,
        BarStackScale = 1, BarStackX = 0, BarStackY = -190, BarStackHandleHeight = 14, SliderWidth = 260,
        ButtonWidthLg = 160, MinimapLevel = 8, MinimapPressDip = 1, MinimapButtonSize = 31, MinimapBackgroundSize = 24,
        MinimapIconSize = 20, MinimapBorderSize = 50, MinimapRimOffset = 5, MinimapSquareInset = 10, MinimapAngleGarrison = 20,
        MarginPage = 16, RhythmTitleSubtitle = 4, RhythmHeadingControl = 6, RhythmCheckbox = 2, Gap = 8, GapLg = 16,
        RhythmLabelSlider = 4, CheckboxSize = 24, ControlHeight = 22, SliderHeight = 20, SliderHolderHeight = 26,
    }
    for name, want in pairs(NUMBERS) do is(store[name], want, name .. " is Garrison 0.3.1's") end
    local STRINGS = { BarStackPoint = "TOP", StrataBase = "MEDIUM", BlendAdd = "ADD", MaskWrap = "CLAMPTOBLACKADDITIVE",
        GlyphAtMost = "\226\137\164", GlyphAtMostPlain = "<", OutlineThick = "THICKOUTLINE" }
    for name, want in pairs(STRINGS) do is(store[name], want, name .. " is Garrison 0.3.1's") end
    check(store.SliderScale.min == 0.5 and store.SliderScale.max == 2 and store.SliderScale.step == 0.05,
        "SliderScale is the old size slider's range and step")
    check(store.SliderStackWidth.min == 160 and store.SliderStackWidth.max == 400 and store.SliderStackWidth.step == 10,
        "SliderStackWidth is the old width slider's")
    is(store.EdgeBevel.size .. "/" .. store.EdgeBevel.fileSize, "8/10", "the bars' edge: 8 for Swatch's bevel, 10 for the game's")
    is(store.TexturePoi.file, "Interface/Minimap/POIIcons", "the map's icon sheet")
    is(store.TextureMinimapBorder.file, "Interface\\Minimap\\MiniMap-TrackingBorder", "the minimap ring")
end

--------------------------------------------------------------------------------
-- BarStack
--------------------------------------------------------------------------------

local SAMPLE = {
    { key = "gate", kind = "timer", label = "Battle begins", side = "neutral", fraction = 0.6, text = "0:36" },
    { key = "h:losing", kind = "header", label = "Losing", text = "2", side = "horde" },
    { key = "sh", kind = "capture", label = "Stonehearth Graveyard", side = "horde", icon = 14, strong = true,
        fraction = 0.7, text = "1:30" },
    { key = "db", kind = "capture", label = "Dun Baldar South Bunker", side = "horde", icon = 12, strong = true,
        bound = true, fraction = 0.3, text = "3:31" },
    { key = "tp", kind = "capture", label = "Tower Point", side = "alliance", icon = 9, fraction = 0.5, text = "2:00" },
    { key = "fw", kind = "capture", label = "Frostwolf Graveyard", side = "alliance", icon = 4, indeterminate = true,
        text = "?" },
    { key = "buff", kind = "line", label = "NPC buff in 11:53", text = "2 stacks", side = "neutral" },
    { key = "score", kind = "score", label = "Score", side = "neutral", leftFraction = 0.4, rightFraction = 0.6,
        text = "400  600" },
    { key = "note", kind = "note", label = "Some data is hidden in this match", side = "neutral" },
}

local function rowsByKey(stack)
    local out = {}
    for _, r in ipairs(stack:Rows()) do out[r.key] = r end
    return out
end

do
    local world, Views, store = boot()
    local saved = {}
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return saved end }
    stack:Show(SAMPLE)
    is(#stack:Rows(), 0, "nothing is drawn before Create")
    stack:Create()
    local frame = named(world, "GarrisonFrame")
    check(frame ~= nil, "Create makes the frame <owner>Frame")
    is(frame.template, store.TemplateBackdrop, "made with the backdrop template")
    is(W.last(frame, "SetFrameStrata")[1], store.StrataBase, "in the base strata")
    -- the layout, from the tokens
    is(saved.point, "TOP", "an empty layout gets BarStackPoint")
    is(saved.rel, "TOP", "and the same point on the screen")
    is(saved.x, 0, "BarStackX")
    is(saved.y, -190, "BarStackY")
    is(saved.scale, 1, "BarStackScale")
    is(saved.width, 240, "BarStackWidth")
    is(saved.up, false, "rows hang down")
    is(saved.locked, true, "locked")
    local p = W.last(frame, "SetPoint")
    check(p[1] == "TOP" and p[2] == world.env.UIParent and p[3] == "TOP" and p[4] == 0 and p[5] == -190,
        "the frame sits where the layout says")
    local s = stack:State()
    check(s.created and s.locked and not s.mouse and not s.handleShown, "locked: no mouse, no handle")
    check(not frame.mouse, "the frame takes no mouse while locked")

    stack:Show(SAMPLE)
    local rows = stack:Rows()
    is(#rows, #SAMPLE, "a row per bar")
    for i, bar in ipairs(SAMPLE) do is(rows[i].key, bar.key, "row " .. i .. " is its bar's, in order") end
    local r = rowsByKey(stack)
    -- heights by kind
    is(r["h:losing"].height, 12, "a header is BarHeightSm high")
    is(r.buff.height, 14, "a line is BarHeight")
    is(r.note.height, 14, "a note is BarHeight")
    is(r.gate.height, 18, "a bar is BarHeightLg")
    check(not r["h:losing"].framed and not r.buff.framed and r.gate.framed and r.note.framed,
        "headers and lines are words only; the rest framed")
    -- fills
    is(r.gate.fillAlpha, 1, "a timer's fill is whole")
    is(r.gate.fillTone, "FactionNeutral", "in its side's colour")
    is(r.sh.fillAlpha, 0.75, "the enemy taking ours: BarFillStrong")
    is(r.sh.fillTone, "FactionHorde", "in the Horde's colour")
    is(r.tp.fillAlpha, 0.45, "our side taking one: BarFillSoft")
    is(r.fw.fillAlpha, 0.15, "a time not known: a dim fill")
    is(r.fw.fillValue, 1, "and a full one")
    is(r.score.fillTone, "FactionAlliance", "a two-sided bar: the Alliance from the left")
    is(r.score.fillValue, 0.4, "its left fraction")
    is(r.score.rightTone, "FactionHorde", "the Horde from the right")
    is(r.score.rightValue, 0.6, "its right fraction")
    check(r.note.fillValue == nil and not r.note.spark, "a note has no fill")
    check(r.gate.spark and r.sh.spark and not r.fw.spark and not r.score.spark, "a spark on a plain fill only")
    -- words
    is(r.db.text, "\226\137\164 3:31", "an upper limit has the at-most sign before it (Swatch's font)")
    check(r.db.bound and r.db.textColor == "BarValueBound", "and its time is a shade off white")
    is(r.sh.textColor, "BarValue", "a known time is white")
    is(r.sh.labelColor, "BarLabel", "a name is BarLabel")
    is(r.note.labelColor, "BarWords", "a note is in BarWords")
    is(r.buff.textColor, "BarWords", "a line is in BarWords")
    is(r["h:losing"].labelColor, "FactionHorde", "a header is in its side's colour")
    is(r["h:losing"].textColor, "BarHeaderCount", "its count muted")
    is(r.sh.label, "Stonehearth Graveyard", "the name as drawn")
    -- icons
    check(r.sh.icon and r.sh.icon[1] == 0.014 and r.sh.icon[2] == 0.015, "a capture's icon is its crop of the map's sheet")
    check(r.gate.icon == nil and r.score.icon == nil, "only captures have icons")
    local cropped = world.all("texture", function(o) return o.calls.SetTexCoord ~= nil end)
    local onSheet = 0
    for _, t in ipairs(cropped) do
        if W.last(t, "SetTexture")[1] == "Interface/Minimap/POIIcons" then onSheet = onSheet + 1 end
    end
    check(#cropped > 0 and onSheet == #cropped, "every icon is a crop of the game's own icon sheet (TexturePoi)")

    -- the drawn objects: the header's colour lightened toward white, the spark and the fills' colours
    local fontStrings = world.all("fontstring", function(o) return o.calls.SetText and o.text == "Losing" end)
    local header = fontStrings[#fontStrings]
    local c = W.last(header, "SetTextColor")
    near(c[1], 0.90 * 0.55 + 0.45, "a header's red, mixed toward white by BarHeaderTint")
    near(c[2], 0.25 * 0.55 + 0.45, "its green")
    local bars = world.all("StatusBar")
    local colours = {}
    for _, b in ipairs(bars) do
        local col = W.last(b, "SetStatusBarColor")
        if col and b.shown then colours[#colours + 1] = col end
    end
    check(#colours >= 6, "the shown fills are coloured (" .. #colours .. ")")
    local sparks = world.all("texture", function(o) return o.calls.SetBlendMode ~= nil end)
    check(#sparks > 0 and W.last(sparks[1], "SetBlendMode")[1] == "ADD", "the spark adds light")
    is(W.last(sparks[1], "SetSize")[1], 5, "Swatch's glint is BarSparkWidth wide")

    -- label placement: past the icon when there is one
    local labels = world.all("fontstring", function(o) return o.text == "Stonehearth Graveyard" end)
    local placed = labels[#labels].points
    is(placed[1][4], 23, "a name sits BarTextInsetIcon from the left beside an icon")
    labels = world.all("fontstring", function(o) return o.text == "Battle begins" end)
    is(labels[#labels].points[1][4], 6, "and BarTextInset without one")

    -- stacking down, then up; the clamp takes the rows in
    local h = 0
    for _, row in ipairs(stack:Rows()) do h = h + row.height + 3 end
    s = stack:State()
    is(s.clamp.bottom, -h, "hanging down, the bottom clamp edge widens by the rows (negative)")
    is(s.clamp.top, 0, "and the top stays")
    stack:SetUp(true)
    s = stack:State()
    is(s.clamp.top, h, "growing up, the top edge widens (positive)")
    is(saved.up, true, "SetUp is saved")
    stack:SetUp(false)

    -- pooling
    local count = framesNow(world)
    stack:Show(SAMPLE)
    stack:Show(SAMPLE)
    is(framesNow(world), count, "drawing again reuses the rows")
    stack:Show({ SAMPLE[1] })
    is(#stack:Rows(), 1, "fewer bars, fewer rows")
    stack:Hide()
    is(#stack:Rows(), 0, "Hide takes them all down")

    -- unlocking, dragging, sizing
    stack:SetLocked(false)
    s = stack:State()
    check(not s.locked and s.mouse and s.handleShown and frame.mouse, "unlocked: a handle and the mouse")
    is(saved.locked, false, "SetLocked is saved")
    frame.savedPoint = { "BOTTOMLEFT", nil, "BOTTOMLEFT", 120, 80 }
    frame.scripts.OnDragStop(frame)
    check(saved.point == "BOTTOMLEFT" and saved.rel == "BOTTOMLEFT" and saved.x == 120 and saved.y == 80,
        "a drag saves where it was left")
    stack:SetScale(2)
    check(saved.scale == 2 and saved.x == 60 and saved.y == 40, "a new size keeps the stack where it was on the screen")
    stack:SetScale(9)
    is(saved.scale, 2, "a size is kept within SliderScale's range")
    stack:SetWidth(170)
    is(saved.width, 170, "SetWidth is saved")
    is(stack:Width(), 170, "and read back")
    stack:SetWidth(5000)
    is(saved.width, 400, "a width is kept within SliderStackWidth's range")

    -- a layout put right: wrong types, out of range, not a number
    saved.scale, saved.width, saved.x, saved.point, saved.up = "big", 9999, 0 / 0, 7, "yes"
    stack:Layout()
    check(saved.scale == 1 and saved.width == 400 and saved.x == 0 and saved.point == "TOP" and saved.up == false,
        "a hand-edited layout is put right in place")

    -- bars that are not data raise
    raises(function() stack:Show({ { key = "a", kind = "timer", color = "red" } }) end, "has no field color",
        "a bar with a field of how it looks raises")
    raises(function() stack:Show({ { key = "a", kind = "timer", fraction = "half" } }) end, "fraction is a number",
        "a field of the wrong type raises")
    raises(function() stack:Show({ { key = "a", kind = "pie" } }) end, "no kind pie", "a kind that is not there raises")
end

-- What is drawn, as the stub game recorded the calls (not only what Rows() reports of itself)
do
    local world, Views, store = boot()
    local saved = {}
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return saved end }
    stack:Create()
    stack:Show(SAMPLE)
    local container = named(world, "GarrisonFrame")
    local function colour(call, name, alpha, what)
        local c = store[name]
        check(call ~= nil, what .. " is set")
        if not call then return end
        near(call[1], c[1], what .. ": " .. name .. "'s red")
        near(call[2], c[2], what .. ": green")
        near(call[3], c[3], what .. ": blue")
        if alpha then near(call[4], alpha, what .. ": alpha") end
    end
    -- a drawn row by its name: its frame, its edge, its two fills, its spark
    local function parts(label)
        local found = world.all("fontstring", function(o) return o.text == label end)
        local fs = found[#found]
        local row, overlay = fs.parent, nil
        if row.parent ~= container then overlay, row = row, row.parent end
        local bars = world.all("StatusBar", function(o) return o.parent == row end)
        local spark = overlay and world.all("texture", function(o) return o.parent == overlay and o.calls.SetBlendMode end)[1]
        return { label = fs, row = row, overlay = overlay, fill = bars[1], right = bars[2], spark = spark }
    end

    -- the stack's frame and its handle
    check(W.last(container, "SetClampedToScreen")[1] == true and W.last(container, "SetMovable")[1] == true,
        "the stack is kept on the screen and can be moved")
    container.scripts.OnDragStart(container)
    is(W.count(container, "StartMoving"), 1, "a drag moves it")
    local handle = world.all("Frame", function(o) return o.parent == container and o.calls.SetAllPoints end)[1]
    local hb = W.last(handle, "SetBackdrop")[1]
    check(hb.bgFile == store.TextureTooltipBackground.file and hb.edgeFile == store.EdgeTooltipSm.file and hb.edgeSize == 10,
        "the handle: the tooltip's ground and small edge (BackdropHandle)")
    colour(W.last(handle, "SetBackdropColor"), "BarHandle", nil, "the handle's ground")
    check(#world.all("fontstring", function(o) return o.parent == handle and o.text == "Garrison - drag to move" end) == 1,
        "the handle says whose it is and what to do")

    -- a framed row: its ground, its edge, its words' colours
    local sh = parts("Stonehearth Graveyard")
    local ground = W.last(sh.row, "SetBackdrop")[1]
    check(ground.bgFile == store.TextureTooltipBackground.file and ground.edgeFile == nil, "a row's ground, with no edge")
    colour(W.last(sh.row, "SetBackdropColor"), "BarGround", store.BarGround[4], "a row's ground")
    local edge = W.last(sh.overlay, "SetBackdrop")[1]
    check(edge.edgeFile ~= nil and edge.edgeSize == 8 and edge.bgFile == nil, "its edge, above the fill: Swatch's bevel at 8")
    colour(W.last(sh.overlay, "SetBackdropBorderColor"), "BorderSteel", store.BorderSteel[4], "the edge")
    colour(W.last(sh.label, "SetTextColor"), "BarLabel", nil, "a bar's name")
    is(sh.row.width, 240, "a row is as wide as the layout")
    stack:SetWidth(300)
    is(sh.row.width, 300, "and follows a new width at once, before the next draw")
    stack:SetWidth(240)
    check(W.last(sh.label, "SetWordWrap")[1] == false, "its words do not wrap")
    -- its fill and spark
    colour(W.last(sh.fill, "SetStatusBarColor"), "FactionHorde", 0.75, "the enemy taking ours")
    is(sh.fill.value, 0.7, "the fill is its fraction")
    check(sh.fill.shown and not sh.right.shown, "one fill, the right half hidden")
    check(sh.spark.shown, "a spark at the fill's edge")
    colour(W.last(sh.spark, "SetVertexColor"), "FactionHorde", nil, "the spark")
    local sp = W.last(sh.spark, "SetPoint")
    check(sp[1] == "CENTER" and sp[2] == sh.fill.edge and sp[3] == "RIGHT", "on the fill's leading edge")
    local tp = parts("Tower Point")
    colour(W.last(tp.fill, "SetStatusBarColor"), "FactionAlliance", 0.45, "our side taking one")
    colour(W.last(parts("Frostwolf Graveyard").fill, "SetStatusBarColor"), "FactionAlliance", 0.15, "a time not known")
    colour(W.last(parts("Battle begins").fill, "SetStatusBarColor"), "FactionNeutral", 1, "a timer")
    local db = parts("Dun Baldar South Bunker")
    local texts = world.all("fontstring", function(o) return o.parent == db.overlay and o ~= db.label end)
    colour(W.last(texts[1], "SetTextColor"), "BarValueBound", nil, "an upper limit's time")
    -- the two-sided bar
    local score = parts("Score")
    colour(W.last(score.fill, "SetStatusBarColor"), "FactionAlliance", 1, "the left half")
    colour(W.last(score.right, "SetStatusBarColor"), "FactionHorde", 1, "the right half")
    check(score.fill.value == 0.4 and score.right.value == 0.6, "each half its fraction")
    is(W.last(score.right, "SetReverseFill")[1], true, "the right half grows leftwards")
    local function anchored(o, point, to, rel)
        for _, p in ipairs(o.points or {}) do if p[1] == point and p[2] == to and p[3] == rel then return true end end
        return false
    end
    check(anchored(score.fill, "TOPRIGHT", score.row, "TOP") and anchored(score.right, "TOPLEFT", score.row, "TOP"),
        "the halves meet in the middle")
    check(not score.spark.shown, "and have no spark")
    -- rows of words: no ground, no edge; nothing takes the mouse
    local header = parts("Losing")
    check(header.overlay == nil and W.count(header.row, "SetBackdrop") == 0, "a header has no frame")
    check(W.count(parts("NPC buff in 11:53").row, "SetBackdrop") == 0, "nor a line")
    local mouse = 0
    for _, o in ipairs(world.created) do
        if o ~= container and o.calls.EnableMouse and W.last(o, "EnableMouse")[1] then mouse = mouse + 1 end
    end
    is(mouse, 0, "no row takes the mouse")
    -- fewer bars: the rest are hidden
    stack:Show({ SAMPLE[1] })
    is(#world.all("Frame", function(o) return o.parent == container and o.template and o.shown and o ~= handle end), 1,
        "fewer bars: the rows left over are hidden")
    check(not header.row.shown, "the rows of words too")
    -- the spark's thresholds
    local function sparkAt(fraction)
        stack:Show({ { key = "t", kind = "timer", label = "T", side = "neutral", fraction = fraction } })
        return parts("T").spark.shown
    end
    check(not sparkAt(0.999) and not sparkAt(0.001) and sparkAt(0.5), "no spark at an empty or full fill")
end

-- errors point at the line that made them
do
    local _, Views = boot()
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return {} end }
    stack:Create()
    local ok, err = pcall(function() stack:Show({ { key = "a", kind = "timer", color = "red" } }) end)
    check(not ok and tostring(err):find("test_views.lua", 1, true), "a bad bar is the caller's line: " .. tostring(err))
    local page = Views.SettingsPage{ owner = "Garrison" }
    ok, err = pcall(function() page:Heading(7) end)
    check(not ok and tostring(err):find("test_views.lua", 1, true), "a bad heading is the caller's line: " .. tostring(err))
    ok, err = pcall(function() page:Check{ text = "x", get = print, set = print, size = 2 } end)
    check(not ok and tostring(err):find("test_views.lua", 1, true), "a bad option is the caller's line: " .. tostring(err))
end

-- a saved point that is no anchor is put right
do
    local _, Views = boot()
    local saved = { point = "MIDDLE", rel = "SIDEWAYS" }
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return saved end }
    stack:Create()
    check(saved.point == "TOP" and saved.rel == "TOP", "a point that is no anchor goes back to BarStackPoint")
end

-- icons the game will not give: no call, a secret, an index it does not know
do
    local world, Views = boot()
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return {} end }
    stack:Create()
    stack:Show({
        { key = "secret", kind = "capture", label = "A", side = "horde", icon = 13, fraction = 0.5 },
        { key = "unknown", kind = "capture", label = "B", side = "horde", icon = 0, fraction = 0.5 },
    })
    local r = rowsByKey(stack)
    check(r.secret.icon == nil, "a secret crop: no icon")
    check(r.unknown.icon == nil, "a crop of no size: no icon")
    world.env.C_Minimap = nil
    stack:Show({ { key = "none", kind = "capture", label = "C", side = "horde", icon = 4, fraction = 0.5 } })
    check(rowsByKey(stack).none.icon == nil, "no C_Minimap: no icon")
end

-- the game's own media (Swatch's files not known yet: a restart): the plain sign, the plain spark and gloss
do
    local world, Views = boot({ knownFiles = false })
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return {} end }
    stack:Create()
    stack:Show({ SAMPLE[4] })
    is(stack:Rows()[1].text, "< 3:31", "without Swatch's font, the at-most sign is a plain <")
    local sparks = world.all("texture", function(o) return o.calls.SetBlendMode ~= nil end)
    is(W.last(sparks[1], "SetSize")[1], 12, "the game's spark is BarSparkWidthPlain wide")
    local gloss = world.all("texture", function(o) return o.calls.SetColorTexture ~= nil and o.calls.SetHeight ~= nil end)
    check(#gloss == 1, "the gloss is a line of light when Swatch's sheen is not there")
    local edges = world.all("Frame", function(o) return o.calls.SetBackdrop and W.last(o, "SetBackdrop")[1].edgeFile end)
    check(#edges > 0 and W.last(edges[1], "SetBackdrop")[1].edgeSize == 10, "the game's edge at its own size")
end

-- Atelier: the parts declared once per owner, every framed row's parts bound, the studio's sample built
do
    local declared, bound, templates = {}, {}, {}
    local atelier = {
        Declare = function(owner, key, spec) declared[#declared + 1] = { owner, key, spec } end,
        Bind = function(owner, key, object) bound[#bound + 1] = { owner, key, object } end,
        Template = function(owner, key, spec) templates[#templates + 1] = { owner, key, spec } end,
    }
    local _, Views = boot({ globals = { Atelier = atelier } })
    local stack = Views.BarStack{ owner = "Garrison", layout = function() return {} end,
        sample = function() return SAMPLE end }
    is(#declared, 7, "seven parts are declared")
    local keys = {}
    for _, d in ipairs(declared) do
        keys[#keys + 1] = d[2]
        check(d[1] == "Garrison" and d[3].area == "Garrison -> Bars", d[2] .. " is the owner's, in its area")
    end
    is(table.concat(keys, " "), "fill face border gloss spark label text", "the same keys as before, so saved looks survive")
    is(declared[1][3].kind, "StatusBar", "the fill is a StatusBar")
    is(declared[3][3].type, "boxEdge", "the border a box edge")
    stack:Create()
    stack:Show(SAMPLE)
    local framed = 0
    for _, bar in ipairs(SAMPLE) do if bar.kind ~= "header" and bar.kind ~= "line" then framed = framed + 1 end end
    is(#bound, framed * 8, "each framed row binds its seven parts, and its right half to the fill")
    local fills = 0
    for _, b in ipairs(bound) do if b[2] == "fill" then fills = fills + 1 end end
    is(fills, framed * 2, "the fill twice a row")
    is(#templates, 1, "one studio template")
    is(templates[1][3].label, "Garrison: bars", "named for the owner")
    local before = #bound
    local parent = W.newObject("Frame")
    parent.level = 0
    local sample = templates[1][3].build(parent)
    check(sample ~= nil and sample.width == 240 and sample.height > 0, "the template builds a stack at BarStackWidth")
    is(#bound - before, framed * 8, "whose rows are bound too")
end

--------------------------------------------------------------------------------
-- SettingsPage
--------------------------------------------------------------------------------

local function settingsApi(log)
    return {
        RegisterCanvasLayoutCategory = function(panel, name)
            log.panel, log.name = panel, name
            return { GetID = function() return 42 end }
        end,
        RegisterAddOnCategory = function(category) log.category = category end,
        OpenToCategory = function(id) log.opened = id end,
    }
end

do
    local _, Views = boot()
    local page = Views.SettingsPage{ owner = "Garrison" }
    page:Heading("Bars")
    is(page:Register(), false, "no Settings panel: Register says so")
    is(page:IsRegistered(), false, "and the page is not registered")
end

do
    local log, values = {}, { lock = true, scale = 1, defaults = 0 }
    local world, Views = boot({ globals = { Settings = settingsApi(log), MinimalSliderWithSteppersMixin = {
        Label = { Right = 2 }, Event = { OnValueChanged = "OnValueChanged" } },
        CreateFont = function(name) local f = W.newObject("font"); f.name = name; return f end } })
    local page = Views.SettingsPage{ owner = "Garrison", subtitle = "Small bars.",
        onDefault = function() values.defaults = values.defaults + 1; values.lock = true end }
    raises(function() page:Check{ text = "x", get = print, set = print, size = 2 } end, "no option size",
        "a control's unknown option raises")
    raises(function() page:Check{ text = "x", get = print } end, "set is needed", "a missing setter raises")
    raises(function() page:Slider{ label = "x", preset = "Huge", get = print, set = print } end, "no token SliderHuge",
        "a slider preset that is not there raises")
    page:Heading("Layout")
    page:Check{ text = "Lock the position", tooltip = "Locked, nothing moves.",
        get = function() return values.lock end, set = function(on) values.lock = on end }
    page:Slider{ label = "Size", preset = "Scale", get = function() return values.scale end,
        set = function(v) values.scale = v end }
    page:Button{ text = "Show sample bars", tooltipTitle = "Sample bars", tooltip = "Made-up bars.",
        onClick = function() values.clicked = true end }
    local items = page:Items()
    is(#items, 4, "Items lists what is on the page")
    is(items[2].kind .. ":" .. items[2].text, "check:Lock the position", "as handed over")
    is(items[3].preset, "Scale", "a slider by its preset")
    is(framesNow(world), 1, "nothing is built before Register (Swatch's own event frame only)")

    check(page:Register(), "Register adds the page")
    is(log.name, "Garrison", "under the owner's name")
    is(log.panel.name, "GarrisonSettingsPanel", "the panel is <owner>SettingsPanel")
    raises(function() page:Heading("Late") end, "before it is registered", "nothing can be added once it is built")
    local strings = world.all("fontstring", function(o) return o.text == "Garrison" end)
    check(#strings == 1 and W.last(strings[1], "SetFont") ~= nil, "the title is in a Type style (UI.Font)")
    local check1 = world.all("CheckButton")[1]
    is(check1.template, "UICheckButtonTemplate", "the checkbox is the game's template (TemplateCheck)")
    is(check1.Text.text, "Lock the position", "its label")
    check(W.last(check1.Text, "SetFont") ~= nil, "set in a Type style")
    -- the gaps: the first control under a heading is RhythmHeadingControl below it
    is(check1.points[1][5], -6, "a heading to its first control: RhythmHeadingControl")
    check(check1.hooks.OnEnter ~= nil, "it has a tooltip")
    -- refresh and click
    log.panel.scripts.OnShow(log.panel)
    is(check1.checked, true, "showing the page reads every getter")
    check1.checked = false
    check1.scripts.OnClick(check1)
    is(values.lock, false, "a click calls the setter with the new state")
    -- the slider: the client's own, its change snapped to the step
    local slider = world.all("Frame", function(o) return o.template == "MinimalSliderWithSteppersTemplate" end)[1]
    check(slider ~= nil, "the slider is the Settings panel's own template")
    local init = W.last(slider, "Init")
    check(init[1] == 0.5 and init[3] == 2 and init[4] == 30, "from SliderScale's range, in its steps")
    is(init[5][2](0.75), "75%", "its label from the preset's format")
    local callback = W.last(slider, "RegisterCallback")[2]
    callback(nil, 0.73)
    is(values.scale, 0.75, "a moved slider gives its value snapped to the step")
    page:Refresh()
    is(slider.Slider.value, 0.75, "Refresh moves the slider to the getter's value")
    -- defaults, open, the button
    values.lock = false
    log.panel.OnDefault()
    check(values.defaults == 1 and check1.checked == true, "Defaults calls the owner's, then reads every getter again")
    page:Open()
    is(log.opened, 42, "Open opens the Settings panel at the page")
    local button = world.all("Button")[1]
    button.scripts.OnClick(button)
    check(values.clicked, "the button calls onClick")
    is(button.template, "UIPanelButtonTemplate", "the game's button (TemplateButton)")
    is(W.last(button, "SetNormalFontObject")[1].name, "SwatchFontButton", "its words in TypeButton, as the button's own font")
    is(W.last(button, "SetHighlightFontObject")[1].name, "SwatchFontButtonHighlight", "TypeButtonHighlight under the pointer")
    is(W.last(button, "SetDisabledFontObject")[1].name, "SwatchFontButtonDisabled", "TypeButtonDisabled when off")
end

-- the older slider, where the client lacks the new one
do
    local log, values = {}, { width = 240 }
    local world, Views = boot({ globals = { Settings = settingsApi(log) } })
    local create = world.env.CreateFrame
    world.env.CreateFrame = function(kind, name, parent, template)
        if template == "MinimalSliderWithSteppersTemplate" then error("no such template") end
        return create(kind, name, parent, template)
    end
    local page = Views.SettingsPage{ owner = "Garrison" }
    page:Slider{ label = "Width", preset = "StackWidth", get = function() return values.width end,
        set = function(v) values.width = v end }
    page:Register()
    local plain = world.all("Slider")[1]
    check(plain ~= nil and plain.template == "OptionsSliderTemplate", "the older slider (TemplateSliderPlain)")
    is(W.last(plain, "SetValueStep")[1], 10, "stepping by SliderStackWidth's step")
    plain.scripts.OnValueChanged(plain, 263)
    is(values.width, 260, "its change snapped to the step")
end

--------------------------------------------------------------------------------
-- MinimapButton
--------------------------------------------------------------------------------

do
    local _, Views = boot()
    raises(function() Views.MinimapButton{ owner = "Nobody", state = print, onClick = print, lines = {} } end,
        "no token MinimapAngleNobody", "an owner with no place on the rim raises")
    raises(function() Views.MinimapButton{ owner = "Garrison", state = print, onClick = print, lines = { 3 } } end,
        "line 1 is not words", "tooltip lines are words")
end

do
    local saved = {}
    local clicks = {}
    local world, Views = boot({ cursor = { 100, 150 } })
    local button = Views.MinimapButton{ owner = "Garrison", state = function() return saved end,
        onClick = function(b) clicks[#clicks + 1] = b end, lines = { "Left-click: settings" } }
    button:Create()
    local frame = named(world, "GarrisonMinimapButton")
    check(frame ~= nil and frame.parent == world.env.Minimap, "Create makes <owner>MinimapButton on the minimap")
    check(frame.width == 31 and W.last(frame, "SetFrameLevel")[1] == 8, "MinimapButtonSize, MinimapLevel")
    check(W.last(frame, "RegisterForDrag") ~= nil, "it can be dragged")
    local p = W.last(frame, "SetPoint")
    near(p[4], math.cos(math.rad(20)) * 75, "it starts at MinimapAngleGarrison, MinimapRimOffset outside the rim (x)")
    near(p[5], math.sin(math.rad(20)) * 75, "(y)")
    check(saved.angle == nil, "the place to start from is not written to the saved table")
    -- the icon is the owner's, masked round
    local icon = world.all("texture", function(o) return o.calls.AddMaskTexture ~= nil end)[1]
    is(W.last(icon, "SetTexture")[1], "Interface\\AddOns\\Garrison\\Media\\Garrison", "the owner's icon (MinimapIconPath)")
    -- press dip
    frame.scripts.OnMouseDown(frame)
    local dip = W.last(icon, "SetPoint")
    check(dip[1] == "CENTER" and dip[2] == 1 and dip[3] == -1, "pressed, the icon dips MinimapPressDip")
    frame.scripts.OnMouseUp(frame)
    -- click and tooltip
    frame.scripts.OnClick(frame, "LeftButton")
    is(clicks[1], "LeftButton", "a click goes to onClick with its button")
    frame.scripts.OnEnter(frame)
    local tip = world.env.GameTooltip
    is(W.last(tip, "SetText")[1], "Garrison", "the tooltip's title is the owner")
    is(tip.calls.AddLine[1][1], "Left-click: settings", "then its lines")
    is(W.last(tip, "AddLine")[1], "Drag: move round the minimap", "then how to move it")
    is(W.count(tip, "Show"), 1, "shown once")
    -- drag round the rim
    frame.scripts.OnDragStart(frame)
    frame.scripts.OnUpdate(frame, 0.1)
    near(saved.angle, 90, "a drag writes the angle the pointer is at")
    frame.scripts.OnDragStop(frame)
    check(frame.scripts.OnUpdate == nil, "and stops following it when let go")
    -- hide and show
    button:SetShown(false)
    check(saved.hide == true and not frame.shown and not button:IsShown(), "SetShown(false) hides it and keeps the choice")
    button:SetShown(true)
    check(saved.hide == false and frame.shown, "and back")
    saved.angle, saved.hide = nil, false
    button:Refresh()
    near(W.last(frame, "SetPoint")[4], math.cos(math.rad(20)) * 75, "Refresh puts it back at its place")
end

-- a square minimap: along the edge
do
    local saved = { angle = 30 }
    local world, Views = boot({ globals = { GetMinimapShape = function() return "SQUARE" end } })
    local button = Views.MinimapButton{ owner = "Garrison", state = function() return saved end, onClick = print,
        lines = {} }
    button:Create()
    local p = W.last(named(world, "GarrisonMinimapButton"), "SetPoint")
    local diagonal = math.sqrt(2 * 75 * 75) - 10
    near(p[4], 75, "on a square minimap it runs along the edge: clamped to it across")
    near(p[5], math.sin(math.rad(30)) * diagonal, "and along the diagonal's reach up")
end

-- Brassware takes it, or refuses
do
    local registered, shownCalls = {}, {}
    local brassware = {
        Register = function(id, spec) registered[#registered + 1] = { id, spec }; return true end,
        SetShown = function(id, on) shownCalls[#shownCalls + 1] = { id, on } end,
    }
    local saved = { angle = 33 }
    local world, Views = boot({ globals = { Brassware = brassware } })
    local button = Views.MinimapButton{ owner = "Garrison", state = function() return saved end, onClick = print,
        lines = { "Left-click: settings" } }
    button:Create()
    check(#registered == 1 and registered[1][1] == "Garrison", "with Brassware, the button is registered with it")
    is(registered[1][2].icon, "Interface\\AddOns\\Garrison\\Media\\Garrison", "with the owner's icon")
    check(named(world, "GarrisonMinimapButton") == nil, "and no rim button is made")
    check(button:IsGrouped(), "it is grouped")
    local tip = W.newObject("tooltip")
    registered[1][2].tooltip(tip)
    is(W.last(tip, "AddLine")[1], "Left-click: settings", "in the flyout, no line about dragging")
    button:SetShown(false)
    check(shownCalls[#shownCalls][1] == "Garrison" and shownCalls[#shownCalls][2] == false, "hiding goes to Brassware")
    is(saved.angle, 33, "the saved angle is left alone while grouped")

    local refusing = { Register = function() return false end, SetShown = function() end }
    local world2, Views2 = boot({ globals = { Brassware = refusing } })
    local alone = Views2.MinimapButton{ owner = "Garrison", state = function() return {} end, onClick = print, lines = {} }
    alone:Create()
    check(named(world2, "GarrisonMinimapButton") ~= nil and not alone:IsGrouped(), "refused, it is on the rim")
end

print(passed .. " passed, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
