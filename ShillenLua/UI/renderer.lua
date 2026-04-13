-- -------------------------------------------------------------------------
-- ShillenLua - UI/renderer.lua
-- Rendering functions (rect, text, particles)
-- -------------------------------------------------------------------------

local renderer = {}

local state = require("ShillenLua.UI.state")
local theme = require("ShillenLua.UI.theme")
local helpers = require("ShillenLua.Lib.helpers")

-- [Lua 5.4] <const> for performance
local math_floor <const> = math.floor
local math_random <const> = math.random

-- Get window offset with animation
function renderer.get_win_offset()
    local anim_y_offset = (1.0 - state.animation.progress) * (30 * theme.data.scale)
    return state.window.x - theme.data.origin_x, (state.window.y - theme.data.origin_y) + anim_y_offset
end

-- Convert table to GUI color with optional animation alpha
function renderer.to_gui_color(c, use_anim)
    if not c then return color(255, 255, 255, 255) end
    local r, g, b, a = c.r or 255, c.g or 255, c.b or 255, c.a or 255
    if use_anim and state.animation then
        a = math_floor(a * state.animation.progress)
    end
    return color(r, g, b, a)
end

-- Draw filled rectangle
function renderer.draw_rect(x, y, w, h, col, rounding)
    if state.animation.progress < 0.01 then return end
    local ox, oy = renderer.get_win_offset()
    local r = gui.rect(helpers.vec(x + ox, y + oy), helpers.vec(w, h))
    r:color(renderer.to_gui_color(col, true))
    r:filled()
    if rounding then r:rounding(rounding) end
    r:draw()
end

-- Draw outline rectangle (exactly like original render_outline)
function renderer.draw_outline(x, y, w, h, col, thickness, rounding)
    if state.animation.progress < 0.01 then return end
    local ox, oy = renderer.get_win_offset()
    local r = gui.rect(helpers.vec(x + ox, y + oy), helpers.vec(w, h))
    r:color(renderer.to_gui_color(col, true))
    r:outline(thickness or 1, renderer.to_gui_color(col, true))
    if rounding then r:rounding(rounding) end
    r:draw()
end

-- Draw particles within clip region (exactly like original draw_particles)
function renderer.draw_particles(x, y, w, h)
    if not state.particles or #state.particles == 0 then return end
    if state.animation.progress < 0.01 then return end
    
    local ox, oy = renderer.get_win_offset()
    gui.push_clip(helpers.vec(x + ox, y + oy), helpers.vec(w, h))
    
    for _, p in ipairs(state.particles) do
        if p and p.x and p.y then
            local px = theme.data.origin_x + p.x
            local py = theme.data.origin_y + p.y
            -- Draw particle directly without using draw_rect to avoid double offset issues
            local r = gui.rect(helpers.vec(px + ox, py + oy), helpers.vec(p.size, p.size))
            local alpha = math_floor((p.alpha or 50) * state.animation.progress)
            r:color(color(255, 255, 255, alpha))
            r:filled()
            r:rounding(1)
            r:draw()
        end
    end
    
    gui.pop_clip()
end

-- Draw text
function renderer.draw_text(str, x, y, size, col, align)
    if not str or state.animation.progress < 0.01 then return end
    local ox, oy = renderer.get_win_offset()
    local t = gui.text(tostring(str))
        :position(helpers.vec(x + ox, y + oy))
        :color(renderer.to_gui_color(col, true))
        :scale(size or 1.0)
    
    if state.fonts.regular then
        t:font(state.fonts.regular)
    end
    
    if align == "center" and gui.justify then 
        t:justify(gui.justify.center)
    elseif align == "right" and gui.justify then 
        t:justify(gui.justify.right) 
    end
    
    t:draw()
    return t
end

function renderer.draw_image(img, x, y, w, h)
    if not img or state.animation.progress < 0.01 then return end
    local ok, result = pcall(function()
        local ox, oy = renderer.get_win_offset()
        local i = gui.image(img)
        if i then
            i:position(helpers.vec(x + ox, y + oy))
            i:size(helpers.vec(w, h))
            i:draw()
        end
    end)
    if not ok then
        return
    end
end

-- Particles initialized flag
local particles_initialized = false

-- Initialize particles
function renderer.init_particles(w, h, count)
    -- Only initialize once
    if particles_initialized and #state.particles > 0 then return end
    
    count = count or 60
    state.particles = {}
    
    for i = 1, count do
        table.insert(state.particles, {
            x = math_random(0, math_floor(w)),
            y = math_random(0, math_floor(h)),
            vx = (math_random() - 0.5) * 0.8,
            vy = (math_random() - 0.5) * 0.8,
            size = math_random(1, 3),
            alpha = math_random(20, 100)
        })
    end
    
    particles_initialized = true
end

-- Update particles
function renderer.update_particles(w, h)
    for _, p in ipairs(state.particles) do
        p.x = p.x + p.vx
        p.y = p.y + p.vy
        
        if p.x < 0 then p.x = w end
        if p.x > w then p.x = 0 end
        if p.y < 0 then p.y = h end
        if p.y > h then p.y = 0 end
    end
end


-- Manage particles (init + update)
function renderer.manage_particles(w, h)
    renderer.init_particles(w, h)
    renderer.update_particles(w, h)
end

-- Force reset particles (use sparingly)
function renderer.reset_particles()
    particles_initialized = false
    state.particles = {}
end

-- Load font
function renderer.load_font(path)
    if state.font_load_attempted then return end
    state.font_load_attempted = true
    
    -- Check if gui.load_font exists
    if not gui or not gui.load_font then
        return
    end
    
    if path and path ~= "" then
        local status, font = pcall(gui.load_font, path, 50.0)
        if status and font then
            state.fonts.regular = font
        end
    end
end

-- Ensure assets are loaded
function renderer.ensure_assets()
    if state.font_load_attempted then return end
    renderer.load_font(theme.data.font_path)
end

-- Scaled value shortcut
function renderer.s(value)
    return theme.s(value)
end

-- Get color shortcut
function renderer.get_color(name)
    return theme.get_color(name)
end

return renderer
