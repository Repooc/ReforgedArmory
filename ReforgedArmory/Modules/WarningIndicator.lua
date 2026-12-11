local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame
local WarningTexture = [[Interface\Buttons\WHITE8X8]]

local function OnEnter(frame)
	if not frame or not frame.reason then return end

	_G.GameTooltip:SetOwner(frame, 'ANCHOR_RIGHT')
	_G.GameTooltip:ClearLines()
	_G.GameTooltip:AddLine(module:GetEquipmentSlotLabel(frame.slotID), 1, 0.82, 0)
	_G.GameTooltip:AddLine(frame.reason, 1, 1, 1, true)
	_G.GameTooltip:Show()
end

local function OnLeave(frame)
	if _G.GameTooltip:GetOwner() ~= frame then return end
	_G.GameTooltip:ClearLines()
	_G.GameTooltip:Hide()
end

function module:CreateWarningIndicator(which, slot, info)
	if not which or not slot or not info then return end
	if slot.ReforgedArmory.WarningIndicator then return end

	slot.ReforgedArmory.WarningIndicator = CreateFrame('Frame', nil, slot)
	slot.ReforgedArmory.WarningIndicator.slotID = info.slotID
	slot.ReforgedArmory.WarningIndicator:Hide()

	slot.ReforgedArmory.WarningIndicator.texture = Engine.CreateTexture(slot.ReforgedArmory.WarningIndicator, nil, 'BACKGROUND')
	slot.ReforgedArmory.WarningIndicator:SetFrameLevel(slot:GetFrameLevel() + 3)
	slot.ReforgedArmory.WarningIndicator:EnableMouse(true)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnEnter', OnEnter)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnLeave', OnLeave)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnHide', OnLeave)
	self:ConfigureWarningIndicator(which, slot, info.slotID)
end

function module:ConfigureWarningIndicator(which, slot, id)
	local frame = slot.ReforgedArmory.WarningIndicator
	local db = E.db.reforgedArmory[string.lower(which)].warningIndicator
	frame:ClearAllPoints()
	frame.texture:ClearAllPoints()
	if db.style == 'ICON' then
		frame:Size(db.size)
		frame:SetPoint(db.anchorPoint, slot, db.anchorPoint, db.xOffset, db.yOffset)
		frame.texture:SetAllPoints()
		frame.texture:SetTexture([[Interface\DialogFrame\UI-Dialog-Icon-AlertNew]])
		frame.texture:SetVertexColor(1, 1, 1, 1)
	else
		local point1, relativePoint1, point2, relativePoint2, size, x1, y1, x2, y2 = self:GetWarningPoints(id, db)
		frame:Size(size)
		frame:SetPoint(point1, slot, relativePoint1, x1, y1)
		frame:SetPoint(point2, slot, relativePoint2, x2, y2)
		frame.texture:SetInside()
		frame.texture:SetTexture(WarningTexture)
		frame.texture:SetVertexColor(1, 0.2, 0, 1)
	end
end
