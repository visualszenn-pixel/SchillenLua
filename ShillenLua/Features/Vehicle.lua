-- -------------------------------------------------------------------------
-- ShillenLua - Features/Vehicle.lua
-- Vehicle features (boost, godmode, repair, lights, upgrades)
-- Exactly matching original ShillenLua.lua implementation
-- -------------------------------------------------------------------------

local Vehicle = {}

local state = require("ShillenLua.UI.state")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")

-- Shorthand for translations
local function t(key, default)
    return locale.t(key, default)
end

-- =========================================================================
-- Vehicle State
-- =========================================================================

local vehicle_state = {
    boostEnabled = false,
    boostStrength = 50,
    godmodeEnabled = false,
    godmodeVehicles = {},
    rainbowVehicles = {},
    rainbowColorIndex = 0,
    -- Drift Assist: Hold SHIFT to drift, F3 cycles 0% / 25% / 50%
    driftAssistEnabled = false,
    driftModeIndex = 1  -- 1=0%, 2=25%, 3=50%
}

-- =========================================================================
-- Xenon and Neon Presets (exactly from original)
-- =========================================================================

-- Xenon Headlights presets
local xenon_presets = {
    "Default",
    "White",
    "Blue",
    "Electric Blue",
    "Mint Green",
    "Lime Green",
    "Yellow",
    "Golden",
    "Orange",
    "Red",
    "Pony Pink",
    "Hot Pink",
    "Purple",
    "Blacklight"
}

-- Xenon Headlights color IDs
local xenon_color_ids = {
    -1,  -- Default
    0,   -- White
    1,   -- Blue
    2,   -- Electric Blue
    3,   -- Mint Green
    4,   -- Lime Green
    5,   -- Yellow
    6,   -- Golden
    7,   -- Orange
    8,   -- Red
    9,   -- Pony Pink
    10,  -- Hot Pink
    11,  -- Purple
    12   -- Blacklight
}

-- Neon Lights presets
local neon_presets = {
    "None",
    "White",
    "Blue",
    "Electric Blue",
    "Mint Green",
    "Lime Green",
    "Yellow",
    "Golden",
    "Orange",
    "Red",
    "Pink",
    "Hot Pink",
    "Purple"
}

-- Neon Lights RGB values
local neon_colors = {
    nil,                           -- None
    {r = 255, g = 255, b = 255},   -- White
    {r = 0, g = 0, b = 255},       -- Blue
    {r = 0, g = 150, b = 255},     -- Electric Blue
    {r = 0, g = 255, b = 140},     -- Mint Green
    {r = 0, g = 255, b = 0},       -- Lime Green
    {r = 255, g = 255, b = 0},     -- Yellow
    {r = 255, g = 200, b = 0},     -- Golden
    {r = 255, g = 100, b = 0},     -- Orange
    {r = 255, g = 0, b = 0},       -- Red
    {r = 255, g = 0, b = 255},     -- Pink
    {r = 255, g = 50, b = 150},    -- Hot Pink
    {r = 150, g = 0, b = 255}      -- Purple
}

-- =========================================================================
-- Helper Functions
-- =========================================================================

local function get_player_ped()
    local ped = nil
    if players and players.me then
        local player = players.me()
        if player then ped = player.ped end
    end
    if not ped or ped == 0 then
        if invoker and invoker.call then
            local result = invoker.call(0xD80958FC74E988A6) -- PLAYER_PED_ID
            if result and result.int then ped = result.int end
        end
    end
    return ped
end

local function get_current_vehicle()
    local ped = get_player_ped()
    if not ped or ped == 0 then return nil end
    
    if not invoker or not invoker.call then return nil end
    
    local vehicle_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
    if vehicle_result and vehicle_result.int and vehicle_result.int ~= 0 then
        local vehicle = vehicle_result.int
        local exists = invoker.call(0x7239B21A38F536BA, vehicle) -- DOES_ENTITY_EXIST
        if exists and exists.bool then
            return vehicle
        end
    end
    return nil
end

-- =========================================================================
-- Drift Assist: 1:1 like HS2D.lua (util.create_job + native API)
-- =========================================================================
local INPUT_GROUP = 0
local KEY_F3 = 170
local KEY_SHIFT = 21
local cycleMs = 180

local lastVeh = 0
local gripApplied = false
local driftJobStarted = false

local function startDriftJob()
    if driftJobStarted then return end
    
    -- 1:1 HS2D.lua: grab native the same way
    local native = native
    if not native then
        local ok, n = pcall(require, "natives")
        if ok then native = n end
    end
    if not native or not util or not util.create_job or not util.yield then
        return
    end
    
    driftJobStarted = true
    
    -- 1:1 HS2D.lua: helper functions
    local function getPed()
        if native.player_ped_id then
            return native.player_ped_id()
        end
        if native.player_id and native.get_player_ped then
            return native.get_player_ped(native.player_id())
        end
        return 0
    end
    
    local function setGrip(vehicle, state)
        native.set_vehicle_reduce_grip(vehicle, state)
        gripApplied = state
    end
    
    local function currentPct()
        local idx = vehicle_state.driftModeIndex or 1
        if idx == 1 then return 0 end
        if idx == 2 then return 25 end
        if idx == 3 then return 50 end
        return 0
    end
    
    -- 1:1 HS2D.lua: main job loop
    util.create_job(function()
        while true do
            util.yield(0)
            
            -- Menu toggle check (difference from HS2D: we check vehicle_state.driftAssistEnabled)
            if not vehicle_state.driftAssistEnabled then
                if gripApplied and lastVeh ~= 0 then
                    setGrip(lastVeh, false)
                end
                gripApplied = false
                lastVeh = 0
                goto continue
            end
            
            -- Press F3 to cycle modes (1:1 HS2D)
            if native.is_control_just_pressed(INPUT_GROUP, KEY_F3) then
                vehicle_state.driftModeIndex = (vehicle_state.driftModeIndex or 1) + 1
                if vehicle_state.driftModeIndex > 3 then vehicle_state.driftModeIndex = 1 end
                
                if gripApplied and lastVeh ~= 0 then
                    setGrip(lastVeh, false)
                end
            end
            
            local ped = getPed()
            if not ped or ped == 0 then
                goto continue
            end
            
            -- If not in vehicle, cleanup (1:1 HS2D)
            if not native.is_ped_in_any_vehicle(ped, false) then
                if gripApplied and lastVeh ~= 0 then
                    setGrip(lastVeh, false)
                end
                gripApplied = false
                lastVeh = 0
                goto continue
            end
            
            local veh = native.get_vehicle_ped_is_in(ped, false)
            if not veh or veh == 0 then
                goto continue
            end
            
            -- If vehicle changed, reset old one (1:1 HS2D)
            if veh ~= lastVeh then
                if lastVeh ~= 0 and gripApplied then
                    setGrip(lastVeh, false)
                end
                gripApplied = false
                lastVeh = veh
            end
            
            local pct = currentPct()
            
            -- Only apply while holding SHIFT (1:1 HS2D)
            local holdingShift = native.is_control_pressed(INPUT_GROUP, KEY_SHIFT)
            if not holdingShift then
                if gripApplied then
                    setGrip(veh, false)
                end
                goto continue
            end
            
            -- 0% mode: full loose while SHIFT held (1:1 HS2D)
            if pct == 0 then
                if not gripApplied then
                    setGrip(veh, true)
                end
                goto continue
            end
            
            -- 25% / 50%: duty-cycle loose grip for partial traction (1:1 HS2D)
            local looseDuty = 1.0 - (pct / 100.0)
            local timer = native.get_game_timer()
            local t = timer % cycleMs
            local onWindow = (t < (cycleMs * looseDuty))
            
            if onWindow and not gripApplied then
                setGrip(veh, true)
            elseif (not onWindow) and gripApplied then
                setGrip(veh, false)
            end
            
            ::continue::
        end
    end)
end

-- =========================================================================
-- Vehicle Functions
-- =========================================================================

local function repair_vehicle()
    local vehicle = get_current_vehicle()
    if vehicle then
        invoker.call(0x115722B1B9C14C1C, vehicle) -- SET_VEHICLE_FIXED
        if notify then notify.push("Vehicle Settings", "Vehicle Repaired", 2000) end
    else
        if notify then notify.push("Vehicle Settings", "Not in Vehicle", 2000) end
    end
end

local function apply_max_vehicle_upgrades(vehicle)
    if not vehicle or vehicle == 0 then return end
    if not invoker or not invoker.call then return end
    
    -- Set mod kit
    invoker.call(0x1F2AA07F00B3217A, vehicle, 0) -- SET_VEHICLE_MOD_KIT
    util.yield(50)
    
    local modTypes = {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 38, 39, 40, 41, 42, 43, 44, 45, 46, 48}
    
    for _, modType in ipairs(modTypes) do
        if modType == 18 then
            -- Turbo (toggle mod)
            invoker.call(0x2A1F4F37F95BAD08, vehicle, modType, true) -- TOGGLE_VEHICLE_MOD
        else
            local numMods = invoker.call(0xE38E9162A2500646, vehicle, modType) -- GET_NUM_VEHICLE_MODS
            if numMods and numMods.int and numMods.int > 0 then
                invoker.call(0x6AF0636DDEDCB6DD, vehicle, modType, numMods.int - 1, false) -- SET_VEHICLE_MOD
            end
        end
        util.yield(20)
    end
    
    -- Enable neon lights on all sides
    for i = 0, 3 do
        invoker.call(0x2AA720E4287BF269, vehicle, i, true) -- SET_VEHICLE_NEON_ENABLED
    end
    
    util.yield(100)
    invoker.call(0x1F2AA07F00B3217A, vehicle, 0) -- SET_VEHICLE_MOD_KIT
    util.yield(50)
    
    -- Re-apply critical upgrades
    for i = 1, 3 do
        local engineMods = invoker.call(0xE38E9162A2500646, vehicle, 11) -- GET_NUM_VEHICLE_MODS (engine)
        if engineMods and engineMods.int and engineMods.int > 0 then
            invoker.call(0x6AF0636DDEDCB6DD, vehicle, 11, engineMods.int - 1, false) -- SET_VEHICLE_MOD
        end
        util.yield(20)
    end
    
    local brakeMods = invoker.call(0xE38E9162A2500646, vehicle, 12) -- GET_NUM_VEHICLE_MODS (brakes)
    if brakeMods and brakeMods.int and brakeMods.int > 0 then
        invoker.call(0x6AF0636DDEDCB6DD, vehicle, 12, brakeMods.int - 1, false) -- SET_VEHICLE_MOD
    end
    
    local transMods = invoker.call(0xE38E9162A2500646, vehicle, 13) -- GET_NUM_VEHICLE_MODS (transmission)
    if transMods and transMods.int and transMods.int > 0 then
        invoker.call(0x6AF0636DDEDCB6DD, vehicle, 13, transMods.int - 1, false) -- SET_VEHICLE_MOD
    end
    
    local suspMods = invoker.call(0xE38E9162A2500646, vehicle, 15) -- GET_NUM_VEHICLE_MODS (suspension)
    if suspMods and suspMods.int and suspMods.int > 0 then
        invoker.call(0x6AF0636DDEDCB6DD, vehicle, 15, suspMods.int - 1, false) -- SET_VEHICLE_MOD
    end
    
    local armorMods = invoker.call(0xE38E9162A2500646, vehicle, 16) -- GET_NUM_VEHICLE_MODS (armor)
    if armorMods and armorMods.int and armorMods.int > 0 then
        invoker.call(0x6AF0636DDEDCB6DD, vehicle, 16, armorMods.int - 1, false) -- SET_VEHICLE_MOD
    end
    
    -- Enable turbo multiple times
    for i = 1, 3 do
        invoker.call(0x2A1F4F37F95BAD08, vehicle, 18, true) -- TOGGLE_VEHICLE_MOD (turbo)
        util.yield(20)
    end
    
    -- Set vehicle color to blue
    invoker.call(0x7141766F91D15BEA, vehicle, 0, 100, 255) -- SET_VEHICLE_CUSTOM_PRIMARY_COLOUR
    invoker.call(0x36CED73BFED89754, vehicle, 0, 100, 255) -- SET_VEHICLE_CUSTOM_SECONDARY_COLOUR
    
    -- Set neon color to blue
    invoker.call(0x8E0A582209A62695, vehicle, 0, 100, 255) -- SET_VEHICLE_NEON_COLOUR
    
    -- Set number plate
    invoker.call(0x95A88F0B409CDA47, vehicle, "Shillen") -- SET_VEHICLE_NUMBER_PLATE_TEXT
    
    util.yield(50)
end

local function max_upgrade_vehicle()
    local vehicle = get_current_vehicle()
    if vehicle then
        apply_max_vehicle_upgrades(vehicle)
        if notify then notify.push("Vehicle Settings", "Vehicle Max Upgraded", 2000) end
    else
        if notify then notify.push("Vehicle Settings", "Not in Vehicle", 2000) end
    end
end

-- =========================================================================
-- Lights Functions (exactly like original)
-- =========================================================================

local function set_xenon_headlights(index)
    local vehicle = get_current_vehicle()
    if not vehicle then
        if notify then notify.push("Lights", "Please enter a vehicle first", 2000) end
        return
    end
    
    local color_id = xenon_color_ids[index]
    if color_id == -1 then
        -- Default - disable xenon
        invoker.call(0x2A1F4F37F95BAD08, vehicle, 22, false) -- TOGGLE_VEHICLE_MOD (22 = XENON, false = disable)
        if notify then notify.push("Lights", "Xenon Headlights: Default", 2000) end
    else
        -- Enable xenon and set color
        invoker.call(0x2A1F4F37F95BAD08, vehicle, 22, true) -- TOGGLE_VEHICLE_MOD (22 = XENON, true = enable)
        invoker.call(0xE41033B25D003A07, vehicle, color_id) -- SET_VEHICLE_XENON_LIGHTS_COLOUR
        if notify then notify.push("Lights", "Xenon Headlights: " .. xenon_presets[index], 2000) end
    end
end

local function set_neon_lights(index)
    local vehicle = get_current_vehicle()
    if not vehicle then
        if notify then notify.push("Lights", "Please enter a vehicle first", 2000) end
        return
    end
    
    local color = neon_colors[index]
    if color == nil then
        -- None - disable all neons
        for i = 0, 3 do
            invoker.call(0x2AA720E4287BF269, vehicle, i, false) -- SET_VEHICLE_NEON_ENABLED (false = disable)
        end
        if notify then notify.push("Lights", "Neon Lights: Disabled", 2000) end
    else
        -- Set neon color and enable all neons
        invoker.call(0x8E0A582209A62695, vehicle, color.r, color.g, color.b) -- SET_VEHICLE_NEON_COLOUR
        for i = 0, 3 do
            invoker.call(0x2AA720E4287BF269, vehicle, i, true) -- SET_VEHICLE_NEON_ENABLED (true = enable)
        end
        if notify then notify.push("Lights", "Neon Lights: " .. neon_presets[index], 2000) end
    end
end

-- =========================================================================
-- BUILD UI
-- =========================================================================

function Vehicle.build_ui(ui)
    local vehicleTab = ui.tab("vehicle", t("tabs.vehicle", "Vehicle"), "ShillenLua/Icons/world.png")
    
    -- Boost Group
    local gBoost = ui.group(vehicleTab, t("vehicle.boost", "Boost"))
    ui.toggle(gBoost, "vehicle_boost", t("vehicle.boost_press_e", "Boost (Press E)"), vehicle_state.boostEnabled, function(val)
        vehicle_state.boostEnabled = val
        if notify then notify.push(t("tabs.vehicle", "Vehicle"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 2000) end
    end)
    ui.slider(gBoost, "boost_strength", t("vehicle.boost_strength", "Boost Strength"), 0, 100, 50, function(val)
        vehicle_state.boostStrength = math.floor(val)
    end, nil, 1)
    
    -- Vehicle Settings Group
    local gSettings = ui.group(vehicleTab, t("groups.vehicle_options", "Vehicle Settings"))
    ui.button(gSettings, "repair_vehicle", t("vehicle.repair", "Repair Vehicle"), function() repair_vehicle() end)
    ui.button(gSettings, "max_upgrade", t("vehicle.max_upgrade", "Max Upgrade"), function() max_upgrade_vehicle() end)
    ui.toggle(gSettings, "vehicle_godmode", t("vehicle.godmode", "Godmode"), vehicle_state.godmodeEnabled, function(val)
        vehicle_state.godmodeEnabled = val
        if val then
            if notify then notify.push(t("groups.vehicle_options", "Vehicle Settings"), t("common.enabled", "Enabled"), 2000) end
        else
            -- Disable godmode on all tracked vehicles
            for vehicle, _ in pairs(vehicle_state.godmodeVehicles) do
                local exists = invoker.call(0x7239B21A38F536BA, vehicle) -- DOES_ENTITY_EXIST
                if exists and exists.bool then
                    invoker.call(0x3882114BDE571AD4, vehicle, false) -- SET_ENTITY_INVINCIBLE
                    invoker.call(0x4C7028F78FFD3681, vehicle, true) -- SET_ENTITY_CAN_BE_DAMAGED
                    invoker.call(0x71B0892EC081D60A, vehicle, true) -- SET_VEHICLE_CAN_BE_VISIBLY_DAMAGED
                end
            end
            vehicle_state.godmodeVehicles = {}
            if notify then notify.push(t("groups.vehicle_options", "Vehicle Settings"), t("common.disabled", "Disabled"), 2000) end
        end
    end)
    
    -- Drift Assist: Hold SHIFT to drift, F3 cycles 0% / 25% / 50%
    local gDrift = ui.group(vehicleTab, t("vehicle.drift_assist", "Drift Assist"))
    ui.toggle(gDrift, "drift_assist", t("vehicle.drift_assist_toggle", "Hold Shift to Drift"), vehicle_state.driftAssistEnabled, function(val)
        vehicle_state.driftAssistEnabled = val
        -- Start drift job if not started yet (1:1 HS2D: job runs forever, toggle just controls whether it applies grip)
        if val then
            startDriftJob()
        end
    end, t("vehicle.drift_assist_toggle_desc", "When on: hold SHIFT to reduce grip (drift). Press F3 to cycle traction 0% / 25% / 50%."))
    local drift_mode_options = { "0%", "25%", "50%" }
    ui.dropdown(gDrift, "drift_mode", t("vehicle.drift_traction_mode", "Traction Mode"), drift_mode_options, vehicle_state.driftModeIndex, function(selected_option)
        for i, opt in ipairs(drift_mode_options) do
            if opt == selected_option then
                vehicle_state.driftModeIndex = i
                break
            end
        end
    end)

    -- Lights Group (exactly like original)
    local gLights = ui.group(vehicleTab, t("vehicle.lights", "Lights"))
    
    -- Xenon Headlights dropdown
    ui.dropdown(gLights, "vehicle_xenon_headlights", t("vehicle.xenon_lights", "Xenon Headlights"), xenon_presets, 1, function(opt)
        -- Find the index of the selected option
        local index = 1
        for i, name in ipairs(xenon_presets) do
            if name == opt then
                index = i
                break
            end
        end
        set_xenon_headlights(index)
    end)
    
    -- Neon Lights dropdown
    ui.dropdown(gLights, "vehicle_neon_lights", t("vehicle.neon_lights", "Neon Lights"), neon_presets, 1, function(opt)
        -- Find the index of the selected option
        local index = 1
        for i, name in ipairs(neon_presets) do
            if name == opt then
                index = i
                break
            end
        end
        set_neon_lights(index)
    end)
    
    return vehicleTab
end

-- =========================================================================
-- ON TICK
-- =========================================================================

function Vehicle.on_tick()
    -- Boost functionality
    if vehicle_state.boostEnabled then
        pcall(function()
            local ped = get_player_ped()
            if not ped or ped == 0 then return end
            
            local vehicle_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
            if not vehicle_result or not vehicle_result.int or vehicle_result.int == 0 then return end
            
            local vehicle = vehicle_result.int
            local exists = invoker.call(0x7239B21A38F536BA, vehicle) -- DOES_ENTITY_EXIST
            if not exists or not exists.bool then return end
            
            -- Check if player is driver
            local seat_result = invoker.call(0xBB40DD2270B65366, vehicle, -1, false) -- GET_PED_IN_VEHICLE_SEAT
            if not seat_result or seat_result.int ~= ped then return end
            
            -- Check for E key press
            local e_pressed = false
            if input and input.key then
                local e_key = input.key(69) -- E key
                if e_key and e_key.just_pressed then
                    e_pressed = true
                end
            end
            
            -- Fallback to control check (but avoid F key)
            if not e_pressed then
                local e_control = invoker.call(0x580417101DDB492F, 0, 38) -- IS_CONTROL_JUST_PRESSED (38 = E)
                -- Check that F key is not pressed
                local f_key_pressed = false
                if input and input.key then
                    local f_key = input.key(70) -- F key
                    if f_key and f_key.pressed then f_key_pressed = true end
                end
                local f_control = invoker.call(0x580417101DDB492F, 0, 51) -- IS_CONTROL_JUST_PRESSED (51 = F)
                if f_control and f_control.bool then f_key_pressed = true end
                
                if e_control and e_control.bool and not f_key_pressed then
                    e_pressed = true
                end
            end
            
            if e_pressed then
                local speed_result = invoker.call(0xD5037BA82E12416F, vehicle) -- GET_ENTITY_SPEED
                local current_speed = (speed_result and speed_result.float) or 0.0
                local boost_force = (vehicle_state.boostStrength / 100.0) * 100.0
                local boost_speed = math.min(current_speed + boost_force, 200.0)
                invoker.call(0xAB54A438726D25D5, vehicle, boost_speed) -- SET_VEHICLE_FORWARD_SPEED
                if notify then notify.push("Boost", "Boost Applied!", 500) end
            end
        end)
    end

    -- Godmode for vehicles
    if vehicle_state.godmodeEnabled then
        pcall(function()
            local ped = get_player_ped()
            if not ped or ped == 0 then return end
            
            local vehicle_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
            if vehicle_result and vehicle_result.int and vehicle_result.int ~= 0 then
                local vehicle = vehicle_result.int
                local exists = invoker.call(0x7239B21A38F536BA, vehicle) -- DOES_ENTITY_EXIST
                if exists and exists.bool then
                    invoker.call(0x3882114BDE571AD4, vehicle, true) -- SET_ENTITY_INVINCIBLE
                    invoker.call(0x4C7028F78FFD3681, vehicle, false) -- SET_ENTITY_CAN_BE_DAMAGED
                    invoker.call(0x71B0892EC081D60A, vehicle, false) -- SET_VEHICLE_CAN_BE_VISIBLY_DAMAGED
                    vehicle_state.godmodeVehicles[vehicle] = true
                end
            end
        end)
    end
    
    -- Rainbow vehicles
    if #vehicle_state.rainbowVehicles > 0 then
        vehicle_state.rainbowColorIndex = (vehicle_state.rainbowColorIndex + 1) % 360
        local hue = vehicle_state.rainbowColorIndex
        local h = hue / 60
        local c = 1.0
        local x = c * (1 - math.abs((h % 2) - 1))
        local r, g, b = 0, 0, 0
        if h < 1 then r, g, b = c, x, 0
        elseif h < 2 then r, g, b = x, c, 0
        elseif h < 3 then r, g, b = 0, c, x
        elseif h < 4 then r, g, b = 0, x, c
        elseif h < 5 then r, g, b = x, 0, c
        else r, g, b = c, 0, x end
        local red = math.floor(r * 255)
        local green = math.floor(g * 255)
        local blue = math.floor(b * 255)
        
        for i = #vehicle_state.rainbowVehicles, 1, -1 do
            local veh = vehicle_state.rainbowVehicles[i]
            if veh and veh ~= 0 then
                local exists = invoker.call(0x7239B21A38F536BA, veh) -- DOES_ENTITY_EXIST
                if exists and exists.bool then
                    invoker.call(0x7141766F91D15BEA, veh, red, green, blue) -- SET_VEHICLE_CUSTOM_PRIMARY_COLOUR
                    invoker.call(0x36CED73BFED89754, veh, red, green, blue) -- SET_VEHICLE_CUSTOM_SECONDARY_COLOUR
                    invoker.call(0x8E0A582209A62695, veh, red, green, blue) -- SET_VEHICLE_NEON_COLOUR
                else
                    table.remove(vehicle_state.rainbowVehicles, i)
                end
            else
                table.remove(vehicle_state.rainbowVehicles, i)
            end
        end
    end
end

-- Expose for spawner
Vehicle.apply_max_upgrades = apply_max_vehicle_upgrades
Vehicle.add_rainbow_vehicle = function(veh) table.insert(vehicle_state.rainbowVehicles, veh) end
Vehicle.state = vehicle_state

-- Start drift job at module load (1:1 HS2D.lua: job runs forever, toggle controls whether grip is applied)
startDriftJob()

return Vehicle
