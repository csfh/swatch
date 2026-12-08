-- Swatch: registers Fira Sans and Fira Mono, regular and bold, with LibSharedMedia-3.0, so any addon that lists
-- LibSharedMedia fonts offers them. The fonts are SIL OFL 1.1; the licences sit beside them in Media/Fonts.

local _, Swatch = ...
local LSM = LibStub("LibSharedMedia-3.0")

local FONT_PATH = "Interface\\AddOns\\Swatch\\Media\\Fonts\\"

-- Fira covers Latin, Cyrillic and Greek: flag it for western and Russian clients.
local LOCALES = LSM.LOCALE_BIT_western + LSM.LOCALE_BIT_ruRU

local FONTS = {
    { "Fira Sans",      "FiraSans-Regular.ttf" },
    { "Fira Sans Bold", "FiraSans-Bold.ttf" },
    { "Fira Mono",      "FiraMono-Regular.ttf" },
    { "Fira Mono Bold", "FiraMono-Bold.ttf" },
}

Swatch.FONTS = FONTS -- (the page lists them: Page.lua)

-- The client only learns about new files at a restart, not on /reload. A font it does not know yet is skipped
-- rather than registered with a path that draws nothing.
local isKnownFile = C_UIFileAsset and C_UIFileAsset.IsKnownFile

for _, font in ipairs(FONTS) do
    local name, file = font[1], font[2]
    local path = FONT_PATH .. file
    if not isKnownFile or isKnownFile(path) then
        LSM:Register(LSM.MediaType.FONT, name, path, LOCALES)
    end
end

-- The addons that depend on Swatch reach it by this global.
_G.Swatch = Swatch

local SHADOW_X, SHADOW_Y = 1, -1
local sans = LSM:Fetch(LSM.MediaType.FONT, "Fira Sans Bold", true)
local mono = LSM:Fetch(LSM.MediaType.FONT, "Fira Mono Bold", true)

-- A font string in Swatch's look: Fira Sans Bold (or, with `numbers`, Fira Mono Bold), outlined, with a black shadow
-- down and right. `size` is the game's own unless given. Where the client does not know the font's file yet, the
-- game's font stays, outlined and shadowed all the same. Nothing is done where the font string is so already (a
-- cooldown's countdown is restyled on every global cooldown).
function Swatch.Style(text, size, numbers)
    local now, nowSize, nowFlags = text:GetFont()
    local font, nowX, nowY = (numbers and mono or sans) or now, text:GetShadowOffset()
    size = size or nowSize
    if now == font and nowSize == size and nowFlags == "OUTLINE" and nowX == SHADOW_X and nowY == SHADOW_Y then
        return
    end
    text:SetFont(font, size, "OUTLINE")
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(SHADOW_X, SHADOW_Y)
end
