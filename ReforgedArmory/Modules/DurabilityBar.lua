local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame
local LSM = E.Libs.LSM

local DurabilityConstants = Engine.Durability
local DurabilityBarOffsets = DurabilityConstants.Bar.OffSets
local MIN_BAR_LENGTHOFFSET, MAX_BAR_LENGTHOFFSET = DurabilityBarOffsets.MIN_BAR_LENGTHOFFSET, DurabilityBarOffsets.MAX_BAR_LENGTHOFFSET
local MIN_BAR_THICKNESS, MAX_BAR_THICKNESS = DurabilityConstants.Bar.Thickness.MIN_BAR_THICKNESS, DurabilityConstants.Bar.Thickness.MAX_BAR_THICKNESS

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
	-- bar:HookScript('OnSizeChanged', function(frame, width, height)
	-- 	print('OnSizeChanged', frame:GetName(), width, height)
	-- end)
	bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
	bar:SetFrameStrata('HIGH')
	bar:SetFrameLevel(5)
	local backdrop = CreateFrame('Frame', nil, bar)
	backdrop:SetOutside(bar)
	backdrop:SetTemplate()
	backdrop:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
	bar.backdrop = backdrop

	--! Disabled for now
	bar.Text = Engine.CreateFontString(bar, nil, 'OVERLAY')
	-- bar.Text:FontTemplate(LSM:Fetch('font', db.text.font), db.text.fontSize, db.text.fontOutline)
	bar.Text:FontTemplate(LSM:Fetch('font', 'PT Sans Narrow'), 9, 'OUTLINE')
	bar.Text:SetPoint('CENTER')
	bar.Text:SetText('')

	-- bar.bg = Engine.CreateTexture(bar, nil, 'BORDER')
	-- -- bar.bg:SetTexture(E.media.blankTex)
	-- bar.bg:SetAllPoints()
	-- bar.bg:Show()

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

	local direction = info.direction

	--! Attached to slot
	local barThickness = module:Clamp(barDB.thickness or MIN_BAR_THICKNESS, MIN_BAR_THICKNESS, MAX_BAR_THICKNESS)
	local lengthOffset = module:Clamp(barDB.lengthOffset or 0, MIN_BAR_LENGTHOFFSET, MAX_BAR_LENGTHOFFSET)
	local myX, myY = barDB.xOffset or 0, barDB.yOffset or 0

	bar:SetFrameStrata(db.frameStrata)
	bar:SetFrameLevel(tonumber(db.frameLevel) or 5)
	-- bar:SetStatusBarTexture(GradientTexture)
	-- bar.backdrop:SetBackdropBorderColor(1, 0, 0, 1)

	bar.Holder:ClearAllPoints()
	if barDB.anchorPoint == 'LEFT' then
		--* All Slots
		--* Vertical Bar on LEFT
		bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0 + E.Border + myX, 0 - E.Border + myY + lengthOffset)
		bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0 + E.Border + myX, 0 + E.Border + myY - lengthOffset)
		bar.Holder:Point('RIGHT', slot, 'LEFT', barThickness + myX, 0 + myY)
	elseif barDB.anchorPoint == 'RIGHT' then
		--* All Slots
		--* Vertical Bar on RIGHT
		bar.Holder:Point('TOPRIGHT', slot, 'TOPRIGHT', 0 - E.Border + myX, 0 - E.Border + myY + lengthOffset)
		bar.Holder:Point('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', 0 - E.Border + myX, 0 + E.Border + myY - lengthOffset)
		bar.Holder:Point('LEFT', slot, 'RIGHT', - barThickness + myX, 0 + myY)
	elseif barDB.anchorPoint == 'TOP' then
		--* All Slots
		--* Horizontal Bar on TOP
		bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0 + E.Border + myX - lengthOffset, 0 - E.Border + myY)
		bar.Holder:Point('TOPRIGHT', slot, 'TOPRIGHT', 0 - E.Border + myX + lengthOffset, 0 - E.Border + myY)
		bar.Holder:Point('BOTTOM', slot, 'TOP', 0 + myX, - barThickness + myY)
	elseif barDB.anchorPoint == 'BOTTOM' then
		--* All Slots
		--* Horizontal Bar on BOTTOM
		bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0 + E.Border + myX - lengthOffset, 0 + E.Border + myY)
		bar.Holder:Point('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', 0 - E.Border + myX + lengthOffset, 0 + E.Border + myY)
		bar.Holder:Point('TOP', slot, 'BOTTOM', 0 + myX, barThickness + myY)
	elseif barDB.anchorPoint == 'INSIDE' then
		--* Side Slots Only
		--* Vertical Bar on INSIDE
		if slot.IsLeftSide then
			--* Left Slots (Vertical Bar on RIGHT Side)
			bar.Holder:Point('TOPRIGHT', slot, 'TOPRIGHT', 0 - E.Border + myX, 0 - E.Border + myY + lengthOffset)
			bar.Holder:Point('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', 0 - E.Border + myX, 0 + E.Border + myY - lengthOffset)
			bar.Holder:Point('LEFT', slot, 'RIGHT', - barThickness + myX, 0 + myY)
		else
			--* Right Slots (Vertical Bar on LEFT Side)
			bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0 + E.Border - myX, 0 - E.Border + myY + lengthOffset)
			bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0 + E.Border - myX, 0 + E.Border + myY - lengthOffset)
			bar.Holder:Point('RIGHT', slot, 'LEFT', barThickness - myX, 0 + myY)
		end
	elseif barDB.anchorPoint == 'OUTSIDE' then
		--* Side Slots Only
		--* Vertical Bar on OUTSIDE
		if slot.IsLeftSide then
			--* Left Slots (Vertical Bar on LEFT Side)
			bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0 + E.Border + myX, 0 - E.Border + myY + lengthOffset)
			bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0 + E.Border + myX, 0 + E.Border + myY - lengthOffset)
			bar.Holder:Point('RIGHT', slot, 'LEFT', barThickness + myX, 0 + myY)
		else
			--* Right Slots (Vertical Bar on RIGHT Side)
			bar.Holder:Point('TOPRIGHT', slot, 'TOPRIGHT', 0 - E.Border - myX, 0 - E.Border + myY + lengthOffset)
			bar.Holder:Point('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', 0 - E.Border - myX, 0 + E.Border + myY - lengthOffset)
			bar.Holder:Point('LEFT', slot, 'RIGHT', - barThickness - myX, 0 + myY)
		end
	else
		--* Fallback if invalid anchorPoint
		bar.Holder:Point('TOPLEFT', slot, 'TOPLEFT', 0 + E.Border, 0 - E.Border + lengthOffset)
		bar.Holder:Point('BOTTOMLEFT', slot, 'BOTTOMLEFT', 0 + E.Border, 0 + E.Border - lengthOffset)
		bar.Holder:Point('RIGHT', slot, 'LEFT', barThickness, 0)
	end

	local isBarHorizontal = barDB.anchorPoint == 'TOP' or barDB.anchorPoint == 'BOTTOM'
	bar:SetOrientation(isBarHorizontal and 'HORIZONTAL' or 'VERTICAL')

	bar.Text:FontTemplate(LSM:Fetch('font', barDB.text.font), barDB.text.fontSize, barDB.text.fontOutline)
	if bar.Text.SetRotation then bar.Text:SetRotation(math.rad(barDB.text.rotation or 0)) end

	bar.Text:SetShown(barDB.text.enable)
	bar:SetShown(db.enable)
end
