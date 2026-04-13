-- ============================================================================
-- ShillenLua - Modular Loader
-- Version: 2.0.0
-- ============================================================================
--
-- INSTRUCTIONS:
-- 1. Press 'T' key to open/close the menu
--
-- This is the modular version with code split across multiple files:
-- - ShillenLua/UI/        - UI system (core, state, theme, renderer, etc.)
-- - ShillenLua/Features/  - Feature modules (Self, Vehicle, Heist, etc.)
-- - ShillenLua/Data/      - Data files (vehicles, objects, heist configs)
-- - ShillenLua/Lib/       - Libraries (helpers)
--
-- Tab order: Info, Self, Heist, Spawner, Vehicle, Objects
-- ============================================================================

local SCRIPT_NAME = "ShillenLua"
local ROOT_DIR = "ShillenLua"

-- Safe yield wrapper
local function safe_yield(ms)
    if util and util.yield then 
        pcall(util.yield, ms or 0)
        return true 
    end
    return false
end

-- Load module helper
local function load_module(cat, name)
    local path = string.format("%s.%s.%s", ROOT_DIR, cat, name)
    local ok, res = pcall(require, path)
    if not ok then 
        if notify and notify.push then
            notify.push("[" .. SCRIPT_NAME .. "]", "Failed to load: " .. path, 3000)
        end
        return nil 
    end
    return res
end

-- ============================================================================
-- Main Initialization
-- ============================================================================

-- Check for required globals
if not (util and util.create_thread and input and input.key) then
    if util and util.toast then
        util.toast("[" .. SCRIPT_NAME .. "] FATAL: Missing 'util' or 'input' globals.")
    end
    return
end

util.create_thread(function()
    -- Load core modules
    local helpers = load_module("Lib", "helpers")
    local locale = load_module("Lib", "locale")
    local ui = load_module("UI", "core")
    local features = load_module("Features", "main")
    
    if not ui then
        if notify and notify.push then
            notify.push("[" .. SCRIPT_NAME .. "]", "Failed to load UI system", 3000)
        end
        return
    end
    
    if not features then
        if notify and notify.push then
            notify.push("[" .. SCRIPT_NAME .. "]", "Failed to load Features system", 3000)
        end
        return
    end
    
    -- Initialize localization system
    -- Change "en" to "pl" for Polish, or other language codes
    if locale then
        locale.init("en")
    end
    
    -- Get state from UI module (ensures same instance)
    local state = ui.state
    
    -- Initialize UI
    ui.init()
    
    -- Initialize features (builds all tabs and groups)
    features.init(ui)
    
    -- Hide cursor initially
    if input.show_cursor then 
        input.show_cursor(false) 
    end
    
    -- Optimize GC for long-running script
    if collectgarbage then
        pcall(collectgarbage, "collect")
        pcall(collectgarbage, "setpause", 150)
        pcall(collectgarbage, "setstepmul", 200)
    end
    
    if notify and notify.push then
        notify.push("[" .. SCRIPT_NAME .. "]", "Loaded successfully! Press T to open menu.", 3000)
    end
    
    -- Main loop (exactly like original)
    while true do
        local ok, err = xpcall(function()
            -- Gdy menu otwarte: wyłącz WSZYSTKIE kontrolery (0 i 2), potem włącz tylko ruch (WASD, jazda)
            if state.animation.open or state.animation.progress > 0.01 then
                local inv = rawget(_G, "invoker")
                if inv and inv.call then
                    local DISABLE_ALL = 0x5F4B6931816E599B   -- DISABLE_ALL_CONTROL_ACTIONS
                    local ENABLE_ONE = 0x351220255D64C155   -- ENABLE_CONTROL_ACTION
                    pcall(inv.call, DISABLE_ALL, 0)
                    pcall(inv.call, DISABLE_ALL, 2)
                    -- Włącz tylko: ruch pieszo (21=sprint, 22=jump, 30-35=WASD), jazda (59-64, 71=gas, 72=hamulec, 76=handbrake)
                    local function enable(g, ctrl)
                        pcall(inv.call, ENABLE_ONE, g, ctrl, true)
                    end
                    for _, g in ipairs({ 0, 2 }) do
                        enable(g, 21) enable(g, 22)
                        enable(g, 30) enable(g, 31) enable(g, 32) enable(g, 33) enable(g, 34) enable(g, 35)
                        enable(g, 59) enable(g, 60) enable(g, 61) enable(g, 62) enable(g, 63) enable(g, 64)
                        enable(g, 71) enable(g, 72) enable(g, 76)
                    end
                end
                if players and players.user then
                    local player_id = players.user()
                    local inv2 = rawget(_G, "invoker")
                    if inv2 and inv2.call then
                        pcall(inv2.call, 0x5E6CC07646BBEAB8, player_id, true) -- DISABLE_PLAYER_FIRING
                    end
                end
            else
                if players and players.user then
                    local player_id = players.user()
                    local inv2 = rawget(_G, "invoker")
                    if inv2 and inv2.call then
                        pcall(inv2.call, 0x5E6CC07646BBEAB8, player_id, false) -- ENABLE_PLAYER_FIRING
                    end
                end
            end

            -- Toggle menu with T key (exactly like original - just_pressed is already debounced)
            if input.key(84).just_pressed then -- T key
                state.animation.open = not state.animation.open
                state.animation.target = state.animation.open and 1.0 or 0.0
                input.show_cursor(state.animation.open)
                
                -- Po otwarciu menu: myszka na środek ekranu
                if state.animation.open then
                    state.ui.active_dropdown = nil
                    state.ui.dropdown_just_opened = false
                    state.ui.dragging_slider = nil
                    -- Kursor na środek: natyw używa 0.0–1.0 (0.5, 0.5 = środek)
                    if util and util.create_job then
                        util.create_job(function()
                            local SET_CURSOR_POSITION = 0xFC695459D4D0E219
                            local nat, inv = rawget(_G, "native"), rawget(_G, "invoker")
                            local function center()
                                if nat and nat.set_cursor_position then
                                    pcall(nat.set_cursor_position, 0.5, 0.5)
                                elseif inv and inv.call then
                                    pcall(inv.call, SET_CURSOR_POSITION, 0.5, 0.5)
                                end
                            end
                            if util.yield then util.yield(0) end
                            center()
                            if util.yield then util.yield(50) end
                            center()
                        end)
                    end
                end
            end
            
            -- Render UI if open or animating (exactly like original)
            if state.animation.open or state.animation.progress > 0.01 then
                ui.render()
            end
            
            -- Run feature on_tick handlers
            if features.on_tick then
                features.on_tick()
            end
            
        end, function(e)
            return debug.traceback(e, 2)
        end)
        
        if not ok and err then
            if notify and notify.push then
                notify.push("[" .. SCRIPT_NAME .. "]", "Error: " .. tostring(err):sub(1, 100), 5000)
            end
        end
        
        -- Yield every frame (exactly like original)
        util.yield(0)
    end
end)

-- Scroll handler - stored globally for the main loop to use
local scroll_state = nil
local scroll_ui = nil
local scroll_theme = nil
local scroll_initialized = false

-- Initialize scroll modules after delay
util.create_thread(function()
    util.yield(500)
    local ok1, s = pcall(require, ROOT_DIR .. ".UI.state")
    local ok2, u = pcall(require, ROOT_DIR .. ".UI.core")
    local ok3, t = pcall(require, ROOT_DIR .. ".UI.theme")
    if ok1 and ok2 and ok3 then
        scroll_state = s
        scroll_ui = u
        scroll_theme = t
        scroll_initialized = true
    end
end)

-- Register scroll event with full protection
if events and events.event and events.event.scroll and events.subscribe then
    events.subscribe(events.event.scroll, function(e)
        -- Wrap everything in pcall to prevent crashes
        pcall(function()
            -- Check if initialized
            if not scroll_initialized then return end
            if not scroll_state then return end
            if not scroll_theme then return end
            if not scroll_ui then return end
            
            -- Check animation state safely
            local anim = scroll_state.animation
            if not anim then return end
            if not anim.open and (anim.progress or 0) < 0.01 then return end
            
            -- Get offset safely
            local offset = e and e.offset
            if not offset or type(offset) ~= "number" then return end
            
            local scroll_speed = 30
            local delta = offset * scroll_speed
            
            -- Store scroll delta for dropdown use
            if scroll_state.mouse then
                scroll_state.mouse.scroll_delta = offset
            end
            
            -- If dropdown is open, scroll the dropdown instead
            if scroll_state.ui and scroll_state.ui.active_dropdown then
                local ds = scroll_state.dropdown_scroll
                if ds and (ds.max_y or 0) > 0 then
                    ds.y = (ds.y or 0) + delta
                    if ds.y < 0 then ds.y = 0 end
                    if ds.y > ds.max_y then ds.y = ds.max_y end
                end
                return -- Don't scroll content when dropdown is open
            end
            
            -- Get mouse position safely
            if not input or not input.mouse_position then return end
            local m = input.mouse_position()
            if not m then return end
            if type(m.x) ~= "number" or type(m.y) ~= "number" then return end
            local mx, my = m.x, m.y
            
            -- Get dimensions safely
            local win = scroll_state.window
            if not win then return end
            local win_x = win.x or 0
            local win_y = win.y or 0
            
            local tdata = scroll_theme.data
            if not tdata then return end
            local sidebar_w = tdata.sidebar_width or 0
            local menu_w = tdata.menu_width or 0
            local bodyY_local = tdata.sidebar_gap or 0
            local bodyY_abs = win_y + bodyY_local
            
            if my < bodyY_abs then return end
            
            if mx >= win_x and mx <= win_x + sidebar_w then
                -- Sidebar scroll
                local ss = scroll_state.sidebar_scroll
                if ss and (ss.max_y or 0) > 0 then
                    ss.y = (ss.y or 0) + delta
                    if ss.y < 0 then ss.y = 0 end
                    if ss.y > ss.max_y then ss.y = ss.max_y end
                end
            elseif mx > win_x + sidebar_w and mx <= win_x + menu_w then
                -- Skip info tab
                local layout = scroll_ui.layout
                if layout and layout.currentTab and layout.currentTab.id == "info" then
                    return
                end
                -- Content scroll
                local cs = scroll_state.scroll
                if cs and (cs.max_y or 0) > 0 then
                    cs.y = (cs.y or 0) + delta
                    if cs.y < 0 then cs.y = 0 end
                    if cs.y > cs.max_y then cs.y = cs.max_y end
                end
            end
        end)
    end)
end
