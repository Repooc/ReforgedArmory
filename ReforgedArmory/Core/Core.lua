local _, Engine = ...
local E, L = Engine.Runtime, Engine.L
local module = Engine.module
local CreateFrame = Engine.CreateFrame
local LSM = E.Libs.LSM

local GetItemQualityColor = (C_Item and C_Item.GetItemQualityColor) or _G.GetItemQualityColor
local GetItemGem = (C_Item and C_Item.GetItemGem) or _G.GetItemGem
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local GetDetailedItemLevelInfo = (C_Item and C_Item.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo
local IsAddOnLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded

local function SetDurabilityColor(bar)
	if not bar then return end
	local text = bar.Text
	local db = bar.barDB

	local percent = bar.percent or 0
	percent = math.min(math.max(percent * 0.01, 0), 1)

	-- RGB gradient: green → yellow → red
	local r, g, b = E:ColorGradient(percent, 1, 0.1, 0.1, 1, 1, 0.1, 0.1, 1, 0.1)
	bar:SetStatusBarColor(r, g, b)

	if text then
		if db.text.useCustomColor then
			local color = db.text.color
			text:SetTextColor(color.r, color.g, color.b)
		else
			text:SetTextColor(r, g, b)
		end
	end
end

local function UpdateSlotDurabilityBar(bar, db, slotInfo)
	if not bar then return end

	local text = bar.Text
	local durability = slotInfo.durability
	local current, max, percent = durability.current, durability.max, durability.percent

	bar.current = current
	bar.max = max
	bar.percent = percent

	if current and max and max > 0 then
		local textFormat = bar.barDB.text.format
		if textFormat == 'CURRENT' then
			text:SetFormattedText('%d', current)
		elseif textFormat == 'CURRENT_MAX' or textFormat == 'FULL' then
			text:SetFormattedText('%d/%d', current, max)
		elseif textFormat == 'CURRENT_MAX_PERCENT' or textFormat == 'BOTH' then
			text:SetFormattedText('%d/%d (%d%%)', current, max, math.floor(percent + 0.5))
		else
			text:SetFormattedText('%d%%', math.floor(percent + 0.5))
		end

		bar:SetMinMaxValues(0, max)
		bar:SetValue(current)
		SetDurabilityColor(bar)
		local slot = bar:GetParent()
		bar:SetAlpha(db.mouseover and not bar:IsMouseOver() and not slot:IsMouseOver() and 0 or 1)
	else
		if text then
			text:SetText('')
		end

		bar:SetValue(0)
		bar:SetAlpha(0)
	end
	bar:SetShown(db.enable)
end

function module:UpdateAvgItemLevel(which)
	if not which then return end
	local frame = _G[which..'Frame']
	if not frame or not frame.ReforgedArmory or not frame.ReforgedArmory.AvgItemLevel then return end

	local isCharPage = which == 'Character'
	local db = E.db.reforgedArmory[string.lower(which)]
	local textOptions, frameOptions = db.avgItemLevel.text, db.avgItemLevel.frame

	frame.ReforgedArmory.AvgItemLevel:ClearAllPoints()
	if isCharPage then
		frame.ReforgedArmory.AvgItemLevel:SetPoint((frameOptions.attachTo == 'CharacterLevelText' or frameOptions.attachTo == 'PaperDollFrame') and 'TOP' or 'BOTTOM', (_G[frameOptions.attachTo] or frame), (frameOptions.attachTo == 'CharacterLevelText') and 'BOTTOM' or 'TOP', frameOptions.xOffset, frameOptions.yOffset)
	else
		frame.ReforgedArmory.AvgItemLevel:SetPoint('TOP', (_G[frameOptions.attachTo] or frame), (frameOptions.attachTo == 'InspectLevelText') and 'BOTTOM' or 'TOP', frameOptions.xOffset, frameOptions.yOffset)
	end
	frame.ReforgedArmory.AvgItemLevel:SetHeight(textOptions.fontSize + 6)
	frame.ReforgedArmory.AvgItemLevel:SetShown(db.enable and db.avgItemLevel.enable)

	frame.ReforgedArmory.AvgItemLevel.Background:SetShown(frameOptions.showBGTexture)
	frame.ReforgedArmory.AvgItemLevel.BottomLine:SetVertexColor(frameOptions.color.r, frameOptions.color.g, frameOptions.color.b, frameOptions.color.a)
	frame.ReforgedArmory.AvgItemLevel.BottomLine:SetShown(frameOptions.showLines)
	frame.ReforgedArmory.AvgItemLevel.TopLine:SetVertexColor(frameOptions.color.r, frameOptions.color.g, frameOptions.color.b, frameOptions.color.a)
	frame.ReforgedArmory.AvgItemLevel.TopLine:SetShown(frameOptions.showLines)

	frame.ReforgedArmory.AvgItemLevel.Text:FontTemplate(LSM:Fetch('font', textOptions.font), textOptions.fontSize, textOptions.fontOutline)
	frame.ReforgedArmory.AvgItemLevel.Text:ClearAllPoints()
	frame.ReforgedArmory.AvgItemLevel.Text:SetPoint('CENTER', frame.ReforgedArmory.AvgItemLevel, 'CENTER', textOptions.xOffset, textOptions.yOffset)
end

function module:UpdateItemLevelText(which, slot)
	if not which or not slot or not slot.ReforgedArmory or not slot.ReforgedArmory.ItemLevelText then return end

	local db = E.db.reforgedArmory[string.lower(which)]

	slot.ReforgedArmory.ItemLevelText:ClearAllPoints()
	slot.ReforgedArmory.ItemLevelText:SetPoint('BOTTOM', slot, db.itemLevel.xOffset, db.itemLevel.yOffset)
	slot.ReforgedArmory.ItemLevelText:FontTemplate(LSM:Fetch('font', db.itemLevel.font), db.itemLevel.fontSize, db.itemLevel.fontOutline)
	slot.ReforgedArmory.ItemLevelText:SetShown(db.itemLevel.enable)
end

function module:CreateGemTexture(slot, point, relativePoint, x, y, gemStep, spacing)
	local prevGem = gemStep - 1
	local texture = Engine.CreateTexture(slot)
	texture:SetPoint(point, (gemStep == 1 and slot) or slot['RA_GemSlot'..prevGem], relativePoint, (gemStep == 1 and x) or spacing, (gemStep == 1 and x) or y)
	texture:SetTexCoord(unpack(E.TexCoords))
	texture:Size(14)

	local backdrop = CreateFrame('Frame', nil, (gemStep == 1 and slot) or slot['RA_GemSlot'..prevGem..'Backdrop'])
	backdrop:SetTemplate(nil, nil, true)
	backdrop:SetBackdropColor(0,0,0,0)
	backdrop:SetOutside(texture)
	module:AttachItemDetailTooltip(backdrop)
	backdrop:Hide()

	return texture, backdrop
end

function module:GetEnchantPoints(id, db)
	if not id or not db then return end
	local x, y = db.enchant.xOffset, db.enchant.yOffset
	local spacing = db.enchant.spacing or 0

	local MainHandSlot = db.enchant.MainHandSlot
	local SecondaryHandSlot = db.enchant.SecondaryHandSlot
	local RangedSlot = db.enchant.RangedSlot

	if id <= 5 or (id == 9 or id == 15) then						--* Left Side
		return Engine.Values.SIDE_SLOTS_DIRECTION_TO_POINT['LEFT'][db.enchant.growthDirection], Engine.Values.SIDE_SLOTS_ANCHORPOINTS[db.enchant.anchorPoint], x, y, spacing
	elseif (id >= 6 and id <= 8) or (id >= 10 and id <= 14) then	--* Right Side
		return Engine.Values.SIDE_SLOTS_DIRECTION_TO_POINT['RIGHT'][db.enchant.growthDirection], Engine.Values.MIRROR_ANCHORPOINT[Engine.Values.SIDE_SLOTS_ANCHORPOINTS[db.enchant.anchorPoint]], -x, y, -spacing
	elseif id == 16 then											--* MainHandSlot
		return Engine.Values.DIRECTION_TO_POINT[MainHandSlot.growthDirection], MainHandSlot.anchorPoint, MainHandSlot.xOffset, MainHandSlot.yOffset, -spacing
	elseif id == 17 then											--* SecondaryHandSlot
		return Engine.Values.DIRECTION_TO_POINT[SecondaryHandSlot.growthDirection], SecondaryHandSlot.anchorPoint, SecondaryHandSlot.xOffset, SecondaryHandSlot.yOffset, -spacing
	else															--* RangedSlot
		return Engine.Values.DIRECTION_TO_POINT[RangedSlot.growthDirection], RangedSlot.anchorPoint, RangedSlot.xOffset, RangedSlot.yOffset, spacing
	end
end

function module:GetGemPoints(id, db)
	if not id or not db then return end
	local x, y, spacing = db.gems.xOffset, db.gems.yOffset, db.gems.spacing
	local mhX, mhY = db.gems.MainHandSlot.xOffset, db.gems.MainHandSlot.yOffset
	local ohX, ohY = db.gems.SecondaryHandSlot.xOffset, db.gems.SecondaryHandSlot.yOffset
	local rX, rY = db.gems.RangedSlot.xOffset, db.gems.RangedSlot.yOffset

	if id <= 5 or (id == 9 or id == 15) then						--* Left Side
		return 'BOTTOMLEFT', 'BOTTOMRIGHT', x, y, spacing
	elseif (id >= 6 and id <= 8) or (id >= 10 and id <= 14) then	--* Right Side
		return 'BOTTOMRIGHT', 'BOTTOMLEFT', -x, y, -spacing
	elseif id == 16 then											--* MainHandSlot
		return 'BOTTOMRIGHT', 'BOTTOMLEFT', mhX, mhY, -spacing
	elseif id == 17 then											--* SecondaryHandSlot
		return 'BOTTOMRIGHT', 'TOPRIGHT', ohX, ohY, -spacing
	else															--* RangedSlot
		return 'BOTTOMLEFT', 'BOTTOMRIGHT', rX, rY, spacing
	end
end

function module:GetWarningPoints(id, db)
	if not id or not db then return end
	if id <= 5 or (id == 9 or id == 15) then						--* Left Side
		return 'TOPRIGHT', 'TOPLEFT', 'BOTTOMRIGHT', 'BOTTOMLEFT', 8, 0, E.Border, 0, -E.Border, 0
	elseif (id >= 6 and id <= 8) or (id >= 10 and id <= 14) then	--* Right Side
		return 'TOPLEFT', 'TOPRIGHT', 'BOTTOMLEFT', 'BOTTOMRIGHT', 8, 0, E.Border, 0, -E.Border, 0
	elseif id == 16 then											--* MainHandSlot
		return 'TOPLEFT', 'BOTTOMLEFT', 'TOPRIGHT', 'BOTTOMRIGHT', 8, 0, 0, 0, 0, 0
	elseif id == 17 then											--* SecondaryHandSlot
		return 'TOPLEFT', 'BOTTOMLEFT', 'TOPRIGHT', 'BOTTOMRIGHT', 8, 0, 0, 0, 0, 0
	else															--* RangedSlot
		return 'TOPLEFT', 'BOTTOMLEFT', 'TOPRIGHT', 'BOTTOMRIGHT', 8, 0, 0, 0, 0, 0
	end
end

function module:CancelPageWork(frame)
	local data = frame and frame.ReforgedArmory
	if not data then return end
	for _, key in ipairs({ 'refreshTimer', 'inspectTimer', 'summaryAnchorTimer' }) do
		if data[key] then self:CancelTimer(data[key]); data[key] = nil end
	end
	if data.scan then
		for _, timer in pairs(data.scan.timers) do self:CancelTimer(timer) end
		data.scan = nil
	end
end

function module:QueuePageRefresh(frame, which, guid)
	if not frame or not frame:IsShown() or not frame.ReforgedArmory then return end
	if not E.db.reforgedArmory[string.lower(which)].enable then return end
	if self:RenderLayoutPreview(frame, which) then return end
	local unit = which == 'Character' and 'player' or frame.unit
	if not unit or (guid and guid ~= UnitGUID(unit)) then return end
	local data = frame.ReforgedArmory
	if data.refreshTimer then data.refreshGUID = guid; return end
	self:CancelPageWork(frame)
	data.refreshGUID = guid
	data.refreshTimer = E:Delay(0.05, function()
		data.refreshTimer = nil
		local expectedGUID = data.refreshGUID
		data.refreshGUID = nil
		module:UpdatePageInfo(frame, which, expectedGUID)
		if which == 'Inspect' and data.scan then
			local expected = data.scan.guid
			data.inspectTimer = E:Delay(0.75, function()
				data.inspectTimer = nil
				module:UpdatePageInfo(frame, which, expected)
			end)
		end
	end)
end

function module:UpdateInspectInfo(_, guid)
	local frame = _G.InspectFrame
	if frame and frame.unit and UnitGUID(frame.unit) == guid then self.InspectTransmogGUID = guid end
	self:QueuePageRefresh(_G.InspectFrame, 'Inspect', guid)
end

function module:UpdateDurabilityInfo()
	local frame = _G.CharacterFrame
	if not frame or not frame:IsShown() or not E.db.reforgedArmory.character.enable then return end
	if self:RenderLayoutPreview(frame, 'Character') then return end
	for slotName, info in pairs(Engine.GearList) do
		local slot = _G['Character'..slotName]
		if slot and slot.RA_DurabilityBar then
			local current, maximum = GetInventoryItemDurability(info.slotID)
			local durability = { current = current or 0, max = maximum or 0, percent = 0 }
			if current and maximum and maximum > 0 then durability.percent = current / maximum * 100 end
			UpdateSlotDurabilityBar(slot.RA_DurabilityBar, E.db.reforgedArmory.character.durability, { durability = durability })
		end
	end
	self:UpdateEquipmentSummary(frame, 'Character')
end

function module:UpdateCharacterInfo(event)
	if not _G.CharacterFrame or (not E.db.reforgedArmory.character.enable)
	or not _G.CharacterFrame:IsShown() then return end
	if event == 'UPDATE_INVENTORY_DURABILITY' then
		self:UpdateDurabilityInfo()
	elseif event then
		self:QueuePageRefresh(_G.CharacterFrame, 'Character')
	else
		self:UpdatePageInfo(_G.CharacterFrame, 'Character')
	end
end

function module:UpdateCharacterItemLevel()
	if not _G.CharacterFrame or not _G.CharacterFrame:IsShown() then return end
	if not E.db.reforgedArmory.character.enable then return end
	if self:RenderLayoutPreview(_G.CharacterFrame, 'Character') then return end
	module:UpdateAverageString(_G.CharacterFrame, 'Character')
end

function module:ClearPageInfo(frame, which)
	if not frame or not which or not frame.ReforgedArmory then return end
	self:CancelPageWork(frame)
	self:ClearLayoutPreview(frame, which)
	self:HideEquipmentSummary(frame)
	if which == 'Inspect' then self.InspectTransmogGUID = nil end

	if frame.ReforgedArmory.AvgItemLevel then
		frame.ReforgedArmory.AvgItemLevel:Hide()
		frame.ReforgedArmory.AvgItemLevel.Text:SetText('')
	end

	for slotName, info in pairs(Engine.GearList) do
		local slot = _G[which..slotName]

		if slot and slot.ReforgedArmory and not info.ignored then
			if slot.ReforgedArmory.EnchantHover then slot.ReforgedArmory.EnchantHover:Hide() end
			slot.ReforgedArmory.EnchantText:SetText('')
			slot.ReforgedArmory.ItemLevelText:SetText('')
			slot.ReforgedArmory.WarningIndicator:Hide()
			slot.ReforgedArmory.WarningIndicator.showWarning = false
			slot.ReforgedArmory.WarningIndicator.reason = nil
			if slot.RA_DurabilityBar then slot.RA_DurabilityBar:Hide() end
			if slot.ReforgedArmory.Transmog then slot.ReforgedArmory.Transmog:Hide() end

			for y = 1, 5 do
				slot['RA_GemSlot'..y]:SetTexture()
				slot['RA_GemSlot'..y..'Backdrop']:Hide()
			end
		end
		if slot and slot.ReforgedArmory and slot.ReforgedArmory.SlotBackground then
			slot.ReforgedArmory.SlotBackground:Hide()
		end
	end
end

function module:UpdatePageStrings(i, iLevelDB, inspectItem, slotInfo, which)
	iLevelDB[i] = slotInfo.itemLevel
	local frame = _G[which..'Frame']
	local unit = (which == 'Character' and 'player') or frame.unit or 'target'
	local isCharPage = which == 'Character'

	local itemLink = slotInfo.preview and 'layout-preview' or GetInventoryItemLink(unit, i)
	if isCharPage and not slotInfo.preview then module:CachePlayerSlot(i, itemLink, slotInfo) end
	local db = E.db.reforgedArmory[string.lower(which)]
	local warningMsg = ''
	local slotName = inspectItem:GetName():gsub('Character', ''):gsub('Inspect', '')
	local info = Engine.GearList[slotName]
	local warnings = slotInfo.previewWarnings or module:EvaluateWarnings(which, i, slotInfo, unit, itemLink)
	if frame.ReforgedArmory.scan then
		frame.ReforgedArmory.scan.entries[i] = itemLink and { data = slotInfo, link = itemLink } or nil
	end
	local direction = info.direction
	local isSkinned = E.private.skins.blizzard.enable and E.private.skins.blizzard.inspect and inspectItem.backdrop
	module:UpdateTransmogIndicator(which, inspectItem, i, unit, slotInfo.preview)

	if not info.ignored then
		do
			local point, relativePoint, x, y = module:GetEnchantPoints(i, db)
			inspectItem.ReforgedArmory.EnchantText:ClearAllPoints()
			inspectItem.ReforgedArmory.EnchantText:SetPoint(point, inspectItem, relativePoint, x, y)
			inspectItem.ReforgedArmory.EnchantText:FontTemplate(LSM:Fetch('font', db.enchant.font), db.enchant.fontSize, db.enchant.fontOutline)

			inspectItem.ReforgedArmory.WarningIndicator.reason = ''
			inspectItem.ReforgedArmory.WarningIndicator.showWarning = false
			if itemLink then
				warningMsg = table.concat(module:GetWarningReasons(warnings), '\n')
				inspectItem.ReforgedArmory.WarningIndicator.reason = warningMsg
				inspectItem.ReforgedArmory.WarningIndicator.showWarning = warnings.missingEnchant or warnings.emptySockets > 0
			end
			local showWarning = db.warningIndicator.enable and inspectItem.ReforgedArmory.WarningIndicator.showWarning

			--* Slot Background Warning Color
			module:UpdateSlotBackground(which, inspectItem)

			module:ConfigureWarningIndicator(which, inspectItem, i)
			inspectItem.ReforgedArmory.WarningIndicator:SetShown(showWarning)

			--* Enchant Text
			module:UpdateEnchantText(which, inspectItem, slotInfo, unit, i)
			local enchantTextColor = (db.enchant.qualityColor and slotInfo.itemQualityColors) or db.enchant.color
			if enchantTextColor and next(enchantTextColor) then
				inspectItem.ReforgedArmory.EnchantText:SetTextColor(enchantTextColor.r, enchantTextColor.g, enchantTextColor.b)
			end
		end
	end

	module:UpdateItemLevelText(which, inspectItem)
	local iLvlTextColor = (db.itemLevel.qualityColor and slotInfo.itemQualityColors) or db.itemLevel.color
	if iLvlTextColor and next(iLvlTextColor) then
		inspectItem.ReforgedArmory.ItemLevelText:SetTextColor(iLvlTextColor.r, iLvlTextColor.g, iLvlTextColor.b)
	end
	inspectItem.ReforgedArmory.ItemLevelText:SetText(slotInfo.itemLevel)

	local quality = GetInventoryItemQuality(unit, i)
	local r, g, b

	if slotInfo.preview then
		-- Preview changes only addon regions, never native item icons or borders.
		if isCharPage then UpdateSlotDurabilityBar(inspectItem.RA_DurabilityBar, db.durability, slotInfo) end
	elseif which == 'Inspect' and isSkinned then
		if quality and quality > 1 then
			r, g, b = GetItemQualityColor(quality)
			inspectItem.backdrop:SetBackdropBorderColor(r, g, b, 1)
		else
			inspectItem.backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
		end
	else
		if inspectItem.IconBorder then
		if quality and quality > 1 then
			r, g, b = GetItemQualityColor(quality)
			inspectItem.IconBorder:SetVertexColor(r, g, b)
			inspectItem.IconBorder:Show()
		else
			inspectItem.IconBorder:SetVertexColor(1, 1, 1)
			inspectItem.IconBorder:SetShown(itemLink and true or false)
		end

		end
		--* Durability
		UpdateSlotDurabilityBar(inspectItem.RA_DurabilityBar, db.durability, slotInfo)
	end

	do
		local point, relativePoint, x, y, spacing = module:GetGemPoints(i, db)
		local gemStep = 1
		for index = 1, 5 do
			local texture = inspectItem['RA_GemSlot'..index]
			texture:Size(db.gems.size)
			texture:ClearAllPoints()
			texture:SetPoint(point, (index == 1 and inspectItem) or inspectItem['RA_GemSlot'..(index-1)], relativePoint, index == 1 and x or spacing, index == 1 and y or 0)

			local backdrop = inspectItem['RA_GemSlot'..index..'Backdrop']
			local gem = slotInfo.gems and slotInfo.gems[gemStep]
			if gem then
				texture:SetTexture(gem)
				local detail = slotInfo.gemDetails and slotInfo.gemDetails[gemStep] or {}
				backdrop.itemDetail = {
					link = detail.link, label = slotInfo.preview and L["Layout Preview - Sample Data"] or detail.label,
					unit = unit, guid = UnitGUID(unit), slot = i, itemLink = itemLink, preview = slotInfo.preview,
				}
				backdrop:SetBackdropBorderColor(unpack(E.media.bordercolor))
				backdrop:Show()

				texture:SetShown(db.gems.enable)
				backdrop:SetShown(db.gems.enable)

				gemStep = gemStep + 1
			else
				texture:SetTexture()
				backdrop:Hide()
			end
		end
	end
end

function module:UpdateAverageString(frame, which, iLevelDB)
	if self:IsLayoutPreview(which) then return end
	module:UpdateEquipmentSummary(frame, which)
	if not frame or not frame.ReforgedArmory or not frame.ReforgedArmory.AvgItemLevel then return end
	iLevelDB = iLevelDB or (frame.ReforgedArmory.scan and frame.ReforgedArmory.scan.levels) or {}

	local db = E.db.reforgedArmory[string.lower(which)]
	local textOptions, frameOptions = db.avgItemLevel.text, db.avgItemLevel.frame
	local isCharPage, avgItemLevel, avgTotal = which == 'Character'

	if isCharPage then
		avgTotal, avgItemLevel = E:GetPlayerItemLevel() -- rounded average, rounded equipped
		if not avgItemLevel then avgItemLevel = E:CalculateAverageItemLevel(iLevelDB, 'player') end
	else
		avgItemLevel = E:CalculateAverageItemLevel(iLevelDB, frame.unit or 'target')
	end

	if avgItemLevel then
		frame.ReforgedArmory.AvgItemLevel.Text:SetText(avgItemLevel)
		frame.ReforgedArmory.AvgItemLevel.Text:SetTextColor(textOptions.color.r, textOptions.color.g, textOptions.color.b)
	else
		frame.ReforgedArmory.AvgItemLevel.Text:SetText('')
	end

	frame.ReforgedArmory.AvgItemLevel:SetHeight(textOptions.fontSize + 6)
	frame.ReforgedArmory.AvgItemLevel:SetShown(db.enable and db.avgItemLevel.enable)
end

-- Every refresh owns its result table. Delayed work must still match both the
-- refresh token and inspected GUID before writing into a visible frame.
function module:TryGearAgain(frame, which, i, attempt, scan, inspectItem)
	scan.timers[i] = E:Delay(0.15 * attempt, function()
		scan.timers[i] = nil
		if not frame.ReforgedArmory or frame.ReforgedArmory.scan ~= scan then return end
		local unit = which == 'Character' and 'player' or frame.unit
		if not unit or UnitGUID(unit) ~= scan.guid then return end
		if not frame:IsShown() or not E.db.reforgedArmory[string.lower(which)].enable then return end
		if GetInventoryItemLink(unit, i) ~= scan.links[i] then
			module:QueuePageRefresh(frame, which)
			return
		end
		local slotInfo = module:GetGearSlotInfo(unit, i)
		if slotInfo == 'tooSoon' then
			if attempt < 5 then module:TryGearAgain(frame, which, i, attempt + 1, scan, inspectItem) end
			return
		end
		module:UpdatePageStrings(i, scan.levels, inspectItem, slotInfo, which)
		module:UpdateAverageString(frame, which, scan.levels)
	end)
end

function module:UpdatePageInfo(frame, which, guid)
	if not which or not frame or not frame.ReforgedArmory or not frame:IsShown() then return end
	if not E.db.reforgedArmory[string.lower(which)].enable then return end
	-- Clearing a page hides its backgrounds, so restore them for both real and preview data.
	for slotName in pairs(Engine.GearList) do
		local slot = _G[which..slotName]
		if slot and slot.ReforgedArmory then
			self:ConfigureSlotBackground(which, slot)
		end
	end
	if self:RenderLayoutPreview(frame, which) then return end
	local unit = which == 'Character' and 'player' or frame.unit
	if not unit then return end
	local currentGUID = UnitGUID(unit)
	if which == 'Inspect' and guid and guid ~= 'target' and guid ~= currentGUID then return end
	self:CancelPageWork(frame)
	local scan = { levels = {}, links = {}, entries = {}, timers = {}, guid = currentGUID }
	frame.ReforgedArmory.scan = scan
	for slotName, info in pairs(Engine.GearList) do
		local slot = _G[which..slotName]
		if slot and slot.ReforgedArmory and not info.ignored then
			scan.links[info.slotID] = GetInventoryItemLink(unit, info.slotID)
			if scan.links[info.slotID] or GetInventoryItemTexture(unit, info.slotID) then
				scan.entries[info.slotID] = { pending = true }
			end
			if slot.ReforgedArmory.EnchantHover then slot.ReforgedArmory.EnchantHover:Hide() end
			slot.ReforgedArmory.EnchantText:SetText('')
			slot.ReforgedArmory.ItemLevelText:SetText('')
			slot.ReforgedArmory.WarningIndicator.showWarning = false
			slot.ReforgedArmory.WarningIndicator:Hide()
			module:UpdateSlotBackground(which, slot)
			for index = 1, 5 do
				slot['RA_GemSlot'..index]:SetTexture(nil)
				slot['RA_GemSlot'..index..'Backdrop']:Hide()
			end
			if slot.RA_DurabilityBar then slot.RA_DurabilityBar:Hide() end
			if slot.ReforgedArmory.Transmog then slot.ReforgedArmory.Transmog:Hide() end
			local slotInfo = module:GetGearSlotInfo(unit, info.slotID)
			if slotInfo == 'tooSoon' then
				module:TryGearAgain(frame, which, info.slotID, 1, scan, slot)
			else
				module:UpdatePageStrings(info.slotID, scan.levels, slot, slotInfo, which)
			end
		end
	end
	module:UpdateAverageString(frame, which, scan.levels)
end

local function CreateAvgItemLevel(frame, which)
	if not frame or not which then return end
	if frame.ReforgedArmory.AvgItemLevel then return end

	local db = E.db.reforgedArmory[string.lower(which)]
	local textOptions, frameOptions = db.avgItemLevel.text, db.avgItemLevel.frame
	local isCharPage = which == 'Character'

	local textFrame = CreateFrame('Frame', 'ReforgedArmory.'..which..'_AvgItemLevel', (isCharPage and PaperDollFrame) or InspectPaperDollFrame)
	textFrame:Size(170, 30)
	textFrame:ClearAllPoints()
	if isCharPage then
		textFrame:SetPoint((frameOptions.attachTo == 'CharacterLevelText' or frameOptions.attachTo == 'PaperDollFrame') and 'TOP' or 'BOTTOM', (_G[frameOptions.attachTo] or frame), (frameOptions.attachTo == 'CharacterLevelText') and 'BOTTOM' or 'TOP', frameOptions.xOffset, frameOptions.yOffset)
	else
		textFrame:SetPoint('TOP', (_G[frameOptions.attachTo] or frame), (frameOptions.attachTo == 'InspectLevelText') and 'BOTTOM' or 'TOP', frameOptions.xOffset, frameOptions.yOffset)
	end

	if not textFrame.Background then
		textFrame.Background = Engine.CreateTexture(textFrame, nil, 'BACKGROUND')
	end
	textFrame.Background:SetTexture([[Interface\LevelUp\LevelUpTex]])
	textFrame.Background:ClearAllPoints()
	textFrame.Background:SetPoint('CENTER')
	textFrame.Background:SetPoint('TOPLEFT', textFrame)
	textFrame.Background:SetPoint('BOTTOMRIGHT', textFrame)
	textFrame.Background:SetTexCoord(0.00195313, 0.63867188, 0.03710938, 0.23828125)
	textFrame.Background:SetVertexColor(1, 1, 1, 0.7)

	if not textFrame.TopLine then
		textFrame.TopLine = Engine.CreateTexture(textFrame, nil, 'BACKGROUND')
	end
	textFrame.TopLine:SetDrawLayer('BACKGROUND', 2)
	textFrame.TopLine:SetTexture([[Interface\LevelUp\LevelUpTex]])
	textFrame.TopLine:ClearAllPoints()
	textFrame.TopLine:SetPoint('TOP', textFrame.Background, 0, 4)
	textFrame.TopLine:SetTexCoord(0.00195313, 0.81835938, 0.01953125, 0.03320313)
	textFrame.TopLine:SetVertexColor(frameOptions.color.r, frameOptions.color.g, frameOptions.color.b, frameOptions.color.a)
	textFrame.TopLine:Size(textFrame:GetWidth(), 7)

	if not textFrame.BottomLine then
		textFrame.BottomLine = Engine.CreateTexture(textFrame, nil, 'BACKGROUND')
	end
	textFrame.BottomLine:SetDrawLayer('BACKGROUND', 2)
	textFrame.BottomLine:SetTexture([[Interface\LevelUp\LevelUpTex]])
	textFrame.BottomLine:ClearAllPoints()
	textFrame.BottomLine:SetPoint('BOTTOM', textFrame.Background, 0, 0)
	textFrame.BottomLine:SetTexCoord(0.00195313, 0.81835938, 0.01953125, 0.03320313)
	textFrame.BottomLine:SetVertexColor(frameOptions.color.r, frameOptions.color.g, frameOptions.color.b, frameOptions.color.a)
	textFrame.BottomLine:Size(textFrame:GetWidth(), 7)

	local text = Engine.CreateFontString(textFrame, nil, 'OVERLAY')
	text:FontTemplate(LSM:Fetch('font', textOptions.font), textOptions.fontSize, textOptions.fontOutline)
	text:SetText('')
	text:SetPoint('CENTER', textOptions.xOffset, textOptions.yOffset)
	text:SetTextColor(textOptions.color.r, textOptions.color.g, textOptions.color.b)

	frame.ReforgedArmory.AvgItemLevel = textFrame
	frame.ReforgedArmory.AvgItemLevel.Text = text

	textFrame:Hide()
end

function module:RestoreLevelText(which)
	local text = _G[which..'LevelText']
	local points = text and text.ReforgedArmoryPoints
	if not points then return end
	text:ClearAllPoints()
	for _, point in ipairs(points) do text:SetPoint(unpack(point)) end
	text.ReforgedArmoryPoints = nil
end

function module:UpdateLevelText(which)
	local db = E.db.reforgedArmory[string.lower(which)]
	if not db.enable or not db.levelText.enable then self:RestoreLevelText(which); return end
	local text = _G[which..'LevelText']
	local anchor = which == 'Character' and _G.CharacterFrameTitleText or _G.InspectNameText
	if not text or not anchor then return end
	if not text.ReforgedArmoryPoints then
		text.ReforgedArmoryPoints = {}
		for index=1,text:GetNumPoints() do text.ReforgedArmoryPoints[index] = { text:GetPoint(index) } end
	end
	text:ClearAllPoints()
	text:SetPoint('TOP', anchor, 'BOTTOM', db.levelText.xOffset, db.levelText.yOffset)
end

function module.PaperDollFrame_SetLevel()
	module:UpdateLevelText('Character')
end

function module.InspectPaperDollFrame_SetLevel()
	module:UpdateLevelText('Inspect')
end

function module:CreateSlotStrings(frame, which)
	if not frame or not which then return end

	local db = E.db.reforgedArmory[string.lower(which)]
	local itemLevel, enchant = db.itemLevel, db.enchant
	frame.ReforgedArmory = frame.ReforgedArmory or {}
	if not self:IsHooked(frame, 'OnHide') then
		self:SecureHookScript(frame, 'OnHide', function() module:ClearPageInfo(frame, which) end)
	end
	if frame.ReforgedArmory.created then return end

	CreateAvgItemLevel(frame, which)

	for slotName, info in pairs(Engine.GearList) do
		local slot = _G[which..slotName]
		if slot then
		slot.ReforgedArmory = slot.ReforgedArmory or {}

		if not info.ignored then
			--* Item Level
			if not slot.ReforgedArmory.ItemLevelText then
				slot.ReforgedArmory.ItemLevelText = Engine.CreateFontString(slot, nil, 'OVERLAY')
			end
			module:UpdateItemLevelText(which, slot)

			--* Warning Indicator
			module:CreateWarningIndicator(which, slot, info)
			--* Enchant Text
			if not slot.ReforgedArmory.EnchantText then
				slot.ReforgedArmory.EnchantText = Engine.CreateFontString(slot, nil, 'OVERLAY')
			end
			slot.ReforgedArmory.EnchantText:FontTemplate(LSM:Fetch('font', enchant.font), enchant.fontSize, enchant.fontOutline)

			do
				local point, relativePoint, x, y = module:GetEnchantPoints(info.slotID, db)
				slot.ReforgedArmory.EnchantText:ClearAllPoints()
				slot.ReforgedArmory.EnchantText:SetPoint(point, slot, relativePoint, x, y)
			end

			do
				local point, relativePoint, x, y, spacing = module:GetGemPoints(info.slotID, db)
				for u = 1, 5 do
					if not slot['RA_GemSlot'..u] then
						slot['RA_GemSlot'..u], slot['RA_GemSlot'..u..'Backdrop'] = module:CreateGemTexture(slot, point, relativePoint, x, y, u, spacing)
					end
				end
			end

			if which == 'Character' then
				--* Durability Bar
				module:CreateDurabilityBar(which, slot)
				module:ConfigDurabilityBar(which, slot)
			end
		end

		--* Slot Background
		if info.direction then
			module:CreateSlotBackground(which, slot)
			module:ConfigureSlotBackground(which, slot)
		end
	end
end

frame.ReforgedArmory.created = true
end

function module:InspectFrame_OnShow()
	local frame = _G.InspectFrame
	if not frame then return end
	-- Classic and retail use different model controls and slot arrangements.
	-- Layout ownership stays with Blizzard or the active ElvUI skin.
	module:SetupInspectPageInfo()
	module:UpdateInspectPageFonts('Inspect', true)
end

function module:SetupInspectPageInfo()
	local frame = _G.InspectFrame
	if frame then
		module:CreateSlotStrings(frame, 'Inspect')
	end
end

function module:UpdateInspectPageFonts(which, force)
	if not which then return end
	local frame = _G[which..'Frame']
	if not frame or not frame.ReforgedArmory then return end
	if not frame:IsShown() then return end

	local unit = (which == 'Character' and 'player') or frame.unit
	local isCharPage = which == 'Character'
	local db = E.db.reforgedArmory[string.lower(which)]
	if not db.enable then self:ClearPageInfo(frame, which); return end
	local itemLevel, enchant, durability = db.itemLevel, db.enchant, db.durability

	module:UpdateAvgItemLevel(which)
	if isCharPage then module:UpdateModelControls() end

	local slot, quality, iLvlTextColor, enchantTextColor
	local qualityColor = {}
	for slotName, info in pairs(Engine.GearList) do
		slot = _G[which..slotName]
		if slot and slot.ReforgedArmory then
			if not info.ignored then
				wipe(qualityColor)
				quality = GetInventoryItemQuality(unit, info.slotID)
				if quality then
					qualityColor.r, qualityColor.g, qualityColor.b = GetItemQualityColor(quality)
				end

				module:UpdateItemLevelText(which, slot)
				iLvlTextColor = (itemLevel.qualityColor and qualityColor) or itemLevel.color
				if iLvlTextColor and next(iLvlTextColor) then
					slot.ReforgedArmory.ItemLevelText:SetTextColor(iLvlTextColor.r, iLvlTextColor.g, iLvlTextColor.b)
				end

				do
					local point, relativePoint, x, y = module:GetEnchantPoints(info.slotID, db)
					slot.ReforgedArmory.EnchantText:ClearAllPoints()
					slot.ReforgedArmory.EnchantText:SetPoint(point, slot, relativePoint, x, y)
				end

				slot.ReforgedArmory.EnchantText:FontTemplate(LSM:Fetch('font', enchant.font), enchant.fontSize, enchant.fontOutline)
				enchantTextColor = (enchant.qualityColor and qualityColor) or enchant.color
				if enchantTextColor and next(enchantTextColor) then
					slot.ReforgedArmory.EnchantText:SetTextColor(enchantTextColor.r, enchantTextColor.g, enchantTextColor.b)
				end
				slot.ReforgedArmory.EnchantText:SetShown(enchant.enable)

				if force then
					--* Durability Bar
					module:ConfigDurabilityBar(which, slot)
				end
			end

			if force then
				--* Slot Background
				module:ConfigureSlotBackground(which, slot)
				module:UpdateSlotBackground(which, slot)
			end
		end
	end

	if force then
		module:UpdatePageInfo(frame, which)
	end
end

-- Read tooltip lines through structured data when available, otherwise the
-- named GameTooltip font strings used by older clients.
local socketNames = {}
for _, name in pairs({ EMPTY_SOCKET_META, EMPTY_SOCKET_BLUE, EMPTY_SOCKET_RED,
	EMPTY_SOCKET_YELLOW, EMPTY_SOCKET_NO_COLOR, EMPTY_SOCKET_PRISMATIC,
	EMPTY_SOCKET_COGWHEEL, EMPTY_SOCKET_HYDRAULIC, EMPTY_SOCKET_TINKER,
	EMPTY_SOCKET_DOMINATION, EMPTY_SOCKET_PUNCHCARD_RED, EMPTY_SOCKET_PUNCHCARD_YELLOW,
	EMPTY_SOCKET_PUNCHCARD_BLUE, EMPTY_SOCKET_CYPHER }) do
	if name then socketNames[name] = true end
end

local function TooltipLines(tt)
	if tt.GetTooltipData then
		local data = tt:GetTooltipData()
		if data and data.lines then return data.lines end
	end
	local lines = {}
	for i = 1, tt:NumLines() do
		local line = _G[tt:GetName()..'TextLeft'..i]
		lines[i] = { leftText = line and line:GetText() }
	end
	return lines
end

function module:AcquireGemInfo(itemLink, lines)
	local gems, emptySockets, filledSockets = {}, {}, {}
	local details, positions = {}, {}
	local tooltipName = E.ScanTooltip:GetName()
	for index = 1, 5 do
		local texture = _G[tooltipName..'Texture'..index]
		if texture and texture:IsShown() and texture:GetTexture() then
			gems[#gems + 1] = texture:GetTexture()
			positions[index] = #gems
			details[#gems] = {}
		end
	end
	local hasTooltipSockets = #gems > 0
	for _, line in ipairs(lines or TooltipLines(E.ScanTooltip)) do
		if line.leftText and socketNames[line.leftText] then
			emptySockets[#emptySockets + 1] = line.leftText
		end
	end
	for i = 1, 5 do
		local gemName, gemLink
		if GetItemGem then gemName, gemLink = GetItemGem(itemLink, i) end
		if gemLink then
			filledSockets[#filledSockets + 1] = gemLink
			local texture = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(gemLink))
				or (_G.GetItemIcon and _G.GetItemIcon(gemLink))
				or select(10, GetItemInfo(gemLink))
			if hasTooltipSockets and positions[i] then
				local position = positions[i]
				-- Prefer the socket index, and never guess a different link from a similar icon.
				if not texture or texture == gems[position] then details[position].link = gemLink end
				details[position].occupied = true
			elseif texture and not hasTooltipSockets then
				gems[#gems + 1] = texture
				details[#gems] = { link = gemLink, occupied = true }
			end
		end
	end
	local rawGems = { itemLink:match('item:%d*:[^:]*:([^:]*):([^:]*):([^:]*):([^:]*):') }
	local emptyIndex = 1
	for socket = 1, 5 do
		local position = positions[socket]
		local detail = position and details[position]
		if detail and not detail.link then
			if tonumber(rawGems[socket]) and tonumber(rawGems[socket]) > 0 then
				detail.label = L["Loading Gem"]
			elseif not detail.occupied and emptySockets[emptyIndex] then
				detail.label = emptySockets[emptyIndex]
				emptyIndex = emptyIndex + 1
			else
				detail.label = L["Socket Details Unavailable"]
			end
		end
	end
	return gems, emptySockets, filledSockets, #emptySockets + #filledSockets, details
end

local function FormatPattern(value)
	if not value then return nil end
	local pattern = value:gsub('([%(%)%.%+%-%*%?%[%]%^%$%%])', '%%%1')
	pattern = pattern:gsub('%%%%d', '(%%d+)')
	return pattern:gsub('%%%%s', '(.+)')
end
local MATCH_ITEM_LEVEL = FormatPattern(ITEM_LEVEL)
local MATCH_ITEM_LEVEL_ALT = FormatPattern(ITEM_LEVEL_ALT)
local MATCH_ITEM_UPGRADE = FormatPattern(ITEM_UPGRADE_TOOLTIP_FORMAT)
local MATCH_ENCHANT = FormatPattern(ENCHANTED_TOOLTIP_LINE)
local PERMANENT_ENCHANT = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent

local function TooltipEnchant(line)
	local text = line.leftText
	if not text or text == '' then return end
	if PERMANENT_ENCHANT and line.type and line.type ~= PERMANENT_ENCHANT then return end
	local name = MATCH_ENCHANT and text:match('^'..MATCH_ENCHANT..'$')
	if name then return name end
	if PERMANENT_ENCHANT and line.type == PERMANENT_ENCHANT then return text end
end

function module:GetGearSlotInfo(unit, slot)
	local tt = E.ScanTooltip
	local slotInfo = { durability = { current = 0, max = 0, percent = 0 },
		itemQualityColors = {}, gems = {}, emptySockets = {}, filledSockets = {},
		enchantText = '', hasEnchant = false, missingBeltBuckle = false }
	local itemLink = GetInventoryItemLink(unit, slot)
	if not itemLink then
		if GetInventoryItemTexture(unit, slot) then return 'tooSoon' end
		return slotInfo
	end
	local itemName = GetItemInfo(itemLink)
	if not itemName then
		if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(tonumber(itemLink:match('item:(%d+)'))) end
		return 'tooSoon'
	end
	local quality = GetInventoryItemQuality(unit, slot)
	if quality then
		slotInfo.itemQualityColors.r, slotInfo.itemQualityColors.g, slotInfo.itemQualityColors.b = GetItemQualityColor(quality)
	end
	tt:SetOwner(WorldFrame, 'ANCHOR_NONE')
	tt:ClearLines()
	tt:SetInventoryItem(unit, slot)
	local lines = TooltipLines(tt)
	if lines[1] and lines[1].leftText == RETRIEVING_ITEM_INFO then return 'tooSoon' end
	slotInfo.gems, slotInfo.emptySockets, slotInfo.filledSockets, slotInfo.baseSocketCount, slotInfo.gemDetails = module:AcquireGemInfo(itemLink, lines)
	if GetDetailedItemLevelInfo then slotInfo.itemLevel = GetDetailedItemLevelInfo(itemLink) end
	local tooltipEnchant
	for _, line in ipairs(lines) do
		tooltipEnchant = tooltipEnchant or TooltipEnchant(line)
		local text = line.leftText
		if text and text ~= '' then
			local first, effective
			if MATCH_ITEM_LEVEL_ALT then first, effective = text:match(MATCH_ITEM_LEVEL_ALT) end
			local itemLevel = effective or first or (MATCH_ITEM_LEVEL and text:match(MATCH_ITEM_LEVEL))
			if itemLevel then slotInfo.itemLevel = tonumber(itemLevel) end
			if MATCH_ITEM_UPGRADE then
				local current, maximum = text:match(MATCH_ITEM_UPGRADE)
				if current and maximum then
					slotInfo.currentUpgrade, slotInfo.maxUpgrade = tonumber(current), tonumber(maximum)
				end
			end
		end
	end
	if not slotInfo.itemLevel then
		local _, _, _, itemLevel = GetItemInfo(itemLink)
		slotInfo.itemLevel = itemLevel
	end
	if unit == 'player' then
		local current, maximum = GetInventoryItemDurability(slot)
		if current and maximum and maximum > 0 then
			slotInfo.durability = { current = current, max = maximum, percent = current / maximum * 100 }
		end
	end
	-- Belt-buckle availability depends on expansion and item requirements. The old
	-- tooltip count cannot distinguish a natural socket from a buckle; omit that
	-- warning until a reliable per-item rule is available.
	local enchantID = tonumber(itemLink:match('item:%d+:(%d*):')) or 0
	slotInfo.hasEnchant = enchantID > 0 or tooltipEnchant ~= nil
	if not slotInfo.hasEnchant then return slotInfo end
	local strings = E.global.reforgedArmory.enchantStrings
	local userText = strings.UserReplaced[enchantID]
	local enchantOptions = E.db.reforgedArmory.enchant
	if enchantOptions.disabledReplacements[enchantID] then userText = nil end
	local libText = E.Libs.GetEnchantList.GetEnchant(enchantID)
	-- Blizzard supplies current, localized names even when the bundled enchant
	-- database predates the item. Explicit user replacements retain priority.
	slotInfo.enchantText = userText and userText ~= '' and userText or tooltipEnchant or libText or tostring(enchantID)
	slotInfo.customEnchantText = userText and userText ~= '' or false
	if enchantOptions.abbreviate and (not userText or userText == '') then
		for key, value in pairs(strings.Abbreviations) do
			if value and value ~= '' and not enchantOptions.disabledAbbreviations[key] and not strings.Abbreviations[value] then
				local literal = key:gsub('([%(%)%.%+%-%*%?%[%]%^%$%%])', '%%%1')
				slotInfo.enchantText = slotInfo.enchantText:gsub(literal, function() return value end)
			end
		end
	end
	return slotInfo
end

local function HandleCharacterFrameExpand()
	local button, pane = _G.CharacterFrameExpandButton, _G.CharacterStatsPane
	if not button or not pane then return end
	local db = E.db.reforgedArmory.character.expandButton
	if button.ReforgedArmoryShown == nil then button.ReforgedArmoryShown = button:IsShown() end
	local doll, pet = _G.PaperDollFrame, _G.PetPaperDollFrame
	if (doll and doll:IsVisible()) or (pet and pet:IsVisible()) then
		if pane:IsShown() ~= db.autoExpand then button:Click() end
	end
	button:SetShown(not db.hide)
end

function module:UpdateModelControls()
	if not E.db.reforgedArmory.character.enable then return end
	self:SetupModelControls()
	local scene = _G.CharacterModelScene
	local controls = scene and scene.ControlFrame
	if not controls then return end
	local mode = E.db.reforgedArmory.character.model.controlsDisplayMode
	local over = scene.ReforgedArmoryMouseOver or controls.ReforgedArmoryMouseOver
	if _G.MouseIsOver then over = MouseIsOver(scene) or MouseIsOver(controls) end
	controls:SetShown(mode == 'SHOW' or (mode == 'MOUSEOVER' and not not over))
end

function module:SetupModelControls()
	local scene = _G.CharacterModelScene
	local controls = scene and scene.ControlFrame
	if not controls or scene.ReforgedArmoryModelHooks then return end
	scene.ReforgedArmoryModelControlsShown = controls:IsShown()
	for _, region in ipairs({ scene, controls }) do
		module:SecureHookScript(region, 'OnEnter', function(self)
			self.ReforgedArmoryMouseOver = true
			module:UpdateModelControls()
		end)
		module:SecureHookScript(region, 'OnLeave', function(self)
			self.ReforgedArmoryMouseOver = false
			module:UpdateModelControls()
		end)
	end
	module:SecureHookScript(controls, 'OnShow', function()
		if E.db.reforgedArmory.character.enable and E.db.reforgedArmory.character.model.controlsDisplayMode == 'HIDE' then controls:Hide() end
	end)
	module:SecureHookScript(controls, 'OnHide', function()
		if E.db.reforgedArmory.character.enable and E.db.reforgedArmory.character.model.controlsDisplayMode == 'SHOW' then controls:Show() end
	end)
	scene.ReforgedArmoryModelHooks = true
end

function module:RestoreCharacterLayout()
	local scene = _G.CharacterModelScene
	local controls = scene and scene.ControlFrame
	if scene and scene.ReforgedArmoryModelHooks then
		for _, region in ipairs({ scene, controls }) do
			for _, script in ipairs({ 'OnEnter', 'OnLeave', 'OnShow', 'OnHide' }) do
				if self:IsHooked(region, script) then self:Unhook(region, script) end
			end
			region.ReforgedArmoryMouseOver = nil
		end
		scene.ReforgedArmoryModelHooks = nil
		if controls then controls:SetShown(scene.ReforgedArmoryModelControlsShown) end
		scene.ReforgedArmoryModelControlsShown = nil
	end
	local button = _G.CharacterFrameExpandButton
	if button and button.ReforgedArmoryShown ~= nil then
		button:SetShown(button.ReforgedArmoryShown)
		button.ReforgedArmoryShown = nil
	end
end

local function CharacterFrame_OnShow()
	module:UpdateInspectPageFonts('Character', true)
	module:UpdateModelControls()
	HandleCharacterFrameExpand()
end

function module:ToggleItemLevelInfo(setupCharacterPage)
	if setupCharacterPage then
		module:CreateSlotStrings(_G.CharacterFrame, 'Character')
	end

	if E.db.reforgedArmory.character.enable then
		if C_Transmog and C_Transmog.GetSlotVisualInfo then module:RegisterEvent('TRANSMOGRIFY_SUCCESS', 'UpdateCharacterInfo') end
		module:RegisterEvent('PLAYER_EQUIPMENT_CHANGED', 'UpdateCharacterInfo')
		module:RegisterEvent('SKILL_LINES_CHANGED', 'UpdateCharacterInfo')
		module:RegisterEvent('PLAYER_LEVEL_UP', 'UpdateCharacterInfo')
		module:RegisterEvent('UPDATE_INVENTORY_DURABILITY', 'UpdateCharacterInfo')
		module:RegisterEvent('PLAYER_AVG_ITEM_LEVEL_UPDATE', 'UpdateCharacterItemLevel')

		if _G.CharacterFrame and not module:IsHooked(_G.CharacterFrame, 'OnShow') then
			module:SecureHookScript(_G.CharacterFrame, 'OnShow', CharacterFrame_OnShow)
		end
		if _G.CharacterFrame and _G.CharacterFrame.ShowSubFrame and not module:IsHooked(_G.CharacterFrame, 'ShowSubFrame') then
			module:SecureHook(_G.CharacterFrame, 'ShowSubFrame', HandleCharacterFrameExpand)
		end

		if not setupCharacterPage then
			module:UpdateCharacterInfo()
		end
	else
		self:RestoreCharacterLayout()
		module:UnregisterEvent('TRANSMOGRIFY_SUCCESS')
		self:RestoreLevelText('Character')
		module:UnregisterEvent('PLAYER_EQUIPMENT_CHANGED')
		module:UnregisterEvent('SKILL_LINES_CHANGED')
		module:UnregisterEvent('PLAYER_LEVEL_UP')
		module:UnregisterEvent('UPDATE_INVENTORY_DURABILITY')
		module:UnregisterEvent('PLAYER_AVG_ITEM_LEVEL_UPDATE')

		if module:IsHooked(_G.CharacterFrame, 'OnShow') then
			module:Unhook(_G.CharacterFrame, 'OnShow')
		end
		if _G.CharacterFrame and _G.CharacterFrame.ShowSubFrame and module:IsHooked(_G.CharacterFrame, 'ShowSubFrame') then
			module:Unhook(_G.CharacterFrame, 'ShowSubFrame')
		end

		module:ClearPageInfo(_G.CharacterFrame, 'Character')
	end

	if E.db.reforgedArmory.inspect.enable then
		module:RegisterEvent('INSPECT_READY', 'UpdateInspectInfo')
		if IsAddOnLoaded('Blizzard_InspectUI') and not module:IsHooked(_G.InspectFrame, 'OnShow') then
			module:SecureHookScript(_G.InspectFrame, 'OnShow', module.InspectFrame_OnShow)
		end
		module:UpdateInspectInfo()
	else
		self:RestoreLevelText('Inspect')
		module:UnregisterEvent('INSPECT_READY')
		if IsAddOnLoaded('Blizzard_InspectUI') and module:IsHooked(_G.InspectFrame, 'OnShow') then
			module:Unhook(_G.InspectFrame, 'OnShow')
		end
		module:ClearPageInfo(_G.InspectFrame, 'Inspect')
	end
end
