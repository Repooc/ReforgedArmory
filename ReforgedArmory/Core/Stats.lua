local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local rows = setmetatable({}, { __mode = 'k' })
local originals = setmetatable({}, { __mode = 'k' })
local fonts = setmetatable({}, { __mode = 'k' })

local labels = {
	STRENGTH = 'SPELL_STAT1_NAME', AGILITY = 'SPELL_STAT2_NAME', STAMINA = 'SPELL_STAT3_NAME',
	INTELLECT = 'SPELL_STAT4_NAME', SPIRIT = 'SPELL_STAT5_NAME', ARMOR = 'ARMOR',
	CRITCHANCE = 'STAT_CRITICAL_STRIKE', HASTE = 'STAT_HASTE', MASTERY = 'STAT_MASTERY',
	VERSATILITY = 'STAT_VERSATILITY', LIFESTEAL = 'STAT_LIFESTEAL', AVOIDANCE = 'STAT_AVOIDANCE',
	SPEED = 'STAT_SPEED', DODGE = 'DODGE', PARRY = 'PARRY', BLOCK = 'BLOCK',
	STAGGER = 'STAT_STAGGER', MANAREGEN = 'MANA_REGEN',
}

local function Accessible(value)
	return not issecretvalue or not issecretvalue(value)
end

local function Settings()
	return E.db.reforgedArmory.character.stats
end

function module:GetActiveStatsPane()
	if CharacterFrame and CharacterFrame.GetStatsPane then return CharacterFrame:GetStatsPane() end
	if CharacterStatsPane then return CharacterStatsPane end
	if self:CanUseFixedStats(PaperDollFrame) then return PaperDollFrame end
end

function module:StatsCanChange(frame)
	if not frame or InCombatLockdown() then return false end
	if frame.IsForbidden and frame:IsForbidden() then return false end
	if frame.IsProtected and frame:IsProtected() then return false end
	if frame.IsAnchoringRestricted and frame:IsAnchoringRestricted() then return false end
	return true
end

function module:IsStatsSupported()
	local pane = self:GetActiveStatsPane()
	if WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE then
		return self:CanUseClassicStats(pane) or self:CanUseFixedStats(pane)
			or self:CanUsePooledStats(pane) or self:CanUseScrollStats(pane)
	end
	if self.CanUseScrollStats and self:CanUseScrollStats(pane) then return true end
	return pane == CharacterStatsPane and pane and pane.statsFramePool
		and type(pane.statsFramePool.EnumerateActive) == 'function'
		and type(PaperDollFrame_UpdateStats) == 'function' and type(PAPERDOLL_STATCATEGORIES) == 'table'
		and type(PAPERDOLL_STATINFO) == 'table' or false
end

function module:StatsSupportsHeaders()
	return self:IsStatsSupported() and not self:CanUseFixedStats(self:GetActiveStatsPane())
end

function module:GetStatsCatalog()
	local catalog = {}
	if not self:IsStatsSupported() or not self:StatsSupportsLayout() then return catalog end
	for _, category in ipairs(PAPERDOLL_STATCATEGORIES or {}) do
		local header = CharacterStatsPane and CharacterStatsPane[category.categoryFrame]
		local title = category.categoryName or (header and header.Title and header.Title:GetText())
		if not Accessible(title) then title = nil end
		local entry = { key = category.categoryFrame, label = title or category.categoryFrame, stats = {} }
		for _, stat in ipairs(category.stats or {}) do
			if type(stat.stat) == 'string' and PAPERDOLL_STATINFO[stat.stat] then
				entry.stats[#entry.stats + 1] = { key = stat.stat, label = _G[labels[stat.stat] or stat.stat] or _G[stat.stat] or stat.stat }
			end
		end
		catalog[#catalog + 1] = entry
	end
	return catalog
end

function module:GetStatsCategoryOptions(key)
	local categories = Settings().categories
	if not categories[key] then
		local order = 1
		for index, category in ipairs(self:GetStatsCatalog()) do if category.key == key then order = index; break end end
		categories[key] = { hidden = false, collapsed = false, order = order, stats = {} }
	end
	return categories[key]
end

function module:GetStatsRowOptions(category, key)
	local options = self:GetStatsCategoryOptions(category).stats
	if not options[key] then
		local order = 1
		for _, entry in ipairs(self:GetStatsCatalog()) do
			if entry.key == category then
				for index, stat in ipairs(entry.stats) do if stat.key == key then order = index; break end end
			end
		end
		options[key] = { hidden = false, order = order }
	end
	return options[key]
end

local function Ordered(entries, get)
	local result = {}
	for index, entry in ipairs(entries) do result[index] = { entry = entry, index = index, order = get(entry).order } end
	table.sort(result, function(a, b) return a.order == b.order and a.index < b.index or a.order < b.order end)
	return result
end

function module:MoveStatsEntry(categoryKey, statKey, delta)
	local catalog = self:GetStatsCatalog()
	local entries, get = catalog, function(entry) return self:GetStatsCategoryOptions(entry.key) end
	if statKey then
		for _, category in ipairs(catalog) do if category.key == categoryKey then entries = category.stats; break end end
		get = function(entry) return self:GetStatsRowOptions(categoryKey, entry.key) end
	end
	local ordered = Ordered(entries, get)
	local key = statKey or categoryKey
	for index, item in ipairs(ordered) do
		if item.entry.key == key then
			local target = math.max(1, math.min(#ordered, index + delta))
			ordered[index], ordered[target] = ordered[target], ordered[index]
			break
		end
	end
	for index, item in ipairs(ordered) do get(item.entry).order = index end
	self:RefreshStats()
end

function module:StyleStatsFont(region, font, size, flags)
	if not region or not self:StatsCanChange(region) then return end
	if not fonts[region] then
		local font, size, flags = region:GetFont()
		fonts[region] = { font = font, size = size, flags = flags,
			shadow = region.GetShadowColor and { region:GetShadowColor() },
			offset = region.GetShadowOffset and { region:GetShadowOffset() } }
	end
	Engine.ApplyFont(region, E.Libs.LSM:Fetch('font', font), size, flags)
end

function module:StyleStatsRegion(region, kind)
	local db = Settings()
	self:StyleStatsFont(region, db[kind..'Font'], db[kind..'Size'], db.fontOutline)
end

function module:RestoreStatsFonts(selected)
	for region, state in pairs(fonts) do
		if (not selected or selected[region]) and self:StatsCanChange(region) then
			region:SetFont(state.font, state.size, state.flags)
			if state.shadow then region:SetShadowColor(unpack(state.shadow)) end
			if state.offset then region:SetShadowOffset(unpack(state.offset)) end
			fonts[region] = nil
		end
	end
end

local function Snapshot(frame)
	local shown = frame:IsShown()
	if not Accessible(shown) then return end
	local height = frame:GetHeight()
	if not Accessible(height) then return end
	local state = { shown = shown, height = height, points = {} }
	for index = 1, frame:GetNumPoints() do
		local point = { frame:GetPoint(index) }
		for _, value in pairs(point) do if not Accessible(value) then return end end
		state.points[index] = point
	end
	return state
end

local function Restore(frame, state, visibility)
	if state.nativePending or not module:StatsCanChange(frame) then return false end
	frame:ClearAllPoints()
	for _, point in ipairs(state.points) do frame:SetPoint(unpack(point)) end
	frame:SetHeight(state.height)
	if visibility then frame:SetShown(state.shown) end
	return true
end

local function DetachLayout()
	for frame, state in pairs(originals) do
		if state.nativePending then
			local snapshot = module:StatsCanChange(frame) and Snapshot(frame)
			if snapshot then snapshot.height = state.height; originals[frame] = snapshot end
		end
	end
	-- Detach the whole graph before reconnecting any rows in a different order.
	for frame, state in pairs(originals) do
		if state.nativePending or not module:StatsCanChange(frame) then return false end
	end
	for frame in pairs(originals) do frame:ClearAllPoints() end
	return true
end

local function CaptureRecovery()
	for frame, state in pairs(originals) do
		local snapshot = module:StatsCanChange(frame) and Snapshot(frame)
		if snapshot then
			snapshot.height = state.height
			originals[frame] = snapshot
		else
			state.nativePending = true
		end
	end
end

function module:RestoreStatsLayout()
	self:HideStatsControls()
	self:RestoreStatsItemLevel()
	local active
	local pool = CharacterStatsPane and CharacterStatsPane.statsFramePool
	if pool and pool.EnumerateActive then
		active = {}
		for frame in pool:EnumerateActive() do active[frame] = true end
	end
	if not DetachLayout() then self:RestoreStatsFonts(); return end
	for frame, state in pairs(originals) do
		if Restore(frame, state, not active or active[frame] or frame.Title ~= nil) then originals[frame] = nil end
	end
	self:RestoreStatsRegions()
	self:RestoreStatsFonts()
end

function module:SetupStatsHooks()
	if self.StatsHooksReady or not self:IsStatsSupported() then return end
	self.StatsHooksReady = true
	if self:CanUsePooledStats(self:GetActiveStatsPane()) then
		self:SetupPooledStatsHooks()
		return
	end
	if self:CanUseFixedStats(self:GetActiveStatsPane()) then
		self:SetupFixedStatsHooks()
		return
	end
	if self:CanUseClassicStats(self:GetActiveStatsPane()) then
		self:SetupClassicStatsHooks()
		return
	end
	for key, info in pairs(PAPERDOLL_STATINFO or {}) do
		if type(info.updateFunc) == 'function' then
			local stat = key
			self:SecureHook(info, 'updateFunc', function(frame, unit)
				if unit == 'player' then rows[frame] = stat end
			end)
		end
	end
	if type(PaperDollFrame_UpdateStats) == 'function' then
		self:SecureHook('PaperDollFrame_UpdateStats', function() module:RefreshStats(true) end)
	end
end

local function Defer(nativeUpdate)
	module.StatsNeedsNativeSnapshot = module.StatsNeedsNativeSnapshot or nativeUpdate
	if not module.StatsCombatFrame then
		module.StatsCombatFrame = CreateFrame('Frame')
		module.StatsCombatFrame:SetScript('OnEvent', function(frame)
			frame:UnregisterEvent('PLAYER_REGEN_ENABLED')
			module:RefreshStats()
		end)
	end
	module.StatsCombatFrame:RegisterEvent('PLAYER_REGEN_ENABLED')
end

local function RefreshStats(self, nativeUpdate)
	if InCombatLockdown() then Defer(nativeUpdate); return end
	self:HideStatsControls()
	nativeUpdate = nativeUpdate or self.StatsNeedsNativeSnapshot
	self.StatsNeedsNativeSnapshot = nil
	if not self.Initialized then
		if nativeUpdate then CaptureRecovery() end
		self:RestoreStatsLayout()
		return
	end
	self:SetupStatsHooks()
	local pane = self:GetActiveStatsPane()
	if self.SetupScrollStats then self:SetupScrollStats(pane) end
	if not Settings().enable or not self:IsStatsSupported() then
		if nativeUpdate then CaptureRecovery() end
		self:RestoreStatsLayout()
		return
	end
	if not self:StatsCanChange(pane) then return end
	if self:CanUsePooledStats(pane) then
		self:SetupPooledStatsHooks()
		self:RestoreStatsLayout()
		self:ApplyPooledStats(pane)
		return
	end
	if self:CanUseFixedStats(pane) then
		self:RestoreStatsLayout()
		self:ApplyFixedStats(pane)
		return
	end
	if self:CanUseClassicStats(pane) then
		self:RestoreStatsLayout()
		self:ApplyClassicStats(pane)
		return
	end
	if self.CanUseScrollStats and self:CanUseScrollStats(pane) then
		self:RestoreStatsLayout()
		self:ApplyScrollStats(pane)
		return
	end
	self:ApplyStatsItemLevel()
	local active = {}
	for frame in pane.statsFramePool:EnumerateActive() do active[frame] = true end
	if nativeUpdate then
		for frame in pairs(originals) do
			if not active[frame] and not frame.Title and Restore(frame, originals[frame], false) then originals[frame] = nil end
		end
	else
		if not DetachLayout() then return end
		for frame, state in pairs(originals) do Restore(frame, state, active[frame] or frame.Title ~= nil) end
	end
	local catalog = self:GetStatsCatalog()
	local available, valid = {}, {}
	for frame in pairs(active) do
		if self:StatsCanChange(frame) and rows[frame] and frame.Label and frame.Value then
			if nativeUpdate or not originals[frame] then
				local previous = originals[frame]
				local snapshot = Snapshot(frame)
				if snapshot then
					if previous then snapshot.height = previous.height end
					originals[frame] = snapshot
					valid[frame] = true
				end
			else
				valid[frame] = true
			end
			local state = originals[frame]
			if valid[frame] and state and state.shown then available[rows[frame]] = frame end
		end
	end
	for _, category in ipairs(catalog) do
		local header = pane[category.key]
		if header and self:StatsCanChange(header) and (nativeUpdate or not originals[header]) then
			local previous = originals[header]
			local snapshot = Snapshot(header)
			if snapshot then
				if previous then snapshot.height = previous.height end
				originals[header] = snapshot
				valid[header] = true
			end
		elseif header and originals[header] and self:StatsCanChange(header) then
			valid[header] = true
		end
	end
	local first = catalog[1] and pane[catalog[1].key]
	local root = first and originals[first]
	local last
	local db = Settings()
	for _, item in ipairs(Ordered(catalog, function(entry) return self:GetStatsCategoryOptions(entry.key) end)) do
		local category = item.entry
		local header = pane[category.key]
		local options = self:GetStatsCategoryOptions(category.key)
		local visible = {}
		for _, row in ipairs(Ordered(category.stats, function(entry) return self:GetStatsRowOptions(category.key, entry.key) end)) do
			local frame = available[row.entry.key]
			if frame then
				local show = not options.hidden and not options.collapsed and not self:GetStatsRowOptions(category.key, row.entry.key).hidden
				frame:SetShown(show)
				if show then visible[#visible + 1] = frame end
			end
		end
		local state = header and valid[header] and originals[header]
		if state then
			local shown = not options.hidden and state.shown and (options.collapsed or #visible > 0)
			header:SetShown(shown)
			if shown then
				header:SetHeight(db.headerSize + db.headerPadding * 2)
				header:ClearAllPoints()
				if last then header:SetPoint('TOP', last, 'BOTTOM', 0, -db.categorySpacing)
				elseif root then for _, point in ipairs(root.points) do header:SetPoint(unpack(point)) end end
				self:StyleStatsRegion(header.Title, 'header')
				self:ApplyStatsHeader(header, category.key)
				last = header
				for _, frame in ipairs(visible) do
					frame:SetHeight(math.max(originals[frame].height, db.labelSize + 4, db.valueSize + 4))
					frame:ClearAllPoints()
					frame:SetPoint('TOP', last, 'BOTTOM', 0, -db.rowSpacing)
					self:StyleStatsRegion(frame.Label, 'label')
					self:StyleStatsRegion(frame.Value, 'value')
					self:ApplyStatsColumns(frame)
					last = frame
				end
			end
		end
	end
end

function module:RefreshStats(nativeUpdate)
	if self.StatsApplying then return end
	self.StatsApplying = true
	local ok, message = pcall(RefreshStats, self, nativeUpdate)
	self.StatsApplying = nil
	if not ok then error(message, 0) end
	if not self.Initialized or InCombatLockdown() then return end
	local supported = self:IsStatsSupported()
	local signature = table.concat({ tostring(supported), tostring(self:StatsSupportsLayout()),
		tostring(self:StatsSupportsHeaders()), tostring(self:HasStatsItemLevel()) }, ':')
	if self.StatsOptionsSignature ~= signature then
		self.StatsOptionsSignature = signature
		if Engine.RefreshStatsOptions then Engine.RefreshStatsOptions() end
		Engine.NotifyOptionsChanged()
	end
end

function module:ResetStats()
	E.db.reforgedArmory.character.stats = CopyTable(Engine.ProfileDefaults.reforgedArmory.character.stats)
	self:RefreshStats()
end
