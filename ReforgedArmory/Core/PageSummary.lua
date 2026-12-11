local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local icons = {
	enchants = [[Interface\Icons\INV_Enchant_FormulaGood_01]],
	sockets = [[Interface\ItemSocketingFrame\UI-EmptySocket-Red]],
	durability = [[Interface\Minimap\Tracking\Repair]],
}

local function Icon(texture, size)
	return '|T'..texture..':'..size..':'..size..'|t'
end

local function Count(texture, value, enabled, size)
	local color = not enabled and 'ff888888' or value > 0 and 'ffff3300' or 'ff66dd99'
	return Icon(texture, size)..' |c'..color..(enabled and value or '-')..'|r'
end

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
	GameTooltip:AddDoubleLine(Icon(icons.enchants, 14)..' '..L["Missing Enchants"], warnings.missingEnchant and tostring(summary.missingEnchants) or L["Disabled"], 0.8, 0.8, 0.8, 1, 1, 1)
	GameTooltip:AddDoubleLine(Icon(icons.sockets, 14)..' '..L["Empty Sockets"], warnings.emptySocket and tostring(summary.emptySockets) or L["Disabled"], 0.8, 0.8, 0.8, 1, 1, 1)
	if panel.which == 'Character' then
		GameTooltip:AddDoubleLine(Icon(icons.durability, 14)..' '..L["Low Durability"], tostring(summary.lowDurability), 0.8, 0.8, 0.8, 1, 1, 1)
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
	local data = frame and frame.ReforgedArmory
	if not data then return end
	for _, key in ipairs({ 'EquipmentSummary', 'EquipmentSummaryHover' }) do
		local panel = data[key]
		if panel then
			panel.summary = nil
			panel:Hide()
		end
	end
end

function module:NormalizeEquipmentSummaryOptions(options)
	-- Normalize earlier summary display and placement values.
	if options.position == 'TOOLTIP' or options.position == 'BESIDE' then
		options.display, options.position = 'TOOLTIP', 'BOTTOM'
	elseif options.position == 'ABOVE' or options.position == 'BELOW' then
		options.position = options.position == 'ABOVE' and 'TOP' or 'BOTTOM'
		options.alignment = 'LEFT'
	end
	if options.position == 'TOP' and options.alignment == 'LASTTAB' then options.alignment = 'RIGHT' end
end

function module:QueueEquipmentSummaryPosition(frame, which)
	local data = frame.ReforgedArmory
	if not self.Initialized or not data or not frame:IsShown() or data.summaryAnchorTimer then return end
	-- Tab visibility callbacks can run before Blizzard or a skin finishes layout.
	data.summaryAnchorTimer = E:Delay(0, function()
		data.summaryAnchorTimer = nil
		module:UpdateEquipmentSummary(frame, which)
	end)
end

local function LastBottomTab(frame, which)
	local index, last, lastRight = 1
	local count = tonumber(frame.numTabs)
	while true do
		local tab = _G[which..'FrameTab'..index]
		if not tab and (not count or index >= count) then break end
		if tab then
			for _, script in ipairs({ 'OnShow', 'OnHide' }) do
				if not module:IsHooked(tab, script) then
					module:SecureHookScript(tab, script, function() module:QueueEquipmentSummaryPosition(frame, which) end)
				end
			end
			if tab:IsShown() then
				local right = tab.GetRight and tab:GetRight()
				if not last or not right or not lastRight or right >= lastRight then
					last, lastRight = tab, right
				end
			end
		end
		index = index + 1
	end
	return last
end

local function PositionPanel(panel, frame, which, options)
	local alignment = options.alignment
	panel:ClearAllPoints()
	if options.position == 'TOP' then
		if alignment == 'LASTTAB' then alignment = 'RIGHT' end
		local point = alignment == 'CENTER' and '' or alignment
		panel:SetPoint('BOTTOM'..point, frame, 'TOP'..point, options.xOffset, options.yOffset)
	elseif alignment == 'LASTTAB' then
		local last = LastBottomTab(frame, which)
		if last then
			panel:SetPoint('LEFT', last, 'RIGHT', options.xOffset, options.yOffset)
		else
			panel:SetPoint('TOPRIGHT', frame, 'BOTTOMRIGHT', options.xOffset, options.yOffset)
		end
	else
		local point = alignment == 'CENTER' and '' or alignment
		panel:SetPoint('TOP'..point, frame, 'BOTTOM'..point, options.xOffset, options.yOffset)
	end
end

local function StylePanel(panel, which)
	local elv = Engine.ElvUI
	local skins = elv and elv.private and elv.private.skins and elv.private.skins.blizzard
	local skinned = skins and skins.enable and skins[string.lower(which)]
	local style = skinned and 'ELVUI' or 'BLIZZARD'
	local pixelMode = skinned and not not elv.PixelMode
	local scale = skinned and elv.mult
	local twoPixels = skinned and not not elv.twoPixelsPlease
	if panel.summaryStyle ~= style or panel.summaryPixelMode ~= pixelMode or panel.summaryScale ~= scale or panel.summaryTwoPixels ~= twoPixels then
		if skinned then
			if panel.ElvUISetTemplate then
				-- Use the host's scaling and Thin Borders behavior without replacing RA's helpers.
				panel.ElvUISetTemplate(panel, 'Default', nil, true)
			else
				panel:SetTemplate()
			end
		elseif panel.SetBackdrop then
			panel:SetBackdrop({
				bgFile = [[Interface\Tooltips\UI-Tooltip-Background]],
				edgeFile = [[Interface\Tooltips\UI-Tooltip-Border]],
				tile = true, tileSize = 16, edgeSize = 16,
				insets = { left = 4, right = 4, top = 4, bottom = 4 },
			})
		end
		panel.summaryStyle = style
		panel.summaryPixelMode, panel.summaryScale, panel.summaryTwoPixels = pixelMode, scale, twoPixels
	end
	if panel.iborder then panel.iborder:SetShown(skinned and not pixelMode) end
	if panel.oborder then panel.oborder:SetShown(skinned and not pixelMode) end
	if skinned then
		local media = elv.media or E.media
		local background = media.backdropcolor or { 0.06, 0.06, 0.06, 0.9 }
		local border = media.bordercolor or E.media.bordercolor
		panel:SetBackdropColor(background[1], background[2], background[3], background[4] or 1)
		panel:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
	else
		panel:SetBackdropColor(0.08, 0.07, 0.06, 0.95)
		panel:SetBackdropBorderColor(1, 1, 1, 1)
	end
end

function module:UpdateEquipmentSummary(frame, which)
	local data = frame and frame.ReforgedArmory
	if not data then return end
	local db = E.db.reforgedArmory[string.lower(which)]
	local options, scan = db.summary, data.scan
	local average = data.AvgItemLevel
	local usesItemLevel = options.display == 'TOOLTIP'
	local unit = which == 'Character' and 'player' or frame.unit
	if self:IsLayoutPreview(which) or not db.enable or not options.enable or not frame:IsShown() or not scan or not scan.guid or not unit or UnitGUID(unit) ~= scan.guid
		or (usesItemLevel and (not db.avgItemLevel.enable or not average or not average.Text)) then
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
	local hover = data.EquipmentSummaryHover
	if options.display == 'TOOLTIP' then
		if panel then panel.summary = nil; panel:Hide() end
		if not hover then
			hover = Engine.CreateFrame('Frame', nil, average)
			data.EquipmentSummaryHover = hover
			hover:EnableMouse(true)
			hover:SetScript('OnEnter', ShowTooltip)
			hover:SetScript('OnLeave', HideTooltip)
			hover:SetScript('OnHide', HideTooltip)
			hover:SetPoint('TOPLEFT', average.Text, 'TOPLEFT', -4, 4)
			hover:SetPoint('BOTTOMRIGHT', average.Text, 'BOTTOMRIGHT', 4, -4)
		end
		hover.summary, hover.which = summary, which
		hover:Show()
		if GameTooltip:GetOwner() == hover then ShowTooltip(hover) end
		return
	end
	if hover then hover.summary = nil; hover:Hide() end
	if not panel then
		panel = Engine.CreateFrame('Frame', nil, (which == 'Character' and PaperDollFrame) or InspectPaperDollFrame or frame)
		data.EquipmentSummary = panel
		panel:EnableMouse(true)
		panel:SetScript('OnEnter', ShowTooltip)
		panel:SetScript('OnLeave', HideTooltip)
		panel:SetScript('OnHide', HideTooltip)
		panel.Text = Engine.CreateFontString(panel, nil, 'OVERLAY')
		panel.Text:SetPoint('TOP', panel, 'TOP', 0, -8)
		panel.Status = Engine.CreateFontString(panel, nil, 'OVERLAY')
		panel.Status:SetPoint('TOP', panel.Text, 'BOTTOM', 0, -6)
	end
	panel.summary = summary
	panel.which = which
	StylePanel(panel, which)
	panel.Text:FontTemplate(E.Libs.LSM:Fetch('font', options.font), options.fontSize, options.fontOutline)
	panel.Status:FontTemplate(E.Libs.LSM:Fetch('font', options.font), options.fontSize, options.fontOutline)
	local iconSize = math.max(12, options.fontSize + 3)
	local text = {
		Count(icons.enchants, summary.missingEnchants, db.warningIndicator.missingEnchant, iconSize),
		Count(icons.sockets, summary.emptySockets, db.warningIndicator.emptySocket, iconSize),
	}
	if which == 'Character' then text[#text + 1] = Count(icons.durability, summary.lowDurability, true, iconSize) end
	local status = {}
	if summary.pending > 0 then status[#status + 1] = string.format(L["Loading: %d"], summary.pending) end
	if summary.unknown > 0 then status[#status + 1] = string.format(L["Unknown: %d"], summary.unknown) end
	panel.Text:SetText(table.concat(text, '   '))
	panel.Status:SetText(table.concat(status, ' | '))
	panel.Status:SetTextColor(1, 0.82, 0.4)
	panel.Status:SetShown(#status > 0)
	local rowHeight, statusHeight = iconSize + 2, options.fontSize + 2
	panel.Text:SetHeight(rowHeight)
	panel.Status:SetHeight(statusHeight)
	local width = math.max(128, panel.Text:GetStringWidth() + 20, #status > 0 and panel.Status:GetStringWidth() + 20 or 0)
	panel:Size(width, 16 + rowHeight + (#status > 0 and 6 + statusHeight or 0))
	PositionPanel(panel, frame, which, options)
	panel.Text:SetTextColor(1, 1, 1)
	panel:Show()
	if GameTooltip:GetOwner() == panel then ShowTooltip(panel) end
end
