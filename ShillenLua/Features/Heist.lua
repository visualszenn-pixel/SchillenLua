local Heist = {}

local state = require("ShillenLua.UI.state")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")

local function t(key, default)
    return locale.t(key, default)
end

local MPGlobal = 1574927

local CasinoGlobals = {
    Host = 1975557, P2 = 1975558, P3 = 1975559, P4 = 1975560,
    ReadyBase = 1977593
}

local CayoGlobals = {
    Host = 1980923, P2 = 1980924, P3 = 1980925, P4 = 1980926,
    ReadyBase = 1981147
}

local CayoReady = {
    PLAYER1 = 1981156, PLAYER2 = 1981184, PLAYER3 = 1981211, PLAYER4 = 1981238
}

local ApartmentGlobals = {
    ReadyBase = 2658294,
    Ready = { PLAYER1 = 2658565, PLAYER2 = 2659033, PLAYER3 = 2659501, PLAYER4 = 2659969 },
    Board = 1936048
}

local CutsValues = { host = 100, player2 = 0, player3 = 0, player4 = 0 }
local CayoCutsValues = { host = 100, player2 = 100, player3 = 100, player4 = 100 }
local DoomsdayCutsValues = { player1 = 100, player2 = 100, player3 = 100, player4 = 100 }
local ApartmentCutsValues = { player1 = 100, player2 = 0, player3 = 0, player4 = 0 }

local CayoConfig = {
    diff = 126823, app = 65535, wep = 1, tgt = 5,
    sec_comp = "GOLD", sec_isl = "GOLD",
    amt_comp = 255, amt_isl = 16777215,
    paint = 127, val_cash = 83250, val_weed = 135000,
    val_coke = 202500, val_gold = 333333,     val_art = 180000
}

local CasinoManualPreps = {
    difficulty = 0,  -- 0 = Normal, 1 = Hard
    approach = 1,    -- 1 = Silent & Sneaky, 2 = Big Con, 3 = Aggressive
    target = 3,       -- 0 = Cash, 1 = Gold, 2 = Artwork, 3 = Diamonds
    gunman = 1,       -- 1-5 (Karl, Gustavo, Charlie, Chester, Patrick)
    driver = 1,      -- 1-5 (Karim, Taliana, Eddie, Zach, Chester)
    hacker = 1,      -- 1-5 (Rickie, Christian, Yohan, Avi, Paige)
    masks = 0,       -- 0-12 (None, Geometric, Hunter, etc.)
    keycards = 0,    -- 0-2 (None, Level 1, Level 2)
    guards = 3
}

local teleport_cooldown = 0

local BLIP_SPRITES = {
    FACILITY = 590,
    HEIST = 428,
    APARTMENT = 40,
    KOSATKA = 760,
    ARCADE = 740,
    SALVAGE = 867,
    AUTOSHOP = 779,
    AGENCY = 826
}

local TELEPORT_COORDS = {
    MAZEBANK = {x = -75.146, y = -818.687, z = 326.175},
    KOSATKA = {x = 1561.087, y = 386.610, z = -49.685},
    ARCADE = {x = 2712.995, y = -371.115, z = -54.780},
    SALVAGE = {x = 1074.720, y = -2275.502, z = -48.999},
    AUTOSHOP = {x = -1349.024, y = 138.381, z = -95.121},
    AGENCY = {x = -578.981, y = -711.381, z = 116.805},
    -- Fixed interior coords (like ClickUl) - use these when blip would be wrong
    APARTMENT = {x = -773.407, y = 312.105, z = 85.698},
    FACILITY = {x = 483.2006, y = 4810.5405, z = -58.9191}
}

-- Salvage Yard state
local SalvageState = {
    slot1_robbery_idx = 1,
    slot1_vehicle_idx = 1,
    slot2_robbery_idx = 1,
    slot2_vehicle_idx = 1,
    slot3_robbery_idx = 1,
    slot3_vehicle_idx = 1,
}

-- Salvage Yard options
local SALVAGE_ROBBERIES = {
    { "Cargo Ship", 0 },
    { "Gangbanger", 1 },
    { "Duggan", 2 },
    { "Podium", 3 },
    { "McTony", 4 },
}

local SALVAGE_VEHICLES = {
    { "LM87", 1 },
    { "Cinquemila", 2 },
    { "Virtue", 3 },
    { "Pipistrello", 4 },
    { "Brigham", 5 },
    { "Vigero ZX", 6 },
    { "SM722", 7 },
    { "Panthere", 8 },
    { "Greenwood", 9 },
    { "Baller ST", 10 },
    { "Astron", 11 },
    { "Deity", 12 },
    { "Jubilee", 13 },
    { "Granger 3600LX", 14 },
    { "Patriot Mil-Spec", 15 },
    { "Champion", 16 },
    { "Buffalo STX", 17 },
    { "Comet S2", 18 },
    { "Shinobi", 19 },
    { "Ignus", 20 },
    { "Zeno", 21 },
    { "Reever", 22 },
    { "Comet S2 Cabrio", 23 },
    { "Patriot Mil-Spec 2", 24 },
    { "Omnis e-GT", 25 },
    { "Neon", 26 },
    { "S95", 27 },
    { "Iwagen", 28 },
    { "Astron Custom", 29 },
    { "Cyclone II", 30 },
    { "Weaponized Ignus", 31 },
    { "Stirling GT", 32 },
    { "Torero XO", 33 },
    { "Turismo Omaggio", 34 },
    { "LM87 2", 35 },
    { "R300", 36 },
    { "R300 2", 37 },
    { "Turismo Classic", 38 },
    { "Turismo Classic 2", 39 },
    { "Corsita", 40 },
    { "10F", 41 },
    { "10F Widebody", 42 },
    { "Kanjali", 43 },
    { "Ruiner ZZ-8", 44 },
    { "Draugur", 45 },
    { "Greenwood 2", 46 },
    { "Rhinehart", 47 },
    { "Brioso 300", 48 },
    { "Brioso 300 Widebody", 49 },
    { "Sentinel Classic Widebody", 50 },
}

-- Salvage Yard tunables (hash IDs)
local SALVAGE_TUNABLES = {
    SLOT1_ROBBERY_TYPE = 1152433341,
    SLOT2_ROBBERY_TYPE = 852564222,
    SLOT3_ROBBERY_TYPE = 552662330,
    SLOT1_VEHICLE_TYPE = -1012732012,
    SLOT1_KEEP = -1700733442,
    SLOT2_VEHICLE_TYPE = 1366330161,
    SLOT2_KEEP = -1547046832,
    SLOT3_VEHICLE_TYPE = 1806057372,
    SLOT3_KEEP = 1830093543,
    COOLDOWN_ROBBERY = "SALV23_VEH_ROB_COOLDOWN_TIME",
    COOLDOWN_CFR = "SALV23_CFR_COOLDOWN_TIME",
}

-- Salvage Yard stats
local SALVAGE_STATS = {
    GEN_BS = "SALV23_GEN_BS",
    SCOPE_BS = "SALV23_SCOPE_BS",
    FM_PROG = "SALV23_FM_PROG",
    INST_PROG = "SALV23_INST_PROG",
}

-- Salvage Yard scripts
local SALVAGE_SCRIPTS = {
    PLANNING = "vehrob_planning",
    CARGO = "fm_content_vehrob_cargo_ship",
    POLICE = "fm_content_vehrob_police",
    ARENA = "fm_content_vehrob_arena",
    CASINO = "fm_content_vehrob_casino_prize",
    SUBMARINE = "fm_content_vehrob_submarine",
}

-- Salvage Yard locals
local SALVAGE_LOCALS = {
    BOARD_RELOAD = 537,
    FORCE_START = 418,
    CARGO_STEP1 = 7187 + 1,
    CARGO_STEP2 = 7332 + 1249,
    POLICE_STEP1 = 9013 + 1,
    POLICE_STEP2 = 9146 + 1305,
    ARENA_STEP1 = 7914 + 1,
    ARENA_STEP2 = 8034 + 1314,
    CASINO_STEP1 = 9193 + 1,
    CASINO_STEP2 = 9330 + 1258,
    SUBMARINE_STEP1 = 6220 + 1,
    SUBMARINE_STEP2 = 6358 + 1159,
}

-- Auto Shop state
local AutoshopState = {
    contract_idx = 1,
    payout = 1000000,
}

-- Auto Shop options
local AUTOSHOP_CONTRACTS = {
    { "None", -1 },
    { "Union Depository", 0 },
    { "Superdollar Deal", 1 },
    { "Bank Contract", 2 },
    { "ECU Job", 3 },
    { "Prison Contract", 4 },
    { "Agency Deal", 5 },
    { "Lost Contract", 6 },
    { "Data Contract", 7 },
}

-- Auto Shop stats
local AUTOSHOP_STATS = {
    CURRENT = "TUNER_CURRENT",
    GEN_BS = "TUNER_GEN_BS",
}

-- Auto Shop tunables (payout tunables)
local AUTOSHOP_TUNABLES = {
    PAYOUT = {
        "TUNER_ROBBERY_LEADER_CASH_REWARD0",
        "TUNER_ROBBERY_LEADER_CASH_REWARD1",
        "TUNER_ROBBERY_LEADER_CASH_REWARD2",
        "TUNER_ROBBERY_LEADER_CASH_REWARD3",
        "TUNER_ROBBERY_LEADER_CASH_REWARD4",
        "TUNER_ROBBERY_LEADER_CASH_REWARD5",
        "TUNER_ROBBERY_LEADER_CASH_REWARD6",
        "TUNER_ROBBERY_LEADER_CASH_REWARD7",
    },
    COOLDOWN = "TUNER_ROBBERY_COOLDOWN",
}

-- Auto Shop scripts
local AUTOSHOP_SCRIPTS = {
    PLANNING = "tuner_planning",
    MISSION = "fm_mission_controller_2020",
}

-- Auto Shop locals
local AUTOSHOP_LOCALS = {
    BOARD_RELOAD = 408,
    FINISH_STEP1 = 56223 + 1,
    FINISH_STEP2 = 56223 + 1776 + 1,
}

-- Auto Shop finish values
local AUTOSHOP_FINISH_VALUES = {
    STEP1 = 51338977,
    STEP2 = 101,
}

-- Agency state
local AgencyState = {
    contract_idx = 1,
    payout = 1000000,
}

-- Agency options
local AGENCY_CONTRACTS = {
    { "None", 3 },
    { "Nightclub", 4 },
    { "Marina", 12 },
    { "Nightlife Leak", 28 },
    { "Country Club", 60 },
    { "Guest List", 123 },
    { "High Society Leak", 254 },
    { "Davis", 508 },
    { "Ballas", 1020 },
    { "South Central Leak", 2044 },
    { "Studio Time", 2045 },
    { "Don't F With Dre", 4095 },
}

-- Agency stats
local AGENCY_STATS = {
    STORY_BS = "FIXER_STORY_BS",
    STORY_STRAND = "FIXER_STORY_STRAND",
    GENERAL_BS = "FIXER_GENERAL_BS",
    COMPLETED_BS = "FIXER_COMPLETED_BS",
    STORY_COOLDOWN = "FIXER_STORY_COOLDOWN_POSIX",
    SECURITY_COOLDOWN = "FIXER_SECURITY_CONTRACT_COOLDOWN_TIME",
    PAYPHONE_COOLDOWN = "REQUEST_FRANKLIN_PAYPHONE_HIT_COOLDOWN",
}

-- Agency globals
local AGENCY_GLOBALS = {
    PAYOUT = 262145 + 31249,
    PAYPHONE_COOLDOWN = 262145 + 31283,
    PAYPHONE_SECURITY_COOLDOWN = 262145 + 31203,
}

-- Agency scripts
local AGENCY_SCRIPTS = {
    MISSION = "fm_mission_controller_2020",
}

-- Agency locals
local AGENCY_LOCALS = {
    FINISH_STEP1 = 56223 + 1,
    FINISH_STEP2 = 56223 + 1776 + 1,
}

-- Agency finish values
local AGENCY_FINISH_VALUES = {
    STEP1 = 51338752,
    STEP2 = 50,
}

local function get_blip_coords(blip_sprite)
    if not invoker or not invoker.call then return nil end
    
    local blip_result = invoker.call(0x1BEDE233E6CD2A1F, blip_sprite) -- GET_FIRST_BLIP_INFO_ID
    if not blip_result or not blip_result.int or blip_result.int == 0 then
        return nil
    end
    
    local blip = blip_result.int
    while blip and blip ~= 0 do
        local exists_result = invoker.call(0xA6DB27D19ECBB7DA, blip) -- DOES_BLIP_EXIST
        if exists_result and exists_result.bool then
            local color_result = invoker.call(0xDF729E8D20CF7327, blip) -- GET_BLIP_COLOUR
            if not color_result or color_result.int ~= 3 then
                local coords_result = invoker.call(0x586AFE3FF72D996E, blip) -- GET_BLIP_COORDS
                if coords_result and coords_result.scr_vec3 then
                    return {
                        x = coords_result.scr_vec3.x,
                        y = coords_result.scr_vec3.y,
                        z = coords_result.scr_vec3.z + 1.0
                    }
                end
            end
        end
        
        local next_result = invoker.call(0x14F96AA50D6FBEA7, blip_sprite) -- GET_NEXT_BLIP_INFO_ID
        if next_result and next_result.int and next_result.int ~= blip then
            blip = next_result.int
        else
            break
        end
    end
    
    return nil
end

local function get_vec3()
    if _G.scr_vec3 then
        return _G.scr_vec3
    end
    if invoker and invoker.vec3 then
        return invoker.vec3
    end
    return nil
end

local function get_player_ped()
    if not invoker or not invoker.call then return nil end
    local result = invoker.call(0xD80958FC74E988A6) -- PLAYER_PED_ID
    if result and result.int and result.int ~= 0 then return result.int end
    return nil
end

local function get_me()
    if not players or not players.me then return nil end
    local ok, me = pcall(players.me)
    if not ok or not me then return nil end
    return me
end

local function is_kosatka_blip_exists()
    if not invoker or not invoker.call then return false end
    local blip_result = invoker.call(0x1BEDE233E6CD2A1F, BLIP_SPRITES.KOSATKA) -- GET_FIRST_BLIP_INFO_ID
    return blip_result and blip_result.int and blip_result.int ~= 0
end

local function request_kosatka()
    if not script or not script.globals then return false end
    local kosatka_request = 2733138 + 613
    script.globals(kosatka_request).int32 = 1
    return true
end

local function teleport_to_interior(coords, location_name, heading)
    if not coords then
        if notify then notify.push("Teleport", "Invalid coordinates", 2000) end
        return false
    end

    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Teleport", "Player not found", 2000) end
        return false
    end

    -- Get vehicle if player is in one
    local veh = nil
    if invoker and invoker.call then
        local in_vehicle = invoker.call(0x997ABD671D25CA0B, ped, false) -- IS_PED_IN_ANY_VEHICLE
        if in_vehicle and in_vehicle.bool then
            local veh_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
            if veh_result and veh_result.int and veh_result.int ~= 0 then
                veh = veh_result.int
            end
        end
    end

    local entity = (veh and veh ~= 0) and veh or ped

    -- Use util.create_job if available
    if util and util.create_job then
        util.create_job(function()
            -- Freeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, true) -- FREEZE_ENTITY_POSITION
            end

            if invoker and invoker.call then
                invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
            end

            if heading and invoker and invoker.call then
                invoker.call(0x8E2530AA8ADA980E, entity, heading) -- SET_ENTITY_HEADING
            end

            if util and util.yield then
                util.yield(500)
            end

            -- Unfreeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, false) -- FREEZE_ENTITY_POSITION
            end

            if notify then notify.push("Teleport", "Teleported to " .. location_name, 2000) end
        end)
    else
        -- Fallback: direct teleport
        if invoker and invoker.call then
            invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false)
            if heading and invoker and invoker.call then
                invoker.call(0x8E2530AA8ADA980E, entity, heading)
            end
            if notify then notify.push("Teleport", "Teleported to " .. location_name, 2000) end
        end
    end

    return true
end

local function teleport_to_entrance(blip_sprite, location_name)
    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Teleport", "Player not found", 2000) end
        return false
    end
    
    -- Get vehicle if player is in one
    local veh = nil
    if invoker and invoker.call then
        local in_vehicle = invoker.call(0x997ABD671D25CA0B, ped, false) -- IS_PED_IN_ANY_VEHICLE
        if in_vehicle and in_vehicle.bool then
            local veh_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
            if veh_result and veh_result.int and veh_result.int ~= 0 then
                veh = veh_result.int
            end
        end
    end
    
    local entity = (veh and veh ~= 0) and veh or ped
    
    -- Use util.create_job if available, otherwise direct call
    if util and util.create_job then
        util.create_job(function()
            -- Freeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, true) -- FREEZE_ENTITY_POSITION
            end
            
            -- Check if player is in interior (use players.me if available)
            local in_interior = false
            local me = get_me()
            if me and me.in_interior then
                in_interior = true
            end
            
            -- Transit via outdoor safe point if in interior
            if in_interior then
                local transit = TELEPORT_COORDS.MAZEBANK
                if invoker and invoker.call then
                    invoker.call(0x239A3351AC1DA385, entity, transit.x, transit.y, transit.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
                end
                if util and util.yield then
                    util.yield(800)
                end
            end
            
            -- Kosatka special handling: Check blip and request if needed
            if blip_sprite == BLIP_SPRITES.KOSATKA then
                if not is_kosatka_blip_exists() then
                    if notify then notify.push("Teleport", "Kosatka not spawned, requesting...", 2000) end
                    
                    -- Request Kosatka and wait for blip to appear
                    while not is_kosatka_blip_exists() do
                        request_kosatka()
                        if util and util.yield then
                            util.yield()
                        end
                    end
                    
                    if notify then notify.push("Teleport", "Kosatka spawned successfully", 2000) end
                end
            end
            
            -- Get blip coordinates and teleport
            local coords = get_blip_coords(blip_sprite)
            if coords then
                if invoker and invoker.call then
                    invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
                end
                
                -- For Kosatka: Wait for heist blip to appear after teleport
                if blip_sprite == BLIP_SPRITES.KOSATKA then
                    -- Wait for heist blip (indicates Kosatka is ready)
                    local blip_check = 0
                    local attempts = 0
                    while blip_check == 0 and attempts < 100 do
                        if invoker and invoker.call then
                            local check_result = invoker.call(0xD484BF71050CA1EE, BLIP_SPRITES.HEIST) -- GET_CLOSEST_BLIP_INFO_ID
                            if check_result and check_result.int and check_result.int ~= 0 then
                                blip_check = check_result.int
                            else
                                if util and util.yield then
                                    util.yield()
                                end
                                attempts = attempts + 1
                            end
                        else
                            break
                        end
                    end
                end
                
                if util and util.yield then
                    util.yield(500)
                end
                
                if notify then notify.push("Teleport", "Teleported to " .. location_name .. " entrance", 2000) end
            else
                if notify then notify.push("Teleport", "Entrance blip not found", 2000) end
            end
            
            -- Unfreeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, false) -- FREEZE_ENTITY_POSITION
            end
        end)
    else
        -- Fallback: direct teleport without job
        local coords = get_blip_coords(blip_sprite)
        if coords and invoker and invoker.call then
            invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false)
            if notify then notify.push("Teleport", "Teleported to " .. location_name .. " entrance", 2000) end
        else
            if notify then notify.push("Teleport", "Entrance blip not found", 2000) end
        end
    end
    
    return true
end

local function teleport_to_heist_blip(heading, location_name)
    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Teleport", "Player not found", 2000) end
        return false
    end
    
    -- Get vehicle if player is in one
    local veh = nil
    if invoker and invoker.call then
        local in_vehicle = invoker.call(0x997ABD671D25CA0B, ped, false) -- IS_PED_IN_ANY_VEHICLE
        if in_vehicle and in_vehicle.bool then
            local veh_result = invoker.call(0x9A9112A0FE9A4713, ped, false) -- GET_VEHICLE_PED_IS_IN
            if veh_result and veh_result.int and veh_result.int ~= 0 then
                veh = veh_result.int
            end
        end
    end
    
    local entity = (veh and veh ~= 0) and veh or ped
    
    -- Use util.create_job if available, otherwise direct call
    if util and util.create_job then
        util.create_job(function()
            -- Freeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, true) -- FREEZE_ENTITY_POSITION
            end
            
            local coords = get_blip_coords(BLIP_SPRITES.HEIST)
            if coords then
                if invoker and invoker.call then
                    invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
                end
                
                if heading and invoker and invoker.call then
                    invoker.call(0x8E2530AA8ADA980E, entity, heading) -- SET_ENTITY_HEADING
                end
                
                if util and util.yield then
                    util.yield(500)
                end
                
                if notify then notify.push("Teleport", "Teleported to " .. location_name, 2000) end
            else
                if notify then notify.push("Teleport", "Heist blip not found", 2000) end
            end
            
            -- Unfreeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, false) -- FREEZE_ENTITY_POSITION
            end
        end)
    else
        -- Fallback: direct teleport
        local coords = get_blip_coords(BLIP_SPRITES.HEIST)
        if coords and invoker and invoker.call then
            invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false)
            if heading and invoker and invoker.call then
                invoker.call(0x8E2530AA8ADA980E, entity, heading)
            end
            if notify then notify.push("Teleport", "Teleported to " .. location_name, 2000) end
        else
            if notify then notify.push("Teleport", "Heist blip not found", 2000) end
        end
    end
    
    return true
end

local function GetMP()
    local mp_idx = script.globals(MPGlobal).int32
    return mp_idx == 1 and "MP1_" or "MP0_"
end

local function teleport_to_coords(x, y, z)
    local success = false
    local ok, err = pcall(function()
        local ped = nil
        if invoker and invoker.call then
            local result = invoker.call(0xD80958FC74E988A6)
            if result and result.int and result.int ~= 0 then ped = result.int end
        end
        if ped and ped ~= 0 then
            local vehicle = nil
            if invoker and invoker.call then
                local in_vehicle = invoker.call(0x997ABD671D25CA0B, ped, false)
                if in_vehicle and in_vehicle.bool then
                    local veh_result = invoker.call(0x9A9112A0FE9A4713, ped, false)
                    if veh_result and veh_result.int and veh_result.int ~= 0 then
                        vehicle = veh_result.int
                    end
                end
            end
            if vehicle and vehicle ~= 0 then
                invoker.call(0xB69317BF5E782347, vehicle)
                util.yield(150)
                local heading_result = invoker.call(0xE83D4F9BA2A38914, vehicle)
                local heading = (heading_result and heading_result.float) or 0.0
                invoker.call(0x428CA6DBD1094446, vehicle, true)
                invoker.call(0x06843DA7060A026B, vehicle, x, y, z, false, false, false, true)
                invoker.call(0x8E2530AA8ADA980E, vehicle, heading)
                util.yield(250)
                invoker.call(0x428CA6DBD1094446, vehicle, false)
                invoker.call(0x06843DA7060A026B, ped, x, y, z, false, false, false, true)
                util.yield(150)
                invoker.call(0x9A7D091411C5F684, ped, vehicle, -1)
                util.yield(150)
                success = true
            else
                invoker.call(0x06843DA7060A026B, ped, x, y, z, false, false, false, true)
                success = true
            end
        end
    end)
    return success
end

local function apply_casino_cuts()
    script.globals(CasinoGlobals.Host).int32 = CutsValues.host
    script.globals(CasinoGlobals.P2).int32 = CutsValues.player2
    script.globals(CasinoGlobals.P3).int32 = CutsValues.player3
    script.globals(CasinoGlobals.P4).int32 = CutsValues.player4
    if notify then notify.push("Casino Heist", "Cuts Applied!", 2000) end
end

local function casino_auto_cuts_100()
    CutsValues.host = 100
    CutsValues.player2 = 100
    CutsValues.player3 = 100
    CutsValues.player4 = 100
    
    apply_casino_cuts()
    
    if notify then notify.push("Casino Auto Cuts", "All cuts set to 100%", 2000) end
end

local function apply_silent_sneaky()
    account.stats("MP0_H3OPT_MASKS").int32 = 4
    account.stats("MP1_H3OPT_MASKS").int32 = 4
    account.stats("MP0_H3OPT_WEAPS").int32 = 1
    account.stats("MP1_H3OPT_WEAPS").int32 = 1
    account.stats("MP0_H3OPT_VEHS").int32 = 3
    account.stats("MP1_H3OPT_VEHS").int32 = 3
    account.stats("MP0_CAS_HEIST_FLOW").int32 = -1
    account.stats("MP1_CAS_HEIST_FLOW").int32 = -1
    account.stats("MP0_H3_LAST_APPROACH").int32 = 0
    account.stats("MP1_H3_LAST_APPROACH").int32 = 0
    account.stats("MP0_H3OPT_APPROACH").int32 = 1
    account.stats("MP1_H3OPT_APPROACH").int32 = 1
    account.stats("MP0_H3_HARD_APPROACH").int32 = 1
    account.stats("MP1_H3_HARD_APPROACH").int32 = 1
    account.stats("MP0_H3OPT_TARGET").int32 = 3
    account.stats("MP1_H3OPT_TARGET").int32 = 3
    account.stats("MP0_H3OPT_POI").int32 = 1023
    account.stats("MP1_H3OPT_POI").int32 = 1023
    account.stats("MP0_H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats("MP1_H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats("MP0_H3OPT_CREWWEAP").int32 = 4
    account.stats("MP1_H3OPT_CREWWEAP").int32 = 4
    account.stats("MP0_H3OPT_CREWDRIVER").int32 = 3
    account.stats("MP1_H3OPT_CREWDRIVER").int32 = 3
    account.stats("MP0_H3OPT_CREWHACKER").int32 = 4
    account.stats("MP1_H3OPT_CREWHACKER").int32 = 4
    account.stats("MP0_H3OPT_DISRUPTSHIP").int32 = 3
    account.stats("MP1_H3OPT_DISRUPTSHIP").int32 = 3
    account.stats("MP0_H3OPT_BODYARMORLVL").int32 = -1
    account.stats("MP1_H3OPT_BODYARMORLVL").int32 = -1
    account.stats("MP0_H3OPT_KEYLEVELS").int32 = 2
    account.stats("MP1_H3OPT_KEYLEVELS").int32 = 2
    account.stats("MP0_H3OPT_BITSET1").int32 = 127
    account.stats("MP1_H3OPT_BITSET1").int32 = 127
    account.stats("MP0_H3OPT_BITSET0").int32 = 262270
    account.stats("MP1_H3OPT_BITSET0").int32 = 262270
    account.stats("MP0_H3_BOARD_DIALOGUE0").int32 = 1
    account.stats("MP1_H3_BOARD_DIALOGUE0").int32 = 1
    account.stats("MP0_H3_BOARD_DIALOGUE1").int32 = 1
    account.stats("MP1_H3_BOARD_DIALOGUE1").int32 = 1
    account.stats("MP0_H3_BOARD_DIALOGUE2").int32 = 1
    account.stats("MP1_H3_BOARD_DIALOGUE2").int32 = 1
    script.locals("gb_casino_heist_planning", 210).int32 = 2
    if notify then notify.push("Preset", "Applied Silent & Sneaky", 2000) end
end

local function apply_big_con()
    local prefix0, prefix1 = "MP0_", "MP1_"
    account.stats(prefix0 .. "H3OPT_MASKS").int32 = 2
    account.stats(prefix1 .. "H3OPT_MASKS").int32 = 2
    account.stats(prefix0 .. "H3OPT_WEAPS").int32 = 1
    account.stats(prefix1 .. "H3OPT_WEAPS").int32 = 1
    account.stats(prefix0 .. "H3OPT_VEHS").int32 = 3
    account.stats(prefix1 .. "H3OPT_VEHS").int32 = 3
    account.stats(prefix0 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix1 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix0 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix0 .. "H3OPT_APPROACH").int32 = 2
    account.stats(prefix1 .. "H3OPT_APPROACH").int32 = 2
    account.stats(prefix0 .. "H3_HARD_APPROACH").int32 = 2
    account.stats(prefix1 .. "H3_HARD_APPROACH").int32 = 2
    account.stats(prefix0 .. "H3OPT_TARGET").int32 = 3
    account.stats(prefix1 .. "H3OPT_TARGET").int32 = 3
    account.stats(prefix0 .. "H3OPT_POI").int32 = 1023
    account.stats(prefix1 .. "H3OPT_POI").int32 = 1023
    account.stats(prefix0 .. "H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats(prefix1 .. "H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats(prefix0 .. "H3OPT_CREWWEAP").int32 = 4
    account.stats(prefix1 .. "H3OPT_CREWWEAP").int32 = 4
    account.stats(prefix0 .. "H3OPT_CREWDRIVER").int32 = 3
    account.stats(prefix1 .. "H3OPT_CREWDRIVER").int32 = 3
    account.stats(prefix0 .. "H3OPT_CREWHACKER").int32 = 4
    account.stats(prefix1 .. "H3OPT_CREWHACKER").int32 = 4
    account.stats(prefix0 .. "H3OPT_DISRUPTSHIP").int32 = 3
    account.stats(prefix1 .. "H3OPT_DISRUPTSHIP").int32 = 3
    account.stats(prefix0 .. "H3OPT_BODYARMORLVL").int32 = -1
    account.stats(prefix1 .. "H3OPT_BODYARMORLVL").int32 = -1
    account.stats(prefix0 .. "H3OPT_KEYLEVELS").int32 = 2
    account.stats(prefix1 .. "H3OPT_KEYLEVELS").int32 = 2
    account.stats(prefix0 .. "H3OPT_BITSET1").int32 = 159
    account.stats(prefix1 .. "H3OPT_BITSET1").int32 = 159
    account.stats(prefix0 .. "H3OPT_BITSET0").int32 = 524118
    account.stats(prefix1 .. "H3OPT_BITSET0").int32 = 524118
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE0").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE0").int32 = 1
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE1").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE1").int32 = 1
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE2").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE2").int32 = 1
    script.locals("gb_casino_heist_planning", 212).int32 = 2
    if notify then notify.push("Preset", "Applied The Big Con", 2000) end
end

local function apply_aggressive()
    local prefix0, prefix1 = "MP0_", "MP1_"
    account.stats(prefix0 .. "H3OPT_MASKS").int32 = 4
    account.stats(prefix1 .. "H3OPT_MASKS").int32 = 4
    account.stats(prefix0 .. "H3OPT_WEAPS").int32 = 1
    account.stats(prefix1 .. "H3OPT_WEAPS").int32 = 1
    account.stats(prefix0 .. "H3OPT_VEHS").int32 = 3
    account.stats(prefix1 .. "H3OPT_VEHS").int32 = 3
    account.stats(prefix0 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix1 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix0 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix0 .. "H3OPT_APPROACH").int32 = 3
    account.stats(prefix1 .. "H3OPT_APPROACH").int32 = 3
    account.stats(prefix0 .. "H3_HARD_APPROACH").int32 = 3
    account.stats(prefix1 .. "H3_HARD_APPROACH").int32 = 3
    account.stats(prefix0 .. "H3OPT_TARGET").int32 = 3
    account.stats(prefix1 .. "H3OPT_TARGET").int32 = 3
    account.stats(prefix0 .. "H3OPT_POI").int32 = 1023
    account.stats(prefix1 .. "H3OPT_POI").int32 = 1023
    account.stats(prefix0 .. "H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats(prefix1 .. "H3OPT_ACCESSPOINTS").int32 = 2047
    account.stats(prefix0 .. "H3OPT_CREWWEAP").int32 = 4
    account.stats(prefix1 .. "H3OPT_CREWWEAP").int32 = 4
    account.stats(prefix0 .. "H3OPT_CREWDRIVER").int32 = 3
    account.stats(prefix1 .. "H3OPT_CREWDRIVER").int32 = 3
    account.stats(prefix0 .. "H3OPT_CREWHACKER").int32 = 4
    account.stats(prefix1 .. "H3OPT_CREWHACKER").int32 = 4
    account.stats(prefix0 .. "H3OPT_DISRUPTSHIP").int32 = 3
    account.stats(prefix1 .. "H3OPT_DISRUPTSHIP").int32 = 3
    account.stats(prefix0 .. "H3OPT_BODYARMORLVL").int32 = -1
    account.stats(prefix1 .. "H3OPT_BODYARMORLVL").int32 = -1
    account.stats(prefix0 .. "H3OPT_KEYLEVELS").int32 = 2
    account.stats(prefix1 .. "H3OPT_KEYLEVELS").int32 = 2
    account.stats(prefix0 .. "H3OPT_BITSET1").int32 = 799
    account.stats(prefix1 .. "H3OPT_BITSET1").int32 = 799
    account.stats(prefix0 .. "H3OPT_BITSET0").int32 = 3670102
    account.stats(prefix1 .. "H3OPT_BITSET0").int32 = 3670102
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE0").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE0").int32 = 1
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE1").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE1").int32 = 1
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE2").int32 = 1
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE2").int32 = 1
    script.locals("gb_casino_heist_planning", 212).int32 = 2
    if notify then notify.push("Preset", "Applied Aggressive", 2000) end
end

local function reset_heist_preps()
    local prefix0, prefix1 = "MP0_", "MP1_"
    local stats_to_reset = {
        "H3OPT_DISRUPTSHIP", "H3OPT_BODYARMORLVL", "H3OPT_CREWWEAP", "H3OPT_CREWDRIVER",
        "H3OPT_CREWHACKER", "H3OPT_KEYLEVELS", "H3OPT_MODVEH", "H3OPT_MASKS", "H3OPT_WEAPS",
        "H3OPT_VEHS", "H3OPT_APPROACH", "H3OPT_BITSET0", "H3OPT_ACCESSPOINTS", "H3OPT_TARGET",
        "H3OPT_POI", "H3OPT_BITSET1", "H3_PARTIALPASS", "CAS_HEIST_NOTS", "H3_LAST_APPROACH",
        "H3_HARD_APPROACH", "H3_SKIPCOUNT", "H3_MISSIONSKIPPED", "H3_BOARD_DIALOGUE0",
        "H3_BOARD_DIALOGUE1", "H3_BOARD_DIALOGUE2", "H3_VEHICLESUSED", "MPPLY_H3_COOLDOWN", "H3_COMPLETEDPOSIX"
    }
    for _, stat in ipairs(stats_to_reset) do
        account.stats(prefix0 .. stat).int32 = 0
        account.stats(prefix1 .. stat).int32 = 0
    end
    account.stats(prefix0 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix1 .. "CAS_HEIST_FLOW").int32 = -1
    script.locals("gb_casino_heist_planning", 212).int32 = 2
    if notify then notify.push("Preset", "Reset preparations", 2000) end
end

local function casino_fingerprint_hack()
    script.locals("fm_mission_controller", 54042).int32 = 5
    if notify then notify.push("Casino Tools", "Fingerprint Hack Completed", 2000) end
end

local function casino_instant_keypad_hack()
    script.locals("fm_mission_controller", 55108).int32 = 5
    if notify then notify.push("Casino Tools", "Keypad Hack Completed", 2000) end
end

local function casino_instant_vault_drill()
    script.locals("fm_mission_controller", 10551 + 2).int32 = 7
    script.locals("fm_mission_controller", 10551).int32 = script.locals("fm_mission_controller", 10551).int32 | (1 << 12)
    if notify then notify.push("Casino Tools", "Vault Drill Completed", 2000) end
end

local function casino_remove_cooldown()
    local p = GetMP()
    account.stats(p .. "H3_COMPLETEDPOSIX").int32 = -1
    account.stats(p .. "MPPLY_H3_COOLDOWN").int32 = -1
    if notify then notify.push("Casino Tools", "Cooldown Removed", 2000) end
end

local function casino_reload_board()
    if script.running("gb_casino_heist_planning") then
        script.locals("gb_casino_heist_planning", 212).int32 = 2
        if notify then notify.push("Casino Tools", "Board Redrawn", 2000) end
        return true
    else
        if notify then notify.push("Casino Tools", "Not in Arcade", 2000) end
        return false
    end
end

local function casino_reset_preps()
    local prefix0, prefix1 = "MP0_", "MP1_"
    
    -- Reset all casino heist stats
    account.stats(prefix0 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix0 .. "H3_HARD_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3_HARD_APPROACH").int32 = 0
    account.stats(prefix0 .. "H3OPT_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3OPT_APPROACH").int32 = 0
    account.stats(prefix0 .. "H3OPT_CREWWEAP").int32 = 0
    account.stats(prefix1 .. "H3OPT_CREWWEAP").int32 = 0
    account.stats(prefix0 .. "H3OPT_WEAPS").int32 = 0
    account.stats(prefix1 .. "H3OPT_WEAPS").int32 = 0
    account.stats(prefix0 .. "H3OPT_CREWDRIVER").int32 = 0
    account.stats(prefix1 .. "H3OPT_CREWDRIVER").int32 = 0
    account.stats(prefix0 .. "H3OPT_VEHS").int32 = 0
    account.stats(prefix1 .. "H3OPT_VEHS").int32 = 0
    account.stats(prefix0 .. "H3OPT_CREWHACKER").int32 = 0
    account.stats(prefix1 .. "H3OPT_CREWHACKER").int32 = 0
    account.stats(prefix0 .. "H3OPT_MASKS").int32 = 0
    account.stats(prefix1 .. "H3OPT_MASKS").int32 = 0
    account.stats(prefix0 .. "H3OPT_TARGET").int32 = 0
    account.stats(prefix1 .. "H3OPT_TARGET").int32 = 0
    account.stats(prefix0 .. "H3OPT_DISRUPTSHIP").int32 = 0
    account.stats(prefix1 .. "H3OPT_DISRUPTSHIP").int32 = 0
    account.stats(prefix0 .. "H3OPT_BODYARMORLVL").int32 = 1
    account.stats(prefix1 .. "H3OPT_BODYARMORLVL").int32 = 1
    account.stats(prefix0 .. "H3OPT_KEYLEVELS").int32 = 0
    account.stats(prefix1 .. "H3OPT_KEYLEVELS").int32 = 0
    account.stats(prefix0 .. "H3OPT_BITSET0").int32 = 0
    account.stats(prefix1 .. "H3OPT_BITSET0").int32 = 0
    account.stats(prefix0 .. "H3OPT_BITSET1").int32 = 0
    account.stats(prefix1 .. "H3OPT_BITSET1").int32 = 0
    account.stats(prefix0 .. "H3OPT_POI").int32 = 0
    account.stats(prefix1 .. "H3OPT_POI").int32 = 0
    account.stats(prefix0 .. "H3OPT_ACCESSPOINTS").int32 = 0
    account.stats(prefix1 .. "H3OPT_ACCESSPOINTS").int32 = 0
    account.stats(prefix0 .. "CAS_HEIST_NOTS").int32 = 0
    account.stats(prefix1 .. "CAS_HEIST_NOTS").int32 = 0
    account.stats(prefix0 .. "CAS_HEIST_FLOW").int32 = 0
    account.stats(prefix1 .. "CAS_HEIST_FLOW").int32 = 0
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE0").int32 = 0
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE0").int32 = 0
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE1").int32 = 0
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE1").int32 = 0
    account.stats(prefix0 .. "H3_BOARD_DIALOGUE2").int32 = 0
    account.stats(prefix1 .. "H3_BOARD_DIALOGUE2").int32 = 0
    account.stats(prefix0 .. "MPPLY_H3_COOLDOWN").int32 = 0
    account.stats(prefix1 .. "MPPLY_H3_COOLDOWN").int32 = 0
    account.stats(prefix0 .. "H3_COMPLETEDPOSIX").int32 = 0
    account.stats(prefix1 .. "H3_COMPLETEDPOSIX").int32 = 0
    
    -- Reload planning board
    if script.running("gb_casino_heist_planning") then
        script.locals("gb_casino_heist_planning", 212).int32 = 2
    end
    
    if notify then notify.push("Casino Preps", "Preps Reset", 2000) end
end

local function casino_set_team_lives()
    if script.running("fm_mission_controller") then
        script.locals("fm_mission_controller", 22126).int32 = -100
        if notify then notify.push("Casino Tools", "Team Lives Set to 100", 2000) end
    else
        if notify then notify.push("Casino Tools", "Mission Controller Not Running", 2000) end
    end
end

local function casino_instant_finish()
    if not script.running("fm_mission_controller") then
        if notify then notify.push("Casino Tools", "Casino script not running", 2000) end
        return false
    end
    util.create_job(function()
        if script and script.force_host then script.force_host("fm_mission_controller") end
        util.yield(1000)
        local p = GetMP()
        local approach = account.stats(p .. "H3OPT_APPROACH").int32 or 1
        if approach == 3 then
            script.locals("fm_mission_controller", 20395).int32 = 12
            script.locals("fm_mission_controller", 20395 + 1740 + 1).int32 = 80
            script.locals("fm_mission_controller", 20395 + 2686).int32 = 10000000
            script.locals("fm_mission_controller", 29016 + 1).int32 = 99999
            script.locals("fm_mission_controller", 32472 + 1 + 68).int32 = 99999
        else
            script.locals("fm_mission_controller", 20395 + 1062).int32 = 5
            script.locals("fm_mission_controller", 20395 + 1740 + 1).int32 = 80
            script.locals("fm_mission_controller", 20395 + 2686).int32 = 10000000
            script.locals("fm_mission_controller", 29016 + 1).int32 = 99999
            script.locals("fm_mission_controller", 32472 + 1 + 68).int32 = 99999
        end
        if notify then notify.push("Casino Tools", "Diamond Casino instant finish", 2000) end
    end)
    return true
end

local function casino_force_ready()
    util.create_job(function()
        if script and script.force_host then script.force_host("fm_mission_controller") end
        util.yield(1000)
        script.globals(1977672).int32 = 1
        script.globals(1977740).int32 = 1
        script.globals(1977808).int32 = 1
        if notify then notify.push("Casino Launch", "All players ready", 2000) end
    end)
    return true
end

local function apply_casino_manual_preps()
    local prefix0, prefix1 = "MP0_", "MP1_"
    
    -- Reset last approach first
    account.stats(prefix0 .. "H3_LAST_APPROACH").int32 = 0
    account.stats(prefix1 .. "H3_LAST_APPROACH").int32 = 0
    
    -- Set heist options
    account.stats(prefix0 .. "H3_HARD_APPROACH").int32 = CasinoManualPreps.difficulty
    account.stats(prefix1 .. "H3_HARD_APPROACH").int32 = CasinoManualPreps.difficulty
    account.stats(prefix0 .. "H3OPT_APPROACH").int32 = CasinoManualPreps.approach
    account.stats(prefix1 .. "H3OPT_APPROACH").int32 = CasinoManualPreps.approach
    account.stats(prefix0 .. "H3OPT_CREWWEAP").int32 = CasinoManualPreps.gunman
    account.stats(prefix1 .. "H3OPT_CREWWEAP").int32 = CasinoManualPreps.gunman
    account.stats(prefix0 .. "H3OPT_CREWDRIVER").int32 = CasinoManualPreps.driver
    account.stats(prefix1 .. "H3OPT_CREWDRIVER").int32 = CasinoManualPreps.driver
    account.stats(prefix0 .. "H3OPT_CREWHACKER").int32 = CasinoManualPreps.hacker
    account.stats(prefix1 .. "H3OPT_CREWHACKER").int32 = CasinoManualPreps.hacker
    account.stats(prefix0 .. "H3OPT_MASKS").int32 = CasinoManualPreps.masks
    account.stats(prefix1 .. "H3OPT_MASKS").int32 = CasinoManualPreps.masks
    account.stats(prefix0 .. "H3OPT_KEYLEVELS").int32 = CasinoManualPreps.keycards
    account.stats(prefix1 .. "H3OPT_KEYLEVELS").int32 = CasinoManualPreps.keycards
    account.stats(prefix0 .. "H3OPT_DISRUPTSHIP").int32 = CasinoManualPreps.guards
    account.stats(prefix1 .. "H3OPT_DISRUPTSHIP").int32 = CasinoManualPreps.guards
    account.stats(prefix0 .. "H3OPT_TARGET").int32 = CasinoManualPreps.target
    account.stats(prefix1 .. "H3OPT_TARGET").int32 = CasinoManualPreps.target
    
    -- Complete all optional preps (-1 unlocks all)
    account.stats(prefix0 .. "H3OPT_BITSET0").int32 = -1
    account.stats(prefix1 .. "H3OPT_BITSET0").int32 = -1
    account.stats(prefix0 .. "H3OPT_BITSET1").int32 = -1
    account.stats(prefix1 .. "H3OPT_BITSET1").int32 = -1
    account.stats(prefix0 .. "H3OPT_POI").int32 = -1
    account.stats(prefix1 .. "H3OPT_POI").int32 = -1
    account.stats(prefix0 .. "H3OPT_ACCESSPOINTS").int32 = -1
    account.stats(prefix1 .. "H3OPT_ACCESSPOINTS").int32 = -1
    account.stats(prefix0 .. "H3OPT_BODYARMORLVL").int32 = -1
    account.stats(prefix1 .. "H3OPT_BODYARMORLVL").int32 = -1
    
    -- Complete heist flow
    account.stats(prefix0 .. "CAS_HEIST_NOTS").int32 = -1
    account.stats(prefix1 .. "CAS_HEIST_NOTS").int32 = -1
    account.stats(prefix0 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix1 .. "CAS_HEIST_FLOW").int32 = -1
    account.stats(prefix0 .. "H3_COMPLETEDPOSIX").int32 = -1
    account.stats(prefix1 .. "H3_COMPLETEDPOSIX").int32 = -1
    
    -- Set finale globals (base 1973197)
    local casino_data_base = 1973197
    script.globals(casino_data_base + 1).int32 = CasinoManualPreps.target      -- TARGET
    script.globals(casino_data_base + 13).int32 = CasinoManualPreps.gunman    -- GUNMAN
    script.globals(casino_data_base + 15).int32 = CasinoManualPreps.driver   -- DRIVER
    script.globals(casino_data_base + 17).int32 = CasinoManualPreps.hacker    -- HACKER
    script.globals(casino_data_base + 27).int32 = CasinoManualPreps.difficulty -- HARDMODE
    
    -- Set default values for other finale options
    script.globals(casino_data_base + 2).int32 = 1   -- CAMERAS
    script.globals(casino_data_base + 3).int32 = 1   -- PATROL
    script.globals(casino_data_base + 4).int32 = CasinoManualPreps.guards  -- GUARDS
    script.globals(casino_data_base + 5).int32 = 1   -- NVDS
    script.globals(casino_data_base + 6).int32 = 1   -- DRILLS
    script.globals(casino_data_base + 18).int32 = CasinoManualPreps.keycards  -- KEYCARDS
    script.globals(casino_data_base + 26).int32 = 1   -- GEAR
    
    -- Reload planning board
    script.locals("gb_casino_heist_planning", 212).int32 = 2
    
    if notify then notify.push("Casino Manual Preps", "Applied Manual Configuration", 2000) end
end

-- Casino teleports
local function casino_teleport_tunnel()
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    if teleport_to_coords(968.0, -73.0, 75.0) then
        if notify then notify.push("Casino Teleport", "Teleported to Tunnel", 2000) end
    end
end

local function casino_teleport_staff_lobby()
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    if teleport_to_coords(982.0, 16.0, 82.0) then
        if notify then notify.push("Casino Teleport", "Teleported to Staff Lobby", 2000) end
    end
end

local function casino_teleport_staff_lobby_inside()
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    if teleport_to_coords(2547.0, -270.0, -58.0) then
        if notify then notify.push("Casino Teleport", "Teleported to Staff Lobby", 2000) end
    end
end

local function casino_teleport_side_safe()
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    if teleport_to_coords(2522.0, -287.0, -58.0) then
        if notify then notify.push("Casino Teleport", "Teleported to Side Safe", 2000) end
    end
end

local function casino_teleport_tunnel_door()
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    if teleport_to_coords(2469.0, -279.0, -70.0) then
        if notify then notify.push("Casino Teleport", "Teleported to Tunnel Door", 2000) end
    end
end

-- =========================================================================
-- CAYO PERICO FUNCTIONS
-- =========================================================================

local function cayo_apply_preps()
    local p = GetMP()
    
    account.stats(p .. "H4CNF_BS_GEN").int32 = -1
    account.stats(p .. "H4CNF_BS_ENTR").int32 = 63
    account.stats(p .. "H4CNF_BS_ABIL").int32 = 63
    account.stats(p .. "H4CNF_APPROACH").int32 = -1
    account.stats(p .. "H4_PLAYTHROUGH_STATUS").int32 = 10
    
    account.stats(p .. "H4_PROGRESS").int32 = CayoConfig.diff
    account.stats(p .. "H4_MISSIONS").int32 = CayoConfig.app
    account.stats(p .. "H4CNF_WEAPONS").int32 = CayoConfig.wep
    account.stats(p .. "H4CNF_TARGET").int32 = CayoConfig.tgt
    
    local loots = {"CASH", "WEED", "COKE", "GOLD"}
    for _, l in ipairs(loots) do
        local val = (CayoConfig.sec_comp == l) and CayoConfig.amt_comp or 0
        account.stats(p .. "H4LOOT_" .. l .. "_C").int32 = val
        account.stats(p .. "H4LOOT_" .. l .. "_C_SCOPED").int32 = val
        local val2 = (CayoConfig.sec_isl == l) and CayoConfig.amt_isl or 0
        account.stats(p .. "H4LOOT_" .. l .. "_I").int32 = val2
        account.stats(p .. "H4LOOT_" .. l .. "_I_SCOPED").int32 = val2
        local money = (l == "CASH" and CayoConfig.val_cash) or (l == "WEED" and CayoConfig.val_weed) or (l == "COKE" and CayoConfig.val_coke) or (l == "GOLD" and CayoConfig.val_gold) or 0
        account.stats(p .. "H4LOOT_" .. l .. "_V").int32 = money
    end
    account.stats(p .. "H4LOOT_PAINT").int32 = CayoConfig.paint
    account.stats(p .. "H4LOOT_PAINT_SCOPED").int32 = CayoConfig.paint
    account.stats(p .. "H4LOOT_PAINT_V").int32 = CayoConfig.val_art
    
    account.stats(p .. "H4CNF_UNIFORM").int32 = -1
    account.stats(p .. "H4CNF_GRAPPEL").int32 = -1
    account.stats(p .. "H4CNF_TROJAN").int32 = 5
    
    account.stats(p .. "H4CNF_WEP_DISRP").int32 = 3
    account.stats(p .. "H4CNF_ARM_DISRP").int32 = 3
    account.stats(p .. "H4CNF_HEL_DISRP").int32 = 3
    
    script.locals("heist_island_planning", 1570).int32 = 2
    if notify then notify.push("Cayo Perico", "Preps Applied", 2000) end
end

local function cayo_apply_cuts()
    script.globals(CayoGlobals.Host).int32 = CayoCutsValues.host
    script.globals(CayoGlobals.P2).int32 = CayoCutsValues.player2
    script.globals(CayoGlobals.P3).int32 = CayoCutsValues.player3
    script.globals(CayoGlobals.P4).int32 = CayoCutsValues.player4
    if notify then notify.push("Cayo Perico", "Cuts Applied", 2000) end
end

local function cayo_force_ready()
    util.create_job(function()
        if script and script.force_host then script.force_host("fm_mission_controller_2020") end
        util.yield(1000)
        script.globals(CayoReady.PLAYER2).int32 = 1
        script.globals(CayoReady.PLAYER3).int32 = 1
        script.globals(CayoReady.PLAYER4).int32 = 1
        if notify then notify.push("Cayo Perico", "All players ready", 2000) end
    end)
    return true
end

local function cayo_unlock_all_poi()
    local p = GetMP()
    account.stats(p .. "H4CNF_BS_GEN").int32 = -1
    account.stats(p .. "H4CNF_BS_ENTR").int32 = 63
    account.stats(p .. "H4CNF_BS_ABIL").int32 = 63
    if script.running("heist_island_planning") then
        script.locals("heist_island_planning", 1570).int32 = 2
    end
    if notify then notify.push("Cayo Tools", "All POI Unlocked", 2000) end
end

local function cayo_reset_preps()
    local p = GetMP()
    account.stats(p .. "H4_PROGRESS").int32 = 0
    script.locals("heist_island_planning", 1570).int32 = 2
    if notify then notify.push("Cayo Tools", "Preps Reset", 2000) end
end

local function cayo_instant_password_hack()
    script.locals("fm_mission_controller_2020", 26486).int32 = 5
    if notify then notify.push("Cayo Tools", "Password Hack Completed", 2000) end
end

local function cayo_bypass_plasma_cutter()
    script.locals("fm_mission_controller_2020", 32589 + 3).float = 100.0
    if notify then notify.push("Cayo Tools", "Plasma Cutter Bypassed", 2000) end
end

local function cayo_bypass_drainage_pipe()
    script.locals("fm_mission_controller_2020", 31349).int32 = 6
    if notify then notify.push("Cayo Tools", "Drainage Pipe Bypassed", 2000) end
end

local function cayo_remove_cooldown()
    local p = GetMP()
    account.stats(p .. "H4_TARGET_POSIX").int32 = 1659643454
    account.stats(p .. "H4_COOLDOWN").int32 = 0
    account.stats(p .. "H4_COOLDOWN_HARD").int32 = 0
    if notify then notify.push("Cayo Tools", "Cooldown Removed", 2000) end
end

local function cayo_instant_finish()
    if script.force_host("fm_mission_controller_2020") then
        util.yield(1000)
        script.locals("fm_mission_controller_2020", 56223).int32 = 9
        script.locals("fm_mission_controller_2020", 58000).int32 = 50
        if notify then notify.push("Cayo Tools", "Cayo Perico instant finish", 2000) end
    end
end

-- Cayo teleports
local function cayo_teleport(location)
    if os.clock() < teleport_cooldown then return end
    teleport_cooldown = os.clock() + 1.0
    local coords = {
        underwater_tunnel = {5051.0, -5822.0, 2.0},
        residence = {5010.0, -5753.0, 30.0},
        main_target = {5006.0, -5754.0, 16.0},
        gate = {4992.0, -5720.0, 21.0},
        center = {4971.0, -5136.0, 4.0},
        loot1 = {5002.0, -5751.0, 16.0},
        loot2 = {5031.0, -5737.0, 19.0},
        loot3 = {5081.0, -5756.0, 17.0},
        gate_outside = {4977.0, -5706.0, 20.0},
        airport = {4443.0, -4510.0, 5.0},
        escape = {3698.0, -6133.0, -5.0}
    }
    local c = coords[location]
    if c and teleport_to_coords(c[1], c[2], c[3]) then
        if location == "underwater_tunnel" then
            util.create_thread(function()
                util.yield(500)
                if script.running("fm_mission_controller_2020") then
                    for i = 1, 10 do
                        script.locals("fm_mission_controller_2020", 31349).int32 = 6
                        util.yield(50)
                    end
                end
            end)
        end
        if notify then notify.push("Cayo Teleport", "Teleported to " .. location, 2000) end
    end
end

-- =========================================================================
-- APARTMENT FUNCTIONS
-- =========================================================================

local function apartment_force_ready()
    if script and script.force_host then script.force_host("fm_mission_controller") end
    util.create_job(function()
        util.yield(1000)
        script.globals(ApartmentGlobals.Ready.PLAYER2).int32 = 6
        script.globals(ApartmentGlobals.Ready.PLAYER3).int32 = 6
        script.globals(ApartmentGlobals.Ready.PLAYER4).int32 = 6
        if notify then notify.push("Apartment Launch", "All Players Ready", 2000) end
    end)
    return true
end

local function apartment_redraw_board()
    script.globals(ApartmentGlobals.Board).int32 = 22
    if notify then notify.push("Apartment Launch", "Board Redrawn", 2000) end
end

local function apartment_complete_preps()
    account.stats("HEIST_PLANNING_STAGE").int32 = -1
    if notify then notify.push("Apartment Preps", "Preps Completed", 2000) end
end

local function apartment_kill_cooldown()
    script.globals(1877303).int32 = -1
    if notify then notify.push("Apartment Preps", "Cooldown Reset", 2000) end
end

-- 12M Bonus Function (requires each player to enable it on their account)
local apartment_bonus_enabled = false
local function apartment_12mil_bonus(enable)
    if enable then
        account.stats("MPPLY_HEISTFLOWORDERPROGRESS").int32 = 268435455
        account.stats("MPPLY_AWD_HST_ORDER").bool = false
        
        account.stats("MPPLY_HEISTTEAMPROGRESSBITSET").int32 = 268435455
        account.stats("MPPLY_AWD_HST_SAME_TEAM").bool = false
        
        account.stats("MPPLY_HEISTNODEATHPROGREITSET").int32 = 268435455
        account.stats("MPPLY_AWD_HST_ULT_CHAL").bool = false
        if notify then notify.push("Apartment Bonuses", "12M Bonus Enabled (YOUR ACCOUNT)", 2000) end
    else
        account.stats("MPPLY_HEISTFLOWORDERPROGRESS").int32 = 134217727
        account.stats("MPPLY_AWD_HST_ORDER").bool = true
        
        account.stats("MPPLY_HEISTTEAMPROGRESSBITSET").int32 = 134217727
        account.stats("MPPLY_AWD_HST_SAME_TEAM").bool = true
        
        account.stats("MPPLY_HEISTNODEATHPROGREITSET").int32 = 134217727
        account.stats("MPPLY_AWD_HST_ULT_CHAL").bool = true
        if notify then notify.push("Apartment Bonuses", "12M Bonus Disabled", 2000) end
    end
    apartment_bonus_enabled = enable
    return true
end

local function doomsday_complete_preps(act)
    local prefix0 = "MP0_"
    local prefix1 = "MP1_"
    
    local flow, status, notifications
    
    if act == 1 then
        flow = 503
        status = -229383
        notifications = 1557
    elseif act == 2 then
        flow = 240
        status = -229378
        notifications = 1557
    elseif act == 3 then
        flow = 16368
        status = -229380
        notifications = 1557
    else
        if notify then notify.push("Doomsday", "Invalid Act", 2000) end
        return false
    end
    
    account.stats(prefix0 .. "GANGOPS_FLOW_MISSION_PROG").int32 = flow
    account.stats(prefix1 .. "GANGOPS_FLOW_MISSION_PROG").int32 = flow
    account.stats(prefix0 .. "GANGOPS_HEIST_STATUS").int32 = status
    account.stats(prefix1 .. "GANGOPS_HEIST_STATUS").int32 = status
    account.stats(prefix0 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = notifications
    account.stats(prefix1 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = notifications
    
    -- Reload board
    script.locals("gb_gang_ops_planning", 211).int32 = 6
    
    if notify then notify.push("Doomsday", "Preps Completed", 2000) end
    return true
end

local function doomsday_reset_progress()
    local prefix0 = "MP0_"
    local prefix1 = "MP1_"
    
    account.stats(prefix0 .. "GANGOPS_FLOW_MISSION_PROG").int32 = 503
    account.stats(prefix1 .. "GANGOPS_FLOW_MISSION_PROG").int32 = 503
    account.stats(prefix0 .. "GANGOPS_HEIST_STATUS").int32 = 0
    account.stats(prefix1 .. "GANGOPS_HEIST_STATUS").int32 = 0
    account.stats(prefix0 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = 1557
    account.stats(prefix1 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = 1557
    
    -- Reload board
    script.locals("gb_gang_ops_planning", 211).int32 = 6
    
    if notify then notify.push("Doomsday", "Progress Reset", 2000) end
end

local function doomsday_reset_preps()
    local prefix0 = "MP0_"
    local prefix1 = "MP1_"
    
    account.stats(prefix0 .. "GANGOPS_FLOW_MISSION_PROG").int32 = 0
    account.stats(prefix1 .. "GANGOPS_FLOW_MISSION_PROG").int32 = 0
    account.stats(prefix0 .. "GANGOPS_HEIST_STATUS").int32 = 0
    account.stats(prefix1 .. "GANGOPS_HEIST_STATUS").int32 = 0
    account.stats(prefix0 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = 0
    account.stats(prefix1 .. "GANGOPS_FLOW_NOTIFICATIONS").int32 = 0
    
    if script.running("gb_gang_ops_planning") then
        script.locals("gb_gang_ops_planning", 211).int32 = 6
    end
    
    if notify then notify.push("Doomsday", "Preps Reset", 2000) end
end

local function doomsday_reload_board()
    if script.running("gb_gang_ops_planning") then
        script.locals("gb_gang_ops_planning", 211).int32 = 6
        if notify then notify.push("Doomsday", "Board Redrawn", 2000) end
        return true
    else
        if notify then notify.push("Doomsday", "Not in Facility", 2000) end
        return false
    end
end

local function doomsday_force_ready()
    util.create_job(function()
        if script and script.force_host then script.force_host("fm_mission_controller") end
        util.yield(1000)
        script.globals(1883089).int32 = 1
        script.globals(1883405).int32 = 1
        script.globals(1883721).int32 = 1
        if notify then notify.push("Doomsday Launch", "All players ready", 2000) end
    end)
    return true
end

local function doomsday_data_hack()
    if script.running("fm_mission_controller") then
        script.locals("fm_mission_controller", 1541).int32 = 2
        if notify then notify.push("Doomsday Tools", "Data hack completed", 2000) end
        return true
    else
        if notify then notify.push("Doomsday Tools", "Hack not active", 2000) end
        return false
    end
end

local function doomsday_doomsday_hack()
    if script.running("fm_mission_controller") then
        script.locals("fm_mission_controller", 1298 + 135).int32 = 3
        if notify then notify.push("Doomsday Tools", "Doomsday hack completed", 2000) end
        return true
    else
        if notify then notify.push("Doomsday Tools", "Hack not active", 2000) end
        return false
    end
end

local function doomsday_instant_finish()
    if script.force_host("fm_mission_controller") then
        util.yield(1000)
        script.locals("fm_mission_controller", 20395).int32 = 12
        script.locals("fm_mission_controller", 22136).int32 = 150
        script.locals("fm_mission_controller", 29017).int32 = 99999
        script.locals("fm_mission_controller", 32541).int32 = 99999
        script.locals("fm_mission_controller", 32569).int32 = 80
        if notify then notify.push("Doomsday Tools", "Instant Finish Applied", 2000) end
    end
end

-- =========================================================================
-- SOLO LAUNCH FUNCTIONS
-- =========================================================================

local function solo_launch_generic()
    if not script.running("fmmc_launcher") then return false end
    local value = script.locals("fmmc_launcher", 20056 + 34).int32
    if not value or value == 0 then return false end
    local BASE_LOBBY = 794954
    local player_count_global = BASE_LOBBY + 4 + 1 + (value * 95) + 75
    script.globals(player_count_global).int32 = 1
    script.locals("fmmc_launcher", 20056 + 15).int32 = 1
    script.globals(4718592 + 3539).int32 = 1
    script.globals(4718592 + 3540).int32 = 1
    script.globals(4718592 + 3542 + 1).int32 = 1
    script.globals(4718592 + 192451 + 1).int32 = 0
    script.globals(4718592 + 3536).int32 = 1
    script.locals("fmmc_launcher", 20297).int32 = 0
    return true
end

local function solo_launch_reset(heist_type)
    if not script.running("fmmc_launcher") then return false end
    local value = script.locals("fmmc_launcher", 20056 + 34).int32
    if not value or value == 0 then return false end
    local BASE_LOBBY = 794954
    local player_count_global = BASE_LOBBY + 4 + 1 + (value * 95) + 75
    local required_players = 2
    if heist_type == "apartment" then
        local stat = account.stats("HEIST_MISSION_RCONT_ID_1").int32
        required_players = (stat == 1) and 2 or 4
    end
    script.globals(player_count_global).int32 = required_players
    script.locals("fmmc_launcher", 20056 + 15).int32 = required_players
    if heist_type == "doomsday" then
        -- Doomsday specific values
        script.globals(4718592 + 3539).int32 = 1
        script.globals(4718592 + 3540).int32 = 1
        script.globals(4718592 + 3542 + 1).int32 = 2
        script.globals(4718592 + 192451 + 1).int32 = 11
    else
        script.globals(4718592 + 3539).int32 = required_players
        script.globals(4718592 + 3540).int32 = required_players
        script.globals(4718592 + 3542 + 1).int32 = (heist_type == "apartment") and 1 or 2
        script.globals(4718592 + 192451 + 1).int32 = (heist_type == "apartment") and 0 or 11
    end
    script.locals("fmmc_launcher", 20297).int32 = 0
    script.globals(4718592 + 3536).int32 = 1
    return true
end

function Heist.build_ui(ui)
    local heistTab = ui.tab("heist", t("tabs.heist", "Heist"), "ShillenLua/Icons/network.png")
    
    -- ==================== CAYO PERICO (exactly like original lines 5506-5588) ====================
    local gCayoInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 140, "cayo")
    ui.label(gCayoInfo, t("heist.cayo_perico", "Cayo Perico Heist"))
    ui.label(gCayoInfo, t("heist.max_transaction", "Max transaction") .. ": $2,550,000")
    ui.label(gCayoInfo, t("heist.transaction_cooldown", "Transaction cooldown") .. ": 30 min")
    ui.label(gCayoInfo, t("heist.heist_cooldown", "Heist cooldown") .. ": 45 min (skip)")
    
    local gCayoPreps = ui.group(heistTab, t("groups.preps", "Preps"), nil, nil, nil, nil, "cayo")
    ui.button(gCayoPreps, "cayo_unlock_poi", t("heist.unlock_all_poi", "Unlock All POI"), function() cayo_unlock_all_poi() end)
    ui.dropdown(gCayoPreps, "cayo_difficulty", t("heist.difficulty", "Difficulty"), {"Normal", "Hard"}, 1, function(opt)
        if opt == "Normal" then CayoConfig.diff = 126823
        elseif opt == "Hard" then CayoConfig.diff = 131055 end
    end)
    ui.dropdown(gCayoPreps, "cayo_approach", t("heist.approach", "Approach"), {"Submarine", "Longfin", "All Approaches"}, 3, function(opt)
        if opt == "Submarine" then CayoConfig.app = 65283
        elseif opt == "Longfin" then CayoConfig.app = 65345
        elseif opt == "All Approaches" then CayoConfig.app = 65535 end
    end)
    ui.dropdown(gCayoPreps, "cayo_target", t("heist.target", "Target"), {"Tequila", "Necklace", "Bonds", "Pink Diamond", "Madrazo Files", "Panther Statue"}, 6, function(opt)
        local targets = {Tequila = 0, Necklace = 1, Bonds = 2, ["Pink Diamond"] = 3, ["Madrazo Files"] = 4, ["Panther Statue"] = 5}
        CayoConfig.tgt = targets[opt] or 5
    end)
    ui.dropdown(gCayoPreps, "cayo_compound", t("heist.compound_loot", "Compound Loot"), {"Gold", "Coke", "Cash"}, 1, function(opt)
        CayoConfig.sec_comp = string.upper(opt)
    end)
    ui.dropdown(gCayoPreps, "cayo_island", t("heist.island_loot", "Island Loot"), {"Gold", "Coke"}, 1, function(opt)
        CayoConfig.sec_isl = string.upper(opt)
    end)
    ui.button(gCayoPreps, "cayo_apply_preps", t("heist.apply_preps", "Apply Preps"), function() cayo_apply_preps() end)
    ui.button(gCayoPreps, "cayo_reset_preps", t("heist.reset_preps", "Reset Preps"), function() cayo_reset_preps() end)
    
    local gCayoTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "cayo")
    ui.button(gCayoTools, "cayo_tool_voltlab", t("heist.instant_voltlab_hack", "Instant Voltlab Hack"), function()
        -- Like ClickUl: get VOLTLAB_TARGET (793), set VOLTLAB_CURRENT (794) to it and VOLTLAB_STATE (795) to 5
        if script.running("fm_content_island_heist") and script.locals then
            local ref = script.locals("fm_content_island_heist", 793)
            if ref and ref.int32 ~= nil then
                local target = ref.int32
                script.locals("fm_content_island_heist", 794).int32 = target
                script.locals("fm_content_island_heist", 795).int32 = 5
                if notify then notify.push("Cayo Tools", "Voltlab Hack Completed", 2000) end
            else
                if notify then notify.push("Cayo Tools", "Voltlab not active", 2000) end
            end
        else
            if notify then notify.push("Cayo Tools", "Not in Cayo island mission", 2000) end
        end
    end)
    ui.button(gCayoTools, "cayo_tool_password", t("heist.instant_fingerprint_hack", "Instant Fingerprint Hack"), function() cayo_instant_password_hack() end)
    ui.button(gCayoTools, "cayo_tool_plasma", t("heist.bypass_plasma_cutter", "Bypass Plasma Cutter"), function() cayo_bypass_plasma_cutter() end)
    ui.button(gCayoTools, "cayo_tool_drainage", t("heist.bypass_drainage_pipe", "Bypass Drainage Pipe"), function() cayo_bypass_drainage_pipe() end)
    ui.button(gCayoTools, "cayo_tool_reload", t("heist.reload_planning_screen", "Reload Planning Screen"), function()
        script.locals("heist_island_planning", 1570).int32 = 2
        if notify then notify.push("Cayo Tools", "Planning Screen Reloaded", 2000) end
    end)
    ui.button(gCayoTools, "cayo_tool_cooldown", t("heist.remove_cooldown", "Remove Cooldown"), function() cayo_remove_cooldown() end)
    ui.button(gCayoTools, "cayo_tool_finish", t("heist.instant_finish", "Instant Finish"), function() cayo_instant_finish() end)
    ui.button(gCayoTools, "cayo_force_ready", t("heist.force_ready", "Force Ready"), function() cayo_force_ready() end)
    ui.button(gCayoTools, "cayo_fix_board", t("heist.fix_white_board", "Fix White Board"), function()
        script.locals("heist_island_planning", 1570).int32 = 2
        if notify then notify.push("Cayo Tools", "Board Fixed", 2000) end
    end)
    
    local gCayoCuts = ui.group(heistTab, t("groups.cuts", "Cuts"), nil, nil, nil, nil, "cayo")
    ui.slider(gCayoCuts, "cayo_cut_host", t("heist.host_cut", "Host Cut %"), 0, 300, 100, function(val) CayoCutsValues.host = math.floor(val) end, nil, 5)
    ui.slider(gCayoCuts, "cayo_cut_p2", t("heist.player2_cut", "Player 2 Cut %"), 0, 300, 100, function(val) CayoCutsValues.player2 = math.floor(val) end, nil, 5)
    ui.slider(gCayoCuts, "cayo_cut_p3", t("heist.player3_cut", "Player 3 Cut %"), 0, 300, 100, function(val) CayoCutsValues.player3 = math.floor(val) end, nil, 5)
    ui.slider(gCayoCuts, "cayo_cut_p4", t("heist.player4_cut", "Player 4 Cut %"), 0, 300, 100, function(val) CayoCutsValues.player4 = math.floor(val) end, nil, 5)
    ui.button(gCayoCuts, "cayo_cuts_max", t("heist.apply_preset_100", "Apply Preset (100%)"), function()
        CayoCutsValues.host = 100
        CayoCutsValues.player2 = 100
        CayoCutsValues.player3 = 100
        CayoCutsValues.player4 = 100
        cayo_apply_cuts()
    end)
    ui.button(gCayoCuts, "cayo_apply_cuts", t("heist.apply_cuts", "Apply Cuts"), function() cayo_apply_cuts() end)
    
    local gCayoTeleport = ui.group(heistTab, t("groups.teleport", "Teleport"), nil, nil, nil, nil, "cayo")
    ui.button(gCayoTeleport, "cayo_tp_entrance", t("heist.entrance", "Teleport to Entrance"), function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_entrance(BLIP_SPRITES.KOSATKA, "Kosatka")
    end)
    
    -- Teleport - In Residence (like original line 5547-5554)
    local gCayoTpIn = ui.group(heistTab, t("groups.teleport_in_residence", "Teleport - In Residence"), nil, nil, nil, nil, "cayo")
    ui.button(gCayoTpIn, "cayo_tp_target", t("heist.main_target", "Main Target"), function() cayo_teleport("main_target") end)
    ui.button(gCayoTpIn, "cayo_tp_gate", t("heist.gate", "Gate"), function() cayo_teleport("gate") end)
    ui.button(gCayoTpIn, "cayo_tp_residence", t("heist.residence", "Residence"), function() cayo_teleport("residence") end)
    ui.button(gCayoTpIn, "cayo_tp_loot1", t("heist.loot", "Loot") .. " #1", function() cayo_teleport("loot1") end)
    ui.button(gCayoTpIn, "cayo_tp_loot2", t("heist.loot", "Loot") .. " #2", function() cayo_teleport("loot2") end)
    ui.button(gCayoTpIn, "cayo_tp_loot3", t("heist.loot", "Loot") .. " #3", function() cayo_teleport("loot3") end)
    
    -- Teleport - Outside Residence (like original line 5556-5562)
    local gCayoTpOut = ui.group(heistTab, t("groups.teleport_outside_residence", "Teleport - Outside Residence"), nil, nil, nil, nil, "cayo")
    ui.button(gCayoTpOut, "cayo_tp_tunnel", t("heist.underwater_tunnel", "Underwater Tunnel"), function() cayo_teleport("underwater_tunnel") end)
    ui.button(gCayoTpOut, "cayo_tp_center", t("heist.center", "Center"), function() cayo_teleport("center") end)
    ui.button(gCayoTpOut, "cayo_tp_gate_outside", t("heist.gate", "Gate"), function() cayo_teleport("gate_outside") end)
    ui.button(gCayoTpOut, "cayo_tp_airport", t("heist.airport", "Airport"), function() cayo_teleport("airport") end)
    ui.button(gCayoTpOut, "cayo_tp_escape", t("heist.escape", "Escape"), function() cayo_teleport("escape") end)
    
    -- ==================== CASINO ====================
    local gCasinoInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 140, "casino")
    ui.label(gCasinoInfo, t("heist.casino", "Diamond Casino Heist"))
    ui.label(gCasinoInfo, t("heist.max_transaction", "Max transaction") .. ": $3,619,000")
    ui.label(gCasinoInfo, t("heist.transaction_cooldown", "Transaction cooldown") .. ": 30 min")
    
    local gCasinoPreset = ui.group(heistTab, t("groups.preset", "Preset"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoPreset, "preset_silent", t("heist.silent_sneaky", "Silent & Sneaky"), function() apply_silent_sneaky() end)
    ui.button(gCasinoPreset, "preset_big", t("heist.big_con", "The Big Con"), function() apply_big_con() end)
    ui.button(gCasinoPreset, "preset_aggressive", t("heist.aggressive", "Aggressive"), function() apply_aggressive() end)
    ui.button(gCasinoPreset, "preset_reset", t("heist.reset_preparations", "Reset Preparations"), function() reset_heist_preps() end)
    
    local gCasinoTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoTools, "cas_finger", t("heist.fingerprint_hack", "Fingerprint Hack"), function() casino_fingerprint_hack() end)
    ui.button(gCasinoTools, "cas_keypad", t("heist.keypad_hack", "Keypad Hack"), function() casino_instant_keypad_hack() end)
    ui.button(gCasinoTools, "cas_vault", t("heist.vault_drill", "Vault Drill"), function() casino_instant_vault_drill() end)
    ui.button(gCasinoTools, "cas_finish", t("heist.instant_finish", "Instant Finish"), function() casino_instant_finish() end)
    ui.button(gCasinoTools, "cas_cooldown", t("heist.remove_cooldown", "Remove Cooldown"), function() casino_remove_cooldown() end)
    ui.button(gCasinoTools, "cas_lives", t("heist.set_team_lives", "Set Team Lives"), function() casino_set_team_lives() end)
    
    local gCasinoLaunch = ui.group(heistTab, t("groups.launch", "Launch"), nil, nil, nil, nil, "casino")
    ui.toggle(gCasinoLaunch, "cas_solo_launch", t("heist.solo_launch", "Solo Launch"), state.features.solo_launch.casino, function(val)
        state.features.solo_launch.casino = val
    end)
    ui.button(gCasinoLaunch, "cas_force_ready", t("heist.force_ready", "Force Ready"), function() casino_force_ready() end)
    
    local gCasinoManual = ui.group(heistTab, t("groups.manual_preps", "Manual Preps"), nil, nil, nil, nil, "casino")
    ui.dropdown(gCasinoManual, "cas_difficulty", t("heist.difficulty", "Difficulty"), {"Normal", "Hard"}, 1, function(opt)
        CasinoManualPreps.difficulty = (opt == "Normal") and 0 or 1
    end)
    ui.dropdown(gCasinoManual, "cas_approach", t("heist.approach", "Approach"), {"Silent & Sneaky", "The Big Con", "Aggressive"}, 1, function(opt)
        CasinoManualPreps.approach = ({["Silent & Sneaky"]=1, ["The Big Con"]=2, Aggressive=3})[opt] or 1
    end)
    ui.dropdown(gCasinoManual, "cas_target", t("heist.target", "Target"), {"Cash", "Artwork", "Gold", "Diamonds"}, 4, function(opt)
        CasinoManualPreps.target = ({Cash=0, Artwork=2, Gold=1, Diamonds=3})[opt] or 3
    end)
    ui.dropdown(gCasinoManual, "cas_gunman", "Gunman", {"Karl Abolaji", "Gustavo Mota", "Charlie Reed", "Chester McCoy", "Patrick McReary"}, 1, function(opt)
        local gunmen = {["Karl Abolaji"]=1, ["Gustavo Mota"]=2, ["Charlie Reed"]=3, ["Chester McCoy"]=4, ["Patrick McReary"]=5}
        CasinoManualPreps.gunman = gunmen[opt] or 1
    end)
    ui.dropdown(gCasinoManual, "cas_driver", "Driver", {"Karim Denz", "Taliana Martinez", "Eddie Toh", "Zach Nelson", "Chester McCoy"}, 1, function(opt)
        local drivers = {["Karim Denz"]=1, ["Taliana Martinez"]=2, ["Eddie Toh"]=3, ["Zach Nelson"]=4, ["Chester McCoy"]=5}
        CasinoManualPreps.driver = drivers[opt] or 1
    end)
    ui.dropdown(gCasinoManual, "cas_hacker", "Hacker", {"Rickie Lukens", "Christian Feltz", "Yohan Blair", "Avi Schwartzman", "Paige Harris"}, 1, function(opt)
        local hackers = {["Rickie Lukens"]=1, ["Christian Feltz"]=2, ["Yohan Blair"]=3, ["Avi Schwartzman"]=4, ["Paige Harris"]=5}
        CasinoManualPreps.hacker = hackers[opt] or 1
    end)
    ui.dropdown(gCasinoManual, "cas_masks", "Masks", {"None", "Geometric", "Hunter", "Oni Half", "Emoji", "Ornate Skull", "Lucky Pig", "Crackshot", "Gurilla", "Clown", "Animal", "Penalty", "Christmas"}, 1, function(opt)
        local masks = {None=0, Geometric=1, Hunter=2, ["Oni Half"]=3, Emoji=4, ["Ornate Skull"]=5, ["Lucky Pig"]=6, Crackshot=7, Gurilla=8, Clown=9, Animal=10, Penalty=11, Christmas=12}
        CasinoManualPreps.masks = masks[opt] or 0
    end)
    ui.dropdown(gCasinoManual, "cas_keycards", "Keycards", {"None", "Level 1", "Level 2"}, 1, function(opt)
        local keycards = {None=0, ["Level 1"]=1, ["Level 2"]=2}
        CasinoManualPreps.keycards = keycards[opt] or 0
    end)
    ui.button(gCasinoManual, "cas_apply_manual", t("heist.apply_preps", "Apply & Complete Preps"), function() apply_casino_manual_preps() end)
    ui.button(gCasinoManual, "cas_reset_preps", "Reset Preps", function() casino_reset_preps() end)
    ui.button(gCasinoManual, "cas_reload_board", "Redraw Boards", function() casino_reload_board() end)
    ui.button(gCasinoManual, "cas_reset_cooldown", "Reset Cooldown", function() casino_remove_cooldown() end)
    
    local gCasinoCuts = ui.group(heistTab, t("groups.cuts", "Cuts"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoCuts, "cas_auto_cuts_100", "Auto Cuts 100%", function() casino_auto_cuts_100() end, "Automatically set all cuts to 100%")
    ui.slider(gCasinoCuts, "cas_cut_host", t("heist.host_cut", "Host Cut %"), 0, 300, 100, function(val) CutsValues.host = math.floor(val) end, nil, 5)
    ui.slider(gCasinoCuts, "cas_cut_p2", t("heist.player2_cut", "Player 2 Cut %"), 0, 300, 0, function(val) CutsValues.player2 = math.floor(val) end, nil, 5)
    ui.slider(gCasinoCuts, "cas_cut_p3", t("heist.player3_cut", "Player 3 Cut %"), 0, 300, 0, function(val) CutsValues.player3 = math.floor(val) end, nil, 5)
    ui.slider(gCasinoCuts, "cas_cut_p4", t("heist.player4_cut", "Player 4 Cut %"), 0, 300, 0, function(val) CutsValues.player4 = math.floor(val) end, nil, 5)
    ui.button(gCasinoCuts, "cas_apply_cuts", t("heist.apply_cuts", "Apply Cuts"), function() apply_casino_cuts() end)
    
    local gCasinoTeleport = ui.group(heistTab, t("groups.teleport", "Teleport"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoTeleport, "cas_tp_entrance", t("heist.entrance", "Teleport to Entrance"), function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_entrance(BLIP_SPRITES.ARCADE, "Arcade")
    end)
    ui.button(gCasinoTeleport, "cas_tp_planning", "Teleport to Planning Board", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_interior(TELEPORT_COORDS.ARCADE, "Arcade Planning Board")
    end)
    
    local gCasinoTpOut = ui.group(heistTab, t("groups.teleport_outside_casino", "Teleport - Outside Casino"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoTpOut, "cas_tp_tunnel", t("heist.tunnel", "Tunnel"), function() casino_teleport_tunnel() end)
    ui.button(gCasinoTpOut, "cas_tp_staff", t("heist.staff_lobby", "Staff Lobby"), function() casino_teleport_staff_lobby() end)
    
    local gCasinoTpIn = ui.group(heistTab, t("groups.teleport_in_casino", "Teleport - In Casino"), nil, nil, nil, nil, "casino")
    ui.button(gCasinoTpIn, "cas_tp_staff_in", t("heist.staff_lobby", "Staff Lobby"), function() casino_teleport_staff_lobby_inside() end)
    ui.button(gCasinoTpIn, "cas_tp_safe", t("heist.side_safe", "Side Safe"), function() casino_teleport_side_safe() end)
    ui.button(gCasinoTpIn, "cas_tp_door", t("heist.tunnel_door", "Tunnel Door"), function() casino_teleport_tunnel_door() end)
    
    -- ==================== APARTMENT ====================
    local gAptInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 160, "apartment")
    ui.label(gAptInfo, t("heist.apartment", "Apartment Heist"))
    ui.label(gAptInfo, t("heist.max_transaction", "Max transaction") .. ": $3,000,000")
    ui.label(gAptInfo, t("heist.transaction_cooldown", "Transaction cooldown") .. ": 3 min")
    ui.label(gAptInfo, t("heist.criminal_mastermind", "15M possible (Criminal Mastermind)"))
    
    local gAptLaunch = ui.group(heistTab, t("groups.launch", "Launch"), nil, nil, nil, nil, "apartment")
    ui.toggle(gAptLaunch, "apt_solo_launch", t("heist.solo_launch", "Solo Launch"), state.features.solo_launch.apartment, function(val)
        state.features.solo_launch.apartment = val
    end)
    ui.button(gAptLaunch, "apt_force_ready", t("heist.force_ready", "Force Ready"), function() apartment_force_ready() end)
    ui.button(gAptLaunch, "apt_redraw_board", t("heist.redraw_board", "Redraw Board"), function() apartment_redraw_board() end)
    
    local gAptPreps = ui.group(heistTab, t("groups.preps", "Preps"), nil, nil, nil, nil, "apartment")
    ui.button(gAptPreps, "apt_complete_preps", t("heist.complete_preps", "Complete Preps"), function() apartment_complete_preps() end)
    ui.button(gAptPreps, "apt_kill_cd", t("heist.kill_cooldown", "Kill Cooldown"), function() apartment_kill_cooldown() end)
    
    local gAptTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "apartment")
    ui.button(gAptTools, "apt_fleeca_hack", t("heist.fleeca_hack", "Fleeca Hack"), function()
        if script.running("fm_mission_controller") then
            script.locals("fm_mission_controller", 12223 + 24).int32 = 7
            if notify then notify.push("Apartment Tools", "Fleeca Hack Completed", 2000) end
        end
    end)
    ui.button(gAptTools, "apt_fleeca_drill", t("heist.fleeca_drill", "Fleeca Drill"), function()
        if script.running("fm_mission_controller") then
            script.locals("fm_mission_controller", 11760 + 11).float = 100.0
            if notify then notify.push(t("groups.tools", "Tools"), t("notifications.drill_completed", "Drill Completed"), 2000) end
        end
    end)
    ui.button(gAptTools, "apt_pacific_hack", t("heist.pacific_hack", "Pacific Hack"), function()
        if script.running("fm_mission_controller") then
            script.locals("fm_mission_controller", 10111 + 7).int32 = 5
            if notify then notify.push(t("groups.tools", "Tools"), t("notifications.hack_completed", "Hack Completed"), 2000) end
        end
    end)
    ui.button(gAptTools, "apt_unlock_all", t("heist.unlock_all_jobs", "Unlock All Jobs"), function()
        for i = 1, 5 do
            account.stats("HEIST_PLANNING_STAGE" .. i).int32 = -1
        end
        script.globals(1936048).int32 = 2
        if notify then notify.push(t("groups.tools", "Tools"), t("notifications.all_jobs_unlocked", "All Jobs Unlocked"), 2000) end
    end)
    
    local gAptFinish = ui.group(heistTab, t("groups.instant_finish", "Instant Finish"), nil, nil, nil, nil, "apartment")
    ui.button(gAptFinish, "apt_finish_pacific", t("heist.pacific_standard", "Instant Finish (Pacific Standard)"), function()
        if script.running("fm_mission_controller") then
            if script.force_host("fm_mission_controller") then
                util.yield(1000)
                script.locals("fm_mission_controller", 20395).int32 = 12
                script.locals("fm_mission_controller", 20395 + 1740 + 1).int32 = 80
                script.locals("fm_mission_controller", 20395 + 2686).int32 = 10000000
                script.locals("fm_mission_controller", 29016 + 1).int32 = 99999
                script.locals("fm_mission_controller", 32472 + 1 + 68).int32 = 99999
                if notify then notify.push("Apartment Tools", "Pacific Standard Instant Finish", 2000) end
            end
        end
    end)
    ui.button(gAptFinish, "apt_finish_other", t("heist.other_heists", "Instant Finish (Other)"), function()
        if script.running("fm_mission_controller") then
            if script.force_host("fm_mission_controller") then
                util.yield(1000)
                script.locals("fm_mission_controller", 20395).int32 = 12
                script.locals("fm_mission_controller", 22136).int32 = 150
                script.locals("fm_mission_controller", 29017).int32 = 99999
                script.locals("fm_mission_controller", 32541).int32 = 99999
                if notify then notify.push(t("groups.tools", "Tools"), t("notifications.instant_finish_applied", "Instant Finish Applied"), 2000) end
            end
        end
    end)
    
    local gAptTeleport = ui.group(heistTab, t("groups.teleport", "Teleport"), nil, nil, nil, nil, "apartment")
    ui.button(gAptTeleport, "apt_tp_entrance", t("heist.entrance", "Teleport to Entrance"), function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        -- Use fixed apartment interior coords (blip 40 can resolve to Maze Bank CEO)
        teleport_to_interior(TELEPORT_COORDS.APARTMENT, "Apartment entrance", nil)
    end)
    ui.button(gAptTeleport, "apt_tp_board", t("heist.heist_board", "Teleport to Heist Board"), function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        -- Apartment heist board: same interior, heading 173.376 (like ClickUl)
        teleport_to_interior(TELEPORT_COORDS.APARTMENT, "Apartment Heist Board", 173.376)
    end)
    
    local gAptCuts = ui.group(heistTab, t("groups.cuts", "Cuts"), nil, nil, nil, nil, "apartment")
    ui.slider(gAptCuts, "apt_cut_p1", t("heist.host_cut", "Host Cut %"), 0, 1500, 100, function(val) ApartmentCutsValues.player1 = math.floor(val) end, nil, 10)
    ui.slider(gAptCuts, "apt_cut_p2", t("heist.player2_cut", "Player 2 Cut %"), 0, 1500, 0, function(val) ApartmentCutsValues.player2 = math.floor(val) end, nil, 10)
    ui.slider(gAptCuts, "apt_cut_p3", t("heist.player3_cut", "Player 3 Cut %"), 0, 1500, 0, function(val) ApartmentCutsValues.player3 = math.floor(val) end, nil, 10)
    ui.slider(gAptCuts, "apt_cut_p4", t("heist.player4_cut", "Player 4 Cut %"), 0, 1500, 0, function(val) ApartmentCutsValues.player4 = math.floor(val) end, nil, 10)
    ui.button(gAptCuts, "apt_apply_cuts", t("heist.apply_cuts", "Apply Cuts"), function()
        local base_global = 1936013
        local base_local = 1937981
        local total_cut = ApartmentCutsValues.player1 + ApartmentCutsValues.player2 + ApartmentCutsValues.player3 + ApartmentCutsValues.player4
        local over_cap = total_cut - 100
        if over_cap > 0 then 
            script.globals(base_global + 1 + 1).int32 = -over_cap 
        else 
            script.globals(base_global + 1 + 1).int32 = 0 
        end
        script.globals(base_global + 1 + 2).int32 = ApartmentCutsValues.player2
        script.globals(base_global + 1 + 3).int32 = ApartmentCutsValues.player3
        script.globals(base_global + 1 + 4).int32 = ApartmentCutsValues.player4
        script.globals(base_local + 3008 + 1).int32 = ApartmentCutsValues.player1
        script.globals(base_local + 3008 + 2).int32 = ApartmentCutsValues.player2
        script.globals(base_local + 3008 + 3).int32 = ApartmentCutsValues.player3
        script.globals(base_local + 3008 + 4).int32 = ApartmentCutsValues.player4
        if notify then notify.push("Apartment Cuts", "Cuts Applied!", 2000) end
    end)
    
    -- Bonuses Group
    local gAptBonuses = ui.group(heistTab, t("groups.bonuses", "Bonuses"), nil, nil, nil, nil, "apartment")
    ui.toggle(gAptBonuses, "apt_12m_bonus", t("heist.bonus_12m", "12M Bonus (Your Account)"), apartment_bonus_enabled, function(val)
        apartment_12mil_bonus(val)
    end, t("heist.bonus_12m_desc", "Each player must enable this on their own account"))
    
    -- ==================== DOOMSDAY ====================
    local gDoomInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 160, "doomsday")
    ui.label(gDoomInfo, t("heist.doomsday", "Doomsday Heist"))
    ui.label(gDoomInfo, t("heist.max_transaction", "Max transaction") .. ": $2,550,000")
    ui.label(gDoomInfo, t("heist.transaction_cooldown", "Transaction cooldown") .. ": 30 min")
    ui.label(gDoomInfo, "2 transactions in 30 min possible")
    ui.label(gDoomInfo, t("heist.heist_cooldown", "Heist cooldown") .. ": unknown")
    
    local gDoomPreps = ui.group(heistTab, t("groups.prep_presets", "Prep Presets"), nil, nil, nil, nil, "doomsday")
    ui.button(gDoomPreps, "doom_preset_act1", "Preset Act I: The Data Breaches", function()
        doomsday_complete_preps(1)
    end)
    ui.button(gDoomPreps, "doom_preset_act2", "Preset Act II: The Bogdan Problem", function()
        doomsday_complete_preps(2)
    end)
    ui.button(gDoomPreps, "doom_preset_act3", "Preset Act III: The Doomsday Scenario", function()
        doomsday_complete_preps(3)
    end)
    ui.button(gDoomPreps, "doom_reset", t("heist.reset_heist", "Reset Doomsday Heist"), function()
        doomsday_reset_progress()
    end)
    ui.button(gDoomPreps, "doom_reset_preps", "Reset Preps", function()
        doomsday_reset_preps()
    end)
    ui.button(gDoomPreps, "doom_reload_board", "Reload Board", function()
        doomsday_reload_board()
    end)
    
    local gDoomLaunch = ui.group(heistTab, t("groups.launch", "Launch"), nil, nil, nil, nil, "doomsday")
    ui.toggle(gDoomLaunch, "doom_solo_launch", t("heist.solo_launch", "Solo Launch"), state.features.solo_launch.doomsday, function(val)
        state.features.solo_launch.doomsday = val
    end)
    ui.button(gDoomLaunch, "doom_force_ready", t("heist.force_ready", "Force Ready"), function() doomsday_force_ready() end)
    
    local gDoomCuts = ui.group(heistTab, t("groups.cuts", "Cuts"), nil, nil, nil, nil, "doomsday")
    ui.slider(gDoomCuts, "doom_cut_p1", "Player 1", 0, 300, 100, function(val) DoomsdayCutsValues.player1 = math.floor(val) end, nil, 10)
    ui.slider(gDoomCuts, "doom_cut_p2", "Player 2", 0, 300, 100, function(val) DoomsdayCutsValues.player2 = math.floor(val) end, nil, 10)
    ui.slider(gDoomCuts, "doom_cut_p3", "Player 3", 0, 300, 100, function(val) DoomsdayCutsValues.player3 = math.floor(val) end, nil, 10)
    ui.slider(gDoomCuts, "doom_cut_p4", "Player 4", 0, 300, 100, function(val) DoomsdayCutsValues.player4 = math.floor(val) end, nil, 10)
    ui.button(gDoomCuts, "doom_preset_100", t("heist.apply_preset_100", "Apply Preset (100%)"), function()
        DoomsdayCutsValues.player1 = 100
        DoomsdayCutsValues.player2 = 100
        DoomsdayCutsValues.player3 = 100
        DoomsdayCutsValues.player4 = 100
        if notify then notify.push("Doomsday Cuts", "Preset applied (all 100%)", 2000) end
    end)
    ui.button(gDoomCuts, "doom_apply_cuts", t("heist.apply_cuts", "Apply Cuts"), function()
        script.globals(1969406).int32 = DoomsdayCutsValues.player1
        script.globals(1969407).int32 = DoomsdayCutsValues.player2
        script.globals(1969408).int32 = DoomsdayCutsValues.player3
        script.globals(1969409).int32 = DoomsdayCutsValues.player4
        if notify then notify.push("Doomsday Cuts", "Cuts Applied", 2000) end
    end)
    
    local gDoomTeleport = ui.group(heistTab, t("groups.teleport", "Teleport"), nil, nil, nil, nil, "doomsday")
    ui.button(gDoomTeleport, "doom_tp_entrance", t("heist.entrance", "Teleport to Entrance"), function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        -- Jak w ClickUl: teleport do blipa Facility (wejście), nie do stałych współrzędnych interioru
        teleport_to_entrance(BLIP_SPRITES.FACILITY, "Facility")
    end)
    ui.button(gDoomTeleport, "doom_tp_screen", "Teleport to Screen", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        -- Jak w ClickUl: Doomsday używa Heist blip (428) + heading 325.726
        teleport_to_heist_blip(325.726, "Doomsday Screen")
    end)
    
    local gDoomTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "doomsday")
    ui.button(gDoomTools, "doom_data_hack", t("heist.data_hack", "Data Hack"), function()
        doomsday_data_hack()
    end)
    ui.button(gDoomTools, "doom_doomsday_hack", t("heist.doomsday_hack", "Doomsday Hack"), function()
        doomsday_doomsday_hack()
    end)
    ui.button(gDoomTools, "doom_instant_finish", t("heist.instant_finish", "Instant Finish"), function()
        doomsday_instant_finish()
    end)
    
    -- ==================== AGENCY ====================
    
    -- Agency Functions
    local function agency_complete_preps(contract)
        if not account or not account.stats then return false end
        
        -- Get current character (0 or 1)
        local char = 0
        if script and script.globals then
            char = script.globals(MPGlobal).int32 or 0
        end
        if char ~= 0 and char ~= 1 then char = 0 end
        local prefix = "MP" .. char .. "_"
        
        account.stats(prefix .. AGENCY_STATS.STORY_BS).int32 = contract
        
        -- Set story strand based on contract progress
        local strand_value = -1
        if contract < 18 then
            strand_value = 0
        elseif contract < 128 then
            strand_value = 1
        elseif contract < 2044 then
            strand_value = 2
        end
        
        account.stats(prefix .. AGENCY_STATS.STORY_STRAND).int32 = strand_value
        account.stats(prefix .. AGENCY_STATS.GENERAL_BS).int32 = -1     -- -1 unlocks all
        account.stats(prefix .. AGENCY_STATS.COMPLETED_BS).int32 = -1   -- -1 completes all
        
        if notify then notify.push("Agency", "Agency preps completed", 2000) end
        return true
    end
    
    local function agency_set_payout(payout)
        if not script or not script.globals then return false end
        
        script.globals(AGENCY_GLOBALS.PAYOUT).int32 = payout
        
        if notify then notify.push("Agency", "Agency payout set to: $" .. payout, 2000) end
        return true
    end
    
    local function agency_reset_cooldown()
        if not account or not account.stats then return false end
        if not script or not script.globals then return false end
        
        -- Get current character (0 or 1)
        local char = 0
        if script.globals then
            char = script.globals(MPGlobal).int32 or 0
        end
        if char ~= 0 and char ~= 1 then char = 0 end
        local prefix = "MP" .. char .. "_"
        
        account.stats(prefix .. AGENCY_STATS.STORY_COOLDOWN).int32 = -1
        account.stats(prefix .. AGENCY_STATS.SECURITY_COOLDOWN).int32 = -1
        account.stats(prefix .. AGENCY_STATS.PAYPHONE_COOLDOWN).int32 = 0
        
        -- Reset global cooldowns
        script.globals(AGENCY_GLOBALS.PAYPHONE_COOLDOWN).int32 = 0
        script.globals(AGENCY_GLOBALS.PAYPHONE_SECURITY_COOLDOWN).int32 = 0
        
        if notify then notify.push("Agency", "Agency cooldowns reset", 2000) end
        return true
    end
    
    local function agency_instant_finish()
        if not script or not script.locals then return false end
        
        if script.running(AGENCY_SCRIPTS.MISSION) then
            if script.force_host(AGENCY_SCRIPTS.MISSION) then
                script.locals(AGENCY_SCRIPTS.MISSION, AGENCY_LOCALS.FINISH_STEP1).int32 = AGENCY_FINISH_VALUES.STEP1
                script.locals(AGENCY_SCRIPTS.MISSION, AGENCY_LOCALS.FINISH_STEP2).int32 = AGENCY_FINISH_VALUES.STEP2
                if notify then notify.push("Agency", "Agency instant finish", 2000) end
                return true
            end
        end
        
        if notify then notify.push("Agency", "Agency script not running", 2000) end
        return false
    end
    
    local gAgencyInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 140, "agency")
    ui.label(gAgencyInfo, "Agency")
    ui.label(gAgencyInfo, t("heist.max_transaction", "Max transaction") .. ": $2,500,000")
    
    -- Build option names for dropdown
    local agency_contract_names = {}
    for _, opt in ipairs(AGENCY_CONTRACTS) do
        table.insert(agency_contract_names, opt[1])
    end
    
    -- Preps Section
    local gAgencyPreps = ui.group(heistTab, "Preps", nil, nil, nil, nil, "agency")
    ui.dropdown(gAgencyPreps, "agency_contract", "Contract", agency_contract_names, AgencyState.contract_idx, function(opt)
        AgencyState.contract_idx = opt
    end)
    ui.button(gAgencyPreps, "agency_complete_preps", "Complete Preps", function()
        local contract = AGENCY_CONTRACTS[AgencyState.contract_idx]
        if contract then
            agency_complete_preps(contract[2])
        end
    end)
    ui.button(gAgencyPreps, "agency_reset_cooldown", "Reset Cooldown", function()
        agency_reset_cooldown()
    end)
    
    -- Payout Section
    local gAgencyPayout = ui.group(heistTab, "Payout", nil, nil, nil, nil, "agency")
    ui.slider(gAgencyPayout, "agency_payout", "Payout Amount", 0, 2500000, AgencyState.payout, function(val)
        AgencyState.payout = math.floor(val)
    end, nil, 50000)
    ui.button(gAgencyPayout, "agency_payout_max", "Max", function()
        AgencyState.payout = 2500000
    end)
    ui.button(gAgencyPayout, "agency_payout_apply", "Apply", function()
        agency_set_payout(AgencyState.payout)
    end)
    
    -- Misc Section
    local gAgencyMisc = ui.group(heistTab, "Misc", nil, nil, nil, nil, "agency")
    ui.button(gAgencyMisc, "agency_tp_entrance", "Teleport to Entrance", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_entrance(BLIP_SPRITES.AGENCY, "Agency")
    end)
    ui.button(gAgencyMisc, "agency_instant_finish", "Instant Finish", function()
        agency_instant_finish()
    end)
    
    -- ==================== AUTO SHOP ====================
    
    -- Auto Shop Functions
    local function autoshop_complete_preps(contract)
        if not account or not account.stats then return false end
        
        -- Get current character (0 or 1)
        local char = 0
        if script and script.globals then
            char = script.globals(MPGlobal).int32 or 0
        end
        if char ~= 0 and char ~= 1 then char = 0 end
        local prefix = "MP" .. char .. "_"
        
        account.stats(prefix .. AUTOSHOP_STATS.CURRENT).int32 = contract
        
        local gen_bs = (contract == 1) and 4351 or 12543
        account.stats(prefix .. AUTOSHOP_STATS.GEN_BS).int32 = gen_bs
        
        if notify then notify.push("Auto Shop", "Auto Shop preps completed", 2000) end
        return true
    end
    
    local function autoshop_set_payout(payout)
        if not script or not script.tunables then return false end
        
        for _, tunable_name in ipairs(AUTOSHOP_TUNABLES.PAYOUT) do
            script.tunables(tunable_name).int32 = payout
        end
        
        if notify then notify.push("Auto Shop", "Auto Shop payout set to: $" .. payout, 2000) end
        return true
    end
    
    local function autoshop_reset_preps()
        if not account or not account.stats then return false end
        if not script or not script.locals then return false end
        
        -- Get current character (0 or 1)
        local char = 0
        if script.globals then
            char = script.globals(MPGlobal).int32 or 0
        end
        if char ~= 0 and char ~= 1 then char = 0 end
        local prefix = "MP" .. char .. "_"
        
        account.stats(prefix .. AUTOSHOP_STATS.GEN_BS).int32 = 12467
        
        -- Reload board
        if script.running(AUTOSHOP_SCRIPTS.PLANNING) then
            script.locals(AUTOSHOP_SCRIPTS.PLANNING, AUTOSHOP_LOCALS.BOARD_RELOAD).int32 = 2
        end
        
        if notify then notify.push("Auto Shop", "Auto Shop preps reset", 2000) end
        return true
    end
    
    local function autoshop_redraw_board()
        if not script or not script.locals then return false end
        
        if script.running(AUTOSHOP_SCRIPTS.PLANNING) then
            script.locals(AUTOSHOP_SCRIPTS.PLANNING, AUTOSHOP_LOCALS.BOARD_RELOAD).int32 = 2
            if notify then notify.push("Auto Shop", "Board redrawn", 2000) end
            return true
        end
        
        if notify then notify.push("Auto Shop", "Not in Auto Shop", 2000) end
        return false
    end
    
    local function autoshop_kill_cooldown()
        if not script or not script.tunables then return false end
        
        script.tunables(AUTOSHOP_TUNABLES.COOLDOWN).int32 = 0
        
        if notify then notify.push("Auto Shop", "Cooldown reset", 2000) end
        return true
    end
    
    local function autoshop_instant_finish()
        if not script or not script.locals then return false end
        
        if script.running(AUTOSHOP_SCRIPTS.MISSION) then
            if script.force_host(AUTOSHOP_SCRIPTS.MISSION) then
                script.locals(AUTOSHOP_SCRIPTS.MISSION, AUTOSHOP_LOCALS.FINISH_STEP1).int32 = AUTOSHOP_FINISH_VALUES.STEP1
                script.locals(AUTOSHOP_SCRIPTS.MISSION, AUTOSHOP_LOCALS.FINISH_STEP2).int32 = AUTOSHOP_FINISH_VALUES.STEP2
                if notify then notify.push("Auto Shop", "Auto Shop instant finish", 2000) end
                return true
            end
        end
        
        if notify then notify.push("Auto Shop", "Auto Shop script not running", 2000) end
        return false
    end
    
    local gAutoshopInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 140, "autoshop")
    ui.label(gAutoshopInfo, "Auto Shop")
    ui.label(gAutoshopInfo, t("heist.max_transaction", "Max transaction") .. ": $2,200,000")
    
    -- Build option names for dropdown
    local contract_names = {}
    for _, opt in ipairs(AUTOSHOP_CONTRACTS) do
        table.insert(contract_names, opt[1])
    end
    
    -- Preps Section
    local gAutoshopPreps = ui.group(heistTab, "Preps", nil, nil, nil, nil, "autoshop")
    ui.dropdown(gAutoshopPreps, "autoshop_contract", "Contract", contract_names, AutoshopState.contract_idx, function(opt)
        AutoshopState.contract_idx = opt
    end)
    ui.button(gAutoshopPreps, "autoshop_apply_complete", "Apply & Complete Preps", function()
        local contract = AUTOSHOP_CONTRACTS[AutoshopState.contract_idx]
        if contract then
            autoshop_complete_preps(contract[2])
        end
    end)
    ui.button(gAutoshopPreps, "autoshop_reset_preps", "Reset Preps", function()
        autoshop_reset_preps()
    end)
    ui.button(gAutoshopPreps, "autoshop_redraw_board", "Redraw Board", function()
        autoshop_redraw_board()
    end)
    ui.button(gAutoshopPreps, "autoshop_kill_cooldown", "Kill Cooldown", function()
        autoshop_kill_cooldown()
    end)
    
    -- Payout Section
    local gAutoshopPayout = ui.group(heistTab, "Payout", nil, nil, nil, nil, "autoshop")
    ui.slider(gAutoshopPayout, "autoshop_payout", "Payout Amount", 0, 2200000, AutoshopState.payout, function(val)
        AutoshopState.payout = math.floor(val)
    end, nil, 50000)
    ui.button(gAutoshopPayout, "autoshop_payout_max", "Max", function()
        AutoshopState.payout = 2200000
    end)
    ui.button(gAutoshopPayout, "autoshop_payout_apply", "Apply", function()
        autoshop_set_payout(AutoshopState.payout)
    end)
    
    -- Misc Section
    local gAutoshopMisc = ui.group(heistTab, "Misc", nil, nil, nil, nil, "autoshop")
    ui.button(gAutoshopMisc, "autoshop_tp_entrance", "Teleport to Entrance", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_entrance(BLIP_SPRITES.AUTOSHOP, "Auto Shop")
    end)
    ui.button(gAutoshopMisc, "autoshop_tp_board", "Teleport to Contract Board", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_interior(TELEPORT_COORDS.AUTOSHOP, "Auto Shop Contract Board")
    end)
    ui.button(gAutoshopMisc, "autoshop_instant_finish", "Instant Finish", function()
        autoshop_instant_finish()
    end)
    
    -- ==================== SALVAGE YARD ====================
    
    -- Salvage Yard Functions
    local function salvage_set_slot(slot, robbery_idx, vehicle_idx)
        if not script or not script.tunables then return false end
        
        local robbery = SALVAGE_ROBBERIES[robbery_idx]
        local vehicle = SALVAGE_VEHICLES[vehicle_idx]
        
        if not robbery or not vehicle then return false end
        
        if slot == 1 then
            script.tunables(SALVAGE_TUNABLES.SLOT1_ROBBERY_TYPE).int32 = robbery[2]
            script.tunables(SALVAGE_TUNABLES.SLOT1_VEHICLE_TYPE).int32 = vehicle[2]
            script.tunables(SALVAGE_TUNABLES.SLOT1_KEEP).int32 = 1
        elseif slot == 2 then
            script.tunables(SALVAGE_TUNABLES.SLOT2_ROBBERY_TYPE).int32 = robbery[2]
            script.tunables(SALVAGE_TUNABLES.SLOT2_VEHICLE_TYPE).int32 = vehicle[2]
            script.tunables(SALVAGE_TUNABLES.SLOT2_KEEP).int32 = 1
        elseif slot == 3 then
            script.tunables(SALVAGE_TUNABLES.SLOT3_ROBBERY_TYPE).int32 = robbery[2]
            script.tunables(SALVAGE_TUNABLES.SLOT3_VEHICLE_TYPE).int32 = vehicle[2]
            script.tunables(SALVAGE_TUNABLES.SLOT3_KEEP).int32 = 1
        end
        
        if notify then notify.push("Salvage Yard", "Slot " .. slot .. " configured", 2000) end
        return true
    end
    
    local function salvage_kill_cooldown()
        if not script or not script.tunables then return false end
        
        -- Reset cooldown tunables (they are tunable names, not stats)
        script.tunables(SALVAGE_TUNABLES.COOLDOWN_ROBBERY).int32 = 0
        script.tunables(SALVAGE_TUNABLES.COOLDOWN_CFR).int32 = 0
        
        if notify then notify.push("Salvage Yard", "Cooldown reset", 2000) end
        return true
    end
    
    local function salvage_reload_board()
        if not script or not script.locals then return false end
        
        if script.running(SALVAGE_SCRIPTS.PLANNING) then
            script.locals(SALVAGE_SCRIPTS.PLANNING, SALVAGE_LOCALS.BOARD_RELOAD).int32 = 2
            if notify then notify.push("Salvage Yard", "Board redrawn", 2000) end
            return true
        end
        
        if notify then notify.push("Salvage Yard", "Not in Salvage Yard", 2000) end
        return false
    end
    
    local function salvage_force_start()
        if not script or not script.locals then return false end
        
        if script.running(SALVAGE_SCRIPTS.PLANNING) then
            script.locals(SALVAGE_SCRIPTS.PLANNING, SALVAGE_LOCALS.FORCE_START).int32 = 2
            if notify then notify.push("Salvage Yard", "Force started", 2000) end
            return true
        end
        
        if notify then notify.push("Salvage Yard", "Not in Salvage Yard", 2000) end
        return false
    end
    
    local function salvage_complete_preps()
        if not account or not account.stats then return false end
        
        account.stats("MP0_" .. SALVAGE_STATS.GEN_BS).int32 = -1
        account.stats("MP1_" .. SALVAGE_STATS.GEN_BS).int32 = -1
        account.stats("MP0_" .. SALVAGE_STATS.SCOPE_BS).int32 = -1
        account.stats("MP1_" .. SALVAGE_STATS.SCOPE_BS).int32 = -1
        account.stats("MP0_" .. SALVAGE_STATS.FM_PROG).int32 = -1
        account.stats("MP1_" .. SALVAGE_STATS.FM_PROG).int32 = -1
        account.stats("MP0_" .. SALVAGE_STATS.INST_PROG).int32 = -1
        account.stats("MP1_" .. SALVAGE_STATS.INST_PROG).int32 = -1
        
        if notify then notify.push("Salvage Yard", "Preps completed", 2000) end
        return true
    end
    
    local function salvage_instant_finish()
        if not script or not script.locals then return false end
        
        local running_script = nil
        local step1, step2 = nil, nil
        
        if script.running(SALVAGE_SCRIPTS.CARGO) then
            running_script = SALVAGE_SCRIPTS.CARGO
            step1 = SALVAGE_LOCALS.CARGO_STEP1
            step2 = SALVAGE_LOCALS.CARGO_STEP2
        elseif script.running(SALVAGE_SCRIPTS.POLICE) then
            running_script = SALVAGE_SCRIPTS.POLICE
            step1 = SALVAGE_LOCALS.POLICE_STEP1
            step2 = SALVAGE_LOCALS.POLICE_STEP2
        elseif script.running(SALVAGE_SCRIPTS.ARENA) then
            running_script = SALVAGE_SCRIPTS.ARENA
            step1 = SALVAGE_LOCALS.ARENA_STEP1
            step2 = SALVAGE_LOCALS.ARENA_STEP2
        elseif script.running(SALVAGE_SCRIPTS.CASINO) then
            running_script = SALVAGE_SCRIPTS.CASINO
            step1 = SALVAGE_LOCALS.CASINO_STEP1
            step2 = SALVAGE_LOCALS.CASINO_STEP2
        elseif script.running(SALVAGE_SCRIPTS.SUBMARINE) then
            running_script = SALVAGE_SCRIPTS.SUBMARINE
            step1 = SALVAGE_LOCALS.SUBMARINE_STEP1
            step2 = SALVAGE_LOCALS.SUBMARINE_STEP2
        end
        
        if not running_script then
            if notify then notify.push("Salvage Yard", "Not in Salvage Yard mission", 2000) end
            return false
        end
        
        -- Same as ClickUl SALVAGE_FINISH: step1=4, step2=5 (completes mission)
        if step1 and step2 then
            script.locals(running_script, step1).int32 = 4
            script.locals(running_script, step2).int32 = 5
            if notify then notify.push("Salvage Yard", "Finishing mission...", 2000) end
            return true
        end
        
        return false
    end
    
    local gSalvageInfo = ui.group(heistTab, t("groups.info", "Info"), nil, nil, nil, 140, "salvage")
    ui.label(gSalvageInfo, "Salvage Yard")
    ui.label(gSalvageInfo, t("heist.max_transaction", "Max transaction") .. ": $2,100,000")
    
    -- Build option names for combos
    local robbery_names = {}
    for _, opt in ipairs(SALVAGE_ROBBERIES) do
        table.insert(robbery_names, opt[1])
    end
    
    local vehicle_names = {}
    for _, opt in ipairs(SALVAGE_VEHICLES) do
        table.insert(vehicle_names, opt[1])
    end
    
    -- Slot 1
    local gSalvageSlot1 = ui.group(heistTab, "Slot 1", nil, nil, nil, nil, "salvage")
    ui.dropdown(gSalvageSlot1, "salvage_slot1_robbery", "Robbery", robbery_names, SalvageState.slot1_robbery_idx, function(opt)
        SalvageState.slot1_robbery_idx = opt
    end)
    ui.dropdown(gSalvageSlot1, "salvage_slot1_vehicle", "Vehicle", vehicle_names, SalvageState.slot1_vehicle_idx, function(opt)
        SalvageState.slot1_vehicle_idx = opt
    end)
    ui.button(gSalvageSlot1, "salvage_apply_slot1", "Apply Slot 1", function()
        salvage_set_slot(1, SalvageState.slot1_robbery_idx, SalvageState.slot1_vehicle_idx)
    end)
    
    -- Misc Section
    local gSalvageMisc = ui.group(heistTab, "Misc", nil, nil, nil, nil, "salvage")
    ui.button(gSalvageMisc, "salvage_tp_entrance", "Teleport to Entrance", function()
        if os.clock() < teleport_cooldown then return end
        teleport_cooldown = os.clock() + 1.0
        teleport_to_entrance(BLIP_SPRITES.SALVAGE, "Salvage Yard")
    end)
    ui.button(gSalvageMisc, "salvage_instant_finish", "Instant Finish", function()
        salvage_instant_finish()
    end)
    
    -- Slot 2
    local gSalvageSlot2 = ui.group(heistTab, "Slot 2", nil, nil, nil, nil, "salvage")
    ui.dropdown(gSalvageSlot2, "salvage_slot2_robbery", "Robbery", robbery_names, SalvageState.slot2_robbery_idx, function(opt)
        SalvageState.slot2_robbery_idx = opt
    end)
    ui.dropdown(gSalvageSlot2, "salvage_slot2_vehicle", "Vehicle", vehicle_names, SalvageState.slot2_vehicle_idx, function(opt)
        SalvageState.slot2_vehicle_idx = opt
    end)
    ui.button(gSalvageSlot2, "salvage_apply_slot2", "Apply Slot 2", function()
        salvage_set_slot(2, SalvageState.slot2_robbery_idx, SalvageState.slot2_vehicle_idx)
    end)
    
    -- Preps Section
    local gSalvagePreps = ui.group(heistTab, "Preps", nil, nil, nil, nil, "salvage")
    ui.button(gSalvagePreps, "salvage_complete_preps", "Complete Preps", function()
        salvage_complete_preps()
    end)
    ui.button(gSalvagePreps, "salvage_kill_cooldown", "Kill Cooldown", function()
        salvage_kill_cooldown()
    end)
    ui.button(gSalvagePreps, "salvage_reload_board", "Reload Board", function()
        salvage_reload_board()
    end)
    ui.button(gSalvagePreps, "salvage_force_start", "Force Start", function()
        salvage_force_start()
    end)
    
    -- Slot 3
    local gSalvageSlot3 = ui.group(heistTab, "Slot 3", nil, nil, nil, nil, "salvage")
    ui.dropdown(gSalvageSlot3, "salvage_slot3_robbery", "Robbery", robbery_names, SalvageState.slot3_robbery_idx, function(opt)
        SalvageState.slot3_robbery_idx = opt
    end)
    ui.dropdown(gSalvageSlot3, "salvage_slot3_vehicle", "Vehicle", vehicle_names, SalvageState.slot3_vehicle_idx, function(opt)
        SalvageState.slot3_vehicle_idx = opt
    end)
    ui.button(gSalvageSlot3, "salvage_apply_slot3", "Apply Slot 3", function()
        salvage_set_slot(3, SalvageState.slot3_robbery_idx, SalvageState.slot3_vehicle_idx)
    end)
    
    -- ==================== CLUCKIN BELL ====================
    local gCluckinTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "cluckin")
    ui.button(gCluckinTools, "cluckin_skip_finale", t("heist.skip_to_finale", "Skip to Finale"), function()
        account.stats("MP0_SALV23_INST_PROG").int32 = 31
        account.stats("MP1_SALV23_INST_PROG").int32 = 31
        local other_stats = { "SALV23_GEN_BS", "SALV23_SCOPE_BS", "SALV23_FM_PROG" }
        for _, stat in ipairs(other_stats) do
            account.stats("MP0_" .. stat).int32 = -1
            account.stats("MP1_" .. stat).int32 = -1
        end
        if notify then notify.push(t("heist.cluckin_bell", "Cluckin Bell"), t("common.success", "Success"), 2000) end
    end)
    ui.button(gCluckinTools, "cluckin_remove_cooldown", t("heist.remove_cooldown", "Remove Cooldown"), function()
        account.stats("MP0_SALV23_CFR_COOLDOWN").int32 = -1
        account.stats("MP1_SALV23_CFR_COOLDOWN").int32 = -1
        if notify then notify.push(t("heist.cluckin_bell", "Cluckin Bell"), t("notifications.cooldown_removed", "Cooldown Removed"), 2000) end
    end)
    ui.button(gCluckinTools, "cluckin_reset_progress", t("heist.reset_progress", "Reset Progress"), function()
        account.stats("MP0_SALV23_INST_PROG").int32 = 0
        account.stats("MP1_SALV23_INST_PROG").int32 = 0
        if notify then notify.push(t("heist.cluckin_bell", "Cluckin Bell"), t("common.success", "Success"), 2000) end
    end)
    ui.button(gCluckinTools, "cluckin_instant_finish", t("heist.instant_finish", "Instant Finish"), function()
        if script.running("circuitblockhack") then
            script.locals("circuitblockhack", 62).int32 = 2
        end
        if script.running("word_hack") then
            script.locals("word_hack", 106).int32 = 5
        end
        if script.running("fm_mission_controller_2020") then
            local base = 48794
            script.locals("fm_mission_controller_2020", base + 1777).int32 = 999999
            script.locals("fm_mission_controller_2020", base + 1778).int32 = 999999
            script.locals("fm_mission_controller_2020", base + 1062).int32 = 5
            script.locals("fm_mission_controller_2020", 48794).int32 = script.locals("fm_mission_controller_2020", 48794).int32 | (1 << 7)
            local win_flags = (1 << 9) | (1 << 10) | (1 << 11) | (1 << 12) | (1 << 16)
            script.locals("fm_mission_controller_2020", base + 1).int32 = script.locals("fm_mission_controller_2020", base + 1).int32 | win_flags
        end
        if notify then notify.push(t("heist.cluckin_bell", "Cluckin Bell"), t("notifications.instant_finish_applied", "Instant Finish Applied"), 2000) end
    end)
    
    -- ==================== KNOWAY ====================
    local gKnoWayTools = ui.group(heistTab, t("groups.tools", "Tools"), nil, nil, nil, nil, "knoway")
    ui.button(gKnoWayTools, "knoway_instant_finish", t("heist.instant_finish", "Instant Finish"), function()
        if script.running("circuitblockhack") then
            script.locals("circuitblockhack", 62).int32 = 2
        end
        if script.running("word_hack") then
            script.locals("word_hack", 106).int32 = 5
        end
        if script.running("fm_mission_controller_2020") then
            local base = 48794
            script.locals("fm_mission_controller_2020", base + 1777).int32 = 999999
            script.locals("fm_mission_controller_2020", base + 1778).int32 = 999999
            script.locals("fm_mission_controller_2020", base + 1062).int32 = 5
            script.locals("fm_mission_controller_2020", 48794).int32 = script.locals("fm_mission_controller_2020", 48794).int32 | (1 << 7)
            local win_flags = (1 << 9) | (1 << 10) | (1 << 11) | (1 << 12) | (1 << 16)
            script.locals("fm_mission_controller_2020", base + 1).int32 = script.locals("fm_mission_controller_2020", base + 1).int32 | win_flags
        end
        if notify then notify.push(t("heist.knoway", "KnoWay"), t("notifications.instant_finish_applied", "Instant Finish Applied"), 2000) end
    end)
    
    return heistTab
end

function Heist.on_tick()
    if state.features.solo_launch.casino and not state.features.solo_launch_prev.casino then
        solo_launch_generic()
    elseif not state.features.solo_launch.casino and state.features.solo_launch_prev.casino then
        solo_launch_reset("casino")
    end
    state.features.solo_launch_prev.casino = state.features.solo_launch.casino
    
    if state.features.solo_launch.apartment and not state.features.solo_launch_prev.apartment then
        solo_launch_generic()
    elseif not state.features.solo_launch.apartment and state.features.solo_launch_prev.apartment then
        solo_launch_reset("apartment")
    end
    state.features.solo_launch_prev.apartment = state.features.solo_launch.apartment
    
    if state.features.solo_launch.doomsday and not state.features.solo_launch_prev.doomsday then
        solo_launch_generic()
    elseif not state.features.solo_launch.doomsday and state.features.solo_launch_prev.doomsday then
        solo_launch_reset("doomsday")
    end
    state.features.solo_launch_prev.doomsday = state.features.solo_launch.doomsday
end

return Heist
