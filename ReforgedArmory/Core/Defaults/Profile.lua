local _, Engine = ...
local P = {}
Engine.ProfileDefaults = P

local EquipmentSummary = {
	enable = false,
	display = 'PANEL',
	position = 'BOTTOM',
	alignment = 'RIGHT',
	font = 'PT Sans Narrow',
	fontSize = 11,
	fontOutline = 'OUTLINE',
	xOffset = 0,
	yOffset = 0,
	lowDurability = 20,
}

local AvgItemLevel = {
	enable = true,
	text = {
		color = {r = 0.99, g = 0.81, b = 0},
		font = 'PT Sans Narrow',
		fontOutline = 'OUTLINE',
		fontSize = 15,
		xOffset = 0,
		yOffset = -2,
	},
	frame = {
		color = {r = 1, g = 1, b = 1, a = 1},
		showBGTexture = true,
		showLines = true,
		xOffset = 0,
		yOffset = 0,
	},
	qualityColor = false,
}

local Enchant = {
	enable = true,
	showQuality = true,
	shortNames = false,
	maxWidth = 0,
	hoverMode = 'EXPAND',
	font = 'PT Sans Narrow',
	fontSize = 15,
	fontOutline = 'OUTLINE',
	xOffset = 0,
	yOffset = 0,
	color = {r = 0.99, g = 0.81, b = 0},
	qualityColor = false,
	enchantID = {
		enable = true,
		missingOnly = false,
	},
}

local ItemLevel = {
	enable = true,
	font = 'PT Sans Narrow',
	fontSize = 15,
	fontOutline = 'OUTLINE',
	xOffset = 0,
	yOffset = 0,
	color = {r = 0.99, g = 0.81, b = 0},
	qualityColor = false,
}

local SharedGemOptions = {
	enable = true,
	size = 14,
	xOffset = 3,
	yOffset = 0,
	spacing = 2,
	MainHandSlot = {
		xOffset = -2,
		yOffset = 0,
	},
	SecondaryHandSlot = {
		xOffset = 0,
		yOffset = 2,
	},
	RangedSlot = {
		xOffset = 2,
		yOffset = 0,
	},
}

local TransmogIndicator = {
	enable = true,
	style = 'TEXTURE',
	texture = 'FILLED',
	anchorPoint = 'AUTO',
	color = { r = 1, g = 0.5, b = 1, a = 1 },
	glow = false,
	glowOffset = 0,
	size = 12,
	xOffset = 0,
	yOffset = 0,
	bar = {
		anchorPoint = 'OUTSIDE', lengthOffset = 0, thickness = 3, xOffset = 0, yOffset = 0,
		MainHandSlot = { anchorPoint = 'BOTTOM', lengthOffset = 0, thickness = 3, xOffset = 0, yOffset = 0 },
		SecondaryHandSlot = { anchorPoint = 'BOTTOM', lengthOffset = 0, thickness = 3, xOffset = 0, yOffset = 0 },
		RangedSlot = { anchorPoint = 'BOTTOM', lengthOffset = 0, thickness = 3, xOffset = 0, yOffset = 0 },
	},
}

local SharedDurabilityTextOptions = {
	enable = true,
	font = 'PT Sans Narrow',
	fontSize = 9,
	fontOutline = 'OUTLINE',
	color = { r = 1, g = 1, b = 1 },
	useCustomColor = false, -- Use the configured text color when true; otherwise use the durability color.
	format = 'PERCENT', -- CURRENT, CURRENT_MAX, CURRENT_MAX_PERCENT, or PERCENT; FULL/BOTH are legacy aliases.
	rotation = 0,
	xOffset = 0,
	yOffset = 0,
}

P.reforgedArmory = {
	datatext = {
		enable = true, showItemLevel = true, showIssues = true,
		showDurability = true, useColors = true, lowDurability = 25,
	},
	enchant = {
		abbreviate = true,
		disabledReplacements = {},
		disabledAbbreviations = {},
	},
	character = {
		stats = {
			enable = false,
			rowSpacing = 2,
			categorySpacing = 8,
			labelAlignment = 'LEFT',
			valueAlignment = 'RIGHT',
			headerAlignment = 'CENTER',
			valueWidth = 56,
			columnSpacing = 8,
			horizontalPadding = 2,
			headerPadding = 2,
			clickHeaders = true,
			labelFont = 'PT Sans Narrow',
			valueFont = 'PT Sans Narrow',
			headerFont = 'PT Sans Narrow',
			labelSize = 12,
			valueSize = 12,
			headerSize = 12,
			fontOutline = 'OUTLINE',
			categories = {},
			nativeItemLevel = {
				enable = false,
				showLabel = true,
				showValue = true,
				labelFont = 'PT Sans Narrow',
				valueFont = 'PT Sans Narrow',
				labelSize = 12,
				valueSize = 20,
				fontOutline = 'OUTLINE',
				labelAlignment = 'CENTER',
				valueAlignment = 'CENTER',
			},
		},
		transmog = CopyTable(TransmogIndicator),
		summary = CopyTable(EquipmentSummary),
		enable = true,
		levelText = {
			enable = true,
			xOffset = 0,
			yOffset = 2,
		},
		avgItemLevel = CopyTable(AvgItemLevel),
		durability = {
			enable = true,
			style = 'BAR',
			mouseover = true,
			frameStrata = 'HIGH',
			frameLevel = '5',
			anchorPoint = 'INSIDE',
			lengthOffset = 0,
			xOffset = 0,
			yOffset = 0,
			thickness = 5,
			text = CopyTable(SharedDurabilityTextOptions),
			textOnly = { anchorPoint = 'BOTTOMRIGHT', xOffset = 0, yOffset = 0 },
			MainHandSlot = {
				anchorPoint = 'LEFT',
				lengthOffset = 0,
				xOffset = 0,
				yOffset = 0,
				thickness = 5,
				text = CopyTable(SharedDurabilityTextOptions),
				textOnly = { anchorPoint = 'BOTTOMRIGHT', xOffset = 0, yOffset = 0 },
			},
			SecondaryHandSlot = {
				anchorPoint = 'LEFT',
				lengthOffset = 0,
				xOffset = 0,
				yOffset = 0,
				thickness = 5,
				text = CopyTable(SharedDurabilityTextOptions),
				textOnly = { anchorPoint = 'BOTTOMRIGHT', xOffset = 0, yOffset = 0 },
			},
			RangedSlot = {
				anchorPoint = 'LEFT',
				lengthOffset = 0,
				xOffset = 0,
				yOffset = 0,
				thickness = 5,
				text = CopyTable(SharedDurabilityTextOptions),
				textOnly = { anchorPoint = 'BOTTOMRIGHT', xOffset = 0, yOffset = 0 },
			},
		},
		enchant = CopyTable(Enchant),
		expandButton = {
			hide = true,
			autoExpand = true,
		},
		gems = CopyTable(SharedGemOptions),
		model = {
			controlsDisplayMode = 'MOUSEOVER',
		},
		itemLevel = CopyTable(ItemLevel),
		slotBackground = {
			enable = false,
			color = {r = 0.41, g = 0.83, b = 1},
			xOffset = -1,
			yOffset = 0,
			warning = {
				enable = true,
				color = {r = 1, g = 0.33, b = 0},
			},
		},
		warningIndicator = {
			enable = true,
			style = 'BAR',
			texture = 'ALERT',
			color = { r = 1, g = 0.2, b = 0, a = 1 },
			bar = CopyTable(TransmogIndicator.bar),
			anchorPoint = 'TOPLEFT',
			size = 12,
			xOffset = 0,
			yOffset = 0,
			missingEnchant = true,
			emptySocket = true,
			excludedSlots = {},
		},
	},
	inspect = {
		transmog = CopyTable(TransmogIndicator),
		summary = CopyTable(EquipmentSummary),
		enable = true,
		levelText = {
			enable = true,
			xOffset = 0,
			yOffset = -3,
		},
		avgItemLevel = CopyTable(AvgItemLevel),
		enchant = CopyTable(Enchant),
		gems = CopyTable(SharedGemOptions),
		itemLevel = CopyTable(ItemLevel),
		slotBackground = {
			enable = false,
			color = {r = 0.41, g = 0.83, b = 1},
			xOffset = -1,
			yOffset = 0,
			warning = {
				enable = true,
				color = {r = 1, g = 0.33, b = 0},
			},
		},
		warningIndicator = {
			enable = true,
			style = 'BAR',
			texture = 'ALERT',
			color = { r = 1, g = 0.2, b = 0, a = 1 },
			bar = CopyTable(TransmogIndicator.bar),
			anchorPoint = 'TOPLEFT',
			size = 12,
			xOffset = 0,
			yOffset = 0,
			missingEnchant = true,
			emptySocket = true,
			excludedSlots = {},
		},
	},
}

--! Character
--* Unit Avg Item Level
P.reforgedArmory.character.avgItemLevel.frame.attachTo = 'CharacterLevelText'
P.reforgedArmory.character.avgItemLevel.frame.yOffset = 2

--* Enchant
P.reforgedArmory.character.enchant.mouseover = false
P.reforgedArmory.character.enchant.color = {r = 0, g = 0.99, b = 0}
P.reforgedArmory.character.enchant.qualityColor = false
P.reforgedArmory.character.enchant.fontSize = 13
P.reforgedArmory.character.enchant.xOffset = 1
P.reforgedArmory.character.enchant.yOffset = -2
P.reforgedArmory.character.enchant.growthDirection = 'INSIDE_DOWN'
P.reforgedArmory.character.enchant.anchorPoint = 'TOPINSIDE'
P.reforgedArmory.character.enchant.MainHandSlot = {
	xOffset = -1,
	yOffset = -2,
	anchorPoint = 'BOTTOMRIGHT',
	growthDirection = 'DOWN_LEFT',
}
P.reforgedArmory.character.enchant.SecondaryHandSlot = {
	xOffset = 0,
	yOffset = -2,
	anchorPoint = 'BOTTOMLEFT',
	growthDirection = 'DOWN_RIGHT',
}
P.reforgedArmory.character.enchant.RangedSlot = {
	xOffset = 2,
	yOffset = 0,
	anchorPoint = 'BOTTOMRIGHT',
	growthDirection = 'UP_RIGHT',
}

--* Item Level
P.reforgedArmory.character.itemLevel.qualityColor = true

--! Inspect
--* Unit Avg Item Level
P.reforgedArmory.inspect.avgItemLevel.frame.attachTo = 'InspectLevelText'

--* Enchant
P.reforgedArmory.inspect.enchant.mouseover = false
P.reforgedArmory.inspect.enchant.color = {r = 0, g = 0.99, b = 0}
P.reforgedArmory.inspect.enchant.qualityColor = false
P.reforgedArmory.inspect.enchant.fontSize = 13
P.reforgedArmory.inspect.enchant.xOffset = 1
P.reforgedArmory.inspect.enchant.yOffset = -2
P.reforgedArmory.inspect.enchant.growthDirection = 'INSIDE_DOWN'
P.reforgedArmory.inspect.enchant.anchorPoint = 'TOPINSIDE'
P.reforgedArmory.inspect.enchant.MainHandSlot = {
	xOffset = -1,
	yOffset = -2,
	anchorPoint = 'BOTTOMRIGHT',
	growthDirection = 'DOWN_LEFT',
}
P.reforgedArmory.inspect.enchant.SecondaryHandSlot = {
	xOffset = 0,
	yOffset = -2,
	anchorPoint = 'BOTTOMLEFT',
	growthDirection = 'DOWN_RIGHT',
}
P.reforgedArmory.inspect.enchant.RangedSlot = {
	xOffset = 2,
	yOffset = 0,
	anchorPoint = 'BOTTOMRIGHT',
	growthDirection = 'UP_RIGHT',
}

--* Item Level
P.reforgedArmory.inspect.itemLevel.qualityColor = true
