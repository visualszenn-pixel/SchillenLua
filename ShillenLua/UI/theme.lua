-- -------------------------------------------------------------------------
-- ShillenLua - UI/theme.lua
-- Theme configuration (colors, sizes, fonts)
-- -------------------------------------------------------------------------

local theme = {}

local BASE_WIDTH = 1920
local BASE_HEIGHT = 1080

-- Calculate screen scale based on resolution
function theme.get_screen_scale()
    local res = game.resolution()
    local scale_x = res.x / BASE_WIDTH
    local scale_y = res.y / BASE_HEIGHT
    return math.min(scale_x, scale_y)
end

-- Initialize theme with default values
function theme.init()
    local scale = theme.get_screen_scale()
    
    theme.data = {
        -- Font settings - Noto Sans SC supports Chinese & basic CJK
        font_path = "ShillenLua/Font/Noto_Sans_SC/static/NotoSansSC-Regular.ttf",
        font_scale_title = 26.0 * scale,
        font_scale_header = 18.0 * scale,
        font_scale_body = 16.0 * scale,
        font_scale_small = 14.0 * scale,
        
        -- Menu dimensions
        origin_x = math.floor((game.resolution().x - 950 * scale) / 2),
        origin_y = math.floor((game.resolution().y - 600 * scale) / 2),
        menu_width = math.floor(950 * scale),
        menu_height = math.floor(600 * scale),
        
        -- Sidebar
        sidebar_width = math.floor(100 * scale),
        sidebar_gap = math.floor(18 * scale),
        
        -- Content
        content_margin = math.floor(30 * scale),
        
        -- Item heights
        item_height = {
            toggle = math.floor(42 * scale),
            button = math.floor(45 * scale),
            slider = math.floor(58 * scale),
            dropdown = math.floor(45 * scale),
            header_padding = math.floor(36 * scale),
            label = math.floor(25 * scale)
        },
        
        -- Scale factor
        scale = scale,
        
        -- Theme: Midnight Blue
        colors = {
            bg_main = { r = 12, g = 15, b = 25, a = 250 },
            bg_sidebar = { r = 15, g = 20, b = 35, a = 255 },
            bg_panel = { r = 18, g = 25, b = 40, a = 255 },
            
            accent = { r = 52, g = 152, b = 219, a = 255 },
            accent_dim = { r = 52, g = 152, b = 219, a = 80 },
            
            text_main = { r = 250, g = 250, b = 255, a = 255 },
            text_sec = { r = 180, g = 190, b = 210, a = 255 },
            text_dim = { r = 120, g = 130, b = 150, a = 220 },
            
            white = { r = 255, g = 255, b = 255, a = 255 },
            btn_hover = { r = 255, g = 255, b = 255, a = 15 },
            border = { r = 30, g = 45, b = 65, a = 255 },
            scroll_track = { r = 0, g = 0, b = 0, a = 0 },
            
            -- Button colors
            btn_disabled = { r = 150, g = 30, b = 30, a = 255 },
            btn_disabled_hover = { r = 200, g = 50, b = 50, a = 255 },
            btn_green = { r = 30, g = 150, b = 30, a = 255 },
            btn_green_hover = { r = 50, g = 200, b = 50, a = 255 },
            
            -- Toggle colors
            toggle_inactive = { r = 40, g = 40, b = 50, a = 255 }
        }
    }
    
    -- Calculate content area
    local body_offset = theme.data.sidebar_gap
    theme.data.content_area = {
        x = theme.data.origin_x + theme.data.sidebar_width + theme.data.sidebar_gap,
        y = theme.data.origin_y + body_offset,
        w = theme.data.menu_width - theme.data.sidebar_width - theme.data.sidebar_gap,
        h = theme.data.menu_height - body_offset
    }
    
    -- Scrollbar position
    theme.data.scrollbar = {
        x = theme.data.origin_x + theme.data.menu_width - math.floor(8 * scale),
        y = theme.data.content_area.y + theme.data.content_margin,
        w = math.floor(4 * scale),
        h = theme.data.content_area.h - (theme.data.content_margin * 2)
    }
    
    return theme.data
end

-- Get scaled value
function theme.s(value)
    if not theme.data then theme.init() end
    return math.floor(value * theme.data.scale)
end

-- Update scale (call when resolution changes)
function theme.update_scale()
    theme.init()
end

-- Get color by name
function theme.get_color(name)
    if not theme.data then theme.init() end
    return theme.data.colors[name]
end

-- Initialize on load
theme.init()

return theme
