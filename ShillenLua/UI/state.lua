-- -------------------------------------------------------------------------
-- ShillenLua - UI/state.lua
-- UI State Management
-- -------------------------------------------------------------------------

local state = {}

local theme = require("ShillenLua.UI.theme")

-- UI State
state.ui = {
    open = false,
    active_tab = 1,
    active_dropdown = nil,
    dropdown_just_opened = false,
    dragging_slider = nil,
    block_input = false
}

-- Window state
state.window = {
    x = theme.data.origin_x,
    y = theme.data.origin_y,
    is_dragging = false,
    drag_offset = { x = 0, y = 0 }
}

-- Animation state
state.animation = {
    open = false,
    progress = 0.0,
    target = 0.0,  -- Start closed (was 1.0 which caused flickering)
    speed = 0.15
}

-- Scroll state
state.scroll = {
    y = 0,
    max_y = 0,
    is_dragging = false
}

state.sidebar_scroll = {
    y = 0,
    max_y = 0
}

-- Dropdown scroll state
state.dropdown_scroll = {
    y = 0,
    max_y = 0,
    active_id = nil
}

-- Mouse state
state.mouse = {
    x = 0,
    y = 0,
    down = false,
    clicked = false,
    scroll_delta = 0
}

-- Fonts
state.fonts = {
    regular = nil
}

-- Particles
state.particles = {}

-- Active tab indicator position
state.active_tab_y = nil

-- Feature-specific state (heist subtabs, solo launch, etc.)
state.features = {
    heist_subtab = 1,
    self_subtab = 1,  -- 1 = General, 2 = Outfits
    outfit_subtab = 1, -- 1 = JSON, 2 = XML
    spawner_subtab = 1, -- 1 = Spawner, 2 = Spawn Options
    solo_launch = {
        casino = false,
        apartment = false,
        doomsday = false
    },
    solo_launch_prev = {
        casino = false,
        apartment = false,
        doomsday = false
    }
}

-- Outfit state (1:1 ClickUl: Spawn Ped / Apply to Player / Change Player Model)
state.outfits = {
    json_files = {},
    xml_files = {},
    json_loaded = false,
    xml_loaded = false,
    json_search = "",
    xml_search = "",
    spawn_mode = 2,        -- 1 = Spawn Ped, 2 = Apply to Player, 3 = Change Player Model
    delete_old_outfit = true,
    disable_collision = false,
    spawned_json = {},     -- list of { ped, attachments, file_path } for JSON
    spawned_xml = {},      -- list of { ped, attachments, file_path } for XML
}

-- Player enhancement states
state.player = {
    god_mode = false,
    super_jump = false,
    fast_run = false,
    never_wanted = false,
    no_ragdoll = false,
    wanted_level = 0,  -- selected wanted level (0-5) for slider
    infinite_stamina = false,
    -- New features
    invisible = false,
    explosive_ammo = false,
    fire_ammo = false,
    explosive_melee = false,
    everyone_ignore = false,
    infinite_ammo = false,
    no_headshot = false,
    -- Weapon Management
    damage_multiplier = 1.0,
    reduced_damage = false,
    unlimited_ability = false
}

-- Font load attempted flag
state.font_load_attempted = false

-- Reset cache (called when menu closes)
-- NOTE: Don't reset particles - they should persist between open/close
function state.reset_cache()
    state.ui.active_dropdown = nil
    state.ui.dropdown_just_opened = false
    state.ui.dragging_slider = nil
    state.dropdown_scroll.y = 0
    state.dropdown_scroll.max_y = 0
    state.dropdown_scroll.active_id = nil
    -- Don't reset particles to avoid flickering on menu reopen
    -- state.particles = {}
end

-- Reset scroll
function state.reset_scroll()
    state.scroll.y = 0
    state.scroll.max_y = 0
    state.sidebar_scroll.y = 0
    state.sidebar_scroll.max_y = 0
end

-- Update window position after theme change
function state.update_window_position()
    state.window.x = theme.data.origin_x
    state.window.y = theme.data.origin_y
end

return state
