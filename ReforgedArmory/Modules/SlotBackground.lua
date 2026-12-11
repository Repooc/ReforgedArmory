local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame
-- local S = E:GetModule('Skins')
-- local LSM = E.Libs.LSM
local GradientTexture = [[Interface\AddOns\ReforgedArmory\Media\Gradient]]

function module:CreateSlotBackground(which, slot)
	if not which or not slot then return end
	if slot.ReforgedArmory.SlotBackground then return end

	slot.ReforgedArmory.SlotBackground = Engine.CreateTexture(slot, nil, 'BACKGROUND')

	local db = E.db.reforgedArmory[string.lower(which)].slotBackground
	local slotName = slot:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]
	local direction = info.direction

	if direction then
		local color = db.color
		local point, relativePoint, x, y = module:GetSlotBackgroundPoints(info.slotID, db)

		slot.ReforgedArmory.SlotBackground:ClearAllPoints()
		slot.ReforgedArmory.SlotBackground:SetPoint(point, slot, relativePoint, x, y)
		slot.ReforgedArmory.SlotBackground:Size(132, 41)
		slot.ReforgedArmory.SlotBackground:SetTexture(GradientTexture)
		slot.ReforgedArmory.SlotBackground:SetVertexColor(color.r, color.g, color.b)
		if direction == 'LEFT' then
			slot.ReforgedArmory.SlotBackground:SetTexCoord(0, 1, 0, 1)
		else
			slot.ReforgedArmory.SlotBackground:SetTexCoord(1, 0, 0, 1)
		end

		slot.ReforgedArmory.SlotBackground:Hide()
	end
end

function module:ConfigureSlotBackground(which, slot)
	if not which or not slot then return end
	if not slot.ReforgedArmory.SlotBackground then return end

	local db = E.db.reforgedArmory[string.lower(which)].slotBackground
	local slotName = slot:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]
	local direction = info.direction

	if direction then
		local color = db.color
		local point, relativePoint, x, y = module:GetSlotBackgroundPoints(info.slotID, db)

		slot.ReforgedArmory.SlotBackground:ClearAllPoints()
		slot.ReforgedArmory.SlotBackground:SetPoint(point, slot, relativePoint, x, y)
		slot.ReforgedArmory.SlotBackground:Size(132, 41)
		slot.ReforgedArmory.SlotBackground:SetTexture(GradientTexture)
		slot.ReforgedArmory.SlotBackground:SetVertexColor(color.r, color.g, color.b)
		if direction == 'LEFT' then
			slot.ReforgedArmory.SlotBackground:SetTexCoord(0, 1, 0, 1)
		else
			slot.ReforgedArmory.SlotBackground:SetTexCoord(1, 0, 0, 1)
		end

		slot.ReforgedArmory.SlotBackground:SetShown(db.enable)
	end
end

function module:UpdateSlotBackground(which, slot)
	if not which or not slot then return end
	if not slot.ReforgedArmory.SlotBackground then return end

	local db = E.db.reforgedArmory[string.lower(which)]
	local slotName = slot:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]
	local direction = info.direction

	if direction and not info.ignored then
		local showWarning = slot.ReforgedArmory.WarningIndicator.showWarning
		local warnColor = (showWarning and db.slotBackground.warning.enable) and db.slotBackground.warning.color or db.slotBackground.color
		slot.ReforgedArmory.SlotBackground:SetVertexColor(warnColor.r, warnColor.g, warnColor.b)
	end
end

function module:GetSlotBackgroundPoints(id, db)
	if not id or not db then return end
	local x, y = db.xOffset, db.yOffset

	if id <= 5 or (id == 9 or id == 15) then --* Left Side
		return 'LEFT', 'LEFT', x, y
	elseif (id >= 6 and id <= 8) or (id >= 10 and id <= 14) or id == 16 then	--* Right Side
		return 'RIGHT', 'RIGHT', -x, y
	else									 --* Left Side (RangedSlot)
		return 'LEFT', 'LEFT', x, y
	end
end
