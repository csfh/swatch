-- ViewMinimap: Views.MinimapButton, an addon's button on the minimap's rim. Left-click does what the addon says; a drag
-- moves it round the rim. Where it sits and whether it shows are kept in a table the addon saves ({ hide, angle }); its
-- place to start from is the owner's MinimapAngle<owner> token, its icon Interface\AddOns\<owner>\Media\<owner>.
--
--   local button = Swatch.Views.MinimapButton{ owner = "Garrison", state = function() return GarrisonDB.minimap end,
--       onClick = function(mouseButton) ... end, lines = { "Left-click: settings" } }
--   button:Create()       at login (PLAYER_LOGIN), once the saved table is loaded
--   button:SetShown(on)   button:IsShown()   button:Refresh() (after a reset: the saved place and switch again)
--
-- Brassware (optional): when it is installed, the button is registered with it at Create and lives in its one minimap
-- button instead of on the rim. While grouped, the saved angle and the rim button are left alone, so removing Brassware
-- brings the rim button back where it was. It is looked up at Create, when every addon has loaded.

local _, ns = ...
ns = ns or {}
local UI = ns.UI
local kit = ns.viewKit

local function saved(state)
    local t = state.state()
    if type(t) ~= "table" then error("Swatch.Views.MinimapButton: state() gave no table") end
    return t
end

local function place(state)
    local angle = tonumber(saved(state).angle) or state.angle
    local half = Minimap:GetWidth() * UI.RatioHalf + UI.MinimapRimOffset
    local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
    local x, y = UI.RimPoint(angle, half, square)
    state.button:ClearAllPoints()
    state.button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function follow(state)
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    saved(state).angle = UI.RimAngle(cx / scale - mx, cy / scale - my)
    place(state)
end

-- What the tooltip says: the same on the rim and in Brassware's flyout.
local function fillTooltip(state, tip)
    local r, g, b = UI.RGB(UI.White)
    tip:SetText(state.owner)
    for _, line in ipairs(state.lines) do tip:AddLine(line, r, g, b) end
    if not state.grouped then tip:AddLine("Drag: move round the minimap", r, g, b) end
end

local function create(state)
    local button = CreateFrame("Button", state.owner .. "MinimapButton", Minimap)
    state.button = button
    button:SetSize(UI.MinimapButtonSize, UI.MinimapButtonSize)
    button:SetFrameStrata(UI.StrataBase)
    button:SetFrameLevel(UI.MinimapLevel)
    local highlight = UI.Media("MinimapHighlight")
    button:SetHighlightTexture(highlight)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")

    local background = button:CreateTexture(nil, UI.LayerBackground)
    background:SetSize(UI.MinimapBackgroundSize, UI.MinimapBackgroundSize)
    local disc = UI.Media("MinimapBackground")
    background:SetTexture(disc)
    background:SetPoint("CENTER")

    local icon = button:CreateTexture(nil, UI.LayerArtwork)
    icon:SetSize(UI.MinimapIconSize, UI.MinimapIconSize)
    icon:SetTexture(state.icon)
    icon:SetPoint("CENTER")
    local mask = button:CreateMaskTexture()
    local round = UI.Media(UI.RadiusFull)
    mask:SetTexture(round, UI.MaskWrap, UI.MaskWrap)
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)

    local border = button:CreateTexture(nil, UI.LayerOverlay)
    border:SetSize(UI.MinimapBorderSize, UI.MinimapBorderSize)
    local ring = UI.Media("MinimapBorder")
    border:SetTexture(ring)
    border:SetPoint("TOPLEFT")

    -- Pressed: the icon dips, as the game's own minimap buttons do.
    button:SetScript("OnMouseDown", function() icon:SetPoint("CENTER", UI.MinimapPressDip, -UI.MinimapPressDip) end)
    button:SetScript("OnMouseUp", function() icon:SetPoint("CENTER") end)

    button:SetScript("OnClick", function(_, mouseButton) state.onClick(mouseButton) end)

    button:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function() follow(state) end)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
        icon:SetPoint("CENTER")
    end)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, UI.AnchorTooltipMinimap)
        fillTooltip(state, GameTooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    place(state)
end

local function isShown(state) return not saved(state).hide end

-- The one place that shows or hides the button, wherever it lives.
local function setShown(state, on)
    on = on and true or false
    local group = rawget(_G, "Brassware")
    if state.grouped and group then group.SetShown(state.owner, on) elseif state.button then state.button:SetShown(on) end
end

-- Brassware, at login, when every addon has loaded, so load order does not matter.
local function join(state)
    local group = rawget(_G, "Brassware")
    if not (group and group.Register) then return false end
    state.grouped = group.Register(state.owner, { title = state.owner, icon = state.icon,
        onClick = function(mouseButton) state.onClick(mouseButton) end,
        tooltip = function(tip) fillTooltip(state, tip) end }) == true
    return state.grouped
end

kit.define("MinimapButton", {
    about = "an addon's button on the minimap's rim (or in Brassware's flyout): its icon, a click, a tooltip, dragged " ..
        "round the rim; where it sits and whether it shows are kept in a table the addon saves",
    options = {
        { "owner", "string", true, "the addon's name: the title, the icon (MinimapIconPath: the owner's own, in its " ..
            "Media folder), the place to start from (the token MinimapAngle<owner>) and the frame's name " ..
            "(<owner>MinimapButton)" },
        { "state", "function", true, "returns the saved table { hide, angle }, asked each time it is needed" },
        { "onClick", "function", true, "called with the mouse button when it is clicked" },
        { "lines", "table", true, "the tooltip's lines under the title (\"Left-click: settings\")" },
    },
    methods = {
        { "Create", "()", "at login: joins Brassware, or makes the button on the rim", function(state)
            if not Minimap or state.button or state.grouped then return end
            if join(state) then
                setShown(state, isShown(state))
                return
            end
            create(state)
            state.button:SetShown(isShown(state))
        end },
        { "SetShown", "(on)", "shows or hides it, wherever it lives, and keeps the choice", function(state, on)
            saved(state).hide = not on
            if on and not state.button and not state.grouped and Minimap then create(state) end
            setShown(state, on)
        end },
        { "IsShown", "()", "whether it is to show (the saved switch)", isShown },
        { "Refresh", "()", "after a reset: back to the saved place and switch", function(state)
            if state.button then place(state) end
            setShown(state, isShown(state))
        end },
        { "IsGrouped", "()", "whether Brassware holds it", function(state) return state.grouped == true end },
    },
    new = function(state, opts)
        local key = "MinimapAngle" .. opts.owner
        if not UI.Has(key) then error("Swatch.Views.MinimapButton: no token " .. key .. " (each owner has its place)", 3) end
        for i, line in ipairs(opts.lines) do
            if type(line) ~= "string" then error("Swatch.Views.MinimapButton: line " .. i .. " is not words", 3) end
        end
        state.owner, state.state, state.onClick = opts.owner, opts.state, opts.onClick
        state.lines = { unpack(opts.lines) }
        state.angle = UI[key]
        state.icon = UI.MinimapIconPath:format(opts.owner, opts.owner)
    end,
})
