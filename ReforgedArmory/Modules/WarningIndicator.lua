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

	local db = E.db.reforgedArmory[string.lower(which)].warningIndicator
	local point1, relativePoint1, point2, relativePoint2, size, x1, y1, x2, y2, spacing = module:GetWarningPoints(info.slotID, db)
	slot.ReforgedArmory.WarningIndicator:SetPoint(point1, slot, relativePoint1, x1, y1)
	slot.ReforgedArmory.WarningIndicator:SetPoint(point2, slot, relativePoint2, x2, y2)
	slot.ReforgedArmory.WarningIndicator:Size(size)
	slot.ReforgedArmory.WarningIndicator.texture = Engine.CreateTexture(slot.ReforgedArmory.WarningIndicator, nil, 'BACKGROUND')
	slot.ReforgedArmory.WarningIndicator.texture:SetInside()
	slot.ReforgedArmory.WarningIndicator.texture:SetTexture(WarningTexture)
	slot.ReforgedArmory.WarningIndicator.texture:SetVertexColor(1, 0, 0, 1)
	slot.ReforgedArmory.WarningIndicator:SetFrameLevel(slot:GetFrameLevel() + 3)
	slot.ReforgedArmory.WarningIndicator:EnableMouse(true)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnEnter', OnEnter)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnLeave', OnLeave)
	slot.ReforgedArmory.WarningIndicator:SetScript('OnHide', OnLeave)
end
