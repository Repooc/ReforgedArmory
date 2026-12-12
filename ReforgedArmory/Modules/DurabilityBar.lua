local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame
local LSM = E.Libs.LSM

local function GetDurabilityBarSlotDB(slotID)
	if not slotID then module:Print('GetDurabilityBarSlotDB: No slotID provided') return end
	if slotID <= 5 or (slotID == 9 or slotID == 15) or (slotID >= 6 and slotID <= 8) or (slotID >= 10 and slotID <= 14) then --* Left & Right Side
		return E.db.reforgedArmory.character.durability
	elseif slotID == 16 then																			--* MainHandSlot
		return E.db.reforgedArmory.character.durability.MainHandSlot
	elseif slotID == 17 then																			--* SecondaryHandSlot
		return E.db.reforgedArmory.character.durability.SecondaryHandSlot
	else																								--* RangedSlot
		return E.db.reforgedArmory.character.durability.RangedSlot
	end
end

function module:CreateDurabilityBar(which, slot)
    if not which or not slot then return end
	if which and string.lower(which) ~= 'character' then return end
	if slot.RA_DurabilityBar then return end

	local slotName = slot:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]

	local bar = CreateFrame('StatusBar', '$parent.RA_DurabilityBar', slot)
	slot.RA_DurabilityBar = bar
	bar:Hide()
	bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
	bar:SetFrameStrata('HIGH')
	bar:SetFrameLevel(5)
	local backdrop = CreateFrame('Frame', nil, bar)
	backdrop:SetOutside(bar)
	backdrop:SetTemplate()
	backdrop:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
	bar.backdrop = backdrop

	bar.Text = Engine.CreateFontString(bar, nil, 'OVERLAY')
	bar.Text:FontTemplate(LSM:Fetch('font', 'PT Sans Narrow'), 9, 'OUTLINE')
	bar.Text:SetPoint('CENTER')
	bar.Text:SetText('')

	local holder = CreateFrame('Frame', nil, bar)
	bar.Holder = holder
	bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0, 0 - (E.Border * 2))
	bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0, 0 + (E.Border * 2))
	bar.Holder:Point('RIGHT', slot, 'LEFT', 5, 0)
	bar:SetOrientation('VERTICAL')

	bar:SetAllPoints(bar.Holder)

	local function OnEnter()
		if bar.max and bar.max > 0 then
			bar:SetAlpha(1)
		end
	end

	local function OnLeave()
		if E.db.reforgedArmory.character.durability.mouseover and not bar:IsMouseOver() and not slot:IsMouseOver() then
			bar:SetAlpha(0)
		end
	end

	slot:HookScript('OnEnter', OnEnter)
	slot:HookScript('OnLeave', OnLeave)

	bar:HookScript('OnEnter', OnEnter)
	bar:HookScript('OnLeave', OnLeave)
end

function module:ConfigDurabilityBar(which, slot)
	if which and string.lower(which) ~= 'character' then return end
	if not slot or not slot.RA_DurabilityBar then return end

	local db = E.db.reforgedArmory.character.durability
	local slotName = slot:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]
	local bar = slot.RA_DurabilityBar
	local barDB = GetDurabilityBarSlotDB(info.slotID)
	bar.db, bar.barDB = db, barDB

	bar:SetFrameStrata(db.frameStrata)
	bar:SetFrameLevel(tonumber(db.frameLevel) or 5)
	local textOnly = db.style == 'TEXT'
	bar.Holder:ClearAllPoints()
	if textOnly then
		bar.Holder:SetAllPoints(slot)
		bar:SetStatusBarTexture(nil)
	else
		local isLeftSide = info.slotID <= 5 or info.slotID == 9 or info.slotID == 15
		local horizontal = self:AnchorSlotBar(bar.Holder, slot, barDB, isLeftSide)
		bar:SetOrientation(horizontal and 'HORIZONTAL' or 'VERTICAL')
		bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
	end
	bar.backdrop:SetShown(not textOnly)

	bar.Text:FontTemplate(LSM:Fetch('font', barDB.text.font), barDB.text.fontSize, barDB.text.fontOutline)
	bar.Text:ClearAllPoints()
	if textOnly then
		local placement = barDB.textOnly
		bar.Text:SetPoint(placement.anchorPoint, bar, placement.anchorPoint, placement.xOffset, placement.yOffset)
	else
		bar.Text:SetPoint('CENTER', bar, 'CENTER', barDB.text.xOffset or 0, barDB.text.yOffset or 0)
	end
	if bar.Text.SetRotation then bar.Text:SetRotation(math.rad(barDB.text.rotation or 0)) end

	bar.Text:SetShown(textOnly or barDB.text.enable)
	bar:SetShown(db.enable)
end
