-- -------------------------------------------------------------------------
-- ShillenLua - UI/widgets.lua
-- UI Widgets - 1:1 with original (toggle, slider, button, dropdown, label)
-- -------------------------------------------------------------------------

local widgets = {}

local state = require("ShillenLua.UI.state")
local theme = require("ShillenLua.UI.theme")
local renderer = require("ShillenLua.UI.renderer")
local input_module = require("ShillenLua.UI.input")
local helpers = require("ShillenLua.Lib.helpers")

-- [Lua 5.4] <const> for performance
local math_floor <const> = math.floor

-- Draw toggle widget (exactly like original draw_toggle_item)
function widgets.draw_toggle(item, x, y, w, original_y)
    local scale = theme.data.scale
    local hitbox_h = theme.data.item_height.toggle - 2
    local hovered = input_module.is_hovered_content(x, original_y, w, hitbox_h)

    if hovered and state.mouse.clicked and not state.ui.active_dropdown then
        item.state = not item.state
        if item.onChange then item.onChange(item.state) end
        state.window.is_dragging = false
    end

    -- Animation
    local target = item.state and 1.0 or 0.0
    if not item.anim then item.anim = target end
    item.anim = helpers.lerp(item.anim, target, 0.15)

    local switchW = math_floor(42 * scale)
    local switchH = math_floor(22 * scale)
    local switchX = x + w - switchW - math_floor(18 * scale)
    local switchY = y + math_floor(8 * scale)

    local inactiveCol = {r=40, g=40, b=50, a=255}
    local activeCol = theme.data.colors.accent
    
    local trackR = math_floor(inactiveCol.r + (activeCol.r - inactiveCol.r) * item.anim)
    local trackG = math_floor(inactiveCol.g + (activeCol.g - inactiveCol.g) * item.anim)
    local trackB = math_floor(inactiveCol.b + (activeCol.b - inactiveCol.b) * item.anim)
    
    renderer.draw_rect(switchX, switchY, switchW, switchH, {r=trackR, g=trackG, b=trackB, a=255}, switchH/2)
    
    local thumbSize = math_floor(16 * scale)
    local thumbPadding = math_floor(3 * scale)
    local minX = switchX + thumbPadding
    local maxX = switchX + switchW - thumbSize - thumbPadding
    local thumbX = helpers.lerp(minX, maxX, item.anim)
    local thumbY = switchY + (switchH - thumbSize)/2
    
    renderer.draw_rect(thumbX, thumbY, thumbSize, thumbSize, theme.data.colors.white, thumbSize/2)

    -- Center text vertically with switch
    local textY = switchY + (switchH - theme.data.font_scale_body)/2
    renderer.draw_text(item.label, x + math_floor(15 * scale), textY, theme.data.font_scale_body, theme.data.colors.text_main)
end

-- Draw button widget (exactly like original draw_button_item)
function widgets.draw_button(item, x, y, w, original_y)
    local scale = theme.data.scale
    local btnH = theme.data.item_height.button - math_floor(6 * scale)
    local btnW = w - math_floor(30 * scale)
    local btnX = x + math_floor(15 * scale)
    local btnY = y + math_floor(3 * scale)

    local hovered = input_module.is_hovered_content(btnX, original_y + 3, btnW, btnH)
    
    if hovered and state.mouse.clicked and not state.ui.active_dropdown then
        if item.disabled then
            if notify then notify.push("Error", "Instant Finish function has been disabled", 3000) end
        elseif item.onClick then
            item.onClick()
        end
        state.window.is_dragging = false
    end

    -- Colors (exactly like original)
    local bgCol, textCol
    if item.disabled then
        bgCol = hovered and {r = 200, g = 50, b = 50, a = 255} or {r = 150, g = 30, b = 30, a = 255}
        textCol = hovered and theme.data.colors.white or {r = 255, g = 200, b = 200, a = 255}
    elseif item.color == "green" then
        bgCol = hovered and {r = 50, g = 200, b = 50, a = 255} or {r = 30, g = 150, b = 30, a = 255}
        textCol = theme.data.colors.white
    elseif type(item.color) == "table" and item.color.r then
        -- Custom color (e.g. red for Remove)
        local c = item.color
        bgCol = hovered and {r = math.min(255, (c.r or 0) + 40), g = math.min(255, (c.g or 0) + 30), b = math.min(255, (c.b or 0) + 30), a = c.a or 255} or {r = c.r or 0, g = c.g or 0, b = c.b or 0, a = c.a or 255}
        textCol = theme.data.colors.white
    else
        bgCol = hovered and theme.data.colors.accent or theme.data.colors.bg_sidebar
        textCol = hovered and theme.data.colors.white or theme.data.colors.text_main
    end
    
    renderer.draw_rect(btnX, btnY, btnW, btnH, bgCol, 6)
    
    -- Center text both horizontally and vertically
    local textHeight = theme.data.font_scale_body * 0.7
    local textY = btnY + (btnH / 2) - (textHeight / 2)
    renderer.draw_text(item.label, btnX + btnW / 2, textY, theme.data.font_scale_body, textCol, "center")
end

-- Draw slider widget (exactly like original draw_slider_item)
function widgets.draw_slider(item, x, y, w, original_y)
    local scale = theme.data.scale
    local barW = w - math_floor(36 * scale)
    local barH = math_floor(4 * scale)
    local barX = x + math_floor(18 * scale)
    local barY = y + math_floor(32 * scale)

    local hovered = input_module.is_hovered_content(x, original_y, w, theme.data.item_height.slider)
    
    if hovered and state.mouse.clicked and not state.ui.active_dropdown then
        state.ui.dragging_slider = item.id
        state.window.is_dragging = false
    end

    if state.ui.dragging_slider == item.id and state.mouse.down then
        local mx = state.mouse.x
        local ox = renderer.get_win_offset()
        local relative_mx = mx - ox
        local ratio = helpers.clamp((relative_mx - barX) / barW, 0, 1)
        local rawValue = item.min + ratio * (item.max - item.min)
        
        -- Round to step if specified
        if item.step and item.step > 0 then
            item.value = math_floor((rawValue + item.step / 2) / item.step) * item.step
        else
            item.value = rawValue
        end
        
        if item.onChange then item.onChange(item.value) end
    end
    
    -- Animation
    local target = (state.ui.dragging_slider == item.id) and 1.0 or 0.0
    if not item.anim then item.anim = 0.0 end
    item.anim = helpers.lerp(item.anim, target, 0.2)

    -- Label
    renderer.draw_text(item.label, x + math_floor(15 * scale), y + math_floor(5 * scale), theme.data.font_scale_body, theme.data.colors.text_main)
    
    -- Display integer value (no decimals)
    local displayValue = math_floor(item.value)
    renderer.draw_text(tostring(displayValue), x + w - math_floor(15 * scale), y + math_floor(5 * scale), theme.data.font_scale_body, theme.data.colors.accent, "right")

    -- Track
    renderer.draw_rect(barX, barY, barW, barH, theme.data.colors.bg_sidebar, barH/2)
    
    -- Fill
    local fillRatio = (item.value - item.min) / (item.max - item.min)
    if fillRatio > 0 then
        renderer.draw_rect(barX, barY, barW * fillRatio, barH, theme.data.colors.accent, barH/2)
    end
    
    -- Thumb
    local baseSize = 16
    local growSize = 6
    local thumbSize = math_floor((baseSize + growSize * item.anim) * scale)
    local thumbX = barX + (barW * fillRatio) - thumbSize/2
    local thumbY = barY - thumbSize/2 + barH/2
    
    -- Glow effect
    if item.anim > 0.01 then
        local glowSize = thumbSize + math_floor(6 * scale * item.anim)
        local glowX = thumbX - (glowSize - thumbSize)/2
        local glowY = thumbY - (glowSize - thumbSize)/2
        local glowAlpha = math_floor(60 * item.anim)
        renderer.draw_rect(glowX, glowY, glowSize, glowSize, {r=theme.data.colors.accent.r, g=theme.data.colors.accent.g, b=theme.data.colors.accent.b, a=glowAlpha}, glowSize/2)
    end
    
    -- Main circle
    renderer.draw_rect(thumbX, thumbY, thumbSize, thumbSize, theme.data.colors.white, thumbSize/2)
end

-- Draw dropdown widget (exactly like original draw_dropdown_item)
function widgets.draw_dropdown(item, x, y, w, original_y)
    local scale = theme.data.scale
    local boxW = math_floor(180 * scale)
    local boxH = math_floor(36 * scale)
    local boxX = x + w - boxW - math_floor(18 * scale)
    local boxY = y + math_floor(6 * scale)
    
    local hovered = input_module.is_hovered_content(boxX, original_y + 5, boxW, boxH)

    if hovered and state.mouse.clicked then
        state.window.is_dragging = false
        if state.ui.active_dropdown == item.id then
            item.isOpen = false
            state.ui.active_dropdown = nil
        elseif not state.ui.active_dropdown then
            item.isOpen = true
            state.ui.active_dropdown = item.id
            state.ui.dropdown_just_opened = true
            -- Reset dropdown scroll when opening
            state.dropdown_scroll.y = 0
            state.dropdown_scroll.active_id = item.id
        end
    end

    -- Label
    renderer.draw_text(item.label, x + math_floor(15 * scale), y + math_floor(8 * scale), theme.data.font_scale_body, theme.data.colors.text_main)
    
    -- Dropdown box
    renderer.draw_rect(boxX, boxY, boxW, boxH, theme.data.colors.bg_sidebar, 4)
    
    -- Validate value and get selected text
    local selected_text = ""
    if item.options and item.value and item.value >= 1 and item.value <= #item.options then
        selected_text = item.options[item.value] or ""
    elseif item.options and #item.options > 0 then
        -- Fallback to first option if value is invalid
        item.value = 1
        selected_text = item.options[1] or ""
    end
    
    -- Selected value (centered)
    renderer.draw_text(selected_text, boxX + boxW / 2, boxY + math_floor(6 * scale), theme.data.font_scale_body, theme.data.colors.text_sec, "center")
    
    -- Arrow
    renderer.draw_text("v", boxX + boxW - math_floor(15 * scale), boxY + math_floor(6 * scale), theme.data.font_scale_small, theme.data.colors.text_dim)

    -- Return dropdown info if open
    if item.isOpen then
        return { item = item, x = boxX, y = boxY + boxH + 2, w = boxW }
    end
end

-- Draw dropdown options with scroll support for long lists
function widgets.draw_dropdown_options(dropdown_info, scroll_y)
    if not dropdown_info then return end
    
    local dd = dropdown_info
    local item = dd.item
    local scale = theme.data.scale
    local itemHeight = math_floor(36 * scale)
    local totalOptsH = #item.options * itemHeight
    
    -- Maximum visible items (6 items max)
    local maxVisibleItems = 6
    local maxVisibleH = maxVisibleItems * itemHeight
    
    -- Use scroll if list is too long
    local needsScroll = #item.options > maxVisibleItems
    local visibleH = needsScroll and maxVisibleH or totalOptsH
    
    -- Calculate scroll limits
    local scrollY = 0
    if needsScroll then
        state.dropdown_scroll.max_y = totalOptsH - visibleH
        scrollY = state.dropdown_scroll.y
        if scrollY < 0 then scrollY = 0 end
        if scrollY > state.dropdown_scroll.max_y then scrollY = state.dropdown_scroll.max_y end
        state.dropdown_scroll.y = scrollY
    end
    
    -- Check if dropdown would go off screen and flip it up if needed
    local screenH = 1080 -- Approximate screen height in pixels
    local dropdownY = dd.y
    if dd.y + visibleH > screenH - 50 then
        -- Flip dropdown to open upwards
        dropdownY = dd.y - visibleH - itemHeight - 4
        if dropdownY < 50 then dropdownY = 50 end
    end
    
    -- Background with border
    renderer.draw_rect(dd.x, dropdownY, dd.w, visibleH, theme.data.colors.bg_panel, 4)
    renderer.draw_outline(dd.x, dropdownY, dd.w, visibleH, theme.data.colors.border, 1, 4)
    
    -- Handle scroll wheel when hovering dropdown
    if needsScroll and input_module.is_hovered(dd.x, dropdownY, dd.w, visibleH) then
        -- Scroll is handled by the global scroll event, but we need to intercept it here
        -- We'll use mouse wheel delta if available
        if state.mouse and state.mouse.scroll_delta and state.mouse.scroll_delta ~= 0 then
            state.dropdown_scroll.y = state.dropdown_scroll.y + state.mouse.scroll_delta * itemHeight
            if state.dropdown_scroll.y < 0 then state.dropdown_scroll.y = 0 end
            if state.dropdown_scroll.y > state.dropdown_scroll.max_y then state.dropdown_scroll.y = state.dropdown_scroll.max_y end
            state.mouse.scroll_delta = 0
        end
    end
    
    -- Calculate which items are visible
    local startIdx = math_floor(scrollY / itemHeight) + 1
    local endIdx = math.min(#item.options, startIdx + maxVisibleItems + 1)
    
    -- Draw visible options with clipping
    for i = startIdx, endIdx do
        local opt = item.options[i]
        if opt then
            local optY = dropdownY + (i - 1) * itemHeight - scrollY
            
            -- Only draw if within visible area
            if optY >= dropdownY - itemHeight and optY < dropdownY + visibleH then
                -- Clip to dropdown bounds
                local clipTop = math.max(optY, dropdownY)
                local clipBottom = math.min(optY + itemHeight, dropdownY + visibleH)
                local visibleItemH = clipBottom - clipTop
                
                if visibleItemH > 0 then
                    local hovered = input_module.is_hovered(dd.x, clipTop, dd.w, visibleItemH)
                    
                    if hovered then
                        renderer.draw_rect(dd.x, clipTop, dd.w, visibleItemH, theme.data.colors.accent_dim, 0)
                        if state.mouse.clicked and not state.ui.dropdown_just_opened then
                            -- Validate index before setting
                            if i >= 1 and i <= #item.options then
                                item.value = i
                                item.isOpen = false
                                state.ui.active_dropdown = nil
                                state.window.is_dragging = false
                                state.dropdown_scroll.y = 0
                                if item.onChange and opt then item.onChange(opt) end
                            end
                        end
                    end
                    
                    -- Draw text only if it's within visible area
                    local textY = optY + 5
                    if textY >= dropdownY and textY < dropdownY + visibleH - 10 then
                        renderer.draw_text(opt, dd.x + dd.w / 2, textY, theme.data.font_scale_body, theme.data.colors.text_main, "center")
                    end
                end
            end
        end
    end
    
    -- Draw scroll indicator if needed
    if needsScroll then
        local scrollBarW = 4
        local scrollBarX = dd.x + dd.w - scrollBarW - 2
        local scrollTrackH = visibleH - 4
        local scrollThumbH = math.max(20, scrollTrackH * (visibleH / totalOptsH))
        local scrollThumbY = dropdownY + 2 + (scrollY / state.dropdown_scroll.max_y) * (scrollTrackH - scrollThumbH)
        
        -- Scroll track
        renderer.draw_rect(scrollBarX, dropdownY + 2, scrollBarW, scrollTrackH, {r=40, g=40, b=40, a=150}, 2)
        -- Scroll thumb
        renderer.draw_rect(scrollBarX, scrollThumbY, scrollBarW, scrollThumbH, theme.data.colors.accent, 2)
    end
    
    -- Close dropdown if clicked outside
    if state.mouse.clicked and not state.ui.dropdown_just_opened and not input_module.is_hovered(dd.x, dropdownY, dd.w, visibleH) then
        item.isOpen = false
        state.ui.active_dropdown = nil
        state.window.is_dragging = false
        state.dropdown_scroll.y = 0
    end
    
    state.ui.dropdown_just_opened = false
end

-- Draw label widget
function widgets.draw_label(item, x, y, scale)
    local col = item.color or theme.data.colors.text_sec
    renderer.draw_text(item.text, x + math_floor(15 * scale), y + math_floor(12 * scale), theme.data.font_scale_small, col)
end

return widgets
