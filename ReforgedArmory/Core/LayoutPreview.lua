local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local gemTexture = [[Interface\Icons\INV_Misc_Gem_Ruby_01]]
local socketTexture = [[Interface\ItemSocketingFrame\UI-EmptySocket-Red]]

function module:IsLayoutPreview(which)
	return self.LayoutPreview and self.LayoutPreview[which] or false
end

function module:SetLayoutPreview(which, enabled)
	local frame = _G[which..'Frame']
	if enabled then
		local name = which == 'Character' and L["Character"] or L["Inspect"]
		if not self.Initialized or not E.db.reforgedArmory[string.lower(which)].enable then
			self:Print(string.format(L["Enable the %s overlay before starting layout preview."], name))
			return
		end
		if not frame or not frame:IsShown() then
			self:Print(string.format(L["Open the %s window before starting layout preview."], name))
			return
		end
	end
	if not frame or not frame.ReforgedArmory then return end
	self.LayoutPreview = self.LayoutPreview or {}
	self.LayoutPreview[which] = nil
	self:ClearPageInfo(frame, which)
	self.LayoutPreview[which] = enabled or nil
	self:UpdatePageInfo(frame, which)
	E.Libs.AceConfigRegistry:NotifyChange(Engine.Name)
end

function module:ClearLayoutPreview(frame, which)
	local active = self:IsLayoutPreview(which)
	if self.LayoutPreview then self.LayoutPreview[which] = nil end
	local label = frame.ReforgedArmory.LayoutPreviewLabel
	if label then label:Hide() end
	if active then E.Libs.AceConfigRegistry:NotifyChange(Engine.Name) end
end

function module:RenderLayoutPreview(frame, which)
	if not frame or not frame.ReforgedArmory or not self:IsLayoutPreview(which) then return false end
	self:CancelPageWork(frame)
	self:HideEquipmentSummary(frame)
	local db = E.db.reforgedArmory[string.lower(which)]
	local levels = {}
	for slotName, info in pairs(Engine.GearList) do
		local slot = _G[which..slotName]
		if slot and slot.ReforgedArmory and not info.ignored then
			local id = info.slotID
			local missing = id == 5 or id == 16
			local sockets = id == 5 and 2 or 0
			local excluded = db.warningIndicator.excludedSlots[id]
			local data = {
				preview = true, itemLevel = 250 + id, itemQualityColors = { r = 0.64, g = 0.21, b = 0.93 },
				enchantText = missing and '' or L["Sample enchant with a long name"],
				gems = id == 5 and { gemTexture, socketTexture, socketTexture } or { gemTexture },
				durability = { current = id == 5 and 12 or 80, max = 100, percent = id == 5 and 12 or 80 },
				previewWarnings = {
					missingEnchant = not excluded and db.warningIndicator.missingEnchant and missing or false,
					emptySockets = not excluded and db.warningIndicator.emptySocket and sockets or 0,
					unknown = false, excluded = not not excluded,
				},
			}
			self:UpdatePageStrings(id, levels, slot, data, which)
		end
	end

	local average = frame.ReforgedArmory.AvgItemLevel
	if average then
		average.Text:SetText('264')
		local color = db.avgItemLevel.text.color
		average.Text:SetTextColor(color.r, color.g, color.b)
		average:SetShown(db.avgItemLevel.enable)
	end
	local label = frame.ReforgedArmory.LayoutPreviewLabel
	if not label then
		local parent = which == 'Character' and PaperDollFrame or InspectPaperDollFrame
		label = Engine.CreateFontString(parent or frame, nil, 'OVERLAY')
		frame.ReforgedArmory.LayoutPreviewLabel = label
		label:SetPoint('TOP', parent or frame, 'TOP', 0, -44)
		label:FontTemplate(nil, 12, 'OUTLINE')
		label:SetTextColor(1, 0.82, 0)
		label:SetText(L["Layout Preview - Sample Data"])
	end
	label:Show()
	return true
end
