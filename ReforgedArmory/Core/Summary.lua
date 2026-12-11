local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local GetLink = GetInventoryItemLink

function module:CachePlayerSlot(slot, link, data)
    self.PlayerAuditCache = self.PlayerAuditCache or {}
    self.PlayerAuditCache[slot] = link and { link = link, data = data } or nil
    self:QueueSummaryRefresh()
end

function module:QueueSummaryRefresh()
    if not self.Initialized or not self.Broker or not E.db.reforgedArmory.datatext.enable or self.SummaryTimer then return end
    self.SummaryTimer = E:Delay(0.1, function()
        module.SummaryTimer = nil
        module:RefreshPlayerSummary()
    end)
end

function module:RefreshPlayerSummary()
    if not self.Initialized or not self.Broker or not E.db.reforgedArmory.datatext.enable then return end
    local cache = self.PlayerAuditCache or {}
    self.PlayerAuditCache = cache
    local summary = { equipped = 0, missingEnchants = 0, emptySockets = 0, lowDurability = 0,
        unknown = 0, pending = 0, excluded = 0, entries = {}, levels = {} }
    local options = E.db.reforgedArmory.datatext
    local slots = self:GetWarningSlotValues()
    for slot = 1, 18 do
        if slots[slot] then
            local link = GetLink('player', slot)
            local entry = cache[slot]
            if link then
                summary.equipped = summary.equipped + 1
                if not entry or entry.link ~= link or not entry.data then
                    local data = self:GetGearSlotInfo('player', slot)
                    entry = { link = link, data = data ~= 'tooSoon' and data or nil }
                    cache[slot] = entry
                end
                local row = { slot = slot }
                summary.entries[#summary.entries + 1] = row
                if entry.data then
                    local warnings = self:EvaluateWarnings('Character', slot, entry.data, 'player', link)
                    row.warnings = warnings
                    summary.levels[slot] = entry.data.itemLevel
                    summary.missingEnchants = summary.missingEnchants + (warnings.missingEnchant and 1 or 0)
                    summary.emptySockets = summary.emptySockets + warnings.emptySockets
                    summary.unknown = summary.unknown + (warnings.unknown and 1 or 0)
                    summary.excluded = summary.excluded + (warnings.excluded and 1 or 0)
                else
                    row.pending = true
                    summary.pending = summary.pending + 1
                end
                local current, maximum = GetInventoryItemDurability(slot)
                if current and maximum and maximum > 0 then
                    local percent = current / maximum * 100
                    summary.durability = math.min(summary.durability or 100, percent)
                    if percent <= options.lowDurability then
                        row.lowDurability = true
                        summary.lowDurability = summary.lowDurability + 1
                    end
                end
            else
                cache[slot] = nil
                if GetInventoryItemTexture('player', slot) then
                    cache[slot] = { pending = true }
                    summary.pending = summary.pending + 1
                    summary.entries[#summary.entries + 1] = { slot = slot, pending = true }
                end
            end
        end
    end
    local _, equipped = E:GetPlayerItemLevel()
    summary.itemLevel = equipped or E:CalculateAverageItemLevel(summary.levels, 'player')
    summary.issues = summary.missingEnchants + summary.emptySockets + summary.lowDurability
    self.PlayerSummary = summary
    self:UpdateBrokerText()
    if summary.pending > 0 and (self.SummaryRetries or 0) < 5 and not self.SummaryRetryTimer then
        self.SummaryRetries = (self.SummaryRetries or 0) + 1
        self.SummaryRetryTimer = E:Delay(0.3 * self.SummaryRetries, function()
            module.SummaryRetryTimer = nil
            module:QueueSummaryRefresh()
        end)
    end
end

function module:RefreshSummaryOptions()
    if self.SummaryTimer then self:CancelTimer(self.SummaryTimer); self.SummaryTimer = nil end
    if self.SummaryRetryTimer then self:CancelTimer(self.SummaryRetryTimer); self.SummaryRetryTimer = nil end
    self.SummaryRetries = 0
    if self.SummaryEvents then self.SummaryEvents:UnregisterAllEvents() end
    local active = self.Initialized and self.Broker ~= nil and E.db.reforgedArmory.datatext.enable
    if active and not self.SummaryActive then self.PlayerAuditCache = {} end
    self.SummaryActive = not not active
    self:UpdateBrokerText()
    if not active then return end
    if not self.SummaryEvents then
        self.SummaryEvents = CreateFrame('Frame')
        self.SummaryEvents:SetScript('OnEvent', function(_, event, itemID, success)
            if event == 'PLAYER_LEVEL_UP' or event == 'PLAYER_AVG_ITEM_LEVEL_UPDATE' then module.PlayerAuditCache = {} end
            if event == 'GET_ITEM_INFO_RECEIVED' then
                if success == false then return end
                if not module.PlayerSummary or module.PlayerSummary.pending == 0 then return end
                local pending
                for _, entry in pairs(module.PlayerAuditCache or {}) do
                    if not entry.data and (not entry.link or tonumber(entry.link:match('item:(%d+)')) == itemID) then pending = true; break end
                end
                if not pending then return end
            end
            module.SummaryRetries = 0
            module:QueueSummaryRefresh()
        end)
    end
    for _, event in ipairs({ 'PLAYER_EQUIPMENT_CHANGED', 'UPDATE_INVENTORY_DURABILITY',
        'SKILL_LINES_CHANGED', 'PLAYER_LEVEL_UP', 'PLAYER_AVG_ITEM_LEVEL_UPDATE', 'GET_ITEM_INFO_RECEIVED' }) do
        self.SummaryEvents:RegisterEvent(event)
    end
    self:QueueSummaryRefresh()
end

function module:DisableSummary()
    if self.SummaryEvents then self.SummaryEvents:UnregisterAllEvents() end
    self.SummaryTimer, self.SummaryRetryTimer = nil, nil
    self.SummaryActive = false
    self:UpdateBrokerText()
end
