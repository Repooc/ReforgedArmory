local _, Engine = ...
local module, L = Engine.module, Engine.L

local function OnLeave(frame)
	if GameTooltip:GetOwner() == frame then GameTooltip:Hide() end
end

local function OnEnter(frame)
	local detail = frame.itemDetail
	if not detail then return end
	if not detail.preview and (UnitGUID(detail.unit) ~= detail.guid or GetInventoryItemLink(detail.unit, detail.slot) ~= detail.itemLink) then return end
	GameTooltip:SetOwner(frame, 'ANCHOR_RIGHT')
	GameTooltip:ClearLines()
	if detail.link then
		GameTooltip:SetHyperlink(detail.link)
	else
		GameTooltip:AddLine(detail.label or L["Socket Details Unavailable"], 1, 1, 1, true)
	end
	if detail.title then GameTooltip:AddLine(detail.title, 1, 0.5, 1) end
	GameTooltip:Show()
end

function module:AttachItemDetailTooltip(frame)
	frame:EnableMouse(true)
	frame:SetScript('OnEnter', OnEnter)
	frame:SetScript('OnLeave', OnLeave)
	frame:SetScript('OnHide', function(owner)
		owner.itemDetail = nil
		OnLeave(owner)
	end)
end
