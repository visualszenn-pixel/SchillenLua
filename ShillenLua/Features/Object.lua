local Object = {}

local state = require("ShillenLua.UI.state")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")
local layout = require("ShillenLua.UI.layout")

local function t(key, default)
    return locale.t(key, default)
end

local native = nil
pcall(function() native = require("natives") end)

local invoker = rawget(_G, "invoker")
local request = rawget(_G, "request")
local game = rawget(_G, "game")
local util = rawget(_G, "util")

local spawn_state = {
    spawned_objects = {},
    selected_object_index = 0,
    last_spawned_object = nil,
    loading = false,
    selected_category = 1,
}

local object_control = {
    offset_x = 0.0,
    offset_y = 0.0,
    offset_z = 0.0,
    spawn_pos = {x = 0.0, y = 0.0, z = 0.0, heading = 0.0},
    frozen = true,
    visible = true,
    gravity = false,
    collision = true,
    invincible = true,
}

local attachment_state = {
    attached_to = nil,
    bone_index = 0,
    offset = {x = 0.0, y = 0.0, z = 0.0},
}

local object_categories = {
    {
        name = "Special & Fun",
        id = "special",
        objects = {
            {name = "UFO", model = "p_spinning_anus_s"},
            {name = "Alien Egg", model = "prop_alien_egg_01"},
            {name = "Alien Head", model = "sum_prop_ac_alienhead_01a"},
            {name = "Giant Donut", model = "prop_donut_01"},
            {name = "Giant Burger", model = "prop_huge_display_burger"},
            {name = "Giant Hotdog", model = "prop_huge_display_hotdog"},
            {name = "Toilet", model = "prop_toilet_01"},
            {name = "Shopping Cart", model = "prop_rub_trolley01a"},
            {name = "Christmas Tree", model = "prop_xmas_tree_int"},
            {name = "Beach Ball", model = "prop_beachball_02"},
            {name = "Ferris Wheel Cart", model = "prop_ferris_car_01"},
            {name = "Porta Potty", model = "prop_portacabin01"},
            {name = "Space Docker", model = "prop_space_docker"},
            {name = "Disco Ball", model = "ba_prop_battle_disco_ball"},
            {name = "Monkey", model = "prop_cs_monkey_01"},
            {name = "Arcade Machine", model = "prop_arcade_01"},
            {name = "Gold Bar", model = "ch_prop_gold_bar_01a"},
            {name = "Money Bag", model = "prop_money_bag_01"},
            {name = "Weed Plant", model = "prop_weed_02"},
            {name = "Beer Keg", model = "prop_beer_keg_01"},
        }
    },
    {
        name = "Ramps & Stunts",
        id = "ramps",
        objects = {
            {name = "Small Ramp", model = "prop_mp_ramp_01"},
            {name = "Medium Ramp", model = "prop_mp_ramp_02"},
            {name = "Large Ramp", model = "prop_mp_ramp_03"},
            {name = "Biker Ramp", model = "bkr_prop_biker_jump_01a"},
            {name = "Stunt Tube S", model = "stt_prop_stunt_tube_s"},
            {name = "Stunt Tube M", model = "stt_prop_stunt_tube_m"},
            {name = "Stunt Tube L", model = "stt_prop_stunt_tube_l"},
            {name = "Stunt Tube Ent", model = "stt_prop_stunt_tube_ent"},
            {name = "Stunt Tube End", model = "stt_prop_stunt_tube_end"},
            {name = "Stunt Ramp", model = "stt_prop_stunt_jump"},
            {name = "Half Pipe", model = "stt_prop_stunt_tube_qp"},
            {name = "Speed Boost", model = "stt_prop_stunt_bowling_ball"},
            {name = "Loop", model = "stt_prop_stunt_tube_crn"},
            {name = "Spiral", model = "stt_prop_stunt_tube_sp"},
        }
    },
    {
        name = "Barriers & Blocks",
        id = "barriers",
        objects = {
            {name = "Concrete Barrier", model = "prop_barrier_work06a"},
            {name = "Metal Barrier", model = "prop_barrier_work05"},
            {name = "Police Barrier", model = "prop_barrier_work01a"},
            {name = "Jersey Barrier", model = "prop_barrier_wat_03a"},
            {name = "Tire Wall", model = "prop_offroad_tyres02"},
            {name = "Road Block", model = "prop_roadblock01a"},
            {name = "Traffic Cone", model = "prop_roadcone01a"},
            {name = "Traffic Cone Big", model = "prop_roadcone02a"},
            {name = "Traffic Barrel", model = "prop_barrel_01a"},
            {name = "Huge Block", model = "bkr_prop_biker_bblock_huge_01"},
            {name = "Arena Huge Block", model = "ar_prop_ar_bblock_huge_01"},
            {name = "Water Barrier", model = "prop_barrier_wat_01a"},
            {name = "Orange Fence", model = "prop_mp_barrier_01"},
            {name = "Metal Gate", model = "prop_gate_prison_01"},
        }
    },
    {
        name = "Containers & Storage",
        id = "containers",
        objects = {
            {name = "Container Red", model = "prop_container_01a"},
            {name = "Container Blue", model = "prop_container_01b"},
            {name = "Container Yellow", model = "prop_container_01c"},
            {name = "Container Green", model = "prop_container_01d"},
            {name = "Container Brown", model = "prop_container_01e"},
            {name = "Container Gray", model = "prop_container_01f"},
            {name = "Container Open", model = "prop_container_01g"},
            {name = "Crate Small", model = "prop_box_wood01a"},
            {name = "Crate Medium", model = "prop_box_wood02a"},
            {name = "Crate Large", model = "prop_box_wood03a"},
            {name = "Dumpster", model = "prop_dumpster_01a"},
            {name = "Dumpster Green", model = "prop_dumpster_02a"},
            {name = "Skip Bin", model = "prop_skip_08a"},
        }
    },
    {
        name = "Vehicles & Transport",
        id = "vehicles",
        objects = {
            {name = "Boat Trailer", model = "prop_boat_01"},
            {name = "Jet Ski Trailer", model = "prop_jetski_trailer"},
            {name = "Cargo Trailer", model = "prop_trailer_01a"},
            {name = "Fuel Tanker", model = "prop_truk_petrol"},
            {name = "Forklift Cargo", model = "prop_forklift_01a"},
            {name = "Plane Wing", model = "prop_plane_wing_l_dam"},
            {name = "Helicopter Blades", model = "prop_heli_blades"},
            {name = "Wind Turbine", model = "prop_windmill_01"},
            {name = "Wind Turbine Blades", model = "prop_windmill_01_blade"},
            {name = "Satellite Dish", model = "prop_sdrail_03a"},
        }
    },
    {
        name = "Furniture & Indoor",
        id = "furniture",
        objects = {
            {name = "Sofa", model = "prop_rub_couch01"},
            {name = "Armchair", model = "prop_armchair_01"},
            {name = "Office Chair", model = "prop_off_chair_01"},
            {name = "Table Wood", model = "prop_table_01"},
            {name = "Table Glass", model = "prop_table_03"},
            {name = "Desk", model = "prop_office_desk_01"},
            {name = "TV Flat", model = "prop_tv_flat_01"},
            {name = "TV Monitor", model = "prop_tv_03"},
            {name = "Computer", model = "prop_laptop_01a"},
            {name = "Printer", model = "prop_printer_01"},
            {name = "Safe", model = "prop_ld_int_safe_01"},
            {name = "Bookshelf", model = "prop_book_shelf_01"},
            {name = "Bed Single", model = "prop_bed_01"},
            {name = "Bed Double", model = "prop_mattress_01"},
            {name = "Lamp Floor", model = "prop_ld_furn_01"},
            {name = "Lamp Table", model = "prop_table_lamp_01"},
            {name = "Rug", model = "prop_rug_01"},
            {name = "Plant Pot", model = "prop_plant_int_04a"},
            {name = "Fridge", model = "prop_fridge_01"},
            {name = "Microwave", model = "prop_micro_01"},
        }
    },
    {
        name = "Weapons & Military",
        id = "military",
        objects = {
            {name = "Ammo Crate", model = "prop_mb_crate_01a"},
            {name = "Weapon Crate", model = "prop_box_guncase_01a"},
            {name = "Barricade Sandbags", model = "prop_mb_sandblock_01"},
            {name = "Barricade Metal", model = "prop_fnclink_05crnr1"},
            {name = "Turret Base", model = "prop_turret_base"},
            {name = "Fuel Barrel", model = "prop_barrel_exp_01a"},
            {name = "Explosive Barrel", model = "prop_barrel_exp_01b"},
            {name = "Military Tent", model = "prop_mil_tent"},
            {name = "Radar Dish", model = "prop_air_bigradar"},
            {name = "Generator", model = "prop_generator_01a"},
            {name = "Fire Hydrant", model = "prop_fire_hydrant_1"},
            {name = "Gas Tank", model = "prop_gas_tank_01a"},
            {name = "Gas Canister", model = "prop_gas_canister"},
            {name = "Propane Tank", model = "prop_propane_tank_01a"},
        }
    },
    {
        name = "Nature & Outdoor",
        id = "nature",
        objects = {
            {name = "Rock Small", model = "prop_rock_1_a"},
            {name = "Rock Medium", model = "prop_rock_3_a"},
            {name = "Rock Large", model = "prop_rock_5_a"},
            {name = "Boulder", model = "prop_rock_4_a"},
            {name = "Tree Pine", model = "prop_tree_pine_01"},
            {name = "Tree Oak", model = "prop_tree_oak_01"},
            {name = "Tree Palm", model = "prop_palm_sm_01a"},
            {name = "Bush", model = "prop_bush_lrg_01b"},
            {name = "Hedge", model = "prop_hedge_01"},
            {name = "Flower Pot", model = "prop_plant_int_03a"},
            {name = "Hay Bale", model = "prop_hay_bale_01"},
            {name = "Campfire", model = "prop_beach_fire"},
            {name = "Picnic Table", model = "prop_picnictable_01"},
            {name = "Park Bench", model = "prop_bench_01a"},
            {name = "Trash Can", model = "prop_bin_01a"},
            {name = "Street Light", model = "prop_streetlight_01"},
        }
    },
    {
        name = "Signs & Decorations",
        id = "signs",
        objects = {
            {name = "Stop Sign", model = "prop_sign_road_02a"},
            {name = "Speed Limit", model = "prop_sign_road_01a"},
            {name = "Warning Sign", model = "prop_sign_road_04a"},
            {name = "Billboard", model = "prop_billboard_01"},
            {name = "Neon Sign", model = "prop_neon_sign_01"},
            {name = "Arrow Sign", model = "prop_arrow_sign_1"},
            {name = "Parking Sign", model = "prop_parking_sign"},
            {name = "Caution Sign", model = "prop_sign_caution_01"},
            {name = "For Sale Sign", model = "prop_forsale_sign_01"},
            {name = "No Entry Sign", model = "prop_sign_noentry"},
            {name = "Construction Sign", model = "prop_consign_01a"},
            {name = "American Flag", model = "prop_flag_us"},
            {name = "Pirate Flag", model = "prop_flag_pirate"},
            {name = "Party Banner", model = "prop_party_banner_01"},
        }
    },
    {
        name = "Sports & Recreation",
        id = "sports",
        objects = {
            {name = "Basketball", model = "prop_bskball_01"},
            {name = "Football", model = "prop_football_01"},
            {name = "Soccer Ball", model = "prop_football_02"},
            {name = "Tennis Ball", model = "prop_tennis_ball"},
            {name = "Golf Ball", model = "prop_golf_ball"},
            {name = "Pool Ball", model = "prop_poolball_1"},
            {name = "Bowling Ball", model = "prop_bowling_ball"},
            {name = "Dart Board", model = "prop_dart_bd_01"},
            {name = "Golf Bag", model = "prop_golf_bag_01"},
            {name = "Skateboard", model = "prop_skateboard_01"},
            {name = "Surfboard", model = "prop_surf_board_01"},
            {name = "Yoga Mat", model = "prop_yoga_mat_01"},
            {name = "Punching Bag", model = "prop_punch_bag_l"},
            {name = "Trampoline", model = "prop_trampoline_01"},
            {name = "Swimming Float", model = "prop_float_01a"},
        }
    },
}

local selected_object = 1
local obj_select_dropdown_ref = nil
local obj_model_dropdown_ref = nil
local gObjectControls = nil
local gObjectSpawner = nil

local function get_player_ped()
    -- Method 1: Use native.player_ped_id (most reliable)
    if native and native.player_ped_id then
        local ok, ped = pcall(native.player_ped_id)
        if ok and ped and ped ~= 0 then return ped end
    end
    
    -- Method 2: Use players.me API
    if players and players.me then
        local ok, player = pcall(players.me)
        if ok and player and player.ped and player.ped ~= 0 then
            return player.ped
        end
    end
    
    -- Method 3: Direct invoker call
    if invoker and invoker.call then
        local ok, result = pcall(invoker.call, 0xD80958FC74E988A6) -- PLAYER_PED_ID
        if ok and result then
            if type(result) == "number" then return result end
            if result.int then return result.int end
        end
    end
    
    return nil
end

local function get_entity_coords_direct(entity)
    if not entity or entity == 0 then return nil end
    
    -- Try invoker first (most reliable)
    if invoker and invoker.call then
        local ok, result = pcall(invoker.call, 0x3FEF770D40960D5A, entity, true)
        if ok and result then
            -- Result might be scr_vec3 or table
            if result.scr_vec3 then
                return result.scr_vec3
            elseif result.x ~= nil then
                return result
            end
        end
    end
    
    -- Fallback to natives module
    if native and native.get_entity_coords then
        local ok, coords = pcall(native.get_entity_coords, entity, true)
        if ok and coords then
            return coords
        end
    end
    
    return nil
end

local function get_player_vehicle()
    local ped = get_player_ped()
    if not ped or ped == 0 then return nil end
    
    if native and native.get_vehicle_ped_is_in then
        local ok, veh = pcall(native.get_vehicle_ped_is_in, ped, false)
        if ok and veh and veh ~= 0 then return veh end
    end
    return nil
end

local function get_player_coords()
    local ped = get_player_ped()
    if not ped then return {x = 0, y = 0, z = 0}, 0 end
    
    local coords = {x = 0, y = 0, z = 0}
    local heading = 0
    
    -- Use invoker-based method first (most reliable)
    local c = get_entity_coords_direct(ped)
    if c and c.x ~= nil then
        coords = {x = c.x or 0, y = c.y or 0, z = c.z or 0}
    end
    
    -- Get heading
    if native and native.get_entity_heading then
        local ok, h = pcall(native.get_entity_heading, ped)
        if ok and h then heading = h end
    end
    
    return coords, heading
end

local function get_object_names(category_index)
    local names = {}
    local category = object_categories[category_index or spawn_state.selected_category]
    if category and category.objects then
        for _, obj in ipairs(category.objects) do
            table.insert(names, obj.name)
        end
    end
    return names
end

local function get_category_names()
    local names = {}
    for _, cat in ipairs(object_categories) do
        table.insert(names, cat.name)
    end
    return names
end

local function update_object_dropdown()
    pcall(function()
        local options = {"None"}
        for i, obj_data in ipairs(spawn_state.spawned_objects) do
            if obj_data and obj_data.name then
                local status = ""
                if obj_data.frozen then status = " [F]" end
                if obj_data.attached then status = status .. " [A]" end
                table.insert(options, "#" .. i .. ": " .. tostring(obj_data.name) .. status)
            end
        end
        if obj_select_dropdown_ref then
            obj_select_dropdown_ref.options = {}
            for i, opt in ipairs(options) do
                obj_select_dropdown_ref.options[i] = opt
            end
            local idx = spawn_state.selected_object_index or 0
            if idx >= 0 and idx <= #options - 1 then
                obj_select_dropdown_ref.value = idx
            else
                obj_select_dropdown_ref.value = 0
                spawn_state.selected_object_index = 0
            end
        end
    end)
end

local function request_entity_control(entity)
    if not entity or entity == 0 then return false end
    
    local exists = false
    pcall(function() 
        if native and native.does_entity_exist then
            exists = native.does_entity_exist(entity) 
        end
    end)
    if not exists then return false end
    if request and request.control then
        local ok, result = pcall(request.control, entity, true)
        if ok and result then
            return true
        end
    end
    
    if game and game.update_net_obj_owner then
        local players_api = rawget(_G, "players")
        if players_api and players_api.me then
            local me = players_api.me()
            if me and me.id then
                local ok = pcall(game.update_net_obj_owner, entity, me.id)
                if ok then
                    -- Check if we got control
                    local has_ok, has_control = pcall(function()
                        if native and native.network_has_control_of_entity then
                            return native.network_has_control_of_entity(entity)
                        end
                        return false
                    end)
                    if has_ok and has_control then
                        return true
                    end
                end
            end
        end
    end
    
    if native and native.network_request_control_of_entity then
        for i = 1, 5 do
            pcall(native.network_request_control_of_entity, entity)
            if native and native.network_has_control_of_entity then
                local ok, has = pcall(native.network_has_control_of_entity, entity)
                if ok and has then return true end
            end
        end
    end
    
    return true
end
local function safe_delete_entity(entity)
    if not entity or entity == 0 then return false end
    
    -- Check if entity exists
    if native and native.does_entity_exist then
        local ok, exists = pcall(native.does_entity_exist, entity)
        if not ok or not exists then return true end  -- Already gone
    end
    
    -- Detach if attached
    if native and native.is_entity_attached and native.detach_entity then
        local ok, attached = pcall(native.is_entity_attached, entity)
        if ok and attached then
            pcall(native.detach_entity, entity, true, true)
        end
    end
    
    -- Set as mission entity (false, true) - required for deletion
    if native and native.set_entity_as_mission_entity then
        pcall(native.set_entity_as_mission_entity, entity, false, true)
    end
    
    if pointer_int then
        local ok = pcall(function()
            local ptr = pointer_int()
            ptr.value = entity
            if native and native.delete_entity then
                native.delete_entity(ptr)
            end
            ptr:free()
        end)
        return ok
    end
    
    -- Fallback without pointer_int - just mark as no longer needed
    if native and native.set_entity_as_no_longer_needed then
        pcall(native.set_entity_as_no_longer_needed, entity)
    end
    
    return true
end

local function spawn_object(model_name, display_name, spawn_attached)
    if spawn_state.loading then
        if notify then notify.push("Object Spawner", "Spawn in progress...", 1500) end
        return false
    end
    
    if not model_name or model_name == "" then
        if notify then notify.push("Object Spawner", "Invalid model name", 2000) end
        return false
    end
    
    spawn_state.loading = true
    
    local hash = nil
    local hash_ok = pcall(function()
        if native and native.get_hash_key then
            hash = native.get_hash_key(model_name)
        end
    end)
    
    if not hash_ok or not hash or hash == 0 then
        if notify then notify.push("Object Spawner", "Invalid model: " .. tostring(model_name), 2000) end
        spawn_state.loading = false
        return false
    end
    
    util.create_job(function()
        -- Check if model is valid
        local is_valid = false
        if native and native.is_model_valid then
            local ok, result = pcall(native.is_model_valid, hash)
            is_valid = ok and result
        end
        
        if not is_valid then
            if notify then notify.push("Object Spawner", "Model not valid: " .. model_name, 2000) end
            spawn_state.loading = false
            return
        end
        
        -- Request model
        local model_loaded = false
        pcall(function()
            if request and request.model then
                model_loaded = request.model(hash)
            elseif native and native.request_model then
                native.request_model(hash)
                local timeout = 0
                while timeout < 100 do
                    if native.has_model_loaded(hash) then
                        model_loaded = true
                        break
                    end
                    util.yield(100)
                    timeout = timeout + 1
                end
            end
        end)
        
        if not model_loaded then
            if notify then notify.push("Object Spawner", "Failed to load model", 2000) end
            spawn_state.loading = false
            return
        end
        
        -- Get spawn position
        local coords, heading = get_player_coords()
        
        -- Calculate spawn position in front of player
        local spawn_x = coords.x - math.sin(math.rad(heading)) * 5.0
        local spawn_y = coords.y + math.cos(math.rad(heading)) * 5.0
        local spawn_z = coords.z
        
        util.yield(100)
        
        local object_handle = nil
        pcall(function()
            if native and native.create_object then
                object_handle = native.create_object(hash, spawn_x, spawn_y, spawn_z, true, true, true)
            end
        end)
        
        if not object_handle or object_handle == 0 then
            if notify then notify.push("Object Spawner", "Failed to spawn object", 2000) end
            spawn_state.loading = false
            return
        end
        
        util.yield(200)
        
        -- Verify object exists
        local obj_exists = false
        pcall(function()
            if native and native.does_entity_exist then
                obj_exists = native.does_entity_exist(object_handle)
            end
        end)
        
        if not obj_exists then
            if notify then notify.push("Object Spawner", "Object disappeared after spawn", 2000) end
            spawn_state.loading = false
            return
        end
        
        pcall(function()
            if native then
                native.set_entity_as_mission_entity(object_handle, true, true)
                native.set_entity_invincible(object_handle, object_control.invincible)
                native.freeze_entity_position(object_handle, object_control.frozen)
                native.set_entity_has_gravity(object_handle, object_control.gravity)
                native.set_entity_visible(object_handle, object_control.visible, false)
                native.set_entity_collision(object_handle, object_control.collision, true)
                native.set_model_as_no_longer_needed(hash)
            end
        end)
        
        object_control.spawn_pos = {x = spawn_x, y = spawn_y, z = spawn_z, heading = heading}
        object_control.offset_x = 0.0
        object_control.offset_y = 0.0
        object_control.offset_z = 0.0
        
        local obj_data = {
            handle = object_handle,
            name = display_name or model_name,
            model = model_name,
            hash = hash,
            spawn_pos = {x = spawn_x, y = spawn_y, z = spawn_z, heading = heading},
            frozen = object_control.frozen,
            visible = object_control.visible,
            gravity = object_control.gravity,
            collision = object_control.collision,
            invincible = object_control.invincible,
            attached = false,
            attached_to = nil,
            is_networked = true,
        }
        
        table.insert(spawn_state.spawned_objects, obj_data)
        spawn_state.selected_object_index = #spawn_state.spawned_objects
        spawn_state.last_spawned_object = object_handle
        
        if spawn_attached then
            local ped = get_player_ped()
            if ped and ped ~= 0 then
                attach_object_to_entity(object_handle, ped, 0, 0, 0, 1, 0, 0, 0)
                obj_data.attached = true
                obj_data.attached_to = ped
            end
        end
        
        util.yield(100)
        update_object_dropdown()
        
        if notify then notify.push("Object Spawner", "Spawned: " .. (display_name or model_name), 2000) end
        spawn_state.loading = false
    end)
    
    return true
end

local function get_selected_object()
    local idx = spawn_state.selected_object_index or 0
    local count = #spawn_state.spawned_objects
    
    if idx > 0 and idx <= count then
        local obj_data = spawn_state.spawned_objects[idx]
        if obj_data and obj_data.handle and obj_data.handle ~= 0 then
            -- Verify object still exists
            if native and native.does_entity_exist then
                local ok, exists = pcall(native.does_entity_exist, obj_data.handle)
                if ok and exists then
                    return obj_data.handle, obj_data
                end
            else
                return obj_data.handle, obj_data
            end
        end
    end
    return nil, nil
end

local function update_selected_object_position()
    local object, obj_data = get_selected_object()
    if not object or object == 0 then return end
    
    if obj_data and obj_data.spawn_pos then
        object_control.spawn_pos = obj_data.spawn_pos
    end
    
    if obj_data and obj_data.attached then return end
    
    request_entity_control(object)
    
    local base_x = object_control.spawn_pos.x or 0.0
    local base_y = object_control.spawn_pos.y or 0.0
    local base_z = object_control.spawn_pos.z or 0.0
    
    local abs_x = base_x + (object_control.offset_x or 0.0)
    local abs_y = base_y + (object_control.offset_y or 0.0)
    local abs_z = base_z + (object_control.offset_z or 0.0)
    
    local was_frozen = obj_data and obj_data.frozen
    
    if invoker and invoker.call then
        invoker.call(0x428CA6DBD1094446, object, true)
        invoker.call(0x06843DA7060A026B, object, abs_x, abs_y, abs_z, false, false, false, true)
        
        if not was_frozen then
            invoker.call(0x428CA6DBD1094446, object, false)
        end
    else
        if native then
            if native.freeze_entity_position then
                native.freeze_entity_position(object, true)
            end
            if native.set_entity_coords then
                native.set_entity_coords(object, abs_x, abs_y, abs_z, false, false, false, true)
            end
            if not was_frozen and native.freeze_entity_position then
                native.freeze_entity_position(object, false)
            end
        end
    end
end

local function delete_selected_object()
    local idx = spawn_state.selected_object_index
    if idx <= 0 or idx > #spawn_state.spawned_objects then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return false
    end
    
    local obj_data = spawn_state.spawned_objects[idx]
    if obj_data and obj_data.handle then
        -- Delete the entity
        safe_delete_entity(obj_data.handle)
    end
    
    -- Remove from list
    table.remove(spawn_state.spawned_objects, idx)
    
    -- Update selection
    if spawn_state.selected_object_index > #spawn_state.spawned_objects then
        spawn_state.selected_object_index = #spawn_state.spawned_objects
    end
    
    if spawn_state.selected_object_index > 0 then
        local new_obj_data = spawn_state.spawned_objects[spawn_state.selected_object_index]
        if new_obj_data then
            spawn_state.last_spawned_object = new_obj_data.handle
            if new_obj_data.spawn_pos then
                object_control.spawn_pos = new_obj_data.spawn_pos
            end
        end
    else
        spawn_state.last_spawned_object = nil
        spawn_state.selected_object_index = 0
    end
    
    object_control.offset_x = 0.0
    object_control.offset_y = 0.0
    object_control.offset_z = 0.0
    
    update_object_dropdown()
    
    if notify then notify.push("Object Spawner", "Object deleted", 2000) end
    return true
end

local function delete_all_objects()
    if #spawn_state.spawned_objects == 0 then
        if notify then notify.push("Object Spawner", "No objects to delete", 2000) end
        return
    end
    
    local count = #spawn_state.spawned_objects
    
    -- Delete all entities
    for i = #spawn_state.spawned_objects, 1, -1 do
        local obj_data = spawn_state.spawned_objects[i]
        if obj_data and obj_data.handle then
            safe_delete_entity(obj_data.handle)
        end
    end
    
    -- Clear state
    spawn_state.spawned_objects = {}
    spawn_state.selected_object_index = 0
    spawn_state.last_spawned_object = nil
    
    object_control.offset_x = 0.0
    object_control.offset_y = 0.0
    object_control.offset_z = 0.0
    
    update_object_dropdown()
    if notify then notify.push("Object Spawner", count .. " objects deleted", 2000) end
end

local function reset_object_position()
    object_control.offset_x = 0.0
    object_control.offset_y = 0.0
    object_control.offset_z = 0.0
    update_selected_object_position()
    if notify then notify.push("Object Spawner", "Position reset", 2000) end
end

-- =========================================================================
-- Object Property Functions
-- =========================================================================

local function toggle_object_frozen()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    request_entity_control(object)
    
    obj_data.frozen = not obj_data.frozen
    
    if native and native.freeze_entity_position then
        pcall(native.freeze_entity_position, object, obj_data.frozen)
    end
    
    update_object_dropdown()
    if notify then notify.push("Object Spawner", "Frozen: " .. (obj_data.frozen and "ON" or "OFF"), 1500) end
end

local function toggle_object_visibility()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    request_entity_control(object)
    
    obj_data.visible = not obj_data.visible
    
    if native and native.set_entity_visible then
        pcall(native.set_entity_visible, object, obj_data.visible, false)
    end
    
    if notify then notify.push("Object Spawner", "Visible: " .. (obj_data.visible and "ON" or "OFF"), 1500) end
end

local function toggle_object_collision()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    request_entity_control(object)
    
    obj_data.collision = not obj_data.collision
    
    if native and native.set_entity_collision then
        pcall(native.set_entity_collision, object, obj_data.collision, true)
    end
    
    if notify then notify.push("Object Spawner", "Collision: " .. (obj_data.collision and "ON" or "OFF"), 1500) end
end

local function toggle_object_gravity()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    request_entity_control(object)
    
    obj_data.gravity = not obj_data.gravity
    
    if native and native.set_entity_has_gravity then
        pcall(native.set_entity_has_gravity, object, obj_data.gravity)
    end
    
    if notify then notify.push("Object Spawner", "Gravity: " .. (obj_data.gravity and "ON" or "OFF"), 1500) end
end


-- =========================================================================
-- Teleport Functions
-- =========================================================================

local function teleport_object_to_player()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    if obj_data.attached then
        if notify then notify.push("Object Spawner", "Cannot move attached object", 2000) end
        return
    end
    
    local coords, heading = get_player_coords()
    
    local spawn_x = coords.x - math.sin(math.rad(heading)) * 3.0
    local spawn_y = coords.y + math.cos(math.rad(heading)) * 3.0
    local spawn_z = coords.z
    
    request_entity_control(object)
    
    obj_data.spawn_pos = {x = spawn_x, y = spawn_y, z = spawn_z, heading = heading}
    object_control.spawn_pos = obj_data.spawn_pos
    object_control.offset_x = 0.0
    object_control.offset_y = 0.0
    object_control.offset_z = 0.0
    
    if native then
        pcall(function()
            native.freeze_entity_position(object, false)
            native.set_entity_coords(object, spawn_x, spawn_y, spawn_z, false, false, false, false)
            if obj_data.frozen then
                native.freeze_entity_position(object, true)
            end
        end)
    end
    
    if notify then notify.push("Object Spawner", "Object teleported to you", 2000) end
end

local function teleport_player_to_object()
    local object, obj_data = get_selected_object()
    if not object or object == 0 then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Object Spawner", "Could not find player ped", 2000) end
        return
    end
    
    local obj_coords = get_entity_coords_direct(object)
    
    if not obj_coords or obj_coords.x == nil then
        if notify then notify.push("Object Spawner", "Could not get object position", 2000) end
        return
    end
    
    if native and native.set_entity_coords then
        local ok = pcall(native.set_entity_coords, ped, obj_coords.x, obj_coords.y + 2.0, obj_coords.z, false, false, false, false)
        if ok then
            if notify then notify.push("Object Spawner", "Teleported to object", 2000) end
        else
            if notify then notify.push("Object Spawner", "Teleport failed", 2000) end
        end
    end
end

-- =========================================================================
-- Attachment Functions
-- =========================================================================

local function attach_object_to_entity(object, entity, bone, off_x, off_y, off_z, rot_x, rot_y, rot_z)
    if not object or not entity then return false end
    if not native then return false end
    
    request_entity_control(object)
    
    if native.freeze_entity_position then
        pcall(native.freeze_entity_position, object, false)
    end
    
    if invoker and invoker.call then
        local ok = pcall(function()
            invoker.call(0x6B9BBD38AB0796DF,
                object, entity, bone or 0,
                off_x or 0.0, off_y or 0.0, off_z or 0.0,
                rot_x or 0.0, rot_y or 0.0, rot_z or 0.0,
                false, false, true, false, 2, true, false
            )
        end)
        return ok
    elseif native.attach_entity_to_entity then
        local ok = pcall(native.attach_entity_to_entity,
            object, entity, bone or 0,
            off_x or 0.0, off_y or 0.0, off_z or 0.0,
            rot_x or 0.0, rot_y or 0.0, rot_z or 0.0,
            false, false, true, false, 2, true, false
        )
        return ok
    end
    
    return false
end

local function attach_object_to_player()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    local ped = get_player_ped()
    if not ped then return end
    
    if attach_object_to_entity(object, ped, 0, 0, 0, 1, 0, 0, 0) then
        obj_data.attached = true
        obj_data.attached_to = ped
        update_object_dropdown()
        if notify then notify.push("Object Spawner", "Attached to player", 2000) end
    end
end

local function attach_object_to_vehicle()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    local vehicle = get_player_vehicle()
    if not vehicle then
        if notify then notify.push("Object Spawner", "Not in vehicle", 2000) end
        return
    end
    
    if attach_object_to_entity(object, vehicle, 0, 0, 0, 1, 0, 0, 0) then
        obj_data.attached = true
        obj_data.attached_to = vehicle
        update_object_dropdown()
        if notify then notify.push("Object Spawner", "Attached to vehicle", 2000) end
    end
end

local function detach_object()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    if not obj_data.attached then
        if notify then notify.push("Object Spawner", "Object is not attached", 2000) end
        return
    end
    
    request_entity_control(object)
    
    if native and native.detach_entity then
        pcall(native.detach_entity, object, true, true)
    end
    
    -- Get current position after detach
    if native and native.get_entity_coords then
        local ok, c = pcall(native.get_entity_coords, object, true)
        if ok and c then
            obj_data.spawn_pos = {x = c.x, y = c.y, z = c.z, heading = 0}
            object_control.spawn_pos = obj_data.spawn_pos
        end
    end
    
    if obj_data.frozen and native and native.freeze_entity_position then
        pcall(native.freeze_entity_position, object, true)
    end
    
    obj_data.attached = false
    obj_data.attached_to = nil
    object_control.offset_x = 0.0
    object_control.offset_y = 0.0
    object_control.offset_z = 0.0
    
    update_object_dropdown()
    if notify then notify.push("Object Spawner", "Object detached", 2000) end
end

-- =========================================================================
-- Clone Object
-- =========================================================================

local function clone_selected_object()
    local object, obj_data = get_selected_object()
    if not object then
        if notify then notify.push("Object Spawner", "No object selected", 2000) end
        return
    end
    
    -- Spawn same model
    spawn_object(obj_data.model, obj_data.name .. " (Copy)")
end

-- =========================================================================
-- BUILD UI
-- =========================================================================

function Object.build_ui(ui)
    local objectsTab = ui.tab("objects", t("tabs.objects", "Objects"))
    
    gObjectSpawner = ui.group(objectsTab, t("groups.object_spawner", "Object Spawner"), nil, nil, nil, nil, "spawner")
    
    ui.label(gObjectSpawner, t("objects.spawner_desc", "Select category and object to spawn"), {r=150, g=150, b=150, a=255})
    
    local function update_object_model_dropdown()
        if obj_model_dropdown_ref then
            local new_options = get_object_names(spawn_state.selected_category)
            obj_model_dropdown_ref.options = {}
            for i, opt in ipairs(new_options) do
                obj_model_dropdown_ref.options[i] = opt
            end
            obj_model_dropdown_ref.value = 1
            selected_object = 1
        end
    end
    
    ui.dropdown(gObjectSpawner, "obj_category", t("objects.category", "Category"), get_category_names(), 1, function(opt)
        for i, cat in ipairs(object_categories) do
            if cat.name == opt then
                spawn_state.selected_category = i
                selected_object = 1
                -- Update object dropdown with new category's objects
                update_object_model_dropdown()
                break
            end
        end
    end)
    
    obj_model_dropdown_ref = ui.dropdown(gObjectSpawner, "obj_select_model", t("objects.object", "Object"), get_object_names(), 1, function(opt)
        local category = object_categories[spawn_state.selected_category]
        if category and category.objects then
            for i, obj in ipairs(category.objects) do
                if obj.name == opt then
                    selected_object = i
                    break
                end
            end
        end
    end)
    
    ui.button(gObjectSpawner, "spawn_object", t("objects.spawn", "Spawn Object"), function()
        local category = object_categories[spawn_state.selected_category]
        if category and category.objects then
            local obj = category.objects[selected_object]
            if obj then
                spawn_object(obj.model, obj.name)
            end
        end
    end, t("objects.spawn_desc", "Spawn selected object in front of you"))
    
    local gQuickSpawn = ui.group(objectsTab, t("groups.quick_spawn", "Quick Spawn"), nil, nil, nil, nil, "spawner")
    
    ui.label(gQuickSpawn, t("objects.quick_spawn_desc", "Popular props for quick access"), {r=150, g=150, b=150, a=255})
    
    local quick_objects = {
        {name = "UFO", model = "p_spinning_anus_s"},
        {name = "Ramp", model = "prop_mp_ramp_03"},
        {name = "Container", model = "prop_container_01a"},
        {name = "Huge Block", model = "bkr_prop_biker_bblock_huge_01"},
        {name = "Barrier", model = "prop_barrier_work06a"},
        {name = "Cone", model = "prop_roadcone01a"},
    }
    
    local gMegaHuge = ui.group(objectsTab, "Mega Huge Objects", nil, nil, nil, nil, "spawner")
    
    ui.label(gMegaHuge, "Giant objects for maximum chaos! ⚠️", {r=255, g=100, b=100, a=255})
    
    local mega_huge_objects = {
        {name = "Mount Chiliad (Rock)", model = "prop_rock_4_big2"},
        {name = "Mega Huge Block #1", model = "bkr_prop_biker_bblock_huge_01"},
        {name = "Mega Huge Block #2", model = "bkr_prop_biker_bblock_huge_02"},
        {name = "Mega Huge Block #3", model = "bkr_prop_biker_bblock_huge_03"},
        {name = "Arena Huge Block #1", model = "ar_prop_ar_bblock_huge_01"},
        {name = "Arena Huge Block #2", model = "ar_prop_ar_bblock_huge_02"},
        {name = "Arena Huge Block #3", model = "ar_prop_ar_bblock_huge_03"},
        {name = "Arena Huge Block #4", model = "ar_prop_ar_bblock_huge_04"},
        {name = "Arena Huge Block #5", model = "ar_prop_ar_bblock_huge_05"},
        {name = "Stunt Huge Block #1", model = "stt_prop_stunt_bblock_huge_01"},
        {name = "Stunt Huge Block #2", model = "stt_prop_stunt_bblock_huge_02"},
        {name = "Stunt Huge Block #3", model = "stt_prop_stunt_bblock_huge_03"},
        {name = "Stunt Huge Block #4", model = "stt_prop_stunt_bblock_huge_04"},
        {name = "Stunt Huge Block #5", model = "stt_prop_stunt_bblock_huge_05"},
        {name = "VW Huge Block #1", model = "vw_prop_vw_bblock_huge_01"},
        {name = "VW Huge Block #2", model = "vw_prop_vw_bblock_huge_02"},
        {name = "VW Huge Block #3", model = "vw_prop_vw_bblock_huge_03"},
        {name = "VW Huge Block #4", model = "vw_prop_vw_bblock_huge_04"},
        {name = "VW Huge Block #5", model = "vw_prop_vw_bblock_huge_05"},
        {name = "Huge Display #1", model = "prop_huge_display_01"},
        {name = "Huge Display #2", model = "prop_huge_display_02"},
        {name = "Giant Palm Tree", model = "prop_palm_huge_01a"},
        {name = "Giant Palm Tree Alt", model = "prop_palm_huge_01b"},
        {name = "Huge Pot", model = "prop_kitch_pot_huge"},
        {name = "Big Rock #1", model = "prop_rock_4_big2"},
        {name = "Big Rock #2", model = "prop_rock_4_cl_1"},
        {name = "Big Rock #3", model = "prop_rock_4_cl_2"},
        {name = "Mega Container", model = "prop_container_01a"},
        {name = "Mega Container #2", model = "prop_container_01b"},
        {name = "Mega Container #3", model = "prop_container_01c"},
        {name = "Mega Container #4", model = "prop_container_01d"},
        {name = "Mega Container #5", model = "prop_container_01e"},
        {name = "Mega Container #6", model = "prop_container_01f"},
        {name = "Mega Container #7", model = "prop_container_01g"},
        {name = "Mega Container #8", model = "prop_container_01h"},
    }
    
    for i, obj in ipairs(mega_huge_objects) do
        ui.button(gMegaHuge, "mega_" .. i, obj.name, function()
            spawn_object(obj.model, obj.name)
        end, "Spawn MASSIVE object: " .. obj.name)
    end
    
    for i, obj in ipairs(quick_objects) do
        ui.button(gQuickSpawn, "quick_" .. i, obj.name, function()
            spawn_object(obj.model, obj.name)
        end)
    end
    
    gObjectControls = ui.group(objectsTab, t("groups.spawned_objects", "Spawned Objects") .. " (0)", nil, nil, nil, nil, "control")
    
    local select_options = {"None"}
    obj_select_dropdown_ref = ui.dropdown(gObjectControls, "obj_select", t("objects.select_object", "Select Object"), select_options, 1, function(opt)
        if opt == "None" then
            spawn_state.selected_object_index = 0
        else
            local idx = tonumber(opt:match("#(%d+)"))
            if idx then
                spawn_state.selected_object_index = idx
                local obj_data = spawn_state.spawned_objects[idx]
                if obj_data then
                    spawn_state.last_spawned_object = obj_data.handle
                    if obj_data.spawn_pos then
                        object_control.spawn_pos = obj_data.spawn_pos
                    end
                    object_control.offset_x = 0.0
                    object_control.offset_y = 0.0
                    object_control.offset_z = 0.0
                end
            end
        end
    end)
    
    ui.label(gObjectControls, t("objects.info", "Selected object info will appear here"), {r=120, g=120, b=120, a=255})
    
    local gPosition = ui.group(objectsTab, t("groups.position", "Position"), nil, nil, nil, nil, "control")
    
    ui.slider(gPosition, "obj_offset_x", t("objects.offset_x", "Offset X"), -100, 100, 0, function(val)
        object_control.offset_x = val
        update_selected_object_position()
    end, nil, 0.5)
    
    ui.slider(gPosition, "obj_offset_y", t("objects.offset_y", "Offset Y"), -100, 100, 0, function(val)
        object_control.offset_y = val
        update_selected_object_position()
    end, nil, 0.5)
    
    ui.slider(gPosition, "obj_offset_z", t("objects.offset_z", "Offset Z"), -100, 100, 0, function(val)
        object_control.offset_z = val
        update_selected_object_position()
    end, nil, 0.5)
    
    ui.button(gPosition, "obj_reset_pos", t("objects.reset_position", "Reset Position"), function()
        reset_object_position()
    end, t("objects.reset_desc", "Reset all offsets"))
    
    local gProperties = ui.group(objectsTab, t("groups.properties", "Object Properties"), nil, nil, nil, nil, "control")
    
    ui.button(gProperties, "toggle_frozen", t("objects.toggle_frozen", "Toggle Freeze"), function()
        toggle_object_frozen()
    end, t("objects.frozen_desc", "Freeze/unfreeze object in place"))
    
    ui.button(gProperties, "toggle_visible", t("objects.toggle_visible", "Toggle Visibility"), function()
        toggle_object_visibility()
    end, t("objects.visible_desc", "Show/hide object"))
    
    ui.button(gProperties, "toggle_collision", t("objects.toggle_collision", "Toggle Collision"), function()
        toggle_object_collision()
    end, t("objects.collision_desc", "Enable/disable collision"))
    
    ui.button(gProperties, "toggle_gravity", t("objects.toggle_gravity", "Toggle Gravity"), function()
        toggle_object_gravity()
    end, t("objects.gravity_desc", "Enable/disable gravity"))
    
    local gTeleport = ui.group(objectsTab, t("groups.teleport", "Teleport & Attachment"), nil, nil, nil, nil, "control")
    
    ui.button(gTeleport, "tp_obj_to_player", t("objects.tp_to_player", "Object To Player"), function()
        teleport_object_to_player()
    end, t("objects.tp_to_player_desc", "Move object to your location"))
    
    ui.button(gTeleport, "tp_player_to_obj", t("objects.tp_player_to", "Player To Object"), function()
        teleport_player_to_object()
    end, t("objects.tp_player_to_desc", "Teleport yourself to object"))
    
    ui.button(gTeleport, "attach_to_player", t("objects.attach_player", "Attach To Player"), function()
        attach_object_to_player()
    end, t("objects.attach_player_desc", "Attach object to your character"))
    
    ui.button(gTeleport, "attach_to_vehicle", t("objects.attach_vehicle", "Attach To Vehicle"), function()
        attach_object_to_vehicle()
    end, t("objects.attach_vehicle_desc", "Attach object to current vehicle"))
    
    ui.button(gTeleport, "detach_object", t("objects.detach", "Detach Object"), function()
        detach_object()
    end, t("objects.detach_desc", "Detach object from entity"))
    
    local gActions = ui.group(objectsTab, t("groups.actions", "Actions"), nil, nil, nil, nil, "control")
    
    ui.button(gActions, "clone_object", t("objects.clone", "Clone Object"), function()
        clone_selected_object()
    end, t("objects.clone_desc", "Create a copy of selected object"))
    
    ui.button(gActions, "obj_delete_selected", t("objects.delete_selected", "Delete Selected"), function()
        delete_selected_object()
    end, t("objects.delete_selected_desc", "Remove selected object"))
    
    ui.button(gActions, "obj_delete_all", t("objects.delete_all", "Delete All"), function()
        delete_all_objects()
    end, t("objects.delete_all_desc", "Remove all spawned objects"))
    
    local gOptions = ui.group(objectsTab, t("groups.spawn_options", "Spawn Options"), nil, nil, nil, nil, "spawner")
    
    ui.toggle(gOptions, "spawn_frozen", t("objects.spawn_frozen", "Spawn Frozen"), object_control.frozen, function(val)
        object_control.frozen = val
    end, t("objects.spawn_frozen_desc", "New objects will be frozen in place"))
    
    ui.toggle(gOptions, "spawn_invincible", t("objects.spawn_invincible", "Spawn Invincible"), object_control.invincible, function(val)
        object_control.invincible = val
    end, t("objects.spawn_invincible_desc", "New objects will be indestructible"))
    
    ui.toggle(gOptions, "spawn_collision", t("objects.spawn_collision", "Spawn With Collision"), object_control.collision, function(val)
        object_control.collision = val
    end, t("objects.spawn_collision_desc", "New objects will have collision"))
    
    return objectsTab
end

function Object.on_tick()
    if gObjectControls then
        local count = #spawn_state.spawned_objects
        pcall(function()
            layout.set_group_label(gObjectControls, t("groups.spawned_objects", "Spawned Objects") .. " (" .. count .. ")")
        end)
    end
    
    for i = #spawn_state.spawned_objects, 1, -1 do
        local obj_data = spawn_state.spawned_objects[i]
        if obj_data and obj_data.handle then
            local exists = false
            if native and native.does_entity_exist then
                local ok, result = pcall(native.does_entity_exist, obj_data.handle)
                exists = ok and result
            end
            
            if not exists then
                table.remove(spawn_state.spawned_objects, i)
                if spawn_state.selected_object_index > #spawn_state.spawned_objects then
                    spawn_state.selected_object_index = #spawn_state.spawned_objects
                end
                update_object_dropdown()
            end
        end
    end
end

Object.spawn_object = spawn_object
Object.delete_selected_object = delete_selected_object
Object.delete_all_objects = delete_all_objects
Object.get_spawned_objects = function() return spawn_state.spawned_objects end
Object.get_selected_object = get_selected_object

return Object
