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
