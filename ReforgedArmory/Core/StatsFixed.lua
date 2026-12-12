local _, Engine = ...
local module, E = Engine.module, Engine.Runtime

local eraRows = {
	'CharacterArmorFrame', 'CharacterAttackFrame', 'CharacterAttackPowerFrame',
	'CharacterDamageFrame', 'CharacterRangedAttackFrame', 'CharacterRangedAttackPowerFrame',
	'CharacterRangedDamageFrame', 'CharacterDefenseFrame',
}

local function Regions(name)
	local frame = _G[name]
	local label = frame and (frame.Label or _G[name..'Label'])
	local value = frame and _G[name..'StatText']
	if label and value and type(label.GetFont) == 'function' and type(value.GetFont) == 'function' then
		return frame, label, value
	end
end

function module:CanUseFixedStats(pane)
	return not not (WOW_PROJECT_ID ~= WOW_PROJECT_MAINLINE and pane and pane == PaperDollFrame
		and type(PaperDollFrame_UpdateStats) == 'function'
		and (Regions('CharacterStatFrame1') or Regions('PlayerStatFrameLeft1')))
end

function module:SetupFixedStatsHooks()
	local function NativeUpdate()
		if module.StatsApplying or not module.Initialized then return end
		module:RefreshStats(true)
	end
	self:SecureHook('PaperDollFrame_UpdateStats', NativeUpdate)
	if type(UpdatePaperdollStats) == 'function' then
		self:SecureHook('UpdatePaperdollStats', function(prefix)
			if prefix == 'PlayerStatFrameLeft' or prefix == 'PlayerStatFrameRight' then NativeUpdate() end
		end)
	end
end

local function StyleRow(name)
	local frame, label, value = Regions(name)
	if not frame or not module:StatsCanChange(frame) or not frame:IsShown() then return end
	module:StyleStatsRegion(label, 'label')
	module:StyleStatsRegion(value, 'value')
end

function module:ApplyFixedStats(pane)
	if not self:CanUseFixedStats(pane) or not self:StatsCanChange(pane) then return end
	if not self.Initialized or not E.db.reforgedArmory.character.stats.enable then return end
	-- Named player regions only: native dropdowns own row contents and tooltips.
	for index = 1, 5 do StyleRow('CharacterStatFrame'..index) end
	for _, name in ipairs(eraRows) do StyleRow(name) end
	for index = 1, 6 do
		StyleRow('PlayerStatFrameLeft'..index)
		StyleRow('PlayerStatFrameRight'..index)
	end
	for index = 1, 5 do
		local frame, value = _G['MagicResFrame'..index], _G['MagicResText'..index]
		if frame and value and self:StatsCanChange(frame) and frame:IsShown() then
			self:StyleStatsRegion(value, 'value')
		end
	end
end
