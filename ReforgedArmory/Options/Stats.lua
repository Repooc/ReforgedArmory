local _, Engine = ...
local E, L, module = Engine.Runtime, Engine.L, Engine.module
local statsOptions

local function Settings()
	return E.db.reforgedArmory.character.stats
end

local function Unsupported()
	return not module:IsStatsSupported()
end

local function Disabled()
	return Unsupported() or not Settings().enable
end

local function NoLayout()
	return Unsupported() or not module:StatsSupportsLayout()
end

local function NotifyOptions()
	E.Libs.AceConfigRegistry:NotifyChange(Engine.Name)
end

local function Refresh()
	module:RefreshStats()
	NotifyOptions()
end

local function FontValues()
	local values = {}
	for key in pairs(E.Libs.LSM:HashTable('font')) do values[key] = key end
	values['PT Sans Narrow'] = values['PT Sans Narrow'] or 'PT Sans Narrow'
	return values
end

local function FontSize(name, order, hidden)
	return { type = 'range', name = name, order = order, min = 6, max = 32, step = 1, hidden = hidden }
end

local function NoHeaders()
	return not module:StatsSupportsHeaders()
end

local function NativeItemLevelOptions()
	local function Inactive() return Disabled() or not Settings().nativeItemLevel.enable end
	local alignment = { LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"] }
	return {
		type = 'group', name = L["Item Level"], order = 4,
		hidden = function() return Unsupported() or not module:HasStatsItemLevel() end,
		get = function(info) return Settings().nativeItemLevel[info[#info]] end,
		set = function(info, value) Settings().nativeItemLevel[info[#info]] = value; Refresh() end,
		args = {
			description = { type = 'description', order = 0,
				name = L["Customize Blizzard's Item Level heading and number. RA's Average Item Level overlay is configured separately."] },
			enable = { type = 'toggle', name = L["Enable"], order = 1, disabled = Disabled },
			label = {
				type = 'group', name = L["Heading"], order = 2, inline = true, disabled = Inactive,
				args = {
					showLabel = { type = 'toggle', name = L["Show Label"], order = 1 },
					labelFont = { type = 'select', name = L["Font"], order = 2, values = FontValues },
					labelSize = FontSize(L["Font Size"], 3),
					labelAlignment = { type = 'select', name = L["Alignment"], order = 4, values = alignment },
				},
			},
			value = {
				type = 'group', name = L["Number"], order = 3, inline = true, disabled = Inactive,
				args = {
					showValue = { type = 'toggle', name = L["Show Value"], order = 1 },
					valueFont = { type = 'select', name = L["Font"], order = 2, values = FontValues },
					valueSize = FontSize(L["Font Size"], 3),
					valueAlignment = { type = 'select', name = L["Alignment"], order = 4, values = alignment },
				},
			},
			fontOutline = { type = 'select', name = L["Font Outline"], order = 4, disabled = Inactive,
				values = function() return statsOptions.args.appearance.args.fontOutline.values end },
		},
	}
end

local function Move(category, stat, delta)
	module:MoveStatsEntry(category, stat, delta)
	Engine.RefreshStatsOptions()
	NotifyOptions()
end

local function MoveButton(name, order, category, stat, delta)
	return {
		type = 'execute', name = name, order = order,
		func = function() Move(category, stat, delta) end,
	}
end

function Engine.RefreshStatsOptions()
	if not statsOptions then return end
	local groups = statsOptions.args.categories.args
	for key in pairs(groups) do groups[key] = nil end
	if NoLayout() then return end
	for index, category in ipairs(module:GetStatsCatalog()) do
		local categoryKey = category.key
		local categorySettings = module:GetStatsCategoryOptions(categoryKey)
		local group = {
			type = 'group', name = category.label or categoryKey, order = categorySettings.order or index,
			args = {
				show = {
					type = 'toggle', name = L["Show Category"], order = 1,
					get = function() return not module:GetStatsCategoryOptions(categoryKey).hidden end,
					set = function(_, value) module:GetStatsCategoryOptions(categoryKey).hidden = not value; Refresh() end,
				},
				collapsed = {
					type = 'toggle', name = L["Collapsed"], order = 2,
					get = function() return module:GetStatsCategoryOptions(categoryKey).collapsed end,
					set = function(_, value) module:GetStatsCategoryOptions(categoryKey).collapsed = value; Refresh() end,
				},
				up = MoveButton(L["Move Up"], 3, categoryKey, nil, -1),
				down = MoveButton(L["Move Down"], 4, categoryKey, nil, 1),
				spacer = { type = 'description', name = ' ', width = 'full', order = 5 },
			},
		}
		groups[categoryKey] = group
		for statIndex, stat in ipairs(category.stats) do
			local statKey = stat.key
			local rowSettings = module:GetStatsRowOptions(categoryKey, statKey)
			group.args['stat_'..statKey] = {
				type = 'group', name = stat.label or statKey, order = 10 + (rowSettings.order or statIndex), inline = true,
				args = {
					show = {
						type = 'toggle', name = L["Show Stat"], order = 1,
						get = function() return not module:GetStatsRowOptions(categoryKey, statKey).hidden end,
						set = function(_, value) module:GetStatsRowOptions(categoryKey, statKey).hidden = not value; Refresh() end,
					},
					up = MoveButton(L["Move Up"], 2, categoryKey, statKey, -1),
					down = MoveButton(L["Move Down"], 3, categoryKey, statKey, 1),
				},
			}
		end
	end
end

function Engine.BuildStatsOptions()
	if statsOptions then Engine.RefreshStatsOptions(); return statsOptions end
	statsOptions = {
		type = 'group', name = L["Stats"], order = 7,
		args = {
			description = {
				type = 'description', order = 0,
				name = L["Customize Character stat visibility, order, and spacing. Blizzard still supplies stat values and tooltips."],
			},
			unsupported = {
				type = 'description', order = 0.5,
				name = L["Stats customization is not available for this client's Character panel yet."],
				hidden = function() return not Unsupported() end,
			},
			stylingOnly = {
				type = 'description', order = 0.6,
				name = L["This stats panel supports font customization. Visibility, ordering, and spacing follow Blizzard."],
				hidden = function() return Unsupported() or module:StatsSupportsLayout() end,
			},
			enable = {
				type = 'toggle', name = L["Enable"], order = 1,
				get = function() return Settings().enable end,
				set = function(_, value) Settings().enable = value; Refresh() end,
				disabled = Unsupported,
			},
			spacer = { type = 'description', name = ' ', width = 'full', order = 2 },
			appearance = {
				type = 'group', name = L["Appearance"], order = 3, inline = true,
				hidden = Unsupported, disabled = Disabled,
				get = function(info) return Settings()[info[#info]] end,
				set = function(info, value) Settings()[info[#info]] = value; Refresh() end,
				args = {
					labelFont = { type = 'select', name = L["Label Font"], order = 1, values = FontValues },
					labelSize = FontSize(L["Label Font Size"], 2),
					valueFont = { type = 'select', name = L["Value Font"], order = 3, values = FontValues },
					valueSize = FontSize(L["Value Font Size"], 4),
					headerFont = { type = 'select', name = L["Header Font"], order = 5, values = FontValues, hidden = NoHeaders },
					headerSize = FontSize(L["Header Font Size"], 6, NoHeaders),
					fontOutline = {
						type = 'select', name = L["Font Outline"], order = 7,
						values = {
							NONE = L["None"], OUTLINE = L["Outline"], THICKOUTLINE = L["Thick Outline"],
							MONOCHROME = L["Monochrome"], MONOCHROMEOUTLINE = L["Monochrome Outline"],
							MONOCHROMETHICKOUTLINE = L["Monochrome Thick Outline"],
							SHADOW = L["Shadow"], SHADOWOUTLINE = L["Shadow Outline"], SHADOWTHICKOUTLINE = L["Shadow Thick Outline"],
						},
					},
					rowSpacing = { type = 'range', name = L["Row Spacing"], order = 8, min = 0, max = 20, step = 1, hidden = NoLayout },
					categorySpacing = { type = 'range', name = L["Category Spacing"], order = 9, min = 0, max = 40, step = 1, hidden = NoLayout },
					labelAlignment = { type = 'select', name = L["Label Alignment"], order = 10, hidden = NoLayout,
						values = { LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"] } },
					valueAlignment = { type = 'select', name = L["Value Alignment"], order = 11, hidden = NoLayout,
						values = { LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"] } },
					headerAlignment = { type = 'select', name = L["Header Alignment"], order = 12, hidden = NoLayout,
						values = { LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"] } },
					valueWidth = { type = 'range', name = L["Value Column Width"], order = 13, min = 24, max = 120, step = 1, hidden = NoLayout,
						desc = L["Width reserved for stat values. Labels use the remaining space."] },
					columnSpacing = { type = 'range', name = L["Column Spacing"], order = 14, min = 0, max = 30, step = 1, hidden = NoLayout,
						desc = L["Gap between label and value columns. Most visible with centered or right-aligned labels."] },
					horizontalPadding = { type = 'range', name = L["Horizontal Padding"], order = 15, min = 0, max = 20, step = 1, hidden = NoLayout },
					headerPadding = { type = 'range', name = L["Header Padding"], order = 16, min = 0, max = 16, step = 1, hidden = NoLayout,
						desc = L["Vertical padding around category titles."] },
					clickHeaders = { type = 'toggle', name = L["Clickable Headers"], order = 17, hidden = NoLayout,
						desc = L["Click category headers to expand or collapse their stats. The chosen state is saved."], },
				},
			},
			categories = {
				type = 'group', name = L["Categories"], order = 5, childGroups = 'tree',
				hidden = NoLayout, disabled = Disabled, args = {},
			},
			nativeItemLevel = NativeItemLevelOptions(),
			resetSpacer = { type = 'description', name = ' ', width = 'full', order = 99 },
			reset = {
				type = 'execute', name = L["Reset Section"], order = 100,
				desc = L["Restore this section's default settings for this window."],
				confirm = true,
				confirmText = L["Reset this section to its defaults? Other settings are kept."],
				func = function() module:ResetStats(); Engine.RefreshStatsOptions(); NotifyOptions() end,
			},
		},
	}
	Engine.RefreshStatsOptions()
	return statsOptions
end
