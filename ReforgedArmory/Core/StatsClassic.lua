local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

function module:CanUseClassicStats(pane)
	local category = _G.CharacterStatsPaneCategory1
	return not not (WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE and pane and pane == CharacterStatsPane
		and not pane.statsFramePool and type(PAPERDOLL_STATCATEGORIES) == 'table'
		and type(PaperDollFrame_UpdateStatCategory) == 'function'
		and type(PaperDollFrame_UpdateStats) == 'function'
		and category and category.NameText and type(category.NameText.GetFont) == 'function')
end

function module:SetupClassicStatsHooks()
	self:SecureHook('PaperDollFrame_UpdateStats', function()
		if module.StatsApplying or not module.Initialized then return end
		module:RefreshStats(true)
	end)
	self:SecureHook('PaperDollFrame_UpdateStatCategory', function(category)
		if module.StatsApplying or not module.Initialized then return end
		local pane = module:GetActiveStatsPane()
		if InCombatLockdown() or not E.db.reforgedArmory.character.stats.enable
			or (pane and pane.unit and pane.unit ~= 'player') then
			module:RefreshStats(true)
			return
		end
		module:ApplyClassicStats(pane, category)
	end)
end

local function StyleCategory(category)
	if not category or not module:StatsCanChange(category) or not category:IsShown() then return end
	if category.NameText then module:StyleStatsRegion(category.NameText, 'header') end
	local name = category:GetName()
	local row = 1
	while name and _G[name..'Stat'..row] do
		local frame = _G[name..'Stat'..row]
		if module:StatsCanChange(frame) and frame:IsShown() then
			if frame.Label then module:StyleStatsRegion(frame.Label, 'label') end
			if frame.Value then module:StyleStatsRegion(frame.Value, 'value') end
		end
		row = row + 1
	end
end

function module:ApplyClassicStats(pane, category)
	if not self:CanUseClassicStats(pane) or not self:StatsCanChange(pane) then return end
	if not self.Initialized or not E.db.reforgedArmory.character.stats.enable then return end
	if pane.unit and pane.unit ~= 'player' then return end
	-- Classic owns category order, collapse persistence, row visibility, and values.
	-- Only style existing regions after Blizzard has populated its native rows.
	if category then StyleCategory(category); return end
	local index = 1
	while _G['CharacterStatsPaneCategory'..index] do
		StyleCategory(_G['CharacterStatsPaneCategory'..index])
		index = index + 1
	end
end
