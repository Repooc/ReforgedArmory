local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

function module:UpdateEnchantText(which, slot, slotInfo, unit, id)
	local db = E.db.reforgedArmory[string.lower(which)].enchant
	local text = slot.ReforgedArmory.EnchantText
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

	local hover = slot.ReforgedArmory.EnchantHover
	if not hover then
		hover = Engine.CreateFrame('Frame', nil, slot)
		slot.ReforgedArmory.EnchantHover = hover
		hover:SetAllPoints(text)
		self:AttachItemDetailTooltip(hover)
	end
	-- Hiding first also clears any tooltip left over from the previous item.
	hover:Hide()
	if db.enable and displayText ~= '' and (displayText ~= fullText or (db.maxWidth > 0 and text:IsTruncated())) then
		hover.itemDetail = {
			label = fullText, unit = unit, guid = UnitGUID(unit), slot = id,
			itemLink = GetInventoryItemLink(unit, id), preview = slotInfo.preview,
		}
		hover:Show()
	end
end
