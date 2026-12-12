local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

function module:CanUsePooledStats(pane)
	local pool = pane and pane.statsFramePool
	return not not (WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE and pane and pane == CharacterStatsPane
		and pool and type(pool.EnumerateActive) == 'function'
		and type(PaperDollFrame_UpdateStats) == 'function' and type(PAPERDOLL_STATCATEGORIES) == 'table')
end

function module:SetupPooledStatsHooks()
	local function NativeUpdate()
		if module.StatsApplying or not module.Initialized then return end
		module:RefreshStats(true)
	end
	-- The outer update also catches native switches between pooled and ScrollBox panes.
	for _, name in ipairs({ 'PaperDollFrame_UpdateStats', 'PaperDollFrame_UpdateStatsInternal' }) do
		if type(_G[name]) == 'function' and not self:IsHooked(name) then self:SecureHook(name, NativeUpdate) end
	end
end

function module:ApplyPooledStats(pane)
	if not self:CanUsePooledStats(pane) or not self:StatsCanChange(pane) then return end
	if not self.Initialized or not E.db.reforgedArmory.character.stats.enable then return end
	-- Enumerate only: Blizzard owns pool acquisition/release, visibility, and layout.
	for frame in pane.statsFramePool:EnumerateActive() do
		if self:StatsCanChange(frame) and frame:IsShown() then
			if frame.Label then self:StyleStatsRegion(frame.Label, 'label') end
			if frame.Value then self:StyleStatsRegion(frame.Value, 'value') end
		end
	end
	for _, category in ipairs(PAPERDOLL_STATCATEGORIES) do
		local header = pane[category.categoryFrame]
		if header and self:StatsCanChange(header) and header:IsShown() and header.Title then
			self:StyleStatsRegion(header.Title, 'header')
		end
	end
end
