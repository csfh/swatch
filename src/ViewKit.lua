-- ViewKit: what the Views share, and the first View, Chat. A View is one of Swatch's components (Swatch.Views): an
-- addon hands it data, words and callbacks, and the View does all the drawing, every size, colour, font and file in it
-- a Swatch.UI token (tools/test_views_lint.lua fails on any other value). The addon keeps its models and controllers and
-- never touches a frame of the View's.
--
--   local Views = Swatch.Views
--   local chat = Views.Chat{ owner = "Garrison" }      chat:Say("ready")
--
-- Every View is made the same way:
--   - its options are checked against its schema: an unknown option, a missing one or one of the wrong type raises, naming
--     it, where the addon wrote it. There are no style options: a View takes what a thing is, never how it looks.
--   - it is an object of methods (call them with a colon). Its frames live in a table of this file's, and no method or
--     callback hands one out; the addon reads what a View shows through the View's own accessors (BarStack:Rows(), ...).
--     (A few frames have names the game makes globals of, <owner>Frame and the like; brassware/scripts/tests/test_mvc.lua
--     stops an addon calling anything on a global's frame.)
--   - making one draws nothing and makes no frame: a View makes its frames when asked (Create, Register, Show), so it
--     can be made while the addon loads.
--   - with an owner, a View offers its parts to Atelier (the restyler) on the owner's behalf, as "@<owner>/<key>".
--
-- Inside Swatch: kit.define(name, spec) makes a View, and the docs it is given (ns.viewDocs) are printed into UI.md by
-- tools/make_ui_md.lua and read by the lints, which allow an addon only the methods documented here.

local _, ns = ...
ns = ns or {}
local UI = ns.UI

local kit = {}
ns.viewKit = kit

local docs = {} -- { { name, about, options = { { key, type, required, about } }, methods = { { name, args, about } } } }
ns.viewDocs = docs

local private = setmetatable({}, { __mode = "k" }) -- a View object -> its state (frames and all)

local function readOnly(name) return function(_, key) error(name .. " is read-only (" .. tostring(key) .. ")", 2) end end

-- What is wrong with `opts` against a schema ({ { key, type, needed, about } }; a type may be "string|nil" and the like),
-- or nil. `where` names the call. The caller raises it, at the level of whoever called it.
function kit.problem(where, opts, schema)
    if type(opts) ~= "table" then return where .. ": give it a table of options" end
    local known = {}
    for _, field in ipairs(schema) do known[(unpack(field))] = true end
    for key in pairs(opts) do
        if not known[key] then return where .. ": no option " .. tostring(key) end
    end
    for _, field in ipairs(schema) do
        local key, kind, needed = unpack(field)
        local v = opts[key]
        if v == nil then
            if needed then return where .. ": " .. key .. " is needed" end
        elseif not (("|" .. kind .. "|"):find("|" .. type(v) .. "|", 1, true)) then
            return where .. ": " .. key .. " is a " .. kind .. ", not a " .. type(v)
        end
    end
end

-- Makes a View: Swatch.Views[name](opts) checks the options, makes the object and hands it with its own state table to
-- spec.new(state, opts). spec = { about, options = schema, methods = { { name, args, about, fn(state, ...), schema } },
-- new }: a method that takes a table of options names its schema last, so the docs and the lints know its options.
function kit.define(name, spec)
    local entry = { name = name, about = spec.about, options = spec.options, methods = {} }
    local methods = {}
    for _, m in ipairs(spec.methods) do
        local method, args, about, fn, schema = unpack(m)
        methods[method] = function(self, ...)
            local state = private[self]
            if not state then error("Swatch.Views." .. name .. ": call " .. method .. " with a colon (view:" .. method .. ")", 2) end
            return fn(state, ...)
        end
        entry.methods[#entry.methods + 1] = { name = method, args = args, about = about, options = schema }
    end
    local meta = { __index = methods, __newindex = readOnly("a Swatch.Views." .. name), __metatable = false }
    ns.viewStore[name] = function(opts)
        local problem = kit.problem("Swatch.Views." .. name, opts, spec.options)
        if problem then error(problem, 2) end
        local object = setmetatable({}, meta)
        local state = { view = object }
        private[object] = state
        spec.new(state, opts)
        return object
    end
    docs[#docs + 1] = entry
end

-- A value the client will not let an addon read: a secret number or string, or a table that may not be looked inside.
function kit.secret(value)
    if issecretvalue and issecretvalue(value) then return true end
    if type(value) == "table" then
        if issecrettable and issecrettable(value) then return true end
        if canaccesstable and not canaccesstable(value) then return true end
    end
    return false
end

-- A tooltip for a frame of ours: its title, then the text in white, wrapped. Nothing when there is no text.
function kit.tooltip(frame, title, text)
    if not text or text == "" then return end
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, UI.AnchorTooltip)
        if title then GameTooltip:SetText(title) end
        local r, g, b = UI.RGB(UI.White)
        GameTooltip:AddLine(text, r, g, b, true)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Atelier, the restyler, when it is installed. Looked up when asked, never at load: it loads after Swatch.
local function atelier()
    local api = rawget(_G, "Atelier")
    if type(api) == "table" then return api end
end
kit.atelier = atelier

-- Declares an item an owner's look can restyle, saved as "@<owner>/<key>". spec: { area, label, kind, type }.
function kit.declare(owner, key, spec)
    local api = atelier()
    if api and api.Declare then api.Declare(owner, key, spec) end
end

-- Binds a drawn object to the owner's item: a look's override then applies to it.
function kit.offer(owner, key, object)
    local api = atelier()
    if api and api.Bind then api.Bind(owner, key, object) end
end

--------------------------------------------------------------------------------
-- Chat: an addon's lines in the chat
--------------------------------------------------------------------------------

kit.define("Chat", {
    about = "an addon's lines in the chat frame: its name in the ChatPrefix colour, then the words",
    options = {
        { "owner", "string", true, "the addon's name, written before each line" },
    },
    methods = {
        { "Say", "(text)", "one line: the owner's name, then the text", function(state, text)
            print(UI.Wrap(state.owner, "ChatPrefix") .. " " .. tostring(text))
        end },
        { "Line", "(text)", "a line under the last one, indented, without the name", function(state, text)
            print(state.indent .. tostring(text))
        end },
    },
    new = function(state, opts)
        state.owner = opts.owner
        state.indent = "  "
    end,
})
