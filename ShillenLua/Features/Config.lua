-- -------------------------------------------------------------------------
-- ShillenLua - Features/Config.lua
-- Configuration options including language selection
-- -------------------------------------------------------------------------

local Config = {}

local state = require("ShillenLua.UI.state")
local locale = require("ShillenLua.Lib.locale")

-- Shorthand for translations
local function t(key, default)
    return locale.t(key, default)
end

-- Available languages with display names
-- Note: Korean/Chinese hidden from UI but still supported in code
local languages = {
    { code = "en", name = "English" },
    { code = "pl", name = "Polski" },
    { code = "de", name = "Deutsch" },
    { code = "fr", name = "Francais" },
    { code = "es", name = "Espanol" },
    { code = "ru", name = "Russian" },
    { code = "pt", name = "Portugues" },
    { code = "it", name = "Italiano" }
    -- ko and zh are supported but hidden from dropdown
}

-- Get language names for dropdown
local function get_language_names()
    local names = {}
    for _, lang in ipairs(languages) do
        table.insert(names, lang.name)
    end
    return names
end

-- Get current language index
local function get_current_language_index()
    for i, lang in ipairs(languages) do
        if lang.code == locale.current_lang then
            return i
        end
    end
    return 1 -- Default to English
end

-- Validate and clamp index to valid range
local function validate_language_index(idx)
    if not idx or idx < 1 or idx > #languages then
        return 1 -- Default to first language (English)
    end
    return idx
end

-- =========================================================================
-- BUILD UI
-- =========================================================================

function Config.build_ui(ui)
    local configTab = ui.tab("config", t("tabs.config", "Config"), "ShillenLua/Icons/settings.png")
    
    -- Language Group
    local gLanguage = ui.group(configTab, t("config.language_group", "Language"))
    ui.label(gLanguage, t("config.language_desc", "Select menu language"), {r=150, g=150, b=150, a=255})
    
    -- Get valid language names and current index
    local language_names = get_language_names()
    local current_idx = validate_language_index(get_current_language_index())
    
    ui.dropdown(gLanguage, "language_select", t("config.language", "Language"), language_names, current_idx, function(opt)
        -- Validate option exists
        if not opt or opt == "" then return end
        
        for _, lang in ipairs(languages) do
            if lang.name == opt then
                -- Load language and save to config
                if locale.load_language(lang.code, true) then
                    if notify then 
                        notify.push(t("config.language", "Language"), t("config.language_changed", "Language changed to") .. " " .. lang.name, 2000) 
                    end
                end
                break
            end
        end
    end)
    
    ui.label(gLanguage, t("config.restart_note", "Restart menu to apply all changes"), {r=255, g=200, b=100, a=255})
    
    -- Info Group
    local gInfo = ui.group(configTab, t("config.info_group", "Information"))
    ui.label(gInfo, "ShillenLua v2.0.0", {r=100, g=200, b=255, a=255})
    ui.label(gInfo, t("config.modular_version", "Modular Version"), {r=150, g=150, b=150, a=255})
    ui.label(gInfo, t("config.press_t", "Press T to toggle menu"), {r=150, g=150, b=150, a=255})
    
    return configTab
end

-- No on_tick needed for config
function Config.on_tick()
end

return Config
