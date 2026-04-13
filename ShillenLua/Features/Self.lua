local Self = {}

local state = require("ShillenLua.UI.state")
local helpers = require("ShillenLua.Lib.helpers")
local locale = require("ShillenLua.Lib.locale")
local layout = require("ShillenLua.UI.layout")

local json_lib = nil
pcall(function()
    json_lib = require("ShillenLua.Lib.json")
end)

local function t(key, default)
    return locale.t(key, default)
end

local invoker = rawget(_G, "invoker")
local notify = rawget(_G, "notify")

-- GTA+ Unlock – jak HeitsC.lUltimate: memory.scan + script.globals(1965683)
local GTA_PLUS_PATTERN = "48 8D 15 ? ? ? ? 41 B8 18 02 00 00 E8"
local GTA_PLUS_GLOBAL = 1965683  -- jak w HeitsC.lUltimate Features.UnlockGTA()

local function set_gta_plus()
    local memory_api = rawget(_G, "memory")
    local script_api = rawget(_G, "script") or rawget(_G, "Script")
    if not memory_api or type(memory_api.scan) ~= "function" then
        if notify then notify.push("GTA+", "Brak memory.scan (Lexis)", 3000) end
        return false
    end
    if not script_api or type(script_api.globals) ~= "function" then
        if notify then notify.push("GTA+", "Brak script.globals (Lexis)", 3000) end
        return false
    end
    local s = memory_api.scan(GTA_PLUS_PATTERN)
    if not s or s.value == 0 then
        if notify then notify.push("GTA+", "Nie znaleziono patternu (inna wersja gry?)", 3000) end
        return false
    end
    local ok, err = pcall(function()
        local a = s:rip(3, 7)
        if a then a.int32 = 1 end
        script_api.globals(GTA_PLUS_GLOBAL).bool = true
        local g = script_api.globals(GTA_PLUS_GLOBAL)
        if g and g.at then g:at(3).int32 = 10 end
    end)
    if not ok then
        if notify then notify.push("GTA+", "Błąd: " .. tostring(err), 3000) end
        return false
    end
    if notify then notify.push("GTA+", "Temporarily Unlocked", 3000) end
    return true
end

local PLAYER_FAST_RUN_SPEED = 1.49
local PLAYER_DEFAULT_RUN_SPEED = 1.0
local PLAYER_DEFAULT_SWIM_SPEED = 1.0
local WANTED_LEVEL_CHECK_INTERVAL = 1.0

local WEAPON_HASHES = {
    { name = "Pistol", hash = "WEAPON_PISTOL" },
    { name = "Combat Pistol", hash = "WEAPON_COMBATPISTOL" },
    { name = "AP Pistol", hash = "WEAPON_APPISTOL" },
    { name = "Heavy Pistol", hash = "WEAPON_HEAVYPISTOL" },
    { name = "Micro SMG", hash = "WEAPON_MICROSMG" },
    { name = "SMG", hash = "WEAPON_SMG" },
    { name = "Assault SMG", hash = "WEAPON_ASSAULTSMG" },
    { name = "Assault Rifle", hash = "WEAPON_ASSAULTRIFLE" },
    { name = "Carbine Rifle", hash = "WEAPON_CARBINERIFLE" },
    { name = "Advanced Rifle", hash = "WEAPON_ADVANCEDRIFLE" },
    { name = "Special Carbine", hash = "WEAPON_SPECIALCARBINE" },
    { name = "Pump Shotgun", hash = "WEAPON_PUMPSHOTGUN" },
    { name = "Sawed-Off Shotgun", hash = "WEAPON_SAWNOFFSHOTGUN" },
    { name = "Assault Shotgun", hash = "WEAPON_ASSAULTSHOTGUN" },
    { name = "Sniper Rifle", hash = "WEAPON_SNIPERRIFLE" },
    { name = "Heavy Sniper", hash = "WEAPON_HEAVYSNIPER" },
    { name = "RPG", hash = "WEAPON_RPG" },
    { name = "Grenade Launcher", hash = "WEAPON_GRENADELAUNCHER" },
    { name = "Minigun", hash = "WEAPON_MINIGUN" },
    { name = "Knife", hash = "WEAPON_KNIFE" },
    { name = "Baseball Bat", hash = "WEAPON_BAT" },
    { name = "Crowbar", hash = "WEAPON_CROWBAR" }
}

local PISTOLS = { "WEAPON_PISTOL", "WEAPON_COMBATPISTOL", "WEAPON_APPISTOL", "WEAPON_HEAVYPISTOL" }
local RIFLES = { "WEAPON_ASSAULTRIFLE", "WEAPON_CARBINERIFLE", "WEAPON_ADVANCEDRIFLE", "WEAPON_SPECIALCARBINE" }
local HEAVY = { "WEAPON_RPG", "WEAPON_GRENADELAUNCHER", "WEAPON_MINIGUN" }

local AMMO_AMOUNT = 9999

local player_enhancement_state = {
    last_fast_run = false,
    last_run_speed_mult = PLAYER_DEFAULT_RUN_SPEED,
    last_swim_speed_mult = PLAYER_DEFAULT_SWIM_SPEED,
    last_god_applied = false,
    last_no_ragdoll = nil,
    last_wanted_check = 0,
    last_infinite_ammo = false,
    last_no_headshot = false
}

local native = nil

local function get_native()
    if not native then
        pcall(function() native = require("natives") end)
    end
    return native
end

local function get_player_ped()
    local n = get_native()
    if n and n.player_ped_id then
        local ok, ped = pcall(n.player_ped_id)
        if ok and ped and ped ~= 0 then return ped end
    end
    if invoker and invoker.call then
        local result = invoker.call(0xD80958FC74E988A6)
        if result and result.int then return result.int end
    end
    return nil
end

local function get_player_id()
    local n = get_native()
    if n and n.player_id then
        local ok, id = pcall(n.player_id)
        if ok and id then return id end
    end
    if invoker and invoker.call then
        local result = invoker.call(0x4F8644AF03D0E0D6)
        if result and result.int then return result.int end
    end
    return 0
end

local function get_me()
    if not players or not players.me then return nil end
    local ok, me = pcall(players.me)
    if not ok or not me then return nil end
    return me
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
    local n = get_native()
    if n and n.get_entity_coords then
        local ok, coords = pcall(n.get_entity_coords, entity, true)
        if ok and coords then
            return coords
        end
    end
    
    return nil
end

-- Get entity heading using invoker
-- Hash: 0xE83D4F9BA2A38914 = GET_ENTITY_HEADING
local function get_entity_heading_direct(entity)
    if not entity or entity == 0 then return 0 end
    
    if invoker and invoker.call then
        local ok, result = pcall(invoker.call, 0xE83D4F9BA2A38914, entity)
        if ok and result then
            if result.float then return result.float end
            if type(result) == "number" then return result end
        end
    end
    
    local n = get_native()
    if n and n.get_entity_heading then
        local ok, heading = pcall(n.get_entity_heading, entity)
        if ok and heading then return heading end
    end
    
    return 0
end

local function read_file_content(filePath)
    if not filePath then return nil end
    local f = io.open(filePath, "r")
    if not f then return nil end
    local content = f:read("*all")
    f:close()
    if not content or content == "" then return nil end
    return content
end

local function safe_tonumber(str, default)
    if str == nil then return default end
    if type(str) == "number" then return str end
    if type(str) ~= "string" then str = tostring(str) end
    str = str:match("^%s*(.-)%s*$") or str
    if str == "" then return default end
    str = str:gsub(",", ".")
    return tonumber(str) or default
end

-- =========================================================================
-- Weapon Management Helper Functions
-- =========================================================================

local hash_cache = {}
local function get_hash(name)
    local cached = hash_cache[name]
    if cached ~= nil then return cached end
    if not joaat then return 0 end
    local ok, hash = pcall(joaat, name)
    if ok and type(hash) == "number" then
        hash_cache[name] = hash
        return hash
    end
    return 0
end

local function call_native(hash, ...)
    if not invoker or not invoker.call then return nil end
    local ok, result = pcall(invoker.call, hash, ...)
    if ok then return result end
    return nil
end


-- =========================================================================
-- Outfit File Scanning (ShillenLua only)
-- =========================================================================

local function scan_json_outfits()
    state.outfits.json_files = {}
    state.outfits.json_loaded = false
    
    local paths = _G.paths
    local dirs = _G.dirs
    
    if not dirs or not dirs.list or not dirs.exists then
        return
    end
    
    local base = (paths and paths.script) or ".\\"
    if not base:match("[\\/]$") then base = base .. "\\" end
    
    local function scan_folder(folder_path, subfolder_name)
        local ok, files = pcall(dirs.list, folder_path, "json")
        if ok and files then
            for _, file_path in ipairs(files) do
                local file_name = file_path:match("[\\/]([^\\/]+)%.json$") or "Unknown"
                table.insert(state.outfits.json_files, {
                    name = file_name:gsub("%.json$", ""),
                    display_name = file_name,
                    path = file_path,
                    subfolder = subfolder_name or "JSON Outfits",
                })
            end
        end
    end
    
    -- Scan ShillenLua Outfits folder only
    local outfits_path = base .. "ShillenLua\\Outfits\\JSON Outfits\\"
    
    if dirs.exists(outfits_path) then
        scan_folder(outfits_path, "JSON Outfits")
        
        -- Check for folders.txt for subfolder configuration
        local file_api = _G.file
        if file_api and file_api.open then
            local folders_config = outfits_path .. "folders.txt"
            local ok_cfg, cfg_handle = pcall(file_api.open, folders_config, {})
            if ok_cfg and cfg_handle and cfg_handle.valid then
                local text = cfg_handle.text or ""
                for line in text:gmatch("[^\r\n]+") do
                    local folder_path = line:match("^%s*(.-)%s*$")
                    if folder_path and folder_path ~= "" and not folder_path:match("^#") then
                        local subfolder_path = outfits_path .. folder_path .. "\\"
                        if dirs.exists(subfolder_path) then
                            scan_folder(subfolder_path, folder_path)
                        end
                    end
                end
            end
        end
    end
    
    state.outfits.json_loaded = true
end

local function scan_xml_outfits()
    state.outfits.xml_files = {}
    state.outfits.xml_loaded = false
    
    local paths = _G.paths
    local dirs = _G.dirs
    
    if not dirs or not dirs.list or not dirs.exists then
        return
    end
    
    local base = (paths and paths.script) or ".\\"
    if not base:match("[\\/]$") then base = base .. "\\" end
    
    local function scan_folder(folder_path, subfolder_name)
        local ok, files = pcall(dirs.list, folder_path, "xml")
        if ok and files then
            for _, file_path in ipairs(files) do
                local file_name = file_path:match("[\\/]([^\\/]+)%.xml$") or "Unknown"
                table.insert(state.outfits.xml_files, {
                    name = file_name:gsub("%.xml$", ""),
                    display_name = file_name,
                    path = file_path,
                    subfolder = subfolder_name or "XML Outfits",
                })
            end
        end
    end
    
    -- Scan ShillenLua Outfits folder only
    local outfits_path = base .. "ShillenLua\\Outfits\\XML Outfits\\"
    
    if dirs.exists(outfits_path) then
        scan_folder(outfits_path, "XML Outfits")
        
        -- Check for folders.txt for subfolder configuration
        local file_api = _G.file
        if file_api and file_api.open then
            local folders_config = outfits_path .. "folders.txt"
            local ok_cfg, cfg_handle = pcall(file_api.open, folders_config, {})
            if ok_cfg and cfg_handle and cfg_handle.valid then
                local text = cfg_handle.text or ""
                for line in text:gmatch("[^\r\n]+") do
                    local folder_path = line:match("^%s*(.-)%s*$")
                    if folder_path and folder_path ~= "" and not folder_path:match("^#") then
                        local subfolder_path = outfits_path .. folder_path .. "\\"
                        if dirs.exists(subfolder_path) then
                            scan_folder(subfolder_path, folder_path)
                        end
                    end
                end
            end
        end
    end
    
    state.outfits.xml_loaded = true
end

local function split_str(str, sep)
    local result = {}
    if not str or str == "" then return result end
    for part in str:gmatch("([^" .. sep .. "]+)") do
        table.insert(result, part)
    end
    return result
end
local function parse_json(content)
    if not content or content == "" then return nil end
    
    -- Try global json first
    if json and json.decode then
        local ok, data = pcall(json.decode, content)
        if ok and type(data) == "table" then
            return data
        end
    end
    
    -- Fallback to ShillenLua's json library
    if json_lib and json_lib.decode then
        local ok, data = pcall(json_lib.decode, content)
        if ok and type(data) == "table" then
            return data
        end
    end
    
    return nil
end

local function convert_json_components(components)
    if not components then return nil end
    local result = {}
    for key, comp in pairs(components) do
        local compId = tonumber(tostring(key):match("_?(%d+)")) or tonumber(key)
        if compId and type(comp) == "table" then
            result[compId] = {
                drawable = safe_tonumber(comp.drawable_variation, 0),
                texture = safe_tonumber(comp.texture_variation, 0),
                palette = safe_tonumber(comp.palette_variation, 0)
            }
        end
    end
    return result
end

local function convert_json_props(props)
    if not props then return nil end
    local result = {}
    for key, prop in pairs(props) do
        local propId = tonumber(tostring(key):match("_?(%d+)")) or tonumber(key)
        if propId and type(prop) == "table" then
            result[propId] = {
                drawable = safe_tonumber(prop.drawable_variation, -1),
                texture = safe_tonumber(prop.texture_variation, 0)
            }
        end
    end
    return result
end

local function apply_ped_components(ped, components)
    if not ped or not components then return end
    local n = get_native()
    if not n or not n.set_ped_component_variation then return end
    
    for comp_id, comp_data in pairs(components) do
        if type(comp_data) == "table" then
            local drawable = comp_data.drawable or comp_data[1] or 0
            local texture = comp_data.texture or comp_data[2] or 0
            local palette = comp_data.palette or comp_data[3] or 0
            pcall(n.set_ped_component_variation, ped, comp_id, drawable, texture, palette)
        end
    end
end

local function apply_ped_props(ped, props)
    if not ped or not props then return end
    local n = get_native()
    if not n then return end
    
    for prop_id, prop_data in pairs(props) do
        local drawable = -1
        local texture = 0
        
        if prop_data == -1 then
            drawable = -1
        elseif type(prop_data) == "table" then
            drawable = prop_data.drawable or prop_data[1] or -1
            texture = prop_data.texture or prop_data[2] or 0
        end
        
        if drawable == -1 then
            if n.clear_ped_prop then
                pcall(n.clear_ped_prop, ped, prop_id)
            end
        else
            if n.set_ped_prop_index then
                pcall(n.set_ped_prop_index, ped, prop_id, drawable, texture, true)
            end
        end
    end
end

local function apply_head_overlays(ped, overlays)
    if not ped or not overlays then return end
    local n = get_native()
    if not n or not n.set_ped_head_overlay then return end
    
    for key, overlay in pairs(overlays) do
        local overlayId = tonumber(tostring(key):match("_?(%d+)")) or tonumber(key)
        if overlayId then
            local overlayIndex = 255
            local opacity = 1.0
            if type(overlay) == "table" then
                overlayIndex = safe_tonumber(overlay.index or overlay[1], 255)
                opacity = safe_tonumber(overlay.opacity or overlay[2], 1.0)
            else
                overlayIndex = safe_tonumber(overlay, 255)
            end
            pcall(n.set_ped_head_overlay, ped, overlayId, overlayIndex, opacity)
        end
    end
end

local function get_xml_element_content(xml, tag)
    if not xml or not tag then return nil end
    local pattern = "<" .. tag .. ">([^<]*)</" .. tag .. ">"
    return xml:match(pattern)
end

local function get_xml_element(xml, tag)
    if not xml or not tag then return nil end
    local pattern = "<" .. tag .. "[^>]*>(.-)</" .. tag .. ">"
    return xml:match(pattern)
end

-- Parse XML PedComps (format: <_0>drawable,texture</_0>)
local function parse_xml_ped_comps(pedCompsContent)
    if not pedCompsContent then return nil end
    local result = {}
    
    for compId, compData in pedCompsContent:gmatch("<_(%d+)>([^<]+)</_%d+>") do
        local parts = split_str(compData, ",")
        local idx = safe_tonumber(compId, nil)
        if idx ~= nil then
            result[idx] = {
                drawable = safe_tonumber(parts[1], 0),
                texture = safe_tonumber(parts[2], 0),
                palette = 0
            }
        end
    end
    
    return result
end

local function parse_xml_ped_props(pedPropsContent)
    if not pedPropsContent then return nil end
    local result = {}
    
    for propId, propData in pedPropsContent:gmatch("<_(%d+)>([^<]+)</_%d+>") do
        local parts = split_str(propData, ",")
        local idx = safe_tonumber(propId, nil)
        if idx ~= nil then
            result[idx] = {
                drawable = safe_tonumber(parts[1], -1),
                texture = safe_tonumber(parts[2], 0)
            }
        end
    end
    
    return result
end

-- Request model and wait for it to load
local function request_model(modelHash)
    local n = get_native()
    if not n then return false end
    
    if not n.is_model_valid or not n.is_model_valid(modelHash) then
        return false
    end
    
    if n.has_model_loaded and n.has_model_loaded(modelHash) then
        return true
    end
    
    if n.request_model then
        pcall(n.request_model, modelHash)
    end
    
    -- Wait for model to load (max 5 seconds)
    local timeout = 5000
    local start = os.clock() * 1000
    while n.has_model_loaded and not n.has_model_loaded(modelHash) do
        if (os.clock() * 1000 - start) > timeout then
            return false
        end
        if util and util.yield then
            util.yield(0)
        end
    end
    
    return true
end

local function wait(ms)
    if util and util.yield then
        util.yield(ms or 0)
    end
end

local function get_spawn_coords_in_front(playerPed, offset)
    local n = get_native()
    if not n then return nil end
    
    offset = offset or 2.0
    
    -- Try GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS
    if n.get_offset_from_entity_in_world_coords then
        local ok, front = pcall(n.get_offset_from_entity_in_world_coords, playerPed, 0, offset, 0)
        if ok and front then
            return {x = front.x or 0, y = front.y or 0, z = front.z or 0}
        end
    end
    
    -- Fallback - get player coords
    if n.get_entity_coords then
        local ok, coords = pcall(n.get_entity_coords, playerPed, true)
        if ok and coords then
            return {x = coords.x or 0, y = coords.y or 0, z = coords.z or 0}
        end
    end
    
    return {x = 0, y = 0, z = 0}
end

local function spawn_ped(modelHash, pos, heading)
    local n = get_native()
    if not n or not n.create_ped then return nil end
    local ok, ped = pcall(n.create_ped, 26, modelHash, pos.x, pos.y, pos.z, heading or 0.0, true, true)
    if ok and ped and ped ~= 0 then
        -- Release model
        if n.set_model_as_no_longer_needed then
            pcall(n.set_model_as_no_longer_needed, modelHash)
        end
        return ped
    end
    return nil
end

local function change_player_to_ped(newPed)
    local n = get_native()
    if not n then return false end
    
    local player_id = get_player_id()
    if n.change_player_ped then
        pcall(n.change_player_ped, player_id, newPed, true, true)
        return true
    end
    
    return false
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

local function spawn_object(modelHash, pos, isDynamic)
    local n = get_native()
    if not n or not n.create_object then return nil end
    
    isDynamic = isDynamic ~= false  -- Default to true
    
    local ok, obj = pcall(n.create_object, modelHash, pos.x, pos.y, pos.z, true, true, isDynamic)
    if ok and obj and obj ~= 0 then
        -- Release model
        if n.set_model_as_no_longer_needed then
            pcall(n.set_model_as_no_longer_needed, modelHash)
        end
        return obj
    end
    return nil
end

local function request_ptfx_asset(assetName)
    local n = get_native()
    if not n then return false end
    
    if n.has_named_ptfx_asset_loaded and n.has_named_ptfx_asset_loaded(assetName) then
        return true
    end
    
    if n.request_named_ptfx_asset then
        pcall(n.request_named_ptfx_asset, assetName)
    end
    
    -- Wait for asset to load (max 5 seconds)
    local timeout = 5000
    local start = os.clock() * 1000
    while n.has_named_ptfx_asset_loaded and not n.has_named_ptfx_asset_loaded(assetName) do
        if (os.clock() * 1000 - start) > timeout then
            return false
        end
        if util and util.yield then
            util.yield(0)
        end
    end
    
    return true
end

local function start_particle_on_entity(entity, ptfx)
    if not ptfx or not ptfx.asset or not ptfx.effect_name then
        return nil
    end
    
    if not request_ptfx_asset(ptfx.asset) then
        return nil
    end
    
    local n = get_native()
    if not n then return nil end
    
    if n.use_particle_fx_asset then
        pcall(n.use_particle_fx_asset, ptfx.asset)
    end
    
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
    
    if bone_index > 0 and n.start_particle_fx_looped_on_entity_bone then
        local ok, result = pcall(n.start_particle_fx_looped_on_entity_bone,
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
        local ok, result = pcall(n.start_particle_fx_looped_on_entity,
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
    
    if ptfx.color and handle and handle > 0 and n.set_particle_fx_looped_colour then
        pcall(n.set_particle_fx_looped_colour, handle,
            safe_tonumber(ptfx.color.r, 1.0),
            safe_tonumber(ptfx.color.g, 1.0),
            safe_tonumber(ptfx.color.b, 1.0),
            false)
    end
    
    return handle
end

local function spawn_child_entity(child, parentHandle, depth, entities, opts)
    if depth > 10 then
        return
    end
    
    local n = get_native()
    if not n then return end
    
    local childType = child.type or "OBJECT"
    
    -- Handle PARTICLE type
    if childType == "PARTICLE" then
        local ptfx = child.particle_attributes or child
        if ptfx then
            ptfx.offset = ptfx.offset or child.offset
            ptfx.rotation = ptfx.rotation or child.rotation
            start_particle_on_entity(parentHandle, ptfx)
        end
        return
    end
    
    local childHash = child.hash or child.model
    if not childHash then
        return
    end
    
    if type(childHash) == "string" then
        if n.get_hash_key then
            childHash = n.get_hash_key(childHash)
        end
    end
    
    -- Get parent position
    local parentPos = {x = 0, y = 0, z = 0}
    local parentHeading = 0.0
    if parentHandle and parentHandle ~= 0 then
        local coords = get_entity_coords_direct(parentHandle)
        if coords then
            parentPos = {x = coords.x or 0, y = coords.y or 0, z = coords.z or 0}
        end
        parentHeading = get_entity_heading_direct(parentHandle) or 0.0
    end
    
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
    
    -- Request model
    if not request_model(childHash) then
        return
    end
    
    local childHandle = 0
    if childType == "VEHICLE" and n.create_vehicle then
        local ok, result = pcall(n.create_vehicle, childHash, spawnPos.x, spawnPos.y, spawnPos.z, heading or 0.0, true, true)
        if ok and result and result ~= 0 then
            childHandle = result
            if n.set_model_as_no_longer_needed then
                pcall(n.set_model_as_no_longer_needed, childHash)
            end
        end
    elseif childType == "PED" then
        childHandle = spawn_ped(childHash, spawnPos, heading)
    else
        -- OBJECT
        childHandle = spawn_object(childHash, spawnPos, true)
    end
    
    if not childHandle or childHandle == 0 then
        return
    end
    
    if entities then
        table.insert(entities, childHandle)
    end
    
    -- Apply entity options
    local options = child.options or {}
    if opts and opts.disable_collision then
        options.has_collision = false
    end
    
    -- Set entity properties
    if options.is_invincible and n.set_entity_invincible then
        pcall(n.set_entity_invincible, childHandle, true)
    end
    if options.is_visible == false and n.set_entity_visible then
        pcall(n.set_entity_visible, childHandle, false, false)
    end
    if options.is_frozen and n.freeze_entity_position then
        pcall(n.freeze_entity_position, childHandle, true)
    end
    
    -- Set rotation
    if n.set_entity_rotation then
        local vec3 = get_vec3()
        if vec3 then
            local rotVec = vec3(
                safe_tonumber(worldRotation.x, 0),
                safe_tonumber(worldRotation.y, 0),
                safe_tonumber(worldRotation.z, 0)
            )
            pcall(n.set_entity_rotation, childHandle, rotVec, 2, true)
        end
    end
    
    -- Attach to parent
    if shouldAttach and parentHandle and parentHandle ~= 0 then
        local boneIndex = (child.options and child.options.bone_index) or 0
        local vec3 = get_vec3()
        
        if vec3 then
            local offsetVec = vec3(offset.x or 0, offset.y or 0, offset.z or 0)
            local rotationVec = vec3(rotation.x or 0, rotation.y or 0, rotation.z or 0)
            
            local is_ped = false
            if n.is_entity_a_ped then
                local ok, result = pcall(n.is_entity_a_ped, childHandle)
                is_ped = ok and result
            end
            
            local activeCollisions = options.has_collision ~= false
            local attach_ok = pcall(n.attach_entity_to_entity,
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
            
            if attach_ok and n.process_entity_attachments then
                pcall(n.process_entity_attachments, parentHandle)
            end
        end
    end
    
    -- Apply particle effects to child
    if child.particle_attributes then
        start_particle_on_entity(childHandle, child.particle_attributes)
    end
    
    -- Recursively spawn nested children
    if child.children then
        for _, grandchild in ipairs(child.children) do
            spawn_child_entity(grandchild, childHandle, depth + 1, entities, opts)
        end
    end
end

local function apply_json_outfit(outfit)
    if not outfit or not outfit.path then return false end
    
    local content = read_file_content(outfit.path)
    if not content then
        if notify then notify.push(t("self.error", "Error"), t("self.file_not_found", "File not found"), 2000) end
        return false
    end
    
    -- Parse JSON using our parser with fallback
    local jsonData = parse_json(content)
    
    if not jsonData then
        if notify then notify.push(t("self.error", "Error"), t("self.invalid_json", "Invalid JSON format"), 2000) end
        return false
    end
    
    local n = get_native()
    if not n then return false end
    
    local playerPed = get_player_ped()
    if not playerPed then
        if notify then notify.push(t("self.error", "Error"), t("self.not_in_game", "Not in game"), 2000) end
        return false
    end
    
    local coords = get_entity_coords_direct(playerPed)
    local playerPos = {x = 0, y = 0, z = 0}
    if coords then
        playerPos = {x = coords.x or 0, y = coords.y or 0, z = coords.z or 0}
    end
    
    local playerHeading = get_entity_heading_direct(playerPed)
    
    -- Spawn ped slightly in front of player (y + 2.0) to prevent collision
    local spawnPos = {
        x = playerPos.x,
        y = playerPos.y + 2.0,
        z = playerPos.z
    }
    
    local targetPed = playerPed
    local modelChanged = false
    
    -- Check if we need to change model (if outfit has different model)
    local modelHash = jsonData.hash or jsonData.model
    if modelHash and jsonData.type == "PED" then
        if type(modelHash) == "string" then
            if n.get_hash_key then
                modelHash = n.get_hash_key(modelHash)
            end
        end
        
        -- Spawn new ped IN FRONT of player (prevents falling through map)
        if modelHash and request_model(modelHash) then
            local newPed = spawn_ped(modelHash, spawnPos, playerHeading)
            if newPed and newPed ~= 0 then
                -- Apply attributes to new ped BEFORE changing player
                local ped_attrs = jsonData.ped_attributes
                if ped_attrs then
                    if ped_attrs.components then
                        local converted = convert_json_components(ped_attrs.components)
                        apply_ped_components(newPed, converted)
                    end
                    if ped_attrs.props then
                        local converted = convert_json_props(ped_attrs.props)
                        apply_ped_props(newPed, converted)
                    end
                    if ped_attrs.head_overlays then
                        apply_head_overlays(newPed, ped_attrs.head_overlays)
                    end
                    if ped_attrs.eye_color and n.set_ped_eye_color then
                        local eyeColor = safe_tonumber(ped_attrs.eye_color, -1)
                        if eyeColor >= 0 then
                            pcall(n.set_ped_eye_color, newPed, eyeColor)
                        end
                    end
                end
                
                if util and util.yield then
                    util.yield(0)
                end
                
                -- Change player to new ped (player will be at spawn position - in front of old position)
                change_player_to_ped(newPed)
                targetPed = get_player_ped() or newPed
                modelChanged = true
                -- Note: Old ped will be cleaned up by the game automatically
            end
        end
    end
    
    -- Apply ped attributes if we didn't change model
    if not modelChanged then
        local ped_attrs = jsonData.ped_attributes
        if ped_attrs then
            if ped_attrs.components then
                local converted = convert_json_components(ped_attrs.components)
                apply_ped_components(targetPed, converted)
            end
            if ped_attrs.props then
                local converted = convert_json_props(ped_attrs.props)
                apply_ped_props(targetPed, converted)
            end
            if ped_attrs.head_overlays then
                apply_head_overlays(targetPed, ped_attrs.head_overlays)
            end
            if ped_attrs.eye_color and n.set_ped_eye_color then
                local eyeColor = safe_tonumber(ped_attrs.eye_color, -1)
                if eyeColor >= 0 then
                    pcall(n.set_ped_eye_color, targetPed, eyeColor)
                end
            end
        end
    end
    
    local attachments = {}
    if jsonData.children then
        for _, child in ipairs(jsonData.children) do
            spawn_child_entity(child, targetPed, 1, attachments, { ignore_position = true, disable_collision = false })
        end
    end
    
    if jsonData.particle_attributes then
        start_particle_on_entity(targetPed, jsonData.particle_attributes)
    end
    
    if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfit_applied", "Outfit applied") .. ": " .. outfit.name, 2000) end
    return true
end

local function apply_xml_outfit(outfit)
    if not outfit or not outfit.path then return false end
    
    local content = read_file_content(outfit.path)
    if not content then
        if notify then notify.push(t("self.error", "Error"), t("self.file_not_found", "File not found"), 2000) end
        return false
    end
    
    local n = get_native()
    if not n then return false end
    
    local playerPed = get_player_ped()
    if not playerPed then
        if notify then notify.push(t("self.error", "Error"), t("self.not_in_game", "Not in game"), 2000) end
        return false
    end
    
    local coords = get_entity_coords_direct(playerPed)
    local playerPos = {x = 0, y = 0, z = 0}
    if coords then
        playerPos = {x = coords.x or 0, y = coords.y or 0, z = coords.z or 0}
    end
    
    local playerHeading = get_entity_heading_direct(playerPed)
    
    -- Spawn ped slightly in front of player (y + 2.0) to prevent collision
    local spawnPos = {
        x = playerPos.x,
        y = playerPos.y + 2.0,
        z = playerPos.z
    }
    
    -- Get model hash from XML
    local modelHashStr = get_xml_element_content(content, "ModelHash")
    local modelHash = safe_tonumber(modelHashStr, nil)
    
    if not modelHash then
        -- Try HashName as fallback
        local hashName = get_xml_element_content(content, "HashName")
        if hashName then
            modelHash = safe_tonumber(hashName, nil)
        end
    end
    
    if not modelHash then
        if notify then notify.push(t("self.error", "Error"), "No ModelHash in XML", 2000) end
        return false
    end
    
    -- Load model
    if not request_model(modelHash) then
        if notify then notify.push(t("self.error", "Error"), "Failed to load model", 2000) end
        return false
    end
    
    -- Spawn ped IN FRONT of player (prevents falling through map)
    local newPed = spawn_ped(modelHash, spawnPos, playerHeading)
    
    if not newPed or newPed == 0 then
        if notify then notify.push(t("self.error", "Error"), "Failed to spawn ped", 2000) end
        return false
    end
    
    local pedProperties = get_xml_element(content, "PedProperties")
    if pedProperties then
        -- Apply PedComps
        local pedCompsSection = get_xml_element(pedProperties, "PedComps")
        if pedCompsSection then
            local comps = parse_xml_ped_comps(pedCompsSection)
            if comps then
                apply_ped_components(newPed, comps)
            end
        end
        
        -- Apply PedProps
        local pedPropsSection = get_xml_element(pedProperties, "PedProps")
        if pedPropsSection then
            local props = parse_xml_ped_props(pedPropsSection)
            if props then
                apply_ped_props(newPed, props)
            end
        end
        
        -- Apply HeadFeatures (BlendData)
        local headFeatures = get_xml_element(pedProperties, "HeadFeatures")
        if headFeatures then
            local shapeSection = get_xml_element(headFeatures, "ShapeAndSkinTone")
            if shapeSection and n.set_ped_head_blend_data then
                local shapeFather = safe_tonumber(get_xml_element_content(shapeSection, "ShapeFatherId"), 0)
                local shapeMother = safe_tonumber(get_xml_element_content(shapeSection, "ShapeMotherId"), 0)
                local shapeOverride = safe_tonumber(get_xml_element_content(shapeSection, "ShapeOverrideId"), 0)
                local toneFather = safe_tonumber(get_xml_element_content(shapeSection, "ToneFatherId"), 0)
                local toneMother = safe_tonumber(get_xml_element_content(shapeSection, "ToneMotherId"), 0)
                local toneOverride = safe_tonumber(get_xml_element_content(shapeSection, "ToneOverrideId"), 0)
                local shapeVal = safe_tonumber(get_xml_element_content(shapeSection, "ShapeVal"), 0.0)
                local toneVal = safe_tonumber(get_xml_element_content(shapeSection, "ToneVal"), 0.0)
                local overrideVal = safe_tonumber(get_xml_element_content(shapeSection, "OverrideVal"), 0.0)
                
                pcall(n.set_ped_head_blend_data, newPed,
                    shapeFather, shapeMother, shapeOverride,
                    toneFather, toneMother, toneOverride,
                    shapeVal, toneVal, overrideVal, false)
            end
            
            -- Hair color
            local hairColor = get_xml_element_content(headFeatures, "HairColour")
            local hairHighlight = get_xml_element_content(headFeatures, "HairColourStreaks")
            if hairColor and n.set_ped_hair_color then
                pcall(n.set_ped_hair_color, newPed, 
                    safe_tonumber(hairColor, 0), 
                    safe_tonumber(hairHighlight, 0))
            end
            
            -- Eye color
            local eyeColor = get_xml_element_content(headFeatures, "EyeColour")
            if eyeColor and n.set_ped_eye_color then
                pcall(n.set_ped_eye_color, newPed, safe_tonumber(eyeColor, 0))
            end
        end
    end
    
    if util and util.yield then
        util.yield(0)
    end
    
    -- Change player to new ped (player will be at the spawn position - in front of old position)
    change_player_to_ped(newPed)
    -- Note: Old ped will be cleaned up by the game automatically
    
    if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfit_applied", "Outfit applied") .. ": " .. outfit.name, 2000) end
    return true
end

local BLIP_SPRITES = {
    KOSATKA = 760,
    HEIST = 428
}

local TELEPORT_COORDS = {
    KOSATKA = {x = 1561.087, y = 386.610, z = -49.685},
    MAZEBANK = {x = -75.146, y = -818.687, z = 326.175}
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

local function is_kosatka_blip_exists()
    if not invoker or not invoker.call then return false end
    local blip_result = invoker.call(0x1BEDE233E6CD2A1F, BLIP_SPRITES.KOSATKA)
    return blip_result and blip_result.int and blip_result.int ~= 0
end

local function request_kosatka()
    if not script or not script.globals then return false end
    local kosatka_request = 2733138 + 613
    script.globals(kosatka_request).int32 = 1
    return true
end

local function cayo_teleport_to_entrance()
    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Cayo Teleport", "Player not found", 2000) end
        return false
    end
    
    -- Get vehicle if player is in one
    local n = get_native()
    local veh = nil
    if n and n.get_vehicle_ped_is_in then
        local ok, vehicle = pcall(n.get_vehicle_ped_is_in, ped, false)
        if ok and vehicle and vehicle ~= 0 then
            veh = vehicle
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
            if players and players.me then
                local ok, me = pcall(players.me)
                if ok and me and me.in_interior then
                    in_interior = true
                end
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
            
            -- Check and request Kosatka if needed
            if not is_kosatka_blip_exists() then
                if notify then notify.push("Cayo Teleport", "Kosatka not spawned, requesting...", 2000) end
                while not is_kosatka_blip_exists() do
                    request_kosatka()
                    if util and util.yield then
                        util.yield()
                    end
                end
                if notify then notify.push("Cayo Teleport", "Kosatka spawned successfully", 2000) end
            end
            
            -- Get blip coordinates and teleport
            local coords = get_blip_coords(BLIP_SPRITES.KOSATKA)
            if coords then
                if invoker and invoker.call then
                    invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
                end
                
                -- Wait for heist blip to appear (indicates Kosatka is ready)
                if invoker and invoker.call then
                    local blip_check = 0
                    local attempts = 0
                    while blip_check == 0 and attempts < 100 do
                        local check_result = invoker.call(0xD484BF71050CA1EE, BLIP_SPRITES.HEIST) -- GET_CLOSEST_BLIP_INFO_ID
                        if check_result and check_result.int and check_result.int ~= 0 then
                            blip_check = check_result.int
                        else
                            if util and util.yield then
                                util.yield()
                            end
                            attempts = attempts + 1
                        end
                    end
                end
                
                if util and util.yield then
                    util.yield(500)
                end
                
                if notify then notify.push("Cayo Teleport", "Teleported to Kosatka entrance", 2000) end
            else
                if notify then notify.push("Cayo Teleport", "Entrance blip not found", 2000) end
            end
            
            -- Unfreeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, false) -- FREEZE_ENTITY_POSITION
            end
        end)
    else
        -- Fallback: direct teleport without job
        local coords = get_blip_coords(BLIP_SPRITES.KOSATKA)
        if coords and invoker and invoker.call then
            invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false)
            if notify then notify.push("Cayo Teleport", "Teleported to Kosatka entrance", 2000) end
        else
            if notify then notify.push("Cayo Teleport", "Entrance blip not found", 2000) end
        end
    end
    
    return true
end

local function cayo_teleport_to_planning_screen()
    local ped = get_player_ped()
    if not ped or ped == 0 then
        if notify then notify.push("Cayo Teleport", "Player not found", 2000) end
        return false
    end
    
    local coords = TELEPORT_COORDS.KOSATKA
    if not coords then
        if notify then notify.push("Cayo Teleport", "Invalid coordinates", 2000) end
        return false
    end
    
    -- Get vehicle if player is in one
    local n = get_native()
    local veh = nil
    if n and n.get_vehicle_ped_is_in then
        local ok, vehicle = pcall(n.get_vehicle_ped_is_in, ped, false)
        if ok and vehicle and vehicle ~= 0 then
            veh = vehicle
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
            
            -- Teleport to interior
            if invoker and invoker.call then
                invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false) -- SET_ENTITY_COORDS_NO_OFFSET
            end
            
            if util and util.yield then
                util.yield(500)
            end
            
            -- Unfreeze entity
            if invoker and invoker.call then
                invoker.call(0x428CA6DBD1094446, entity, false) -- FREEZE_ENTITY_POSITION
            end
            
            if notify then notify.push("Cayo Teleport", "Teleported to Kosatka Planning Screen", 2000) end
        end)
    else
        -- Fallback: direct teleport
        if invoker and invoker.call then
            invoker.call(0x239A3351AC1DA385, entity, coords.x, coords.y, coords.z, false, false, false)
            if notify then notify.push("Cayo Teleport", "Teleported to Kosatka Planning Screen", 2000) end
        end
    end
    
    return true
end

function Self.build_ui(ui)
    local selfTab = ui.tab("player", t("tabs.self", "Self"), "ShillenLua/Icons/player.png")
    
    local gProtection = ui.group(selfTab, t("groups.protection", "Protection"), nil, nil, nil, nil, "general")
    ui.label(gProtection, t("self.protection_label", "Player protection options"), {r=150, g=150, b=150, a=255})
    
    ui.toggle(gProtection, "god_mode", t("self.god_mode", "God Mode"), state.player.god_mode, function(val)
        state.player.god_mode = val
        if notify then notify.push(t("self.god_mode", "God Mode"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.god_mode_desc", "Immune to all damage"))
    
    ui.toggle(gProtection, "never_wanted", t("self.never_wanted", "Never Wanted"), state.player.never_wanted, function(val)
        state.player.never_wanted = val
        if notify then notify.push(t("self.never_wanted", "Never Wanted"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.never_wanted_desc", "Automatically clear wanted level"))
    
    local gWantedLevel = ui.group(selfTab, t("self.wanted_level_group", "Wanted Level"), nil, nil, nil, nil, "general")
    ui.label(gWantedLevel, t("self.wanted_level_desc", "Select wanted level (0-5 stars) and apply"), {r=150, g=150, b=150, a=255})
    ui.slider(gWantedLevel, "wanted_level_slider", t("self.wanted_level", "Wanted Level"), 0, 5, state.player.wanted_level or 0, function(val)
        state.player.wanted_level = math.floor(val)
    end, nil, 1)
    ui.button(gWantedLevel, "set_wanted_level", t("self.set_wanted_level", "Set Wanted Level"), function()
        local level = math.floor(state.player.wanted_level or 0)
        if level < 0 then level = 0 end
        if level > 5 then level = 5 end
        local player_id = get_player_id()
        -- Like ClickUl: SET_PLAYER_WANTED_LEVEL then SET_PLAYER_WANTED_LEVEL_NOW for immediate apply
        if invoker and invoker.call then
            pcall(invoker.call, 0x39FF19C64EF7DA5B, player_id, level, false)  -- SET_PLAYER_WANTED_LEVEL
            pcall(invoker.call, 0xE0A7D1E497FFCD6F, player_id, false)        -- SET_PLAYER_WANTED_LEVEL_NOW
            if notify then notify.push(t("self.wanted_level", "Wanted Level"), t("self.wanted_level_set", "Set to") .. " " .. level .. " " .. t("self.wanted_stars", "stars"), 1500) end
        else
            local n = get_native()
            if n and n.set_player_wanted_level then
                pcall(n.set_player_wanted_level, player_id, level, false)
                if n.set_player_wanted_level_now then
                    pcall(n.set_player_wanted_level_now, player_id, false)
                end
                if notify then notify.push(t("self.wanted_level", "Wanted Level"), t("self.wanted_level_set", "Set to") .. " " .. level .. " " .. t("self.wanted_stars", "stars"), 1500) end
            end
        end
    end, t("self.set_wanted_level_desc", "Apply the selected wanted level"))
    
    ui.toggle(gProtection, "no_ragdoll", t("self.no_ragdoll", "No Ragdoll"), state.player.no_ragdoll, function(val)
        state.player.no_ragdoll = val
        if notify then notify.push(t("self.no_ragdoll", "No Ragdoll"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.no_ragdoll_desc", "Never fall or stumble"))
    
    local gMovement = ui.group(selfTab, t("groups.movement", "Movement Enhancements"), nil, nil, nil, nil, "general")
    ui.label(gMovement, t("self.movement_label", "Enhanced movement abilities"), {r=150, g=150, b=150, a=255})
    
    ui.toggle(gMovement, "fast_run", t("self.fast_run", "Fast Run"), state.player.fast_run, function(val)
        state.player.fast_run = val
        if notify then notify.push(t("self.fast_run", "Fast Run"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.fast_run_desc", "Run and sprint 1.49x faster"))
    
    ui.toggle(gMovement, "super_jump", t("self.high_jump", "High Jump"), state.player.super_jump, function(val)
        state.player.super_jump = val
        if notify then notify.push(t("self.high_jump", "High Jump"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.high_jump_desc", "Jump much higher than normal"))
    
    local gCombat = ui.group(selfTab, t("groups.combat", "Combat Enhancements"), nil, nil, nil, nil, "general")
    ui.label(gCombat, t("self.combat_label", "Weapon and combat abilities"), {r=150, g=150, b=150, a=255})
    
    ui.toggle(gCombat, "infinite_ammo", t("self.infinite_ammo", "Infinite Ammo"), state.player.infinite_ammo, function(val)
        state.player.infinite_ammo = val
        local ped = get_player_ped()
        if ped then
            local n = get_native()
            if n and n.set_ped_infinite_ammo_clip then
                pcall(n.set_ped_infinite_ammo_clip, ped, val)
            end
        end
        if notify then notify.push(t("self.infinite_ammo", "Infinite Ammo"), val and t("common.enabled", "Enabled") or t("common.disabled", "Disabled"), 1500) end
    end, t("self.infinite_ammo_desc", "Never run out of ammo or reload"))
    
    
    local gQuickActions = ui.group(selfTab, t("groups.quick_actions", "Quick Actions"), nil, nil, nil, nil, "general")
    ui.label(gQuickActions, t("self.quick_actions_label", "Instant restoration buttons"), {r=150, g=150, b=150, a=255})
    
    ui.button(gQuickActions, "fill_health", t("self.fill_health", "Fill Health"), function()
        local ped = get_player_ped()
        if ped then
            local n = get_native()
            if n and n.set_entity_health then
                pcall(n.set_entity_health, ped, 328)
            end
            if notify then notify.push(t("self.health", "Health"), t("self.health_restored", "Health restored to maximum"), 1500) end
        end
    end, t("self.fill_health_desc", "Restore health to maximum"))
    
    ui.button(gQuickActions, "fill_armor", t("self.fill_armor", "Fill Armor"), function()
        local ped = get_player_ped()
        if ped then
            local n = get_native()
            if n and n.set_ped_armour then
                pcall(n.set_ped_armour, ped, 100)
            end
            if notify then notify.push(t("self.armor", "Armor"), t("self.armor_restored", "Armor restored to maximum"), 1500) end
        end
    end, t("self.fill_armor_desc", "Restore armor to maximum"))
    
    local gGtaPlus = ui.group(selfTab, t("self.gta_plus", "GTA+"), nil, nil, nil, nil, "general")
    ui.label(gGtaPlus, t("self.gta_plus_label", "GTA+ membership and benefits"), {r=150, g=150, b=150, a=255})
    ui.button(gGtaPlus, "unlock_gta_plus", t("self.unlock_gta_plus", "Unlock GTA+"), function()
        set_gta_plus()
    end, t("self.unlock_gta_plus_desc", "Enable GTA+ membership (requires Stats API)"))
    
    if not state.outfits.json_loaded then
        scan_json_outfits()
    end
    if not state.outfits.xml_loaded then
        scan_xml_outfits()
    end
    
    local gJsonOutfits = ui.group(selfTab, "JSON " .. t("self.outfits", "Outfits") .. " (" .. #state.outfits.json_files .. ")", nil, nil, nil, nil, "outfits_json")
    
    Self._json_group = gJsonOutfits
    Self._ui = ui
    
    local function rebuild_json_outfit_buttons()
        layout.clear_group(gJsonOutfits)
        layout.set_group_label(gJsonOutfits, "JSON " .. t("self.outfits", "Outfits") .. " (" .. #state.outfits.json_files .. ")")
        ui.label(gJsonOutfits, t("self.json_outfits_desc", "Click to apply outfit to player"), {r=150, g=150, b=150, a=255})
        
        ui.button(gJsonOutfits, "refresh_json", t("self.refresh", "Refresh"), function()
            scan_json_outfits()
            rebuild_json_outfit_buttons()
            if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfits_refreshed", "Outfits refreshed") .. ": " .. #state.outfits.json_files .. " JSON", 2000) end
        end, t("self.refresh_desc", "Reload outfit files"))
        
        local json_by_folder = {}
        for _, outfit in ipairs(state.outfits.json_files) do
            local folder = outfit.subfolder or "Other"
            if not json_by_folder[folder] then
                json_by_folder[folder] = {}
            end
            table.insert(json_by_folder[folder], outfit)
        end
        
        local json_folder_names = {}
        for folder in pairs(json_by_folder) do
            table.insert(json_folder_names, folder)
        end
        table.sort(json_folder_names)
        
        for _, folder in ipairs(json_folder_names) do
            local outfits = json_by_folder[folder]
            ui.label(gJsonOutfits, "[ " .. folder .. " ] (" .. #outfits .. ")", {r=100, g=180, b=255, a=255})
            for i, outfit in ipairs(outfits) do
                ui.button(gJsonOutfits, "json_" .. folder .. "_" .. i, outfit.name, function()
                    apply_json_outfit(outfit)
                end)
            end
        end
        
        if #state.outfits.json_files == 0 then
            ui.label(gJsonOutfits, t("self.no_json_outfits", "No JSON outfits found"), {r=255, g=200, b=100, a=255})
            ui.label(gJsonOutfits, t("self.place_json", "Place .json files in:"), {r=150, g=150, b=150, a=255})
            ui.label(gJsonOutfits, "ShillenLua/Outfits/JSON Outfits/", {r=100, g=200, b=255, a=255})
        end
    end
    
    ui.label(gJsonOutfits, t("self.json_outfits_desc", "Click to apply outfit to player"), {r=150, g=150, b=150, a=255})
    
    ui.button(gJsonOutfits, "refresh_json", t("self.refresh", "Refresh"), function()
        scan_json_outfits()
        rebuild_json_outfit_buttons()
        if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfits_refreshed", "Outfits refreshed") .. ": " .. #state.outfits.json_files .. " JSON", 2000) end
    end, t("self.refresh_desc", "Reload outfit files"))
    
    local json_by_folder = {}
    for _, outfit in ipairs(state.outfits.json_files) do
        local folder = outfit.subfolder or "Other"
        if not json_by_folder[folder] then
            json_by_folder[folder] = {}
        end
        table.insert(json_by_folder[folder], outfit)
    end
    
    local json_folder_names = {}
    for folder in pairs(json_by_folder) do
        table.insert(json_folder_names, folder)
    end
    table.sort(json_folder_names)
    
    for _, folder in ipairs(json_folder_names) do
        local outfits = json_by_folder[folder]
        ui.label(gJsonOutfits, "[ " .. folder .. " ] (" .. #outfits .. ")", {r=100, g=180, b=255, a=255})
        for i, outfit in ipairs(outfits) do
            ui.button(gJsonOutfits, "json_" .. folder .. "_" .. i, outfit.name, function()
                apply_json_outfit(outfit)
            end)
        end
    end
    
    if #state.outfits.json_files == 0 then
        ui.label(gJsonOutfits, t("self.no_json_outfits", "No JSON outfits found"), {r=255, g=200, b=100, a=255})
        ui.label(gJsonOutfits, t("self.place_json", "Place .json files in:"), {r=150, g=150, b=150, a=255})
        ui.label(gJsonOutfits, "ShillenLua/Outfits/JSON Outfits/", {r=100, g=200, b=255, a=255})
    end
    
    local gXmlOutfits = ui.group(selfTab, "XML " .. t("self.outfits", "Outfits") .. " (" .. #state.outfits.xml_files .. ")", nil, nil, nil, nil, "outfits_xml")
    
    Self._xml_group = gXmlOutfits
    
    local function rebuild_xml_outfit_buttons()
        layout.clear_group(gXmlOutfits)
        layout.set_group_label(gXmlOutfits, "XML " .. t("self.outfits", "Outfits") .. " (" .. #state.outfits.xml_files .. ")")
        ui.label(gXmlOutfits, t("self.xml_outfits_desc", "Menyoo-style outfit files"), {r=150, g=150, b=150, a=255})
        
        ui.button(gXmlOutfits, "refresh_xml", t("self.refresh", "Refresh"), function()
            scan_xml_outfits()
            rebuild_xml_outfit_buttons()
            if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfits_refreshed", "Outfits refreshed") .. ": " .. #state.outfits.xml_files .. " XML", 2000) end
        end, t("self.refresh_desc", "Reload outfit files"))
        
        local xml_by_folder = {}
        for _, outfit in ipairs(state.outfits.xml_files) do
            local folder = outfit.subfolder or "Other"
            if not xml_by_folder[folder] then
                xml_by_folder[folder] = {}
            end
            table.insert(xml_by_folder[folder], outfit)
        end
        
        local xml_folder_names = {}
        for folder in pairs(xml_by_folder) do
            table.insert(xml_folder_names, folder)
        end
        table.sort(xml_folder_names)
        
        for _, folder in ipairs(xml_folder_names) do
            local outfits = xml_by_folder[folder]
            ui.label(gXmlOutfits, "[ " .. folder .. " ] (" .. #outfits .. ")", {r=100, g=180, b=255, a=255})
            for i, outfit in ipairs(outfits) do
                ui.button(gXmlOutfits, "xml_" .. folder .. "_" .. i, outfit.name, function()
                    apply_xml_outfit(outfit)
                end)
            end
        end
        
        if #state.outfits.xml_files == 0 then
            ui.label(gXmlOutfits, t("self.no_xml_outfits", "No XML outfits found"), {r=255, g=200, b=100, a=255})
            ui.label(gXmlOutfits, t("self.place_xml", "Place .xml files in:"), {r=150, g=150, b=150, a=255})
            ui.label(gXmlOutfits, "ShillenLua/Outfits/XML Outfits/", {r=100, g=200, b=255, a=255})
        end
    end
    
    ui.label(gXmlOutfits, t("self.xml_outfits_desc", "Menyoo-style outfit files"), {r=150, g=150, b=150, a=255})
    
    ui.button(gXmlOutfits, "refresh_xml", t("self.refresh", "Refresh"), function()
        scan_xml_outfits()
        rebuild_xml_outfit_buttons()
        if notify then notify.push(t("self.outfits", "Outfits"), t("self.outfits_refreshed", "Outfits refreshed") .. ": " .. #state.outfits.xml_files .. " XML", 2000) end
    end, t("self.refresh_desc", "Reload outfit files"))
    
    local xml_by_folder = {}
    for _, outfit in ipairs(state.outfits.xml_files) do
        local folder = outfit.subfolder or "Other"
        if not xml_by_folder[folder] then
            xml_by_folder[folder] = {}
        end
        table.insert(xml_by_folder[folder], outfit)
    end
    
    local xml_folder_names = {}
    for folder in pairs(xml_by_folder) do
        table.insert(xml_folder_names, folder)
    end
    table.sort(xml_folder_names)
    
    for _, folder in ipairs(xml_folder_names) do
        local outfits = xml_by_folder[folder]
        ui.label(gXmlOutfits, "[ " .. folder .. " ] (" .. #outfits .. ")", {r=100, g=180, b=255, a=255})
        for i, outfit in ipairs(outfits) do
            ui.button(gXmlOutfits, "xml_" .. folder .. "_" .. i, outfit.name, function()
                apply_xml_outfit(outfit)
            end)
        end
    end
    
    if #state.outfits.xml_files == 0 then
        ui.label(gXmlOutfits, t("self.no_xml_outfits", "No XML outfits found"), {r=255, g=200, b=100, a=255})
        ui.label(gXmlOutfits, t("self.place_xml", "Place .xml files in:"), {r=150, g=150, b=150, a=255})
        ui.label(gXmlOutfits, "ShillenLua/Outfits/XML Outfits/", {r=100, g=200, b=255, a=255})
    end
    
    return selfTab
end

function Self.on_tick()
    local ped = get_player_ped()
    if not ped or ped == 0 then return end
    local player_id = get_player_id()
    local n = get_native()
    local now = os.clock()
    
    if state.player.god_mode then
        if state.player.god_mode ~= player_enhancement_state.last_god_applied then
            if n and n.set_player_invincible then
                pcall(n.set_player_invincible, player_id, true)
            end
            player_enhancement_state.last_god_applied = state.player.god_mode
        end
    elseif player_enhancement_state.last_god_applied then
        if n and n.set_player_invincible then
            pcall(n.set_player_invincible, player_id, false)
        end
        player_enhancement_state.last_god_applied = false
    end
    
    if state.player.super_jump then
        if n and n.set_super_jump_this_frame then
            pcall(n.set_super_jump_this_frame, player_id)
        end
    end
    
    if state.player.fast_run then
        if not player_enhancement_state.last_fast_run or PLAYER_FAST_RUN_SPEED ~= player_enhancement_state.last_run_speed_mult then
            if n and n.set_run_sprint_multiplier_for_player then
                pcall(n.set_run_sprint_multiplier_for_player, player_id, PLAYER_FAST_RUN_SPEED)
            end
            player_enhancement_state.last_fast_run = true
            player_enhancement_state.last_run_speed_mult = PLAYER_FAST_RUN_SPEED
        end
    elseif player_enhancement_state.last_fast_run then
        if n and n.set_run_sprint_multiplier_for_player then
            pcall(n.set_run_sprint_multiplier_for_player, player_id, PLAYER_DEFAULT_RUN_SPEED)
        end
        player_enhancement_state.last_fast_run = false
        player_enhancement_state.last_run_speed_mult = PLAYER_DEFAULT_RUN_SPEED
    end
    
    if state.player.fast_run then
        if not player_enhancement_state.last_fast_run or PLAYER_FAST_RUN_SPEED ~= player_enhancement_state.last_swim_speed_mult then
            if n and n.set_swim_multiplier_for_player then
                pcall(n.set_swim_multiplier_for_player, player_id, PLAYER_FAST_RUN_SPEED)
            end
            player_enhancement_state.last_swim_speed_mult = PLAYER_FAST_RUN_SPEED
        end
    elseif player_enhancement_state.last_swim_speed_mult ~= PLAYER_DEFAULT_SWIM_SPEED then
        if n and n.set_swim_multiplier_for_player then
            pcall(n.set_swim_multiplier_for_player, player_id, PLAYER_DEFAULT_SWIM_SPEED)
        end
        player_enhancement_state.last_swim_speed_mult = PLAYER_DEFAULT_SWIM_SPEED
    end
    
    if state.player.no_ragdoll then
        if player_enhancement_state.last_no_ragdoll ~= true then
            if n and n.set_ped_can_ragdoll then
                pcall(n.set_ped_can_ragdoll, ped, false)
            end
            player_enhancement_state.last_no_ragdoll = true
        end
        if n and n.set_ped_can_ragdoll then
            pcall(n.set_ped_can_ragdoll, ped, false)
        end
    else
        if player_enhancement_state.last_no_ragdoll == true then
            if n and n.set_ped_can_ragdoll then
                pcall(n.set_ped_can_ragdoll, ped, true)
            end
            player_enhancement_state.last_no_ragdoll = false
        end
    end
    
    if state.player.never_wanted and now > player_enhancement_state.last_wanted_check then
        if n and n.clear_player_wanted_level then
            pcall(n.clear_player_wanted_level, player_id)
        end
        if n and n.set_player_wanted_level then
            pcall(n.set_player_wanted_level, player_id, 0, false)
        end
        if n and n.set_max_wanted_level then
            pcall(n.set_max_wanted_level, 0)
        end
        player_enhancement_state.last_wanted_check = now + WANTED_LEVEL_CHECK_INTERVAL
    end
    
end

return Self
