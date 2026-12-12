local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

function module:CanUseScrollStats(pane)
	local scrollBox = pane and pane.ScrollBox
	return not not (pane and type(pane.UpdateStats) == 'function' and scrollBox
		and type(scrollBox.ForEachFrame) == 'function' and type(scrollBox.Update) == 'function')
end

function module:StatsSupportsLayout()
	if WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE then return false end
	local pane = self:GetActiveStatsPane()
	if not pane or self:CanUseScrollStats(pane) then return false end
	local pool = pane.statsFramePool
	return not not (pool and type(pool.EnumerateActive) == 'function' and type(PAPERDOLL_STATCATEGORIES) == 'table')
end

function module:SetupScrollStats(pane)
	if not self:CanUseScrollStats(pane) then return end
	local function NativeUpdate()
		if module.StatsApplying or not module.Initialized then return end
		module:RefreshStats(true)
	end
	if not self:IsHooked(pane, 'UpdateStats') then
		self:SecureHook(pane, 'UpdateStats', NativeUpdate)
	end
	if type(pane.HideElements) == 'function' and not self:IsHooked(pane, 'HideElements') then
		self:SecureHook(pane, 'HideElements', NativeUpdate)
	end
	local scrollBox = pane.ScrollBox
	if not self:IsHooked(scrollBox, 'Update') then
		self:SecureHook(scrollBox, 'Update', function()
			if module.StatsApplying or not module.Initialized then return end
			if InCombatLockdown() then module:RefreshStats(); return end
			module:ApplyScrollStats(pane)
		end)
	end
end

function module:ApplyScrollStats(pane)
	if not self:CanUseScrollStats(pane) or self:GetActiveStatsPane() ~= pane then return end
	local db = E.db.reforgedArmory.character.stats
	if not self.Initialized or not db.enable or not self:StatsCanChange(pane) then return end
	-- The native provider owns row visibility, order, size, and recycling. Only
	-- decorate initialized rows; never read their values or change their layout.
	pane.ScrollBox:ForEachFrame(function(frame)
		if not module:StatsCanChange(frame) then return end
		if frame.Title then
			module:StyleStatsRegion(frame.Title, 'header')
		else
			if frame.Label then module:StyleStatsRegion(frame.Label, 'label') end
			if frame.Value then module:StyleStatsRegion(frame.Value, 'value') end
		end
	end)
end

function module:RestoreScrollStats(pane)
	if pane and not self:StatsCanChange(pane) then return false end
	self:RestoreStatsFonts()
	return true
end
