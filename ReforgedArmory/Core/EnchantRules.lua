local _, Engine = ...
local module = Engine.module
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo

-- Slots describe permanent enhancements, including armor kits, inscriptions,
-- spellthreads and scopes. They do not describe the Enchanting profession alone.
local classicSlots = { [1]=true, [3]=true, [5]=true, [7]=true, [8]=true,
    [9]=true, [10]=true, [15]=true, [16]=true, [17]=true, [18]=true }
local midnightSlots = { [1]=true, [3]=true, [5]=true, [7]=true, [8]=true,
    [11]=true, [12]=true, [16]=true, [17]=true }
local legacyRetailSlots = { [2]=true, [3]=true, [5]=true, [7]=true, [8]=true,
    [9]=true, [10]=true, [11]=true, [12]=true, [15]=true, [16]=true, [17]=true }
local meleeWeapons = { INVTYPE_WEAPON=true, INVTYPE_2HWEAPON=true,
    INVTYPE_WEAPONMAINHAND=true, INVTYPE_WEAPONOFFHAND=true }
local scopedWeapons = { [2]=true, [3]=true, [18]=true } -- bow, gun, crossbow

local function EnchantingSkill()
    if GetProfessions and GetProfessionInfo then
        local first, second = GetProfessions()
        for _, index in pairs({ first, second }) do
            local _, _, skill, _, _, _, id = GetProfessionInfo(index)
            if id == 333 then return skill or 0 end
        end
    end
    return 0
end

local function RetailSlot(slot, level, equipLoc, subclass, quality, itemID)
    -- The Heart has a known restriction. Other Artifact item rules remain
    -- unverified where the slot would otherwise accept an enchant.
    if itemID == 158075 then return false end
    if slot == 16 or slot == 17 then
        if quality == 6 then return nil end
        if slot == 17 and (equipLoc == 'INVTYPE_SHIELD' or equipLoc == 'INVTYPE_HOLDABLE') then
            return level and level <= 120 or false
        end
        if meleeWeapons[equipLoc] then return true end
        return slot == 16 and (scopedWeapons[subclass] or subclass == 19) or false
    end
    if not level then return nil end
    -- Midnight scrolls require item level 120+. Older shoulder inscriptions and
    -- neck/cloak/bracer/glove
    -- scrolls are capped at 120. At the boundary both systems are valid.
    -- Sources: wowhead.com/spell=1236069, /item=128553, /item=52781,
    -- /item=83007 (Greater Tiger Claw Inscription);
    -- wow-professions.com/midnight/enchanting-guide (slot changes).
    local eligible = (level >= 120 and midnightSlots[slot])
        or (level <= 120 and legacyRetailSlots[slot]) or false
    if eligible and quality == 6 then return nil end
    return eligible
end

function module:GetEnchantEligibility(slot, unit, _, itemLink, effectiveLevel)
    if not itemLink then return false end
    local _, _, quality, baseLevel, _, _, _, _, equipLoc, _, _, _, subclass = GetItemInfo(itemLink)
    if not equipLoc or equipLoc == '' then return nil end
    if equipLoc == 'INVTYPE_RELIC' then return false end
    local itemID = tonumber(itemLink:match('item:(%d+)'))
    local level = effectiveLevel or baseLevel
    local project = WOW_PROJECT_ID
    if project == WOW_PROJECT_MAINLINE then
        return RetailSlot(slot, level, equipLoc, subclass, quality, itemID)
    end

    local forever = (WOW_PROJECT_CAMELOT and project == WOW_PROJECT_CAMELOT)
    local era = project == WOW_PROJECT_CLASSIC
    local mists = WOW_PROJECT_MISTS_CLASSIC and project == WOW_PROJECT_MISTS_CLASSIC
    local cata = WOW_PROJECT_CATACLYSM_CLASSIC and project == WOW_PROJECT_CATACLYSM_CLASSIC
    local tbc = WOW_PROJECT_BURNING_CRUSADE_CLASSIC and project == WOW_PROJECT_BURNING_CRUSADE_CLASSIC
    local wrath = WOW_PROJECT_WRATH_CLASSIC and project == WOW_PROJECT_WRATH_CLASSIC
    if not (forever or era or mists or cata or tbc or wrath) then return nil end

    if slot == 11 or slot == 12 then
        if forever then return nil end
        if era then return false end
        if not level then return nil end
        if level < 35 then return false end
        if unit ~= 'player' then return nil end
        -- Earlier ring recipes remain usable in later Classic expansions.
        -- The first TBC ring enchant requires Enchanting 360. Remote profession
        -- ranks are unavailable through inspect, so do not guess another player's.
        return (tbc or wrath or cata or mists) and unit == 'player'
            and level and level >= 35 and EnchantingSkill() >= 360 or false
    end
    if slot == 2 then return not not forever end
    if slot == 1 and mists then return false end -- removed in Blizzard 5.0.4
    if not classicSlots[slot] then return false end

    if equipLoc == 'INVTYPE_HOLDABLE' then
        -- Cata's Superior Intellect applies to offhands of item level 300+;
        -- Mists retains this recipe alongside its newer 372+ enchant.
        return slot == 17 and (forever or ((cata or mists) and level and level >= 300)) or false
    end
    if slot == 18 or ((slot == 16 or slot == 17) and not meleeWeapons[equipLoc] and equipLoc ~= 'INVTYPE_SHIELD') then
        return scopedWeapons[subclass] or (mists and subclass == 19) or false
    end
    return true
end

function module:CanEnchantSlot(...)
    return self:GetEnchantEligibility(...) == true
end
