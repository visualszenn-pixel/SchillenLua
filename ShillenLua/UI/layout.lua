local layout = {}

local state = require("ShillenLua.UI.state")
local theme = require("ShillenLua.UI.theme")
local renderer = require("ShillenLua.UI.renderer")
local input_module = require("ShillenLua.UI.input")
local widgets = require("ShillenLua.UI.widgets")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")

local function t(key, default)
    return locale.t(key, default)
end

local math_floor <const> = math.floor
local math_max <const> = math.max
local ipairs <const> = ipairs

layout.tabs = {}
layout.currentTab = nil

function layout.tab(id, label, icon_path, hidden)
    local icon = icon_path and helpers.load_image(icon_path) or nil
    local tab = { 
        id = id, 
        label = label, 
        icon = icon, 
        icon_path = icon_path, 
        groups = {}, 
        hidden = hidden or false 
    }
    table.insert(layout.tabs, tab)
    if #layout.tabs == 1 and not tab.hidden then 
        layout.currentTab = tab 
    end
    return tab
end

function layout.group(tabRef, label, x, y, w, min_h, subtab_filter, max_h)
    local group = { 
        label = label, 
        items = {}, 
        rect = { x = x, y = y, w = w, h = min_h or 100 }, 
        subtab_filter = subtab_filter,
        max_h = max_h,  -- Maximum height before scrolling
        scroll_y = 0    -- Scroll offset for this group
    }
    table.insert(tabRef.groups, group)
    return group
end

function layout.clear_group(groupRef)
    if groupRef and groupRef.items then
        groupRef.items = {}
    end
end

function layout.set_group_label(groupRef, newLabel)
    if groupRef then
        groupRef.label = newLabel
    end
end

function layout.toggle(groupRef, configKey, label, defaultState, onChange, tooltip)
    local item = { 
        type = "toggle", 
        id = configKey, 
        label = label, 
        state = defaultState, 
        onChange = onChange, 
        tooltip = tooltip, 
        anim = defaultState and 1.0 or 0.0 
    }
    table.insert(groupRef.items, item)
    return item
end

function layout.slider(groupRef, configKey, label, min, max, defaultVal, onChange, tooltip, step)
    local initialValue = defaultVal
    if step and step > 0 then
        initialValue = math_floor((defaultVal + step / 2) / step) * step
    end
    local item = { 
        type = "slider", 
        id = configKey, 
        label = label, 
        min = min, 
        max = max, 
        value = initialValue, 
        onChange = onChange, 
        tooltip = tooltip, 
        anim = 0.0, 
        step = step 
    }
    table.insert(groupRef.items, item)
    return item
end

function layout.button(groupRef, id, label, onClick, tooltip, disabled, btn_color)
    local item = { 
        type = "button", 
        id = id, 
        label = label, 
        onClick = onClick, 
        tooltip = tooltip, 
        disabled = disabled or false, 
        color = btn_color 
    }
    table.insert(groupRef.items, item)
    return item
end

--- Row of buttons side by side (e.g. [Spawn] [Remove]). buttons = { {label, onClick, tooltip?, color?}, ... }
function layout.button_row(groupRef, id, buttons)
    local item = { type = "button_row", id = id, buttons = buttons or {} }
    table.insert(groupRef.items, item)
    return item
end

function layout.dropdown(groupRef, configKey, label, options, defaultIdx, onChange, tooltip)
    if not options or #options == 0 then
        options = {""}
    end
    local validIdx = defaultIdx or 1
    if validIdx < 1 or validIdx > #options then
        validIdx = 1
    end
    
    local item = { 
        type = "dropdown", 
        id = configKey, 
        label = label, 
        options = options, 
        value = validIdx, 
        onChange = onChange, 
        isOpen = false, 
        tooltip = tooltip 
    }
    table.insert(groupRef.items, item)
    return item
end

-- Add label to group
function layout.label(groupRef, text, text_color)
    local item = { 
        type = "label", 
        text = text, 
        color = text_color 
    }
    table.insert(groupRef.items, item)
    return item
end

-- Calculate group actual height (same as original); items with .hidden are excluded
function layout.get_group_height(group)
    local scale = theme.data.scale
    local h = theme.data.item_height.header_padding + math_floor(10 * scale)
    for _, item in ipairs(group.items) do
        if item.hidden then goto continue end
        if item.type == "toggle" then 
            h = h + theme.data.item_height.toggle
        elseif item.type == "button" then 
            h = h + theme.data.item_height.button
        elseif item.type == "button_row" then 
            h = h + theme.data.item_height.button
        elseif item.type == "slider" then 
            h = h + theme.data.item_height.slider
        elseif item.type == "dropdown" then 
            h = h + theme.data.item_height.dropdown
        elseif item.type == "label" then 
            h = h + math_floor(25 * scale)
        end
        ::continue::
    end
    return math_max(group.rect.h or 100, h)
end

-- Draw a single group (same as original draw logic)
function layout.draw_group(group, gX, gY, col_w)
    local scale = theme.data.scale
    local content_h = layout.get_group_height(group)
    
    -- Check if group needs scrolling
    local max_h = group.max_h
    local needs_scroll = max_h and content_h > max_h
    local display_h = needs_scroll and max_h or content_h
    
    -- Initialize scroll state if needed
    if not group.scroll_y then group.scroll_y = 0 end
    if not group.scroll_max_y then group.scroll_max_y = 0 end
    
    -- Calculate scroll limits
    if needs_scroll then
        local header_h = theme.data.item_height.header_padding + 5
        local content_area_h = max_h - header_h
        group.scroll_max_y = math_max(0, content_h - max_h)
        
        -- Clamp scroll position
        if group.scroll_y < 0 then group.scroll_y = 0 end
        if group.scroll_y > group.scroll_max_y then group.scroll_y = group.scroll_max_y end
    else
        group.scroll_y = 0
        group.scroll_max_y = 0
    end
    
    -- Group background
    renderer.draw_rect(gX, gY, col_w, display_h, theme.data.colors.bg_panel, 8)
    
    -- Group Header Label
    renderer.draw_text(group.label, gX + 15, gY + 12, theme.data.font_scale_header, theme.data.colors.accent)
    
    local header_h = theme.data.item_height.header_padding + 5
    local item_start_y = gY + header_h
    local itemY = item_start_y - (needs_scroll and group.scroll_y or 0)
    local pendingDropdown = nil
    
    -- Push clip for scrollable content
    local ox, oy = renderer.get_win_offset()
    if needs_scroll then
        local clip_h = display_h - header_h
        gui.push_clip(helpers.vec(gX + ox, item_start_y + oy), helpers.vec(col_w, clip_h))
    end
    
    for _, item in ipairs(group.items) do
        if item.hidden then goto continue end
        if item.type == "toggle" then
            widgets.draw_toggle(item, gX, itemY, col_w, itemY)
            itemY = itemY + theme.data.item_height.toggle
        elseif item.type == "button" then
            widgets.draw_button(item, gX, itemY, col_w, itemY)
            itemY = itemY + theme.data.item_height.button
        elseif item.type == "button_row" then
            local row_buttons = item.buttons or {}
            local n = math.max(1, #row_buttons)
            local seg_w = col_w / n
            for idx, btn in ipairs(row_buttons) do
                local seg_x = gX + (idx - 1) * seg_w
                local fake = { type = "button", id = (item.id or "row") .. "_" .. idx, label = btn.label or "", onClick = btn.onClick, tooltip = btn.tooltip, disabled = btn.disabled, color = btn.color }
                widgets.draw_button(fake, seg_x, itemY, seg_w, itemY)
            end
            itemY = itemY + theme.data.item_height.button
        elseif item.type == "slider" then
            widgets.draw_slider(item, gX, itemY, col_w, itemY)
            itemY = itemY + theme.data.item_height.slider
        elseif item.type == "dropdown" then
            local dd = widgets.draw_dropdown(item, gX, itemY, col_w, itemY)
            if dd then pendingDropdown = dd end
            itemY = itemY + theme.data.item_height.dropdown
        elseif item.type == "label" then
            local labelCol = item.color or theme.data.colors.text_sec
            renderer.draw_text(item.text, gX + math_floor(15 * scale), itemY + math_floor(12 * scale), theme.data.font_scale_small, labelCol)
            itemY = itemY + math_floor(25 * scale)
        end
        ::continue::
    end
    
    if needs_scroll then
        gui.pop_clip()
        
        -- Draw scrollbar for group
        local sbX = gX + col_w - math_floor(8 * scale)
        local sbH = display_h - header_h
        local sbY = item_start_y
        
        local thumbH = math_max(30, (sbH / (sbH + group.scroll_max_y)) * sbH)
        local thumbY = sbY + (group.scroll_y / (group.scroll_max_y > 0 and group.scroll_max_y or 1)) * (sbH - thumbH)
        
        renderer.draw_rect(sbX, thumbY, math_floor(4 * scale), thumbH, theme.data.colors.accent, 2)
        
        -- Handle scrollbar dragging
        if input_module.is_hovered(sbX - 5, sbY, math_floor(4 * scale) + 10, sbH) and state.mouse.clicked then
            group.scroll_dragging = true
        end
        if group.scroll_dragging and state.mouse.down then
            local my = state.mouse.y - oy
            local ratio = helpers.clamp((my - sbY) / sbH, 0, 1)
            group.scroll_y = ratio * group.scroll_max_y
        end
        if not state.mouse.down then
            group.scroll_dragging = false
        end
        
        if input_module.is_hovered(gX, gY, col_w, display_h) and not state.ui.active_dropdown then
            if invoker and invoker.call then
                local ok_up, scroll_up = pcall(function()
                    local result = invoker.call(0x91AEF906BCA88877, 0, 241) -- IS_DISABLED_CONTROL_JUST_PRESSED
                    return result and result.bool
                end)
                local ok_down, scroll_down = pcall(function()
                    local result = invoker.call(0x91AEF906BCA88877, 0, 242) -- IS_DISABLED_CONTROL_JUST_PRESSED
                    return result and result.bool
                end)
                
                if ok_up and scroll_up then
                    group.scroll_y = group.scroll_y - 30
                    if group.scroll_y < 0 then group.scroll_y = 0 end
                elseif ok_down and scroll_down then
                    group.scroll_y = group.scroll_y + 30
                    if group.scroll_y > group.scroll_max_y then group.scroll_y = group.scroll_max_y end
                end
            end
        end
    end
    
    return display_h, pendingDropdown
end

-- Draw heist subtab bar (exactly like original)
function layout.draw_subtab_bar(contentX, contentY, contentW)
    local scale = theme.data.scale
    local subtab_names = {"Cayo", "Casino", "Apartment", "Doomsday", "Agency", "Auto Shop", "Cluckin", "KnoWay", "Salvage"}
    local subtab_count = #subtab_names
    local subtab_h = math_floor(35 * scale)
    local subtab_gap = math_floor(6 * scale)
    local subtab_w = (contentW - (subtab_count - 1) * subtab_gap) / subtab_count
    local subtab_y = contentY
    
    for i, name in ipairs(subtab_names) do
        local subtab_x = contentX + (i - 1) * (subtab_w + subtab_gap)
        local is_active = (state.features.heist_subtab == i)
        local hovered = input_module.is_hovered(subtab_x, subtab_y, subtab_w, subtab_h)
        
        if hovered and state.mouse.clicked and not state.ui.active_dropdown then
            state.features.heist_subtab = i
            state.scroll.y = 0
            state.window.is_dragging = false
        end
        
        local bg_col = is_active and theme.data.colors.accent or theme.data.colors.bg_sidebar
        if hovered and not is_active then
            bg_col = theme.data.colors.btn_hover
        end
        renderer.draw_rect(subtab_x, subtab_y, subtab_w, subtab_h, bg_col, 6)
        local text_col = is_active and theme.data.colors.white or theme.data.colors.text_main
        renderer.draw_text(name, subtab_x + subtab_w / 2, subtab_y + subtab_h / 2 - math_floor(8 * scale), theme.data.font_scale_body, text_col, "center")
    end
    
    return subtab_h + math_floor(10 * scale)
end

-- Draw self subtab bar (General, Outfits)
function layout.draw_self_subtab_bar(contentX, contentY, contentW)
    local scale = theme.data.scale
    local subtab_names = {t("self.general", "General"), t("self.outfits", "Outfits") .. " (BETA)"}
    local subtab_count = #subtab_names
    local subtab_h = math_floor(35 * scale)
    local subtab_gap = math_floor(6 * scale)
    local subtab_w = (contentW - (subtab_count - 1) * subtab_gap) / subtab_count
    local subtab_y = contentY
    
    for i, name in ipairs(subtab_names) do
        local subtab_x = contentX + (i - 1) * (subtab_w + subtab_gap)
        local is_active = (state.features.self_subtab == i)
        local hovered = input_module.is_hovered(subtab_x, subtab_y, subtab_w, subtab_h)
        
        if hovered and state.mouse.clicked and not state.ui.active_dropdown then
            state.features.self_subtab = i
            state.scroll.y = 0
            state.window.is_dragging = false
        end
        
        local bg_col = is_active and theme.data.colors.accent or theme.data.colors.bg_sidebar
        if hovered and not is_active then
            bg_col = theme.data.colors.btn_hover
        end
        renderer.draw_rect(subtab_x, subtab_y, subtab_w, subtab_h, bg_col, 6)
        local text_col = is_active and theme.data.colors.white or theme.data.colors.text_main
        renderer.draw_text(name, subtab_x + subtab_w / 2, subtab_y + subtab_h / 2 - math_floor(8 * scale), theme.data.font_scale_body, text_col, "center")
    end
    
    return subtab_h + math_floor(10 * scale)
end

-- Draw spawner subtab bar (Spawner, Spawn Options, Favorites)
function layout.draw_spawner_subtab_bar(contentX, contentY, contentW)
    local scale = theme.data.scale
    local subtab_names = {t("spawner.subtab_spawner", "Spawner"), t("spawner.subtab_spawn_options", "Spawn Options"), t("spawner.subtab_favorites", "Favorites")}
    local subtab_count = #subtab_names
    local subtab_h = math_floor(35 * scale)
    local subtab_gap = math_floor(6 * scale)
    local subtab_w = (contentW - (subtab_count - 1) * subtab_gap) / subtab_count
    local subtab_y = contentY
    
    for i, name in ipairs(subtab_names) do
        local subtab_x = contentX + (i - 1) * (subtab_w + subtab_gap)
        local is_active = (state.features.spawner_subtab == i)
        local hovered = input_module.is_hovered(subtab_x, subtab_y, subtab_w, subtab_h)
        
        if hovered and state.mouse.clicked and not state.ui.active_dropdown then
            state.features.spawner_subtab = i
            state.scroll.y = 0
            state.window.is_dragging = false
        end
        
        local bg_col = is_active and theme.data.colors.accent or theme.data.colors.bg_sidebar
        if hovered and not is_active then
            bg_col = theme.data.colors.btn_hover
        end
        renderer.draw_rect(subtab_x, subtab_y, subtab_w, subtab_h, bg_col, 6)
        local text_col = is_active and theme.data.colors.white or theme.data.colors.text_main
        renderer.draw_text(name, subtab_x + subtab_w / 2, subtab_y + subtab_h / 2 - math_floor(8 * scale), theme.data.font_scale_body, text_col, "center")
    end
    
    return subtab_h + math_floor(10 * scale)
end

-- Draw outfit subtab bar (JSON, XML)
function layout.draw_outfit_subtab_bar(contentX, contentY, contentW)
    local scale = theme.data.scale
    local subtab_names = {"JSON", "XML"}
    local subtab_count = #subtab_names
    local subtab_h = math_floor(30 * scale)
    local subtab_gap = math_floor(6 * scale)
    local subtab_w = (contentW - (subtab_count - 1) * subtab_gap) / subtab_count
    local subtab_y = contentY
    
    for i, name in ipairs(subtab_names) do
        local subtab_x = contentX + (i - 1) * (subtab_w + subtab_gap)
        local is_active = (state.features.outfit_subtab == i)
        local hovered = input_module.is_hovered(subtab_x, subtab_y, subtab_w, subtab_h)
        
        if hovered and state.mouse.clicked and not state.ui.active_dropdown then
            state.features.outfit_subtab = i
            state.scroll.y = 0
            state.window.is_dragging = false
        end
        
        local bg_col = is_active and {r=60, g=80, b=120, a=255} or theme.data.colors.bg_sidebar
        if hovered and not is_active then
            bg_col = theme.data.colors.btn_hover
        end
        renderer.draw_rect(subtab_x, subtab_y, subtab_w, subtab_h, bg_col, 6)
        local text_col = is_active and theme.data.colors.white or theme.data.colors.text_main
        renderer.draw_text(name, subtab_x + subtab_w / 2, subtab_y + subtab_h / 2 - math_floor(6 * scale), theme.data.font_scale_small, text_col, "center")
    end
    
    return subtab_h + math_floor(8 * scale)
end

function layout.draw_info_tab(contentX, contentY, contentW, contentH)
    local scale = theme.data.scale
    local centerX = contentX + contentW / 2
    local centerY = contentY + contentH / 2
    
    local time = os.clock() * 2
    local pulse = (math.sin(time) + 1) / 2
    local alpha = 200 + math_floor(pulse * 55)
    
    local titleSize = math_floor(96 * scale)
    local titleColor = {r = theme.data.colors.accent.r, g = theme.data.colors.accent.g, b = theme.data.colors.accent.b, a = alpha}
    renderer.draw_text("ShillenLua", centerX, centerY - 50, titleSize, titleColor, "center")
    
    local titleSize = math_floor(96 * scale)
    local versionSize = math_floor(titleSize * 0.25)
    renderer.draw_text(t("info.version", "Version") .. " 2.0.0", centerX, centerY + 60, versionSize, theme.data.colors.text_sec, "center")
    
    -- Money Limits text at the bottom
    local limitsSize = math_floor(versionSize * 0.8)
    local bottomY = contentY + contentH - math_floor(80 * scale)
    renderer.draw_text(t("info.money_limits", "Money Limits") .. ":", centerX, bottomY, limitsSize, theme.data.colors.accent, "center")
    renderer.draw_text(t("info.limit_day", "Maximum 20-30M per day"), centerX, bottomY + math_floor(25 * scale), limitsSize, theme.data.colors.text_sec, "center")
    renderer.draw_text(t("info.limit_week", "Maximum 120-130M per week"), centerX, bottomY + math_floor(50 * scale), limitsSize, theme.data.colors.text_sec, "center")
end

-- Draw sidebar with tabs (exactly like original)
function layout.draw_sidebar(tabs, bodyY, bodyH)
    local scale = theme.data.scale
    local tabH = math_floor(65 * scale)
    local tabSpacing = math_floor(6 * scale)
    
    -- Count visible tabs
    local numVisibleTabs = 0
    for _, tab in ipairs(tabs) do
        if not tab.hidden then numVisibleTabs = numVisibleTabs + 1 end
    end
    
    if numVisibleTabs == 0 then return end
    
    -- Calculate total height and center tabs
    local totalTabsHeight = numVisibleTabs * tabH + (numVisibleTabs - 1) * tabSpacing
    local tabStartY = bodyY + (bodyH - totalTabsHeight) / 2
    local tabEndY = tabStartY + totalTabsHeight
    
    -- Sidebar background
    renderer.draw_rect(theme.data.origin_x, tabStartY, theme.data.sidebar_width, totalTabsHeight, theme.data.colors.bg_main, 15)
    renderer.draw_particles(theme.data.origin_x, tabStartY, theme.data.sidebar_width, totalTabsHeight)
    
    -- Calculate target Y for active tab indicator
    local targetY = tabStartY
    local visibleIndex = 0
    for i, tab in ipairs(tabs) do
        if not tab.hidden then
            visibleIndex = visibleIndex + 1
            if layout.currentTab and layout.currentTab.id == tab.id then
                targetY = tabStartY + (visibleIndex-1) * (tabH + tabSpacing)
                break
            end
        end
    end
    
    -- Animate active tab indicator
    if not state.active_tab_y then state.active_tab_y = targetY end
    state.active_tab_y = helpers.lerp(state.active_tab_y, targetY, 0.2)
    state.active_tab_y = helpers.clamp(state.active_tab_y, tabStartY, tabEndY - tabH)
    
    -- Draw active indicator (exactly like original)
    local tabX = theme.data.origin_x
    local selectedW = theme.data.sidebar_width - 16
    local indicatorY = state.active_tab_y
    
    if indicatorY >= tabStartY and indicatorY + tabH <= tabEndY then
        renderer.draw_rect(tabX + 8, indicatorY + 4, selectedW, tabH - 8, {r=255, g=255, b=255, a=10}, 6)
        local barW = math_floor(4 * scale)
        local barH = math_floor(28 * scale)
        local barY = indicatorY + (tabH - barH)/2
        barY = helpers.clamp(barY, tabStartY, tabEndY - barH)
        if barY >= tabStartY and barY + barH <= tabEndY then
            renderer.draw_rect(tabX + 5, barY, barW, barH, theme.data.colors.accent, 2)
        end
    end
    
    -- Draw tabs (exactly like original)
    local ox, oy = renderer.get_win_offset()
    gui.push_clip(helpers.vec(theme.data.origin_x + ox, bodyY + oy), helpers.vec(theme.data.sidebar_width, bodyH))
    
    visibleIndex = 0
    for i, tab in ipairs(tabs) do
        if not tab.hidden then
            visibleIndex = visibleIndex + 1
            local isActive = (layout.currentTab and layout.currentTab.id == tab.id)
            local tabY = tabStartY + (visibleIndex-1) * (tabH + tabSpacing)
            
            -- Tab hover detection and click
            if tabY + tabH > bodyY and tabY < bodyY + bodyH then
                if input_module.is_hovered(tabX, tabY, theme.data.sidebar_width, tabH) and state.mouse.clicked then
                    layout.currentTab = tab
                    state.scroll.y = 0
                    state.window.is_dragging = false
                end
            end
            
            local txtCol = isActive and theme.data.colors.white or theme.data.colors.text_sec
            local iconSize = math_floor(24 * scale)
            local textHeight = math_floor(14 * scale)
            local gap = math_floor(6 * scale)
            
            local contentHeight = iconSize + gap + textHeight
            local startY = tabY + (tabH - contentHeight)/2
            local iconY = startY
            local textY = iconY + iconSize + gap
            
            -- Render icon (image or text fallback)
            if tab.icon then
                local iconCol = isActive and theme.data.colors.accent or theme.data.colors.text_sec
                gui.image(tab.icon, helpers.vec(tabX + (theme.data.sidebar_width - iconSize)/2 + ox, iconY + oy), helpers.vec(iconSize, iconSize), renderer.to_gui_color(iconCol, true))
            else
                renderer.draw_text(string.sub(tab.label, 1, 1), tabX + theme.data.sidebar_width/2, iconY, theme.data.font_scale_header, txtCol, "center")
            end
            
            renderer.draw_text(tab.label, tabX + theme.data.sidebar_width/2, textY, theme.data.font_scale_small, txtCol, "center")
        end
    end
    
    gui.pop_clip()
    
    return tabStartY, tabEndY, totalTabsHeight
end

-- Draw content area with 2-column layout (exactly like original)
function layout.draw_content(groups, is_heist_tab, is_self_tab, is_spawner_tab)
    local scale = theme.data.scale
    local contentX = theme.data.content_area.x + theme.data.content_margin
    local contentY = theme.data.content_area.y + theme.data.content_margin
    local contentW = theme.data.content_area.w - (theme.data.content_margin * 2)
    local contentH = theme.data.content_area.h - (theme.data.content_margin * 2)
    
    -- Content background
    local bodyY = theme.data.origin_y + theme.data.sidebar_gap
    local bodyH = theme.data.menu_height - theme.data.sidebar_gap
    renderer.draw_rect(theme.data.content_area.x, bodyY, theme.data.content_area.w, bodyH, theme.data.colors.bg_main, 15)
    renderer.draw_particles(theme.data.content_area.x, bodyY, theme.data.content_area.w, bodyH)
    
    -- Special rendering for Info tab
    if layout.currentTab and layout.currentTab.id == "info" then
        layout.draw_info_tab(contentX, contentY, contentW, contentH)
        state.scroll.max_y = 0
        state.scroll.y = 0
        return
    end
    
    -- Render subtabs for Heist tab
    local subtab_bar_height = 0
    local outfit_subtab_height = 0
    local groups_start_y = contentY
    if is_heist_tab then
        subtab_bar_height = layout.draw_subtab_bar(contentX, contentY, contentW)
        groups_start_y = contentY + subtab_bar_height
    elseif is_self_tab then
        subtab_bar_height = layout.draw_self_subtab_bar(contentX, contentY, contentW)
        groups_start_y = contentY + subtab_bar_height
        
        -- Draw second level subtabs (JSON/XML) when Outfits is selected
        if state.features.self_subtab == 2 then
            outfit_subtab_height = layout.draw_outfit_subtab_bar(contentX, groups_start_y, contentW)
            groups_start_y = groups_start_y + outfit_subtab_height
            subtab_bar_height = subtab_bar_height + outfit_subtab_height
        end
    elseif is_spawner_tab then
        subtab_bar_height = layout.draw_spawner_subtab_bar(contentX, contentY, contentW)
        groups_start_y = contentY + subtab_bar_height
    end
    
    -- Filter active groups
    local activeGroups = {}
    if layout.currentTab then
        if is_heist_tab then
            local subtab_map = {"cayo", "casino", "apartment", "doomsday", "agency", "autoshop", "cluckin", "knoway", "salvage"}
            local current_subtab = subtab_map[state.features.heist_subtab]
            for _, group in ipairs(groups) do
                if group.subtab_filter == current_subtab then
                    table.insert(activeGroups, group)
                end
            end
        elseif is_self_tab then
            -- First level: General (includes GTA+ group), Outfits
            if state.features.self_subtab == 1 then
                for _, group in ipairs(groups) do
                    if group.subtab_filter == "general" then
                        table.insert(activeGroups, group)
                    end
                end
            elseif state.features.self_subtab == 2 then
                local outfit_subtab_map = {"outfits_json", "outfits_xml"}
                local current_outfit_subtab = outfit_subtab_map[state.features.outfit_subtab]
                for _, group in ipairs(groups) do
                    if group.subtab_filter == current_outfit_subtab then
                        table.insert(activeGroups, group)
                    end
                end
            end
        elseif is_spawner_tab then
            -- Spawner subtabs: spawner, spawn_options, favorites
            local subtab_map = {"spawner", "spawn_options", "favorites"}
            local current_subtab = subtab_map[state.features.spawner_subtab]
            for _, group in ipairs(groups) do
                if group.subtab_filter == current_subtab then
                    table.insert(activeGroups, group)
                end
            end
        else
            activeGroups = groups
        end
    end
    
    -- Push clip for scrollable content (spawner same as heist/self: clip below subtab bar)
    local ox, oy = renderer.get_win_offset()
    local clip_y = (is_heist_tab or is_self_tab or is_spawner_tab) and groups_start_y or contentY
    local clip_h = contentH - subtab_bar_height
    gui.push_clip(helpers.vec(contentX + ox, clip_y + oy), helpers.vec(contentW, clip_h))
    
    local pendingDropdown = nil
    
    -- 2-column layout; collect scrollable groups for wheel hit-test
    local scrollable_group_rects = {}
    if #activeGroups > 0 then
        local col1_x = contentX
        local col2_x = contentX + contentW/2 + 10
        local col_w = contentW/2 - 10
        local col1_y = groups_start_y - state.scroll.y
        local col2_y = groups_start_y - state.scroll.y
        
        local total_h = 0
        
        for i, group in ipairs(activeGroups) do
            if group.update_item_visibility and type(group.update_item_visibility) == "function" then
                group.update_item_visibility(group.items)
            end
            local actual_h = layout.get_group_height(group)
            local max_h = group.max_h
            local needs_scroll = max_h and actual_h > max_h
            local display_h = needs_scroll and max_h or actual_h
            
            -- Spawner tab: masonry (place in column with smaller Y to remove large gap)
            local use_col2
            if is_spawner_tab then
                use_col2 = (col2_y < col1_y)
            else
                use_col2 = (i % 2 == 0)
            end
            local gX = use_col2 and col2_x or col1_x
            local gY = use_col2 and col2_y or col1_y
            
            if needs_scroll then
                local scroll_max = math_max(0, actual_h - max_h)
                if scroll_max > 0 then
                    table.insert(scrollable_group_rects, { group = group, x = gX, y = gY, w = col_w, h = display_h })
                end
            end
            
            -- Only draw if visible
            local available_height = contentH - subtab_bar_height
            local clip_start = groups_start_y
            if (gY + actual_h > clip_start) and (gY < clip_start + available_height) then
                local _, dd = layout.draw_group(group, gX, gY, col_w)
                if dd then pendingDropdown = dd end
            end
            
            if use_col2 then 
                col2_y = col2_y + actual_h + 15
            else 
                col1_y = col1_y + actual_h + 15 
            end
            
            total_h = math_max(col1_y, col2_y) - (groups_start_y - state.scroll.y)
        end
        
        local available_height = contentH - subtab_bar_height
        state.scroll.max_y = math_max(0, total_h - available_height)
    end
    
    gui.pop_clip()
    
    -- Mouse wheel: prefer scroll inside a group that has its own scroll (e.g. Spawn Options)
    local scroll_consumed = false
    if state.mouse.scroll_delta ~= 0 and not state.ui.active_dropdown then
        for _, r in ipairs(scrollable_group_rects or {}) do
            if input_module.is_hovered(r.x, r.y, r.w, r.h) then
                local grp = r.group
                if grp.scroll_max_y and grp.scroll_max_y > 0 then
                    local step = 40
                    grp.scroll_y = (grp.scroll_y or 0) + (state.mouse.scroll_delta * step)
                    if grp.scroll_y < 0 then grp.scroll_y = 0 end
                    if grp.scroll_y > grp.scroll_max_y then grp.scroll_y = grp.scroll_max_y end
                    state.mouse.scroll_delta = 0
                    scroll_consumed = true
                end
                break
            end
        end
    end
    -- Mouse wheel scroll for main content (only when not over a scrollable group)
    local content_scroll_area_y = (is_heist_tab or is_self_tab or is_spawner_tab) and groups_start_y or contentY
    local content_scroll_area_h = contentH - subtab_bar_height
    if not scroll_consumed and state.scroll.max_y > 0 and state.mouse.scroll_delta ~= 0 and not state.ui.active_dropdown then
        if input_module.is_hovered(contentX, content_scroll_area_y, contentW, content_scroll_area_h) then
            local step = 50
            state.scroll.y = state.scroll.y + (state.mouse.scroll_delta * step)
            if state.scroll.y < 0 then state.scroll.y = 0 end
            if state.scroll.y > state.scroll.max_y then state.scroll.y = state.scroll.max_y end
            state.mouse.scroll_delta = 0
        end
    end
    
    -- Scrollbar (wider hitbox for easier dragging)
    local sb_w = math_floor(6 * scale)
    local sb_hitbox_extra = math_floor(12 * scale)
    if state.scroll.max_y > 0 then
        local sbX = theme.data.origin_x + theme.data.menu_width - math_floor(12 * scale)
        local sbH = contentH - subtab_bar_height
        local sbY = groups_start_y
        
        local thumbH = math_max(40, (sbH / (sbH + state.scroll.max_y)) * sbH)
        local thumbY = sbY + (state.scroll.max_y > 0 and (state.scroll.y / state.scroll.max_y) * (sbH - thumbH) or 0)
        
        renderer.draw_rect(sbX, thumbY, sb_w, thumbH, theme.data.colors.accent, 3)
        
        if input_module.is_hovered(sbX - sb_hitbox_extra, sbY, sb_w + sb_hitbox_extra * 2, sbH) and state.mouse.clicked then
            state.scroll.is_dragging = true
        end
        if state.scroll.is_dragging and state.mouse.down then
            local my = state.mouse.y - oy
            local ratio = helpers.clamp((my - sbY) / sbH, 0, 1)
            state.scroll.y = ratio * state.scroll.max_y
        end
    end
    
    -- Draw dropdown options overlay (outside clip)
    if pendingDropdown then
        widgets.draw_dropdown_options(pendingDropdown, 0)
    end
end

function layout.get_current_tab()
    return layout.currentTab
end

function layout.set_current_tab(index)
    local visibleIndex = 0
    for _, tab in ipairs(layout.tabs) do
        if not tab.hidden then
            visibleIndex = visibleIndex + 1
            if visibleIndex == index then
                layout.currentTab = tab
                return
            end
        end
    end
end

return layout
