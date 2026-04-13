local module = {}

-- [Lexis API] (1:1 ClickUI)
local invoker = rawget(_G, "invoker")
local util = rawget(_G, "util")
local request = rawget(_G, "request")
local native = rawget(_G, "native")

local function does_entity_exist(entity)
    if not entity or entity == 0 then return false end
    -- Try native API first (Lexis)
    if native and native.does_entity_exist then
        local ok, r = pcall(native.does_entity_exist, entity)
        if ok then return r end
    end
    -- Fallback to invoker
    if invoker and invoker.call then
        local ok, result = pcall(function()
            local exists_result = invoker.call(0xD42BD6EB2E0F0537, entity) -- DOES_ENTITY_EXIST
            return exists_result and exists_result.bool
        end)
        return ok and result
    end
    return true -- assume exists if no API available
end

local function ensure_control(vehicle)
    if request and request.control and vehicle and vehicle ~= 0 then
        pcall(request.control, vehicle, true)
    end
end

function module.apply_max_performance(vehicle)
    if not does_entity_exist(vehicle) then return false end

    ensure_control(vehicle)

    if invoker and invoker.call then
        pcall(function()
            invoker.call(0x1F2AA07F00B3217A, vehicle, 0)
            if util and util.yield then
                util.yield(10)
            end
        end)
    end

    if invoker and invoker.call then
        for _, slot in ipairs({11, 12, 13, 15, 16}) do
            pcall(function()
                local ok, count = pcall(function()
                    local result = invoker.call(0xE38E9162A2500646, vehicle, slot)
                    return result and result.int
                end)
                if ok and count and count > 0 then
                    invoker.call(0x6AF0636DDEDCB6DD, vehicle, slot, count - 1, false)
                    if util and util.yield then
                        util.yield(0)
                    end
                end
            end)
        end
    end

    if invoker and invoker.call then
        pcall(function()
            invoker.call(0x2A1F4F37F95BAD08, vehicle, 18, true)
        end)
    end

    if invoker and invoker.call then
        pcall(function()
            invoker.call(0x6E1CF12F52CFB5C5, vehicle, false)
        end)
    end

    return true
end

function module.apply_max_visual_upgrades(vehicle)
    if not does_entity_exist(vehicle) then return false end

    ensure_control(vehicle)

    if invoker and invoker.call then
        pcall(function()
            invoker.call(0x1F2AA07F00B3217A, vehicle, 0)
            if util and util.yield then
                util.yield(10)
            end
        end)
    end

    local visual_slots = {
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10,
        14, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37,
    }

    if invoker and invoker.call then
        for _, slot in ipairs(visual_slots) do
            pcall(function()
                local ok, count = pcall(function()
                    local result = invoker.call(0xE38E9162A2500646, vehicle, slot)
                    return result and result.int
                end)
                if ok and count and count > 0 then
                    invoker.call(0x6AF0636DDEDCB6DD, vehicle, slot, count - 1, false)
                    if util and util.yield then
                        util.yield(0)
                    end
                end
            end)
        end
    end

    if invoker and invoker.call then
        pcall(function()
            local ok, count = pcall(function()
                local result = invoker.call(0xE38E9162A2500646, vehicle, 48)
                return result and result.int
            end)
            if ok and count and count > 0 then
                invoker.call(0x6AF0636DDEDCB6DD, vehicle, 48, count - 1, false)
                pcall(function()
                    local livery_hash_result = invoker.call(0xD24D37CC275948CC, "SET_VEHICLE_LIVERY")
                    if livery_hash_result and livery_hash_result.int then
                        invoker.call(livery_hash_result.int, vehicle, count - 1)
                    end
                end)
            end
        end)
    end

    return true
end

module.NEON_PRESETS = {
    { name = "None",         value = nil },
    { name = "White",        value = { r = 255, g = 255, b = 255 } },
    { name = "Blue",         value = { r = 0, g = 0, b = 255 } },
    { name = "Electric Blue", value = { r = 0, g = 150, b = 255 } },
    { name = "Mint Green",   value = { r = 0, g = 255, b = 140 } },
    { name = "Lime Green",   value = { r = 0, g = 255, b = 0 } },
    { name = "Yellow",       value = { r = 255, g = 255, b = 0 } },
    { name = "Golden",       value = { r = 255, g = 200, b = 0 } },
    { name = "Orange",       value = { r = 255, g = 100, b = 0 } },
    { name = "Red",          value = { r = 255, g = 0, b = 0 } },
    { name = "Pink",         value = { r = 255, g = 0, b = 255 } },
    { name = "Hot Pink",     value = { r = 255, g = 50, b = 150 } },
    { name = "Purple",       value = { r = 150, g = 0, b = 255 } },
}

module.XENON_PRESETS = {
    { name = "Default",       id = -1 },
    { name = "White",         id = 0 },
    { name = "Blue",          id = 1 },
    { name = "Electric Blue", id = 2 },
    { name = "Mint Green",    id = 3 },
    { name = "Lime Green",    id = 4 },
    { name = "Yellow",        id = 5 },
    { name = "Golden",        id = 6 },
    { name = "Orange",        id = 7 },
    { name = "Red",           id = 8 },
    { name = "Pony Pink",     id = 9 },
    { name = "Hot Pink",      id = 10 },
    { name = "Purple",        id = 11 },
    { name = "Blacklight",    id = 12 },
}

function module.set_neon_enabled(vehicle, position, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x2AA720E4287BF269, vehicle, position, enabled)
    end)
    return true
end

function module.set_all_neons_enabled(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    for i = 0, 3 do
        module.set_neon_enabled(vehicle, i, enabled)
    end
    return true
end

function module.set_neon_color(vehicle, r, g, b)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    pcall(function()
        invoker.call(0x8E0A582209A62695, vehicle, r, g, b)
    end)
    return true
end

function module.set_xenon_enabled(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x2A1F4F37F95BAD08, vehicle, 22, enabled)
    end)
    return true
end

function module.set_xenon_color(vehicle, color_index)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    if color_index ~= nil and color_index >= 0 then
        module.set_xenon_enabled(vehicle, true)
    end
    pcall(function()
        invoker.call(0xE41033B25D003A07, vehicle, color_index)
    end)
    return true
end

function module.apply_vehicle_preset(vehicle, xenon_color_index, neon_color_index)
    if not does_entity_exist(vehicle) then return false end

    ensure_control(vehicle)

    if xenon_color_index and module.XENON_PRESETS then
        local xenon_preset = module.XENON_PRESETS[xenon_color_index]
        if xenon_preset then
            if xenon_preset.id == -1 then
                module.set_xenon_enabled(vehicle, false)
            else
                module.set_xenon_color(vehicle, xenon_preset.id)
            end
        end
    end

    if neon_color_index and module.NEON_PRESETS then
        local neon_preset = module.NEON_PRESETS[neon_color_index]
        if neon_preset and neon_preset.value then
            module.set_neon_color(vehicle, neon_preset.value.r, neon_preset.value.g, neon_preset.value.b)
            module.set_all_neons_enabled(vehicle, true)
        else
            module.set_all_neons_enabled(vehicle, false)
        end
    end

    if util and util.yield then
        util.yield(0)
    end

    return true
end

function module.clean_vehicle(vehicle)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x79D3B596FE44EE8B, vehicle, 0.0)
    end)
    return true
end

function module.set_bulletproof_tires(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x6E1CF12F52CFB5C5, vehicle, not enabled)
    end)
    return true
end

function module.set_invincible(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x3882114BDE571AD4, vehicle, enabled)
    end)
    return true
end

function module.set_radio_enabled(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x3B988190C0AA6C0B, vehicle, enabled == true)
    end)
    return true
end

--- Set vehicle lights (0=off, 1=normal on, 2=high beam)
function module.set_vehicle_lights(vehicle, light_state)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x34E710FF01247C5A, vehicle, light_state)
    end)
    return true
end

--- Set license plate text (max 8 chars in-game)
function module.set_plate_text(vehicle, text)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(0x95A88F0B409CDA47, vehicle, text and tostring(text):sub(1, 8) or "")
    end)
    return true
end

--- Design / Livery (zakładka Design u mechanika) – slot mod 48
--- Używamy GET_NUM_VEHICLE_MODS / SET_VEHICLE_MOD(48) zamiast SET_VEHICLE_LIVERY, żeby na pewno ustawić ten sam paintjob co w zakładce Design
local GET_NUM_VEHICLE_MODS = 0xE38E9162A2500646
local SET_VEHICLE_MOD_KIT = 0x1F2AA07F00B3217A
local SET_VEHICLE_MOD = 0x6AF0636DDEDCB6DD
local LIVERY_MOD_SLOT = 48

function module.get_livery_count(vehicle)
    if not does_entity_exist(vehicle) then return 0 end
    if not invoker or not invoker.call then return 0 end
    local count = 0
    pcall(function()
        local res = invoker.call(GET_NUM_VEHICLE_MODS, vehicle, LIVERY_MOD_SLOT)
        if res and (res.int ~= nil or res.uint ~= nil) then
            count = res.int or res.uint or 0
        end
    end)
    return count
end

function module.set_livery(vehicle, livery_index)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    if livery_index == nil or livery_index < 0 then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_MOD_KIT, vehicle, 0)
        invoker.call(SET_VEHICLE_MOD, vehicle, LIVERY_MOD_SLOT, livery_index, false)
    end)
    return true
end

-- -------------------------------------------------------------------------
-- Vehicle colors (1:1 ClickUI Spawn)
-- -------------------------------------------------------------------------
local SET_VEHICLE_COLOURS = 0x4F1D4BE3A7F24601
local SET_VEHICLE_CUSTOM_PRIMARY_COLOUR = 0x7141766F91D15BEA
local SET_VEHICLE_CUSTOM_SECONDARY_COLOUR = 0x36CED73BFED89754
local SET_VEHICLE_EXTRA_COLOURS = 0x2036F561ADD12E33

function module.set_vehicle_color(vehicle, primary_id, secondary_id)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_COLOURS, vehicle, primary_id or 0, secondary_id or 0)
    end)
    return true
end

function module.set_custom_primary_color(vehicle, r, g, b)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_CUSTOM_PRIMARY_COLOUR, vehicle, r or 0, g or 0, b or 0)
    end)
    return true
end

function module.set_custom_secondary_color(vehicle, r, g, b)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_CUSTOM_SECONDARY_COLOUR, vehicle, r or 0, g or 0, b or 0)
    end)
    return true
end

function module.set_pearlescent_color(vehicle, color_id)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_EXTRA_COLOURS, vehicle, color_id or 0, 0)
    end)
    return true
end

function module.set_wheel_color(vehicle, color_id)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_EXTRA_COLOURS, vehicle, 0, color_id or 0)
    end)
    return true
end

--- Set pearlescent and wheel color in one call (native takes both; avoids overwriting)
function module.set_extra_colors(vehicle, pearlescent_id, wheel_color_id)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_EXTRA_COLOURS, vehicle, pearlescent_id or 0, wheel_color_id or 0)
    end)
    return true
end

-- Paint presets (Shillen – different from ClickUI: other names & RGB)
module.PAINT_PRESETS = {
    { name = "None",            value = nil },
    { name = "Carbon Black",     value = { r = 12, g = 12, b = 12 } },
    { name = "Snow White",       value = { r = 250, g = 250, b = 252 } },
    { name = "Racing Red",       value = { r = 255, g = 25, b = 25 } },
    { name = "Forest Green",     value = { r = 0, g = 180, b = 70 } },
    { name = "Midnight Blue",    value = { r = 0, g = 45, b = 130 } },
    { name = "Sunburst Yellow",  value = { r = 255, g = 225, b = 0 } },
    { name = "Tangerine",        value = { r = 255, g = 140, b = 0 } },
    { name = "Violet",           value = { r = 140, g = 0, b = 200 } },
    { name = "Rose",             value = { r = 255, g = 100, b = 165 } },
    { name = "Turquoise",        value = { r = 0, g = 230, b = 230 } },
    { name = "Brass",            value = { r = 255, g = 200, b = 55 } },
    { name = "Platinum",         value = { r = 198, g = 198, b = 208 } },
    { name = "Obsidian",         value = { r = 18, g = 18, b = 22 } },
    { name = "Polished Chrome",  value = { r = 228, g = 228, b = 235 } },
}

-- Chameleon presets (Shillen – different names than ClickUI; same game IDs)
module.CHAMELEON_PRESETS = {
    { name = "None",                    id = -1 },
    { name = "Red Anodized",            id = 161 },
    { name = "Wine Anodized",           id = 162 },
    { name = "Purple Anodized",         id = 163 },
    { name = "Blue Anodized",           id = 164 },
    { name = "Green Anodized",          id = 165 },
    { name = "Lime Anodized",           id = 166 },
    { name = "Copper Anodized",         id = 167 },
    { name = "Bronze Anodized",         id = 168 },
    { name = "Champagne Anodized",      id = 169 },
    { name = "Gold Anodized",           id = 170 },
    { name = "Flip Green/Blue",         id = 171 },
    { name = "Flip Green/Red",          id = 172 },
    { name = "Flip Green/Brown",        id = 173 },
    { name = "Flip Green/Turquoise",    id = 174 },
    { name = "Flip Green/Purple",       id = 175 },
    { name = "Flip Teal/Purple",        id = 176 },
    { name = "Flip Turquoise/Red",      id = 177 },
    { name = "Flip Turquoise/Purple",   id = 178 },
    { name = "Flip Cyan/Purple",        id = 179 },
    { name = "Flip Blue/Pink",          id = 180 },
    { name = "Flip Blue/Green",         id = 181 },
    { name = "Flip Purple/Red",         id = 182 },
    { name = "Flip Purple/Green",       id = 183 },
    { name = "Flip Magenta/Green",      id = 184 },
    { name = "Flip Magenta/Yellow",     id = 185 },
    { name = "Flip Burgundy/Green",     id = 186 },
    { name = "Flip Magenta/Cyan",       id = 187 },
    { name = "Flip Copper/Purple",      id = 188 },
    { name = "Flip Magenta/Orange",     id = 189 },
    { name = "Flip Red/Orange",         id = 190 },
    { name = "Flip Orange/Purple",      id = 191 },
    { name = "Flip Orange/Blue",        id = 192 },
    { name = "Flip White/Purple",       id = 193 },
    { name = "Flip Red/Rainbow",        id = 194 },
    { name = "Flip Blue/Rainbow",       id = 195 },
    { name = "Pearl Dark Green",        id = 196 },
    { name = "Pearl Dark Teal",         id = 197 },
    { name = "Pearl Dark Blue",         id = 198 },
    { name = "Pearl Dark Purple",       id = 199 },
    { name = "Pearl Oil Slick",         id = 200 },
    { name = "Pearl Light Green",       id = 201 },
    { name = "Pearl Light Blue",        id = 202 },
    { name = "Pearl Light Purple",      id = 203 },
    { name = "Pearl Light Pink",        id = 204 },
    { name = "Prismatic Off White",     id = 205 },
    { name = "Pearl Pink",              id = 206 },
    { name = "Pearl Yellow",            id = 207 },
    { name = "Pearl Green",             id = 208 },
    { name = "Pearl Blue",              id = 209 },
    { name = "Pearl Cream",             id = 210 },
    { name = "Prismatic White",         id = 211 },
    { name = "Prismatic Graphite",      id = 212 },
    { name = "Prismatic Dark Blue",     id = 213 },
    { name = "Prismatic Dark Purple",   id = 214 },
}

function module.build_dropdown_options(preset_table, translate_fn)
    local options = {}
    for i, preset in ipairs(preset_table or {}) do
        local name = preset.name
        options[i] = (type(translate_fn) == "function" and translate_fn(name)) or name
    end
    return options
end

-- -------------------------------------------------------------------------
-- Wheels (same native hashes as ClickUI)
-- -------------------------------------------------------------------------

local SET_VEHICLE_WHEEL_TYPE = 0x487EB21CC7295BA1
local SET_VEHICLE_MOD_KIT = 0x1F2AA07F00B3217A
local SET_VEHICLE_MOD = 0x6AF0636DDEDCB6DD
local GET_VEHICLE_MOD = 0x772960298DA26FDB

function module.set_wheel_type(vehicle, wheel_type)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_WHEEL_TYPE, vehicle, wheel_type)
    end)
    return true
end

function module.set_front_wheels(vehicle, wheel_index, custom_tires)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_MOD_KIT, vehicle, 0)
        invoker.call(SET_VEHICLE_MOD, vehicle, 23, wheel_index, custom_tires or false)
    end)
    return true
end

-- Helper: motorcycle = vehicle class 8 (1:1 ClickUI)
local GET_VEHICLE_CLASS = 0x29439776AAA00A62
local function is_motorcycle(vehicle)
    if not invoker or not invoker.call then return false end
    local ok, r = pcall(function()
        local res = invoker.call(GET_VEHICLE_CLASS, vehicle)
        if res and (res.int ~= nil or type(res) == "number") then
            return (res.int or res) == 8
        end
        return false
    end)
    return ok and r
end

-- Custom tires (tire variant e.g. whitewall) - 1:1 ClickUI: SET_VEHICLE_CUSTOM_TYRES if available, else re-apply mod 23/24 with variation
function module.set_custom_tires(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    local flag = enabled == true
    pcall(function()
        invoker.call(SET_VEHICLE_MOD_KIT, vehicle, 0)
        -- GET_VEHICLE_MOD returns mod index (0-based or -1 for stock); handle Lexis invoker .int or raw
        local function get_mod_index(slot)
            local res = invoker.call(GET_VEHICLE_MOD, vehicle, slot)
            if not res then return -1 end
            if type(res.int) == "number" then return res.int end
            if type(res) == "number" then return res end
            return -1
        end
        local front_idx = get_mod_index(23)
        invoker.call(SET_VEHICLE_MOD, vehicle, 23, front_idx, flag)
        if is_motorcycle(vehicle) then
            local rear_idx = get_mod_index(24)
            invoker.call(SET_VEHICLE_MOD, vehicle, 24, rear_idx, flag)
        end
    end)
    return true
end

-- Tire smoke: same native hashes as ClickUI (TOGGLE_VEHICLE_MOD, SET_VEHICLE_TYRE_SMOKE_COLOR)
local TOGGLE_VEHICLE_MOD = 0x2A1F4F37F95BAD08
local SET_VEHICLE_TYRE_SMOKE_COLOR = 0xB5BA80F839791C0F

function module.set_tire_smoke_enabled(vehicle, enabled)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(TOGGLE_VEHICLE_MOD, vehicle, 20, enabled)
    end)
    return true
end

function module.set_tire_smoke_color(vehicle, r, g, b)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        -- Same as ClickUI: enable mod first, then set color
        invoker.call(TOGGLE_VEHICLE_MOD, vehicle, 20, true)
        invoker.call(SET_VEHICLE_TYRE_SMOKE_COLOR, vehicle, r, g, b)
    end)
    return true
end

-- -------------------------------------------------------------------------
-- Window Tint (same as ClickUI: direct native hash, 0-based tint_level)
-- -------------------------------------------------------------------------

local SET_VEHICLE_WINDOW_TINT = 0x57C51E6BAD752696

module.WINDOW_TINTS = {
    "None",
    "Pure Black",
    "Dark Smoke",
    "Light Smoke",
    "Stock",
    "Limo",
    "Green",
}

function module.set_window_tint(vehicle, tint_level)
    if not does_entity_exist(vehicle) then return false end
    if not invoker or not invoker.call then return false end
    ensure_control(vehicle)
    pcall(function()
        invoker.call(SET_VEHICLE_WINDOW_TINT, vehicle, tint_level)
    end)
    return true
end

-- -------------------------------------------------------------------------
-- Speed (1:1 ClickUI – keep velocity on spawn)
-- -------------------------------------------------------------------------

local GET_ENTITY_VELOCITY = 0x4805D2B1D8CF94A9
local SET_VEHICLE_FORWARD_SPEED = 0xAB54A438726D25D5

function module.get_speed(vehicle)
    if not does_entity_exist(vehicle) then return 0 end
    -- Try native API first (Lexis/Stand)
    if native and native.get_entity_velocity then
        local ok, vel = pcall(native.get_entity_velocity, vehicle)
        if ok and vel then
            local x, y, z = vel.x or 0, vel.y or 0, vel.z or 0
            return math.sqrt(x * x + y * y + z * z)
        end
    end
    -- Fallback to invoker
    if invoker and invoker.call then
        local ok, r = pcall(invoker.call, GET_ENTITY_VELOCITY, vehicle)
        if ok and r then
            local v = r.scr_vec3 or r.vec3 or r
            if v and (v.x ~= nil or v[1] ~= nil) then
                local x = v.x or v[1] or 0
                local y = v.y or v[2] or 0
                local z = v.z or v[3] or 0
                return math.sqrt(x * x + y * y + z * z)
            end
        end
    end
    return 0
end

function module.set_forward_speed(vehicle, speed)
    if not does_entity_exist(vehicle) then return false end
    if not speed or speed <= 0 then return false end
    ensure_control(vehicle)
    -- Try native API first (Lexis/Stand)
    if native and native.set_vehicle_forward_speed then
        local ok = pcall(native.set_vehicle_forward_speed, vehicle, speed)
        if ok then return true end
    end
    -- Fallback to invoker
    if invoker and invoker.call then
        pcall(function()
            invoker.call(SET_VEHICLE_FORWARD_SPEED, vehicle, speed)
        end)
        return true
    end
    return false
end

-- -------------------------------------------------------------------------
-- Presets
-- -------------------------------------------------------------------------

module.SMOKE_PRESETS = {
    { name = "None",         value = nil },
    { name = "White",        value = { r = 255, g = 255, b = 255 } },
    { name = "Black",        value = { r = 20, g = 20, b = 20 } },
    { name = "Blue",         value = { r = 0, g = 150, b = 255 } },
    { name = "Yellow",       value = { r = 255, g = 255, b = 0 } },
    { name = "Orange",       value = { r = 255, g = 128, b = 0 } },
    { name = "Red",          value = { r = 255, g = 0, b = 0 } },
    { name = "Green",        value = { r = 0, g = 255, b = 0 } },
    { name = "Purple",       value = { r = 150, g = 0, b = 255 } },
    { name = "Pink",         value = { r = 255, g = 50, b = 150 } },
    { name = "Patriot",      value = { r = 0, g = 0, b = 255 } },
}

module.WHEEL_TYPES = {
    { name = "Stock",         id = -1 },
    { name = "Sport",         id = 0 },
    { name = "Muscle",        id = 1 },
    { name = "Lowrider",      id = 2 },
    { name = "SUV",           id = 3 },
    { name = "Offroad",       id = 4 },
    { name = "Tuner",         id = 5 },
    { name = "Biker",         id = 6 },
    { name = "High End",      id = 7 },
    { name = "Benny's Original", id = 8 },
    { name = "Benny's Bespoke", id = 9 },
    { name = "Open Wheel",    id = 10 },
    { name = "Street",        id = 11 },
    { name = "Track",         id = 12 },
}

return module
