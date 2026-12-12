local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame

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
	self:ConfigureIndicator(frame, frame.texture, slot, id, db, 'ALERT')
end
