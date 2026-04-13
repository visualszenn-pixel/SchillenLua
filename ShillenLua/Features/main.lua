-- -------------------------------------------------------------------------
-- ShillenLua - Features/main.lua
-- Feature Manager - loads and coordinates all feature modules
-- Tab order: Info, Self, Heist, Spawner, Vehicle, Config
-- -------------------------------------------------------------------------

local features = {}

-- [Lua 5.4] <const> for performance
local pairs <const> = pairs
local ipairs <const> = ipairs
local pcall <const> = pcall
local tostring <const> = tostring

-- Try to load locale
local locale = nil
pcall(function() locale = require("ShillenLua.Lib.locale") end)

-- Shorthand for translations
local function t(key, default)
    if locale and locale.t then
        return locale.t(key, default)
    end
    return default
end

-- Module definitions (in tab order)
local modules = {
    self = { file = "Self", label = "Self", instance = nil },
    heist = { file = "Heist", label = "Heist", instance = nil },
    spawner = { file = "Spawner", label = "Spawner", instance = nil },
    vehicle = { file = "Vehicle", label = "Vehicle", instance = nil },
    config = { file = "Config", label = "Config", instance = nil }
}

-- Tab display order (matches original: Info, Self, Heist, Spawner, Vehicle, Config)
local tab_order = { "self", "heist", "spawner", "vehicle", "config" }

-- Module arrays for fast iteration
local modules_array = {}
local modules_count = 0
local on_tick_funcs = {}
local on_tick_count = 0

-- Dependencies
local ui = nil

-- Helper for errors
local function log_err(msg)
    if notify and notify.push then
        notify.push("Error", tostring(msg), 3000)
    end
end

-- Initialize single module
local function init_module(info)
    if type(info) ~= "table" then return end
    if type(info.instance) ~= "table" then return end
    if type(info.instance.init) == "function" then
        local ok, err = pcall(info.instance.init, ui)
        if not ok then
            log_err("Failed to init module " .. tostring(info.file) .. ": " .. tostring(err))
        end
    end
end

-- Build UI for single module
local function build_module_ui(info)
    if type(info) ~= "table" then return end
    if type(info.instance) ~= "table" then return end
    if type(info.instance.build_ui) == "function" then
        local ok, err = pcall(info.instance.build_ui, ui)
        if not ok then
            log_err("Failed to build UI for " .. tostring(info.file) .. ": " .. tostring(err))
        end
    end
end

-- -------------------------------------------------------------------------
-- Public API
-- -------------------------------------------------------------------------

-- Initialize all modules
function features.init(ui_lib)
    ui = ui_lib
    
    if not ui then
        log_err("Features: UI library not provided")
        return
    end
    
    -- Create Info tab FIRST (special tab with animated logo)
    ui.tab("info", t("tabs.info", "Info"), "ShillenLua/Icons/script.png")
    
    -- Load all feature modules
    local root_path = "ShillenLua.Features."
    
    for _, key in ipairs(tab_order) do
        local info = modules[key]
        if info then
            local path = root_path .. info.file
            local status, mod = pcall(require, path)
            
            if status and mod then
                info.instance = mod
                init_module(info)
            else
                log_err("Failed to load module: " .. info.file .. " | " .. tostring(mod))
            end
        end
    end
    
    -- Build UI for all modules (in tab order)
    for _, key in ipairs(tab_order) do
        local info = modules[key]
        if info and info.instance then
            build_module_ui(info)
        end
    end
    
    -- Cache modules for fast iteration
    modules_count = 0
    for _, key in ipairs(tab_order) do
        local info = modules[key]
        if info and info.instance then
            modules_count = modules_count + 1
            modules_array[modules_count] = info
        end
    end
    
    -- Cache on_tick handlers
    on_tick_count = 0
    for i = 1, modules_count do
        local info = modules_array[i]
        if info.instance and info.instance.on_tick then
            on_tick_count = on_tick_count + 1
            on_tick_funcs[on_tick_count] = { fn = info.instance.on_tick, file = info.file }
        end
    end
end

-- Called when menu opens
function features.on_menu_open()
    for i = 1, modules_count do
        local info = modules_array[i]
        if info.instance and info.instance.on_menu_open then
            pcall(info.instance.on_menu_open)
        end
    end
end

-- Called when menu closes
function features.on_menu_close()
    for i = 1, modules_count do
        local info = modules_array[i]
        if info.instance and info.instance.on_menu_close then
            pcall(info.instance.on_menu_close)
        end
    end
end

-- Called every tick
function features.on_tick()
    for i = 1, on_tick_count do
        local entry = on_tick_funcs[i]
        pcall(entry.fn)
    end
end

-- Get module by key
function features.get_module(key)
    local info = modules[key]
    if info then
        return info.instance
    end
    return nil
end

return features
