-- The stub game Swatch's gallery and minimap tests share: every method is recorded; a few keep state the way the
-- game's widgets do. A copy of the idea in tally/tools/world.lua, trimmed to what Swatch needs (no addon loads
-- another's tools).
--   local W = dofile(here .. "/world.lua")
--   W.last(object, method), W.count(object, method), W.boot(config) -> a world with the addon loaded

local W = {}

-- LibSharedMedia's locale bits (src/Libs/LibSharedMedia-3.0), and bitwise and for them (Lua 5.1 has none)
W.LOCALE_BIT_western = 128
W.LOCALE_BIT_ruRU = 2
function W.band(a, b)
    local out, bit = 0, 1
    while bit <= math.min(a, b) do
        if a % (bit * 2) >= bit and b % (bit * 2) >= bit then out = out + bit end
        bit = bit * 2
    end
    return out
end

-- Every object made since the last boot, in order: the test counts what the gallery drew by looking through it.
W.created = {}

-- a template's named children (UICheckButtonTemplate's Text, MinimalSliderWithSteppersTemplate's Slider,
-- OptionsSliderTemplate's Text, Low and High): made when first read, as the template would have made them
local CHILDREN = { Text = true, Slider = true, Low = true, High = true }
local KINDS = { fontstring = "FontString", texture = "Texture", tooltip = "GameTooltip" }

function W.newObject(kind, parent)
    local o = { kind = kind, parent = parent, calls = {}, shown = true, scripts = {}, hooks = {}, width = 0, height = 0,
        level = 0, range = 0, scroll = 0 }
    W.created[#W.created + 1] = o
    return setmetatable(o, { __index = function(t, name)
        if CHILDREN[name] and rawget(t, "template") then
            local child = W.newObject("fontstring", t)
            rawset(t, name, child)
            return child
        end
        if name:find("^%l") then return nil end -- a field nobody set is nil, as on a real widget (only methods are capitalised)
        return function(_, ...)
            local list = rawget(t, "calls")
            list[name] = list[name] or {}
            list[name][#list[name] + 1] = { ... }
            local a, b = ...
            if name == "Show" then t.shown = true
            elseif name == "Hide" then t.shown = false
            elseif name == "IsShown" then return t.shown
            elseif name == "SetShown" then t.shown = a and true or false
            elseif name == "SetScript" then t.scripts[a] = b
            elseif name == "GetScript" then return t.scripts[a]
            elseif name == "HookScript" then t.hooks[a] = b
            elseif name == "GetObjectType" then return KINDS[t.kind] or t.kind
            elseif name == "SetChecked" then t.checked = a and true or false
            elseif name == "GetChecked" then return t.checked
            elseif name == "SetEnabled" then t.enabled = a and true or false
            elseif name == "EnableMouse" then t.mouse = a and true or false
            elseif name == "SetFrameLevel" then t.level = a
            elseif name == "GetFrameLevel" then return t.level
            elseif name == "SetHeight" then t.height = a
            elseif name == "GetHeight" then return t.height
            elseif name == "SetSize" then t.width, t.height = a, b
            elseif name == "SetWidth" then t.width = a
            elseif name == "SetScale" then t.scale = a
            elseif name == "SetPoint" then t.points = t.points or {}; t.points[#t.points + 1] = { ... }
            elseif name == "ClearAllPoints" then t.points = {}
            elseif name == "GetPoint" then
                local p = t.savedPoint
                if p then return p[1], p[2], p[3], p[4], p[5] end
                return "CENTER", nil, "CENTER", 0, 0
            elseif name == "SetTexture" then return true
            elseif name == "GetStatusBarTexture" then
                local edge = rawget(t, "edge") or W.newObject("texture", t)
                rawset(t, "edge", edge)
                return edge
            elseif name == "SetText" then t.text = a
            elseif name == "GetText" then return t.text
            elseif name == "SetValue" then t.value = a
            elseif name == "GetValue" then return t.value
            elseif name == "GetWidth" then return t.width
            elseif name == "SetVerticalScroll" then t.scroll = a
            elseif name == "GetVerticalScroll" then return t.scroll
            elseif name == "GetVerticalScrollRange" then return t.range
            elseif name == "CreateTexture" or name == "CreateFontString" or name == "CreateMaskTexture" then
                return W.newObject(name == "CreateFontString" and "fontstring" or "texture", t)
            end
        end
    end })
end

function W.last(object, name) local list = object.calls[name]; return list and list[#list] end
function W.count(object, name) return object.calls[name] and #object.calls[name] or 0 end

-- config: what the game says. Returns the world: fire(event, ...), boot(), and the stub's pieces (env, ns, frames,
-- created, printed, db).
--   config.db          the saved variable SwatchDB as the game loads it (nil = a first run)
--   config.knownFiles  false = the client knows none of Swatch's files, so Swatch.lua registers nothing
--   config.cursor      { x, y } for GetCursorPosition
--   config.localeMask  the client's locale bit, LibSharedMedia's LOCALE_MASK (default western; ruRU: W.LOCALE_BIT_ruRU)
--   config.globals     more of the game, by name (CreateFont, CreateColor, C_ClassColor ...)
function W.boot(config, addon)
    config = config or {}
    W.created = {}
    local newObject = W.newObject
    local frames, printed, registered = {}, {}, {}
    local LSM = {
        MediaType = { FONT = "font", STATUSBAR = "statusbar", BACKGROUND = "background", BORDER = "border" },
        LOCALE_BIT_western = W.LOCALE_BIT_western, LOCALE_BIT_ruRU = W.LOCALE_BIT_ruRU,
        -- (true when registered, false when refused: a font whose locales share no bit with the client's, as the real one)
        Register = function(_, kind, name, path, locales)
            if kind == "font" and locales and W.band(locales, config.localeMask or W.LOCALE_BIT_western) == 0 then
                return false
            end
            registered[#registered + 1] = { kind, name, path }
            return true
        end,
    }
    local env = {
        type = type, pairs = pairs, ipairs = ipairs, pcall = pcall, tostring = tostring, tonumber = tonumber,
        string = string, math = math, table = table, select = select, setmetatable = setmetatable, rawget = rawget,
        unpack = unpack or table.unpack, error = error, next = next, rawset = rawset,
        LibStub = function() return LSM end,
        STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF",
        UIParent = newObject("uiparent"), UISpecialFrames = {},
        CreateFrame = function(kind, name, parent, template)
            local frame = newObject(kind, parent)
            frame.name, frame.template = name, template
            frames[#frames + 1] = frame
            return frame
        end,
        Minimap = newObject("minimap"),
        GetCursorPosition = function() return (config.cursor or { 0, 0 })[1], (config.cursor or { 0, 0 })[2] end,
        GameTooltip = newObject("tooltip"),
        SlashCmdList = {},
        print = function(...) printed[#printed + 1] = table.concat({ ... }, " ") end,
    }
    env.Minimap.width = 140
    env.Minimap.GetCenter = function() return 100, 100 end
    env.Minimap.GetEffectiveScale = function() return 1 end
    if config.knownFiles == false then
        env.C_UIFileAsset = { IsKnownFile = function() return false end }
    end
    for name, v in pairs(config.globals or {}) do env[name] = v end -- (what a test adds: CreateFont, CreateColor ...)
    env.SwatchDB = config.db
    env._G = env

    -- the addon's files, in the order its toc lists them (a line that is only a plain .lua name)
    local ns = {}
    local toc = assert(io.open(addon .. "Swatch.toc", "r"))
    for line in toc:lines() do
        local file = line:match("^([%w_]+%.lua)%s*$")
        if file then
            local chunk = assert(loadfile(addon .. file))
            setfenv(chunk, env)
            chunk("Swatch", ns)
        end
    end
    toc:close()

    local world = { env = env, ns = ns, frames = frames, created = W.created, printed = printed, lsm = registered }
    function world.fire(event, ...) frames[1].scripts.OnEvent(frames[1], event, ...) end
    function world.boot() world.fire("PLAYER_LOGIN") end
    function world.named(name)
        for _, frame in ipairs(frames) do if frame.name == name then return frame end end
    end
    function world.all(kind, predicate)
        local out = {}
        for _, o in ipairs(world.created) do
            if o.kind == kind and (not predicate or predicate(o)) then out[#out + 1] = o end
        end
        return out
    end
    return world
end

return W
