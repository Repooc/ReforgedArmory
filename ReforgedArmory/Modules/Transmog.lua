local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local slots = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true,
	[8] = true, [9] = true, [10] = true, [15] = true, [16] = true, [17] = true }

function module:HasTransmogSupport(which)
	local collection = C_TransmogCollection
	if not collection or not collection.GetAppearanceSourceInfo then return false end
	if which == 'Inspect' then return not not (collection.GetInspectItemTransmogInfoList and collection.GetItemInfo) end
	return not not (C_Transmog and C_Transmog.GetSlotVisualInfo and TransmogUtil and TransmogUtil.GetTransmogLocation
		and Enum and Enum.TransmogType and Enum.TransmogType.Appearance)
end

local function SourceLink(source)
	local ok, info, _, _, _, _, link = pcall(C_TransmogCollection.GetAppearanceSourceInfo, source)
	if not ok then return end
	return type(info) == 'table' and info.itemLink or link
end

function module:GetTransmogDetail(which, unit, slot, itemLink)
	if not slots[slot] or not itemLink or not self:HasTransmogSupport(which) then return end
	local source, hidden
	if which == 'Character' then
		-- Retail uses a boolean secondary flag; Classic uses a numeric modification.
		local ok, location = pcall(TransmogUtil.GetTransmogLocation, slot, Enum.TransmogType.Appearance, false)
		if not ok then
			ok, location = pcall(TransmogUtil.GetTransmogLocation, slot, Enum.TransmogType.Appearance,
				Enum.TransmogModification and Enum.TransmogModification.Main or 0)
		end
		if not ok or not location then return end
		local data = location.GetData and location:GetData() or location
		local success, base, _, applied, _, _, _, _, isHideVisual = pcall(C_Transmog.GetSlotVisualInfo, data)
		if not success or not base then return end
		if type(base) == 'table' then
			source, hidden = base.appliedSourceID, base.isHideVisual
			if not hidden and source == base.baseSourceID then return end
		else
			source, hidden = applied, isHideVisual
			if not hidden and source == base then return end
		end
	else
		if not self.InspectTransmogGUID or self.InspectTransmogGUID ~= UnitGUID(unit) then return end
		local ok, list = pcall(C_TransmogCollection.GetInspectItemTransmogInfoList)
		local info = ok and list and list[slot]
		if not info then return end
		source = info.appearanceID
		local success, _, baseSource = pcall(C_TransmogCollection.GetItemInfo, itemLink)
		if not success or not baseSource or source == baseSource then return end
	end
	if hidden then return { label = L["Hidden Appearance"], title = L["Transmogrified"] } end
	if type(source) ~= 'number' or source <= 0 then return end
	local link = SourceLink(source)
	if type(link) ~= 'string' or link == '' then return end
	return { link = link, title = L["Transmogrified"] }
end

function module:UpdateTransmogIndicator(which, slot, id, unit, preview)
	local marker = slot.ReforgedArmory.Transmog
	local options = E.db.reforgedArmory[string.lower(which)].transmog
	local link = not preview and GetInventoryItemLink(unit, id)
	local detail = options.enable and not preview and self:GetTransmogDetail(which, unit, id, link)
	if options.enable and preview and self:HasTransmogSupport(which) and (id == 1 or id == 5 or id == 16) then
		detail = { label = L["Sample appearance"], title = L["Layout Preview - Sample Data"], preview = true }
	end
	if not detail then
		if marker then marker:Hide() end
		return
	end
	if not marker then
		marker = Engine.CreateFrame('Frame', nil, slot)
		slot.ReforgedArmory.Transmog = marker
		marker:SetFrameLevel(slot:GetFrameLevel() + 4)
		marker.Icon = Engine.CreateTexture(marker, nil, 'OVERLAY')
		marker.Icon:SetAllPoints()
		marker.Icon:SetTexture([[Interface\Buttons\UI-SpellbookIcon-NextPage-Up]])
		marker.Icon:SetVertexColor(1, 0.5, 1)
		self:AttachItemDetailTooltip(marker)
	end
	detail.unit, detail.guid, detail.slot, detail.itemLink = unit, UnitGUID(unit), id, link
	marker.itemDetail = detail
	marker:Size(options.size)
	marker:ClearAllPoints()
	marker:SetPoint('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', options.xOffset, options.yOffset)
	marker:Show()
end
