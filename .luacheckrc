-- Lint settings for Swatch: `luacheck src tools` from the repository root.
-- The client runs Lua 5.1, so the lua51 standard library is the base.
std = "lua51"

-- Long lines are kept whole: the comments here explain the game's behaviour and wrap by hand.
max_line_length = false

-- The vendored libraries (LibStub, CallbackHandler-1.0, LibSharedMedia-3.0) are third-party code, copied in
-- unchanged, so they are not linted here.
exclude_files = { "src/Libs/" }

-- Written by Swatch itself: its SavedVariables table (SwatchDB, see Swatch.toc), and the slash command it registers.
globals = {
    "SwatchDB",
    "SLASH_SWATCH1",
    "SlashCmdList.SWATCH",
}

-- The WoW API it reads. Named frames (SwatchGallery, SwatchMinimapButton) also become globals on the client, so
-- they are listed too. GetMinimapShape is not in the Forever UI source; Minimap.lua guards its use.
read_globals = {
    "LibStub",
    "C_UIFileAsset",
    -- read by UIKit.lua's helpers (each only inside a function, and each optional)
    "C_ClassColor",
    "CreateColor",
    "CreateFont",
    "ITEM_QUALITY_COLORS",
    "RAID_CLASS_COLORS",
    "STANDARD_TEXT_FONT",
    "CreateFrame",
    "GetCursorPosition",
    "GetMinimapShape",
    -- read by the Views (View*.lua), each only inside a function
    "C_Minimap",
    "Settings",
    "MinimalSliderWithSteppersMixin",
    "issecretvalue",
    "issecrettable",
    "canaccesstable",
    "GameTooltip",
    "Minimap",
    "UIParent",
    "UISpecialFrames",
    "SlashCmdList",
    "SwatchGallery",
    "SwatchMinimapButton",
}
