-- -------------------------------------------------------------------------
-- Utils/UnifiedSpawner.lua
-- Unified spawner for JSON/Menyoo XML outfits, vehicles, and entities
-- -------------------------------------------------------------------------

local M = {}

-- [Lua 5.4] <const> for function references
local type <const> = type
local pcall <const> = pcall
local pairs <const> = pairs
local ipairs <const> = ipairs
local tostring <const> = tostring
local tonumber <const> = tonumber
local setmetatable <const> = setmetatable
local string_match <const> = string.match
local string_gmatch <const> = string.gmatch
local string_gsub <const> = string.gsub
local string_find <const> = string.find
local string_sub <const> = string.sub
local string_lower <const> = string.lower
local table_insert <const> = table.insert
local math_random <const> = math.random

-- -------------------------------------------------------------------------
-- [Dependencies]
-- -------------------------------------------------------------------------
local natives = nil
local clickui_entity = nil
local util = nil
local scr_vec3 = nil
local debugger = nil
local VehicleCustomizer = nil
local json_lib = nil
local ui = nil

-- [Natives Cache]
local N = {}

-- -------------------------------------------------------------------------
-- [Configuration Constants]
-- -------------------------------------------------------------------------

local DEBUG_ENABLED <const> = false

-- -------------------------------------------------------------------------
-- Internal Helper Functions
-- -------------------------------------------------------------------------

local function debug_log(msg, level)
    if not DEBUG_ENABLED then return end
    if not debugger then return end

    level = level or "DEBUG"
    local log_fn = debugger.debug
    if level == "INFO" then
        log_fn = debugger.info
    elseif level == "WARN" then
        log_fn = debugger.warn
    elseif level == "ERROR" then
        log_fn = debugger.error
    end

    log_fn("[UnifiedSpawner]", tostring(msg))
end

--- @param N table
--- @param natives table
local function cache_all_natives(N, natives)
    if not natives then return end
    local function get(name) return natives[name] end

    -- [Player]
    N.PLAYER_ID = get("PLAYER_ID")
    N.PLAYER_PED_ID = get("PLAYER_PED_ID")
    N.CHANGE_PLAYER_PED = get("CHANGE_PLAYER_PED")
    N.GET_PLAYER_HEADING = get("GET_PLAYER_HEADING")

    -- [Entity]
    N.SET_ENTITY_COORDS = get("SET_ENTITY_COORDS")
    N.SET_ENTITY_ROTATION = get("SET_ENTITY_ROTATION")
    N.SET_ENTITY_HEADING = get("SET_ENTITY_HEADING")
    N.SET_ENTITY_VISIBLE = get("SET_ENTITY_VISIBLE")
    N.SET_ENTITY_ALPHA = get("SET_ENTITY_ALPHA")
    N.SET_ENTITY_INVINCIBLE = get("SET_ENTITY_INVINCIBLE")
    N.SET_ENTITY_PROOFS = get("SET_ENTITY_PROOFS")
    N.SET_ENTITY_COLLISION = get("SET_ENTITY_COLLISION")
    N.SET_ENTITY_HAS_GRAVITY = get("SET_ENTITY_HAS_GRAVITY")
    N.SET_ENTITY_HEALTH = get("SET_ENTITY_HEALTH")
    N.SET_ENTITY_MAX_HEALTH = get("SET_ENTITY_MAX_HEALTH")
    N.SET_ENTITY_MAX_SPEED = get("SET_ENTITY_MAX_SPEED")
    N.SET_ENTITY_LOD_DIST = get("SET_ENTITY_LOD_DIST")
    N.SET_ENTITY_AS_MISSION_ENTITY = get("SET_ENTITY_AS_MISSION_ENTITY")
    N.FREEZE_ENTITY_POSITION = get("FREEZE_ENTITY_POSITION")
    N.GET_ENTITY_COORDS = get("GET_ENTITY_COORDS")
    N.GET_ENTITY_HEADING = get("GET_ENTITY_HEADING")
    N.GET_ENTITY_FORWARD_VECTOR = get("GET_ENTITY_FORWARD_VECTOR")
    N.IS_ENTITY_A_PED = get("IS_ENTITY_A_PED")
    N.IS_ENTITY_A_VEHICLE = get("IS_ENTITY_A_VEHICLE")
    N.IS_ENTITY_ATTACHED = get("IS_ENTITY_ATTACHED")
    N.DOES_ENTITY_EXIST = get("DOES_ENTITY_EXIST")
    N.ATTACH_ENTITY_TO_ENTITY = get("ATTACH_ENTITY_TO_ENTITY")
    N.PROCESS_ENTITY_ATTACHMENTS = get("PROCESS_ENTITY_ATTACHMENTS")
    N.DELETE_ENTITY = get("DELETE_ENTITY")
    N.START_ENTITY_FIRE = get("START_ENTITY_FIRE")
    N.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS = get("GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS")

    -- [Vehicle Mods]
    N.SET_VEHICLE_MOD_KIT = get("SET_VEHICLE_MOD_KIT")
    N.SET_VEHICLE_MOD = get("SET_VEHICLE_MOD")
    N.TOGGLE_VEHICLE_MOD = get("TOGGLE_VEHICLE_MOD")
    N.SET_VEHICLE_WHEEL_TYPE = get("SET_VEHICLE_WHEEL_TYPE")
    N.SET_VEHICLE_WHEEL_SIZE = get("SET_VEHICLE_WHEEL_SIZE") or get("_SET_VEHICLE_WHEEL_SIZE")
    N.SET_VEHICLE_WHEEL_WIDTH = get("SET_VEHICLE_WHEEL_WIDTH") or get("_SET_VEHICLE_WHEEL_WIDTH")
    N.SET_VEHICLE_EXTRA = get("SET_VEHICLE_EXTRA")
    N.SET_VEHICLE_LIVERY = get("SET_VEHICLE_LIVERY")
    N.GET_VEHICLE_LIVERY_COUNT = get("GET_VEHICLE_LIVERY_COUNT")

    -- [Vehicle Colors]
    N.SET_VEHICLE_COLOURS = get("SET_VEHICLE_COLOURS")
    N.SET_VEHICLE_EXTRA_COLOURS = get("SET_VEHICLE_EXTRA_COLOURS")
    N.SET_VEHICLE_CUSTOM_PRIMARY_COLOUR = get("SET_VEHICLE_CUSTOM_PRIMARY_COLOUR")
    N.SET_VEHICLE_CUSTOM_SECONDARY_COLOUR = get("SET_VEHICLE_CUSTOM_SECONDARY_COLOUR")
    N.SET_VEHICLE_NEON_ENABLED = get("SET_VEHICLE_NEON_ENABLED") or get("_SET_VEHICLE_NEON_LIGHT_ENABLED")
    N.SET_VEHICLE_NEON_COLOUR = get("SET_VEHICLE_NEON_COLOUR") or get("SET_VEHICLE_NEON_LIGHTS_COLOUR")
    N.SET_VEHICLE_HEADLIGHT_COLOUR = get("SET_VEHICLE_HEADLIGHT_COLOUR") or get("_SET_VEHICLE_HEADLIGHT_COLOUR")
    N.SET_VEHICLE_TYRE_SMOKE_COLOR = get("SET_VEHICLE_TYRE_SMOKE_COLOR")
    N.SET_VEHICLE_ENVEFF_SCALE = get("SET_VEHICLE_ENVEFF_SCALE") or get("_SET_VEHICLE_PAINT_FADE")

    -- [Vehicle Properties]
    N.SET_VEHICLE_NUMBER_PLATE_TEXT = get("SET_VEHICLE_NUMBER_PLATE_TEXT")
    N.SET_VEHICLE_NUMBER_PLATE_TEXT_INDEX = get("SET_VEHICLE_NUMBER_PLATE_TEXT_INDEX")
    N.SET_VEHICLE_WINDOW_TINT = get("SET_VEHICLE_WINDOW_TINT")
    N.SET_VEHICLE_TYRES_CAN_BURST = get("SET_VEHICLE_TYRES_CAN_BURST")
    N.SET_VEHICLE_ENGINE_ON = get("SET_VEHICLE_ENGINE_ON")
    N.SET_VEHICLE_LIGHTS = get("SET_VEHICLE_LIGHTS")
    N.SET_VEHICLE_RADIO_ENABLED = get("SET_VEHICLE_RADIO_ENABLED")
    N.GET_VEHICLE_PED_IS_IN = get("GET_VEHICLE_PED_IS_IN")
    N.IS_THIS_MODEL_A_HELI = get("IS_THIS_MODEL_A_HELI")
    N.IS_THIS_MODEL_A_PLANE = get("IS_THIS_MODEL_A_PLANE")

    -- [Ped Appearance]
    N.SET_PED_COMPONENT_VARIATION = get("SET_PED_COMPONENT_VARIATION")
    N.SET_PED_PROP_INDEX = get("SET_PED_PROP_INDEX")
    N.CLEAR_PED_PROP = get("CLEAR_PED_PROP")
    N.SET_PED_HEAD_BLEND_DATA = get("SET_PED_HEAD_BLEND_DATA")
    N.SET_PED_HEAD_OVERLAY = get("SET_PED_HEAD_OVERLAY")
    N.SET_PED_HEAD_OVERLAY_COLOR = get("SET_PED_HEAD_OVERLAY_COLOR")
    N.SET_PED_HAIR_COLOR = get("SET_PED_HAIR_COLOR")
    N.SET_PED_EYE_COLOR = get("SET_PED_EYE_COLOR")
    N.SET_PED_MICRO_MORPH = get("SET_PED_MICRO_MORPH") or get("SET_PED_FACE_FEATURE")

    -- [Ped Properties]
    N.SET_PED_MAX_HEALTH = get("SET_PED_MAX_HEALTH")
    N.SET_PED_ARMOUR = get("SET_PED_ARMOUR")
    N.SET_PED_INTO_VEHICLE = get("SET_PED_INTO_VEHICLE")
    N.SET_PED_CONFIG_FLAG = get("SET_PED_CONFIG_FLAG")
    N.SET_PED_MOVEMENT_CLIPSET = get("SET_PED_MOVEMENT_CLIPSET")
    N.GIVE_WEAPON_TO_PED = get("GIVE_WEAPON_TO_PED")
    N.TASK_PLAY_ANIM = get("TASK_PLAY_ANIM")
    N.TASK_START_SCENARIO_IN_PLACE = get("TASK_START_SCENARIO_IN_PLACE")

    -- [Object]
    N.SET_OBJECT_TINT_INDEX = get("SET_OBJECT_TINT_INDEX")

    -- [Particle FX]
    N.USE_PARTICLE_FX_ASSET = get("USE_PARTICLE_FX_ASSET")
    N.START_PARTICLE_FX_LOOPED_ON_ENTITY = get("START_PARTICLE_FX_LOOPED_ON_ENTITY")
    N.STOP_PARTICLE_FX_LOOPED = get("STOP_PARTICLE_FX_LOOPED")

    -- [Misc]
    N.GET_HASH_KEY = get("GET_HASH_KEY")
    N.DRAW_MARKER = get("DRAW_MARKER")
end

-- -------------------------------------------------------------------------
-- [Unified State]
-- -------------------------------------------------------------------------
local state = {
    -- JSON
    json_spawned_entities = {},
    json_spawned_maps = {},
    json_spawned_outfits = {},
    -- INI
    ini_spawned_entities = {},
    ini_parse_cache = {},
    -- Menyoo
    menyoo_spawned_entities = {},
    menyoo_spawned_maps = {},
    menyoo_spawned_outfits = {},
    menyoo_active_ptfx_loops = {},
    menyoo_global_marker_thread = nil,
}

-- -------------------------------------------------------------------------
-- [Settings Tables]
-- -------------------------------------------------------------------------
M.json_settings = {
    delete_old_vehicle = true,
    disable_collision = false,
    vehicle_god_mode = false,
    vehicle_engine_on = true,
    spawn_plane_in_air = false,
    random_color = false,
    random_livery = false,
    upgraded_vehicle = false,
    in_vehicle = true,
    radio_off = false,
    force_custom_tires = false,
    apply_paint_fade = true,
}

M.json_map_settings = {
    teleport_to_map = false,
    delete_old_map = true,
    entity_god_mode = false,
    spawn_frozen = true,
    apply_proofs = true,
}

M.ini_settings = {
    delete_old_vehicle = true,
    disable_collision = false,
    vehicle_god_mode = false,
    vehicle_engine_on = true,
    spawn_plane_in_air = false,
    random_color = false,
    random_livery = false,
    upgraded_vehicle = false,
    in_vehicle = true,
    radio_off = false,
}

M.menyoo_settings = {
    delete_old_vehicle = true,
    disable_collision = false,
    vehicle_god_mode = false,
    vehicle_engine_on = true,
    spawn_plane_in_air = false,
    random_color = false,
    random_livery = false,
    upgraded_vehicle = false,
    in_vehicle = true,
    radio_off = false,
}

M.menyoo_map_settings = {
    delete_old_map = true,
    teleport_to_map = true,
    spawn_frozen = true,
    apply_proofs = true,
    entity_god_mode = false,
}

M.json_outfit_settings = {
    delete_old_outfit = true,
    preview_outfit = false,
    -- spawn_mode: 1 = Spawn Ped, 2 = Apply to Player, 3 = Change Player Model
    spawn_mode = 2,
    disable_collision = false,
}

M.menyoo_outfit_settings = {
    delete_old_outfit = true,
    preview_outfit = false,
    -- spawn_mode: 1 = Spawn Ped, 2 = Apply to Player, 3 = Change Player Model
    spawn_mode = 2,
    disable_collision = false,
}

-- Spawn mode constants
M.OUTFIT_SPAWN_MODE = {
    SPAWN_PED = 1,
    APPLY_TO_PLAYER = 2,
    CHANGE_PLAYER_MODEL = 3,
}

-- -------------------------------------------------------------------------
-- [Shared Constants]
-- -------------------------------------------------------------------------
local BOOL_TRUE <const> = { ["true"] = true, ["1"] = true, ["TRUE"] = true, ["True"] = true }
local HEX_PATTERN <const> = "^0[xX]([0-9a-fA-F]+)$"

-- -------------------------------------------------------------------------
-- [Shared Utility Functions]
-- -------------------------------------------------------------------------

--- Notify spawn error to user
--- @param spawn_err string|nil Error code from spawn function
local function notify_spawn_error(spawn_err)
    if not spawn_err then return end
    local err_msg = clickui_entity and clickui_entity.spawn_errors and clickui_entity.spawn_errors[spawn_err]
    if err_msg then
        if ui and ui.notify then
            ui.notify(err_msg, "Error")
        else
            -- Fallback: try to use global UI if available
            local ok, core = pcall(require, "ClickUl.UI.core")
            if ok and core and core.notify then
                core.notify(err_msg, "Error")
            end
        end
    end
end

local function trim(s)
    if not s then return s end
    return string_match(s, "^%s*(.-)%s*$") or s
end

--- @param filePath string
--- @return string|nil
local function read_file_content(filePath)
    if not filePath then return nil end
    local file = io.open(filePath, "r")
    if not file then return nil end
    local content = file:read("*all")
    file:close()
    if not content or content == "" then return nil end
    return content
end

local function safe_tonumber(str, default)
    if str == nil then return default end
    local t = type(str)
    if t == "number" then return str end
    if t ~= "string" then str = tostring(str) end
    str = trim(str)
    if str == "" then return default end
    str = string_gsub(str, ",", ".")
    if str:match("^%-?0[xX][0-9a-fA-F]+$") then
        return tonumber(str) or default
    end
    return tonumber(str) or default
end

local function to_boolean(val)
    if val == nil then return false end
    if type(val) == "boolean" then return val end
    if type(val) == "number" then return val ~= 0 end
    local s = tostring(val):lower()
    return s == "true" or s == "1"
end

local function escape_pattern(str)
    return (str:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%1"))
end

--- @return function|nil
local function get_vec3()
    return scr_vec3 or rawget(_G, "scr_vec3")
end

--- Get player ped heading
--- @return number heading (0.0 if failed)
local function get_player_heading()
    if not N.PLAYER_PED_ID or not N.GET_ENTITY_HEADING then return 0.0 end
    local ok, ped = pcall(N.PLAYER_PED_ID)
    if not ok or not ped or ped == 0 then return 0.0 end
    local ok2, heading = pcall(N.GET_ENTITY_HEADING, ped)
    return (ok2 and heading) or 0.0
end

--- Set entity heading to player's facing direction
--- @param entity integer
local function set_entity_to_player_heading(entity)
    if not entity or entity == 0 then return end
    local heading = get_player_heading()
    if N.SET_ENTITY_HEADING then
        pcall(N.SET_ENTITY_HEADING, entity, heading)
    end
end

--- @param entity integer
--- @param info table
--- @return boolean
local function apply_ini_entity_options(entity, info)
    if not entity or entity == 0 or not info then return false end
    if not clickui_entity then return false end

    -- Build options from INI info (handle various naming conventions)
    local options = {}

    local collision_val = info.IsCollisionProof or info.collision or info.Collision
    if collision_val ~= nil then
        options.has_collision = not to_boolean(collision_val)
    end

    local frozen_val = info.FrozenPos or info.frozen or info.Frozen or info.froozen or info.Froozen
    if frozen_val ~= nil then
        options.is_frozen = to_boolean(frozen_val)
    end

    if info.OpacityLevel ~= nil then
        local opacity = safe_tonumber(info.OpacityLevel, nil)
        if opacity ~= nil then
            options.alpha = opacity
        end
    end

    if info.IsVisible ~= nil then
        options.is_visible = to_boolean(info.IsVisible)
    end

    clickui_entity.apply_entity_options(entity, options)
    return true
end

--- @param entity integer
--- @return boolean
local function safe_remove_entity(entity)
    if not entity or entity == 0 then return false end
    local remove_fn = clickui_entity and clickui_entity.hard_remove_entity
    if remove_fn then
        remove_fn(entity)
        return true
    end
    return false
end

--- @param filePath string
--- @param errorPrefix string|nil
--- @return table|nil
local function load_and_parse_json(filePath, errorPrefix)
    local prefix = errorPrefix or "JSON"
    local content = read_file_content(filePath)
    if not content then
        return nil
    end

    local ok, jsonData
    if json and json.decode then
        ok, jsonData = pcall(function()
            local j = json.decode(content)
            if type(j) == "userdata" or type(j) == "table" then
                return j
            end
            return nil
        end)
    end

    if not ok or not jsonData then
        if not json_lib then
            local load_ok, lib = pcall(require, "ClickUl.Lib.json")
            if load_ok then json_lib = lib end
        end
        if json_lib and json_lib.decode then
            ok, jsonData = pcall(json_lib.decode, content)
        end
    end

    if not ok or type(jsonData) ~= "table" then
        return nil
    end

    return jsonData
end

-- -------------------------------------------------------------------------
-- [Natives Cache Function]
-- -------------------------------------------------------------------------

--- @param deps table
--- @return table
function M.init(deps)
    debug_log("========== UnifiedSpawner.init() START ==========", "INFO")

    if not deps then
        debug_log("No deps provided, returning M", "WARN")
        return M
    end

    natives = deps.natives
    clickui_entity = deps.clickui_entity
    util = deps.util or rawget(_G, "util")
    scr_vec3 = deps.scr_vec3 or rawget(_G, "scr_vec3")
    debugger = deps.debugger
    VehicleCustomizer = deps.vehicle_customizer
    ui = deps.ui

    debug_log("Dependencies received:", "INFO")
    debug_log("  natives = " .. tostring(natives ~= nil), "INFO")
    debug_log("  clickui_entity = " .. tostring(clickui_entity ~= nil), "INFO")
    debug_log("  util = " .. tostring(util ~= nil), "INFO")
    debug_log("  scr_vec3 = " .. tostring(scr_vec3 ~= nil), "INFO")
    debug_log("  debugger = " .. tostring(debugger ~= nil), "INFO")
    debug_log("  ui = " .. tostring(ui ~= nil), "INFO")

    if not VehicleCustomizer then
        debug_log("Loading VehicleCustomizer...", "INFO")
        local ok, vc = pcall(require, "ClickUl.Utils.VehicleCustomizer")
        if ok and vc then
            VehicleCustomizer = vc
            debug_log("VehicleCustomizer loaded successfully", "INFO")
        else
            debug_log("VehicleCustomizer load failed: " .. tostring(vc), "WARN")
        end
    end

    debug_log("Caching natives...", "INFO")
    cache_all_natives(N, natives)

    if VehicleCustomizer and VehicleCustomizer.init then
        debug_log("Calling VehicleCustomizer.init()...", "INFO")
        VehicleCustomizer.init(natives, debugger)
    end

    debug_log("========== UnifiedSpawner.init() COMPLETE ==========", "INFO")
    return M
end

-- -------------------------------------------------------------------------
-- [JSON Spawner Functions]
-- -------------------------------------------------------------------------

    -- -------------------------------------------------------------------------
    -- [JSON File Loading]
    -- -------------------------------------------------------------------------

    --- Load JSON file into a table.
    --- @param filePath string
    --- @return table|nil
    local function load_json_file(filePath)
        return load_and_parse_json(filePath, "VehicleJSON")
    end

    --- @param hash integer
    --- @return boolean
    local function request_model(hash)
        return clickui_entity.request_model_auto(hash)
    end

    --- @param asset string
    --- @return boolean
    local function request_ptfx_asset(asset)
        return clickui_entity.request_ptfx_asset_auto(asset)
    end

    -- -------------------------------------------------------------------------
    -- [JSON Format Detection]
    -- -------------------------------------------------------------------------

    --- @param data table
    --- @return string
    local function detect_json_format(data)
        if data.type then
            return "constructor"
        end

        if data.base then
            return "jstand"
        end

        if data.craftlab and type(data.craftlab) == "table" then
            return "craftlab"
        end

        return "unknown"
    end

    --- @param data table
    --- @return table
    local function convert_jstand_to_constructor(data)
        local result = {
            type = "VEHICLE",
            hash = data.base and data.base.model,
            children = {},
            vehicle_attributes = {}
        }

        if data.savedata then
            local sd = data.savedata

            -- mods
            if sd.mods then
                result.vehicle_attributes.mods = {}
                for k, v in pairs(sd.mods) do
                    result.vehicle_attributes.mods[k] = v
                end
            end

            -- paint
            result.vehicle_attributes.paint = {
                primary = sd.primaryColor,
                secondary = sd.secondaryColor,
                pearl = sd.pearlColor,
                extra_colors = {
                    pearlescent = sd.pearlColor,
                    wheel = sd.wheelColor
                },
                vehicle_custom_color = {
                    r = sd.customPrimaryColor and sd.customPrimaryColor.r,
                    g = sd.customPrimaryColor and sd.customPrimaryColor.g,
                    b = sd.customPrimaryColor and sd.customPrimaryColor.b,
                    r2 = sd.customSecondaryColor and sd.customSecondaryColor.r,
                    g2 = sd.customSecondaryColor and sd.customSecondaryColor.g,
                    b2 = sd.customSecondaryColor and sd.customSecondaryColor.b
                }
            }

            -- wheels
            result.vehicle_attributes.wheels = {
                wheel_type = sd.wheelType,
                tire_smoke_color = sd.tireSmokeColor
            }

            -- options
            result.vehicle_attributes.options = {
                license_plate_text = sd.plateText,
                license_plate_type = sd.plateIndex,
                window_tint = sd.windowTint,
                bulletproof_tires = sd.bulletproofTires
            }

            -- neon
            if sd.neonEnabled then
                result.vehicle_attributes.neon = {
                    lights = {
                        left = sd.neonLeft,
                        right = sd.neonRight,
                        front = sd.neonFront,
                        back = sd.neonBack
                    },
                    color = sd.neonColor
                }
            end
        end

        if data.vehicles then
            for _, veh in ipairs(data.vehicles) do
                local child = {
                    type = "VEHICLE",
                    hash = veh.model,
                    offset = veh.offset or {x = 0, y = 0, z = 0},
                    rotation = veh.rotation or {x = 0, y = 0, z = 0},
                    options = {
                        bone_index = veh.boneIndex or -1,
                        is_visible = veh.visible ~= false,
                        is_invincible = veh.godmode,
                        has_collision = veh.collision ~= false
                    }
                }
                table_insert(result.children, child)
            end
        end

        if data.objects then
            for _, obj in ipairs(data.objects) do
                local child = {
                    type = "OBJECT",
                    hash = obj.model,
                    offset = obj.offset or {x = 0, y = 0, z = 0},
                    rotation = obj.rotation or {x = 0, y = 0, z = 0},
                    options = {
                        bone_index = obj.boneIndex or -1,
                        is_visible = obj.visible ~= false,
                        has_collision = obj.collision ~= false
                    }
                }
                table_insert(result.children, child)
            end
        end

        if data.peds then
            for _, ped in ipairs(data.peds) do
                local child = {
                    type = "PED",
                    hash = ped.model,
                    offset = ped.offset or {x = 0, y = 0, z = 0},
                    rotation = ped.rotation or {x = 0, y = 0, z = 0},
                    options = {
                        bone_index = ped.boneIndex or -1,
                        is_visible = ped.visible ~= false,
                        has_collision = ped.collision ~= false
                    }
                }
                table_insert(result.children, child)
            end
        end

        return result
    end

    local CRAFTLAB_TYPE_MAP <const> = {
        [1] = "VEHICLE",
        [2] = "PED",
        [3] = "OBJECT"
    }

    --- @param data table
    --- @return table|nil
    local function convert_craftlab_to_constructor(data)
        if not data.craftlab or #data.craftlab == 0 then
            return nil
        end

        local entity_map = {}
        for _, item in ipairs(data.craftlab) do
            local ent = item.entity
            if ent and ent.unique_number then
                entity_map[ent.unique_number] = ent
            end
        end

        local root_entity = nil
        for _, item in ipairs(data.craftlab) do
            local ent = item.entity
            if ent then
                if not ent.is_attached and ent.type == 1 then
                    root_entity = ent
                    break
                end
                if ent.type == 1 and ent.attach_data then
                    local target = ent.attach_data.attached_to_number
                    if not entity_map[target] then
                        root_entity = ent
                        break
                    end
                end
            end
        end

        if not root_entity then
            for _, item in ipairs(data.craftlab) do
                local ent = item.entity
                if ent and not ent.is_attached then
                    root_entity = ent
                    break
                end
            end
        end

        if not root_entity and data.craftlab[1] then
            root_entity = data.craftlab[1].entity
        end

        if not root_entity then
            return nil
        end

        local function convert_entity(ent)
            local entity_type = CRAFTLAB_TYPE_MAP[ent.type] or "OBJECT"
            local result = {
                type = entity_type,
                hash = ent.model,
                children = {},
                options = {
                    is_visible = ent.visible ~= false,
                    has_collision = ent.collision ~= false,
                    is_invincible = ent.invincible == true,
                    is_frozen = ent.freeze == true,
                    has_gravity = ent.gravity ~= false,
                    alpha = ent.alpha_level or 255
                }
            }

            if ent.attach_data then
                result.offset = {
                    x = ent.attach_data.x or 0,
                    y = ent.attach_data.y or 0,
                    z = ent.attach_data.z or 0
                }
                result.rotation = {
                    x = ent.attach_data.pitch or 0,
                    y = ent.attach_data.roll or 0,
                    z = ent.attach_data.yaw or 0
                }
                result.options.bone_index = ent.attach_data.attached_to_bone or 0
            end

            if entity_type == "VEHICLE" and ent.vehicle_data then
                local vd = ent.vehicle_data
                result.vehicle_attributes = {
                    mods = {},
                    paint = {
                        primary = vd.primary_colour,
                        secondary = vd.secondary_colour,
                        extra_colors = {
                            pearlescent = vd.pearl_color,
                            wheel = vd.wheel_color
                        }
                    },
                    wheels = {
                        wheel_type = vd.wheel_type
                    },
                    options = {
                        license_plate_text = vd.number_plate_text,
                        license_plate_type = vd.number_plate_text_index,
                        window_tint = vd.window_tint,
                        bulletproof_tires = not vd.tyres_can_burst
                    },
                    neon = {}
                }

                if vd.rgb_colors then
                    if vd.is_custom_primary_color then
                        result.vehicle_attributes.paint.vehicle_custom_color = {
                            r = vd.rgb_colors.custom_primary_colour_r,
                            g = vd.rgb_colors.custom_primary_colour_g,
                            b = vd.rgb_colors.custom_primary_colour_b
                        }
                    end
                    if vd.is_custom_secondary_color then
                        result.vehicle_attributes.paint.vehicle_custom_color = result.vehicle_attributes.paint.vehicle_custom_color or {}
                        result.vehicle_attributes.paint.vehicle_custom_color.r2 = vd.rgb_colors.custom_secondary_colour_r
                        result.vehicle_attributes.paint.vehicle_custom_color.g2 = vd.rgb_colors.custom_secondary_colour_g
                        result.vehicle_attributes.paint.vehicle_custom_color.b2 = vd.rgb_colors.custom_secondary_colour_b
                    end
                    result.vehicle_attributes.neon.color = {
                        r = vd.rgb_colors.neon_lights_colour_r,
                        g = vd.rgb_colors.neon_lights_colour_g,
                        b = vd.rgb_colors.neon_lights_colour_b
                    }
                    result.vehicle_attributes.wheels.tire_smoke_color = {
                        r = vd.rgb_colors.tyre_smoke_colour_r,
                        g = vd.rgb_colors.tyre_smoke_colour_g,
                        b = vd.rgb_colors.tyre_smoke_colour_b
                    }
                end

                if vd.neon then
                    result.vehicle_attributes.neon.lights = {
                        left = vd.neon.is_enabled_0,
                        right = vd.neon.is_enabled_1,
                        front = vd.neon.is_enabled_2,
                        back = vd.neon.is_enabled_3
                    }
                end

                if vd.mod_slot then
                    for key, value in pairs(vd.mod_slot) do
                        local modId = string_match(key, "mod_index_(%d+)")
                        if modId then
                            result.vehicle_attributes.mods["_" .. modId] = value
                        end
                        local toggleId = string_match(key, "mod_toggle_(%d+)")
                        if toggleId then
                            result.vehicle_attributes.mods["_" .. toggleId] = value
                        end
                    end
                end
            end

            return result
        end

        local result = convert_entity(root_entity)

        local function find_children(parent_number)
            local children = {}
            for _, item in ipairs(data.craftlab) do
                local ent = item.entity
                if ent and ent.is_attached and ent.attach_data then
                    if ent.attach_data.attached_to_number == parent_number then
                        local child = convert_entity(ent)
                        local grandchildren = find_children(ent.unique_number)
                        for _, gc in ipairs(grandchildren) do
                            table_insert(child.children, gc)
                        end
                        table_insert(children, child)
                    end
                end
            end
            return children
        end

        result.children = find_children(root_entity.unique_number)

        return result
    end

    -- -------------------------------------------------------------------------
    -- [Vehicle Attributes Application]
    -- -------------------------------------------------------------------------

    --- @param vehicle integer
    --- @param attrs table
    local function apply_vehicle_attributes(vehicle, attrs)
        if not attrs then return end

        if VehicleCustomizer and VehicleCustomizer.apply_json_spawner_mods then
            VehicleCustomizer.apply_json_spawner_mods(vehicle, attrs, M.json_settings)
        end
    end

    -- -------------------------------------------------------------------------
    -- [Ped Attributes Application]
    -- -------------------------------------------------------------------------

    --- @param ped integer
    --- @param animation table
    --- @return table created_props Array of created prop entity handles
    local function apply_ped_animation(ped, animation)
        if not animation then return {} end
        local created_props = {}

        if animation.scenario then
            clickui_entity.start_scenario(ped, animation.scenario)
        elseif animation.dictionary and animation.clip then
            clickui_entity.play_anim(ped, animation.dictionary, animation.clip, {
                loop = animation.loop
            })
        end

        -- Handle animation props (e.g., glowsticks, cups attached to bones)
        if animation.props then
            local props_count = 0
            for _ in pairs(animation.props) do props_count = props_count + 1 end
            if props_count > 0 then
                if clickui_entity and clickui_entity.spawn_animation_props then
                    created_props = clickui_entity.spawn_animation_props(ped, animation.props)
                end
            end
        end

        return created_props
    end

    --- @param components table
    --- @return table
    local function convert_components_format(components)
        if not components then return nil end
        local result = {}
        for key, comp in pairs(components) do
            local compId = tonumber(string_match(key, "_(%d+)")) or tonumber(key)
            if compId then
                result[compId] = {
                    drawable = safe_tonumber(comp.drawable_variation, 0),
                    texture = safe_tonumber(comp.texture_variation, 0),
                    palette = safe_tonumber(comp.palette_variation, 0)
                }
            end
        end
        return result
    end

    --- @param props table
    --- @return table
    local function convert_props_format(props)
        if not props then return nil end
        local result = {}
        for key, prop in pairs(props) do
            local propId = tonumber(string_match(key, "_(%d+)")) or tonumber(key)
            if propId then
                result[propId] = {
                    drawable = safe_tonumber(prop.drawable_variation, -1),
                    texture = safe_tonumber(prop.texture_variation, 0)
                }
            end
        end
        return result
    end

    --- @param head_overlays table
    --- @return table
    local function convert_head_overlays_format(head_overlays)
        if not head_overlays then return nil end
        local result = {}
        for key, overlay in pairs(head_overlays) do
            local overlayId = tonumber(string_match(key, "_(%d+)")) or tonumber(key)
            if overlayId then
                local overlayIndex = overlay
                local opacity = 1.0
                if type(overlay) == "table" then
                    overlayIndex = overlay.index or overlay.value or overlay[1]
                    opacity = overlay.opacity or overlay[2] or 1.0
                end
                overlayIndex = safe_tonumber(overlayIndex, -1)
                if overlayIndex >= 0 then
                    result[overlayId] = {
                        index = overlayIndex,
                        opacity = opacity
                    }
                else
                    result[overlayId] = {
                        index = 255,
                        opacity = 0.0
                    }
                end
            end
        end
        return result
    end

    --- @param ped integer
    --- @param components table
    local function apply_ped_components(ped, components)
        if not components then return end

        local converted = convert_components_format(components)
        clickui_entity.apply_ped_components(ped, converted)
    end

    --- @param ped integer
    --- @param props table
    local function apply_ped_props(ped, props)
        if not props then return end

        local converted = convert_props_format(props)
        clickui_entity.apply_ped_props(ped, converted)
    end

    --- @param ped integer
    --- @param attrs table
    --- @param entities table|nil Optional entities list to register animation props
    local function apply_ped_attributes(ped, attrs, entities)
        if not attrs then return end

        apply_ped_components(ped, attrs.components)

        apply_ped_props(ped, attrs.props)

        if attrs.max_health then
            local max_hp = safe_tonumber(attrs.max_health, 200)
            clickui_entity.set_ped_health(ped, max_hp, max_hp)
        end

        local armor_value = attrs.armor or attrs.armour
        if armor_value ~= nil then
            clickui_entity.set_ped_armour(ped, safe_tonumber(armor_value, 0))
        end

        if attrs.head_overlays then
            local converted = convert_head_overlays_format(attrs.head_overlays)
            clickui_entity.apply_ped_head_overlays(ped, converted)
        end

        if attrs.eye_color ~= nil then
            local eye_color = safe_tonumber(attrs.eye_color, -1)
            if eye_color >= 0 then
                clickui_entity.set_ped_eye_color(ped, eye_color)
            end
        end

        if attrs.ignore_events then
            clickui_entity.block_ped_events(ped, true)
        end

        if attrs.keep_on_task ~= nil then
            clickui_entity.set_ped_keep_task(ped, to_boolean(attrs.keep_on_task))
        end

        if attrs.current_weapon and N.GIVE_WEAPON_TO_PED then
            local weaponHash = attrs.current_weapon
            if type(weaponHash) == "string" then
                weaponHash = N.GET_HASH_KEY(weaponHash)
            end
            N.GIVE_WEAPON_TO_PED(ped, weaponHash, 9999, false, true)
        end

        if attrs.weapon and N.GIVE_WEAPON_TO_PED then
            local weaponHash = attrs.weapon
            if type(weaponHash) == "table" then
                weaponHash = weaponHash.hash or weaponHash.model or weaponHash.name or weaponHash[1]
                if type(weaponHash) == "table" then
                    weaponHash = weaponHash.hash or weaponHash.model or weaponHash.name or weaponHash[1]
                end
            end
            if type(weaponHash) == "string" then
                weaponHash = N.GET_HASH_KEY(weaponHash)
            end
            if type(weaponHash) == "number" then
                N.GIVE_WEAPON_TO_PED(ped, weaponHash, 9999, false, true)
            end
        end

        -- Apply animation and register created props to entity management
        local created_props = apply_ped_animation(ped, attrs.animation)
        if entities and #created_props > 0 then
            for _, prop in ipairs(created_props) do
                table_insert(entities, prop)
            end
        end
    end

    -- -------------------------------------------------------------------------
    -- [Particle Effects]
    -- -------------------------------------------------------------------------

    --- @param entity integer
    --- @param ptfx table
    --- @return integer|nil
    local function start_particle_on_entity(entity, ptfx)
        if not ptfx or not ptfx.asset or not ptfx.effect_name then
            return nil
        end

        if not request_ptfx_asset(ptfx.asset) then
            return nil
        end

        N.USE_PARTICLE_FX_ASSET(ptfx.asset)

        local scale = safe_tonumber(ptfx.scale, 1.0)
        local offset = ptfx.offset or {x = 0, y = 0, z = 0}
        local rotation = ptfx.rotation or {x = 0, y = 0, z = 0}
        local bone_index = safe_tonumber(ptfx.bone_index, 0)

        local vec3 = get_vec3()
        if not vec3 then
            return nil
        end

        local offsetVec = vec3(offset.x or 0, offset.y or 0, offset.z or 0)
        local rotationVec = vec3(rotation.x or 0, rotation.y or 0, rotation.z or 0)

        local handle = 0

        if bone_index > 0 and N.START_PARTICLE_FX_LOOPED_ON_ENTITY_BONE then
            local ok, result = pcall(N.START_PARTICLE_FX_LOOPED_ON_ENTITY_BONE,
                ptfx.effect_name,
                entity,
                offsetVec,
                rotationVec,
                bone_index,
                scale,
                false, false, false
            )
            if ok then
                handle = result or 0
            end
        else
            local ok, result = pcall(N.START_PARTICLE_FX_LOOPED_ON_ENTITY,
                ptfx.effect_name,
                entity,
                offsetVec,
                rotationVec,
                scale,
                false, false, false
            )
            if ok then
                handle = result or 0
            end
        end

        if ptfx.color and handle and handle > 0 and N.SET_PARTICLE_FX_LOOPED_COLOUR then
            pcall(N.SET_PARTICLE_FX_LOOPED_COLOUR, handle,
                safe_tonumber(ptfx.color.r, 1.0),
                safe_tonumber(ptfx.color.g, 1.0),
                safe_tonumber(ptfx.color.b, 1.0),
                false)
        end

        if handle and handle > 0 then
            clickui_entity.register_particle(entity, handle)
        end

        return handle
    end

    -- -------------------------------------------------------------------------
    -- [Entity Spawning]
    -- -------------------------------------------------------------------------

    --- @param child table
    --- @param parentHandle integer
    --- @param depth integer
    --- @param entities table
    local function spawn_child_entity(child, parentHandle, depth, entities, opts)
        if depth > 10 then
            return
        end

        local childType = child.type or "OBJECT"

        if childType == "PARTICLE" then
            local ptfx = child.particle_attributes or child
            if ptfx then
                ptfx.offset = ptfx.offset or child.offset
                ptfx.rotation = ptfx.rotation or child.rotation
            end
            start_particle_on_entity(parentHandle, ptfx)
            return
        end

        local childHash = child.hash or child.model
        local originalModelName = childHash

        if not childHash then
            return
        end

        if type(childHash) == "string" then
            childHash = N.GET_HASH_KEY(childHash)
        end

        debug_log("spawn_child_entity: type=" .. childType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(childHash), "DEBUG")

        local parentPos = N.GET_ENTITY_COORDS(parentHandle, true)
        local parentHeading = N.GET_ENTITY_HEADING(parentHandle)

        local offset = child.offset or {x = 0, y = 0, z = 0}
        local rotation = child.rotation or {x = 0, y = 0, z = 0}
        local worldRotation = child.world_rotation or child.worldRotation or rotation

        local shouldAttach = true
        if child.is_attached ~= nil then
            shouldAttach = child.is_attached
        end
        if child.options and child.options.is_attached ~= nil then
            shouldAttach = child.options.is_attached
        end

        local spawnPos
        if child.position and not (opts and opts.ignore_position) then
            spawnPos = {
                x = safe_tonumber(child.position.x, parentPos.x),
                y = safe_tonumber(child.position.y, parentPos.y),
                z = safe_tonumber(child.position.z, parentPos.z)
            }
        elseif parentHandle and parentHandle ~= 0 then
            if shouldAttach then
                spawnPos = parentPos
            else
                spawnPos = {
                    x = parentPos.x + safe_tonumber(offset.x, 0),
                    y = parentPos.y + safe_tonumber(offset.y, 0),
                    z = parentPos.z + safe_tonumber(offset.z, 0)
                }
            end
        else
            spawnPos = {
                x = safe_tonumber(offset.x, 0),
                y = safe_tonumber(offset.y, 0),
                z = safe_tonumber(offset.z, 0)
            }
        end

        local heading = safe_tonumber(worldRotation.z, parentHeading or 0.0)

        local childHandle = 0
        local spawn_err = nil
        if childType == "VEHICLE" and clickui_entity.spawn_vehicle then
            childHandle, spawn_err = clickui_entity.spawn_vehicle(childHash, spawnPos, heading, {})
        elseif childType == "PED" and clickui_entity.spawn_ped then
            childHandle, spawn_err = clickui_entity.spawn_ped(childHash, spawnPos, heading, 26)
        elseif clickui_entity.spawn_object then -- OBJECT
            childHandle, spawn_err = clickui_entity.spawn_object(childHash, spawnPos, true)
        end

        if not childHandle or childHandle == 0 then
            debug_log("spawn_child_entity FAILED: type=" .. childType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(childHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return
        end

        table_insert(entities, childHandle)

        -- Apply entity options
        -- If disable_collision is set from opts, force disable collision
        local options = child.options or {}
        if opts and opts.disable_collision then
            options.has_collision = false
        elseif options.has_collision == nil then
            options.has_collision = true
        end
        if options.is_visible == nil then
            options.is_visible = true
        end
        clickui_entity.apply_entity_options(childHandle, options)

        if childType == "VEHICLE" and child.vehicle_attributes then
            apply_vehicle_attributes(childHandle, child.vehicle_attributes)
        end

        if childType == "PED" and child.ped_attributes then
            apply_ped_attributes(childHandle, child.ped_attributes, entities)
        end

        if N.SET_ENTITY_ROTATION then
            local vec3 = get_vec3()
            if vec3 then
                local rotVec = vec3(
                    safe_tonumber(worldRotation.x, 0),
                    safe_tonumber(worldRotation.y, 0),
                    safe_tonumber(worldRotation.z, 0)
                )
                pcall(N.SET_ENTITY_ROTATION, childHandle, rotVec, 2, true)
            end
        end

        local boneIndex = (child.options and child.options.bone_index) or 0

        local vec3 = get_vec3()
        if vec3 then
            local offsetVec = vec3(offset.x or 0, offset.y or 0, offset.z or 0)
            local rotationVec = vec3(rotation.x or 0, rotation.y or 0, rotation.z or 0)

            local is_ped = false
            if N.IS_ENTITY_A_PED then
                local pok, presult = pcall(N.IS_ENTITY_A_PED, childHandle)
                is_ped = pok and presult
            end

            local attach_ok = false
            if shouldAttach and parentHandle and parentHandle ~= 0 then
                -- bActiveCollisions uses options.has_collision
                local activeCollisions = options.has_collision ~= false
                attach_ok = pcall(N.ATTACH_ENTITY_TO_ENTITY,
                    childHandle,
                    parentHandle,
                    boneIndex,
                    offsetVec,
                    rotationVec,
                    false,
                    false,
                    activeCollisions,
                    is_ped,
                    2,
                    true,
                    false
                )
            end

            if attach_ok and N.PROCESS_ENTITY_ATTACHMENTS then
                pcall(N.PROCESS_ENTITY_ATTACHMENTS, parentHandle)
            end
        end

        if child.particle_attributes then
            start_particle_on_entity(childHandle, child.particle_attributes)
        end

        if child.children then
            for _, grandchild in ipairs(child.children) do
                spawn_child_entity(grandchild, childHandle, depth + 1, entities, opts)
            end
        end
    end

    -- -------------------------------------------------------------------------
    -- [Main Spawn Functions]
    -- -------------------------------------------------------------------------

    --- @param jsonData table
    --- @param pos table|nil
    --- @param heading number|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_from_json_data(jsonData, pos, heading)
        if not jsonData then
            return nil, nil
        end

        local format = detect_json_format(jsonData)
        local data = jsonData  ---@type table|nil

        if format == "jstand" then
            data = convert_jstand_to_constructor(jsonData)
        elseif format == "craftlab" then
            data = convert_craftlab_to_constructor(jsonData)
            if not data then
                return nil, nil
            end
        elseif format == "unknown" then
            return nil, nil
        end

        if not data then
            return nil, nil
        end

        local rootType = data.type or "VEHICLE"
        local rootHash = data.hash or data.model
        local originalModelName = rootHash
        if not rootHash then
            return nil, nil
        end

        if type(rootHash) == "string" then
            rootHash = N.GET_HASH_KEY(rootHash)
        end

        if not clickui_entity.request_model_auto(rootHash) then
            debug_log("json_spawn_entity: model request failed, original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash), "ERROR")
            return nil, nil
        end

        local ped = N.PLAYER_PED_ID and N.PLAYER_PED_ID()
        local pedHeading = get_player_heading()

        if not pos then
            local pedPos = ped and N.GET_ENTITY_COORDS and N.GET_ENTITY_COORDS(ped, true)
            local forward = ped and N.GET_ENTITY_FORWARD_VECTOR and N.GET_ENTITY_FORWARD_VECTOR(ped)
            if pedPos and forward then
                pos = {
                    x = pedPos.x + forward.x * 5.0,
                    y = pedPos.y + forward.y * 5.0,
                    z = pedPos.z
                }
            else
                pos = { x = 0.0, y = 0.0, z = 0.0 }
            end
        end
        heading = heading or pedHeading

        if rootType == "VEHICLE" and M.json_settings.delete_old_vehicle then
            local oldVeh = N.GET_VEHICLE_PED_IS_IN(ped, false)
            if oldVeh ~= 0 and clickui_entity and clickui_entity.hard_remove_entity then
                clickui_entity.hard_remove_entity(oldVeh)
            end
        end

        local rootHandle = 0
        local spawn_err = nil
        if rootType == "VEHICLE" then
            rootHandle, spawn_err = clickui_entity.spawn_vehicle(rootHash, pos, heading, {})
        elseif rootType == "PED" then
            rootHandle, spawn_err = clickui_entity.spawn_ped(rootHash, pos, heading, 26)
        elseif rootType == "OBJECT" then
            rootHandle, spawn_err = clickui_entity.spawn_object(rootHash, pos, true)
        else
            return nil, nil
        end

        if not rootHandle or rootHandle == 0 then
            debug_log("json_spawn_root FAILED: type=" .. rootType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return nil, nil
        end

        local entities = {rootHandle}

        if rootType == "VEHICLE" and data.vehicle_attributes then
            apply_vehicle_attributes(rootHandle, data.vehicle_attributes)
        elseif rootType == "PED" and data.ped_attributes then
            apply_ped_attributes(rootHandle, data.ped_attributes, entities)
        end

        -- Apply entity options (default collision = true)
        local options = data.options or {}
        if options.has_collision == nil then
            options.has_collision = true
        end
        if options.is_visible == nil then
            options.is_visible = true
        end
        -- Merge settings into options (settings override JSON)
        if rootType == "VEHICLE" and M.json_settings.vehicle_god_mode then
            options.is_invincible = true
        end
        clickui_entity.apply_entity_options(rootHandle, options)

        if rootType == "VEHICLE" then
            if M.json_settings.vehicle_engine_on and VehicleCustomizer then
                VehicleCustomizer.set_engine_on(rootHandle, true)
            end
            if M.json_settings.radio_off and VehicleCustomizer then
                VehicleCustomizer.set_radio_enabled(rootHandle, false)
            end
            if M.json_settings.random_color and VehicleCustomizer then
                local c1, c2 = math_random(0, 159), math_random(0, 159)
                VehicleCustomizer.set_vehicle_color(rootHandle, c1, c2)
            end
            if M.json_settings.random_livery and VehicleCustomizer then
                local count = VehicleCustomizer.get_livery_count(rootHandle)
                if count > 0 then
                    VehicleCustomizer.set_livery(rootHandle, math_random(0, count - 1))
                end
            end
            if M.json_settings.upgraded_vehicle and VehicleCustomizer and VehicleCustomizer.apply_max_performance then
                VehicleCustomizer.apply_max_performance(rootHandle)
            end
            if M.json_settings.spawn_plane_in_air and N.GET_ENTITY_MODEL then
                local ok, model = pcall(N.GET_ENTITY_MODEL, rootHandle)
                if ok and model then
                    local isPlane = N.IS_THIS_MODEL_A_PLANE and N.IS_THIS_MODEL_A_PLANE(model)
                    local isHeli = N.IS_THIS_MODEL_A_HELI and N.IS_THIS_MODEL_A_HELI(model)
                    if (isPlane or isHeli) and N.GET_ENTITY_COORDS and N.SET_ENTITY_COORDS then
                        local ok2, coords = pcall(N.GET_ENTITY_COORDS, rootHandle, true)
                        if ok2 and coords then
                            pcall(N.SET_ENTITY_COORDS, rootHandle, coords.x, coords.y, coords.z + 50.0, false, false, false, false)
                        end
                    end
                end
            end
        end

        if data.children then
            for _, child in ipairs(data.children) do
                spawn_child_entity(child, rootHandle, 1, entities)
            end
        end

        if data.particle_attributes then
            start_particle_on_entity(rootHandle, data.particle_attributes)
        end

        if rootType == "VEHICLE" and M.json_settings.in_vehicle then
            local ped = N.PLAYER_PED_ID()
            N.SET_PED_INTO_VEHICLE(ped, rootHandle, -1)
        end

        state.json_spawned_entities = entities
        return rootHandle, entities
    end

    --- @param filePath string
    --- @param pos table|nil
    --- @param heading number|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_from_file(filePath, pos, heading)
        local jsonData = load_and_parse_json(filePath, "VehicleJSON")
        if not jsonData then
            return nil, nil
        end
        return M.json_spawn_from_json_data(jsonData, pos, heading)
    end

    function M.json_delete_all_spawned()
        local remove_fn = clickui_entity and clickui_entity.hard_remove_entity
        for _, entity in ipairs(state.json_spawned_entities) do
            if remove_fn and N.DOES_ENTITY_EXIST and N.DOES_ENTITY_EXIST(entity) then
                remove_fn(entity)
            end
        end
        state.json_spawned_entities = {}
    end

    --- @return table
    function M.json_get_spawned_entities()
        return state.json_spawned_entities
    end

    -- -------------------------------------------------------------------------
    -- [Map Spawning]
    -- -------------------------------------------------------------------------

    --- @param child table
    --- @param parentHandle integer|nil
    --- @param refCoords table
    --- @param depth integer
    --- @param entities table
    local function spawn_map_child(child, parentHandle, refCoords, depth, entities)
        if depth > 10 then
            return
        end

        local childType = child.type or "OBJECT"

        if childType == "PARTICLE" then
            local ptfx = child.particle_attributes or child
            if ptfx and parentHandle then
                ptfx.offset = ptfx.offset or child.offset
                ptfx.rotation = ptfx.rotation or child.rotation
                start_particle_on_entity(parentHandle, ptfx)
            end
            return
        end

        local childHash = child.hash or child.model
        local originalModelName = childHash
        if not childHash then
            return
        end

        if type(childHash) == "string" then
            childHash = N.GET_HASH_KEY(childHash)
        end

        debug_log("xml_spawn_child: type=" .. childType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(childHash), "DEBUG")

        local spawnPos
        local offset = child.offset or {x = 0, y = 0, z = 0}
        local offsetX = safe_tonumber(offset.x, 0)
        local offsetY = safe_tonumber(offset.y, 0)
        local offsetZ = safe_tonumber(offset.z, 0)

        if child.position then
            spawnPos = {
                x = safe_tonumber(child.position.x, refCoords.x),
                y = safe_tonumber(child.position.y, refCoords.y),
                z = safe_tonumber(child.position.z, refCoords.z)
            }
        elseif parentHandle and parentHandle ~= 0 then
            local parentPos = N.GET_ENTITY_COORDS(parentHandle, true)
            spawnPos = {
                x = parentPos.x + offsetX,
                y = parentPos.y + offsetY,
                z = parentPos.z + offsetZ
            }
        else
            spawnPos = {
                x = refCoords.x + offsetX,
                y = refCoords.y + offsetY,
                z = refCoords.z + offsetZ
            }
        end

        local rotation = child.rotation or {x = 0, y = 0, z = 0}
        local worldRotation = child.world_rotation or child.worldRotation or rotation
        local heading = safe_tonumber(worldRotation.z, 0)

        local childHandle = 0
        local spawn_err = nil
        if childType == "VEHICLE" and clickui_entity.spawn_vehicle then
            childHandle, spawn_err = clickui_entity.spawn_vehicle(childHash, spawnPos, heading, {})
        elseif childType == "PED" and clickui_entity.spawn_ped then
            childHandle, spawn_err = clickui_entity.spawn_ped(childHash, spawnPos, heading, 26)
        elseif clickui_entity.spawn_object then
            childHandle, spawn_err = clickui_entity.spawn_object(childHash, spawnPos, true)
        end

        if not childHandle or childHandle == 0 then
            debug_log("xml_spawn_child FAILED: type=" .. childType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(childHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return
        end

        table_insert(entities, childHandle)

        -- Apply entity options (default collision = true for map spawning)
        local options = child.options or {}
        if options.has_collision == nil then
            options.has_collision = true
        end
        if options.is_visible == nil then
            options.is_visible = true
        end
        -- Merge settings into options (settings override JSON)
        if M.json_map_settings.entity_god_mode then
            options.is_invincible = true
        end
        if M.json_map_settings.spawn_frozen then
            options.is_frozen = true
        end
        clickui_entity.apply_entity_options(childHandle, options)

        if childType == "VEHICLE" and child.vehicle_attributes then
            apply_vehicle_attributes(childHandle, child.vehicle_attributes)
        end

        if childType == "PED" and child.ped_attributes then
            apply_ped_attributes(childHandle, child.ped_attributes, entities)
        end

        if N.SET_ENTITY_ROTATION then
            local vec3 = get_vec3()
            if vec3 then
                local rotVec = vec3(
                    safe_tonumber(worldRotation.x, 0),
                    safe_tonumber(worldRotation.y, 0),
                    safe_tonumber(worldRotation.z, 0)
                )
                pcall(N.SET_ENTITY_ROTATION, childHandle, rotVec, 2, true)
            end
        end

        -- Determine if attachment is needed
        -- Vehicles not attached by default, otherwise cannot open doors/enter/drive
        local shouldAttach = false
        if childType ~= "VEHICLE" then
            -- Non-vehicle: attach if offset exists
            if offsetX ~= 0 or offsetY ~= 0 or offsetZ ~= 0 then
                shouldAttach = true
            end
        end
        -- JSON explicit is_attached overrides default
        if child.is_attached ~= nil then
            shouldAttach = child.is_attached
        end
        if child.options and child.options.is_attached ~= nil then
            shouldAttach = child.options.is_attached
        end

        if shouldAttach and parentHandle and parentHandle ~= 0 then
            local boneIndex = (child.options and child.options.bone_index) or 0
            local vec3 = get_vec3()

            if vec3 then
                local offsetVec = vec3(offsetX, offsetY, offsetZ)
                local rotationVec = vec3(
                    safe_tonumber(rotation.x, 0),
                    safe_tonumber(rotation.y, 0),
                    safe_tonumber(rotation.z, 0)
                )

                local is_ped = false
                if N.IS_ENTITY_A_PED then
                    local pok, presult = pcall(N.IS_ENTITY_A_PED, childHandle)
                    is_ped = pok and presult
                end

                local activeCollisions = options.has_collision == true
                pcall(N.ATTACH_ENTITY_TO_ENTITY,
                    childHandle, parentHandle, boneIndex,
                    offsetVec, rotationVec,
                    false, false, activeCollisions, is_ped, 2, true, false
                )

                if N.PROCESS_ENTITY_ATTACHMENTS then
                    pcall(N.PROCESS_ENTITY_ATTACHMENTS, parentHandle)
                end

                -- Re-apply entity options after attachment
                clickui_entity.apply_entity_options(childHandle, options)
            end
        end

        if child.particle_attributes then
            start_particle_on_entity(childHandle, child.particle_attributes)
        end

        if child.children then
            for _, grandchild in ipairs(child.children) do
                spawn_map_child(grandchild, childHandle, spawnPos, depth + 1, entities)
            end
        end
    end

    --- @param jsonData table
    --- @param refCoords table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_map_from_json_data(jsonData, refCoords)
        if not jsonData then
            return nil, nil
        end

        local format = detect_json_format(jsonData)
        local data = jsonData

        if format == "jstand" then
            data = convert_jstand_to_constructor(jsonData)
        elseif format == "craftlab" then
            data = convert_craftlab_to_constructor(jsonData)
            if not data then
                return nil, nil
            end
        elseif format == "unknown" then
            return nil, nil
        end

        if not data then
            return nil, nil
        end

        local rootType = data.type or "OBJECT"
        local rootHash = data.hash or data.model
        local originalModelName = rootHash

        if not rootHash then
            return nil, nil
        end

        if type(rootHash) == "string" then
            rootHash = N.GET_HASH_KEY(rootHash)
        end

        debug_log("xml_spawn_root: type=" .. rootType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash), "DEBUG")

        if M.json_map_settings.delete_old_map then
            M.json_delete_all_spawned_maps()
        end

        local spawnPos
        if data.always_spawn_at_position and data.position then
            spawnPos = {
                x = safe_tonumber(data.position.x, 0),
                y = safe_tonumber(data.position.y, 0),
                z = safe_tonumber(data.position.z, 0)
            }
        elseif refCoords then
            spawnPos = refCoords
        else
            local ped = N.PLAYER_PED_ID()
            local pedPos = N.GET_ENTITY_COORDS(ped, true)
            local forward = N.GET_ENTITY_FORWARD_VECTOR(ped)
            spawnPos = {
                x = pedPos.x + forward.x * 5.0,
                y = pedPos.y + forward.y * 5.0,
                z = pedPos.z
            }
        end

        local rotation = data.rotation or {x = 0, y = 0, z = 0}
        local worldRotation = data.world_rotation or data.worldRotation or rotation
        local heading = safe_tonumber(worldRotation.z, 0)

        local rootHandle = 0
        local spawn_err = nil
        if rootType == "VEHICLE" then
            rootHandle, spawn_err = clickui_entity.spawn_vehicle(rootHash, spawnPos, heading, {})
        elseif rootType == "PED" then
            rootHandle, spawn_err = clickui_entity.spawn_ped(rootHash, spawnPos, heading, 26)
        else
            rootHandle, spawn_err = clickui_entity.spawn_object(rootHash, spawnPos, true)
        end

        if not rootHandle or rootHandle == 0 then
            debug_log("xml_spawn_root FAILED: type=" .. rootType .. ", original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return nil, nil
        end

        local entities = {rootHandle}

        if rootType == "VEHICLE" and data.vehicle_attributes then
            apply_vehicle_attributes(rootHandle, data.vehicle_attributes)
        elseif rootType == "PED" and data.ped_attributes then
            apply_ped_attributes(rootHandle, data.ped_attributes, entities)
        end

        -- Apply entity options (default collision = true)
        local options = data.options or {}
        if options.has_collision == nil then
            options.has_collision = true
        end
        if options.is_visible == nil then
            options.is_visible = true
        end
        -- Merge settings into options (only when JSON doesn't specify)
        if options.is_invincible == nil and M.json_map_settings.entity_god_mode then
            options.is_invincible = true
        end
        if options.is_frozen == nil and M.json_map_settings.spawn_frozen then
            options.is_frozen = true
        end
        clickui_entity.apply_entity_options(rootHandle, options)

        if N.SET_ENTITY_ROTATION then
            local vec3 = get_vec3()
            if vec3 then
                local rotVec = vec3(
                    safe_tonumber(worldRotation.x, 0),
                    safe_tonumber(worldRotation.y, 0),
                    safe_tonumber(worldRotation.z, 0)
                )
                pcall(N.SET_ENTITY_ROTATION, rootHandle, rotVec, 2, true)
            end
        end

        if data.children then
            for _, child in ipairs(data.children) do
                spawn_map_child(child, rootHandle, spawnPos, 1, entities)
            end
        end

        if data.particle_attributes then
            start_particle_on_entity(rootHandle, data.particle_attributes)
        end

        if M.json_map_settings.teleport_to_map then
            local ped = N.PLAYER_PED_ID()
            if N.SET_ENTITY_COORDS then
                local vec3 = get_vec3()
                if vec3 then
                    local teleportPos = vec3(spawnPos.x, spawnPos.y, spawnPos.z + 1.0)
                    pcall(N.SET_ENTITY_COORDS, ped, teleportPos, false, false, false, true)
                end
            end
        end

        table_insert(state.json_spawned_maps, {
            root = rootHandle,
            entities = entities,
            position = spawnPos
        })
        return rootHandle, entities
    end

    --- @param filePath string
    --- @param refCoords table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_map_from_file(filePath, refCoords)
        local jsonData = load_and_parse_json(filePath, "MapJSON")
        if not jsonData then
            return nil, nil
        end
        local rootHandle, entities = M.json_spawn_map_from_json_data(jsonData, refCoords)
        -- Store file_path in the last spawned map entry
        if rootHandle and #state.json_spawned_maps > 0 then
            state.json_spawned_maps[#state.json_spawned_maps].file_path = filePath
        end
        return rootHandle, entities
    end

    --- Delete a single JSON map by index
    --- @param idx integer
    --- @return boolean
    function M.json_delete_map(idx)
        local mapEntry = state.json_spawned_maps[idx]
        if not mapEntry then return false end

        if mapEntry.entities then
            for _, entity in ipairs(mapEntry.entities) do
                if clickui_entity and clickui_entity.hard_remove_entity then
                    clickui_entity.hard_remove_entity(entity)
                end
            end
        end

        table.remove(state.json_spawned_maps, idx)
        return true
    end

    --- @return integer
    function M.json_delete_all_spawned_maps()
        local count = #state.json_spawned_maps

        for _, mapEntry in ipairs(state.json_spawned_maps) do
            if mapEntry.entities then
                for _, entity in ipairs(mapEntry.entities) do
                    if clickui_entity and clickui_entity.hard_remove_entity then
                        clickui_entity.hard_remove_entity(entity)
                    end
                end
            end
        end

        state.json_spawned_maps = {}
        return count
    end

    --- @return table
    function M.json_get_spawned_maps()
        return state.json_spawned_maps
    end

    -- -------------------------------------------------------------------------
    -- [Outfit Spawn Functions]
    -- -------------------------------------------------------------------------

    --- Spawn JSON outfit (PED with attachments).
    --- @param jsonData table
    --- @param opts table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_outfit_from_json_data(jsonData, opts)
        if not jsonData then
            return nil, nil
        end

        local format = detect_json_format(jsonData)
        local data = jsonData

        if format == "jstand" then
            data = convert_jstand_to_constructor(jsonData)
        elseif format == "craftlab" then
            data = convert_craftlab_to_constructor(jsonData)
            if not data then
                return nil, nil
            end
        elseif format == "unknown" then
            return nil, nil
        end

        if not data or data.type ~= "PED" then
            return nil, nil
        end

        local playerPed = N.PLAYER_PED_ID and N.PLAYER_PED_ID() or 0
        if not playerPed or playerPed == 0 then
            return nil, nil
        end

        opts = opts or {}

        if M.json_outfit_settings.delete_old_outfit and not opts.is_preview then
            M.json_delete_all_spawned_outfits()
        end

        -- Determine spawn mode from settings
        -- spawn_mode: 1 = Spawn Ped, 2 = Apply to Player, 3 = Change Player Model
        local spawn_mode = opts.spawn_mode or M.json_outfit_settings.spawn_mode or 2
        local attach_to_player = (spawn_mode == 2)  -- Apply to Player
        local change_player = (spawn_mode == 3)     -- Change Player Model

        local playerPos = N.GET_ENTITY_COORDS(playerPed, true)
        local playerHeading = N.GET_ENTITY_HEADING(playerPed)
        local spawnPos = { x = playerPos.x, y = playerPos.y, z = playerPos.z }

        local spawnedPed = nil
        local targetPed = playerPed
        local attachments = {}

        if not attach_to_player then
            local rootHash = data.hash or data.model
            local originalModelName = rootHash
            if not rootHash then
                return nil, nil
            end
            if type(rootHash) == "string" then
                rootHash = N.GET_HASH_KEY(rootHash)
            end
            if not clickui_entity.request_model_auto(rootHash) then
                debug_log("json_spawn_outfit: model request failed, original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash), "ERROR")
                return nil, nil
            end
            local spawn_err
            spawnedPed, spawn_err = clickui_entity.spawn_ped(rootHash, spawnPos, playerHeading, 26)
            if not spawnedPed or spawnedPed == 0 then
                debug_log("json_spawn_outfit FAILED: original=" .. tostring(originalModelName) .. ", hash=" .. tostring(rootHash) .. ", err=" .. tostring(spawn_err), "ERROR")
                notify_spawn_error(spawn_err)
                return nil, nil
            end
            targetPed = spawnedPed
            clickui_entity.apply_entity_options(targetPed, data.options)
        end

        if data.ped_attributes then
            apply_ped_attributes(targetPed, data.ped_attributes, attachments)
        end

        if data.children then
            for _, child in ipairs(data.children) do
                spawn_child_entity(child, targetPed, 1, attachments, { ignore_position = true, disable_collision = M.json_outfit_settings.disable_collision })
            end
        end

        if data.particle_attributes then
            start_particle_on_entity(targetPed, data.particle_attributes)
        end

        local old_player_ped = nil
        if spawnedPed and change_player and N.CHANGE_PLAYER_PED and N.PLAYER_ID then
            local playerId = N.PLAYER_ID()
            if playerId ~= nil then
                -- Save old player ped before changing (it will become a regular ped)
                old_player_ped = playerPed
                pcall(N.CHANGE_PLAYER_PED, playerId, spawnedPed, true, true)
            end
        end

        table_insert(state.json_spawned_outfits, {
            spawned_ped = spawnedPed,
            old_player_ped = old_player_ped,  -- The old player ped that became a regular ped
            attachments = attachments,
            file_path = opts.file_path,
            attached_to_player = attach_to_player
        })

        return targetPed, attachments
    end

    --- Spawn JSON outfit from file.
    --- @param filePath string
    --- @param opts table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.json_spawn_outfit_from_file(filePath, opts)
        local jsonData = load_json_file(filePath)
        if not jsonData then
            return nil, nil
        end
        opts = opts or {}
        opts.file_path = filePath
        return M.json_spawn_outfit_from_json_data(jsonData, opts)
    end

    --- Delete all spawned outfits.
    --- @return integer
    function M.json_delete_all_spawned_outfits()
        local count = #state.json_spawned_outfits
        if count == 0 then return 0 end

        local playerPed = N.PLAYER_PED_ID and N.PLAYER_PED_ID() or 0

        for _, outfit in ipairs(state.json_spawned_outfits) do
            -- Delete attachments first (use delete_object which handles detach)
            if outfit.attachments and clickui_entity and clickui_entity.delete_object then
                for _, entity in ipairs(outfit.attachments) do
                    if entity and entity ~= 0 then
                        clickui_entity.delete_object(entity)
                    end
                end
            end
            -- Delete old player ped (the ped that was player before CHANGE_PLAYER_PED)
            if outfit.old_player_ped and outfit.old_player_ped ~= 0 then
                if not playerPed or outfit.old_player_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.old_player_ped)
                    end
                end
            end
            -- Delete spawned ped (skip if it's now the player)
            if outfit.spawned_ped and outfit.spawned_ped ~= 0 then
                if not playerPed or outfit.spawned_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.spawned_ped)
                    end
                end
            end
        end

        state.json_spawned_outfits = {}
        return count
    end

    --- Get spawned outfit records.
    --- @return table
    function M.json_get_spawned_outfits()
        return state.json_spawned_outfits
    end

    --- Delete a single spawned outfit by index.
    --- @param index integer
    --- @return boolean success
    function M.json_delete_outfit(index)
        if not index or index < 1 or index > #state.json_spawned_outfits then
            return false
        end

        local playerPed = N.PLAYER_PED_ID and N.PLAYER_PED_ID() or 0
        local outfit = state.json_spawned_outfits[index]

        if outfit then
            -- Delete attachments first
            if outfit.attachments and clickui_entity and clickui_entity.delete_object then
                for _, entity in ipairs(outfit.attachments) do
                    if entity and entity ~= 0 then
                        clickui_entity.delete_object(entity)
                    end
                end
            end
            -- Delete old player ped
            if outfit.old_player_ped and outfit.old_player_ped ~= 0 then
                if not playerPed or outfit.old_player_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.old_player_ped)
                    end
                end
            end
            -- Delete spawned ped (skip if it's now the player)
            if outfit.spawned_ped and outfit.spawned_ped ~= 0 then
                if not playerPed or outfit.spawned_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.spawned_ped)
                    end
                end
            end
        end

        table.remove(state.json_spawned_outfits, index)
        return true
    end

-- -------------------------------------------------------------------------
-- [INI Spawner Functions]
-- -------------------------------------------------------------------------

    -- -------------------------------------------------------------------------
    -- [INI Parsing Utilities]
    -- -------------------------------------------------------------------------

    local line_cache = setmetatable({}, {__mode = "kv"})

    --- Parse INI file content
    --- @param content string
    --- @param only_one_main boolean
    --- @return table
    local function parse_ini(content, only_one_main)
        if not content or content == "" then return {} end

        local content_len = #content
        local cache_key = content_len .. ":" .. string_sub(content, 1, 64) .. ":" .. string_sub(content, -64)
        if state.ini_parse_cache[cache_key] then
            return state.ini_parse_cache[cache_key]
        end

        if content:sub(1, 3) == "\239\187\191" then
            content = content:sub(4)
        end

        -- Use array structure
        local info = {}
        local current_table = nil
        local current_name = "\xFF"
        local is_parent_entity_found = false
        local line_memo = {}

        if only_one_main then
            current_table = { is_parent_vehicle = true }
            current_name = "%["
            info[#info + 1] = current_table
        end

        for line in string_gmatch(content .. "\n", "([^\r\n]+)") do
            if line:match("[\128-\255]") and not line:match("[%[=]") then
                goto continue
            end

            if not line_memo[line] then
                line_memo[line] = {
                    processed = true,
                    new_parent_find = nil,
                    equal_find = nil,
                    nested_parent_find = nil
                }

                local comment_start = line:find("[#;]")
                if comment_start then
                    if comment_start == 1 then
                        line_memo[line].skip = true
                    else
                        line_memo[line].line = trim(line:sub(1, comment_start - 1))
                    end
                else
                    line_memo[line].line = trim(line)
                end

                if not line_memo[line].skip and line_memo[line].line then
                    local l = line_memo[line].line
                    line_memo[line].new_parent_find = l:match("^%[.+%]$") ~= nil
                    line_memo[line].equal_find = l:find("=", 1, true) ~= nil
                end
            end

            local memo = line_memo[line]
            if memo.skip then goto continue end

            line = memo.line
            if not line or line == "" then goto continue end

            if current_name ~= "\xFF" then
                local nested_match = line:match("^%[" .. escape_pattern(current_name:sub(3)) .. "(.+)%]$")
                if nested_match then
                    local subsection_name = nested_match
                    if not info[#info][subsection_name] then
                        info[#info][subsection_name] = {}
                    end
                    current_table = info[#info][subsection_name]
                    goto continue
                end
            end

            if not only_one_main and memo.new_parent_find then
                current_table = {}
                info[#info + 1] = current_table

                local section_name = line:match("^%[(.+)%]$")
                current_name = "%[" .. escape_pattern(section_name)

                info[#info]._section_name = section_name

                local is_attached_section = section_name:match("^Attached") ~= nil
                local is_vehicle_section = (section_name == "Vehicle")
                local is_numeric_section = section_name:match("^%d+$") ~= nil

                if is_vehicle_section then
                    if not is_parent_entity_found then
                        info[#info].is_parent_vehicle = true
                        is_parent_entity_found = true
                    end
                elseif is_attached_section then
                    info[#info].IsAttached = true
                elseif is_numeric_section then
                    if not is_parent_entity_found then
                        info[#info].is_parent_vehicle = true
                        is_parent_entity_found = true
                    else
                        info[#info].IsAttached = true
                    end
                end

                goto continue
            end

            if memo.equal_find and current_table then
                if line:sub(-1) == "=" then
                    line = line:sub(1, -2)
                end

                local key, value = line:match("^(.-)%s*=%s*(.*)$")
                if key and key ~= "" then
                    key = trim(key)
                    value = value or ""

                    local parsed_value
                    local value_lower = value:lower()

                    if value_lower == "true" then
                        parsed_value = true
                    elseif value_lower == "false" then
                        parsed_value = false
                    else
                        local num_str = value:gsub(",", "."):gsub("tb$", "")
                        parsed_value = tonumber(num_str)
                        if parsed_value == nil then
                            parsed_value = value
                        end
                    end

                    current_table[key] = parsed_value

                    if parsed_value == false and (key == "IsAttached" or key == "isAttached") then
                        if not is_parent_entity_found then
                            info[#info].is_parent_vehicle = true
                            is_parent_entity_found = true
                        end
                    end
                end
            else
                local coord_key, coord_val = line:match("^([xyz])([%d.-]+)$")
                if coord_key and coord_val and current_table then
                    if current_table[coord_key] == nil then
                        current_table[coord_key] = tonumber(coord_val)
                    end
                end
            end

            ::continue::
        end

        state.ini_parse_cache[cache_key] = info
        return info
    end

    --- @param content string
    --- @return string|nil
    local function get_ini_type(content)
        if not content then return nil end

        if content:find("^%[VEHICLE%]") or
           (content:find("License Plate Text Index", 1, true) and content:find("Tire Smoke Green", 1, true)) then
            return "type_1"
        end

        if content:find("T%d+ ?=") and content:find("M%d+ ?=") then
            if content:find("[AllObjects]", 1, true) and content:find("ScorchedRender = ", 1, true) then
                return "type_2a"
            else
                return "type_2b"
            end
        end

        if content:find("[Vehicle]", 1, true) and content:find("model=", 1, true) and content:find("%d%d=[-%d]+") then
            return "type_3"
        end

        if (content:find("NeonEnabled", 1, true) or content:find("Radio=", 1, true)) and
           (content:find("TOGGLE_", 1, true) or content:find("Froozen=", 1, true)) and
           content:find("[Vehicle]", 1, true) then
            return "type_4"
        end

        if content:find("[0]", 1, true) and not content:find("%[%a+%d*%]") then
            return "type_5"
        end

        if content:find("^%[Vehicle%][\n\r]+Model=[%x-]+[\n\r]+%[0%]") then
            return "type_6"
        end

        return nil
    end

    -- -------------------------------------------------------------------------
    -- [Ped Modifications] - Ped attributes/outfit application
    -- -------------------------------------------------------------------------

    --- @param pedHandle number
    --- @param info table
    --- @param entities table|nil
    local function apply_ped_mods(pedHandle, info, entities)
        if not pedHandle or pedHandle == 0 then return end
        if not info then return end

        local pp = info.PedProperties or info.Ped or info
        if pp.IsStill == true and N.SET_PED_CONFIG_FLAG then
            pcall(N.SET_PED_CONFIG_FLAG, pedHandle, 292, true)  -- DisablePedConstraints
        end

        -- CanRagdoll
        if pp.CanRagdoll ~= nil and N.SET_PED_CAN_RAGDOLL then
            pcall(N.SET_PED_CAN_RAGDOLL, pedHandle, pp.CanRagdoll == true)
        end

        if pp.HasShortHeight ~= nil and N.SET_PED_CONFIG_FLAG then
            pcall(N.SET_PED_CONFIG_FLAG, pedHandle, 223, pp.HasShortHeight == true)
        end

        if pp.MaxHealth ~= nil then
            local maxHealth = safe_tonumber(pp.MaxHealth, 200)
            clickui_entity.set_ped_max_health(pedHandle, maxHealth)
            clickui_entity.set_ped_health(pedHandle, maxHealth)
        end

        if pp.Armor ~= nil then
            local armor = safe_tonumber(pp.Armor, 0)
            clickui_entity.set_ped_armour(pedHandle, armor)
        end

        -- CurrentWeapon
        if pp.CurrentWeapon and N.GIVE_WEAPON_TO_PED then
            local weapon = safe_tonumber(pp.CurrentWeapon, nil)
            if weapon and weapon ~= 0 then
                pcall(N.GIVE_WEAPON_TO_PED, pedHandle, weapon, 9999, false, true)
            end
        end

        local pedProps = pp.PedProps
        if pedProps then
            local propsConverted = {}
            for i = 0, 9 do
                local prop = pedProps[i] or pedProps["_" .. i] or pedProps[tostring(i)]
                if prop then
                    local propId, textureId
                    if type(prop) == "table" then
                        propId = prop.prop_id or prop[1] or -1
                        textureId = prop.texture_id or prop[2] or 0
                    else
                        local parts = {}
                        for p in tostring(prop):gmatch("([^,]+)") do
                            table_insert(parts, safe_tonumber(p, 0))
                        end
                        propId = parts[1] or -1
                        textureId = parts[2] or 0
                    end
                    if propId and propId >= 0 then
                        propsConverted[i] = {propId, textureId}
                    end
                end
            end

            if next(propsConverted) then
                clickui_entity.apply_ped_props(pedHandle, propsConverted)
            end
        end

        local pedComps = pp.PedComps
        if pedComps then
            local compsConverted = {}
            for i = 0, 11 do
                local comp = pedComps[i] or pedComps["_" .. i] or pedComps[tostring(i)]
                if comp then
                    local compId, textureId
                    if type(comp) == "table" then
                        compId = comp.comp_id or comp[1] or 0
                        textureId = comp.texture_id or comp[2] or 0
                    else
                        local parts = {}
                        for p in tostring(comp):gmatch("([^,]+)") do
                            table_insert(parts, safe_tonumber(p, 0))
                        end
                        compId = parts[1] or 0
                        textureId = parts[2] or 0
                    end
                    compsConverted[i] = {compId, textureId, 0}  -- drawable, texture, palette
                end
            end

            if next(compsConverted) then
                clickui_entity.apply_ped_components(pedHandle, compsConverted)
            end
        end

        -- HairColor / HairHighlightColor
        if pp.HairColor ~= nil and N.SET_PED_HAIR_COLOR then
            local hairColor = safe_tonumber(pp.HairColor, 0)
            local highlightColor = safe_tonumber(pp.HairHighlightColor, 0)
            pcall(N.SET_PED_HAIR_COLOR, pedHandle, hairColor, highlightColor)
        end

        if pp.EyeColor ~= nil then
            local eyeColor = safe_tonumber(pp.EyeColor, 0)
            clickui_entity.set_ped_eye_color(pedHandle, eyeColor)
        end

        local bd = pp.BlendData
        if bd and N.SET_PED_HEAD_BLEND_DATA then
            if bd.mix_third or bd.mixThird or bd.MixThird then
                pcall(N.SET_PED_HEAD_BLEND_DATA, pedHandle,
                    safe_tonumber(bd.shape_first or bd.shapeFirst or bd.ShapeFirst, 0),
                    safe_tonumber(bd.shape_second or bd.shapeSecond or bd.ShapeSecond, 0),
                    safe_tonumber(bd.shape_third or bd.shapeThird or bd.ShapeThird, 0),
                    safe_tonumber(bd.skin_first or bd.skinFirst or bd.SkinFirst, 0),
                    safe_tonumber(bd.skin_second or bd.skinSecond or bd.SkinSecond, 0),
                    safe_tonumber(bd.skin_third or bd.skinThird or bd.SkinThird, 0),
                    safe_tonumber(bd.mix_shape or bd.mixShape or bd.MixShape, 0.0),
                    safe_tonumber(bd.mix_skin or bd.mixSkin or bd.MixSkin, 0.0),
                    safe_tonumber(bd.mix_third or bd.mixThird or bd.MixThird, 0.0),
                    false
                )
            end
        end

        local facialFeatures = pp.FacialFeatures
        if facialFeatures and N.SET_PED_MICRO_MORPH then
            for i = 0, 19 do
                local feature = facialFeatures[i] or facialFeatures["_" .. i] or facialFeatures[tostring(i)]
                if feature ~= nil then
                    local val = safe_tonumber(feature, 0.0)
                    pcall(N.SET_PED_MICRO_MORPH, pedHandle, i, val)
                end
            end
        end

        -- RelationshipGroup
        if pp.RelationshipGroupAltered and pp.RelationshipGroup and N.SET_PED_RELATIONSHIP_GROUP_HASH then
            local relGroup = safe_tonumber(pp.RelationshipGroup, nil)
            if relGroup then
                pcall(N.SET_PED_RELATIONSHIP_GROUP_HASH, pedHandle, relGroup)
            end
        end

        if pp.IgnoreEvents or pp.AnimActive == true then
            clickui_entity.block_ped_events(pedHandle, true)
        end

        if pp.PedVehicleSeat and pp.PedVehicleSeat ~= -2 and entities then
            local attachTo = info.AttachNumeration or info.Attachment and info.Attachment.AttachedTo
            if attachTo then
                local vehicleHandle = entities[attachTo]
                if vehicleHandle and vehicleHandle ~= 0 and N.SET_PED_INTO_VEHICLE then
                    pcall(N.SET_PED_INTO_VEHICLE, pedHandle, vehicleHandle, pp.PedVehicleSeat)
                end
            end
        end

        if pp.ScenarioActive == true and pp.ScenarioName then
            clickui_entity.start_scenario(pedHandle, pp.ScenarioName)
        end

        if pp.AnimActive == true and pp.AnimDict and pp.AnimName then
            clickui_entity.play_anim(pedHandle, pp.AnimDict, pp.AnimName, {
                blend_in = 8.0,
                blend_out = 1.0,
                duration = -1,
                flags = 1
            })
        end

        if pp.MovementGroupName then
            clickui_entity.set_movement_clipset(pedHandle, pp.MovementGroupName, 1.0)
        end

        if pp.CombatAbility ~= nil and N.SET_PED_COMBAT_ATTRIBUTES then
            local combatAbility = safe_tonumber(pp.CombatAbility, 0)
            pcall(N.SET_PED_COMBAT_ATTRIBUTES, pedHandle, 46, combatAbility > 0)  -- CanFightArmedPedsWhenNotArmed
            pcall(N.SET_PED_COMBAT_ATTRIBUTES, pedHandle, 5, combatAbility > 1)   -- AlwaysFight
        end

        if pp.CombatRange ~= nil and N.SET_PED_COMBAT_RANGE then
            local combatRange = safe_tonumber(pp.CombatRange, 0)
            pcall(N.SET_PED_COMBAT_RANGE, pedHandle, combatRange)
        end

        if pp.CombatMovement ~= nil and N.SET_PED_COMBAT_MOVEMENT then
            local combatMovement = safe_tonumber(pp.CombatMovement, 0)
            pcall(N.SET_PED_COMBAT_MOVEMENT, pedHandle, combatMovement)
        end
    end

    -- -------------------------------------------------------------------------
    -- [Spawn Helper Functions]
    -- -------------------------------------------------------------------------

    local function get_model_hash(info)
        return info.Model or info.model or info.Hash or info.hash or info.ModelHash or info.modelhash
    end

    local function is_parent_vehicle(info)
        if info.is_parent_vehicle then return true end
        if info.IsAttached == false or info.IsAttached == nil then
            if info.SelfNumeration ~= nil and info.AttachNumeration == nil then
                return true
            end
            if info.SelfNumeration == nil and info.AttachNumeration == nil then
                return true
            end
        end
        return false
    end

    local function get_entity_type_flags(entity)
        local is_vehicle = false
        local is_ped = false
        if N.IS_ENTITY_A_VEHICLE then
            local ok, result = pcall(N.IS_ENTITY_A_VEHICLE, entity)
            is_vehicle = ok and result
        end
        if N.IS_ENTITY_A_PED then
            local ok, result = pcall(N.IS_ENTITY_A_PED, entity)
            is_ped = ok and result
        end
        return is_vehicle, is_ped
    end

    local function apply_entity_mods_by_type(entity, info, entities, is_vehicle, is_ped, ini_type)
        if is_vehicle and ini_type and VehicleCustomizer and VehicleCustomizer.apply_ini_mods then
            VehicleCustomizer.apply_ini_mods(entity, info, ini_type)
        elseif is_ped then
            apply_ped_mods(entity, info, entities)
        end
    end

    local function apply_entity_mods(entity, info, entities, ini_type)
        local is_vehicle, is_ped = get_entity_type_flags(entity)
        apply_entity_mods_by_type(entity, info, entities, is_vehicle, is_ped, ini_type)
        return is_vehicle, is_ped
    end

    -- -------------------------------------------------------------------------
    -- [Entity Spawning]
    -- -------------------------------------------------------------------------

    local function spawn_single_entity(hash, coords, heading)
        if not hash then return 0, nil end
        if type(hash) == "number" and hash == 0 then
            return 0, nil
        end
        local originalModel = hash
        debug_log("spawn_single_entity: original=" .. tostring(originalModel) .. ", hash=" .. tostring(hash), "DEBUG")
        local entity, spawn_err = clickui_entity.spawn_entity(hash, coords, heading or 0.0)
        if (not entity or entity == 0) and spawn_err then
            debug_log("spawn_single_entity FAILED: original=" .. tostring(originalModel) .. ", hash=" .. tostring(hash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
        end

        return entity or 0, spawn_err
    end

    --- @return boolean
    --- @return boolean|nil
    local function attach_entity(entity, info, parent_entity)
        if not entity or entity == 0 then
            return false, true
        end
        if not parent_entity or parent_entity == 0 then
            return false, true
        end
        if not N.ATTACH_ENTITY_TO_ENTITY then
            return false, false
        end
        if entity == parent_entity then
            return false, true
        end

        local att_info = info.Attachment or info.Placement

        local offx = safe_tonumber(info.X or info.x or info.xt or info.OffsetX or info["x offset"] or info.offset_x or (att_info and att_info.X), 0)
        local offy = safe_tonumber(info.Y or info.y or info.yt or info.OffsetY or info["y offset"] or info.offset_y or (att_info and att_info.Y), 0)
        local offz = safe_tonumber(info.Z or info.z or info.zt or info.OffsetZ or info["z offset"] or info.offset_z or (att_info and att_info.Z), 0)
        local pitch = safe_tonumber(info.Pitch or info.pitch or info.RotX or info.Rotx or info.rot_x or (att_info and att_info.Pitch), 0)
        local roll = safe_tonumber(info.Roll or info.roll or info.RotY or info.Roty or info.rot_y or (att_info and att_info.Roll), 0)
        local yaw = safe_tonumber(info.Yaw or info.yaw or info.RotZ or info.Rotz or info.rot_z or (att_info and att_info.Yaw), 0)

        -- Bone index (default 0 when not specified)
        local bone = safe_tonumber((att_info and att_info.BoneIndex) or info.Bone or info.bone, 0)

        -- Type validation
        if type(offx) ~= "number" or type(offy) ~= "number" or type(offz) ~= "number" or
           type(pitch) ~= "number" or type(roll) ~= "number" or type(yaw) ~= "number" then
            return false, true
        end

        -- Collision settings (enabled by default)
        local finalCollisionProof = false
        local collision_val = info.IsCollisionProof or info.collision or info.Collision
        if collision_val ~= nil then
            local val = tostring(collision_val):lower()
            finalCollisionProof = (val == "true" or val == "1")
        end
        local collision = not finalCollisionProof
        local vec3 = get_vec3()
        local ok = false
        if vec3 then
            local offset = vec3(offx, offy, offz)
            local rotation = vec3(pitch, roll, yaw)

            -- Check if the entity is a ped
            local is_ped = false
            if N.IS_ENTITY_A_PED then
                local pok, presult = pcall(N.IS_ENTITY_A_PED, entity)
                is_ped = pok and presult
            end
            local attach_ok, attach_err = pcall(N.ATTACH_ENTITY_TO_ENTITY,
                entity,
                parent_entity,
                bone,
                offset,
                rotation,
                false,
                false,
                collision,
                is_ped,
                2,
                true,
                false
            )
            ok = attach_ok
        else
            return false, true
        end

        if ok then
            if N.PROCESS_ENTITY_ATTACHMENTS then
                pcall(N.PROCESS_ENTITY_ATTACHMENTS, parent_entity)
            end

            -- Verify the attachment succeeded
            if N.IS_ENTITY_ATTACHED then
                local verify_ok, is_attached = pcall(N.IS_ENTITY_ATTACHED, entity)
                if verify_ok and not is_attached then
                    ok = false
                end
            end
        end
        return ok, not ok
    end

    -- -------------------------------------------------------------------------
    -- [Main Spawn Functions]
    -- -------------------------------------------------------------------------

    local function normalize_ini_entry(info)
        if type(info) ~= "table" then return info end
        local function first(...)
            local n = select("#", ...)
            for i = 1, n do
                local v = select(i, ...)
                if v ~= nil then return v end
            end
            return nil
        end

        local att = info.Attachment or info.Placement or {}
        info.offset_x = first(info.offset_x, info.OffsetX, info.X, info.x, info.xt, info["x offset"], att.X)
        info.offset_y = first(info.offset_y, info.OffsetY, info.Y, info.y, info.yt, info["y offset"], att.Y)
        info.offset_z = first(info.offset_z, info.OffsetZ, info.Z, info.z, info.zt, info["z offset"], att.Z)
        info.rot_x    = first(info.rot_x, info.Pitch, info.pitch, info.RotX, info.Rotx, att.Pitch)
        info.rot_y    = first(info.rot_y, info.Roll, info.roll, info.RotY, info.Roty, att.Roll)
        info.rot_z    = first(info.rot_z, info.Yaw, info.yaw, info.RotZ, info.Rotz, att.Yaw)
        info.armor    = first(info.armor, info.Armor, info.Armour, info.armour)
        return info
    end

    local function spawn_type1_ini(parsed, spawnCoords)
        local info = parsed[1]
        if not info then
            return 0, {}
        end

        local vehicle_data = info.VEHICLE or info.Vehicle or info["Vehicle"] or info
        normalize_ini_entry(vehicle_data)
        local hash = vehicle_data.Model or vehicle_data.model or vehicle_data.hash
        if not hash then
            return 0, {}
        end

        local vehicle_handle = spawn_single_entity(hash, spawnCoords, 0.0)
        if not vehicle_handle or vehicle_handle == 0 then
            return 0, {}
        end

    if VehicleCustomizer and VehicleCustomizer.apply_ini_mods then
        VehicleCustomizer.apply_ini_mods(vehicle_handle, info, "type1", parsed)
    end

    return vehicle_handle, {vehicle_handle}
end

    local function is_metadata_section(info)
        if info.Count ~= nil and not get_model_hash(info) then
            return true
        end
        return false
    end

    local function spawn_type2_ini(parsed, spawnCoords)
        local entities = {}
        local parent_entity = nil
        local attached_list = {}
        local spawn_count = 0
        local fail_count = 0
        local parent_infos = {}
        local attach_infos = {}

        for idx, info in pairs(parsed) do
            if type(info) == "table" then
                if is_metadata_section(info) then
                    goto continue
                end

                normalize_ini_entry(info)
                local hash = get_model_hash(info)
                if hash then
                    if info.IsAttached == true then
                        table_insert(attach_infos, { idx = idx, info = info, hash = hash })
                    else
                        table_insert(parent_infos, { idx = idx, info = info, hash = hash })
                    end
                end
            end
            ::continue::
        end
        for _, item in ipairs(parent_infos) do
            local info = item.info
            local hash = item.hash
            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                spawn_count = spawn_count + 1

                local is_vehicle, is_ped = get_entity_type_flags(entity)
                apply_entity_mods_by_type(entity, info, entities, is_vehicle, is_ped, "type2")

                local self_num = info.SelfNumeration
                if self_num then
                    entities[self_num] = entity
                end
                table_insert(entities, entity)

                local is_parent = is_parent_vehicle(info)
                if is_parent then
                    parent_entity = entity
                    entities.parent_entity = entity
                    -- Freeze the parent vehicle as well
                    if N.FREEZE_ENTITY_POSITION then
                        pcall(N.FREEZE_ENTITY_POSITION, entity, true)
                    end
                end
            else
                fail_count = fail_count + 1
            end
        end

        for _, item in ipairs(attach_infos) do
            local info = item.info
            local hash = item.hash
            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                spawn_count = spawn_count + 1

                local is_vehicle, is_ped = get_entity_type_flags(entity)
                apply_entity_mods_by_type(entity, info, entities, is_vehicle, is_ped, "type2")

                local self_num = info.SelfNumeration
                if self_num then
                    entities[self_num] = entity
                end
                table_insert(entities, entity)

                apply_ini_entity_options(entity, info)

                table_insert(attached_list, { entity = entity, info = info })
            else
                fail_count = fail_count + 1
            end
        end
        local attach_success = 0
        local attach_fail = 0
        for i, item in ipairs(attached_list) do
            local attach_to = item.info.AttachNumeration
            local target = entities[attach_to] or parent_entity or entities[1]
            local result, should_delete = attach_entity(item.entity, item.info, target)
            if result then
                attach_success = attach_success + 1
            else
                attach_fail = attach_fail + 1
                if should_delete then
                    safe_remove_entity(item.entity)
                end
            end
        end
        -- Unfreeze the parent vehicle after attaching
        if parent_entity and N.FREEZE_ENTITY_POSITION then
            pcall(N.FREEZE_ENTITY_POSITION, parent_entity, false)
        end
        return parent_entity or entities[1] or 0, entities
    end

    local function spawn_type3_ini(parsed, spawnCoords)
        local entities = {}
        local parent_entity = nil
        local attached_list = {}
        local spawn_count = 0
        local fail_count = 0
        local parent_infos = {}
        local attach_infos = {}

        for idx, info in pairs(parsed) do
            if type(info) == "table" then
                if is_metadata_section(info) then
                    goto continue
                end

                local hash = info.Model or info.model
                if hash then
                    if info.IsAttached == true then
                        table_insert(attach_infos, { idx = idx, info = info, hash = hash })
                    else
                        table_insert(parent_infos, { idx = idx, info = info, hash = hash })
                    end
                end
            end
            ::continue::
        end
        for _, item in ipairs(parent_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                spawn_count = spawn_count + 1

                apply_entity_mods(entity, info, entities, "type3")

                local is_parent = is_parent_vehicle(info)
                if is_parent then
                    parent_entity = entity
                    entities.parent_entity = entity
                    if N.FREEZE_ENTITY_POSITION then
                        pcall(N.FREEZE_ENTITY_POSITION, entity, true)
                    end
                end

                table_insert(entities, entity)
            else
                fail_count = fail_count + 1
            end
        end

        for _, item in ipairs(attach_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                spawn_count = spawn_count + 1

                apply_entity_mods(entity, info, entities, "type3")

                apply_ini_entity_options(entity, info)

                table_insert(attached_list, { entity = entity, info = info })
                table_insert(entities, entity)
            else
                fail_count = fail_count + 1
            end
        end
        local attach_success = 0
        local attach_fail = 0
        for _, item in ipairs(attached_list) do
            local target = parent_entity or entities[1]
            local result, should_delete = attach_entity(item.entity, item.info, target)
            if result then
                attach_success = attach_success + 1
            else
                attach_fail = attach_fail + 1
                if should_delete then
                    safe_remove_entity(item.entity)
                end
            end
        end
        if parent_entity and N.FREEZE_ENTITY_POSITION then
            pcall(N.FREEZE_ENTITY_POSITION, parent_entity, false)
        end

        return parent_entity or entities[1] or 0, entities
    end

    local function spawn_type4_ini(parsed, spawnCoords)
        local entities = {}
        local parent_entity = nil
        local attached_list = {}

        local parent_infos = {}
        local attach_infos = {}

        for idx, info in pairs(parsed) do
            if type(info) == "table" then
                if is_metadata_section(info) then
                    goto continue
                end

                local hash = info.Model or info.model
                if hash then
                    if info.IsAttached == true then
                        table_insert(attach_infos, { idx = idx, info = info, hash = hash })
                    else
                        table_insert(parent_infos, { idx = idx, info = info, hash = hash })
                    end
                end
            end
            ::continue::
        end

        for _, item in ipairs(parent_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                apply_entity_mods(entity, info, entities, "type4")

                if is_parent_vehicle(info) then
                    parent_entity = entity
                    entities.parent_entity = entity
                    if N.FREEZE_ENTITY_POSITION then
                        pcall(N.FREEZE_ENTITY_POSITION, entity, true)
                    end
                end

                table_insert(entities, entity)
            end
        end

        for _, item in ipairs(attach_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                apply_entity_mods(entity, info, entities, "type4")

                apply_ini_entity_options(entity, info)

                table_insert(attached_list, { entity = entity, info = info })
                table_insert(entities, entity)
            end
        end

        for _, item in ipairs(attached_list) do
            local result, should_delete = attach_entity(item.entity, item.info, parent_entity or entities[1])
            if not result and should_delete then
                safe_remove_entity(item.entity)
            end
        end

        if parent_entity and N.FREEZE_ENTITY_POSITION then
            pcall(N.FREEZE_ENTITY_POSITION, parent_entity, false)
        end

        return parent_entity or entities[1] or 0, entities
    end

    local function spawn_type5_ini(parsed, spawnCoords)
        local entities = {}
        local parent_entity = nil
        local parent_info = nil
        local attached_list = {}

        local parent_infos = {}
        local attach_infos = {}

        for idx, info in pairs(parsed) do
            if type(info) == "table" then
                if is_metadata_section(info) then
                    goto continue
                end

                local hash = info.Model or info.model
                if hash then
                    if info.IsAttached == true then
                        table_insert(attach_infos, { idx = idx, info = info, hash = hash })
                    else
                        table_insert(parent_infos, { idx = idx, info = info, hash = hash })
                    end
                end
            end
            ::continue::
        end

        for _, item in ipairs(parent_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                local is_vehicle, is_ped = get_entity_type_flags(entity)

                if is_vehicle then
                elseif is_ped then
                    apply_ped_mods(entity, info, entities)
                end

                if is_parent_vehicle(info) then
                    parent_entity = entity
                    parent_info = info
                    entities.parent_entity = entity
                    entities.parent_entity_info = info
                    if N.FREEZE_ENTITY_POSITION then
                        pcall(N.FREEZE_ENTITY_POSITION, entity, true)
                    end
                end

                table_insert(entities, entity)
            end
        end

        for _, item in ipairs(attach_infos) do
            local info = item.info
            local hash = item.hash

            local entity = spawn_single_entity(hash, spawnCoords, 0.0)
            if entity and entity ~= 0 then
                local offset_x = (info.X or 0) - (parent_info and parent_info.X or 0)
                local offset_y = (info.Y or 0) - (parent_info and parent_info.Y or 0)
                local offset_z = (info.Z or 0) - (parent_info and parent_info.Z or 0)

                local _, is_ped = get_entity_type_flags(entity)

                if is_ped then
                    apply_ped_mods(entity, info, entities)
                end

                apply_ini_entity_options(entity, info)

                table_insert(attached_list, {
                    entity = entity,
                    info = info,
                    computed_offset = { X = offset_x, Y = offset_y, Z = offset_z }
                })
                table_insert(entities, entity)
            end
        end

        for _, item in ipairs(attached_list) do
            local attach_info = {}
            for k, v in pairs(item.info) do
                attach_info[k] = v
            end
            if item.computed_offset then
                attach_info.X = item.computed_offset.X
                attach_info.Y = item.computed_offset.Y
                attach_info.Z = item.computed_offset.Z
            end
            local result, should_delete = attach_entity(item.entity, attach_info, parent_entity or entities[1])
            if not result and should_delete then
                safe_remove_entity(item.entity)
            end
        end

        if parent_entity and N.FREEZE_ENTITY_POSITION then
            pcall(N.FREEZE_ENTITY_POSITION, parent_entity, false)
        end

        return parent_entity or entities[1] or 0, entities
    end

    -- -------------------------------------------------------------------------
    -- [Public API]
    -- -------------------------------------------------------------------------

    --- @param content string
    --- @param spawnCoords table|nil
    --- @return number
    --- @return table
    function M.ini_spawn_from_string(content, spawnCoords)
        if not content or content == "" then
            return 0, {}
        end

        local ini_type = get_ini_type(content)
        if not ini_type then
            return 0, {}
        end
        local only_one_main = (ini_type == "type_1" or ini_type == "type_2b")
        local parsed = parse_ini(content, only_one_main)

        if not spawnCoords then
            if N.GET_ENTITY_COORDS and N.PLAYER_PED_ID then
                local ok, ped = pcall(N.PLAYER_PED_ID)
                if ok and ped and ped ~= 0 then
                    local ok2, coords = pcall(N.GET_ENTITY_COORDS, ped, true)
                    if ok2 and coords then
                        spawnCoords = { x = coords.x + 5.0, y = coords.y + 5.0, z = coords.z }
                    end
                end
            end
            if not spawnCoords then
                spawnCoords = { x = 0.0, y = 0.0, z = 0.0 }
            end
        end

        local parent_entity, entities
        if ini_type == "type_1" then
            parent_entity, entities = spawn_type1_ini(parsed, spawnCoords)
        elseif ini_type == "type_2a" or ini_type == "type_2b" then
            parent_entity, entities = spawn_type2_ini(parsed, spawnCoords)
        elseif ini_type == "type_3" or ini_type == "type_6" then
            parent_entity, entities = spawn_type3_ini(parsed, spawnCoords)
        elseif ini_type == "type_4" then
            parent_entity, entities = spawn_type4_ini(parsed, spawnCoords)
        elseif ini_type == "type_5" then
            parent_entity, entities = spawn_type5_ini(parsed, spawnCoords)
        else
            return 0, {}
        end

        if not parent_entity or parent_entity == 0 then
            return 0, {}
        end

        set_entity_to_player_heading(parent_entity)

        if M.ini_settings.spawn_plane_in_air and N.GET_ENTITY_MODEL then
            local ok, model = pcall(N.GET_ENTITY_MODEL, parent_entity)
            if ok and model then
                local isPlane = N.IS_THIS_MODEL_A_PLANE and N.IS_THIS_MODEL_A_PLANE(model)
                local isHeli = N.IS_THIS_MODEL_A_HELI and N.IS_THIS_MODEL_A_HELI(model)
                if (isPlane or isHeli) and N.GET_ENTITY_COORDS and N.SET_ENTITY_COORDS then
                    local ok2, coords = pcall(N.GET_ENTITY_COORDS, parent_entity, true)
                    if ok2 and coords then
                        pcall(N.SET_ENTITY_COORDS, parent_entity, coords.x, coords.y, coords.z + 50.0, false, false, false, false)
                    end
                end
            end
        end

        -- Apply god mode using encapsulated function
        if M.ini_settings.vehicle_god_mode and clickui_entity then
            local god_opts = { is_invincible = true }
            clickui_entity.apply_entity_options(parent_entity, god_opts)
            for _, e in ipairs(entities or {}) do
                clickui_entity.apply_entity_options(e, god_opts)
            end
        end

        if M.ini_settings.vehicle_engine_on and VehicleCustomizer then
            VehicleCustomizer.set_engine_on(parent_entity, true)
        end

        if M.ini_settings.radio_off and VehicleCustomizer then
            VehicleCustomizer.set_radio_enabled(parent_entity, false)
        end

        if M.ini_settings.random_color and VehicleCustomizer then
            local c1, c2 = math_random(0, 159), math_random(0, 159)
            VehicleCustomizer.set_vehicle_color(parent_entity, c1, c2)
        end

        if M.ini_settings.random_livery and VehicleCustomizer then
            local count = VehicleCustomizer.get_livery_count(parent_entity)
            if count > 0 then
                VehicleCustomizer.set_livery(parent_entity, math_random(0, count - 1))
            end
        end

        if M.ini_settings.upgraded_vehicle and VehicleCustomizer and VehicleCustomizer.apply_max_performance then
            VehicleCustomizer.apply_max_performance(parent_entity)
        end

        table_insert(state.ini_spawned_entities, {
            vehicle = parent_entity,
            attachments = entities or {}
        })

        if M.ini_settings.in_vehicle then
            if util and util.yield then util.yield(200) end
            if N.PLAYER_PED_ID and N.SET_PED_INTO_VEHICLE then
                local ok, ped = pcall(N.PLAYER_PED_ID)
                if ok and ped and ped ~= 0 then
                    pcall(N.SET_PED_INTO_VEHICLE, ped, parent_entity, -1)
                end
            end
        end
        return parent_entity, entities or {}
    end

    --- @param filePath string
    --- @param spawnCoords table|nil
    --- @return number
    --- @return table
    function M.ini_spawn_from_file(filePath, spawnCoords)
        local content = read_file_content(filePath)
        if not content then
            return 0, {}
        end
        return M.ini_spawn_from_string(content, spawnCoords)
    end

    function M.ini_delete_all_spawned()
        local remove_fn = clickui_entity and clickui_entity.hard_remove_entity
        if not remove_fn then return end
        for _, entry in ipairs(state.ini_spawned_entities) do
            if entry.attachments then
                for _, h in ipairs(entry.attachments) do
                    if h and h ~= 0 then remove_fn(h) end
                end
            end
            if entry.vehicle and entry.vehicle ~= 0 then
                remove_fn(entry.vehicle)
            end
        end
        state.ini_spawned_entities = {}
    end

    --- @return table
    function M.ini_get_spawned_entities()
        return state.ini_spawned_entities
    end

    function M.ini_clear_cache()
        state.ini_parse_cache = {}
        for k in pairs(line_cache) do
            line_cache[k] = nil
        end
    end

    --- @param content string
    --- @return string|nil
    function M.ini_get_ini_type(content)
        return get_ini_type(content)
    end

-- -------------------------------------------------------------------------
-- [Menyoo Spawner Functions]
-- -------------------------------------------------------------------------

    -- -------------------------------------------------------------------------
    -- [Menyoo XML Utility Functions]
    -- -------------------------------------------------------------------------

    --- @param inputstr string
    --- @param sep string
    --- @return table
    local function split_str(inputstr, sep)
        if not inputstr then return {} end
        sep = sep or ","
        local t = {}
        for str in string_gmatch(inputstr, "([^" .. sep .. "]+)") do
            local trimmed = string_match(str, "^%s*(.-)%s*$")
            if trimmed and trimmed ~= "" then
                t[#t + 1] = trimmed
            end
        end
        return t
    end

    --- @param xml string
    --- @param tag string
    --- @return string|nil
    local function get_xml_element_content(xml, tag)
        if not xml then return nil end
        local match = string_match(xml, "<" .. tag .. "[^>]*>([^<]*)</" .. tag .. ">")
        if match then
            return string_match(match, "^%s*(.-)%s*$")
        end
        return nil
    end

    --- @param xml string
    --- @param tag string
    --- @return string|nil
    local function get_xml_element(xml, tag)
        if not xml then return nil end
        local openStart, openEnd = string_find(xml, "<" .. tag .. "[^>]*>")
        if not openStart then return nil end
        local closeStart = string_find(xml, "</" .. tag .. ">", openEnd + 1)
        if not closeStart then return nil end
        return string_sub(xml, openEnd + 1, closeStart - 1)
    end

    --- @param attrString string
    --- @return table
    local function parse_attributes(attrString)
        local attrs = {}
        if not attrString then return attrs end
        for key, value in string_gmatch(attrString, '([%w_]+)%s*=%s*"([^"]*)"') do
            attrs[key] = value
        end
        return attrs
    end

    --- @param xml string
    --- @param tagName string
    --- @return string|nil
    local function parse_self_closing_tag(xml, tagName)
        if not xml then return nil end
        return string_match(xml, "<" .. tagName .. "(.-)/>")
    end

    --- @param xml string
    --- @param tagName string
    --- @return table|nil
    local function parse_vector_from_tag(xml, tagName)
        local snippet = parse_self_closing_tag(xml, tagName)
        if not snippet then return nil end
        local x = string_match(snippet, '[Xx]%s*=%s*"([^"]*)"')
        local y = string_match(snippet, '[Yy]%s*=%s*"([^"]*)"')
        local z = string_match(snippet, '[Zz]%s*=%s*"([^"]*)"')
        return {
            x = tonumber(x) or 0.0,
            y = tonumber(y) or 0.0,
            z = tonumber(z) or 0.0
        }
    end

    -- -------------------------------------------------------------------------
    -- [Vehicle Properties Parser]
    -- -------------------------------------------------------------------------

    --- @param xmlContent string
    --- @return table
    local function parse_all_vehicle_properties(xmlContent)
        local result = {
            Colours = nil,
            Mods = {},
            Neons = nil,
            Livery = nil,
            NumberPlateText = nil,
            NumberPlateIndex = nil,
            WheelType = nil,
            WindowTint = nil,
            DirtLevel = nil,
            EngineOn = nil,
            BulletProofTyres = nil
        }

        local vehProps = get_xml_element(xmlContent, "VehicleProperties")
        if not vehProps then return result end

        local coloursElement = get_xml_element(vehProps, "Colours")
        if coloursElement then
            result.Colours = {
                Primary = safe_tonumber(get_xml_element_content(coloursElement, "Primary"), nil),
                Secondary = safe_tonumber(get_xml_element_content(coloursElement, "Secondary"), nil),
                Pearl = safe_tonumber(get_xml_element_content(coloursElement, "Pearl"), nil),
                Rim = safe_tonumber(get_xml_element_content(coloursElement, "Rim"), nil),
                IsPrimaryColourCustom = to_boolean(get_xml_element_content(coloursElement, "IsPrimaryColourCustom")),
                IsSecondaryColourCustom = to_boolean(get_xml_element_content(coloursElement, "IsSecondaryColourCustom")),
                Cust1_R = safe_tonumber(get_xml_element_content(coloursElement, "Cust1_R"), 0),
                Cust1_G = safe_tonumber(get_xml_element_content(coloursElement, "Cust1_G"), 0),
                Cust1_B = safe_tonumber(get_xml_element_content(coloursElement, "Cust1_B"), 0),
                Cust2_R = safe_tonumber(get_xml_element_content(coloursElement, "Cust2_R"), 0),
                Cust2_G = safe_tonumber(get_xml_element_content(coloursElement, "Cust2_G"), 0),
                Cust2_B = safe_tonumber(get_xml_element_content(coloursElement, "Cust2_B"), 0),
                tyreSmoke_R = safe_tonumber(get_xml_element_content(coloursElement, "tyreSmoke_R"), nil),
                tyreSmoke_G = safe_tonumber(get_xml_element_content(coloursElement, "tyreSmoke_G"), nil),
                tyreSmoke_B = safe_tonumber(get_xml_element_content(coloursElement, "tyreSmoke_B"), nil),
                LrInterior = safe_tonumber(get_xml_element_content(coloursElement, "LrInterior"), nil),
                LrDashboard = safe_tonumber(get_xml_element_content(coloursElement, "LrDashboard"), nil),
            }
        end

        local modsElement = get_xml_element(vehProps, "Mods")
        if modsElement then
            for modId, modData in string_gmatch(modsElement, "<_(%d+)>([^<]+)</_%d+>") do
                local id = tonumber(modId)
                if id then
                    local parts = split_str(modData, ",")
                    result.Mods[id] = {
                        mod = tonumber(parts[1]) or -1,
                        variation = (tonumber(parts[2]) or 0) == 1
                    }
                end
            end
        end

        local neonsElement = get_xml_element(vehProps, "Neons")
        if neonsElement then
            result.Neons = {
                Left = to_boolean(get_xml_element_content(neonsElement, "Left")),
                Right = to_boolean(get_xml_element_content(neonsElement, "Right")),
                Front = to_boolean(get_xml_element_content(neonsElement, "Front")),
                Back = to_boolean(get_xml_element_content(neonsElement, "Back")),
                R = safe_tonumber(get_xml_element_content(neonsElement, "R"), nil),
                G = safe_tonumber(get_xml_element_content(neonsElement, "G"), nil),
                B = safe_tonumber(get_xml_element_content(neonsElement, "B"), nil),
            }
        end

        result.Livery = safe_tonumber(get_xml_element_content(vehProps, "Livery"), nil)
        result.NumberPlateText = get_xml_element_content(vehProps, "NumberPlateText")
        result.NumberPlateIndex = safe_tonumber(get_xml_element_content(vehProps, "NumberPlateIndex"), nil)
        result.WheelType = safe_tonumber(get_xml_element_content(vehProps, "WheelType"), nil)
        result.WindowTint = safe_tonumber(get_xml_element_content(vehProps, "WindowTint"), nil)
        result.DirtLevel = safe_tonumber(get_xml_element_content(vehProps, "DirtLevel"), nil)
        result.EngineOn = to_boolean(get_xml_element_content(vehProps, "EngineOn"))

        local bulletProofStr = get_xml_element_content(vehProps, "BulletProofTyres")
        if bulletProofStr then
            result.BulletProofTyres = to_boolean(bulletProofStr)
        end

        return result
    end

    local function parse_vehicle_colors(xmlContent)
        return parse_all_vehicle_properties(xmlContent).Colours
    end

    local function parse_vehicle_mods(xmlContent)
        return parse_all_vehicle_properties(xmlContent).Mods
    end

    local function parse_vehicle_neons(xmlContent)
        return parse_all_vehicle_properties(xmlContent).Neons
    end

    -- -------------------------------------------------------------------------
    -- [SpoonerAttachments Parser]
    -- -------------------------------------------------------------------------

    --- @param taskSequenceXml string
    --- @param autoStartFlag boolean|nil
    --- @return table|nil
    local function parse_task_sequence(taskSequenceXml, autoStartFlag)
        if not taskSequenceXml then return nil end
        local sequence = { tasks = {}, autoStart = autoStartFlag }

        for taskInner in taskSequenceXml:gmatch("<Task>(.-)</Task>") do
            local task = {}
            task.Type = safe_tonumber(get_xml_element_content(taskInner, "Type"), nil)
            if task.Type then
                task.Duration = safe_tonumber(get_xml_element_content(taskInner, "Duration"), 0)
                task.KeepTaskRunningAfterTime = safe_tonumber(get_xml_element_content(taskInner, "KeepTaskRunningAfterTime"), nil)
                task.IsLoopedTask = to_boolean(get_xml_element_content(taskInner, "IsLoopedTask"))
                task.Delay = safe_tonumber(get_xml_element_content(taskInner, "Delay"), 0)
                task.AssetName = get_xml_element_content(taskInner, "AssetName")
                task.EffectName = get_xml_element_content(taskInner, "EffectName")
                task.Scale = safe_tonumber(get_xml_element_content(taskInner, "Scale"), 1.0)

                local colourSnippet = parse_self_closing_tag(taskInner, "Colour")
                if colourSnippet then
                    local colourAttrs = parse_attributes(colourSnippet)
                    task.Colour = {
                        r = safe_tonumber(colourAttrs.R or colourAttrs.r, 255),
                        g = safe_tonumber(colourAttrs.G or colourAttrs.g, 255),
                        b = safe_tonumber(colourAttrs.B or colourAttrs.b, 255),
                        a = safe_tonumber(colourAttrs.A or colourAttrs.a, 255)
                    }
                end

                task.RelativePosition = parse_vector_from_tag(taskInner, "RelativePosition")
                task.RelativeRotation = parse_vector_from_tag(taskInner, "RelativeRotation")
                table_insert(sequence.tasks, task)
            end
        end

        if #sequence.tasks == 0 then return nil end
        if sequence.autoStart == nil then sequence.autoStart = true end
        return sequence
    end

    --- @param xml string
    --- @return table
    --- Parse outfit ped data from Menyoo XML (OutfitPedData).
    --- @param xmlContent string
    --- @return table
    local function parse_outfit_ped_data(xmlContent)
        local outfitData = {}
        outfitData.ModelHash = get_xml_element_content(xmlContent, "ModelHash")
        outfitData.Type = get_xml_element_content(xmlContent, "Type")
        outfitData.InitialHandle = get_xml_element_content(xmlContent, "InitialHandle")

        local pedPropsElement = get_xml_element(xmlContent, "PedProperties")
        if pedPropsElement then
            local pp = {}
            -- Generic parser for simple fields
            for name, val in pedPropsElement:gmatch("<([%w_]+)>([^<]*)</[%w_]+>") do
                if not pp[name] then pp[name] = val end
            end

            local propsSection = get_xml_element(pedPropsElement, "PedProps")
            if propsSection then
                pp.PedProps = {}
                for propId, propData in propsSection:gmatch("<_(%d+)>([^<]+)</_%d+>") do
                    local parts = split_str(propData, ",")
                    local idx = safe_tonumber(propId, nil)
                    if idx ~= nil then
                        pp.PedProps[idx] = {
                            prop_id = safe_tonumber(parts[1], -1),
                            texture_id = safe_tonumber(parts[2], 0)
                        }
                    end
                end
            end

            local compsSection = get_xml_element(pedPropsElement, "PedComps")
            if compsSection then
                pp.PedComps = {}
                for compId, compData in compsSection:gmatch("<_(%d+)>([^<]+)</_%d+>") do
                    local parts = split_str(compData, ",")
                    local idx = safe_tonumber(compId, nil)
                    if idx ~= nil then
                        pp.PedComps[idx] = {
                            comp_id = safe_tonumber(parts[1], 0),
                            texture_id = safe_tonumber(parts[2], 0)
                        }
                    end
                end
            end

            local headFeatures = get_xml_element(pedPropsElement, "HeadFeatures")
            if headFeatures then
                local shapeSection = get_xml_element(headFeatures, "ShapeAndSkinTone")
                if shapeSection then
                    pp.BlendData = {
                        shape_first = safe_tonumber(get_xml_element_content(shapeSection, "ShapeFatherId"), 0),
                        shape_second = safe_tonumber(get_xml_element_content(shapeSection, "ShapeMotherId"), 0),
                        shape_third = safe_tonumber(get_xml_element_content(shapeSection, "ShapeOverrideId"), 0),
                        skin_first = safe_tonumber(get_xml_element_content(shapeSection, "ToneFatherId"), 0),
                        skin_second = safe_tonumber(get_xml_element_content(shapeSection, "ToneMotherId"), 0),
                        skin_third = safe_tonumber(get_xml_element_content(shapeSection, "ToneOverrideId"), 0),
                        mix_shape = safe_tonumber(get_xml_element_content(shapeSection, "ShapeVal"), 0.0),
                        mix_skin = safe_tonumber(get_xml_element_content(shapeSection, "ToneVal"), 0.0),
                        mix_third = safe_tonumber(get_xml_element_content(shapeSection, "OverrideVal"), 0.0),
                    }
                end

                local hairColor = get_xml_element_content(headFeatures, "HairColour")
                local hairHighlight = get_xml_element_content(headFeatures, "HairColourStreaks")
                if hairColor ~= nil then pp.HairColor = safe_tonumber(hairColor, 0) end
                if hairHighlight ~= nil then pp.HairHighlightColor = safe_tonumber(hairHighlight, 0) end

                local eyeColor = get_xml_element_content(headFeatures, "EyeColour")
                if eyeColor ~= nil then pp.EyeColor = safe_tonumber(eyeColor, 0) end

                local facialSection = get_xml_element(headFeatures, "FacialFeatures")
                if facialSection then
                    pp.FacialFeatures = {}
                    for idx, val in facialSection:gmatch("<_(%d+)>([^<]+)</_%d+>") do
                        local id = safe_tonumber(idx, nil)
                        if id ~= nil then
                            pp.FacialFeatures[id] = safe_tonumber(val, 0.0)
                        end
                    end
                end

                local overlaysSection = get_xml_element(headFeatures, "Overlays")
                if overlaysSection then
                    pp.HeadOverlays = {}
                    for idx, attrs in overlaysSection:gmatch("<_(%d+)([^>]*)/>") do
                        local id = safe_tonumber(idx, nil)
                        if id ~= nil then
                            local attrTable = parse_attributes(attrs or "")
                            pp.HeadOverlays[id] = {
                                index = safe_tonumber(attrTable.index or attrTable.Index, 255),
                                opacity = safe_tonumber(attrTable.opacity or attrTable.Opacity, 1.0),
                                color = safe_tonumber(attrTable.colour or attrTable.color, 0),
                                color2 = safe_tonumber(attrTable.colourSecondary or attrTable.colorSecondary, 0)
                            }
                        end
                    end
                end
            end

            outfitData.PedProperties = pp
        end

        return outfitData
    end

    local function parse_spooner_attachments(xml)
        local out = {}
        local defaultTaskAutoStart = nil

        local spoonerAttributes = xml:match("<SpoonerAttachments([^>]*)>")
        if spoonerAttributes then
            local attrs = parse_attributes(spoonerAttributes)
            if attrs and attrs.StartTaskSequencesOnLoad ~= nil then
                defaultTaskAutoStart = to_boolean(attrs.StartTaskSequencesOnLoad)
            end
        end

        local s = get_xml_element(xml, "SpoonerAttachments")
        if not s then return out end

        local searchPos = 1
        while true do
            local openStart = s:find("<Attachment[^>]*>", searchPos)
            if not openStart then break end

            local closePos = nil
            local depth = 1
            local pos = openStart + 1
            while depth > 0 and pos <= #s do
                local nextOpen = s:find("<Attachment[^>]*>", pos)
                local nextClose = s:find("</Attachment>", pos)
                if not nextClose then break end
                if nextOpen and nextOpen < nextClose then
                    depth = depth + 1
                    pos = nextOpen + 1
                else
                    depth = depth - 1
                    if depth == 0 then
                        closePos = nextClose + #"</Attachment>" - 1
                        break
                    end
                    pos = nextClose + 1
                end
            end

            if closePos then
                local attInner = s:sub(openStart, closePos)
                local content = attInner:match("<Attachment[^>]*>(.*)</Attachment>")
                if content then
                    local e = {}
                    e.ModelHash = get_xml_element_content(attInner, "ModelHash")
                    e.Type = get_xml_element_content(attInner, "Type")
                    e.Dynamic = to_boolean(get_xml_element_content(attInner, "Dynamic"))
                    e.FrozenPos = to_boolean(get_xml_element_content(attInner, "FrozenPos"))
                    e.HashName = get_xml_element_content(attInner, "HashName")
                    e.InitialHandle = safe_tonumber(get_xml_element_content(attInner, "InitialHandle"), nil)
                    e.OpacityLevel = get_xml_element_content(attInner, "OpacityLevel")
                    e.HasGravity = to_boolean(get_xml_element_content(attInner, "HasGravity"))
                    e.IsInvincible = to_boolean(get_xml_element_content(attInner, "IsInvincible"))
                    local isVisibleStr = get_xml_element_content(attInner, "IsVisible")
                    if isVisibleStr ~= nil then
                        e.IsVisible = to_boolean(isVisibleStr)
                    end
                    e.IsOnFire = to_boolean(get_xml_element_content(attInner, "IsOnFire"))
                    e.LodDistance = safe_tonumber(get_xml_element_content(attInner, "LodDistance"), nil)
                    e.MaxHealth = safe_tonumber(get_xml_element_content(attInner, "MaxHealth"), nil)
                    e.Health = safe_tonumber(get_xml_element_content(attInner, "Health"), nil)

                    local objProps = get_xml_element(attInner, "ObjectProperties")
                    if objProps then
                        e.ObjectProperties = {}
                        for name, val in objProps:gmatch("<([%w_]+)>(.-)</%1>") do
                            e.ObjectProperties[name] = val
                        end
                    end

                    local pedProps = get_xml_element(attInner, "PedProperties")
                    if pedProps then
                        e.PedProperties = {}
                        for name, val in pedProps:gmatch("<([%w_]+)>(.-)</%1>") do
                            e.PedProperties[name] = val
                        end
                        -- PedProps
                        local propsSection = get_xml_element(pedProps, "PedProps")
                        if propsSection then
                            e.PedProperties.PedProps = {}
                            for name, val in propsSection:gmatch("<_(%d+)>([^<]+)</_%1>") do
                                local id = safe_tonumber(name)
                                if id then
                                    local parts = split_str(val, ",")
                                    e.PedProperties.PedProps[id] = {
                                        prop_id = safe_tonumber(parts[1], -1),
                                        texture_id = safe_tonumber(parts[2], -1)
                                    }
                                end
                            end
                        end
                        -- PedComps
                        local compsSection = get_xml_element(pedProps, "PedComps")
                        if compsSection then
                            e.PedProperties.PedComps = {}
                            for name, val in compsSection:gmatch("<_(%d+)>([^<]+)</_%1>") do
                                local id = safe_tonumber(name)
                                if id then
                                    local parts = split_str(val, ",")
                                    e.PedProperties.PedComps[id] = {
                                        comp_id = safe_tonumber(parts[1], 0),
                                        texture_id = safe_tonumber(parts[2], 0)
                                    }
                                end
                            end
                        end

                        local blendSection = get_xml_element(pedProps, "BlendData")
                        if blendSection then
                            e.PedProperties.BlendData = {
                                shape_first = safe_tonumber(get_xml_element_content(blendSection, "ShapeFirst"), 0),
                                shape_second = safe_tonumber(get_xml_element_content(blendSection, "ShapeSecond"), 0),
                                shape_third = safe_tonumber(get_xml_element_content(blendSection, "ShapeThird"), 0),
                                skin_first = safe_tonumber(get_xml_element_content(blendSection, "SkinFirst"), 0),
                                skin_second = safe_tonumber(get_xml_element_content(blendSection, "SkinSecond"), 0),
                                skin_third = safe_tonumber(get_xml_element_content(blendSection, "SkinThird"), 0),
                                mix_shape = safe_tonumber(get_xml_element_content(blendSection, "ShapeMix"), 0.0),
                                mix_skin = safe_tonumber(get_xml_element_content(blendSection, "SkinMix"), 0.0),
                                mix_third = safe_tonumber(get_xml_element_content(blendSection, "ThirdMix"), 0.0),
                            }
                        end

                        local facialSection = get_xml_element(pedProps, "FacialFeatures")
                        if facialSection then
                            e.PedProperties.FacialFeatures = {}
                            for idx, val in facialSection:gmatch("<_(%d+)>([^<]+)</_%1>") do
                                local id = safe_tonumber(idx)
                                if id then
                                    e.PedProperties.FacialFeatures[id] = safe_tonumber(val, 0.0)
                                end
                            end
                        end

                        local overlaysSection = get_xml_element(pedProps, "HeadOverlays")
                        if overlaysSection then
                            e.PedProperties.HeadOverlays = {}
                            for idx, val in overlaysSection:gmatch("<_(%d+)>([^<]+)</_%1>") do
                                local id = safe_tonumber(idx)
                                if id then
                                    local parts = split_str(val, ",")
                                    e.PedProperties.HeadOverlays[id] = {
                                        index = safe_tonumber(parts[1], 255),
                                        opacity = safe_tonumber(parts[2], 1.0),
                                        color = safe_tonumber(parts[3], 0),
                                        color2 = safe_tonumber(parts[4], 0)
                                    }
                                end
                            end
                        end
                    end

                    local vehProps = get_xml_element(attInner, "VehicleProperties")
                    if vehProps then
                        e.VehicleProperties = {}
                        e.VehicleProperties.Colours = parse_vehicle_colors(attInner)
                        e.VehicleProperties.Mods = parse_vehicle_mods(attInner)
                        e.VehicleProperties.Neons = parse_vehicle_neons(attInner)
                        e.VehicleProperties.Livery = safe_tonumber(get_xml_element_content(vehProps, "Livery"), nil)
                        e.VehicleProperties.NumberPlateText = get_xml_element_content(vehProps, "NumberPlateText")
                        e.VehicleProperties.NumberPlateIndex = safe_tonumber(get_xml_element_content(vehProps, "NumberPlateIndex"), nil)
                        e.VehicleProperties.WheelType = safe_tonumber(get_xml_element_content(vehProps, "WheelType"), nil)
                        e.VehicleProperties.WindowTint = safe_tonumber(get_xml_element_content(vehProps, "WindowTint"), nil)
                        e.VehicleProperties.DirtLevel = safe_tonumber(get_xml_element_content(vehProps, "DirtLevel"), nil)
                        e.VehicleProperties.EngineOn = to_boolean(get_xml_element_content(vehProps, "EngineOn"))
                        e.VehicleProperties.LightsOn = to_boolean(get_xml_element_content(vehProps, "LightsOn"))
                        e.VehicleProperties.SirenActive = to_boolean(get_xml_element_content(vehProps, "SirenActive"))
                        e.VehicleProperties.RoofState = safe_tonumber(get_xml_element_content(vehProps, "RoofState"), nil)
                        e.VehicleProperties.PaintFade = safe_tonumber(get_xml_element_content(vehProps, "PaintFade"), nil)
                        e.VehicleProperties.ReducedGrip = to_boolean(get_xml_element_content(vehProps, "ReducedGrip"))
                        e.VehicleProperties.HeadlightIntensity = safe_tonumber(get_xml_element_content(vehProps, "HeadlightIntensity"), nil)
                        local bulletProofTyres = get_xml_element_content(vehProps, "BulletProofTyres")
                        if bulletProofTyres ~= nil then
                            e.VehicleProperties.BulletProofTyres = to_boolean(bulletProofTyres)
                        end
                    end

                    local posRot = get_xml_element(attInner, "PositionRotation")
                    if posRot then
                        e.PositionRotation = {}
                        for name, val in posRot:gmatch("<([%w_]+)>(.-)</%1>") do
                            e.PositionRotation[name] = safe_tonumber(val, 0.0)
                        end
                    end

                    local nested = nil
                    local lastAttachStart = nil
                    local innerSearchPos = 1
                    while true do
                        local found = attInner:find("<Attachment[^>]*>", innerSearchPos)
                        if not found then break end
                        lastAttachStart = found
                        innerSearchPos = found + 1
                    end

                    if lastAttachStart then
                        local afterTag = attInner:match("<Attachment[^>]*>(.*)", lastAttachStart)
                        if afterTag then
                            local nestedClosePos = afterTag:find("</Attachment>")
                            if nestedClosePos then
                                nested = afterTag:sub(1, nestedClosePos - 1)
                            end
                        end
                    end

                    if nested then
                        e.Attachment = {}
                        e.Attachment.AttachedTo = get_xml_element_content(nested, "AttachedTo")
                        e.Attachment.BoneIndex = safe_tonumber(get_xml_element_content(nested, "BoneIndex"), 0)
                        e.Attachment.X = get_xml_element_content(nested, "X")
                        e.Attachment.Y = get_xml_element_content(nested, "Y")
                        e.Attachment.Z = get_xml_element_content(nested, "Z")
                        e.Attachment.Pitch = get_xml_element_content(nested, "Pitch")
                        e.Attachment.Roll = get_xml_element_content(nested, "Roll")
                        e.Attachment.Yaw = get_xml_element_content(nested, "Yaw")
                        e.AttachmentRaw = nested

                        if e.Attachment.AttachedTo then
                            local atn = safe_tonumber(e.Attachment.AttachedTo, nil)
                            if atn ~= nil then e.Attachment.AttachedTo = atn end
                        end
                    end

                    for name, val in attInner:gmatch("<([%w_]+)>(.-)</%1>") do
                        if name:match("^Is") then
                            e[name] = to_boolean(val)
                        end
                    end

                    -- IsCollisionProof
                    local colProofTag = get_xml_element_content(attInner, "IsCollisionProof")
                    if colProofTag ~= nil then
                        e.IsCollisionProof = to_boolean(colProofTag)
                    else
                        e.IsCollisionProof = false
                    end

                    -- Other proofs
                    e.IsBulletProof = to_boolean(get_xml_element_content(attInner, "IsBulletProof"))
                    e.IsFireProof = to_boolean(get_xml_element_content(attInner, "IsFireProof"))
                    e.IsExplosionProof = to_boolean(get_xml_element_content(attInner, "IsExplosionProof"))
                    e.IsMeleeProof = to_boolean(get_xml_element_content(attInner, "IsMeleeProof"))
                    e.IsOnlyDamagedByPlayer = to_boolean(get_xml_element_content(attInner, "IsOnlyDamagedByPlayer"))

                    local taskSequenceXml = get_xml_element(attInner, "TaskSequence")
                    if taskSequenceXml then
                        e.TaskSequence = parse_task_sequence(taskSequenceXml, defaultTaskAutoStart)
                    end

                    local ptfxLopAsset = get_xml_element_content(attInner, "PtfxLopAsset")
                    local ptfxLopEffect = get_xml_element_content(attInner, "PtfxLopEffect")
                    if ptfxLopAsset and ptfxLopEffect and ptfxLopAsset ~= "" and ptfxLopEffect ~= "" then
                        e.PtfxLopAsset = ptfxLopAsset
                        e.PtfxLopEffect = ptfxLopEffect
                    end

                    if e.ModelHash then
                        local mh = safe_tonumber(e.ModelHash, nil)
                        if mh ~= nil then e.ModelHash = mh end
                    end

                    out[#out + 1] = e
                end
            end

            searchPos = closePos and (closePos + 1) or (openStart + 1)
        end

        return out
    end

    -- -------------------------------------------------------------------------
    -- [Map Placements Parser]
    -- -------------------------------------------------------------------------

    --- @param xml string
    --- @return table
    --- @return table
    local function parse_map_placements(xml)
        local placements = {}
        local searchPos = 1

        while true do
            local openStart = string_find(xml, "<Placement[^>]*>", searchPos)
            if not openStart then break end
            local closePos = string_find(xml, "</Placement>", openStart)
            if not closePos then break end

            local placementInner = string_sub(xml, openStart, closePos + #"</Placement>" - 1)
            local placement = {}

            placement.ModelHash = get_xml_element_content(placementInner, "ModelHash")
            placement.Type = get_xml_element_content(placementInner, "Type")
            placement.Dynamic = to_boolean(get_xml_element_content(placementInner, "Dynamic"))
            placement.FrozenPos = to_boolean(get_xml_element_content(placementInner, "FrozenPos"))
            placement.HashName = get_xml_element_content(placementInner, "HashName")
            placement.InitialHandle = safe_tonumber(get_xml_element_content(placementInner, "InitialHandle"), nil)
            placement.OpacityLevel = get_xml_element_content(placementInner, "OpacityLevel")
            placement.LodDistance = get_xml_element_content(placementInner, "LodDistance")
            placement.IsVisible = get_xml_element_content(placementInner, "IsVisible")
            placement.MaxHealth = get_xml_element_content(placementInner, "MaxHealth")
            placement.Health = get_xml_element_content(placementInner, "Health")
            placement.HasGravity = to_boolean(get_xml_element_content(placementInner, "HasGravity"))
            placement.IsOnFire = to_boolean(get_xml_element_content(placementInner, "IsOnFire"))
            placement.IsInvincible = to_boolean(get_xml_element_content(placementInner, "IsInvincible"))

            placement.IsBulletProof = to_boolean(get_xml_element_content(placementInner, "IsBulletProof"))
            placement.IsCollisionProof = to_boolean(get_xml_element_content(placementInner, "IsCollisionProof"))
            placement.IsExplosionProof = to_boolean(get_xml_element_content(placementInner, "IsExplosionProof"))
            placement.IsFireProof = to_boolean(get_xml_element_content(placementInner, "IsFireProof"))
            placement.IsMeleeProof = to_boolean(get_xml_element_content(placementInner, "IsMeleeProof"))
            placement.IsOnlyDamagedByPlayer = to_boolean(get_xml_element_content(placementInner, "IsOnlyDamagedByPlayer"))

            -- ObjectProperties
            local objProps = get_xml_element(placementInner, "ObjectProperties")
            if objProps then
                placement.ObjectProperties = {}
                for name, val in string_gmatch(objProps, "<([%w_]+)>(.-)</%1>") do
                    placement.ObjectProperties[name] = val
                end
            end

            -- PedProperties (scenario actions, animations, etc.)
            local pedProps = get_xml_element(placementInner, "PedProperties")
            if pedProps then
                placement.PedProperties = {}
                for name, val in string_gmatch(pedProps, "<([%w_]+)>(.-)</%1>") do
                    placement.PedProperties[name] = val
                end
            end

            -- VehicleProperties (colors, mods, neons, etc.)
            local vehProps = get_xml_element(placementInner, "VehicleProperties")
            if vehProps then
                placement.VehicleProperties = {}
                placement.VehicleProperties.Colours = parse_vehicle_colors(placementInner)
                placement.VehicleProperties.Mods = parse_vehicle_mods(placementInner)
                placement.VehicleProperties.Neons = parse_vehicle_neons(placementInner)
                placement.VehicleProperties.Livery = safe_tonumber(get_xml_element_content(vehProps, "Livery"), nil)
                placement.VehicleProperties.NumberPlateText = get_xml_element_content(vehProps, "NumberPlateText")
                placement.VehicleProperties.NumberPlateIndex = safe_tonumber(get_xml_element_content(vehProps, "NumberPlateIndex"), nil)
                placement.VehicleProperties.WheelType = safe_tonumber(get_xml_element_content(vehProps, "WheelType"), nil)
                placement.VehicleProperties.WindowTint = safe_tonumber(get_xml_element_content(vehProps, "WindowTint"), nil)
                placement.VehicleProperties.DirtLevel = safe_tonumber(get_xml_element_content(vehProps, "DirtLevel"), nil)
                placement.VehicleProperties.EngineOn = to_boolean(get_xml_element_content(vehProps, "EngineOn"))
                placement.VehicleProperties.LightsOn = to_boolean(get_xml_element_content(vehProps, "LightsOn"))
                placement.VehicleProperties.SirenActive = to_boolean(get_xml_element_content(vehProps, "SirenActive"))
                placement.VehicleProperties.RoofState = safe_tonumber(get_xml_element_content(vehProps, "RoofState"), nil)
                placement.VehicleProperties.PaintFade = safe_tonumber(get_xml_element_content(vehProps, "PaintFade"), nil)
                placement.VehicleProperties.ReducedGrip = to_boolean(get_xml_element_content(vehProps, "ReducedGrip"))
                placement.VehicleProperties.HeadlightIntensity = safe_tonumber(get_xml_element_content(vehProps, "HeadlightIntensity"), nil)
                local bulletProofTyres = get_xml_element_content(vehProps, "BulletProofTyres")
                if bulletProofTyres ~= nil then
                    placement.VehicleProperties.BulletProofTyres = to_boolean(bulletProofTyres)
                end
            end

            -- PositionRotation
            local posRot = get_xml_element(placementInner, "PositionRotation")
            if posRot then
                placement.PositionRotation = {}
                for name, val in string_gmatch(posRot, "<([%w_]+)>(.-)</%1>") do
                    placement.PositionRotation[name] = safe_tonumber(val, val)
                end
            end

            local attachment = get_xml_element(placementInner, "Attachment")
            if attachment then
                placement.Attachment = {}
                placement.Attachment.isAttached = string_find(attachment, 'isAttached="true"') ~= nil
                if placement.Attachment.isAttached then
                    placement.Attachment.AttachedTo = safe_tonumber(get_xml_element_content(attachment, "AttachedTo"), nil)
                    placement.Attachment.BoneIndex = safe_tonumber(get_xml_element_content(attachment, "BoneIndex"), nil)
                    placement.Attachment.X = safe_tonumber(get_xml_element_content(attachment, "X"), 0.0)
                    placement.Attachment.Y = safe_tonumber(get_xml_element_content(attachment, "Y"), 0.0)
                    placement.Attachment.Z = safe_tonumber(get_xml_element_content(attachment, "Z"), 0.0)
                    placement.Attachment.Pitch = safe_tonumber(get_xml_element_content(attachment, "Pitch"), 0.0)
                    placement.Attachment.Roll = safe_tonumber(get_xml_element_content(attachment, "Roll"), 0.0)
                    placement.Attachment.Yaw = safe_tonumber(get_xml_element_content(attachment, "Yaw"), 0.0)
                end
            end

            if placement.ModelHash then
                local mh = safe_tonumber(placement.ModelHash, nil)
                if mh ~= nil then placement.ModelHash = mh end
            end

            table_insert(placements, placement)
            searchPos = closePos + #"</Placement>"
        end

        local markers = {}
        searchPos = 1
        while true do
            local openStart = string_find(xml, "<Marker[^>]*>", searchPos)
            if not openStart then break end
            local closePos = string_find(xml, "</Marker>", openStart)
            if not closePos then break end

            local markerInner = string_sub(xml, openStart, closePos + #"</Marker>" - 1)
            local marker = {}

            marker.Type = safe_tonumber(get_xml_element_content(markerInner, "Type"), 0)
            marker.X = 0.0
            marker.Y = 0.0
            marker.Z = 0.0

            local posBlock = get_xml_element(markerInner, "Position")
            if posBlock then
                local innerPos = parse_vector_from_tag(posBlock, "Position")
                if innerPos then
                    marker.X = innerPos.x
                    marker.Y = innerPos.y
                    marker.Z = innerPos.z
                end
                local innerRot = parse_vector_from_tag(posBlock, "Rotation")
                if innerRot then
                    marker.RotX = innerRot.x
                    marker.RotY = innerRot.y
                    marker.RotZ = innerRot.z
                end
            end

            marker.Scale = safe_tonumber(get_xml_element_content(markerInner, "Scale"), 1.0)
            marker.RotateContinuously = to_boolean(get_xml_element_content(markerInner, "RotateContinuously"))

            local colourSnippet = parse_self_closing_tag(markerInner, "Colour")
            if colourSnippet then
                local colourAttrs = parse_attributes(colourSnippet)
                marker.Colour = {
                    r = safe_tonumber(colourAttrs.R or colourAttrs.r, 255),
                    g = safe_tonumber(colourAttrs.G or colourAttrs.g, 255),
                    b = safe_tonumber(colourAttrs.B or colourAttrs.b, 255),
                    a = safe_tonumber(colourAttrs.A or colourAttrs.a, 255)
                }
            end

            table_insert(markers, marker)
            searchPos = closePos + 1
        end

        return placements, markers
    end

    -- -------------------------------------------------------------------------
    -- [Entity Creation]
    -- -------------------------------------------------------------------------

    --- @param model number|string
    --- @param entityType string|number
    --- @param coords table
    --- @param is_dynamic boolean|nil Whether object is dynamic (only for type 3/object), defaults to true if nil
    --- @return number
    --- @return string
    local function create_by_type(model, entityType, coords, is_dynamic)
        local mnum = safe_tonumber(model, model)
        local typ = tostring(entityType)
        debug_log("create_by_type: original=" .. tostring(model) .. ", mnum=" .. tostring(mnum) .. ", type=" .. typ, "DEBUG")
        if typ == "1" then
            local h, err = clickui_entity.spawn_ped(mnum, coords, 0.0, 26)
            if (not h or h == 0) and err then
                debug_log("create_by_type FAILED: original=" .. tostring(model) .. ", mnum=" .. tostring(mnum) .. ", type=ped, err=" .. tostring(err), "ERROR")
                notify_spawn_error(err)
            end
            return h or 0, "ped"
        elseif typ == "2" then
            local h, err = clickui_entity.spawn_vehicle(mnum, coords, 0.0)
            if (not h or h == 0) and err then
                debug_log("create_by_type FAILED: original=" .. tostring(model) .. ", mnum=" .. tostring(mnum) .. ", type=vehicle, err=" .. tostring(err), "ERROR")
                notify_spawn_error(err)
            end
            return h or 0, "vehicle"
        elseif typ == "3" then
            -- Use is_dynamic from XML, default to true if not specified
            local dynamic = (is_dynamic ~= nil) and is_dynamic or true
            local h, err = clickui_entity.spawn_object(mnum, coords, dynamic)
            if (not h or h == 0) and err then
                debug_log("create_by_type FAILED: original=" .. tostring(model) .. ", mnum=" .. tostring(mnum) .. ", type=object, is_dynamic=" .. tostring(dynamic) .. ", err=" .. tostring(err), "ERROR")
                notify_spawn_error(err)
            end
            return h or 0, "object"
        end

        return 0, "unknown"
    end

    -- -------------------------------------------------------------------------
    -- [Particle Effects (PTFX)]
    -- -------------------------------------------------------------------------

    --- @param assetName string
    --- @return boolean
    local function ensure_ptfx_asset_loaded(assetName)
        if not assetName or assetName == "" then return false end
        return clickui_entity.request_ptfx_asset_auto(assetName)
    end

    --- @param entityHandle number
    --- @param sequence table
    local function apply_task_sequence_to_entity(entityHandle, sequence)
        if not sequence or not entityHandle or entityHandle == 0 then return end
        if sequence.autoStart == false then
            return
        end
        if not sequence.tasks or #sequence.tasks == 0 then return end

        for _, task in ipairs(sequence.tasks) do
            if task.Type == 39 then
                -- PTFX particle effect task
                if task.EffectName and task.AssetName then
                    if not ensure_ptfx_asset_loaded(task.AssetName) then
                    else
                        local pos = task.RelativePosition or { x = 0.0, y = 0.0, z = 0.0 }
                        local rot = task.RelativeRotation or { x = 0.0, y = 0.0, z = 0.0 }
                        local scale = task.Scale or 1.0

                        if N.USE_PARTICLE_FX_ASSET then
                            pcall(N.USE_PARTICLE_FX_ASSET, task.AssetName)
                        end

                        if task.IsLoopedTask then
                            if N.START_PARTICLE_FX_LOOPED_ON_ENTITY then
                                local offset = scr_vec3 and scr_vec3(pos.x, pos.y, pos.z) or nil
                                local rotation = scr_vec3 and scr_vec3(rot.x, rot.y, rot.z) or nil
                                if offset and rotation then
                                    local ok, ptfx_handle = pcall(N.START_PARTICLE_FX_LOOPED_ON_ENTITY,
                                        task.EffectName,
                                        entityHandle,
                                        offset,
                                        rotation,
                                        scale,
                                        false, false, false
                                    )
                                    if ok and ptfx_handle and ptfx_handle > 0 then
                                        clickui_entity.register_particle(entityHandle, ptfx_handle)
                                    end
                                end
                            end
                        else
                            if N.START_PARTICLE_FX_NON_LOOPED_ON_ENTITY then
                                local offset = scr_vec3 and scr_vec3(pos.x, pos.y, pos.z) or nil
                                local rotation = scr_vec3 and scr_vec3(rot.x, rot.y, rot.z) or nil
                                if offset and rotation then
                                    pcall(N.START_PARTICLE_FX_NON_LOOPED_ON_ENTITY,
                                        task.EffectName,
                                        entityHandle,
                                        offset,
                                        rotation,
                                        scale,
                                        false, false, false
                                    )
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- -------------------------------------------------------------------------
    -- [Looped PTFX with Refresh]
    -- -------------------------------------------------------------------------

    --- @param entityHandle number
    --- @param assetName string
    --- @param effectName string
    --- @param scale number|nil
    --- @param offset table|nil
    --- @param rotation table|nil
    local function start_looped_ptfx_with_refresh(entityHandle, assetName, effectName, scale, offset, rotation)
        if not entityHandle or entityHandle == 0 then return end
        if not assetName or assetName == "" then return end
        if not effectName or effectName == "" then return end

        scale = scale or 1.0
        offset = offset or { x = 0.0, y = 0.0, z = 0.0 }
        rotation = rotation or { x = 0.0, y = 0.0, z = 0.0 }

        if not ensure_ptfx_asset_loaded(assetName) then
            return
        end

        local key = clickui_entity.ptfx_loop_manager:register(entityHandle, assetName, effectName, scale, offset, rotation)
        if key then
            state.menyoo_active_ptfx_loops[key] = { entity = entityHandle, key = key }
        end
    end

    local function stop_all_ptfx_loops()
        clickui_entity.ptfx_loop_manager:clear()

        for _, loop in pairs(state.menyoo_active_ptfx_loops) do
            if loop and loop.handle and loop.handle ~= 0 and N.STOP_PARTICLE_FX_LOOPED then
                pcall(N.STOP_PARTICLE_FX_LOOPED, loop.handle, false)
            end
        end
        state.menyoo_active_ptfx_loops = {}
    end

    -- -------------------------------------------------------------------------
    -- [Native Call Wrapper]
    -- -------------------------------------------------------------------------

    local function call_native(fn, ...)
        if not fn then return end
        if state.debug_enabled then
            pcall(fn, ...)
        else
            fn(...)
        end
    end

    -- -------------------------------------------------------------------------
    -- [Ped Modifications Application]
    -- -------------------------------------------------------------------------

    --- @param h number
    --- @param pp table
    --- @param entities table
    local function apply_ped_modifications(h, pp, entities)
        if not pp or not h or h == 0 then return end
        if pp.MaxHealth ~= nil then
            local maxHealth = tonumber(pp.MaxHealth) or 200
            clickui_entity.set_ped_max_health(h, maxHealth)
            call_native(N.SET_ENTITY_HEALTH, h, maxHealth, 0, 0)
        end

        if pp.Armor ~= nil then
            local armor = tonumber(pp.Armor) or 0
            clickui_entity.set_ped_armour(h, armor)
        end

        -- CurrentWeapon
        local weapon = pp.CurrentWeapon and tonumber(pp.CurrentWeapon)
        if weapon and weapon ~= 0 then call_native(N.GIVE_WEAPON_TO_PED, h, weapon, 9999, false, true) end

        if pp.PedProps then
            local props_data = {}
            for i = 0, 9 do
                local prop = pp.PedProps[i] or pp.PedProps["_" .. i]
                if prop then
                    local propId = prop.prop_id or prop[1] or -1
                    local textureId = prop.texture_id or prop[2] or 0
                    props_data[i] = {propId, textureId}
                end
            end
            clickui_entity.apply_ped_props(h, props_data)
        end

        if pp.PedComps then
            local comps_data = {}
            for i = 0, 11 do
                local comp = pp.PedComps[i] or pp.PedComps["_" .. i]
                if comp then
                    local compId = comp.comp_id or comp[1] or 0
                    local textureId = comp.texture_id or comp[2] or 0
                    comps_data[i] = {compId, textureId, 0}
                end
            end
            clickui_entity.apply_ped_components(h, comps_data)
        end

        -- HairColor / HairHighlightColor / EyeColor
        if pp.HairColor ~= nil then
            call_native(N.SET_PED_HAIR_COLOR, h, tonumber(pp.HairColor) or 0, tonumber(pp.HairHighlightColor) or 0)
        end
        if pp.EyeColor ~= nil then
            local eyeColor = tonumber(pp.EyeColor) or 0
            clickui_entity.set_ped_eye_color(h, eyeColor)
        end

        if pp.BlendData then
            local bd = pp.BlendData
            if bd.mix_third or bd.mixThird then
                call_native(N.SET_PED_HEAD_BLEND_DATA, h,
                    tonumber(bd.shape_first or bd.shapeFirst) or 0,
                    tonumber(bd.shape_second or bd.shapeSecond) or 0,
                    tonumber(bd.shape_third or bd.shapeThird) or 0,
                    tonumber(bd.skin_first or bd.skinFirst) or 0,
                    tonumber(bd.skin_second or bd.skinSecond) or 0,
                    tonumber(bd.skin_third or bd.skinThird) or 0,
                    tonumber(bd.mix_shape or bd.mixShape) or 0.0,
                    tonumber(bd.mix_skin or bd.mixSkin) or 0.0,
                    tonumber(bd.mix_third or bd.mixThird) or 0.0,
                    false
                )
            end
        end

        if pp.FacialFeatures then
            local SET_MORPH = N.SET_PED_MICRO_MORPH
            if SET_MORPH then
                for i = 0, 19 do
                    local feature = pp.FacialFeatures[i] or pp.FacialFeatures["_" .. i] or pp.FacialFeatures[tostring(i)]
                    if feature ~= nil then SET_MORPH(h, i, tonumber(feature) or 0.0) end
                end
            end
        end

        if pp.HeadOverlays then
            local SET_OVERLAY = N.SET_PED_HEAD_OVERLAY
            local SET_OVERLAY_COLOR = N.SET_PED_HEAD_OVERLAY_COLOR
            if SET_OVERLAY then
                for i = 0, 12 do
                    local overlay = pp.HeadOverlays[i] or pp.HeadOverlays["_" .. i]
                    if overlay then
                        local idx = overlay.index or overlay[1] or 255
                        local opacity = overlay.opacity or overlay[2] or 1.0
                        call_native(SET_OVERLAY, h, i, idx, opacity)
                        if SET_OVERLAY_COLOR and overlay.color then
                            local colorType = (i == 1 or i == 2 or i == 10) and 1 or 0
                            call_native(SET_OVERLAY_COLOR, h, i, colorType, overlay.color, overlay.color2 or 0)
                        end
                    end
                end
            end
        end

        -- RelationshipGroup
        if pp.RelationshipGroupAltered and pp.RelationshipGroup then
            local relGroup = tonumber(pp.RelationshipGroup)
            if relGroup then call_native(N.SET_PED_RELATIONSHIP_GROUP_HASH, h, relGroup) end
        end

        -- Start scenario/animation FIRST, then block events
        if to_boolean(pp.ScenarioActive) and pp.ScenarioName then
            clickui_entity.start_scenario(h, pp.ScenarioName)
        end

        if to_boolean(pp.AnimActive) and pp.AnimDict and pp.AnimName then
            clickui_entity.play_anim(h, pp.AnimDict, pp.AnimName, {
                blend_in = 8.0,
                blend_out = 1.0,
                duration = -1,
                flags = 1
            })
        end

        -- Block events AFTER starting scenario/animation
        if pp.IgnoreEvents or to_boolean(pp.AnimActive) or to_boolean(pp.ScenarioActive) then
            clickui_entity.block_ped_events(h, true)
            clickui_entity.set_ped_keep_task(h, true)
        end

        if pp.MovementGroupName then
            clickui_entity.set_movement_clipset(h, pp.MovementGroupName)
        end

        if pp.CombatAbility ~= nil then
            local combatAbility = tonumber(pp.CombatAbility) or 0
            call_native(N.SET_PED_COMBAT_ATTRIBUTES, h, 46, combatAbility > 0)
            call_native(N.SET_PED_COMBAT_ATTRIBUTES, h, 5, combatAbility > 1)
        end

        if pp.CombatRange ~= nil then call_native(N.SET_PED_COMBAT_RANGE, h, tonumber(pp.CombatRange) or 0) end

        if pp.CombatMovement ~= nil then call_native(N.SET_PED_COMBAT_MOVEMENT, h, tonumber(pp.CombatMovement) or 0) end

        -- Configure ped to be static (prevent fleeing, keep task, block events, IsStill, CanRagdoll)
        if clickui_entity and clickui_entity.make_ped_static then
            clickui_entity.make_ped_static(h, {
                is_still = to_boolean(pp.IsStill),
                can_ragdoll = false
            })
        end
    end

    -- -------------------------------------------------------------------------
    -- [Object Modifications Application]
    -- -------------------------------------------------------------------------

    --- @param h number
    --- @param op table
    local function apply_object_modifications(h, op)
        if not op or not h or h == 0 then return end
        if op.TextureVariation ~= nil and N.SET_OBJECT_TINT_INDEX then
            N.SET_OBJECT_TINT_INDEX(h, safe_tonumber(op.TextureVariation, 0))
        end
    end

    -- -------------------------------------------------------------------------
    -- [Vehicle Properties Application]
    -- -------------------------------------------------------------------------

    --- @param h number
    --- @param vp table
    local function apply_vehicle_properties(h, vp)
        if not vp or not h or h == 0 then return end
        if VehicleCustomizer and VehicleCustomizer.apply_menyoo_mods then
            VehicleCustomizer.apply_menyoo_mods(h, vp)
        end
    end

    --- @param parsedAttachments table
    --- @param parentHandleMap table
    --- @param fallbackCoords table
    --- @param disableCollision boolean
    --- @return table
    local function spawn_attachments(parsedAttachments, parentHandleMap, fallbackCoords, disableCollision)
        local created = {}
        local attachMeta = {}

        local playerPos = fallbackCoords
        if not playerPos or not playerPos.x then
            if N.GET_ENTITY_COORDS and N.PLAYER_PED_ID then
                local ok, ped = pcall(N.PLAYER_PED_ID)
                if ok and ped and ped ~= 0 then
                    local ok2, coords = pcall(N.GET_ENTITY_COORDS, ped, true)
                    if ok2 and coords then
                        playerPos = { x = coords.x, y = coords.y, z = coords.z }
                    end
                end
            end
            if not playerPos then
                playerPos = { x = 0.0, y = 0.0, z = 0.0 }
            end
        end

        for i, att in ipairs(parsedAttachments) do
            local model = att.ModelHash or att.HashName
            if not model then
                goto continue
            end

            local spawnCoords = { x = 0.0, y = 0.0, z = 0.0 }
            if att.PositionRotation and (att.PositionRotation.X or att.PositionRotation.Y or att.PositionRotation.Z) then
                spawnCoords.x = att.PositionRotation.X or 0.0
                spawnCoords.y = att.PositionRotation.Y or 0.0
                spawnCoords.z = att.PositionRotation.Z or 0.0
            else
                spawnCoords.x = playerPos.x
                spawnCoords.y = playerPos.y
                spawnCoords.z = playerPos.z
            end

            local h = create_by_type(model, att.Type, spawnCoords, att.Dynamic)
            if not h or h == 0 then
                goto continue
            end
            table_insert(created, h)

            if att.InitialHandle then
                local ihNum = safe_tonumber(att.InitialHandle, nil)
                local ihStr = tostring(att.InitialHandle)
                if ihNum ~= nil then parentHandleMap[ihNum] = h end
                parentHandleMap[ihStr] = h
            end

            -- Apply entity options using clickui_entity
            -- If disableCollision is set from settings, force disable collision
            local collisionProof = disableCollision or to_boolean(att.IsCollisionProof)
            local options = {
                is_visible = att.IsVisible,
                is_invincible = att.IsInvincible,
                is_frozen = att.FrozenPos,
                has_gravity = att.HasGravity,
                alpha = att.OpacityLevel,
                is_on_fire = att.IsOnFire,
                lod_dist = att.LodDistance,
                max_health = att.MaxHealth,
                health = att.Health,
                has_collision = not collisionProof,
                -- Proofs
                is_bullet_proof = att.IsBulletProof,
                is_fire_proof = att.IsFireProof,
                is_explosion_proof = att.IsExplosionProof,
                is_collision_proof = collisionProof,
                is_melee_proof = att.IsMeleeProof,
                is_only_damaged_by_player = att.IsOnlyDamagedByPlayer
            }
            clickui_entity.apply_entity_options(h, options)

            if att.VehicleProperties and (tostring(att.Type) == "2") then
                apply_vehicle_properties(h, att.VehicleProperties)
            end

            if att.PedProperties and (tostring(att.Type) == "1") then
                apply_ped_modifications(h, att.PedProperties, parentHandleMap)
            end

            if att.ObjectProperties and (tostring(att.Type) == "3") then
                apply_object_modifications(h, att.ObjectProperties)
            end

            local meta = {
                created = h,
                attachedto = nil,
                bone = 0,
                x = 0.0, y = 0.0, z = 0.0,
                pitch = 0.0, yaw = 0.0, roll = 0.0,
                isped = (tostring(att.Type) == "1"),
                iscollisionproof = collisionProof,
                taskSequence = att.TaskSequence,
                ptfxLopAsset = att.PtfxLopAsset,
                ptfxLopEffect = att.PtfxLopEffect
            }

            if att.Attachment then
                meta.attachedto = safe_tonumber(att.Attachment.AttachedTo, nil) or att.Attachment.AttachedTo
                meta.bone = safe_tonumber(att.Attachment.BoneIndex) or 0
                meta.x = safe_tonumber(att.Attachment.X, 0.0)
                meta.y = safe_tonumber(att.Attachment.Y, 0.0)
                meta.z = safe_tonumber(att.Attachment.Z, 0.0)
                meta.pitch = safe_tonumber(att.Attachment.Pitch, 0.0)
                meta.roll = safe_tonumber(att.Attachment.Roll, 0.0)
                meta.yaw = safe_tonumber(att.Attachment.Yaw, 0.0)

                if att.AttachmentRaw then
                    if meta.x == 0.0 then meta.x = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "X"), 0.0) end
                    if meta.y == 0.0 then meta.y = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "Y"), 0.0) end
                    if meta.z == 0.0 then meta.z = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "Z"), 0.0) end
                    if meta.pitch == 0.0 then meta.pitch = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "Pitch"), 0.0) end
                    if meta.roll == 0.0 then meta.roll = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "Roll"), 0.0) end
                    if meta.yaw == 0.0 then meta.yaw = safe_tonumber(get_xml_element_content(att.AttachmentRaw, "Yaw"), 0.0) end
                end

                if meta.bone == 0 then meta.bone = -1 end
            end

            attachMeta[#attachMeta + 1] = meta
            ::continue::
        end

        for _, m in ipairs(attachMeta) do
            if m.attachedto then
                local parentHandle = parentHandleMap[safe_tonumber(m.attachedto)] or parentHandleMap[tostring(m.attachedto)]
                if parentHandle and parentHandle ~= 0 and m.created and m.created ~= 0 then
                    local vec3 = get_vec3()
                    if N.ATTACH_ENTITY_TO_ENTITY and vec3 then
                        local offset = vec3(m.x, m.y, m.z)
                        local rotation = vec3(m.pitch, m.roll, m.yaw)
                        local ok, err = pcall(N.ATTACH_ENTITY_TO_ENTITY,
                            m.created,
                            parentHandle,
                            m.bone,
                            offset,
                            rotation,
                            false,              -- bDetachWhenDead
                            false,              -- bDetachWhenRagdoll
                            not m.iscollisionproof, -- bActiveCollisions
                            m.isped,            -- bUseBasicAttachIfPed
                            2,                  -- RotOrder
                            true,               -- bAttachOffsetIsRelative
                            false               -- bMarkAsNoLongerNeededWhenDetached
                        )
                        if ok then
                            if N.PROCESS_ENTITY_ATTACHMENTS then
                                pcall(N.PROCESS_ENTITY_ATTACHMENTS, parentHandle)
                            end
                        end
                    end
                end
            end
        end

        for _, m in ipairs(attachMeta) do
            local h = m.created
            if h and h ~= 0 then
                if m.taskSequence then
                    apply_task_sequence_to_entity(h, m.taskSequence)
                end

                if m.ptfxLopAsset and m.ptfxLopEffect then
                    start_looped_ptfx_with_refresh(h, m.ptfxLopAsset, m.ptfxLopEffect, 1.0)
                end
            end
        end

        return created
    end

    -- -------------------------------------------------------------------------
    -- [Public API]
    -- -------------------------------------------------------------------------

    --- @param xmlContent string
    --- @param spawnCoords table|nil
    --- @return number
    --- @return table
    --- @return string|nil
    function M.menyoo_spawn_from_xml_string(xmlContent, spawnCoords)
        if not xmlContent or xmlContent == "" then
            return 0, {}
        end

        local modelHashStr = get_xml_element_content(xmlContent, "ModelHash")
        if not modelHashStr then
            return 0, {}
        end

        local modelHash = safe_tonumber(modelHashStr, nil)
        if not modelHash then
            return 0, {}
        end

        if not spawnCoords then
            if N.GET_ENTITY_COORDS and N.PLAYER_PED_ID then
                local ok, ped = pcall(N.PLAYER_PED_ID)
                if ok and ped and ped ~= 0 then
                    local ok2, coords = pcall(N.GET_ENTITY_COORDS, ped, true)
                    if ok2 and coords then
                        spawnCoords = { x = coords.x + 5.0, y = coords.y + 5.0, z = coords.z }
                    end
                end
            end
            if not spawnCoords then
                spawnCoords = { x = 0.0, y = 0.0, z = 0.0 }
            end
        end

        if M.menyoo_settings.spawn_plane_in_air then
            local isPlane = N.IS_THIS_MODEL_A_PLANE and N.IS_THIS_MODEL_A_PLANE(modelHash)
            local isHeli = N.IS_THIS_MODEL_A_HELI and N.IS_THIS_MODEL_A_HELI(modelHash)
            if isPlane or isHeli then
                spawnCoords = {
                    x = spawnCoords.x,
                    y = spawnCoords.y,
                    z = spawnCoords.z + 30.0
                }
            end
        end

        debug_log("menyoo_spawn: modelHashStr=" .. tostring(modelHashStr) .. ", modelHash=" .. tostring(modelHash), "DEBUG")

        local vehicleHandle, spawn_err = clickui_entity.spawn_vehicle(modelHash, spawnCoords, 0.0)

        if not vehicleHandle or vehicleHandle == 0 then
            debug_log("menyoo_spawn FAILED: modelHashStr=" .. tostring(modelHashStr) .. ", modelHash=" .. tostring(modelHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return 0, {}
        end

        -- Set vehicle heading to player's facing direction
        set_entity_to_player_heading(vehicleHandle)
        local parsedAttachments = parse_spooner_attachments(xmlContent)
        local parentHandleMap = {}
        local initialHandleVal = safe_tonumber(get_xml_element_content(xmlContent, "InitialHandle"), nil)
        if initialHandleVal then
            parentHandleMap[initialHandleVal] = vehicleHandle
        end

        local vehicleProps = parse_all_vehicle_properties(xmlContent)

        if VehicleCustomizer then
            if M.menyoo_settings.random_color then
                vehicleProps.Colours = vehicleProps.Colours or {}
                vehicleProps.Colours.IsPrimaryColourCustom = true
                vehicleProps.Colours.Cust1_R = math_random(0, 255)
                vehicleProps.Colours.Cust1_G = math_random(0, 255)
                vehicleProps.Colours.Cust1_B = math_random(0, 255)
                vehicleProps.Colours.IsSecondaryColourCustom = true
                vehicleProps.Colours.Cust2_R = math_random(0, 255)
                vehicleProps.Colours.Cust2_G = math_random(0, 255)
                vehicleProps.Colours.Cust2_B = math_random(0, 255)
            end

            if M.menyoo_settings.upgraded_vehicle then
                vehicleProps.Mods = {}
                for i = 0, 50 do vehicleProps.Mods[i] = {mod = 50} end
            end

            if M.menyoo_settings.random_livery and VehicleCustomizer then
                local count = VehicleCustomizer.get_livery_count(vehicleHandle)
                if count and count > 0 then
                    vehicleProps.Livery = math_random(0, count - 1)
                end
            end

            if M.menyoo_settings.vehicle_engine_on then
                vehicleProps.EngineOn = true
            end

            if VehicleCustomizer and VehicleCustomizer.apply_menyoo_mods then
                VehicleCustomizer.apply_menyoo_mods(vehicleHandle, vehicleProps)
            end
        end

        -- Apply entity options using encapsulation
        local opacityLevel = tonumber(get_xml_element_content(xmlContent, "OpacityLevel"))
        local isVisible = get_xml_element_content(xmlContent, "IsVisible")

        if clickui_entity then
            local options = {}
            if opacityLevel ~= nil then options.alpha = opacityLevel end
            if isVisible ~= nil then options.is_visible = to_boolean(isVisible) end
            clickui_entity.apply_entity_options(vehicleHandle, options)
        end

        if M.menyoo_settings.vehicle_god_mode and VehicleCustomizer then
            VehicleCustomizer.set_invincible(vehicleHandle, true)
        end

        if M.menyoo_settings.radio_off and VehicleCustomizer then
            VehicleCustomizer.set_radio_enabled(vehicleHandle, false)
        end

        local createdAttachments = {}

        if parsedAttachments and #parsedAttachments > 0 then
            createdAttachments = spawn_attachments(parsedAttachments, parentHandleMap, spawnCoords, M.menyoo_settings.disable_collision)

            if M.menyoo_settings.vehicle_god_mode and VehicleCustomizer then
                for _, h in ipairs(createdAttachments) do
                    VehicleCustomizer.set_invincible(h, true)
                end
            end
        end

        table_insert(state.menyoo_spawned_entities, {
            vehicle = vehicleHandle,
            attachments = createdAttachments
        })

        if M.menyoo_settings.in_vehicle then
            if util and util.yield then util.yield(200) end
            local PLAYER_PED = N.PLAYER_PED_ID
            local SET_INTO = N.SET_PED_INTO_VEHICLE
            if PLAYER_PED and SET_INTO then
                local ped = PLAYER_PED()
                if ped and ped ~= 0 then SET_INTO(ped, vehicleHandle, -1) end
            end
        end
        return vehicleHandle, createdAttachments
    end

    --- @param filePath string
    --- @param spawnCoords table|nil
    --- @return number
    --- @return table
    function M.menyoo_spawn_from_file(filePath, spawnCoords)
        local content = read_file_content(filePath)
        if not content then
            return 0, {}
        end
        return M.menyoo_spawn_from_xml_string(content, spawnCoords)
    end

    -- -------------------------------------------------------------------------
    -- [Outfit Spawning API]
    -- -------------------------------------------------------------------------

    --- Spawn outfit from XML content (OutfitPedData).
    --- @param xmlContent string
    --- @param opts table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.menyoo_spawn_outfit_from_xml_string(xmlContent, opts)
        if not xmlContent or xmlContent == "" then
            return nil, nil
        end

        if not string_find(xmlContent, "<OutfitPedData") then
            return nil, nil
        end

        if not N.PLAYER_PED_ID then
            return nil, nil
        end

        local playerPed = N.PLAYER_PED_ID()
        if not playerPed or playerPed == 0 then
            return nil, nil
        end

        opts = opts or {}

        if M.menyoo_outfit_settings.delete_old_outfit and not opts.is_preview then
            M.menyoo_delete_all_spawned_outfits()
        end

        -- Determine spawn mode from settings or opts
        local spawn_mode = opts.spawn_mode or M.menyoo_outfit_settings.spawn_mode or M.OUTFIT_SPAWN_MODE.APPLY_TO_PLAYER
        local attach_to_player = (spawn_mode == M.OUTFIT_SPAWN_MODE.APPLY_TO_PLAYER or spawn_mode == M.OUTFIT_SPAWN_MODE.CHANGE_PLAYER_MODEL)

        local spawnCoords = opts.spawn_coords
        local heading = 0.0
        if N.GET_ENTITY_HEADING then
            heading = N.GET_ENTITY_HEADING(playerPed) or 0.0
        end
        if not spawnCoords then
            -- Use native API to get front position (y = forward)
            if N.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS then
                local offset = 2.0
                local front = N.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(playerPed, scr_vec3(0, offset, 0))
                if front then
                    spawnCoords = {x = front.x, y = front.y, z = front.z}
                end
            end
            if not spawnCoords then
                spawnCoords = { x = 0.0, y = 0.0, z = 0.0 }
            end
        end

        local outfitData = parse_outfit_ped_data(xmlContent)
        if not outfitData or not outfitData.ModelHash then
            return nil, nil
        end

        local modelHash = safe_tonumber(outfitData.ModelHash, nil)
        if not modelHash then
            return nil, nil
        end

        debug_log("menyoo_spawn_outfit: ModelHash=" .. tostring(outfitData.ModelHash) .. ", modelHash=" .. tostring(modelHash), "DEBUG")

        -- BiggerScript style: Always spawn a new ped, then change player to it
        local spawnedPed, spawn_err = clickui_entity.spawn_ped(modelHash, spawnCoords, heading, 26)
        if not spawnedPed or spawnedPed == 0 then
            debug_log("menyoo_spawn_outfit FAILED: ModelHash=" .. tostring(outfitData.ModelHash) .. ", modelHash=" .. tostring(modelHash) .. ", err=" .. tostring(spawn_err), "ERROR")
            notify_spawn_error(spawn_err)
            return nil, nil
        end

        local targetPed = spawnedPed

        if outfitData.PedProperties then
            apply_ped_modifications(targetPed, outfitData.PedProperties, {})
        end

        local maxHealth = safe_tonumber(get_xml_element_content(xmlContent, "MaxHealth"), nil)
        if maxHealth and N.SET_PED_MAX_HEALTH then
            call_native(N.SET_PED_MAX_HEALTH, targetPed, maxHealth)
            call_native(N.SET_ENTITY_HEALTH, targetPed, maxHealth, 0, 0)
        end

        local health = safe_tonumber(get_xml_element_content(xmlContent, "Health"), nil)
        if health and N.SET_ENTITY_HEALTH then
            call_native(N.SET_ENTITY_HEALTH, targetPed, health, 0, 0)
        end

        local isVisible = get_xml_element_content(xmlContent, "IsVisible")
        local opacityLevel = safe_tonumber(get_xml_element_content(xmlContent, "OpacityLevel"), nil)
        local isInvincible = get_xml_element_content(xmlContent, "IsInvincible")
        local hasGravity = get_xml_element_content(xmlContent, "HasGravity")
        local frozenPos = get_xml_element_content(xmlContent, "FrozenPos")
        local isOnFire = get_xml_element_content(xmlContent, "IsOnFire")
        local lodDistance = safe_tonumber(get_xml_element_content(xmlContent, "LodDistance"), nil)

        -- Build options and apply using encapsulation
        if clickui_entity then
            local options = {}
            if isVisible ~= nil then options.is_visible = to_boolean(isVisible) end
            if opacityLevel ~= nil then options.alpha = opacityLevel end
            if isInvincible ~= nil then options.is_invincible = to_boolean(isInvincible) end
            if hasGravity ~= nil then options.has_gravity = to_boolean(hasGravity) end
            if not attach_to_player and frozenPos ~= nil then
                options.is_frozen = to_boolean(frozenPos)
            end
            if isOnFire ~= nil then options.is_on_fire = to_boolean(isOnFire) end
            if lodDistance ~= nil then options.lod_dist = lodDistance end

            options.is_bullet_proof = to_boolean(get_xml_element_content(xmlContent, "IsBulletProof"))
            options.is_fire_proof = to_boolean(get_xml_element_content(xmlContent, "IsFireProof"))
            options.is_explosion_proof = to_boolean(get_xml_element_content(xmlContent, "IsExplosionProof"))
            options.is_collision_proof = to_boolean(get_xml_element_content(xmlContent, "IsCollisionProof"))
            options.is_melee_proof = to_boolean(get_xml_element_content(xmlContent, "IsMeleeProof"))
            options.is_only_damaged_by_player = to_boolean(get_xml_element_content(xmlContent, "IsOnlyDamagedByPlayer"))

            clickui_entity.apply_entity_options(targetPed, options)
        end

        local parsedAttachments = parse_spooner_attachments(xmlContent)
        local createdAttachments = {}
        if parsedAttachments and #parsedAttachments > 0 then
            local parentHandleMap = {}
            local initialHandleVal = safe_tonumber(outfitData.InitialHandle, nil)
            if initialHandleVal ~= nil then
                parentHandleMap[initialHandleVal] = targetPed
                parentHandleMap[tostring(initialHandleVal)] = targetPed
            end
            createdAttachments = spawn_attachments(parsedAttachments, parentHandleMap, spawnCoords, M.menyoo_outfit_settings.disable_collision)

            -- Set each attachment invincible
            for _, ah in ipairs(createdAttachments) do
                if ah and ah ~= 0 then
                    clickui_entity.modify_entity_godmode(ah, true)
                end
            end
        end

        -- Configure spawned ped behavior
        clickui_entity.set_ped_keep_task(spawnedPed, true)
        clickui_entity.block_ped_events(spawnedPed, true)
        clickui_entity.modify_entity_godmode(spawnedPed, true)

        -- Change player to spawned ped if attach_to_player is true
        local old_player_ped = nil
        if attach_to_player and N.CHANGE_PLAYER_PED and N.PLAYER_ID then
            local pid = N.PLAYER_ID()
            if pid ~= nil then
                -- Save old player ped before changing (it will become a regular ped)
                old_player_ped = playerPed
                if util and util.yield then util.yield(0) end
                pcall(N.CHANGE_PLAYER_PED, pid, spawnedPed, true, true)
            end
        end

        table_insert(state.menyoo_spawned_outfits, {
            spawned_ped = spawnedPed,
            old_player_ped = old_player_ped,  -- The old player ped that became a regular ped
            attachments = createdAttachments,
            attached_to_player = attach_to_player,
            file_path = opts.file_path
        })

        return targetPed, createdAttachments
    end

    --- Spawn outfit from XML file.
    --- @param filePath string
    --- @param opts table|nil
    --- @return integer|nil
    --- @return table|nil
    function M.menyoo_spawn_outfit_from_file(filePath, opts)
        local content = read_file_content(filePath)
        if not content then
            return nil, nil
        end
        opts = opts or {}
        opts.file_path = filePath
        return M.menyoo_spawn_outfit_from_xml_string(content, opts)
    end

    --- Delete all spawned outfits.
    --- @return integer
    function M.menyoo_delete_all_spawned_outfits()
        local count = #state.menyoo_spawned_outfits
        if count == 0 then return 0 end

        local playerPed = N.PLAYER_PED_ID and N.PLAYER_PED_ID() or 0

        for _, outfit in ipairs(state.menyoo_spawned_outfits) do
            -- Delete attachments first (use delete_object which handles detach)
            if outfit.attachments and clickui_entity and clickui_entity.delete_object then
                for _, h in ipairs(outfit.attachments) do
                    if h and h ~= 0 then
                        clickui_entity.delete_object(h)
                    end
                end
            end
            -- Delete old player ped (the ped that was player before CHANGE_PLAYER_PED)
            if outfit.old_player_ped and outfit.old_player_ped ~= 0 then
                if not playerPed or outfit.old_player_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.old_player_ped)
                    end
                end
            end
            -- Delete spawned ped (skip if it's now the player)
            if outfit.spawned_ped and outfit.spawned_ped ~= 0 then
                if not playerPed or outfit.spawned_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.spawned_ped)
                    end
                end
            end
        end

        state.menyoo_spawned_outfits = {}
        return count
    end

    --- Get spawned outfit records.
    --- @return table
    function M.menyoo_get_spawned_outfits()
        return state.menyoo_spawned_outfits
    end

    --- Delete a single spawned outfit by index.
    --- @param index integer
    --- @return boolean success
    function M.menyoo_delete_outfit(index)
        if not index or index < 1 or index > #state.menyoo_spawned_outfits then
            return false
        end

        local playerPed = N.PLAYER_PED_ID and N.PLAYER_PED_ID() or 0
        local outfit = state.menyoo_spawned_outfits[index]

        if outfit then
            -- Delete attachments first
            if outfit.attachments and clickui_entity and clickui_entity.delete_object then
                for _, h in ipairs(outfit.attachments) do
                    if h and h ~= 0 then
                        clickui_entity.delete_object(h)
                    end
                end
            end
            -- Delete old player ped
            if outfit.old_player_ped and outfit.old_player_ped ~= 0 then
                if not playerPed or outfit.old_player_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.old_player_ped)
                    end
                end
            end
            -- Delete spawned ped (skip if it's now the player)
            if outfit.spawned_ped and outfit.spawned_ped ~= 0 then
                if not playerPed or outfit.spawned_ped ~= playerPed then
                    if clickui_entity and clickui_entity.delete_ped then
                        clickui_entity.delete_ped(outfit.spawned_ped)
                    end
                end
            end
        end

        table.remove(state.menyoo_spawned_outfits, index)
        return true
    end

    -- -------------------------------------------------------------------------
    -- [Global Marker Thread]
    -- -------------------------------------------------------------------------

    local function ensure_global_marker_thread()
        if state.menyoo_global_marker_thread then return end
        if not util or not util.create_thread then return end

        state.menyoo_global_marker_thread = util.create_thread(function()
            while true do
                if N.DRAW_MARKER then
                    for _, mapData in ipairs(state.menyoo_spawned_maps) do
                        local markers = mapData.markers
                        if markers then
                            for _, marker in ipairs(markers) do
                                local r = marker.Colour and marker.Colour.r or 255
                                local g = marker.Colour and marker.Colour.g or 255
                                local b = marker.Colour and marker.Colour.b or 255
                                local a = marker.Colour and marker.Colour.a or 255
                                pcall(N.DRAW_MARKER,
                                    marker.Type,
                                    marker.X or 0.0, marker.Y or 0.0, marker.Z or 0.0,
                                    0.0, 0.0, 0.0,
                                    marker.RotX or 0.0, marker.RotY or 0.0, marker.RotZ or 0.0,
                                    marker.Scale, marker.Scale, marker.Scale,
                                    r, g, b, a,
                                    false, false, 2, marker.RotateContinuously or false, nil, nil, false
                                )
                            end
                        end
                    end
                end
                if util.yield then util.yield(0) end
            end
        end)
    end

    --- @param xmlContent string
    --- @param spawnCoords table|nil
    --- @return table
    --- @return number
    --- @return string|nil
    function M.menyoo_spawn_map_from_xml_string(xmlContent, spawnCoords)
        if not xmlContent or xmlContent == "" then
            return {}, 0, "Empty content"
        end

        if not string_find(xmlContent, "<SpoonerPlacements") then
            return {}, 0, "Not a map file"
        end

        local placements, markers = parse_map_placements(xmlContent)
        if (not placements or #placements == 0) and (not markers or #markers == 0) then
            return {}, 0, "No placements or markers"
        end
        if M.menyoo_map_settings.delete_old_map then
            M.menyoo_delete_all_spawned_maps()
        end

        local refCoords = nil
        local refCoordsElement = get_xml_element(xmlContent, "ReferenceCoords")
        if refCoordsElement then
            refCoords = {
                x = safe_tonumber(get_xml_element_content(refCoordsElement, "X"), 0.0),
                y = safe_tonumber(get_xml_element_content(refCoordsElement, "Y"), 0.0),
                z = safe_tonumber(get_xml_element_content(refCoordsElement, "Z"), 0.0)
            }
        end

        local createdEntities = {}
        local handleMap = {}
        local spawnCount = 0

        for i, placement in ipairs(placements) do
            local model = placement.ModelHash or placement.HashName
            if not model then
                goto continue_placement
            end

            local entityCoords = { x = 0.0, y = 0.0, z = 0.0 }
            if placement.PositionRotation then
                entityCoords.x = placement.PositionRotation.X or 0.0
                entityCoords.y = placement.PositionRotation.Y or 0.0
                entityCoords.z = placement.PositionRotation.Z or 0.0
            end

            local entityHandle, entityType = create_by_type(model, placement.Type, entityCoords, placement.Dynamic)
            if not entityHandle or entityHandle == 0 then
                goto continue_placement
            end
            table_insert(createdEntities, { handle = entityHandle, type = entityType })
            spawnCount = spawnCount + 1

            if placement.InitialHandle then
                handleMap[placement.InitialHandle] = entityHandle
            end

            if N.SET_ENTITY_COORDS then
                pcall(N.SET_ENTITY_COORDS, entityHandle, entityCoords.x, entityCoords.y, entityCoords.z, false, false, false, true)
            end

            if placement.PositionRotation and N.SET_ENTITY_ROTATION then
                local rotX = placement.PositionRotation.Pitch or 0.0
                local rotY = placement.PositionRotation.Roll or 0.0
                local rotZ = placement.PositionRotation.Yaw or 0.0
                pcall(N.SET_ENTITY_ROTATION, entityHandle, rotX, rotY, rotZ, 2, true)
            end

            -- Build entity options
            if clickui_entity then
                local options = {}

                if placement.IsInvincible then
                    options.is_invincible = true
                end
                if placement.IsVisible ~= nil then
                    options.is_visible = to_boolean(placement.IsVisible)
                end
                if placement.OpacityLevel ~= nil then
                    options.alpha = safe_tonumber(placement.OpacityLevel, 255)
                end
                if placement.HasGravity ~= nil then
                    options.has_gravity = placement.HasGravity
                end

                -- Freeze logic: XML FrozenPos takes priority, nil uses global setting
                local should_freeze = placement.FrozenPos
                if should_freeze == nil then
                    should_freeze = M.menyoo_map_settings.spawn_frozen
                end
                if should_freeze then
                    options.is_frozen = true
                end

                if placement.IsOnFire then
                    options.is_on_fire = true
                end

                -- Proofs
                if M.menyoo_map_settings.apply_proofs then
                    options.is_bullet_proof = placement.IsBulletProof or false
                    options.is_fire_proof = placement.IsFireProof or false
                    options.is_explosion_proof = placement.IsExplosionProof or false
                    options.is_collision_proof = placement.IsCollisionProof or false
                    options.is_melee_proof = placement.IsMeleeProof or false
                end

                -- Disable collision if IsCollisionProof is set
                if placement.IsCollisionProof then
                    options.has_collision = false
                end

                -- IsOnlyDamagedByPlayer
                if placement.IsOnlyDamagedByPlayer then
                    options.is_only_damaged_by_player = true
                end

                -- User setting override
                if M.menyoo_map_settings.entity_god_mode then
                    options.is_invincible = true
                end

                -- Health/LOD settings
                if placement.Health ~= nil then
                    options.health = safe_tonumber(placement.Health, 1000)
                end
                if placement.MaxHealth ~= nil then
                    options.max_health = safe_tonumber(placement.MaxHealth, 1000)
                end
                if placement.LodDistance ~= nil then
                    options.lod_dist = safe_tonumber(placement.LodDistance, nil)
                end

                clickui_entity.apply_entity_options(entityHandle, options)
            end

            if placement.ObjectProperties then
                local textureVar = placement.ObjectProperties.TextureVariation
                if textureVar and N.SET_OBJECT_TINT_INDEX then
                    local texture = safe_tonumber(textureVar, 0)
                    pcall(N.SET_OBJECT_TINT_INDEX, entityHandle, texture)
                end
            end

            -- PED property handling (using unified apply_ped_modifications)
            if placement.PedProperties and tostring(placement.Type) == "1" then
                apply_ped_modifications(entityHandle, placement.PedProperties, handleMap)
            end

            -- Vehicle property handling (colors, mods, neons, etc.)
            if placement.VehicleProperties and tostring(placement.Type) == "2" then
                apply_vehicle_properties(entityHandle, placement.VehicleProperties)
            end

            placement._handle = entityHandle

            ::continue_placement::
        end

        for _, placement in ipairs(placements) do
            if placement._handle and placement.Attachment and placement.Attachment.isAttached then
                local childHandle = placement._handle
                local parentInitHandle = placement.Attachment.AttachedTo
                local parentHandle = handleMap[parentInitHandle]

                if parentHandle and parentHandle ~= 0 and childHandle ~= 0 then
                    local bone = placement.Attachment.BoneIndex or -1
                    local x = placement.Attachment.X or 0.0
                    local y = placement.Attachment.Y or 0.0
                    local z = placement.Attachment.Z or 0.0
                    local pitch = placement.Attachment.Pitch or 0.0
                    local roll = placement.Attachment.Roll or 0.0
                    local yaw = placement.Attachment.Yaw or 0.0
                    local vec3 = get_vec3()
                    if N.ATTACH_ENTITY_TO_ENTITY and vec3 then
                        local offset = vec3(x, y, z)
                        local rotation = vec3(pitch, roll, yaw)
                        pcall(N.ATTACH_ENTITY_TO_ENTITY,
                            childHandle, parentHandle, bone,
                            offset, rotation,
                            false, false, not placement.IsCollisionProof,
                            false, 2, true, false
                        )
                        if N.PROCESS_ENTITY_ATTACHMENTS then
                            pcall(N.PROCESS_ENTITY_ATTACHMENTS, parentHandle)
                        end
                    end
                end
            end
        end

        if refCoords and M.menyoo_map_settings.teleport_to_map then
            if N.PLAYER_PED_ID and N.SET_ENTITY_COORDS then
                local ok, ped = pcall(N.PLAYER_PED_ID)
                if ok and ped and ped ~= 0 then
                    pcall(N.SET_ENTITY_COORDS, ped, refCoords.x, refCoords.y, refCoords.z, false, false, false, true)
                end
            end
        end

        if markers and #markers > 0 then
            ensure_global_marker_thread()
        end

        if spawnCount > 0 or (markers and #markers > 0) then
            local mapData = {
                entities = createdEntities,
                markers = markers,
                refCoords = refCoords
            }
            table_insert(state.menyoo_spawned_maps, mapData)
        end

        return createdEntities, spawnCount, nil
    end

    --- @param filePath string
    --- @param spawnCoords table|nil
    --- @return table
    --- @return number
    --- @return string|nil
    function M.menyoo_spawn_map_from_file(filePath, spawnCoords)
        local content = read_file_content(filePath)
        if not content then
            return {}, 0, "Failed to read file"
        end
        local createdEntities, spawnCount, err = M.menyoo_spawn_map_from_xml_string(content, spawnCoords)
        -- Store file_path in the last spawned map entry
        if spawnCount > 0 and #state.menyoo_spawned_maps > 0 then
            state.menyoo_spawned_maps[#state.menyoo_spawned_maps].file_path = filePath
        end
        return createdEntities, spawnCount, err
    end

    --- Delete a single Menyoo map by index
    --- @param idx integer
    --- @return boolean
    function M.menyoo_delete_map(idx)
        local mapData = state.menyoo_spawned_maps[idx]
        if not mapData then return false end

        local remove_fn = clickui_entity and clickui_entity.hard_remove_entity
        if mapData.entities and remove_fn then
            for _, entData in ipairs(mapData.entities) do
                local h = entData.handle
                if h and h ~= 0 then
                    remove_fn(h)
                end
            end
        end

        table.remove(state.menyoo_spawned_maps, idx)
        return true
    end

    function M.menyoo_delete_all_spawned_maps()
        local deleted_count = 0
        local remove_fn = clickui_entity and clickui_entity.hard_remove_entity

        for _, mapData in ipairs(state.menyoo_spawned_maps) do
            if mapData.entities and remove_fn then
                for _, entData in ipairs(mapData.entities) do
                    local h = entData.handle
                    if h and h ~= 0 then
                        remove_fn(h)
                        deleted_count = deleted_count + 1
                    end
                end
            end
        end

        state.menyoo_spawned_maps = {}

        -- 清理 marker 渲染线程
        if state.menyoo_global_marker_thread then
            if util and util.remove_thread then
                pcall(util.remove_thread, state.menyoo_global_marker_thread)
            end
            state.menyoo_global_marker_thread = nil
        end

        return deleted_count
    end

    --- @return table
    function M.menyoo_get_spawned_maps()
        return state.menyoo_spawned_maps
    end

    function M.menyoo_delete_all_spawned()
        stop_all_ptfx_loops()

        local remove_fn = clickui_entity and clickui_entity.hard_remove_entity
        if not remove_fn then
            state.menyoo_spawned_entities = {}
            return
        end

        for _, data in ipairs(state.menyoo_spawned_entities) do
            if data.attachments then
                for _, h in ipairs(data.attachments) do
                    if h and h ~= 0 then remove_fn(h) end
                end
            end
            if data.vehicle and data.vehicle ~= 0 then
                remove_fn(data.vehicle)
            end
        end

        state.menyoo_spawned_entities = {}
    end

    --- @return table
    function M.menyoo_get_spawned_entities()
        return state.menyoo_spawned_entities
    end

    M.parse_spooner_attachments = parse_spooner_attachments
    M.parse_map_placements = parse_map_placements
    M.parse_vehicle_colors = parse_vehicle_colors
    M.parse_vehicle_mods = parse_vehicle_mods
    M.parse_vehicle_neons = parse_vehicle_neons
    M.get_xml_element = get_xml_element
    M.get_xml_element_content = get_xml_element_content
    M.safe_tonumber = safe_tonumber
    M.to_boolean = to_boolean
    M.trim = trim
    M.stop_all_ptfx_loops = stop_all_ptfx_loops

return M
