local input_module = {}

local state = require("ShillenLua.UI.state")
local theme = require("ShillenLua.UI.theme")
local renderer = require("ShillenLua.UI.renderer")
local helpers = require("ShillenLua.Lib.helpers")

function input_module.update()
    local m_pos = input.mouse_position()
    local m_click = input.mouse(1)
    state.mouse.x = m_pos.x
    state.mouse.y = m_pos.y
    state.mouse.down = m_click.pressed
    state.mouse.clicked = m_click.just_pressed
    
    if not state.mouse.down then
        state.ui.dragging_slider = nil
        state.window.is_dragging = false
        state.scroll.is_dragging = false
    end
end

function input_module.is_hovered(x, y, w, h)
    if state.animation.progress < 0.9 then return false end
    local ox, oy = renderer.get_win_offset()
    return input.is_mouse_within(helpers.vec(x + ox, y + oy), helpers.vec(w, h))
end

function input_module.is_hovered_content(item_x, item_y, w, h)
    local ox, oy = renderer.get_win_offset()
    
    local cx = theme.data.content_area.x + ox
    local cy = theme.data.content_area.y + oy
    local cw = theme.data.content_area.w
    local ch = theme.data.content_area.h
    
    if not input.is_mouse_within(helpers.vec(cx, cy), helpers.vec(cw, ch)) then 
        return false 
    end
    
    return input.is_mouse_within(helpers.vec(item_x + ox, item_y + oy), helpers.vec(w, h))
end

function input_module.handle_window_drag()
    if state.mouse.clicked and not state.ui.active_dropdown and not state.ui.dragging_slider then
        local menuStartY = theme.data.origin_y + theme.data.sidebar_gap
        local dynamicBodyH = theme.data.menu_height - theme.data.sidebar_gap
        
        if input_module.is_hovered(theme.data.origin_x, menuStartY, theme.data.menu_width, dynamicBodyH) then
            state.window.is_dragging = true
            state.window.drag_offset.x = state.mouse.x - state.window.x
            state.window.drag_offset.y = state.mouse.y - state.window.y
        end
    end
    
    if state.ui.dragging_slider then
        state.window.is_dragging = false
    end
    
    if state.window.is_dragging and state.mouse.down and not state.ui.dragging_slider then
        state.window.x = state.mouse.x - state.window.drag_offset.x
        state.window.y = state.mouse.y - state.window.drag_offset.y
    end
end

function input_module.disable_control_action(...)
    local controls = {...}
    for _, ctrl in ipairs(controls) do
        if invoker and invoker.call then
            pcall(invoker.call, 0xFE99B66D079CF6BC, 0, ctrl, true) -- DISABLE_CONTROL_ACTION
        end
    end
end

-- Przy otwartym menu: wyłącz wszystko, włącz tylko ruch (WASD, jazda) – jak w loaderze.
function input_module.disable_menu_controls()
    if not (state.animation.open or state.animation.progress > 0.01) then return end
    
    local inv = rawget(_G, "invoker")
    if inv and inv.call then
        local DISABLE_ALL = 0x5F4B6931816E599B
        local ENABLE_ONE = 0x351220255D64C155
        pcall(inv.call, DISABLE_ALL, 0)
        pcall(inv.call, DISABLE_ALL, 2)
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
        if inv and inv.call then
            pcall(inv.call, 0x5E6CC07646BBEAB8, player_id, true) -- DISABLE_PLAYER_FIRING
        end
    end
end

function input_module.enable_controls()
    if players and players.user then
        local player_id = players.user()
        if invoker and invoker.call then
            pcall(invoker.call, 0x5E6CC07646BBEAB8, player_id, false)
        end
    end
end

return input_module
