-- -------------------------------------------------------------------------
-- ShillenLua - Lib/locale.lua
-- Localization system - loads translations from JSON files
-- -------------------------------------------------------------------------

local locale = {}

-- Current language
locale.current_lang = "en"

-- Translation cache
locale.translations = {}

-- Default fallback strings (English)
locale.fallback = {}

-- =========================================================================
-- Supported Languages (CJK supported with Noto Sans font)
-- =========================================================================

local supported_languages = {
    ["en"] = true,
    ["pl"] = true,
    ["de"] = true,
    ["fr"] = true,
    ["es"] = true,
    ["ru"] = true,
    ["pt"] = true,
    ["it"] = true,
    ["ko"] = true,  -- Korean
    ["zh"] = true   -- Chinese
}

-- Check if language is supported
local function is_language_supported(lang)
    return supported_languages[lang] == true
end

-- =========================================================================
-- JSON Parser (simple implementation for Lua)
-- =========================================================================

local function parse_json(str)
    if not str or str == "" then return nil end
    
    -- Try using game's JSON parser if available
    if json and json.decode then
        local ok, result = pcall(json.decode, str)
        if ok then return result end
    end
    
    -- Simple JSON parser fallback
    local result = {}
    
    -- Remove whitespace and newlines
    str = str:gsub("^%s*{", "{"):gsub("}%s*$", "}")
    
    -- Match key-value pairs
    for key, value in str:gmatch('"([^"]+)"%s*:%s*"([^"]*)"') do
        result[key] = value
    end
    
    -- Also match nested objects (one level deep)
    for section, content in str:gmatch('"([^"]+)"%s*:%s*{([^}]*)}') do
        result[section] = {}
        for key, value in content:gmatch('"([^"]+)"%s*:%s*"([^"]*)"') do
            result[section][key] = value
        end
    end
    
    return result
end

-- =========================================================================
-- File Operations
-- =========================================================================

local function read_file(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*all")
    file:close()
    return content
end

local function write_file(path, content)
    local file = io.open(path, "w")
    if not file then return false end
    file:write(content)
    file:close()
    return true
end

local function file_exists(path)
    local file = io.open(path, "r")
    if file then
        file:close()
        return true
    end
    return false
end

-- =========================================================================
-- Config Save/Load
-- =========================================================================

local CONFIG_FILE = "ShillenLua/config.txt"

-- Save current language to config file
function locale.save_config()
    local content = "language=" .. locale.current_lang
    if write_file(CONFIG_FILE, content) then
        return true
    end
    return false
end

-- Load language from config file
function locale.load_config()
    local content = read_file(CONFIG_FILE)
    if not content then return nil end
    
    -- Parse simple key=value format
    local lang = content:match("language=(%w+)")
    return lang
end

-- =========================================================================
-- Localization Functions
-- =========================================================================

-- Get the translations folder path
function locale.get_translations_path()
    return "ShillenLua/Translations/"
end

-- Load a translation file
function locale.load_language(lang, save)
    -- Check if language is supported (font compatibility)
    if not is_language_supported(lang) then
        if notify then
            notify.push("Locale", "Language not supported: " .. lang, 2000)
        end
        return false
    end
    
    local path = locale.get_translations_path() .. lang .. ".json"
    
    -- Try to read the file
    local content = read_file(path)
    if not content then
        if notify then
            notify.push("Locale", "Failed to load: " .. lang .. ".json", 2000)
        end
        return false
    end
    
    -- Parse JSON
    local translations = parse_json(content)
    if not translations then
        if notify then
            notify.push("Locale", "Failed to parse: " .. lang .. ".json", 2000)
        end
        return false
    end
    
    locale.translations = translations
    locale.current_lang = lang
    
    -- Save to config if requested (default true)
    if save ~= false then
        locale.save_config()
    end
    
    return true
end

-- Get a translated string
-- Usage: locale.get("tabs.self") or locale.get("buttons.apply")
function locale.get(key, default)
    -- Split key by dots for nested access
    local parts = {}
    for part in key:gmatch("[^.]+") do
        table.insert(parts, part)
    end
    
    -- Try to find in current translations
    local value = locale.translations
    for _, part in ipairs(parts) do
        if type(value) == "table" and value[part] then
            value = value[part]
        else
            value = nil
            break
        end
    end
    
    if value and type(value) == "string" then
        return value
    end
    
    -- Try fallback
    value = locale.fallback
    for _, part in ipairs(parts) do
        if type(value) == "table" and value[part] then
            value = value[part]
        else
            value = nil
            break
        end
    end
    
    if value and type(value) == "string" then
        return value
    end
    
    -- Return default or key
    return default or key
end

-- Shorthand function
function locale.t(key, default)
    return locale.get(key, default)
end

-- Initialize with default language
function locale.init(lang)
    -- Try to load saved language from config first
    local saved_lang = locale.load_config()
    if saved_lang then
        -- Validate saved language is supported (font compatibility)
        if is_language_supported(saved_lang) then
            lang = saved_lang
        else
            -- Unsupported language (e.g. ko, zh) - reset to English
            lang = "en"
            locale.save_config() -- Save English as new default
        end
    else
        lang = lang or "en"
    end
    
    -- Ensure language is supported
    if not is_language_supported(lang) then
        lang = "en"
    end
    
    -- Load fallback English first
    local en_path = locale.get_translations_path() .. "en.json"
    if file_exists(en_path) then
        local content = read_file(en_path)
        if content then
            locale.fallback = parse_json(content) or {}
        end
    end
    
    -- Load requested language (don't save again if loaded from config)
    if lang ~= "en" then
        locale.load_language(lang, saved_lang == nil) -- Only save if not loaded from config
    else
        locale.translations = locale.fallback
        locale.current_lang = "en"
    end
end

-- Get list of available languages (CJK hidden from UI but supported in code)
function locale.get_available_languages()
    local languages = {}
    
    -- Languages visible in UI (ko and zh are hidden but still supported programmatically)
    local common_langs = {"en", "pl", "de", "fr", "es", "ru", "pt", "it"}
    
    for _, lang in ipairs(common_langs) do
        local path = locale.get_translations_path() .. lang .. ".json"
        if file_exists(path) and is_language_supported(lang) then
            table.insert(languages, lang)
        end
    end
    
    return languages
end

-- Set default fallback strings (called if no JSON file exists)
function locale.set_fallback(translations)
    locale.fallback = translations
end

return locale
