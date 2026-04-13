local Spawner = {}

local state = require("ShillenLua.UI.state")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")
local layout = require("ShillenLua.UI.layout")
local vehicle_customizer = require("ShillenLua.Utils.VehicleCustomizer")

local json_lib = nil
pcall(function() json_lib = require("ShillenLua.Lib.json") end)

-- [Lexis API] (1:1 ClickUI)
local joaat = rawget(_G, "joaat")
local scr_vec3 = rawget(_G, "scr_vec3")
local invoker = rawget(_G, "invoker")
local util = rawget(_G, "util")
local request = rawget(_G, "request")
local native = rawget(_G, "native")
local pointer_int = rawget(_G, "pointer_int")
local notify = rawget(_G, "notify")

local function t(key, default)
    return locale.t(key, default)
end

-- Favorites: persist to config (same path style as locale)
local FAVORITES_FILE = "ShillenLua/spawner_favorites.json"
Spawner.favorites_list = {}

local function read_file(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*all")
    file:close()
    return content
end

local function write_file(path, content)
    local file = io.open(path, "w")
    if not file then return false end
    file:write(content)
    file:close()
    return true
end

local function load_favorites()
    local content = read_file(FAVORITES_FILE)
    if not content or not json_lib or not json_lib.decode then
        Spawner.favorites_list = {}
        return
    end
    local ok, decoded = pcall(json_lib.decode, content)
    if ok and decoded and type(decoded) == "table" then
        Spawner.favorites_list = decoded
    else
        Spawner.favorites_list = {}
    end
end

local function save_favorites()
    if not json_lib or not json_lib.encode then return false end
    local ok, str = pcall(json_lib.encode, Spawner.favorites_list)
    if ok and str then
        return write_file(FAVORITES_FILE, str)
    end
    return false
end

local vehicles_data = nil
local function load_vehicles_data()
    if not vehicles_data then
        local success, data = pcall(require, "ShillenLua.Data.vehicles")
        if success and data then
            vehicles_data = data
        end
    end
    return vehicles_data
end


local spawn_state = {
    loading = false,
    last_spawned = nil,
    
    delete_old_vehicle = true,
    teleport_to_vehicle = true,
    spawn_in_air = true,
    engine_on = true,
    selected_category = 1,
    selected_vehicle = 1,
    max_performance = true,
    max_upgrade = true,
    use_preset = true,
    xenon_color = 3,
    neon_color = 3,
    clean_vehicle = true,
    bulletproof_tires = true,
    vehicle_godmode = true,
    radio_off = true,
    keep_velocity = true,
    -- Wheel presets
    wheel_type = 1,
    wheel_index = -1,
    custom_tires = true,
    tire_smoke_color = 4, -- Blue
    -- Window tint (1=None, 2=Pure Black default)
    window_tint = 2,
    -- Design / Paintjob (napisy na aucie, zakładka Design u mechanika); indeks 0–20, domyślnie 9
    design_index = 9,
    -- Color (1:1 ClickUI Spawn) – default: ciemny niebieski
    color_mode = 2,             -- 1=Classic, 2=Custom RGB, 3=Chameleon
    primary_color = 1,
    secondary_color = 1,
    primary_color_rgb = { r = 0, g = 50, b = 120, a = 255 },   -- ciemny niebieski
    secondary_color_rgb = { r = 0, g = 30, b = 90, a = 255 },  -- ciemny niebieski (ciemniejszy)
    pearlescent_id = 0,
    wheel_color_id = 0,
    chameleon_paint = 1,
}

local two_seater_vehicles = {}
local four_seater_vehicles = {}

-- Quick Spawn: 2-osobowe tylko 2-osobowe, 4-osobowe tylko 4-osobowe
-- 2-seater: Super + Sport_Classic + Sport (ciekawe 2-miejscowe)
-- 4-seater: Sedan + Suv + Coupe (ciekawe 4-miejscowe)
-- Czarna lista "gruzów" wykluczona z Random 2 / Random 4
local quick_spawn_blacklist_2 = {
    ["voltic2"] = true,   -- Rocket Voltic (specjalny)
    ["scramjet"] = true,  -- Scramjet (skaczący)
    ["vigilante"] = true, -- Vigilante (broń)
    ["ignus2"] = true,    -- Weaponized Ignus
}
local quick_spawn_blacklist_4 = {
    ["asea"] = true, ["asea2"] = true,
    ["emperor"] = true, ["emperor3"] = true, ["Emperor2"] = true,
    ["ingot"] = true, ["premier"] = true, ["primo"] = true, ["primo2"] = true,
    ["regina"] = true, ["stanier"] = true, ["stratum"] = true, ["washington"] = true,
    ["intruder"] = true, ["romero"] = true, ["stretch"] = true, ["limo2"] = true,
    ["BjXL"] = true, ["Seminole"] = true, ["seminole2"] = true, ["fq2"] = true,
    ["gresley"] = true, ["MESA"] = true, ["mesa2"] = true, ["patriot"] = true,
    ["patriot2"] = true, ["radi"] = true, ["dorado"] = true,
}
local function build_quick_spawn_lists()
    local data = load_vehicles_data()
    if not data or not data.VEHICLES then return end

    local two_seater_categories = {"Super", "Sport_Classic", "Sport"}
    local four_seater_categories = {"Sedan", "Suv", "Coupe"}

    two_seater_vehicles = {}
    four_seater_vehicles = {}

    for _, cat in ipairs(two_seater_categories) do
        if data.VEHICLES[cat] then
            for _, veh in ipairs(data.VEHICLES[cat]) do
                if veh.model and not quick_spawn_blacklist_2[veh.model] then
                    table.insert(two_seater_vehicles, veh.model)
                end
            end
        end
    end

    for _, cat in ipairs(four_seater_categories) do
        if data.VEHICLES[cat] then
            for _, veh in ipairs(data.VEHICLES[cat]) do
                if veh.model and not quick_spawn_blacklist_4[veh.model] then
                    local found = false
                    for _, existing in ipairs(four_seater_vehicles) do
                        if existing == veh.model then
                            found = true
                            break
                        end
                    end
                    if not found then
                        table.insert(four_seater_vehicles, veh.model)
                    end
                end
            end
        end
    end
end

-- Native hashes 1:1 with ClickUI (spawn flow)
local PLAYER_PED_ID = 0xD80958FC74E988A6
local GET_ENTITY_COORDS = 0x3FEF770D40960D5A
local GET_ENTITY_HEADING = 0xE83D4F9BA2A38914
local GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS = 0x1899F328B0E12848
local GET_HASH_KEY = 0xD24D37CC275948CC
local REQUEST_MODEL = 0x963D27A58DF860AC
local HAS_MODEL_LOADED = 0x98A4EB5D89A0C952
local CREATE_VEHICLE = 0xAF35D0D2583051B0
local SET_MODEL_AS_NO_LONGER_NEEDED = 0xE532F5D78798DAAB
local HAVE_VEHICLE_MODS_STREAMED_IN = 0x9A83F5F9963775EF
local IS_THIS_MODEL_A_PLANE = 0xA0948AB42D7BA0DE
local IS_THIS_MODEL_A_HELI = 0xDCE4334788AF94EA
local SET_VEHICLE_ENGINE_ON = 0x2497C4717C8B881E
local SET_PED_INTO_VEHICLE = 0x9A7D091411C5F684
local SPAWN_DISTANCE = 5.0
local MAX_SPAWN_ALTITUDE = 2400.0

--- Get player ped, coords and heading (1:1 ClickUI - native API first)
local function get_player_spawn_info()
    local ped = nil
    local coords = nil
    local heading = 0

    -- Try native API first (Lexis/Stand)
    if native and native.player_ped_id then
        local ok, p = pcall(native.player_ped_id)
        if ok and p and p ~= 0 then ped = p end
    end
    -- Fallback to invoker
    if not ped and invoker and invoker.call then
        local ok, r = pcall(invoker.call, PLAYER_PED_ID)
        if ok and r then
            ped = (type(r) == "number" and r ~= 0) and r or (r.int and r.int ~= 0 and r.int or nil)
        end
    end
    if not ped or ped == 0 then return nil, nil, 0 end

    -- Get coords - native API first
    if native and native.get_entity_coords then
        local ok, c = pcall(native.get_entity_coords, ped, true)
        if ok and c and c.x then
            coords = { x = c.x, y = c.y, z = c.z }
        end
    end
    -- Fallback to invoker
    if not coords and invoker and invoker.call then
        local ok, pos = pcall(invoker.call, GET_ENTITY_COORDS, ped, true)
        if ok and pos then
            local v = pos.scr_vec3 or pos.vec3 or pos
            if v and v.x then
                coords = { x = v.x, y = v.y, z = v.z }
            end
        end
    end
    if not coords then return ped, nil, 0 end

    -- Get heading - native API first
    if native and native.get_entity_heading then
        local ok, h = pcall(native.get_entity_heading, ped)
        if ok and h then heading = h end
    elseif invoker and invoker.call then
        local ok, h = pcall(invoker.call, GET_ENTITY_HEADING, ped)
        if ok and h then heading = h.float or h.int or h or 0 end
    end

    return ped, coords, heading
end

--- Spawn position in front of player (1:1 ClickUI calc_spawn_position)
local function calc_spawn_position(ped, distance)
    distance = distance or SPAWN_DISTANCE
    if not ped or ped == 0 then return nil end
    -- Try native API first (Lexis)
    if native and native.get_offset_from_entity_in_world_coords then
        local ok, front = pcall(native.get_offset_from_entity_in_world_coords, ped, 0, distance, 0)
        if ok and front and front.x then
            return { x = front.x, y = front.y, z = front.z }
        end
    end
    -- Fallback to invoker with scr_vec3 (1:1 ClickUI)
    if scr_vec3 and invoker and invoker.call then
        local ok, r = pcall(function()
            local offset = scr_vec3(0, distance, 0)
            return invoker.call(GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS, ped, offset)
        end)
        if ok and r then
            local v = r.scr_vec3 or r.vec3 or r
            if v and v.x then
                return { x = v.x, y = v.y, z = v.z }
            end
        end
    end
    return nil
end

local function get_player_ped()
    local ped = select(1, get_player_spawn_info())
    return ped
end

--- Current vehicle the player is in (1:1 ClickUI get_current_vehicle)
local GET_VEHICLE_PED_IS_IN = 0x9A9112A0FE9A4713

local function get_current_vehicle()
    local ped = get_player_ped()
    if not ped or ped == 0 then return nil end
    -- Try native API first (Lexis)
    if native and native.get_vehicle_ped_is_in then
        local ok, veh = pcall(native.get_vehicle_ped_is_in, ped, false)
        if ok and veh and veh ~= 0 then return veh end
    end
    -- Fallback to invoker
    if invoker and invoker.call then
        local r = invoker.call(GET_VEHICLE_PED_IS_IN, ped, false)
        if r then
            local v = (type(r) == "number" and r ~= 0) and r or (r.int and r.int ~= 0 and r.int or nil)
            if v and v ~= 0 then return v end
        end
    end
    return nil
end

local function delete_vehicle_by_handle(handle)
    if not handle or handle == 0 then return false end
    local success = pcall(function()
        local exists_result = invoker.call(0xD42BD6EB2E0F0537, handle)
        if not exists_result or not exists_result.bool then return end
        if request and request.control then request.control(handle, true) end
        invoker.call(0xAD738C3085FE7E11, handle, false, true)
        local ptr = pointer_int()
        ptr.value = handle
        invoker.call(0xEA386986E786A54F, ptr)
        ptr:free()
    end)
    return success
end


local function spawn_vehicle(vehicle_model, category_name)
    if spawn_state.loading then
        if notify then notify.push("Vehicle Spawner", t("spawner.spawning", "Spawning vehicle..."), 2000) end
        return false
    end
    spawn_state.loading = true

    -- 1:1 ClickUI: Use joaat() for hash (faster and more reliable)
    local hash = joaat and joaat(vehicle_model)
    if not hash or hash == 0 then
        -- Fallback to GET_HASH_KEY native
        if invoker and invoker.call then
            local hash_result = invoker.call(GET_HASH_KEY, vehicle_model)
            hash = hash_result and (hash_result.int or hash_result) or nil
        end
    end
    if not hash or hash == 0 then
        if notify then notify.push("Vehicle Spawner", t("spawner.invalid_model", "Invalid vehicle name: ") .. tostring(vehicle_model), 2000) end
        spawn_state.loading = false
        return false
    end
    local old_vehicle = spawn_state.delete_old_vehicle and spawn_state.last_spawned or nil

    util.create_job(function()
        -- 1:1 ClickUI: Save speed before deleting old vehicle
        local saved_speed = 0
        if spawn_state.keep_velocity and spawn_state.teleport_to_vehicle then
            local current_vehicle = get_current_vehicle()
            if current_vehicle and current_vehicle ~= 0 and vehicle_customizer and vehicle_customizer.get_speed then
                saved_speed = vehicle_customizer.get_speed(current_vehicle) or 0
            end
        end

        -- 1:1 ClickUI: Delete old vehicle FIRST (before getting player info)
        if old_vehicle then
            delete_vehicle_by_handle(old_vehicle)
            spawn_state.last_spawned = nil
        end

        -- 1:1 ClickUI: Get player info
        local ped, coords, heading = get_player_spawn_info()
        if not coords then
            if notify then notify.push("Vehicle Spawner", t("spawner.cannot_get_position", "Cannot get player position"), 2000) end
            spawn_state.loading = false
            return
        end

        -- 1:1 ClickUI: Calculate spawn position
        local spawn_coords = calc_spawn_position(ped, SPAWN_DISTANCE)
        if not spawn_coords then
            spawn_coords = {
                x = coords.x - math.sin(math.rad(heading)) * SPAWN_DISTANCE,
                y = coords.y + math.cos(math.rad(heading)) * SPAWN_DISTANCE,
                z = coords.z
            }
        end

        -- 1:1 ClickUI: Aircraft spawn in air (only when spawn_in_air and teleport_to_vehicle)
        if spawn_state.spawn_in_air and spawn_state.teleport_to_vehicle then
            local is_aircraft = false
            -- Try native API first
            if native then
                if native.is_this_model_a_plane then
                    local ok, r = pcall(native.is_this_model_a_plane, hash)
                    if ok and r then is_aircraft = true end
                end
                if not is_aircraft and native.is_this_model_a_heli then
                    local ok, r = pcall(native.is_this_model_a_heli, hash)
                    if ok and r then is_aircraft = true end
                end
            end
            -- Fallback to invoker
            if not is_aircraft and invoker and invoker.call then
                local plane_ok, plane_r = pcall(invoker.call, IS_THIS_MODEL_A_PLANE, hash)
                local heli_ok, heli_r = pcall(invoker.call, IS_THIS_MODEL_A_HELI, hash)
                if (plane_ok and plane_r and plane_r.bool) or (heli_ok and heli_r and heli_r.bool) then
                    is_aircraft = true
                end
            end
            if is_aircraft then
                local target_z = spawn_coords.z + 200.0
                spawn_coords.z = (target_z > MAX_SPAWN_ALTITUDE) and MAX_SPAWN_ALTITUDE or target_z
            end
        end

        -- Fast model load: request.model (Lexis streaming) or native poll with minimal yield
        local model_loaded = false
        if request and request.model then
            local ok, res = pcall(request.model, hash)
            model_loaded = ok and res
        end
        if not model_loaded and invoker and invoker.call then
            local REQUEST_MODEL = 0x963D27A58DF860AC
            local HAS_MODEL_LOADED = 0x98A4EB5D89A0C952
            pcall(invoker.call, REQUEST_MODEL, hash)
            local deadline = os.clock() + 2.0
            while os.clock() < deadline do
                local ok, loaded = pcall(invoker.call, HAS_MODEL_LOADED, hash)
                if ok and loaded and loaded.bool then model_loaded = true break end
                if util and util.yield then util.yield(0) end
            end
        end
        if not model_loaded then
            if notify then notify.push("Vehicle Spawner", t("spawner.model_load_failed", "Model loading failed: ") .. tostring(vehicle_model), 2000) end
            spawn_state.loading = false
            return
        end

        -- 1:1 ClickUI: Create vehicle with scr_vec3
        local vehicle = 0
        -- Try native API first (Lexis)
        if native and native.create_vehicle and scr_vec3 then
            local vec = scr_vec3(spawn_coords.x or 0, spawn_coords.y or 0, spawn_coords.z or 0)
            local ok, res = pcall(native.create_vehicle, hash, vec, heading or 0.0, true, true, false)
            if ok and res and res ~= 0 then vehicle = res end
        end
        -- Fallback to invoker
        if vehicle == 0 and scr_vec3 and invoker and invoker.call then
            local vec = scr_vec3(spawn_coords.x or 0, spawn_coords.y or 0, spawn_coords.z or 0)
            local ok, res = pcall(invoker.call, CREATE_VEHICLE, hash, vec, heading or 0.0, true, true, false)
            if ok and res then
                vehicle = (type(res) == "number" and res ~= 0) and res or (res.int and res.int ~= 0 and res.int or 0)
            end
        end

        if vehicle == 0 then
            if notify then notify.push("Vehicle Spawner", t("spawner.spawn_failed", "Vehicle spawn failed"), 2000) end
            spawn_state.loading = false
            return
        end

        -- 1:1 ClickUI: SET_MODEL_AS_NO_LONGER_NEEDED
        if native and native.set_model_as_no_longer_needed then
            pcall(native.set_model_as_no_longer_needed, hash)
        elseif invoker and invoker.call then
            pcall(function() invoker.call(SET_MODEL_AS_NO_LONGER_NEEDED, hash) end)
        end

        spawn_state.last_spawned = vehicle

        -- SET_VEHICLE_MOD_KIT only if max_performance (needed before apply_max_performance)
        if spawn_state.max_performance and invoker and invoker.call then
            pcall(function() invoker.call(0x1F2AA07F00B3217A, vehicle, 0) end)
        end

        -- Engine on
        if spawn_state.engine_on then
            if native and native.set_vehicle_engine_on then
                pcall(native.set_vehicle_engine_on, vehicle, true, true, false)
            elseif invoker and invoker.call then
                pcall(function() invoker.call(SET_VEHICLE_ENGINE_ON, vehicle, true, true, false) end)
            end
        end

        -- INSTANT: Teleport + keep velocity first (user in car immediately, like ClickUI)
        if spawn_state.teleport_to_vehicle and ped and ped ~= 0 then
            if native and native.set_ped_into_vehicle then
                pcall(native.set_ped_into_vehicle, ped, vehicle, -1)
            elseif invoker and invoker.call then
                pcall(function() invoker.call(SET_PED_INTO_VEHICLE, ped, vehicle, -1) end)
            end
            if saved_speed > 0 and vehicle_customizer and vehicle_customizer.set_forward_speed then
                vehicle_customizer.set_forward_speed(vehicle, saved_speed)
            end
        end

        -- Apply spawn options after teleport (no delay for user)
        if vehicle_customizer then
            pcall(function()
                if spawn_state.max_performance then
                    vehicle_customizer.apply_max_performance(vehicle)
                end
                if spawn_state.max_upgrade then
                    vehicle_customizer.apply_max_visual_upgrades(vehicle)
                end
                if spawn_state.clean_vehicle then
                    vehicle_customizer.clean_vehicle(vehicle)
                end
                if spawn_state.bulletproof_tires then
                    vehicle_customizer.set_bulletproof_tires(vehicle, true)
                end
                if spawn_state.vehicle_godmode then
                    vehicle_customizer.set_invincible(vehicle, true)
                end
                if spawn_state.use_preset then
                    -- Colors (1:1 ClickUI apply_vehicle_preset)
                    if spawn_state.color_mode == 1 then
                        local primary_preset = vehicle_customizer.PAINT_PRESETS and vehicle_customizer.PAINT_PRESETS[spawn_state.primary_color]
                        if primary_preset and primary_preset.value then
                            vehicle_customizer.set_custom_primary_color(vehicle, primary_preset.value.r, primary_preset.value.g, primary_preset.value.b)
                        end
                        local secondary_preset = vehicle_customizer.PAINT_PRESETS and vehicle_customizer.PAINT_PRESETS[spawn_state.secondary_color]
                        if secondary_preset and secondary_preset.value then
                            vehicle_customizer.set_custom_secondary_color(vehicle, secondary_preset.value.r, secondary_preset.value.g, secondary_preset.value.b)
                        end
                    elseif spawn_state.color_mode == 2 then
                        vehicle_customizer.set_custom_primary_color(vehicle,
                            spawn_state.primary_color_rgb.r or 0, spawn_state.primary_color_rgb.g or 0, spawn_state.primary_color_rgb.b or 0)
                        vehicle_customizer.set_custom_secondary_color(vehicle,
                            spawn_state.secondary_color_rgb.r or 0, spawn_state.secondary_color_rgb.g or 0, spawn_state.secondary_color_rgb.b or 0)
                    else
                        local chameleon_preset = vehicle_customizer.CHAMELEON_PRESETS and vehicle_customizer.CHAMELEON_PRESETS[spawn_state.chameleon_paint]
                        if chameleon_preset and chameleon_preset.id and chameleon_preset.id >= 161 then
                            vehicle_customizer.set_vehicle_color(vehicle, chameleon_preset.id, chameleon_preset.id)
                        end
                    end
                    if vehicle_customizer.set_extra_colors then
                        vehicle_customizer.set_extra_colors(vehicle, spawn_state.pearlescent_id or 0, spawn_state.wheel_color_id or 0)
                    else
                        vehicle_customizer.set_pearlescent_color(vehicle, spawn_state.pearlescent_id or 0)
                        vehicle_customizer.set_wheel_color(vehicle, spawn_state.wheel_color_id or 0)
                    end
                    if vehicle_customizer.XENON_PRESETS and spawn_state.xenon_color then
                        local xenon_preset = vehicle_customizer.XENON_PRESETS[spawn_state.xenon_color]
                        if xenon_preset then
                            if xenon_preset.id == -1 then
                                vehicle_customizer.set_xenon_enabled(vehicle, false)
                            else
                                vehicle_customizer.set_xenon_color(vehicle, xenon_preset.id)
                            end
                        end
                    end
                    if vehicle_customizer.NEON_PRESETS and spawn_state.neon_color then
                        local neon_preset = vehicle_customizer.NEON_PRESETS[spawn_state.neon_color]
                        if neon_preset and neon_preset.value then
                            vehicle_customizer.set_neon_color(vehicle, neon_preset.value.r, neon_preset.value.g, neon_preset.value.b)
                            vehicle_customizer.set_all_neons_enabled(vehicle, true)
                        else
                            vehicle_customizer.set_all_neons_enabled(vehicle, false)
                        end
                    end
                    if vehicle_customizer.WHEEL_TYPES and spawn_state.wheel_type then
                        local wheel_preset = vehicle_customizer.WHEEL_TYPES[spawn_state.wheel_type]
                        if wheel_preset then
                            vehicle_customizer.set_wheel_type(vehicle, wheel_preset.id)
                        end
                    end
                    vehicle_customizer.set_front_wheels(vehicle, spawn_state.wheel_index or -1, spawn_state.custom_tires)
                    if vehicle_customizer.SMOKE_PRESETS and spawn_state.tire_smoke_color then
                        local smoke_preset = vehicle_customizer.SMOKE_PRESETS[spawn_state.tire_smoke_color]
                        if smoke_preset and smoke_preset.value then
                            vehicle_customizer.set_tire_smoke_color(vehicle, smoke_preset.value.r, smoke_preset.value.g, smoke_preset.value.b)
                        else
                            vehicle_customizer.set_tire_smoke_enabled(vehicle, false)
                        end
                    end
                    if spawn_state.window_tint then
                        vehicle_customizer.set_window_tint(vehicle, spawn_state.window_tint - 1)
                    end
                end
                if spawn_state.radio_off then
                    vehicle_customizer.set_radio_enabled(vehicle, false)
                end
                -- Tablica rejestracyjna zawsze "SHILLEN" (w każdym przypadku)
                if vehicle_customizer.set_plate_text then
                    vehicle_customizer.set_plate_text(vehicle, "SHILLEN")
                end
                -- Napisy / wzór na aucie (Design u mechanika) – indeks z opcji spawnowania (domyślnie 9).
                if vehicle_customizer.get_livery_count and vehicle_customizer.set_livery then
                    if util and util.yield then util.yield(0) end
                    local livery_count = vehicle_customizer.get_livery_count(vehicle)
                    if livery_count > 0 then
                        local idx = math.floor(spawn_state.design_index or 9)
                        idx = math.max(0, math.min(idx, livery_count - 1))
                        vehicle_customizer.set_livery(vehicle, idx)
                        if util and util.yield then util.yield(0) end
                        vehicle_customizer.set_livery(vehicle, idx)
                    end
                end
                -- Ponowne nałożenie kolorów (tylko kolor lakieru – nie zmienia napisów/Designu)
                if spawn_state.use_preset then
                    if spawn_state.color_mode == 1 then
                        local primary_preset = vehicle_customizer.PAINT_PRESETS and vehicle_customizer.PAINT_PRESETS[spawn_state.primary_color]
                        if primary_preset and primary_preset.value then
                            vehicle_customizer.set_custom_primary_color(vehicle, primary_preset.value.r, primary_preset.value.g, primary_preset.value.b)
                        end
                        local secondary_preset = vehicle_customizer.PAINT_PRESETS and vehicle_customizer.PAINT_PRESETS[spawn_state.secondary_color]
                        if secondary_preset and secondary_preset.value then
                            vehicle_customizer.set_custom_secondary_color(vehicle, secondary_preset.value.r, secondary_preset.value.g, secondary_preset.value.b)
                        end
                    elseif spawn_state.color_mode == 2 then
                        vehicle_customizer.set_custom_primary_color(vehicle,
                            spawn_state.primary_color_rgb.r or 0, spawn_state.primary_color_rgb.g or 0, spawn_state.primary_color_rgb.b or 0)
                        vehicle_customizer.set_custom_secondary_color(vehicle,
                            spawn_state.secondary_color_rgb.r or 0, spawn_state.secondary_color_rgb.g or 0, spawn_state.secondary_color_rgb.b or 0)
                    else
                        local chameleon_preset = vehicle_customizer.CHAMELEON_PRESETS and vehicle_customizer.CHAMELEON_PRESETS[spawn_state.chameleon_paint]
                        if chameleon_preset and chameleon_preset.id and chameleon_preset.id >= 161 then
                            vehicle_customizer.set_vehicle_color(vehicle, chameleon_preset.id, chameleon_preset.id)
                        end
                    end
                end
                -- Światła przednie włączone (na końcu; 2 = on jak w ClickUI)
                if vehicle_customizer.set_vehicle_lights then
                    vehicle_customizer.set_vehicle_lights(vehicle, 2)
                end
            end)
        end

        if notify then notify.push("Vehicle Spawner", "Spawned: " .. vehicle_model, 2000) end
        spawn_state.loading = false
    end)
    
    return true
end

function Spawner.init(ui)
    load_vehicles_data()
    build_quick_spawn_lists()
    if math.randomseed then
        math.randomseed(os.time())
    end
end

function Spawner.build_ui(ui)
    local spawnerTab = ui.tab("spawner", t("tabs.spawner", "Spawner"), "ShillenLua/Icons/spawner.png")
    
    local data = load_vehicles_data()
    if not data or not data.CATEGORIES or not data.VEHICLES then
        local gError = ui.group(spawnerTab, t("spawner.error", "Error"))
        ui.label(gError, t("spawner.data_not_loaded", "Vehicle data not loaded"), {r=255, g=100, b=100, a=255})
        return spawnerTab
    end
    
    local gSpawner = ui.group(spawnerTab, t("spawner.vehicle_spawner", "Vehicle Spawner"), nil, nil, nil, nil, "spawner")
    local gFavorites = ui.group(spawnerTab, t("spawner.favorites", "Favorites"), nil, nil, nil, nil, "favorites")
    
    load_favorites()
    
    local function refresh_favorites()
        layout.clear_group(gFavorites)
        if #Spawner.favorites_list == 0 then
            ui.label(gFavorites, t("spawner.favorites_empty", "No favorites. Add vehicles from the Spawner tab."), {r=150, g=150, b=150, a=255})
        else
            for i, fav in ipairs(Spawner.favorites_list) do
                local label = (fav.display_name or fav.model or "?") .. " (" .. (fav.category or "?") .. ")"
                local fav_model, fav_category = fav.model, fav.category
                local remove_idx = i
                ui.button_row(gFavorites, "fav_row_" .. i, {
                    { label = label, onClick = function()
                        if fav_model and fav_category then
                            spawn_vehicle(fav_model, fav_category)
                        end
                    end, tooltip = t("spawner.spawn_vehicle_desc", "Spawn the selected vehicle") },
                    { label = t("spawner.remove_from_favorites", "Remove"), onClick = function()
                        table.remove(Spawner.favorites_list, remove_idx)
                        save_favorites()
                        refresh_favorites()
                        if notify then notify.push(t("spawner.favorites", "Favorites"), t("spawner.removed_from_favorites", "Removed from favorites"), 2000) end
                    end, tooltip = t("spawner.remove_from_favorites_desc", "Remove from favorites list"), color = { r = 200, g = 60, b = 60, a = 255 } }
                })
            end
        end
    end
    Spawner.refresh_favorites = function() refresh_favorites() end
    
    local category_options = {}
    for i, cat in ipairs(data.CATEGORIES) do
        category_options[i] = cat
    end
    
    local vehicle_dropdown_ref = nil
    
    local function update_vehicle_dropdown(category_idx)
        if not vehicle_dropdown_ref then
            for _, item in ipairs(gSpawner.items) do
                if item.id == "spawner_vehicle" then
                    vehicle_dropdown_ref = item
                    break
                end
            end
        end
        
        if vehicle_dropdown_ref then
            local selected_cat = data.CATEGORIES[category_idx]
            if selected_cat and data.VEHICLES[selected_cat] then
                local vehicles = data.VEHICLES[selected_cat]
                
                local vehicle_options = {}
                for i, veh in ipairs(vehicles) do
                    local display_name = veh.display_name or veh.name or veh.model
                    vehicle_options[i] = display_name
                end
                
                vehicle_dropdown_ref.options = vehicle_options
                if #vehicle_options > 0 then
                    spawn_state.selected_vehicle = 1
                    vehicle_dropdown_ref.value = 1
                else
                    vehicle_dropdown_ref.value = 1
                end
            end
        end
    end
    
    ui.dropdown(gSpawner, "spawner_category", t("spawner.category", "Category"), category_options, spawn_state.selected_category, function(selected_option)
        local category_idx = 1
        for i, opt in ipairs(category_options) do
            if opt == selected_option then
                category_idx = i
                break
            end
        end
        
        spawn_state.selected_category = category_idx
        spawn_state.selected_vehicle = 1
        update_vehicle_dropdown(category_idx)
    end)
    
    local selected_cat = data.CATEGORIES[spawn_state.selected_category]
    if selected_cat and data.VEHICLES[selected_cat] then
        local vehicles = data.VEHICLES[selected_cat]
        
        local vehicle_options = {}
        for i, veh in ipairs(vehicles) do
            local display_name = veh.display_name or veh.name or veh.model
            vehicle_options[i] = display_name
        end
        
        if #vehicle_options > 0 then
            vehicle_dropdown_ref = ui.dropdown(gSpawner, "spawner_vehicle", t("spawner.select_vehicle", "Select Vehicle"), vehicle_options, spawn_state.selected_vehicle, function(selected_option)
                local vehicle_idx = 1
                if vehicle_dropdown_ref and vehicle_dropdown_ref.options then
                    for i, opt in ipairs(vehicle_dropdown_ref.options) do
                        if opt == selected_option then
                            vehicle_idx = i
                            break
                        end
                    end
                end
                spawn_state.selected_vehicle = vehicle_idx
            end)
            
            ui.button(gSpawner, "spawn_vehicle", t("spawner.spawn_vehicle", "Spawn Vehicle"), function()
                local current_cat = data.CATEGORIES[spawn_state.selected_category]
                if current_cat and data.VEHICLES[current_cat] then
                    local current_vehicles = data.VEHICLES[current_cat]
                    local veh = current_vehicles[spawn_state.selected_vehicle]
                    if veh and veh.model then
                        spawn_vehicle(veh.model, current_cat)
                    end
                end
            end, t("spawner.spawn_vehicle_desc", "Spawn the selected vehicle"))
            ui.button(gSpawner, "add_to_favorites", t("spawner.add_to_favorites", "Add to Favorites"), function()
                local current_cat = data.CATEGORIES[spawn_state.selected_category]
                if current_cat and data.VEHICLES[current_cat] then
                    local current_vehicles = data.VEHICLES[current_cat]
                    local veh = current_vehicles[spawn_state.selected_vehicle]
                    if veh and veh.model then
                        local display_name = veh.display_name or veh.name or veh.model
                        for _, fav in ipairs(Spawner.favorites_list) do
                            if fav.category == current_cat and fav.vehicle_idx == spawn_state.selected_vehicle then
                                if notify then notify.push(t("spawner.favorites", "Favorites"), t("spawner.already_in_favorites", "Already in favorites"), 2000) end
                                return
                            end
                        end
                        table.insert(Spawner.favorites_list, {
                            category = current_cat,
                            category_idx = spawn_state.selected_category,
                            vehicle_idx = spawn_state.selected_vehicle,
                            model = veh.model,
                            display_name = display_name
                        })
                        save_favorites()
                        if Spawner.refresh_favorites then Spawner.refresh_favorites() end
                        if notify then notify.push(t("spawner.favorites", "Favorites"), display_name .. " " .. t("spawner.added_to_favorites", "added to favorites"), 2000) end
                    end
                end
            end, t("spawner.add_to_favorites_desc", "Save current category and vehicle to Favorites"))
        else
            ui.label(gSpawner, t("spawner.no_vehicles", "No vehicles in this category"), {r=255, g=200, b=100, a=255})
        end
    else
        ui.label(gSpawner, t("spawner.invalid_category", "Invalid category"), {r=255, g=100, b=100, a=255})
    end
    local gSpawnOptions = ui.group(spawnerTab, t("spawner.spawn_options", "Spawn Options"), nil, nil, nil, nil, "spawn_options")
    
    ui.toggle(gSpawnOptions, "teleport_to_vehicle", t("spawner.teleport_to_vehicle", "Teleport to Vehicle"), spawn_state.teleport_to_vehicle, function(value)
        spawn_state.teleport_to_vehicle = value
    end, t("spawner.teleport_to_vehicle_desc", "Warp into spawned vehicle automatically"))

    ui.toggle(gSpawnOptions, "keep_velocity", t("spawner.keep_velocity", "Keep Velocity"), spawn_state.keep_velocity, function(value)
        spawn_state.keep_velocity = value
    end, t("spawner.keep_velocity_desc", "Maintain speed when switching vehicles"))
    
    ui.toggle(gSpawnOptions, "delete_old_vehicle", t("spawner.delete_old_vehicle", "Delete Old Vehicle"), spawn_state.delete_old_vehicle, function(value)
        spawn_state.delete_old_vehicle = value
    end, t("spawner.delete_old_vehicle_desc", "Remove previous vehicle when spawning new one"))
    
    ui.toggle(gSpawnOptions, "max_performance", t("spawner.max_performance", "Max Performance"), spawn_state.max_performance, function(value)
        spawn_state.max_performance = value
    end, t("spawner.max_performance_desc", "Apply max engine, brakes, transmission upgrades"))
    
    ui.toggle(gSpawnOptions, "max_upgrade", t("spawner.max_upgrade", "Max Upgrade"), spawn_state.max_upgrade, function(value)
        spawn_state.max_upgrade = value
    end, t("spawner.max_upgrade_desc", "Apply all visual and performance mods"))
    
    ui.toggle(gSpawnOptions, "use_preset", t("spawner.use_preset", "Enable Preset"), spawn_state.use_preset, function(value)
        spawn_state.use_preset = value
    end, t("spawner.use_preset_desc", "Apply color, neon, xenon and other presets when spawning"))

    ui.slider(gSpawnOptions, "spawner_design_index", t("spawner.design_paintjob", "Design (Paintjob)"), 0, 20, spawn_state.design_index, function(val)
        spawn_state.design_index = math.floor(val)
    end, t("spawner.design_paintjob_desc", "Index 0–20: napisy/wzór na karoserii (zakładka Design u mechanika). Domyślnie 9."), 1)

    -- Color group (1:1 ClickUI Spawn – połączone z Enable Preset)
    local COLOR_MODES = { t("spawner.color_classic", "Classic Colors"), t("spawner.color_rgb", "Custom RGB"), t("spawner.color_chameleon", "Chameleon Paint") }
    local paint_options = (vehicle_customizer and vehicle_customizer.build_dropdown_options and vehicle_customizer.PAINT_PRESETS) and vehicle_customizer.build_dropdown_options(vehicle_customizer.PAINT_PRESETS) or {}
    local chameleon_options = (vehicle_customizer and vehicle_customizer.build_dropdown_options and vehicle_customizer.CHAMELEON_PRESETS) and vehicle_customizer.build_dropdown_options(vehicle_customizer.CHAMELEON_PRESETS) or {}
    
    local gColor = ui.group(spawnerTab, t("spawner.color", "Color"), nil, nil, nil, nil, "spawn_options")
    
    if #paint_options > 0 then
        ui.dropdown(gColor, "spawner_color_mode", t("spawner.color_mode", "Color Mode"), COLOR_MODES, spawn_state.color_mode, function(selected_option)
            local idx = 1
            for i, opt in ipairs(COLOR_MODES) do
                if opt == selected_option then idx = i break end
            end
            spawn_state.color_mode = idx
        end)
        -- Classic: Primary + Secondary presets
        ui.dropdown(gColor, "spawner_primary_color", t("spawner.primary_color", "Primary"), paint_options, spawn_state.primary_color, function(selected_option)
            local idx = 1
            for i, opt in ipairs(paint_options) do
                if opt == selected_option then idx = i break end
            end
            spawn_state.primary_color = idx
        end)
        ui.dropdown(gColor, "spawner_secondary_color", t("spawner.secondary_color", "Secondary"), paint_options, spawn_state.secondary_color, function(selected_option)
            local idx = 1
            for i, opt in ipairs(paint_options) do
                if opt == selected_option then idx = i break end
            end
            spawn_state.secondary_color = idx
        end)
        -- Custom RGB sliders (used when Color Mode = 2)
        ui.slider(gColor, "spawner_primary_r", t("spawner.primary_r", "Primary R"), 0, 255, spawn_state.primary_color_rgb.r or 0, function(v)
            spawn_state.primary_color_rgb = spawn_state.primary_color_rgb or {} spawn_state.primary_color_rgb.r = math.floor(v)
        end, nil, 1)
        ui.slider(gColor, "spawner_primary_g", t("spawner.primary_g", "Primary G"), 0, 255, spawn_state.primary_color_rgb.g or 0, function(v)
            spawn_state.primary_color_rgb = spawn_state.primary_color_rgb or {} spawn_state.primary_color_rgb.g = math.floor(v)
        end, nil, 1)
        ui.slider(gColor, "spawner_primary_b", t("spawner.primary_b", "Primary B"), 0, 255, spawn_state.primary_color_rgb.b or 0, function(v)
            spawn_state.primary_color_rgb = spawn_state.primary_color_rgb or {} spawn_state.primary_color_rgb.b = math.floor(v)
        end, nil, 1)
        ui.slider(gColor, "spawner_secondary_r", t("spawner.secondary_r", "Secondary R"), 0, 255, spawn_state.secondary_color_rgb.r or 0, function(v)
            spawn_state.secondary_color_rgb = spawn_state.secondary_color_rgb or {} spawn_state.secondary_color_rgb.r = math.floor(v)
        end, nil, 1)
        ui.slider(gColor, "spawner_secondary_g", t("spawner.secondary_g", "Secondary G"), 0, 255, spawn_state.secondary_color_rgb.g or 0, function(v)
            spawn_state.secondary_color_rgb = spawn_state.secondary_color_rgb or {} spawn_state.secondary_color_rgb.g = math.floor(v)
        end, nil, 1)
        ui.slider(gColor, "spawner_secondary_b", t("spawner.secondary_b", "Secondary B"), 0, 255, spawn_state.secondary_color_rgb.b or 0, function(v)
            spawn_state.secondary_color_rgb = spawn_state.secondary_color_rgb or {} spawn_state.secondary_color_rgb.b = math.floor(v)
        end, nil, 1)
        -- Chameleon (used when Color Mode = 3)
        if #chameleon_options > 0 then
            ui.dropdown(gColor, "spawner_chameleon", t("spawner.chameleon_paint", "Chameleon Paint"), chameleon_options, spawn_state.chameleon_paint, function(selected_option)
                local idx = 1
                for i, opt in ipairs(chameleon_options) do
                    if opt == selected_option then idx = i break end
                end
                spawn_state.chameleon_paint = idx
            end)
        end
        ui.slider(gColor, "spawner_pearlescent", t("spawner.pearlescent", "Pearlescent"), 0, 159, spawn_state.pearlescent_id, function(val)
            spawn_state.pearlescent_id = math.floor(val)
        end, nil, 1)
        ui.slider(gColor, "spawner_wheel_color", t("spawner.wheel_color", "Wheel Color"), 0, 159, spawn_state.wheel_color_id, function(val)
            spawn_state.wheel_color_id = math.floor(val)
        end, nil, 1)
        -- Zmiana wyglądu zakładki w zależności od Color Mode (Classic / Custom RGB / Chameleon)
        gColor.update_item_visibility = function(items)
            local mode = spawn_state.color_mode or 1
            for _, item in ipairs(items) do
                local id = item.id
                if id == "spawner_color_mode" or id == "spawner_pearlescent" or id == "spawner_wheel_color" then
                    item.hidden = false
                elseif mode == 1 then
                    item.hidden = not (id == "spawner_primary_color" or id == "spawner_secondary_color")
                elseif mode == 2 then
                    item.hidden = not (id == "spawner_primary_r" or id == "spawner_primary_g" or id == "spawner_primary_b" or id == "spawner_secondary_r" or id == "spawner_secondary_g" or id == "spawner_secondary_b")
                else
                    item.hidden = id ~= "spawner_chameleon"
                end
            end
        end
    end
    
    ui.toggle(gSpawnOptions, "clean_vehicle", t("spawner.clean_vehicle", "Clean Vehicle"), spawn_state.clean_vehicle, function(value)
        spawn_state.clean_vehicle = value
    end, t("spawner.clean_vehicle_desc", "Remove dirt and damage from spawned vehicle"))
    
    ui.toggle(gSpawnOptions, "bulletproof_tires", t("spawner.bulletproof_tires", "Bulletproof Tires"), spawn_state.bulletproof_tires, function(value)
        spawn_state.bulletproof_tires = value
    end, t("spawner.bulletproof_tires_desc", "Tires cannot be shot out"))
    
    ui.toggle(gSpawnOptions, "vehicle_godmode", t("spawner.vehicle_godmode", "Vehicle God Mode"), spawn_state.vehicle_godmode, function(value)
        spawn_state.vehicle_godmode = value
    end, t("spawner.vehicle_godmode_desc", "Vehicle becomes invincible"))
    
    ui.toggle(gSpawnOptions, "radio_off", t("spawner.radio_off", "Radio Off"), spawn_state.radio_off, function(value)
        spawn_state.radio_off = value
    end, t("spawner.radio_off_desc", "Disable radio when entering vehicle"))
    
    ui.toggle(gSpawnOptions, "spawn_in_air", t("spawner.spawn_in_air", "Aircraft Spawn in Air"), spawn_state.spawn_in_air, function(value)
        spawn_state.spawn_in_air = value
    end, t("spawner.spawn_in_air_desc", "Spawn planes and helicopters airborne"))
    
    local gLights = ui.group(spawnerTab, t("spawner.lights", "Lights"), nil, nil, nil, nil, "spawn_options")
    
    local function build_dropdown_options(presets)
        local options = {}
        for i, preset in ipairs(presets) do
            options[i] = preset.name
        end
        return options
    end
    
    local xenon_options = vehicle_customizer and build_dropdown_options(vehicle_customizer.XENON_PRESETS) or {}
    local neon_options = vehicle_customizer and build_dropdown_options(vehicle_customizer.NEON_PRESETS) or {}
    
    if #xenon_options > 0 then
        ui.dropdown(gLights, "spawner_xenon", t("spawner.xenon_headlights", "Xenon Headlights"), xenon_options, spawn_state.xenon_color, function(selected_option)
            local xenon_idx = 1
            for i, opt in ipairs(xenon_options) do
                if opt == selected_option then
                    xenon_idx = i
                    break
                end
            end
            spawn_state.xenon_color = xenon_idx
        end)
    end
    
    if #neon_options > 0 then
        ui.dropdown(gLights, "spawner_neon", t("spawner.neon_lights", "Neon Lights"), neon_options, spawn_state.neon_color, function(selected_option)
            local neon_idx = 1
            for i, opt in ipairs(neon_options) do
                if opt == selected_option then
                    neon_idx = i
                    break
                end
            end
            spawn_state.neon_color = neon_idx
        end)
    end
    
    -- Wheels section
    local gWheels = ui.group(spawnerTab, t("spawner.wheels", "Wheels"), nil, nil, nil, nil, "spawn_options")
    
    if vehicle_customizer and vehicle_customizer.WHEEL_TYPES then
        local wheel_type_options = {}
        for i, wheel_type in ipairs(vehicle_customizer.WHEEL_TYPES) do
            wheel_type_options[i] = wheel_type.name
        end
        
        if #wheel_type_options > 0 then
            ui.dropdown(gWheels, "spawner_wheel_type", t("spawner.wheel_type", "Wheel Type"), wheel_type_options, spawn_state.wheel_type, function(selected_option)
                local wheel_type_idx = 1
                for i, opt in ipairs(wheel_type_options) do
                    if opt == selected_option then
                        wheel_type_idx = i
                        break
                    end
                end
                spawn_state.wheel_type = wheel_type_idx
            end)
        end
    end
    
    ui.slider(gWheels, "spawner_wheel_index", t("spawner.wheel_style", "Wheel Style") .. " (-1=" .. t("spawner.stock", "Stock") .. ", 0-216)", -1, 216, spawn_state.wheel_index, function(val)
        spawn_state.wheel_index = math.floor(val)
    end, nil, 1)
    
    -- Tire smoke color (dym spod opon) – only affects drift smoke color, not tire look
    if vehicle_customizer and vehicle_customizer.SMOKE_PRESETS then
        local smoke_options = {}
        for i, smoke in ipairs(vehicle_customizer.SMOKE_PRESETS) do
            smoke_options[i] = smoke.name
        end
        if #smoke_options > 0 then
            ui.dropdown(gWheels, "spawner_tire_smoke", t("spawner.tire_smoke_color", "Tire Smoke Color"), smoke_options, spawn_state.tire_smoke_color, function(selected_option)
                local smoke_idx = 1
                for i, opt in ipairs(smoke_options) do
                    if opt == selected_option then
                        smoke_idx = i
                        break
                    end
                end
                spawn_state.tire_smoke_color = smoke_idx
            end)
        end
    end
    
    -- Custom tires (wariant opon, np. białobok) – only affects tire look, not smoke color
    ui.toggle(gWheels, "spawner_custom_tires", t("spawner.custom_tires", "Tire Variant (whitewall)"), spawn_state.custom_tires, function(value)
        spawn_state.custom_tires = value
    end, t("spawner.custom_tires_desc", "Tire look e.g. whitewall, not smoke color"))
    
    -- Windows section
    local gWindows = ui.group(spawnerTab, t("spawner.windows", "Windows"), nil, nil, nil, nil, "spawn_options")
    
    if vehicle_customizer and vehicle_customizer.WINDOW_TINTS then
        ui.dropdown(gWindows, "spawner_window_tint", t("spawner.window_tint", "Window Tint"), vehicle_customizer.WINDOW_TINTS, spawn_state.window_tint, function(selected_option)
            local tint_idx = 1
            for i, opt in ipairs(vehicle_customizer.WINDOW_TINTS) do
                if opt == selected_option then
                    tint_idx = i
                    break
                end
            end
            spawn_state.window_tint = tint_idx
        end)
    end
    
    local gQuickSpawn = ui.group(spawnerTab, t("spawner.quick_spawn", "Quick Spawn"), nil, nil, nil, nil, "spawner")
    ui.label(gQuickSpawn, t("spawner.quick_spawn_desc", "Spawn random vehicles instantly"), {r=150, g=150, b=150, a=255})
    
    ui.button(gQuickSpawn, "random_2seater", t("spawner.random_2seater", "Random 2-Seater Vehicle"), function()
        if #two_seater_vehicles > 0 then
            local random_idx = math.random(1, #two_seater_vehicles)
            local random_vehicle = two_seater_vehicles[random_idx]
            spawn_vehicle(random_vehicle)
        else
            if notify then notify.push("Quick Spawn", t("spawner.no_2seater_vehicles", "No 2-seater vehicles available"), 2000) end
        end
    end, t("spawner.random_2seater_desc", "Spawn a random 2-seater car"))
    
    ui.button(gQuickSpawn, "random_4seater", t("spawner.random_4seater", "Random 4-Seater Vehicle"), function()
        if #four_seater_vehicles > 0 then
            local random_idx = math.random(1, #four_seater_vehicles)
            local random_vehicle = four_seater_vehicles[random_idx]
            spawn_vehicle(random_vehicle)
        else
            if notify then notify.push("Quick Spawn", t("spawner.no_4seater_vehicles", "No 4-seater vehicles available"), 2000) end
        end
    end, t("spawner.random_4seater_desc", "Spawn a random 4-seater car"))
    
    refresh_favorites()
    return spawnerTab
end

return Spawner
