-- -------------------------------------------------------------------------
-- ShillenLua - Data/heist.lua
-- Heist data (globals, configs, presets)
-- -------------------------------------------------------------------------

local heist_data = {}

-- =========================================================================
-- Cayo Perico Data
-- =========================================================================

heist_data.cayo = {
    -- Globals
    globals = {
        Host = 1980923,
        P2 = 1980924,
        P3 = 1980925,
        P4 = 1980926,
        ReadyBase = 1981147
    },
    
    ready = {
        PLAYER1 = 1981156,
        PLAYER2 = 1981184,
        PLAYER3 = 1981211,
        PLAYER4 = 1981238
    },
    
    -- Default cuts
    cuts = {
        host = 100,
        player2 = 100,
        player3 = 100,
        player4 = 100
    },
    
    -- Default config
    config = {
        diff = 126823,          -- Normal difficulty
        app = 65535,            -- All Approaches
        wep = 1,                -- Weapon
        tgt = 5,                -- Panther Statue
        sec_comp = "GOLD",      -- Compound Loot
        sec_isl = "GOLD",       -- Island Loot
        amt_comp = 255,
        amt_isl = 16777215,
        paint = 127,
        val_cash = 83250,
        val_weed = 135000,
        val_coke = 202500,
        val_gold = 333333,
        val_art = 180000
    },
    
    -- Teleport locations
    teleports = {
        underwater_tunnel = { x = 5051.0, y = -5822.0, z = 2.0 },
        residence = { x = 5010.0, y = -5753.0, z = 30.0 },
        main_target = { x = 5006.0, y = -5754.0, z = 16.0 },
        gate = { x = 4992.0, y = -5720.0, z = 21.0 },
        center = { x = 4971.0, y = -5136.0, z = 4.0 },
        loot1 = { x = 5002.0, y = -5751.0, z = 16.0 },
        loot2 = { x = 5031.0, y = -5737.0, z = 19.0 },
        loot3 = { x = 5081.0, y = -5756.0, z = 17.0 },
        gate_outside = { x = 4977.0, y = -5706.0, z = 20.0 },
        airport = { x = 4443.0, y = -4510.0, z = 5.0 },
        escape = { x = 4771.0, y = -6163.0, z = 5.0 }
    },
    
    -- Target options
    targets = {
        { name = "Tequila", value = 0 },
        { name = "Ruby Necklace", value = 1 },
        { name = "Bearer Bonds", value = 2 },
        { name = "Pink Diamond", value = 3 },
        { name = "Madrazo Files", value = 4 },
        { name = "Panther Statue", value = 5 }
    },
    
    -- Weapon options
    weapons = {
        { name = "Aggressor", value = 1 },
        { name = "Conspirator", value = 2 },
        { name = "Crackshot", value = 3 },
        { name = "Soboteur", value = 4 },
        { name = "Marksman", value = 5 }
    },
    
    -- Loot options
    loot_types = { "CASH", "WEED", "COKE", "GOLD" }
}

-- =========================================================================
-- Casino Data
-- =========================================================================

heist_data.casino = {
    -- Globals for cuts
    cuts_globals = {
        P1 = 1966718 + 1497 + 736 + 92,
        P2 = 1966718 + 1497 + 736 + 93,
        P3 = 1966718 + 1497 + 736 + 94,
        P4 = 1966718 + 1497 + 736 + 95
    },
    
    -- Default cuts
    cuts = {
        player1 = 100,
        player2 = 100,
        player3 = 100,
        player4 = 100
    },
    
    -- Ready globals
    ready = {
        PLAYER1 = 1966791,
        PLAYER2 = 1966719,
        PLAYER3 = 1966746,
        PLAYER4 = 1966773
    },
    
    -- Approach options
    approaches = {
        { name = "Silent & Sneaky", value = 1 },
        { name = "The Big Con", value = 2 },
        { name = "Aggressive", value = 3 }
    },
    
    -- Target options
    targets = {
        { name = "Cash", value = 0 },
        { name = "Gold", value = 1 },
        { name = "Art", value = 2 },
        { name = "Diamonds", value = 3 }
    }
}

-- =========================================================================
-- Apartment Heist Data
-- =========================================================================

heist_data.apartment = {
    -- Heist definitions
    heists = {
        { name = "The Fleeca Job", stat_val = 3 },
        { name = "The Prison Break", stat_val = 131075 },
        { name = "The Humane Labs", stat_val = 262147 },
        { name = "Series A Funding", stat_val = 524291 },
        { name = "The Pacific Standard", stat_val = 1572867 }
    },
    
    -- Cuts globals
    cuts_globals = {
        P1 = 1930733,
        P2 = 1930734,
        P3 = 1930735,
        P4 = 1930736
    },
    
    -- Default cuts
    cuts = {
        player1 = 100,
        player2 = 100,
        player3 = 100,
        player4 = 100
    }
}

-- =========================================================================
-- Doomsday Data
-- =========================================================================

heist_data.doomsday = {
    -- Act definitions
    acts = {
        { name = "Act I: The Data Breaches", value = 1 },
        { name = "Act II: The Bogdan Problem", value = 2 },
        { name = "Act III: The Doomsday Scenario", value = 3 }
    },
    
    -- Cuts globals
    cuts_globals = {
        P1 = 1969406,
        P2 = 1969407,
        P3 = 1969408,
        P4 = 1969409
    },
    
    -- Default cuts
    cuts = {
        player1 = 100,
        player2 = 100,
        player3 = 100,
        player4 = 100
    },
    
    -- Blip sprites
    blips = {
        facility = 590,
        heist = 590
    }
}

-- =========================================================================
-- Cluckin Bell Data
-- =========================================================================

heist_data.cluckin = {
    stats = {
        progress = "SALV23_INST_PROG",
        gen_bs = "SALV23_GEN_BS",
        scope_bs = "SALV23_SCOPE_BS",
        fm_prog = "SALV23_FM_PROG",
        cooldown = "SALV23_CFR_COOLDOWN"
    }
}

-- =========================================================================
-- Common Teleport Coordinates
-- =========================================================================

heist_data.common_teleports = {
    mazebank = { x = -75.0, y = -818.0, z = 326.0 }
}

return heist_data
