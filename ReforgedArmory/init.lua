local AddOnName, Engine = ...
local E, module = Engine.Runtime, Engine.module
local IsLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded

function module:Print(...)
    local values = {}
    for index = 1, select('#', ...) do values[index] = tostring(select(index, ...)) end
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(module.Title .. ' ' .. module.Version .. ': ' .. table.concat(values, ' ')) end
end

function module:Clamp(value, minimum, maximum)
    return math.min(maximum, math.max(value, minimum))
end

function module:UpdateOptions(unit, force)
    if not self.Initialized then return end
    self:RefreshSummaryOptions()
    local function Update(which)
        module:UpdateInspectPageFonts(which, force)
        local callback = which == 'Character' and module.PaperDollFrame_SetLevel or module.InspectPaperDollFrame_SetLevel
        if callback then callback() end
    end
    if unit then Update(unit) else Update('Character'); Update('Inspect') end
    if not unit or unit == 'Character' then self:RefreshStats() end
end

function module:BindDatabase()
    E.db.reforgedArmory = self.Database.profile
    E.global.reforgedArmory = self.Database.global
	for _, which in ipairs({ 'character', 'inspect' }) do
		self:NormalizeEquipmentSummaryOptions(E.db.reforgedArmory[which].summary)
	end
end

function module:ResetSection(which, section)
    if which ~= 'character' and which ~= 'inspect' then return end
    if section ~= 'enchant' and section ~= 'gems' and section ~= 'summary' then return end
    E.db.reforgedArmory[which][section] = CopyTable(Engine.ProfileDefaults.reforgedArmory[which][section])
    self:UpdateOptions(which == 'character' and 'Character' or 'Inspect', true)
    Engine.NotifyOptionsChanged()
end

function module:OnProfileChanged()
    self:BindDatabase()
    if self.Initialized then
        self:ToggleItemLevelInfo()
        self:UpdateOptions(nil, true)
        if Engine.RefreshStatsOptions then Engine.RefreshStatsOptions() end
        Engine.NotifyOptionsChanged()
    end
end

function module:OnInitialize()
    self.Database = LibStub('AceDB-3.0'):New('ReforgedArmoryDB', {
        profile = Engine.ProfileDefaults.reforgedArmory or {},
        global = Engine.GlobalDefaults.reforgedArmory or {},
    }, true)
    self:BindDatabase()
    self.Database.RegisterCallback(self, 'OnProfileChanged', 'OnProfileChanged')
    self.Database.RegisterCallback(self, 'OnProfileCopied', 'OnProfileChanged')
    self.Database.RegisterCallback(self, 'OnProfileReset', 'OnProfileChanged')
    Engine.RefreshElvUI()
    self:TryRegisterBroker()
    if Engine.RegisterOptions then Engine.RegisterOptions() end
end

local function HookIfPresent(name, callback)
    if type(_G[name]) == 'function' and not module:IsHooked(name) then module:SecureHook(name, callback) end
end

function module:SetupInspectHooks()
    if not _G.InspectFrame then return end
    self:SetupInspectPageInfo()
    HookIfPresent('InspectPaperDollFrame_SetLevel', self.InspectPaperDollFrame_SetLevel)
    if not self:IsHooked(_G.InspectFrame, 'OnShow') then
        self:SecureHookScript(_G.InspectFrame, 'OnShow', self.InspectFrame_OnShow)
    end
end

function module:ADDON_LOADED(_, name)
    self:TryRegisterBroker()
    if self.Initialized then self:RefreshStats() end
    if name == 'Blizzard_InspectUI' and self.Initialized then self:SetupInspectHooks() end
end

function module.GameTooltip_OnTooltipSetItem(tooltip)
    if not module.Initialized or not tooltip or tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local owner = tooltip:GetOwner()
    local name = owner and owner.GetName and owner:GetName()
    local which = name and (name:match('Character') or name:match('Inspect'))
    if not which then return end
    local options = E.db.reforgedArmory[which:lower()].enchant.enchantID
    if not options.enable then return end
    local getItem = TooltipUtil and TooltipUtil.GetDisplayedItem or tooltip.GetItem
    local _, link
    if getItem then _, link = getItem(tooltip) end
    if not link then return end
    local enchant = tonumber(link:match('item:%d+:(%d+):'))
    if not enchant or enchant == 0 or options.missingOnly and E.Libs.GetEnchantList.GetEnchant(enchant) then return end
    tooltip:AddLine(string.format('|cFFCA3C3C%s:|r %s', Engine.L['Enchant ID'], enchant))
end

function module:UpdateElvUIConflict()
    local actual = Engine.ElvUI
    local info = actual and actual.db and actual.db.general and actual.db.general.itemLevel
    self.ElvUIConflicts = self.ElvUIConflicts or {}
    local changed
    for which, key in pairs({ character = 'displayCharacterInfo', inspect = 'displayInspectInfo' }) do
        local previous = self.ElvUIConflicts[which]
        local enabled = self.Initialized and E.db.reforgedArmory[which].enable
        if previous and (not enabled or previous.options ~= info) then
            if previous.options[key] == false then previous.options[key] = previous.value; changed = true end
            self.ElvUIConflicts[which] = nil
        end
        if info and enabled and info[key] then
            self.ElvUIConflicts[which] = { options = info, value = info[key] }
            info[key], changed = false, true
            self:Print(Engine.L['ElvUI item information disabled to prevent overlapping displays.'])
        end
    end
    local misc = actual and (actual.Misc or actual.GetModule and actual:GetModule('Misc', true))
    if changed and misc and misc.ToggleItemLevelInfo then misc:ToggleItemLevelInfo() end
end

function module:Initialize()
    if self.Initialized then return end
    Engine.RefreshElvUI()
    self.Initialized = true
    self:RegisterEvent('ADDON_LOADED')
    self:UpdateElvUIConflict()
    self:SecureHook(self, 'ToggleItemLevelInfo', function() module:UpdateElvUIConflict() end)
    local actual = Engine.ElvUI
    if actual and type(actual.UpdateDB) == 'function' then
        self:SecureHook(actual, 'UpdateDB', function()
            Engine.RefreshElvUI()
            module:UpdateElvUIConflict()
        end)
    end
    self:ToggleItemLevelInfo(true)
    if _G.InspectFrame or IsLoaded('Blizzard_InspectUI') then self:SetupInspectHooks() end
    self:UpdateOptions(nil, true)
    self:TryRegisterBroker()
    self:RefreshSummaryOptions()
    HookIfPresent('PaperDollFrame_SetLevel', self.PaperDollFrame_SetLevel)
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        if not self.TooltipPostCallRegistered then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, self.GameTooltip_OnTooltipSetItem)
            self.TooltipPostCallRegistered = true
        end
    elseif _G.GameTooltip and _G.GameTooltip:HasScript('OnTooltipSetItem') then
        self:SecureHookScript(_G.GameTooltip, 'OnTooltipSetItem', self.GameTooltip_OnTooltipSetItem)
    end
end

function module:OnDisable()
    self.Initialized = false
    self:RefreshStats()
    self:UnregisterAllEvents()
    self:UnhookAll()
    self.StatsHooksReady = nil
    self.StatsScrollHooks = nil
    self:CancelAllTimers()
    self:DisableSummary()
    self:ClearPageInfo(_G.CharacterFrame, 'Character')
    self:ClearPageInfo(_G.InspectFrame, 'Inspect')
    self:RestoreCharacterLayout()
    self:RestoreLevelText('Character')
    self:RestoreLevelText('Inspect')
    self:UpdateElvUIConflict()
end

function module:OnEnable()
    Engine.RefreshElvUI()
    local actual = Engine.ElvUI
    if actual and not actual.Initialized and actual.Libs and actual.Libs.EP then
        actual.Libs.EP:HookInitialize(self, self.Initialize)
    else
        self:Initialize()
    end
end
