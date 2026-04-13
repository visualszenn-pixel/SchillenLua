-- -------------------------------------------------------------------------
-- ShillenLua - UI/core.lua
-- UI System Coordinator - 1:1 with original
-- -------------------------------------------------------------------------

local UI = {}

local state = require("ShillenLua.UI.state")
local theme = require("ShillenLua.UI.theme")
local renderer = require("ShillenLua.UI.renderer")
local input_module = require("ShillenLua.UI.input")
local layout = require("ShillenLua.UI.layout")
local widgets = require("ShillenLua.UI.widgets")
local helpers = require("ShillenLua.Lib.helpers")

local native = rawget(_G, "native")
local input = rawget(_G, "input")
local util = rawget(_G, "util")
local invoker = rawget(_G, "invoker")

local SET_CURSOR_POSITION = 0xFC695459D4D0E219

--- Środek ekranu: natyw przyjmuje współrzędne znormalizowane 0.0–1.0 (0.5, 0.5 = środek).
--- Piksele dawały (1,1) = prawy dolny róg.
local function set_cursor_center()
    local x, y = 0.5, 0.5
    if native and native.set_cursor_position then
        pcall(native.set_cursor_position, x, y)
    elseif invoker and invoker.call then
        pcall(invoker.call, SET_CURSOR_POSITION, x, y)
    end
end

-- Export submodules
UI.state = state
UI.theme = theme
UI.renderer = renderer
UI.input = input_module
UI.layout = layout
UI.widgets = widgets
UI.helpers = helpers

-- Initialize UI system
function UI.init()
    theme.init()
    state.update_window_position()
end

-- Toggle menu open/close
function UI.toggle_menu()
    state.animation.open = not state.animation.open
    state.animation.target = state.animation.open and 1.0 or 0.0
    
    if input.show_cursor then
        input.show_cursor(state.animation.open)
    end
    
    if state.animation.open then
        state.ui.active_dropdown = nil
        state.ui.dropdown_just_opened = false
        state.ui.dragging_slider = nil
        set_cursor_center()
        if util and util.create_job then
            util.create_job(function()
                if util.yield then util.yield(0) end
                set_cursor_center()
                if util.yield then util.yield(50) end
                set_cursor_center()
            end)
        end
    else
        UI.clear_cache()
    end
end

-- Check if menu is open
function UI.is_open()
    return state.animation.open or state.animation.progress > 0.01
end

-- Clear caches
function UI.clear_cache()
    state.reset_cache()
    helpers.safe_gc("collect")
end

-- Main render function (matches original ui.render exactly)
function UI.render()
    renderer.ensure_assets()
    input_module.update()
    
    -- Ensure currentTab is not hidden
    if not layout.currentTab or layout.currentTab.hidden then
        for _, tab in ipairs(layout.tabs) do
            if not tab.hidden then
                layout.currentTab = tab
                break
            end
        end
    end
    
    -- Update animation (exactly like original)
    local diff = state.animation.target - state.animation.progress
    if math.abs(diff) > 0.001 then
        state.animation.progress = state.animation.progress + diff * state.animation.speed
    else
        state.animation.progress = state.animation.target
    end
    
    if state.animation.progress < 0.01 and state.animation.target == 0.0 then 
        return 
    end
    
    -- Calculate dimensions (exactly like original)
    local dynamicBodyH = theme.data.menu_height - theme.data.sidebar_gap
    
    -- No scroll needed for sidebar since tabs are centered
    state.sidebar_scroll.max_y = 0
    state.sidebar_scroll.y = 0
    
    theme.data.content_area.h = dynamicBodyH
    
    -- Manage particles
    renderer.manage_particles(theme.data.menu_width, dynamicBodyH + theme.data.sidebar_gap)
    
    -- Handle window dragging
    input_module.handle_window_drag()
    
    -- Draw sidebar
    local bodyY = theme.data.origin_y + theme.data.sidebar_gap
    local bodyH = dynamicBodyH
    layout.draw_sidebar(layout.tabs, bodyY, bodyH)
    
        -- Draw content
        if layout.currentTab then
            local is_heist_tab = layout.currentTab.id == "heist"
            local is_self_tab = layout.currentTab.id == "player"
            local is_spawner_tab = layout.currentTab.id == "spawner"
            layout.draw_content(layout.currentTab.groups, is_heist_tab, is_self_tab, is_spawner_tab)
        end
    
    -- Note: Control disabling is now handled in the main loader (like original)
end

-- Convenience exports for tab/group/widget creation
UI.tab = layout.tab
UI.group = layout.group
UI.toggle = layout.toggle
UI.slider = layout.slider
UI.button = layout.button
UI.button_row = layout.button_row
UI.dropdown = layout.dropdown
UI.label = layout.label

-- Export tabs reference
UI.tabs = layout.tabs

-- Export currentTab (like original ui.currentTab)
UI.currentTab = layout.currentTab

-- Get current tab
UI.get_current_tab = layout.get_current_tab
UI.set_current_tab = layout.set_current_tab

return UI
