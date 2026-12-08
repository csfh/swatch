-- Luacheck settings for Swatch: from the addon's root, `luacheck src`.
std = "lua51"
max_line_length = 120
exclude_files = { "src/Libs/" }

globals = {
    "Swatch", -- (the other addons use Swatch.Style)
    -- its line in the game's Addon Compartment (the TOC names these)
    "Swatch_OnAddonCompartmentClick", "Swatch_OnAddonCompartmentEnter", "Swatch_OnAddonCompartmentLeave",
}

read_globals = { "InCombatLockdown",
    "LibStub", "C_UIFileAsset",
    "CreateFrame", "Settings", "C_AddOns", "GameTooltip",
}
