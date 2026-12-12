local _, Engine = ...
local module, E = Engine.module, Engine.Runtime
local visibility = setmetatable({}, { __mode = 'k' })
local heights = setmetatable({}, { __mode = 'k' })

function module:HasStatsItemLevel()
	local pane = self:GetActiveStatsPane()
	return not not (self:StatsSupportsLayout() and pane and pane.ItemLevelCategory and pane.ItemLevelCategory.Title
		and pane.ItemLevelFrame and pane.ItemLevelFrame.Value)
end

function module:RestoreStatsItemLevel()
	local selected = {}
	for region in pairs(visibility) do selected[region] = true end
	if not self:RestoreStatsRegions(selected) then return end
	self:RestoreStatsFonts(selected)
	for region, shown in pairs(visibility) do
		if self:StatsCanChange(region) then region:SetShown(shown); visibility[region] = nil end
	end
	for frame, height in pairs(heights) do
		if self:StatsCanChange(frame) then frame:SetHeight(height); heights[frame] = nil end
	end
end

local function Prepare(region)
	if not module:StatsCanChange(region) then return false end
	if visibility[region] == nil then
		local shown = region:IsShown()
		if issecretvalue and issecretvalue(shown) then return false end
		visibility[region] = shown
	end
	return module:SaveStatsTextRegion(region)
end

local function Position(region, frame, alignment)
	local inset = 8
	region:ClearAllPoints()
	region:SetWidth(0)
	region:SetPoint(alignment, frame, alignment, alignment == 'LEFT' and inset or alignment == 'RIGHT' and -inset or 0, 0)
	region:SetJustifyH(alignment)
end

local function Resize(frame, size)
	if not heights[frame] then
		local height = frame:GetHeight()
		if not issecretvalue or not issecretvalue(height) then heights[frame] = height end
	end
	if heights[frame] then frame:SetHeight(math.max(heights[frame], size + 4)) end
end

function module:ApplyStatsItemLevel()
	local db = E.db.reforgedArmory.character.stats.nativeItemLevel
	if not db.enable or not self:HasStatsItemLevel() then self:RestoreStatsItemLevel(); return end
	local pane = self:GetActiveStatsPane()
	local header, valueFrame = pane.ItemLevelCategory, pane.ItemLevelFrame
	if not self:StatsCanChange(header) or not self:StatsCanChange(valueFrame) then return end
	if not Prepare(header.Title) or not Prepare(valueFrame.Value) then return end
	Resize(header, db.labelSize)
	Resize(valueFrame, db.valueSize)
	self:StyleStatsFont(header.Title, db.labelFont, db.labelSize, db.fontOutline)
	self:StyleStatsFont(valueFrame.Value, db.valueFont, db.valueSize, db.fontOutline)
	Position(header.Title, header, db.labelAlignment)
	Position(valueFrame.Value, valueFrame, db.valueAlignment)
	header.Title:SetShown(db.showLabel)
	valueFrame.Value:SetShown(db.showValue)
end
