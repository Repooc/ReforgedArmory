local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local slots = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true,
	[8] = true, [9] = true, [10] = true, [15] = true, [16] = true, [17] = true, [18] = true }
local leftSlots = { [1] = true, [3] = true, [5] = true, [9] = true, [15] = true, [16] = true }
local textures = {
	FILLED = [[Interface\AddOns\ReforgedArmory\Media\TransmogCorner]],
	BRACKET = [[Interface\AddOns\ReforgedArmory\Media\TransmogBracket]],
	THIN_BRACKET = [[Interface\AddOns\ReforgedArmory\Media\TransmogBracketThin]],
	DOT = [[Interface\AddOns\ReforgedArmory\Media\TransmogDot]],
}
local corners = {
	BOTTOMLEFT = { 0, 1, 0, 1 },
	BOTTOMRIGHT = { 1, 0, 0, 1 },
	TOPLEFT = { 0, 1, 1, 0 },
	TOPRIGHT = { 1, 0, 1, 0 },
}

local function StopGlow(marker)
	if not marker.Glow then return end
	marker.Glow.Pulse:Stop()
	marker.Glow:Hide()
end

local function UpdateGlow(marker, slot, options)
	if not options.glow then StopGlow(marker); return end
	local width, height = slot:GetWidth(), slot:GetHeight()
	if issecretvalue and (issecretvalue(width) or issecretvalue(height)) then StopGlow(marker); return end
	local glow = marker.Glow
	if not glow then
		glow = Engine.CreateFrame('Frame', nil, slot)
		marker.Glow = glow
		glow:SetFrameLevel(slot:GetFrameLevel() + 1)
		glow:EnableMouse(false)
		glow.Texture = Engine.CreateTexture(glow, nil, 'OVERLAY')
		glow.Texture:SetAllPoints()
		glow.Texture:SetTexture([[Interface\AddOns\ReforgedArmory\Media\TransmogGlow]])
		glow.Texture:SetBlendMode('ADD')
		glow.Pulse = glow:CreateAnimationGroup()
		glow.Pulse:SetLooping('REPEAT')
		local fadeIn = glow.Pulse:CreateAnimation('Alpha')
		fadeIn:SetFromAlpha(0.35)
		fadeIn:SetToAlpha(0.9)
		fadeIn:SetDuration(1)
		fadeIn:SetOrder(1)
		fadeIn:SetSmoothing('IN_OUT')
		local fadeOut = glow.Pulse:CreateAnimation('Alpha')
		fadeOut:SetFromAlpha(0.9)
		fadeOut:SetToAlpha(0.35)
		fadeOut:SetDuration(1)
		fadeOut:SetOrder(2)
		fadeOut:SetSmoothing('IN_OUT')
		glow:SetScript('OnHide', function() glow.Pulse:Stop() end)
	end
	local x, y = width / 6 + options.glowOffset, height / 6 + options.glowOffset
	glow:ClearAllPoints()
	glow:SetPoint('TOPLEFT', slot, 'TOPLEFT', -x, y)
	glow:SetPoint('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', x, -y)
	local color = options.color
	glow.Texture:SetVertexColor(color.r, color.g, color.b, color.a)
	glow:Show()
	if not glow.Pulse:IsPlaying() then glow.Pulse:Play() end
end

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
	if options.enable and preview and self:HasTransmogSupport(which) and (id == 1 or id == 5 or id == 8 or id == 16) then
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
		self:AttachItemDetailTooltip(marker)
		marker:HookScript('OnHide', StopGlow)
	end
	detail.unit, detail.guid, detail.slot, detail.itemLink = unit, UnitGUID(unit), id, link
	marker.itemDetail = detail
	if options.style == 'BAR' then
		local bar = options.bar
		local db = id == 16 and bar.MainHandSlot or id == 17 and bar.SecondaryHandSlot or id == 18 and bar.RangedSlot or bar
		self:AnchorSlotBar(marker, slot, db, leftSlots[id])
		marker.Icon:SetTexture([[Interface\Buttons\WHITE8X8]])
		marker.Icon:SetTexCoord(0, 1, 0, 1)
	else
		marker:ClearAllPoints()
		marker:Size(options.size)
		local corner = options.anchorPoint == 'AUTO' and (leftSlots[id] and 'BOTTOMLEFT' or 'BOTTOMRIGHT') or options.anchorPoint
		marker:SetPoint(corner, slot, corner, options.xOffset, options.yOffset)
		marker.Icon:SetTexture(textures[options.texture] or textures.FILLED)
		marker.Icon:SetTexCoord(unpack(corners[corner]))
	end
	local color = options.color
	marker.Icon:SetVertexColor(color.r, color.g, color.b, color.a)
	marker:Show()
	UpdateGlow(marker, slot, options)
end
