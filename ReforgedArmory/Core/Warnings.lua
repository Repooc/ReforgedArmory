local _, Engine = ...
local module = Engine.module
local E, L = Engine.Runtime, Engine.L
local slotLabels = {
    [1]=L["Head"], [2]=L["Neck"], [3]=L["Shoulders"], [5]=L["Chest"], [6]=L["Waist"],
    [7]=L["Legs"], [8]=L["Feet"], [9]=L["Wrists"], [10]=L["Hands"], [11]=L["Ring 1"],
    [12]=L["Ring 2"], [13]=L["Trinket 1"], [14]=L["Trinket 2"], [15]=L["Back"],
    [16]=L["Main Hand"], [17]=L["Off Hand"], [18]=L["Ranged"],
}

function module:GetEquipmentSlotLabel(slot) return slotLabels[slot] or tostring(slot) end

function module:GetWarningSlotValues()
    local values = CopyTable(slotLabels)
    if WOW_PROJECT_ID == WOW_PROJECT_MAINLINE or WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC then values[18] = nil end
    return values
end

function module:EvaluateWarnings(which, slot, data, unit, link)
    local options = E.db.reforgedArmory[string.lower(which)].warningIndicator
    local result = { missingEnchant = false, emptySockets = 0, unknown = false,
        excluded = not not options.excludedSlots[slot] }
    if not link or result.excluded then return result end
    if options.missingEnchant and not data.hasEnchant then
        local eligible = self:GetEnchantEligibility(slot, unit, nil, link, data.itemLevel)
        result.missingEnchant = eligible == true
        result.unknown = eligible == nil
    end
    if options.emptySocket then result.emptySockets = #(data.emptySockets or {}) end
    return result
end

function module:GetWarningReasons(warnings)
	local reasons = {}
	if warnings.excluded then
		reasons[#reasons + 1] = L["Enchant and socket checks are disabled for this slot."]
	else
		if warnings.missingEnchant then reasons[#reasons + 1] = L["Not Enchanted"] end
		if warnings.emptySockets > 0 then
			reasons[#reasons + 1] = L["Not Fully Gemmed"]..' ('..string.format(L["%d empty sockets"], warnings.emptySockets)..')'
		end
		if warnings.unknown then reasons[#reasons + 1] = L["Enchant eligibility could not be verified for this item."] end
	end
	return reasons
end

function module:CopyCharacterToInspect()
    local profile = E.db.reforgedArmory
    local targetAnchor = profile.inspect.avgItemLevel.frame.attachTo
    for key in pairs(Engine.ProfileDefaults.reforgedArmory.inspect) do
        local value = profile.character[key]
        if value ~= nil then profile.inspect[key] = type(value) == 'table' and CopyTable(value) or value end
    end
    local anchors = { CharacterLevelText = 'InspectLevelText', PaperDollFrame = 'InspectPaperDollFrame' }
    profile.inspect.avgItemLevel.frame.attachTo = anchors[profile.character.avgItemLevel.frame.attachTo] or targetAnchor
    self:ToggleItemLevelInfo()
    self:UpdateOptions('Inspect', true)
end
