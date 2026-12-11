local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L

local function HideTooltip(panel)
	if GameTooltip:GetOwner() == panel then GameTooltip:Hide() end
end

local function ShowTooltip(panel)
	local summary = panel.summary
	if not summary then return end
	GameTooltip:SetOwner(panel, 'ANCHOR_RIGHT')
	GameTooltip:ClearLines()
	GameTooltip:AddLine(L["Equipment Summary"], 1, 1, 1)
	local warnings = E.db.reforgedArmory[string.lower(panel.which)].warningIndicator
	GameTooltip:AddDoubleLine(L["Missing Enchants"], warnings.missingEnchant and tostring(summary.missingEnchants) or L["Disabled"], 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine(L["Empty Sockets"], warnings.emptySocket and tostring(summary.emptySockets) or L["Disabled"], 0.8, 0.8, 0.8, 1, 1, 1)
	if panel.which == 'Character' then
		GameTooltip:AddDoubleLine(L["Low Durability"], tostring(summary.lowDurability), 0.8, 0.8, 0.8, 1, 1, 1)
	end
	GameTooltip:AddLine(' ')
	for _, entry in ipairs(summary.entries) do
		local reasons = entry.pending and { L["Loading equipment"] } or module:GetWarningReasons(entry.warnings)
		if entry.lowDurability then reasons[#reasons + 1] = L["Low Durability"] end
		if #reasons > 0 then
			GameTooltip:AddLine(module:GetEquipmentSlotLabel(entry.slot)..': '..table.concat(reasons, '\n'), 1, 0.75, 0.35, true)
		end
	end
	if summary.issues == 0 and summary.pending == 0 and summary.unknown == 0 then
		GameTooltip:AddLine(L["No issues in checked equipment."], 0.4, 1, 0.6)
	end
	GameTooltip:AddLine(' ')
	GameTooltip:AddLine(L["Summary follows this window's warning settings."], 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

function module:HideEquipmentSummary(frame)
	local panel = frame and frame.ReforgedArmory and frame.ReforgedArmory.EquipmentSummary
	if not panel then return end
	panel.summary = nil
	panel:Hide()
end

function module:UpdateEquipmentSummary(frame, which)
	local data = frame and frame.ReforgedArmory
	if not data then return end
	local db = E.db.reforgedArmory[string.lower(which)]
	local options, scan = db.summary, data.scan
	local unit = which == 'Character' and 'player' or frame.unit
	if self:IsLayoutPreview(which) or not db.enable or not options.enable or not frame:IsShown() or not scan or not scan.guid or not unit or UnitGUID(unit) ~= scan.guid then
		self:HideEquipmentSummary(frame)
		return
	end

	-- Reuse the current page scan; opening a summary never starts another scan.
	local summary = { missingEnchants = 0, emptySockets = 0, unknown = 0, pending = 0, lowDurability = 0, excluded = 0, entries = {} }
	for slot = 1, 18 do
		local cached = scan.entries[slot]
		if cached then
			local entry = { slot = slot, pending = cached.pending }
			summary.entries[#summary.entries + 1] = entry
			if entry.pending then
				summary.pending = summary.pending + 1
			else
				local warnings = self:EvaluateWarnings(which, slot, cached.data, unit, cached.link)
				entry.warnings = warnings
				summary.missingEnchants = summary.missingEnchants + (warnings.missingEnchant and 1 or 0)
				summary.emptySockets = summary.emptySockets + warnings.emptySockets
				summary.unknown = summary.unknown + (warnings.unknown and 1 or 0)
				summary.excluded = summary.excluded + (warnings.excluded and 1 or 0)
			end
			if which == 'Character' then
				local current, maximum = GetInventoryItemDurability(slot)
				if current and maximum and maximum > 0 and current / maximum * 100 <= options.lowDurability then
					entry.lowDurability = true
					summary.lowDurability = summary.lowDurability + 1
				end
			end
		end
	end
	summary.issues = summary.missingEnchants + summary.emptySockets + summary.lowDurability

	local panel = data.EquipmentSummary
	if not panel then
		panel = Engine.CreateFrame('Frame', nil, (which == 'Character' and PaperDollFrame) or InspectPaperDollFrame or frame)
		data.EquipmentSummary = panel
		panel:EnableMouse(true)
		panel:SetScript('OnEnter', ShowTooltip)
		panel:SetScript('OnLeave', HideTooltip)
		panel:SetScript('OnHide', HideTooltip)
		panel:SetTemplate()
		panel.Text = Engine.CreateFontString(panel, nil, 'OVERLAY')
		panel.Text:SetPoint('CENTER')
	end
	panel.summary = summary
	panel.which = which
	panel:Size(280, options.fontSize + 12)
	panel:ClearAllPoints()
	panel:SetPoint('BOTTOM', panel:GetParent(), 'BOTTOM', options.xOffset, options.yOffset)
	panel.Text:FontTemplate(E.Libs.LSM:Fetch('font', options.font), options.fontSize, options.fontOutline)
	local text = {
		L["Missing Enchants"]..': '..(db.warningIndicator.missingEnchant and summary.missingEnchants or L["Disabled"]),
		L["Empty Sockets"]..': '..(db.warningIndicator.emptySocket and summary.emptySockets or L["Disabled"])
	}
	if which == 'Character' then text[#text + 1] = L["Low Durability"]..': '..summary.lowDurability end
	local status = {}
	if summary.pending > 0 then status[#status + 1] = string.format(L["Loading: %d"], summary.pending) end
	if summary.unknown > 0 then status[#status + 1] = string.format(L["Unknown: %d"], summary.unknown) end
	panel.Text:SetText(table.concat(text, ' | ')..(#status > 0 and '\n|cffffd166'..table.concat(status, ' | ')..'|r' or ''))
	if #status > 0 then panel:SetHeight(options.fontSize * 2 + 14) end
	panel:Width(math.max(280, panel.Text:GetStringWidth() + 16))
	panel.Text:SetTextColor(1, 1, 1)
	panel:Show()
	if GameTooltip:GetOwner() == panel then ShowTooltip(panel) end
end
