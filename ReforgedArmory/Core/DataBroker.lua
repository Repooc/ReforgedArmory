local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L

local function Color(text, color)
    return E.db.reforgedArmory.datatext.useColors and ('|cff'..color..text..'|r') or text
end

function module:UpdateBrokerText()
    if not self.Broker then return end
    local options, summary = E.db.reforgedArmory.datatext, self.PlayerSummary
    if not self.Initialized or not options.enable then self.Broker.text = L["Disabled"]; return end
    if not summary then self.Broker.text = L["Loading equipment"]; return end
    local text = {}
    if options.showItemLevel then text[#text+1] = string.format(L["%s ilvl"], summary.itemLevel or '--') end
    if options.showIssues then
        local status, color
        if summary.equipped == 0 and summary.pending == 0 then
            status, color = L["No Equipment"], 'aaaaaa'
        elseif summary.issues > 0 then
            status = summary.issues == 1 and L["1 issue"] or string.format(L["%d issues"], summary.issues)
            color = 'ff6666'
        elseif summary.pending > 0 or summary.unknown > 0 then
            status, color = L["Unchecked"], 'ffd166'
        else
            status, color = L["Ready"], '66dd99'
        end
        text[#text+1] = Color(status, color)
        if summary.issues > 0 and (summary.pending > 0 or summary.unknown > 0) then text[#text+1] = Color('?', 'ffd166') end
    end
    if options.showDurability and summary.durability then
        text[#text+1] = Color(math.floor(summary.durability + 0.5)..'%', summary.durability <= options.lowDurability and 'ff6666' or '66dd99')
    end
    self.Broker.text = #text > 0 and table.concat(text, ' | ') or L["Armory"]
end

function module:ShowSummaryTooltip(tooltip)
    if not self.Initialized or not E.db.reforgedArmory.datatext.enable then tooltip:AddLine(L["Disabled"]); return end
    if not self.PlayerSummary then self:RefreshPlayerSummary() end
    local summary = self.PlayerSummary
    tooltip:AddLine(self.CleanTitle, 0.3, 1, 0.7)
    if not summary then tooltip:AddLine(L["Loading equipment"]); return end
    tooltip:AddDoubleLine(L["Equipped Item Level"], tostring(summary.itemLevel or '--'), 1,1,1, 1,1,1)
    local warnings = E.db.reforgedArmory.character.warningIndicator
    for _, pair in ipairs({ { L["Missing Enchants"], warnings.missingEnchant and summary.missingEnchants or L["Disabled"] },
        { L["Empty Sockets"], warnings.emptySocket and summary.emptySockets or L["Disabled"] },
        { L["Low Durability"], summary.lowDurability }, { L["Unknown Eligibility"], summary.unknown },
        { L["Loading Items"], summary.pending }, { L["Excluded Slots"], summary.excluded } }) do
        tooltip:AddDoubleLine(pair[1], tostring(pair[2]), 0.8,0.8,0.8, 1,1,1)
    end
    tooltip:AddLine(' ')
    for _, entry in ipairs(summary.entries) do
        local reasons, warnings = {}, entry.warnings
        if entry.pending then reasons[#reasons+1] = L["Loading equipment"] end
        if warnings then
            if warnings.missingEnchant then reasons[#reasons+1] = L["Not Enchanted"] end
            if warnings.emptySockets > 0 then reasons[#reasons+1] = string.format(L["%d empty sockets"], warnings.emptySockets) end
            if warnings.unknown then reasons[#reasons+1] = L["Unknown Eligibility"] end
        end
        if entry.lowDurability then reasons[#reasons+1] = L["Low Durability"] end
        if #reasons > 0 then tooltip:AddDoubleLine(self:GetEquipmentSlotLabel(entry.slot), table.concat(reasons, ', '), 1,1,1, 1,0.75,0.35) end
    end
    tooltip:AddLine(' ')
    tooltip:AddLine(L["Summary follows Character warning settings."], 0.7,0.7,0.7)
    tooltip:AddLine(L["Left-click: Character. Right-click: ReforgedArmory options."], 0.7,0.7,0.7)
end

function module:TryRegisterBroker()
    if self.Broker then return end
    local broker = LibStub('LibDataBroker-1.1', true)
    if not broker then return end
    self.Broker = broker:NewDataObject('ReforgedArmory', {
        type = 'data source', label = 'ReforgedArmory', text = L["Loading equipment"],
        icon = [[Interface\AddOns\ReforgedArmory\Logo]],
        OnTooltipShow = function(tooltip) module:ShowSummaryTooltip(tooltip) end,
        OnClick = function(_, button)
            if button == 'RightButton' then Engine.OpenOptions('datatext')
            elseif ToggleCharacter then ToggleCharacter('PaperDollFrame') end
        end,
    })
    if self.Broker then
        self:RefreshSummaryOptions()
        if Engine.AttachDataTextOptions then Engine.AttachDataTextOptions() end
    end
end
