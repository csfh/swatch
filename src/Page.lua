-- Page: Swatch's page in the game's Settings, and its line in the Addon Compartment. The page shows each of the
-- fonts in its own face, under the name other addons list it by.

local _, Swatch = ...

-- A page in the game's Settings (Options > AddOns), drawn like the game's own: the title, the divider under it, then
-- short sections, each a gold heading over white text.
local page = CreateFrame("Frame")
page:Hide()

local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
title:SetPoint("TOPLEFT", 7, -22)
title:SetText("Swatch")

local divider = page:CreateTexture(nil, "ARTWORK")
divider:SetAtlas("Options_HorizontalDivider", true)
divider:SetPoint("TOP", 0, -50)

local last -- the lowest line so far

-- A line under the last (or under the divider), as wide as the page. `template` is one of the game's font objects.
local function Line(template, text, gap)
    local line = page:CreateFontString(nil, "ARTWORK", template)
    line:SetJustifyH("LEFT")
    if last then
        line:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -(gap or 4))
    else
        line:SetPoint("TOPLEFT", 7, -70)
    end
    line:SetPoint("RIGHT", page, "RIGHT", -24, 0)
    line:SetText(text)
    last = line
    return line
end

local SAMPLE = "The quick brown fox jumps over the lazy dog. 0123456789"
local SAMPLE_SIZE = 16

local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)

Line("GameFontHighlight", "These fonts are in every addon that lets you pick a font from LibSharedMedia.")
for _, font in ipairs(Swatch.FONTS or {}) do
    local name = font[1]
    Line("GameFontNormal", name, 18)
    local path = LSM and LSM:Fetch("font", name, true)
    if path then
        local sample = Line("GameFontHighlight", SAMPLE, 6)
        sample:SetFont(path, SAMPLE_SIZE, "")
    else
        Line("GameFontDisable", "Not found: the game sees a new font file only after a full restart.", 6)
    end
end

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(page, "Swatch")
    Settings.RegisterAddOnCategory(category)
end

--------------------------------------------------------------------------------
-- The line in the game's Addon Compartment (the TOC names these three): a click opens this page, hovering says what
-- the addon does (its Notes).
--------------------------------------------------------------------------------

-- The game will not open its Settings for an addon in combat (ShowUIPanel refuses and says an addon was blocked), so a
-- click in combat opens the page once combat ends.
local combatWait
local function openWhenFree(id)
    if not (InCombatLockdown and InCombatLockdown() == true) then return Settings.OpenToCategory(id) end
    if not combatWait then
        combatWait = CreateFrame("Frame")
        combatWait:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            if self.id then Settings.OpenToCategory(self.id) end
        end)
    end
    combatWait.id = id
    combatWait:RegisterEvent("PLAYER_REGEN_ENABLED")
    print("|cff55ff55Swatch|r settings open when combat ends")
end

function Swatch_OnAddonCompartmentClick()
    if category then openWhenFree(category:GetID()) end
end

function Swatch_OnAddonCompartmentEnter(addonName, button)
    local meta = C_AddOns and C_AddOns.GetAddOnMetadata
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(meta and meta(addonName, "Title") or addonName)
    local notes = meta and meta(addonName, "Notes")
    if notes then GameTooltip:AddLine(notes, 1, 1, 1, true) end
    GameTooltip:Show()
end

function Swatch_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
