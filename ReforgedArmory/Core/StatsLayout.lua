local _, Engine = ...
local module, E, L = Engine.module, Engine.Runtime, Engine.L
local regions = setmetatable({}, { __mode = 'k' })
local controls = setmetatable({}, { __mode = 'k' })
local backgrounds = setmetatable({}, { __mode = 'k' })

local function Settings()
	return E.db.reforgedArmory.character.stats
end

local function SaveRegion(region)
	if not region or not module:StatsCanChange(region) then return false end
	if regions[region] then return true end
	local width = region:GetWidth()
	if issecretvalue and issecretvalue(width) then return false end
	local state = { width = width, alignment = region:GetJustifyH(), points = {} }
	if region.CanWordWrap then state.wordWrap = region:CanWordWrap() end
	for index = 1, region:GetNumPoints() do
		local point = { region:GetPoint(index) }
		for _, value in pairs(point) do if issecretvalue and issecretvalue(value) then return false end end
		state.points[index] = point
	end
	regions[region] = state
	return true
end

function module:SaveStatsTextRegion(region)
	return SaveRegion(region)
end

function module:RestoreStatsRegions(selected)
	for region in pairs(regions) do
		if (not selected or selected[region]) and not self:StatsCanChange(region) then return false end
	end
	for region in pairs(regions) do if not selected or selected[region] then region:ClearAllPoints() end end
	for region, state in pairs(regions) do
		if not selected or selected[region] then
			region:SetWidth(state.width)
			region:SetJustifyH(state.alignment)
			if state.wordWrap ~= nil then region:SetWordWrap(state.wordWrap) end
			for _, point in ipairs(state.points) do region:SetPoint(unpack(point)) end
			regions[region] = nil
		end
	end
	for background, height in pairs(backgrounds) do
		if not selected and self:StatsCanChange(background) then
			background:SetHeight(height)
			backgrounds[background] = nil
		end
	end
	return true
end

function module:ApplyStatsColumns(frame)
	if not self:StatsCanChange(frame) or not SaveRegion(frame.Label) or not SaveRegion(frame.Value) then return end
	local db = Settings()
	local width = frame:GetWidth()
	if issecretvalue and issecretvalue(width) then return end
	local padding = math.min(db.horizontalPadding, math.max(0, (width - 2) / 2))
	local available = math.max(2, width - padding * 2)
	local spacing = math.min(db.columnSpacing, available - 2)
	local labelWidth = math.min(32, (available - spacing) / 2)
	local valueWidth = math.min(db.valueWidth, available - spacing - labelWidth)
	frame.Label:ClearAllPoints()
	frame.Value:ClearAllPoints()
	frame.Label:SetWidth(available - spacing - valueWidth)
	frame.Value:SetWidth(valueWidth)
	frame.Value:SetPoint('RIGHT', frame, 'RIGHT', -padding, 0)
	frame.Value:SetJustifyH(db.valueAlignment)
	frame.Label:SetPoint('LEFT', frame, 'LEFT', padding, 0)
	frame.Label:SetJustifyH(db.labelAlignment)
	if frame.Label.CanWordWrap then frame.Label:SetWordWrap(false) end
	if frame.Value.CanWordWrap then frame.Value:SetWordWrap(false) end
end

local function CloseTooltip(frame)
	if GameTooltip:GetOwner() == frame then GameTooltip:Hide() end
end

local function ClickHeader(frame)
	if not module.Initialized or not Settings().enable or not Settings().clickHeaders
		or not module:StatsSupportsLayout() or not module:StatsCanChange(frame:GetParent()) then return end
	local options = module:GetStatsCategoryOptions(frame.category)
	options.collapsed = not options.collapsed
	module:RefreshStats()
	E.Libs.AceConfigRegistry:NotifyChange(Engine.Name)
end

function module:HideStatsControls()
	for _, control in pairs(controls) do control:Hide() end
end

function module:ApplyStatsHeader(header, category)
	if not self:StatsCanChange(header) or not SaveRegion(header.Title) then return end
	local db = Settings()
	local width = header:GetWidth()
	if issecretvalue and issecretvalue(width) then return end
	local button = controls[header]
	if not button then
		button = Engine.CreateFrame('Button', nil, header)
		controls[header] = button
		button:SetAllPoints(header)
		button:SetFrameLevel(header:GetFrameLevel() + 1)
		button:RegisterForClicks('LeftButtonUp')
		button:SetScript('OnClick', ClickHeader)
		button:SetScript('OnEnter', function(owner)
			GameTooltip:SetOwner(owner, 'ANCHOR_RIGHT')
			GameTooltip:ClearLines()
			local collapsed = module:GetStatsCategoryOptions(owner.category).collapsed
			GameTooltip:AddLine(collapsed and L["Click to expand this category."] or L["Click to collapse this category."], 1, 1, 1)
			GameTooltip:Show()
		end)
		button:SetScript('OnLeave', CloseTooltip)
		button:SetScript('OnHide', CloseTooltip)
		button.Sign = Engine.CreateFontString(button, nil, 'OVERLAY')
		button.Sign:SetPoint('RIGHT', button, 'RIGHT', -4, 0)
	end
	button.category = category
	button.Sign:FontTemplate(E.Libs.LSM:Fetch('font', db.headerFont), db.headerSize, db.fontOutline)
	button.Sign:SetText(module:GetStatsCategoryOptions(category).collapsed and '+' or '-')
	button:SetShown(db.clickHeaders)
	local inset = math.min(db.horizontalPadding + (db.clickHeaders and 16 or 0), math.max(0, (width - 1) / 2))
	local alignment = db.headerAlignment
	local offset = alignment == 'LEFT' and inset or alignment == 'RIGHT' and -inset or 0
	header.Title:ClearAllPoints()
	-- Position the heading itself; native single-line text can stay in place
	-- when only its justification changes inside a fixed-width region.
	header.Title:SetWidth(0)
	local textWidth = header.Title:GetStringWidth()
	if not issecretvalue or not issecretvalue(textWidth) then
		local available = math.max(1, width - inset * 2)
		if textWidth > available then header.Title:SetWidth(available) end
	end
	header.Title:SetPoint(alignment, header, alignment, offset, 0)
	header.Title:SetJustifyH(alignment)
	local background = header.Background
	if background and self:StatsCanChange(background) then
		if not backgrounds[background] then
			local height = background:GetHeight()
			if not issecretvalue or not issecretvalue(height) then backgrounds[background] = height end
		end
		if backgrounds[background] then background:SetHeight(db.headerSize + db.headerPadding * 2) end
	end
end
