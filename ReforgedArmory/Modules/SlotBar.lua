local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

function module:AnchorSlotBar(holder, slot, db, isLeftSide)
	local limits = Engine.Durability.Bar
	local thickness = self:Clamp(db.thickness or limits.Thickness.MIN_BAR_THICKNESS, limits.Thickness.MIN_BAR_THICKNESS, limits.Thickness.MAX_BAR_THICKNESS)
	local length = self:Clamp(db.lengthOffset or 0, limits.OffSets.MIN_BAR_LENGTHOFFSET, limits.OffSets.MAX_BAR_LENGTHOFFSET)
	local x, y = db.xOffset or 0, db.yOffset or 0
	local anchor = db.anchorPoint
	if anchor == 'INSIDE' then
		anchor = isLeftSide and 'RIGHT' or 'LEFT'
		if not isLeftSide then x = -x end
	elseif anchor == 'OUTSIDE' then
		anchor = isLeftSide and 'LEFT' or 'RIGHT'
		if not isLeftSide then x = -x end
	elseif anchor ~= 'TOP' and anchor ~= 'BOTTOM' and anchor ~= 'LEFT' and anchor ~= 'RIGHT' then
		anchor, x, y = 'LEFT', 0, 0
	end
	holder:ClearAllPoints()
	if anchor == 'LEFT' then
		holder:SetPoint('TOPLEFT', slot, 'TOPLEFT', E.Border + x, -E.Border + y + length)
		holder:SetPoint('BOTTOMLEFT', slot, 'BOTTOMLEFT', E.Border + x, E.Border + y - length)
		holder:SetPoint('RIGHT', slot, 'LEFT', thickness + x, y)
	elseif anchor == 'RIGHT' then
		holder:SetPoint('TOPRIGHT', slot, 'TOPRIGHT', -E.Border + x, -E.Border + y + length)
		holder:SetPoint('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', -E.Border + x, E.Border + y - length)
		holder:SetPoint('LEFT', slot, 'RIGHT', -thickness + x, y)
	elseif anchor == 'TOP' then
		holder:SetPoint('TOPLEFT', slot, 'TOPLEFT', E.Border + x - length, -E.Border + y)
		holder:SetPoint('TOPRIGHT', slot, 'TOPRIGHT', -E.Border + x + length, -E.Border + y)
		holder:SetPoint('BOTTOM', slot, 'TOP', x, -thickness + y)
	else
		holder:SetPoint('BOTTOMLEFT', slot, 'BOTTOMLEFT', E.Border + x - length, E.Border + y)
		holder:SetPoint('BOTTOMRIGHT', slot, 'BOTTOMRIGHT', -E.Border + x + length, E.Border + y)
		holder:SetPoint('TOP', slot, 'BOTTOM', x, thickness + y)
	end
	return anchor == 'TOP' or anchor == 'BOTTOM'
end

Engine.IndicatorTextures = {
	FILLED = [[Interface\AddOns\ReforgedArmory\Media\TransmogCorner]],
	BRACKET = [[Interface\AddOns\ReforgedArmory\Media\TransmogBracket]],
	THIN_BRACKET = [[Interface\AddOns\ReforgedArmory\Media\TransmogBracketThin]],
	DOT = [[Interface\AddOns\ReforgedArmory\Media\TransmogDot]],
	ALERT = [[Interface\DialogFrame\UI-Dialog-Icon-AlertNew]],
	QUEST = [[Interface\GossipFrame\AvailableQuestIcon]],
}

local leftSlots = { [1] = true, [3] = true, [5] = true, [9] = true, [15] = true, [16] = true }
local corners = {
	BOTTOMLEFT = { 0, 1, 0, 1 }, BOTTOMRIGHT = { 1, 0, 0, 1 },
	TOPLEFT = { 0, 1, 1, 0 }, TOPRIGHT = { 1, 0, 1, 0 },
}

function module:ConfigureIndicator(frame, texture, slot, id, db, fallback)
	local nativeIcon = false
	if db.style == 'BAR' then
		local bar = db.bar
		local settings = id == 16 and bar.MainHandSlot or id == 17 and bar.SecondaryHandSlot or id == 18 and bar.RangedSlot or bar
		self:AnchorSlotBar(frame, slot, settings, leftSlots[id])
		texture:SetTexture([[Interface\Buttons\WHITE8X8]])
		texture:SetTexCoord(0, 1, 0, 1)
	else
		frame:ClearAllPoints()
		frame:Size(db.size)
		local corner = db.anchorPoint == 'AUTO' and (leftSlots[id] and 'BOTTOMLEFT' or 'BOTTOMRIGHT') or db.anchorPoint
		frame:SetPoint(corner, slot, corner, db.xOffset, db.yOffset)
		local key = Engine.IndicatorTextures[db.texture] and db.texture or fallback
		texture:SetTexture(Engine.IndicatorTextures[key])
		nativeIcon = key == 'ALERT' or key == 'QUEST'
		if nativeIcon then texture:SetTexCoord(0, 1, 0, 1) else texture:SetTexCoord(unpack(corners[corner])) end
	end
	texture:SetAllPoints(frame)
	local color = db.color
	if nativeIcon then texture:SetVertexColor(1, 1, 1, color.a) else texture:SetVertexColor(color.r, color.g, color.b, color.a) end
end
