local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

local function RestoreText(frame)
	local display = frame.enchantDisplay
	if not display then return end
	display.text:SetWidth(display.width)
	display.text:SetText(display.label)
end

local function CreateHover(slot, text)
	local hover = Engine.CreateFrame('Frame', nil, slot)
	hover:SetAllPoints(text)
	module:AttachItemDetailTooltip(hover)
	local tooltipEnter, tooltipLeave, tooltipHide = hover:GetScript('OnEnter'), hover:GetScript('OnLeave'), hover:GetScript('OnHide')
	hover:SetScript('OnEnter', function(frame)
		local display, detail = frame.enchantDisplay, frame.itemDetail
		if not display or not detail then return end
		if display.mode == 'TOOLTIP' then tooltipEnter(frame); return end
		if not detail.preview and (UnitGUID(detail.unit) ~= detail.guid or GetInventoryItemLink(detail.unit, detail.slot) ~= detail.itemLink) then return end
		display.text:SetWidth(0)
		display.text:SetText(detail.label)
	end)
	hover:SetScript('OnLeave', function(frame)
		RestoreText(frame)
		tooltipLeave(frame)
	end)
	hover:SetScript('OnHide', function(frame)
		RestoreText(frame)
		frame.enchantDisplay = nil
		tooltipHide(frame)
	end)
	return hover
end

function module:UpdateEnchantText(which, slot, slotInfo, unit, id)
	local db = E.db.reforgedArmory[string.lower(which)].enchant
	local text = slot.ReforgedArmory.EnchantText
	local hover = slot.ReforgedArmory.EnchantHover
	if not hover then
		hover = CreateHover(slot, text)
		slot.ReforgedArmory.EnchantHover = hover
	end
	-- Restore the previous label before applying the new item's presentation.
	hover:Hide()
	local fullText = slotInfo.enchantText or ''
	if not db.showQuality then
		fullText = fullText:gsub('%s*|A:Professions%-[^|]-Quality[^|]-|a', ''):gsub('%s+$', '')
	end
	local displayText = fullText
	if db.shortNames and not slotInfo.customEnchantText then
		-- Only strip the known naming form; other localized names remain intact.
		displayText = displayText:match('^Enchant [^%-]+ %- (.+)$') or displayText
	end
	text:SetWidth(db.maxWidth)
	text:SetWordWrap(false)
	local point = self:GetEnchantPoints(id, E.db.reforgedArmory[string.lower(which)])
	text:SetJustifyH(point:find('RIGHT', 1, true) and 'RIGHT' or point:find('LEFT', 1, true) and 'LEFT' or 'CENTER')
	text:SetText(displayText)
	text:SetShown(db.enable)

	-- Font geometry may not be resolved during the first Inspect OnShow.
	-- Any width-limited label can safely reveal its full text without measuring it.
	if db.enable and displayText ~= '' and (displayText ~= fullText or db.maxWidth > 0) then
		hover.enchantDisplay = { text = text, label = displayText, width = db.maxWidth, mode = db.hoverMode }
		hover.itemDetail = {
			label = fullText, unit = unit, guid = UnitGUID(unit), slot = id,
			itemLink = GetInventoryItemLink(unit, id), preview = slotInfo.preview,
		}
		hover:Show()
	end
end
