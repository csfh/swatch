-- ViewPage: Views.SettingsPage, an addon's page in the game's Settings panel (Options > AddOns > <owner>). The addon says
-- what is on it, in order, with a getter and a setter for each control; the View lays it out with the Gaps section's
-- rhythm and the Type styles, and builds it when it is registered.
--
--   local page = Swatch.Views.SettingsPage{ owner = "Garrison", subtitle = "...", onDefault = function() ... end }
--   page:Heading("Bars")
--   page:Check{ text = "Lock the position", tooltip = "...", get = function() ... end, set = function(on) ... end }
--   page:Slider{ label = "Size", preset = "Scale", get = ..., set = function(value) ... end }   (snapped to its step)
--   page:Button{ text = "Show sample bars", tooltipTitle = "Sample bars", tooltip = "...", onClick = function() end }
--   page:Register()      at login: builds the page and adds it to the Settings panel (false when the client has none)
--   page:Open()          page:Refresh()      (every control reads its getter again)
--
-- The controls are the game's own templates (TemplateCheck, TemplateButton, TemplateSlider); their words are set in the
-- Type styles, their art is the game's. A slider's preset is a Slider* token (SliderScale, SliderStackWidth): its range,
-- step and label.

local _, ns = ...
ns = ns or {}
local UI = ns.UI
local kit = ns.viewKit

local CHECK = {
    { "text", "string", true, "the label" },
    { "tooltip", "string|nil", false, "what it does, in its tooltip" },
    { "get", "function", true, "returns whether it is on" },
    { "set", "function", true, "called with true or false when it is clicked" },
}
local SLIDER = {
    { "label", "string", true, "the words above it" },
    { "preset", "string", true, "its range, step and label: a Slider* token's short name (\"Scale\", \"StackWidth\")" },
    { "get", "function", true, "returns its value" },
    { "set", "function", true, "called with the new value, snapped to the step" },
}
local BUTTON = {
    { "text", "string", true, "its words" },
    { "tooltipTitle", "string|nil", false, "its tooltip's title" },
    { "tooltip", "string|nil", false, "what it does, in its tooltip" },
    { "onClick", "function", true, "called when it is clicked" },
}

-- The space above an item, by what comes before it: the Gaps section's rhythm of a settings page.
local function gapBefore(kind, before)
    if kind == "heading" then return UI.GapLg end
    if before == "heading" then return UI.RhythmHeadingControl end
    if kind == "check" and before == "check" then return UI.RhythmCheckbox end
    if kind == "button" then return UI.GapLg end
    return UI.Gap
end

-- The slider the Settings panel itself uses; if this client lacks it, the older one. onChange(value) is called when the
-- user moves it, never when :Set moves it.
local function slider(parent, preset, onChange)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(UI.SliderWidth, UI.SliderHolderHeight)
    local quiet = false
    local function label(value) return UI.Format(preset, value) end
    local ok, s = pcall(CreateFrame, "Frame", nil, holder, UI.TemplateSlider)
    if ok and s and s.Init then
        s:SetPoint("LEFT")
        s:SetPoint("RIGHT")
        s:SetHeight(UI.SliderHeight)
        local mixin = MinimalSliderWithSteppersMixin
        local right = mixin and mixin.Label and mixin.Label.Right
        s:Init(preset.min, preset.min, preset.max, UI.Round((preset.max - preset.min) / preset.step, 1),
            right and { [right] = label } or nil)
        local event = mixin and mixin.Event
        if event and s.RegisterCallback then
            s:RegisterCallback(event.OnValueChanged, function(_, value)
                if not quiet then onChange(value) end
            end, holder)
        end
        function holder.Set(_, value)
            quiet = true
            s.Slider:SetValue(value)
            if s.FormatValue then s:FormatValue(value) end
            quiet = false
        end
    else
        local plain = CreateFrame("Slider", nil, holder, UI.TemplateSliderPlain)
        plain:SetPoint("LEFT")
        plain:SetPoint("RIGHT")
        plain:SetMinMaxValues(preset.min, preset.max)
        plain:SetValueStep(preset.step)
        plain:SetObeyStepOnDrag(true)
        for _, words in ipairs({ plain.Text, plain.Low, plain.High }) do
            if words then
                UI.Font(words, "Hint")
                words:SetText("")
            end
        end
        plain:SetScript("OnValueChanged", function(_, value)
            if not quiet then onChange(value) end
        end)
        function holder.Set(_, value)
            quiet = true
            plain:SetValue(value)
            quiet = false
        end
    end
    return holder
end

local function build(state)
    local panel = CreateFrame("Frame", state.owner .. "SettingsPanel")
    panel:Hide()
    state.panel = panel

    local title = panel:CreateFontString(nil, UI.LayerArtwork)
    UI.Font(title, "Title")
    title:SetPoint("TOPLEFT", UI.MarginPage, -UI.MarginPage)
    title:SetText(state.owner)
    local anchor = title
    if state.subtitle then
        local sub = panel:CreateFontString(nil, UI.LayerArtwork)
        UI.Font(sub, "Subtitle")
        sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -UI.RhythmTitleSubtitle)
        sub:SetText(state.subtitle)
        anchor = sub
    end

    local before
    local refreshers = {}
    for _, item in ipairs(state.items) do
        local gap = gapBefore(item.kind, before)
        if item.kind == "heading" then
            local h = panel:CreateFontString(nil, UI.LayerArtwork)
            UI.Font(h, "Heading")
            h:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
            h:SetText(item.text)
            anchor = h
        elseif item.kind == "check" then
            local c = CreateFrame("CheckButton", nil, panel, UI.TemplateCheck)
            c:SetSize(UI.CheckboxSize, UI.CheckboxSize)
            c:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
            if c.Text then
                UI.Font(c.Text, "Label")
                c.Text:SetText(item.text)
            end
            kit.tooltip(c, item.text, item.tooltip)
            c:SetScript("OnClick", function(self) item.set(self:GetChecked() and true or false) end)
            refreshers[#refreshers + 1] = function() c:SetChecked(item.get() and true or false) end
            anchor = c
        elseif item.kind == "slider" then
            local label = panel:CreateFontString(nil, UI.LayerArtwork)
            UI.Font(label, "Label")
            label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
            label:SetText(item.label)
            local preset = item.presetToken
            local holder = slider(panel, preset, function(value) item.set(UI.Round(value, preset.step)) end)
            holder:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -UI.RhythmLabelSlider)
            refreshers[#refreshers + 1] = function() holder:Set(item.get()) end
            anchor = holder
        elseif item.kind == "button" then
            local b = CreateFrame("Button", nil, panel, UI.TemplateButton)
            b:SetSize(UI.ButtonWidthLg, UI.ControlHeight)
            b:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
            b:SetText(item.text)
            -- (a button sets its words' font from these on every change of state, so they are the button's, not its
            -- font string's)
            local normal, lit, off = UI.FontObject("Button"), UI.FontObject("ButtonHighlight"), UI.FontObject("ButtonDisabled")
            if normal and b.SetNormalFontObject then
                b:SetNormalFontObject(normal)
                b:SetHighlightFontObject(lit)
                b:SetDisabledFontObject(off)
            end
            kit.tooltip(b, item.tooltipTitle, item.tooltip)
            b:SetScript("OnClick", function() item.onClick() end)
            anchor = b
        end
        before = item.kind
    end

    local function refresh() for _, fn in ipairs(refreshers) do fn() end end
    state.refresh = refresh
    panel.OnRefresh = refresh
    panel.OnCommit = function() end
    panel.OnDefault = function()
        if state.onDefault then state.onDefault() end
        refresh()
    end
    panel:SetScript("OnShow", refresh)
end

local function add(state, item)
    -- (level 4: add, the method, the method's tail call, the addon's line)
    if state.panel then error("Swatch.Views.SettingsPage: add to the page before it is registered", 4) end
    state.items[#state.items + 1] = item
end

-- A copy of an item's spec (Items()): what the addon handed over, its functions too.
local function spec(item)
    local out = {}
    for k, v in pairs(item) do if k ~= "presetToken" then out[k] = v end end
    return out
end

kit.define("SettingsPage", {
    about = "an addon's page in the game's Settings panel: a title, a subtitle, then headings, checkboxes, sliders and " ..
        "buttons in order, each control with a getter and a setter",
    options = {
        { "owner", "string", true, "the addon's name: the page's title and its name in the Settings panel" },
        { "subtitle", "string|nil", false, "a line under the title" },
        { "onDefault", "function|nil", false, "called by the panel's Defaults button, before the controls read again" },
    },
    methods = {
        { "Heading", "(text)", "a heading over the controls after it", function(state, text)
            if type(text) ~= "string" then error("Swatch.Views.SettingsPage: a heading is words", 3) end
            add(state, { kind = "heading", text = text })
        end },
        { "Check", "{ text, tooltip, get, set }", "a checkbox", function(state, opts)
            local problem = kit.problem("Swatch.Views.SettingsPage:Check", opts, CHECK)
            if problem then error(problem, 3) end
            add(state, { kind = "check", text = opts.text, tooltip = opts.tooltip, get = opts.get, set = opts.set })
        end, CHECK },
        { "Slider", "{ label, preset, get, set }", "a slider with steppers, its label above it", function(state, opts)
            local problem = kit.problem("Swatch.Views.SettingsPage:Slider", opts, SLIDER)
            if problem then error(problem, 3) end
            local presetToken = UI["Slider" .. opts.preset] -- (raises when there is no such preset)
            add(state, { kind = "slider", label = opts.label, preset = opts.preset, presetToken = presetToken,
                get = opts.get, set = opts.set })
        end, SLIDER },
        { "Button", "{ text, tooltipTitle, tooltip, onClick }", "a button", function(state, opts)
            local problem = kit.problem("Swatch.Views.SettingsPage:Button", opts, BUTTON)
            if problem then error(problem, 3) end
            add(state, { kind = "button", text = opts.text, tooltipTitle = opts.tooltipTitle, tooltip = opts.tooltip,
                onClick = opts.onClick })
        end, BUTTON },
        { "Register", "()", "builds the page and adds it to the Settings panel; false when the client has none",
            function(state)
                if state.category then return true end
                if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
                    return false
                end
                build(state)
                state.category = Settings.RegisterCanvasLayoutCategory(state.panel, state.owner)
                Settings.RegisterAddOnCategory(state.category)
                return true
            end },
        { "Open", "()", "opens the Settings panel at this page", function(state)
            if state.category and Settings and Settings.OpenToCategory then
                Settings.OpenToCategory(state.category:GetID())
            end
        end },
        { "Refresh", "()", "every control reads its getter again", function(state)
            if state.refresh then state.refresh() end
        end },
        { "IsRegistered", "()", "whether the page is in the Settings panel", function(state)
            return state.category ~= nil
        end },
        { "Items", "()", "what is on the page, in order, as the addon handed it over: { kind, text, label, preset, " ..
            "tooltip, tooltipTitle, get, set, onClick }", function(state)
            local out = {}
            for i, item in ipairs(state.items) do out[i] = spec(item) end
            return out
        end },
    },
    new = function(state, opts)
        state.owner, state.subtitle, state.onDefault = opts.owner, opts.subtitle, opts.onDefault
        state.items = {}
    end,
})
