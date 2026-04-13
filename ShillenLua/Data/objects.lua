-- -------------------------------------------------------------------------
-- ShillenLua - Data/objects.lua
-- Extended Object Database for Spawner
-- -------------------------------------------------------------------------

local objects = {}

-- =========================================================================
-- Object Categories
-- =========================================================================

-- Special & Fun objects
objects.special = {
    { name = "UFO", model = "p_spinning_anus_s" },
    { name = "Alien Egg", model = "prop_alien_egg_01" },
    { name = "Alien Head", model = "sum_prop_ac_alienhead_01a" },
    { name = "Giant Donut", model = "prop_donut_01" },
    { name = "Giant Burger", model = "prop_huge_display_burger" },
    { name = "Giant Hotdog", model = "prop_huge_display_hotdog" },
    { name = "Toilet", model = "prop_toilet_01" },
    { name = "Shopping Cart", model = "prop_rub_trolley01a" },
    { name = "Christmas Tree", model = "prop_xmas_tree_int" },
    { name = "Beach Ball", model = "prop_beachball_02" },
    { name = "Ferris Wheel Cart", model = "prop_ferris_car_01" },
    { name = "Porta Potty", model = "prop_portacabin01" },
    { name = "Disco Ball", model = "ba_prop_battle_disco_ball" },
    { name = "Monkey Statue", model = "prop_cs_monkey_01" },
    { name = "Arcade Machine", model = "prop_arcade_01" },
    { name = "Gold Bar", model = "ch_prop_gold_bar_01a" },
    { name = "Money Bag", model = "prop_money_bag_01" },
    { name = "Weed Plant", model = "prop_weed_02" },
    { name = "Beer Keg", model = "prop_beer_keg_01" },
    { name = "Huge Block", model = "bkr_prop_biker_bblock_huge_01" },
    { name = "Arena Huge Block", model = "ar_prop_ar_bblock_huge_01" },
}

-- Ramps and stunts
objects.ramps = {
    { name = "Small Ramp", model = "prop_mp_ramp_01" },
    { name = "Medium Ramp", model = "prop_mp_ramp_02" },
    { name = "Large Ramp", model = "prop_mp_ramp_03" },
    { name = "Biker Ramp", model = "bkr_prop_biker_jump_01a" },
    { name = "Stunt Tube S", model = "stt_prop_stunt_tube_s" },
    { name = "Stunt Tube M", model = "stt_prop_stunt_tube_m" },
    { name = "Stunt Tube L", model = "stt_prop_stunt_tube_l" },
    { name = "Stunt Tube Entry", model = "stt_prop_stunt_tube_ent" },
    { name = "Stunt Tube End", model = "stt_prop_stunt_tube_end" },
    { name = "Stunt Jump", model = "stt_prop_stunt_jump" },
    { name = "Half Pipe", model = "stt_prop_stunt_tube_qp" },
    { name = "Loop Section", model = "stt_prop_stunt_tube_crn" },
    { name = "Spiral Section", model = "stt_prop_stunt_tube_sp" },
}

-- Barriers and obstacles
objects.barriers = {
    { name = "Concrete Barrier", model = "prop_barrier_work06a" },
    { name = "Metal Barrier", model = "prop_barrier_work05" },
    { name = "Police Barrier", model = "prop_barrier_work01a" },
    { name = "Jersey Barrier", model = "prop_barrier_wat_03a" },
    { name = "Tire Wall", model = "prop_offroad_tyres02" },
    { name = "Road Block", model = "prop_roadblock01a" },
    { name = "Traffic Cone", model = "prop_roadcone01a" },
    { name = "Traffic Cone Big", model = "prop_roadcone02a" },
    { name = "Traffic Barrel", model = "prop_barrel_01a" },
    { name = "Water Barrier", model = "prop_barrier_wat_01a" },
    { name = "Orange Fence", model = "prop_mp_barrier_01" },
    { name = "Metal Gate", model = "prop_gate_prison_01" },
}

-- Containers and storage
objects.containers = {
    { name = "Container Red", model = "prop_container_01a" },
    { name = "Container Blue", model = "prop_container_01b" },
    { name = "Container Yellow", model = "prop_container_01c" },
    { name = "Container Green", model = "prop_container_01d" },
    { name = "Container Brown", model = "prop_container_01e" },
    { name = "Container Gray", model = "prop_container_01f" },
    { name = "Container Open", model = "prop_container_01g" },
    { name = "Crate Small", model = "prop_box_wood01a" },
    { name = "Crate Medium", model = "prop_box_wood02a" },
    { name = "Crate Large", model = "prop_box_wood03a" },
    { name = "Dumpster", model = "prop_dumpster_01a" },
    { name = "Dumpster Green", model = "prop_dumpster_02a" },
    { name = "Skip Bin", model = "prop_skip_08a" },
}

-- Vehicles and transport objects
objects.vehicles = {
    { name = "Boat Trailer", model = "prop_boat_01" },
    { name = "Cargo Trailer", model = "prop_trailer_01a" },
    { name = "Fuel Tanker", model = "prop_truk_petrol" },
    { name = "Forklift Cargo", model = "prop_forklift_01a" },
    { name = "Plane Wing", model = "prop_plane_wing_l_dam" },
    { name = "Wind Turbine", model = "prop_windmill_01" },
    { name = "Wind Turbine Blades", model = "prop_windmill_01_blade" },
    { name = "Satellite Dish", model = "prop_sdrail_03a" },
}

-- Furniture and indoor
objects.furniture = {
    { name = "Sofa", model = "prop_rub_couch01" },
    { name = "Armchair", model = "prop_armchair_01" },
    { name = "Office Chair", model = "prop_off_chair_01" },
    { name = "Table Wood", model = "prop_table_01" },
    { name = "Table Glass", model = "prop_table_03" },
    { name = "Desk", model = "prop_office_desk_01" },
    { name = "TV Flat", model = "prop_tv_flat_01" },
    { name = "TV Monitor", model = "prop_tv_03" },
    { name = "Computer", model = "prop_laptop_01a" },
    { name = "Printer", model = "prop_printer_01" },
    { name = "Safe", model = "prop_ld_int_safe_01" },
    { name = "Bookshelf", model = "prop_book_shelf_01" },
    { name = "Bed Single", model = "prop_bed_01" },
    { name = "Bed Double", model = "prop_mattress_01" },
    { name = "Lamp Floor", model = "prop_ld_furn_01" },
    { name = "Lamp Table", model = "prop_table_lamp_01" },
    { name = "Rug", model = "prop_rug_01" },
    { name = "Plant Pot", model = "prop_plant_int_04a" },
    { name = "Fridge", model = "prop_fridge_01" },
    { name = "Microwave", model = "prop_micro_01" },
}

-- Weapons and military
objects.military = {
    { name = "Ammo Crate", model = "prop_mb_crate_01a" },
    { name = "Weapon Crate", model = "prop_box_guncase_01a" },
    { name = "Sandbag Barricade", model = "prop_mb_sandblock_01" },
    { name = "Fuel Barrel", model = "prop_barrel_exp_01a" },
    { name = "Explosive Barrel", model = "prop_barrel_exp_01b" },
    { name = "Radar Dish", model = "prop_air_bigradar" },
    { name = "Generator", model = "prop_generator_01a" },
    { name = "Fire Hydrant", model = "prop_fire_hydrant_1" },
    { name = "Gas Tank", model = "prop_gas_tank_01a" },
    { name = "Gas Canister", model = "prop_gas_canister" },
    { name = "Propane Tank", model = "prop_propane_tank_01a" },
}

-- Nature and outdoor
objects.nature = {
    { name = "Rock Small", model = "prop_rock_1_a" },
    { name = "Rock Medium", model = "prop_rock_3_a" },
    { name = "Rock Large", model = "prop_rock_5_a" },
    { name = "Boulder", model = "prop_rock_4_a" },
    { name = "Tree Pine", model = "prop_tree_pine_01" },
    { name = "Tree Oak", model = "prop_tree_oak_01" },
    { name = "Tree Palm", model = "prop_palm_sm_01a" },
    { name = "Bush", model = "prop_bush_lrg_01b" },
    { name = "Hedge", model = "prop_hedge_01" },
    { name = "Flower Pot", model = "prop_plant_int_03a" },
    { name = "Hay Bale", model = "prop_hay_bale_01" },
    { name = "Campfire", model = "prop_beach_fire" },
    { name = "Picnic Table", model = "prop_picnictable_01" },
    { name = "Park Bench", model = "prop_bench_01a" },
    { name = "Trash Can", model = "prop_bin_01a" },
    { name = "Street Light", model = "prop_streetlight_01" },
}

-- Signs and decorations
objects.signs = {
    { name = "Stop Sign", model = "prop_sign_road_02a" },
    { name = "Speed Limit", model = "prop_sign_road_01a" },
    { name = "Warning Sign", model = "prop_sign_road_04a" },
    { name = "Caution Sign", model = "prop_sign_caution_01" },
    { name = "No Entry Sign", model = "prop_sign_noentry" },
    { name = "Construction Sign", model = "prop_consign_01a" },
    { name = "American Flag", model = "prop_flag_us" },
}

-- Sports and recreation
objects.sports = {
    { name = "Basketball", model = "prop_bskball_01" },
    { name = "Football", model = "prop_football_01" },
    { name = "Soccer Ball", model = "prop_football_02" },
    { name = "Tennis Ball", model = "prop_tennis_ball" },
    { name = "Golf Ball", model = "prop_golf_ball" },
    { name = "Pool Ball", model = "prop_poolball_1" },
    { name = "Bowling Ball", model = "prop_bowling_ball" },
    { name = "Dart Board", model = "prop_dart_bd_01" },
    { name = "Golf Bag", model = "prop_golf_bag_01" },
    { name = "Skateboard", model = "prop_skateboard_01" },
    { name = "Surfboard", model = "prop_surf_board_01" },
    { name = "Yoga Mat", model = "prop_yoga_mat_01" },
    { name = "Punching Bag", model = "prop_punch_bag_l" },
}

-- =========================================================================
-- Utility Functions
-- =========================================================================

-- Get all objects as flat list
function objects.get_all()
    local all = {}
    local categories = {"special", "ramps", "barriers", "containers", "vehicles", "furniture", "military", "nature", "signs", "sports"}
    
    for _, cat_name in ipairs(categories) do
        local cat = objects[cat_name]
        if cat then
            for _, obj in ipairs(cat) do
                table.insert(all, obj)
            end
        end
    end
    
    return all
end

-- Get category list
function objects.get_categories()
    return {
        {name = "Special & Fun", id = "special"},
        {name = "Ramps & Stunts", id = "ramps"},
        {name = "Barriers & Blocks", id = "barriers"},
        {name = "Containers & Storage", id = "containers"},
        {name = "Vehicles & Transport", id = "vehicles"},
        {name = "Furniture & Indoor", id = "furniture"},
        {name = "Weapons & Military", id = "military"},
        {name = "Nature & Outdoor", id = "nature"},
        {name = "Signs & Decorations", id = "signs"},
        {name = "Sports & Recreation", id = "sports"},
    }
end

-- Get dropdown options for category
function objects.get_dropdown_options(category)
    local list = objects[category] or objects.special
    local options = {}
    for i, obj in ipairs(list) do
        options[i] = obj.name
    end
    return options
end

-- Get model by name
function objects.get_model(name)
    local categories = {"special", "ramps", "barriers", "containers", "vehicles", "furniture", "military", "nature", "signs", "sports"}
    
    for _, cat_name in ipairs(categories) do
        local cat = objects[cat_name]
        if cat then
            for _, obj in ipairs(cat) do
                if obj.name == name then
                    return obj.model
                end
            end
        end
    end
    
    return nil
end

-- Search objects by name
function objects.search(query)
    if not query or query == "" then return {} end
    
    query = query:lower()
    local results = {}
    
    for _, obj in ipairs(objects.get_all()) do
        if obj.name:lower():find(query, 1, true) or obj.model:lower():find(query, 1, true) then
            table.insert(results, obj)
        end
    end
    
    return results
end

return objects
