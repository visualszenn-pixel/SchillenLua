-- -------------------------------------------------------------------------
-- ShillenLua - Lib/helpers.lua
-- Common helper functions
-- -------------------------------------------------------------------------

local helpers = {}

-- [Lua 5.4] <const> for performance
local math_floor <const> = math.floor
local math_min <const> = math.min
local math_max <const> = math.max
local math_abs <const> = math.abs

-- Get script base path
function helpers.get_path(path)
    local base = paths.script
    local drive, rest = base:match("^([A-Z]:)(.*)")
    if drive then
        base = drive:lower() .. rest
    end
    return base .. path
end

-- Linear interpolation
function helpers.lerp(a, b, t)
    return a + (b - a) * t
end

-- Clamp value between min and max
function helpers.clamp(value, min_val, max_val)
    return math_max(min_val, math_min(max_val, value))
end

-- Create vector2
function helpers.vec(x, y)
    return vec2(x, y)
end

-- Safe yield
function helpers.safe_yield(ms)
    if util and util.yield then
        pcall(util.yield, ms or 0)
        return true
    end
    return false
end

-- Safe garbage collection
function helpers.safe_gc(mode, arg)
    if collectgarbage then
        pcall(collectgarbage, mode, arg)
    end
end

-- Get multiplayer prefix
function helpers.get_mp_prefix()
    local char = account.char()
    if char == 0 then
        return "MP0_"
    else
        return "MP1_"
    end
end

-- Load image safely
function helpers.load_image(path)
    if not path or path == "" then return nil end
    
    local full_path = path
    local status, img = pcall(gui.load_image, full_path)
    if status and img then
        return img
    end
    
    if not path:match("^[A-Za-z]:") then
        full_path = helpers.get_path(path:match("ui/components/.*") or path)
        status, img = pcall(gui.load_image, full_path)
        if status and img then return img end
    end
    
    return nil
end

-- Convert table to GUI color
function helpers.to_gui_color(c, alpha_mult)
    if not c then return color(255, 255, 255, 255) end
    local r, g, b, a = c.r or 255, c.g or 255, c.b or 255, c.a or 255
    if alpha_mult then
        a = math_floor(a * alpha_mult)
    end
    return color(r, g, b, a)
end

-- Check if point is within rectangle
function helpers.point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

return helpers
