local AddOnName, Engine = ...
local E, L, P = Engine.Runtime, Engine.L, Engine.ProfileDefaults
local module = Engine.module
local ELVUI_OPTIONS_KEY = 'reforgedArmory'

-- Small, addon-owned constructors keep the same settings tree in every host.
local ACH = {}
local function option(kind, name, desc, order, width, get, set, disabled, hidden)
    return { type = kind, name = name, desc = desc, order = order, width = width,
        get = get, set = set, disabled = disabled, hidden = hidden }
end

function ACH:Group(name, desc, order, childGroups, get, set, disabled, hidden)
    local result = option('group', name, desc, order, nil, get, set, disabled, hidden)
    result.args, result.childGroups = {}, childGroups
    return result
end

function ACH:Toggle(name, desc, order, tristate, confirm, width, get, set, disabled, hidden)
    local result = option('toggle', name, desc, order, width, get, set, disabled, hidden)
    result.tristate, result.confirm = tristate, confirm
    return result
end

function ACH:Range(name, desc, order, values, width, get, set, disabled, hidden)
    local result = option('range', name, desc, order, width, get, set, disabled, hidden)
    for key, value in pairs(values) do result[key] = value end
    return result
end

function ACH:Select(name, desc, order, values, confirm, width, get, set, disabled, hidden)
    local result = option('select', name, desc, order, width, get, set, disabled, hidden)
    result.values, result.confirm = values, confirm
    return result
end

function ACH:Color(name, desc, order, alpha, width, get, set, disabled, hidden)
    local result = option('color', name, desc, order, width, get, set, disabled, hidden)
    result.hasAlpha = alpha
    return result
end

function ACH:Input(name, desc, order, multiline, width, get, set, disabled, hidden, validate)
    local result = option('input', name, desc, order, width, get, set, disabled, hidden)
    result.multiline, result.validate = multiline, validate
    return result
end

function ACH:Description(name, order, fontSize)
    local result = option('description', name, nil, order)
    result.fontSize = fontSize
    return result
end

function ACH:Spacer(order, width) return option('description', ' ', nil, order, width) end

function ACH:Header(name, order) return option('header', name, nil, order) end

function ACH:SharedMediaFont(name, desc, order)
    return self:Select(name, desc, order, function()
        local values = {}
        for key in pairs(E.Libs.LSM:HashTable('font')) do values[key] = key end
        -- Old ElvUI-only fonts remain selectable until the player replaces them.
        values['PT Sans Narrow'] = values['PT Sans Narrow'] or 'PT Sans Narrow'
        return values
    end)
end

function ACH:FontFlags(name, desc, order)
    return self:Select(name, desc, order, {
        NONE = L["None"], OUTLINE = L["Outline"], THICKOUTLINE = L["Thick Outline"],
        MONOCHROME = L["Monochrome"], MONOCHROMEOUTLINE = L["Monochrome Outline"],
        MONOCHROMETHICKOUTLINE = L["Monochrome Thick Outline"],
        SHADOW = L["Shadow"], SHADOWOUTLINE = L["Shadow Outline"], SHADOWTHICKOUTLINE = L["Shadow Thick Outline"],
    })
end
local C = { Values = {
    FontSize = { min = 6, max = 64, step = 1 },
    Anchors = { TOPLEFT = 'TOPLEFT', TOP = 'TOP', TOPRIGHT = 'TOPRIGHT', LEFT = 'LEFT', CENTER = 'CENTER', RIGHT = 'RIGHT', BOTTOMLEFT = 'BOTTOMLEFT', BOTTOM = 'BOTTOM', BOTTOMRIGHT = 'BOTTOMRIGHT' },
    GrowthDirection = { DOWN_RIGHT = 'DOWN_RIGHT', DOWN_LEFT = 'DOWN_LEFT', UP_RIGHT = 'UP_RIGHT', UP_LEFT = 'UP_LEFT', RIGHT_DOWN = 'RIGHT_DOWN', RIGHT_UP = 'RIGHT_UP', LEFT_DOWN = 'LEFT_DOWN', LEFT_UP = 'LEFT_UP' },
} }

local DurabilityConstants = Engine.Durability
local DurabilityBarOffsets = DurabilityConstants.Bar.OffSets
local MIN_BAR_LENGTHOFFSET, MAX_BAR_LENGTHOFFSET = DurabilityBarOffsets.MIN_BAR_LENGTHOFFSET, DurabilityBarOffsets.MAX_BAR_LENGTHOFFSET
local MIN_BAR_THICKNESS, MAX_BAR_THICKNESS = DurabilityConstants.Bar.Thickness.MIN_BAR_THICKNESS, DurabilityConstants.Bar.Thickness.MAX_BAR_THICKNESS

local function GetDB(which, groupName, subPath)
	local path = {strsplit(',', subPath or '')}
	local db = E.db.reforgedArmory[which][groupName]
	for i = 1, #path do
		if path[i] ~= '' then
			db = db[path[i]]
		end
	end

	return db
end

local function actionPath(info, which, groupName, subPath, ...)
	local force = groupName == 'enchant' or groupName == 'gems' or groupName == 'transmog' or groupName == 'warningIndicator' or groupName == 'avgItemLevel' or groupName == 'slotBackground' or groupName == 'durability' or which == 'enchant'

	-- Split the path into keys
	local path = {strsplit(',', subPath or '')}
	local db = E.db.reforgedArmory[which][groupName]
	local defaultDB = P.reforgedArmory[which][groupName]

	-- Drill down into the DB using the subPath
	if path and path ~= '' then
		for i = 1, #path do
			if path[i] ~= '' then
				db = db[path[i]]
				defaultDB = defaultDB[path[i]]
			end
		end
	end

	local key = info[#info]

	if type(db[key]) == 'table' and db[key].r then
		local color = db[key]
		local r, g, b, a = ...
		if r then
			color.r, color.g, color.b, color.a = r, g, b, a
		else
			local d = defaultDB[key]
			return color.r, color.g, color.b, color.a, d.r, d.g, d.b, d.a
		end
	else
		local value = ...
		if value ~= nil then
			db[key] = value
		else
			return db[key]
		end
	end

	local unit = which ~= 'enchant' and which:gsub('^%l', string.upper) or nil
	module:UpdateOptions(unit, force)
end

local SharedOptions = {
	enable = ACH:Toggle(L["Enable"], nil, 0),
	spacer1 = ACH:Spacer(1, 'full'),
	xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 }),
	yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })
}

local function disableCheck(info, which, groupName)
	return not E.db.reforgedArmory[which].enable or (info[#info] ~= 'enable' and not E.db.reforgedArmory[which][groupName].enable)
end

local function GetOptionsTable_AvgItemLevelGroup(which, groupName)
	local config = ACH:Group(L["Average Item Level"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end, function(info) return disableCheck(info, which, groupName) end)
	local unit = which:gsub('^%l', string.upper)

	config.args.enable = ACH:Toggle(L["Enable"], nil, 0, nil, nil, nil, nil, nil, function() return not E.db.reforgedArmory[which].enable end)
	config.args.spacer1 = ACH:Spacer(1, 'full')

	config.args.text = ACH:Group(L["Text Options"], nil, 5, nil, function(info) return actionPath(info, which, groupName, 'text') end, function(info, ...) actionPath(info, which, groupName, 'text', ...) end)
	config.args.text.inline = true
	config.args.text.args.font = ACH:SharedMediaFont(L["Font"], nil, 2)
	config.args.text.args.fontOutline = ACH:FontFlags(L["Font Outline"], nil, 3)
	config.args.text.args.fontSize = ACH:Range(L["Font Size"], nil, 4, C.Values.FontSize)
	config.args.text.args.spacer = ACH:Spacer(5, 'full')
	config.args.text.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -5, max = 5, step = 1 })
	config.args.text.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -5, max = 5, step = 1 })
	config.args.text.args.color = ACH:Color(L["Color"], nil, 8)

	config.args.frame = ACH:Group(L["Frame Options"], nil, 11, nil, function(info) return actionPath(info, which, groupName, 'frame') end, function(info, ...) actionPath(info, which, groupName, 'frame', ...) end)
	config.args.frame.inline = true
	config.args.frame.args.attachTo = ACH:Select(L["Attach To"], L["Choose the frame to attach this element to."], 11, Engine.AttachToObjects[unit])
	config.args.frame.args.xOffset = ACH:Range(L["X-Offset"], nil, 12, { min = -300, max = 300, step = 1 })
	config.args.frame.args.yOffset = ACH:Range(L["Y-Offset"], nil, 13, { min = -300, max = 300, step = 1 })
	config.args.frame.args.spacer = ACH:Spacer(15, 'full')
	config.args.frame.args.showBGTexture = ACH:Toggle(L["Show Background"], nil, 16)
	config.args.frame.args.showLines = ACH:Toggle(L["Show Lines"], nil, 17)
	config.args.frame.args.color = ACH:Color(L["Color"], L["Set the decorative line color. The texture's own colors may affect the result."], 18)

	return config
end

local function GetOptionsTable_DurabilityTextGroup(which, groupName, order, subPath)
	local text = ACH:Group(L["Text Options"], nil, order, nil, function(info) return actionPath(info, which, groupName, subPath) end, function(info, ...) actionPath(info, which, groupName, subPath, ...) end)
	text.inline = true
	text.args.enable = ACH:Toggle(L["Enable"], nil, 0)
	text.args.spacer1 = ACH:Spacer(1, 'full')
	text.args.useCustomColor = ACH:Toggle(L["Use Custom Color"], nil, 2)
	text.args.color = ACH:Color(L["Color"], nil, 3, nil, nil, nil, nil, function() local db = GetDB(which, groupName, subPath) return not db.useCustomColor end)
	text.args.rotation = ACH:Range(L["Rotation"], nil, 4, { min = -180, max = 180, step = 1 })
	text.args.spacer2 = ACH:Spacer(5, 'full')
	text.args.font = ACH:SharedMediaFont(L["Font"], nil, 6)
	text.args.fontOutline = ACH:FontFlags(L["Font Outline"], nil, 7)
	text.args.fontSize = ACH:Range(L["Font Size"], nil, 8, C.Values.FontSize)
	text.args.spacer3 = ACH:Spacer(10, 'full')
	text.args.xOffset = ACH:Range(L["X-Offset"], nil, 11, { min = -100, max = 100, step = 1 })
	text.args.yOffset = ACH:Range(L["Y-Offset"], nil, 12, { min = -100, max = 100, step = 1 })
	text.args.spacer4 = ACH:Spacer(13, 'full')

	text.args.format = ACH:Select(L["Format"], nil, 14, Engine.Values.Durability.TextFormat)

	return text
end

local function GetOptionsTable_DurabilityGroup(which, groupName)
	local config = ACH:Group(L["Durability"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end, function(info) return disableCheck(info, which, groupName) end)
	config.args.header1 = ACH:Header(L["Affects All Slots"], 0)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 1, nil, nil, nil, nil, nil, function() return not E.db.reforgedArmory[which].enable end)
	config.args.mouseover = ACH:Toggle(L["Mouseover"], nil, 3)
	config.args.header2 = ACH:Header(L["Affects Left and Right Slots"], 5)
	config.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 7, Engine.Durability.Bar.SideSlotsValidAnchorPoints.SLOT)
	config.args.spacer1 = ACH:Spacer(10, 'full')
	config.args.xOffset = ACH:Range(L["X-Offset"], nil, 11, { min = -300, max = 300, step = 1 })
	config.args.yOffset = ACH:Range(L["Y-Offset"], nil, 12, { min = -300, max = 300, step = 1 })
	config.args.spacer2 = ACH:Spacer(15, 'full')
	config.args.lengthOffset = ACH:Range(L["Length Offset"], L["Adjust the durability bar's length to fit the equipment slot."], 16, { min = MIN_BAR_LENGTHOFFSET, max = MAX_BAR_LENGTHOFFSET, step = 1 })
	config.args.thickness = ACH:Range(L["Thickness"], L["Set the durability bar's thickness."], 16, { min = MIN_BAR_THICKNESS, max = MAX_BAR_THICKNESS, step = 1 })
	config.args.spacer3 = ACH:Spacer(20, 'full')
	config.args.text = GetOptionsTable_DurabilityTextGroup(which, groupName, 21, 'text')
	config.args.spacer4 = ACH:Spacer(25, 'full')

	--* Main Hand Slot
	local MainHandSlot = ACH:Group(L["Main Hand Slot"], nil, 30, nil, function(info) return actionPath(info, which, groupName, 'MainHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'MainHandSlot', ...) end)
	config.args.MainHandSlot = MainHandSlot
	MainHandSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 7, Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT)
	MainHandSlot.args.spacer2 = ACH:Spacer(10, 'full')
	MainHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 11, { min = -300, max = 300, step = 1 })
	MainHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 12, { min = -300, max = 300, step = 1 })
	MainHandSlot.args.spacer3 = ACH:Spacer(15, 'full')
	MainHandSlot.args.lengthOffset = ACH:Range(L["Length Offset"], L["Adjust the durability bar's length to fit the equipment slot."], 16, { min = MIN_BAR_LENGTHOFFSET, max = MAX_BAR_LENGTHOFFSET, step = 1 })
	MainHandSlot.args.thickness = ACH:Range(L["Thickness"], L["Set the durability bar's thickness."], 17, { min = MIN_BAR_THICKNESS, max = MAX_BAR_THICKNESS, step = 1 })

	MainHandSlot.args.text = GetOptionsTable_DurabilityTextGroup(which, groupName, 20,'MainHandSlot,text')

	--* Secondary Hand Slot
	local SecondaryHandSlot = ACH:Group(L["Off Hand Slot"], nil, 35, nil, function(info) return actionPath(info, which, groupName, 'SecondaryHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'SecondaryHandSlot', ...) end)
	config.args.SecondaryHandSlot = SecondaryHandSlot
	SecondaryHandSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 7, Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT)
	SecondaryHandSlot.args.spacer2 = ACH:Spacer(10, 'full')
	SecondaryHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 11, { min = -300, max = 300, step = 1 })
	SecondaryHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 12, { min = -300, max = 300, step = 1 })
	SecondaryHandSlot.args.spacer3 = ACH:Spacer(15, 'full')
	SecondaryHandSlot.args.lengthOffset = ACH:Range(L["Length Offset"], L["Adjust the durability bar's length to fit the equipment slot."], 16, { min = MIN_BAR_LENGTHOFFSET, max = MAX_BAR_LENGTHOFFSET, step = 1 })
	SecondaryHandSlot.args.thickness = ACH:Range(L["Thickness"], L["Set the durability bar's thickness."], 17, { min = MIN_BAR_THICKNESS, max = MAX_BAR_THICKNESS, step = 1 })

	SecondaryHandSlot.args.text = GetOptionsTable_DurabilityTextGroup(which, groupName, 20, 'SecondaryHandSlot,text')

	--* Ranged Slot
	local RangedSlot = ACH:Group(L["Ranged Slot"], nil, 40, nil, function(info) return actionPath(info, which, groupName, 'RangedSlot') end, function(info, ...) actionPath(info, which, groupName, 'RangedSlot', ...) end)
	config.args.RangedSlot = RangedSlot
	RangedSlot.hidden = function() return not _G.CharacterRangedSlot end
	RangedSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 7, Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT)
	RangedSlot.args.spacer2 = ACH:Spacer(10, 'full')
	RangedSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 11, { min = -300, max = 300, step = 1 })
	RangedSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 12, { min = -300, max = 300, step = 1 })
	RangedSlot.args.spacer3 = ACH:Spacer(15, 'full')
	RangedSlot.args.lengthOffset = ACH:Range(L["Length Offset"], L["Adjust the durability bar's length to fit the equipment slot."], 16, { min = MIN_BAR_LENGTHOFFSET, max = MAX_BAR_LENGTHOFFSET, step = 1 })
	RangedSlot.args.thickness = ACH:Range(L["Thickness"], L["Set the durability bar's thickness."], 17, { min = MIN_BAR_THICKNESS, max = MAX_BAR_THICKNESS, step = 1 })

	RangedSlot.args.text = GetOptionsTable_DurabilityTextGroup(which, groupName, 20, 'RangedSlot,text')

	return config
end

local function GetOptionsTable_EnchantGroup(which, groupName)
	local config = ACH:Group(L["Enchants"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end, function(info) return disableCheck(info, which, groupName) end)
	config.args = CopyTable(SharedOptions)
	config.args.enable.disabled = function() return not E.db.reforgedArmory[which].enable end
	config.args.font = ACH:SharedMediaFont(L["Font"], nil, 2)
	config.args.fontOutline = ACH:FontFlags(L["Font Outline"], nil, 3)
	config.args.fontSize = ACH:Range(L["Font Size"], nil, 4, C.Values.FontSize)
	config.args.spacer2 = ACH:Spacer(5, 'full')
	config.args.growthDirection = ACH:Select(L["Growth Direction"], nil, 8, Engine.Values.SideSlotGrowthDirection)
	config.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 9, Engine.Values.AllPoints) --! Change terminology to reference slot instead of frame?
	config.args.qualityColor = ACH:Toggle(L["Quality Color"], L["Use the same color as the quality color of the equipped item."], 10)
	config.args.color = ACH:Color(L["Color"], nil, 11, nil, nil, nil, nil, function() return E.db.reforgedArmory[which][groupName].qualityColor end)
	config.args.showQuality = ACH:Toggle(L["Show Enchant Quality"], L["Show crafting quality icons in enchant text."], 12, nil, nil, nil, nil, function(info, value)
		E.db.reforgedArmory[which][groupName].showQuality = value
		module:UpdateOptions(which == 'character' and 'Character' or 'Inspect', true)
	end)
	config.args.spacer3 = ACH:Spacer(13, 'full')
	config.args.shortNames = ACH:Toggle(L["Short Enchant Names"], L["Remove recognized slot prefixes from enchant names. Custom replacements are kept. Hover shortened text for the full name."], 14)
	config.args.maxWidth = ACH:Range(L["Maximum Text Width"], L["Limit enchant text to one line at this width. Hover clipped text for the full name. Set to 0 for unrestricted width."], 15, { min = 0, max = 600, step = 1 })
	config.args.hoverMode = ACH:Select(L["Full Name on Hover"], L["Choose whether hovering expands the enchant label or shows its full name in a tooltip."], 16, {
		EXPAND = L["Expand Text"], TOOLTIP = L["Tooltip"],
	})

	local EnchantID = ACH:Group(L["Enchant ID Tooltip Info"], nil, 20, nil, function(info) return actionPath(info, which, groupName, 'enchantID') end, function(info, ...) actionPath(info, which, groupName, 'enchantID', ...) end)
	config.args.enchantID = EnchantID
	EnchantID.inline = true
	EnchantID.args.enable = ACH:Toggle(L["Enable"], L["Show the enchant ID in Character and Inspect item tooltips."], 0)
	EnchantID.args.missingOnly = ACH:Toggle(L["Missing Only"], L["Only show enchant IDs missing from the bundled database."], 1, nil, nil, nil, nil, nil, function() return not E.db.reforgedArmory[which][groupName].enchantID.enable or not E.db.reforgedArmory[which][groupName].enable end)

	--* Main Hand Slot
	local MainHandSlot = ACH:Group(L["Main Hand Slot"], nil, 30, nil, function(info) return actionPath(info, which, groupName, 'MainHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'MainHandSlot', ...) end)
	config.args.MainHandSlot = MainHandSlot
	MainHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	MainHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })
	MainHandSlot.args.growthDirection = ACH:Select(L["Growth Direction"], nil, 8, C.Values.GrowthDirection)
	MainHandSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 9, C.Values.Anchors) --! Change terminology to reference slot instead of frame?

	--* Secondary Hand Slot
	local SecondaryHandSlot = ACH:Group(L["Off Hand Slot"], nil, 31, nil, function(info) return actionPath(info, which, groupName, 'SecondaryHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'SecondaryHandSlot', ...) end)
	config.args.SecondaryHandSlot = SecondaryHandSlot
	SecondaryHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	SecondaryHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })
	SecondaryHandSlot.args.growthDirection = ACH:Select(L["Growth Direction"], nil, 8, C.Values.GrowthDirection)
	SecondaryHandSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 9, C.Values.Anchors) --! Change terminology to reference slot instead of frame?

	--* Ranged Slot
	local RangedSlot = ACH:Group(L["Ranged Slot"], nil, 32, nil, function(info) return actionPath(info, which, groupName, 'RangedSlot') end, function(info, ...) actionPath(info, which, groupName, 'RangedSlot', ...) end)
	config.args.RangedSlot = RangedSlot
	RangedSlot.hidden = function() return not _G.CharacterRangedSlot end
	RangedSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	RangedSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })
	RangedSlot.args.growthDirection = ACH:Select(L["Growth Direction"], nil, 8, C.Values.GrowthDirection)
	RangedSlot.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 9, C.Values.Anchors) --! Change terminology to reference slot instead of frame?

	return config
end

local function GetOptionsTable_ExpandButton(which, groupName)
	local config = ACH:Group(L["Expand Button"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.hidden = function() return not _G.CharacterFrameExpandButton end
	config.args.hide = ACH:Toggle(L["Hide"], nil, 0)
	config.args.autoExpand = ACH:Toggle(L["Auto Expand"], nil, 1)

	return config
end

local function GetOptionsTable_Gems(which, groupName)
	local config = ACH:Group(L["Gems"], nil, 10, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.args = CopyTable(SharedOptions)
	config.args.size = ACH:Range(L["Size"], nil, 2, {min = 8, softMax = 50, max = 75, step = 1 })
	config.args.spacing = ACH:Range(L["Spacing"], nil, 3, {min = 0, softMax = 15, max = 100, step = 1 })

	--* Main Hand Slot
	local MainHandSlot = ACH:Group(L["Main Hand Slot"], nil, 10, nil, function(info) return actionPath(info, which, groupName, 'MainHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'MainHandSlot', ...) end)
	config.args.MainHandSlot = MainHandSlot
	MainHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	MainHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })

	--* Secondary Hand Slot
	local SecondaryHandSlot = ACH:Group(L["Off Hand Slot"], nil, 11, nil, function(info) return actionPath(info, which, groupName, 'SecondaryHandSlot') end, function(info, ...) actionPath(info, which, groupName, 'SecondaryHandSlot', ...) end)
	config.args.SecondaryHandSlot = SecondaryHandSlot
	SecondaryHandSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	SecondaryHandSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })

	--* Ranged Slot
	local RangedSlot = ACH:Group(L["Ranged Slot"], nil, 12, nil, function(info) return actionPath(info, which, groupName, 'RangedSlot') end, function(info, ...) actionPath(info, which, groupName, 'RangedSlot', ...) end)
	config.args.RangedSlot = RangedSlot
	RangedSlot.hidden = function() return not _G.CharacterRangedSlot end
	RangedSlot.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	RangedSlot.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -300, max = 300, step = 1 })

	return config
end

local function GetOptionsTable_ItemLevelGroup(which, groupName)
	local config = ACH:Group(L["Item Level"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.args = CopyTable(SharedOptions)
	config.args.font = ACH:SharedMediaFont(L["Font"], nil, 2)
	config.args.fontOutline = ACH:FontFlags(L["Font Outline"], nil, 3)
	config.args.fontSize = ACH:Range(L["Font Size"], nil, 4, C.Values.FontSize)
	config.args.spacer2 = ACH:Spacer(5, 'full')
	config.args.qualityColor = ACH:Toggle(L["Quality Color"], L["Use the same color as the quality color of the equipped item."], 10)
	config.args.color = ACH:Color(L["Color"], nil, 11, nil, nil, nil, nil, function() return E.db.reforgedArmory[which][groupName].qualityColor end)

	return config
end

local function GetOptionsTable_LevelText(which, groupName)
	local config = ACH:Group(L["Level Text"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.args = CopyTable(SharedOptions)

	return config
end

local function GetOptionsTable_Model(which, groupName)
	local config = ACH:Group(L["Model"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.hidden = function() return not (_G.CharacterModelScene and _G.CharacterModelScene.ControlFrame) end
	config.args.controlsDisplayMode = ACH:Select(L["Model Controls Display Mode"], nil, 0, { ['SHOW'] = L["Show"], ['HIDE'] = L["Hide"], ['MOUSEOVER'] = L["Mouseover"] })

	return config
end

local function GetOptionsTable_SlotBackground(which, groupName)
	local config = ACH:Group(L["Slot Background"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 0)
	config.args.spacer1 = ACH:Spacer(1, 'full')
	config.args.color = ACH:Color(L["Color"], nil, 2)
	config.args.spacer2 = ACH:Spacer(3, 'full')
	config.args.xOffset = ACH:Range(L["X-Offset"], nil, 4, { min = -25, max = 25, step = 1 })
	config.args.yOffset = ACH:Range(L["Y-Offset"], nil, 5, { min = -25, max = 25, step = 1 })
	config.args.warning = ACH:Group(L["Warning"], nil, 10, nil, function(info) return actionPath(info, which, groupName, 'warning') end, function(info, ...) actionPath(info, which, groupName, 'warning', ...) end, function() return not E.db.reforgedArmory[which][groupName].enable end)
	config.args.warning.inline = true
	config.args.warning.args.enable = ACH:Toggle(L["Enable"], nil, 0)
	config.args.warning.args.color = ACH:Color(L["Color"], nil, 5, nil, nil, nil, nil, function() return not E.db.reforgedArmory[which][groupName].enable or not E.db.reforgedArmory[which][groupName].warning.enable end)

	return config
end

local function IndicatorBarControls(which, groupName, name, path, anchors, order)
	local group = ACH:Group(name, nil, order, nil,
		function(info) return actionPath(info, which, groupName, path) end,
		function(info, ...) actionPath(info, which, groupName, path, ...) end)
	group.args.anchorPoint = ACH:Select(L["Anchor Point"], L["Choose the point used to anchor this element."], 1, anchors)
	group.args.xOffset = ACH:Range(L["X-Offset"], nil, 2, { min = -300, max = 300, step = 1 })
	group.args.yOffset = ACH:Range(L["Y-Offset"], nil, 3, { min = -300, max = 300, step = 1 })
	group.args.lengthOffset = ACH:Range(L["Length Offset"], L["Adjust the bar's length relative to the equipment slot."], 4,
		{ min = MIN_BAR_LENGTHOFFSET, max = MAX_BAR_LENGTHOFFSET, step = 1 })
	group.args.thickness = ACH:Range(L["Thickness"], nil, 5, { min = MIN_BAR_THICKNESS, max = MAX_BAR_THICKNESS, step = 1 })
	return group
end

local function GetOptionsTable_WarningIndicator(which, groupName)
	local config = ACH:Group(L["Warning Indicator"], nil, 5, 'tab', function(info) return actionPath(info, which, groupName) end, function(info, ...) actionPath(info, which, groupName, nil, ...) end)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 0)
	config.args.spacer = ACH:Spacer(0.25, 'full')
	config.args.missingEnchant = ACH:Toggle(L["Missing Enchants"], L["Check eligible equipment for missing permanent enchants."], 1)
	config.args.emptySocket = ACH:Toggle(L["Empty Sockets"], L["Check equipment for empty gem sockets."], 2)
	config.args.excludedSlots = {
		type = 'multiselect', name = L["Excluded Slots"], order = 3,
		desc = L["Skip enchant and socket checks for selected slots. Character and Inspect exclusions are independent."],
		values = function() return module:GetWarningSlotValues() end,
		get = function(_, slot) return E.db.reforgedArmory[which].warningIndicator.excludedSlots[slot] or false end,
		set = function(_, slot, value)
			E.db.reforgedArmory[which].warningIndicator.excludedSlots[slot] = value or nil
			module:UpdateOptions(which == 'character' and 'Character' or 'Inspect', true)
		end,
	}
	config.args.styleSpacer = ACH:Spacer(9, 'full')
	local function textureHidden() return E.db.reforgedArmory[which].warningIndicator.style == 'BAR' end
	local function disabled() return not E.db.reforgedArmory[which].warningIndicator.enable end
	config.args.style = ACH:Select(L["Style"], nil, 10, { BAR = L["Edge Bar"], ICON = L["Texture"] }, nil, nil, nil, nil, disabled)
	config.args.texture = ACH:Select(L["Texture"], nil, 11, {
		ALERT = L["Warning Icon"], QUEST = L["Exclamation Mark"], FILLED = L["Filled Corner"],
		BRACKET = L["Corner Bracket"], THIN_BRACKET = L["Thin Corner Bracket"], DOT = L["Dot"],
	}, nil, nil, nil, nil, disabled, textureHidden)
	config.args.anchorPoint = ACH:Select(L["Corner"], nil, 12, {
		AUTO = L["Automatic"], TOPLEFT = L["Top Left"], TOPRIGHT = L["Top Right"], BOTTOMLEFT = L["Bottom Left"], BOTTOMRIGHT = L["Bottom Right"],
	}, nil, nil, nil, nil, disabled, textureHidden)
	config.args.size = ACH:Range(L["Size"], nil, 13, { min = 8, max = 32, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.xOffset = ACH:Range(L["X-Offset"], nil, 14, { min = -50, max = 50, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.yOffset = ACH:Range(L["Y-Offset"], nil, 15, { min = -50, max = 50, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.color = ACH:Color(L["Color"], L["Tint used for bars and simple shapes. Blizzard icons retain their original colors."], 16, true, nil, nil, nil, disabled)
	local bar = ACH:Group(L["Edge Bar"], nil, 17, 'tab', nil, nil, disabled, function() return not textureHidden() end)
	config.args.bar = bar
	bar.args.side = IndicatorBarControls(which, groupName, L["Side Slots"], 'bar', Engine.Durability.Bar.SideSlotsValidAnchorPoints.SLOT, 1)
	local anchors = Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT
	bar.args.MainHandSlot = IndicatorBarControls(which, groupName, L["Main Hand Slot"], 'bar,MainHandSlot', anchors, 2)
	bar.args.SecondaryHandSlot = IndicatorBarControls(which, groupName, L["Off Hand Slot"], 'bar,SecondaryHandSlot', anchors, 3)
	bar.args.RangedSlot = IndicatorBarControls(which, groupName, L["Ranged Slot"], 'bar,RangedSlot', anchors, 4)
	bar.args.RangedSlot.hidden = function() return not _G[(which == 'character' and 'Character' or 'Inspect')..'RangedSlot'] end

	return config
end

local EnchantIDSelected = ''

local function GetEquipmentSummaryOptions(which)
	local config = ACH:Group(L["Equipment Summary"], nil, 6, nil,
		function(info) return E.db.reforgedArmory[which].summary[info[#info]] end,
		function(info, value)
			E.db.reforgedArmory[which].summary[info[#info]] = value
			if info[#info] == 'position' and value == 'TOP' and E.db.reforgedArmory[which].summary.alignment == 'LASTTAB' then
				E.db.reforgedArmory[which].summary.alignment = 'RIGHT'
			end
			local page = which == 'character' and 'Character' or 'Inspect'
			module:UpdateEquipmentSummary(_G[page..'Frame'], page)
		end,
		function() return not E.db.reforgedArmory[which].enable end)
	config.args.description = ACH:Description(L["Show equipment issue counts using this window's warning settings. Hover for details."], 0)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 1)
	config.args.spacer = ACH:Spacer(1.25, 'full')
	config.args.display = ACH:Select(L["Display"], L["Mouseover mode requires RA's Average Item Level display to be enabled."], 1.5, {
		PANEL = L["Panel"], TOOLTIP = L["Item Level Mouseover"],
	})
	config.args.position = ACH:Select(L["Position"], nil, 1.6, { TOP = L["Top"], BOTTOM = L["Bottom"] })
	config.args.alignment = ACH:Select(L["Alignment"], L["After Last Tab places the panel beside the last visible bottom tab, or at bottom right when no bottom tabs are shown."], 1.7, function()
		local values = { LEFT = L["Left"], CENTER = L["Center"], RIGHT = L["Right"] }
		if E.db.reforgedArmory[which].summary.position == 'BOTTOM' then values.LASTTAB = L["After Last Tab"] end
		return values
	end)
	config.args.font = ACH:SharedMediaFont(L["Font"], nil, 2)
	config.args.fontOutline = ACH:FontFlags(L["Font Outline"], nil, 3)
	config.args.fontSize = ACH:Range(L["Font Size"], nil, 4, C.Values.FontSize)
	config.args.xOffset = ACH:Range(L["X-Offset"], nil, 5, { min = -300, max = 300, step = 1 })
	config.args.yOffset = ACH:Range(L["Y-Offset"], nil, 6, { min = -300, max = 300, step = 1 })
	for _, key in ipairs({ 'position', 'alignment', 'font', 'fontOutline', 'fontSize', 'xOffset', 'yOffset' }) do
		config.args[key].hidden = function() return E.db.reforgedArmory[which].summary.display ~= 'PANEL' end
	end
	if which == 'character' then
		config.args.lowDurability = ACH:Range(L["Low Durability Threshold"], L["Equipment at or below this percentage counts as a durability issue."], 7, { min = 0, max = 100, step = 1 })
	end
	return config
end

local function GetDatatextOptions()
	local config = ACH:Group(L["Datatext"], nil, 3, nil,
		function(info) return E.db.reforgedArmory.datatext[info[#info]] end,
		function(info, value)
			E.db.reforgedArmory.datatext[info[#info]] = value
			module:RefreshSummaryOptions()
		end)
	config.args.description = ACH:Description(L["Equipment summary for LibDataBroker displays. In ElvUI, select LDB: ReforgedArmory for a panel."], 0)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 1)
	config.args.spacer = ACH:Spacer(1.5, 'full')
	config.args.showItemLevel = ACH:Toggle(L["Show Item Level"], nil, 2)
	config.args.showIssues = ACH:Toggle(L["Show Issue Count"], nil, 3)
	config.args.showDurability = ACH:Toggle(L["Show Lowest Durability"], nil, 4)
	config.args.useColors = ACH:Toggle(L["Status Colors"], nil, 5)
	config.args.lowDurability = ACH:Range(L["Low Durability Threshold"], L["Equipment at or below this percentage counts as a durability issue."], 6, { min = 0, max = 100, step = 1 })
	return config
end

local function HandleReplacement(newEnchantString)
	if not EnchantIDSelected or EnchantIDSelected == '' then return module:Print(L["No enchant ID selected."]) end
	local defaultEnchantString = E.Libs.GetEnchantList.LibGetEnchantDB[tonumber(EnchantIDSelected)]

	if newEnchantString and newEnchantString ~= '' then
		if defaultEnchantString then
			if defaultEnchantString ~= newEnchantString then
				E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] = newEnchantString
			else
				E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] = nil
				EnchantIDSelected = nil
			end
		else
			E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] = newEnchantString
		end
	elseif E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] then
		E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] = nil
		EnchantIDSelected = nil
	end

	module:UpdateOptions(nil, true)
end

function Engine.RefreshReplacementOptions()
    local group = Engine.Options.args.stringReplacement.args.abbreviations
    group.args = {}
    for key in pairs(E.global.reforgedArmory.enchantStrings.Abbreviations) do
        group.args[key] = { type = 'group', name = key, inline = true, args = {
            enabled = { type = 'toggle', order = 1, name = L["Use in This Profile"],
                get = function() return not E.db.reforgedArmory.enchant.disabledAbbreviations[key] end,
                set = function(_, value)
                    E.db.reforgedArmory.enchant.disabledAbbreviations[key] = not value or nil
                    module:UpdateOptions(nil, true)
                end },
            replacement = ACH:Input(L["Global Replacement Text"], nil, 2, nil, 'full',
                function() return E.global.reforgedArmory.enchantStrings.Abbreviations[key] end,
                function(_, value)
                    E.global.reforgedArmory.enchantStrings.Abbreviations[key] = value
                    module:UpdateOptions(nil, true)
                end, nil, nil, function(_, value)
                    for entry in pairs(E.global.reforgedArmory.enchantStrings.Abbreviations) do
                        if string.lower(entry) == string.lower(value) then return false end
                    end
                    return true
                end),
        } }
    end
end

local function GetLayoutPreviewOption(which)
	return {
		type = 'execute', order = 1, width = 1.5,
		name = function()
			local action = module:IsLayoutPreview(which) and ('|cffff3300'..L["Stop"]..'|r') or ('|cff00ff00'..L["Start"]..'|r')
			return string.format(L["Layout Preview (%s)"], action)
		end,
		desc = L["Open the Character or Inspect window, then start preview. Display settings still apply. Close the window or reload to stop. Preview state is not saved."],
		func = function() module:SetLayoutPreview(which, not module:IsLayoutPreview(which)) end,
	}
end


local function GetTransmogOptions(which)
	local page = which == 'character' and 'Character' or 'Inspect'
	local config = ACH:Group(L["Transmog Indicator"], nil, 6, nil,
		function(info) return actionPath(info, which, 'transmog') end,
		function(info, ...) actionPath(info, which, 'transmog', nil, ...) end,
		function() return not E.db.reforgedArmory[which].enable end,
		function() return not module:HasTransmogSupport(page) end)
	config.args.description = ACH:Description(L["Mark items with an applied appearance. Hover the indicator to view the appearance item."], 0)
	config.args.enable = ACH:Toggle(L["Enable"], nil, 1)
	config.args.spacer = ACH:Spacer(1.5, 'full')
	local function disabled() return not E.db.reforgedArmory[which].transmog.enable end
	local function textureHidden() return E.db.reforgedArmory[which].transmog.style == 'BAR' end
	config.args.style = ACH:Select(L["Style"], nil, 1.75, { TEXTURE = L["Texture"], BAR = L["Edge Bar"] }, nil, nil, nil, nil, disabled)
	config.args.texture = ACH:Select(L["Texture"], L["Textures use matching bounds, keeping size and offsets consistent when switching."], 2, {
		FILLED = L["Filled Corner"], BRACKET = L["Corner Bracket"], THIN_BRACKET = L["Thin Corner Bracket"],
		DOT = L["Dot"],
	}, nil, nil, nil, nil, disabled, textureHidden)
	config.args.anchorPoint = ACH:Select(L["Corner"], L["Automatic mirrors the marker between the outer bottom corners of the equipment columns."], 3, {
		AUTO = L["Automatic"], TOPLEFT = L["Top Left"], TOPRIGHT = L["Top Right"], BOTTOMLEFT = L["Bottom Left"], BOTTOMRIGHT = L["Bottom Right"],
	}, nil, nil, nil, nil, disabled, textureHidden)
	config.args.color = ACH:Color(L["Color"], L["Tint used for the transmog marker and optional glow."], 4, true, nil, nil, nil, disabled)
	config.args.size = ACH:Range(L["Size"], nil, 5, { min = 8, max = 32, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.xOffset = ACH:Range(L["X-Offset"], nil, 6, { min = -50, max = 50, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.yOffset = ACH:Range(L["Y-Offset"], nil, 7, { min = -50, max = 50, step = 1 }, nil, nil, nil, disabled, textureHidden)
	config.args.glowSpacer = ACH:Spacer(8, 'full')
	config.args.glow = ACH:Toggle(L["Glow"], L["Show a soft pulsing glow around items with an applied appearance."], 9, nil, nil, nil, nil, nil, disabled)
	config.args.glowOffset = ACH:Range(L["Glow Offset"], nil, 10, { min = 0, max = 8, step = 1 }, nil, nil, nil,
		function() return disabled() or not E.db.reforgedArmory[which].transmog.glow end)
	local bar = ACH:Group(L["Edge Bar"], nil, 11, 'tab', nil, nil, disabled, function() return not textureHidden() end)
	config.args.bar = bar
	bar.args.side = IndicatorBarControls(which, 'transmog', L["Side Slots"], 'bar', Engine.Durability.Bar.SideSlotsValidAnchorPoints.SLOT, 1)
	local weaponAnchors = Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT
	bar.args.MainHandSlot = IndicatorBarControls(which, 'transmog', L["Main Hand Slot"], 'bar,MainHandSlot', weaponAnchors, 2)
	bar.args.SecondaryHandSlot = IndicatorBarControls(which, 'transmog', L["Off Hand Slot"], 'bar,SecondaryHandSlot', weaponAnchors, 3)
	bar.args.RangedSlot = IndicatorBarControls(which, 'transmog', L["Ranged Slot"], 'bar,RangedSlot', weaponAnchors, 4)
	bar.args.RangedSlot.hidden = function() return not _G[page..'RangedSlot'] end
	return config
end

function Engine.BuildOptions()
    if Engine.Options then return Engine.Options end
    local Armory = ACH:Group(module.Title or 'ReforgedArmory', nil, 6, 'tab')
    Engine.Options = Armory

	--* Character Frame
	local Character = ACH:Group(L["Character"], nil, 0)
	Armory.args.character = Character
	Character.args.enable = ACH:Toggle(L["Enable"], nil, 0, nil, nil, nil, function(info) return E.db.reforgedArmory.character.enable end, function(info, value) E.db.reforgedArmory.character.enable = value module:ToggleItemLevelInfo() end)
	Character.args.layoutPreview = GetLayoutPreviewOption('Character')
	Character.args.avgItemLevel = GetOptionsTable_AvgItemLevelGroup('character', 'avgItemLevel')
	Character.args.durability = GetOptionsTable_DurabilityGroup('character', 'durability')
	Character.args.enchant = GetOptionsTable_EnchantGroup('character', 'enchant')
	Character.args.expandButton = GetOptionsTable_ExpandButton('character', 'expandButton')
	Character.args.gems = GetOptionsTable_Gems('character', 'gems')
	Character.args.itemLevel = GetOptionsTable_ItemLevelGroup('character', 'itemLevel')
	Character.args.levelText = GetOptionsTable_LevelText('character', 'levelText')
	Character.args.model = GetOptionsTable_Model('character', 'model')
	Character.args.slotBackground = GetOptionsTable_SlotBackground('character', 'slotBackground')
	Character.args.warningIndicator = GetOptionsTable_WarningIndicator('character', 'warningIndicator')
	Character.args.summary = GetEquipmentSummaryOptions('character')
	Character.args.transmog = GetTransmogOptions('character')
	Character.args.stats = Engine.BuildStatsOptions()

	--* Inspect Frame
    local Inspect = ACH:Group(L["Inspect"], nil, 1)
	Armory.args.inspect = Inspect
	Inspect.args.enable = ACH:Toggle(L["Enable"], nil, 0, nil, nil, nil, function(info) return E.db.reforgedArmory.inspect.enable end, function(info, value) E.db.reforgedArmory.inspect.enable = value module:ToggleItemLevelInfo() end)
	Inspect.args.layoutPreview = GetLayoutPreviewOption('Inspect')
	Inspect.args.avgItemLevel = GetOptionsTable_AvgItemLevelGroup('inspect', 'avgItemLevel')
	Inspect.args.enchant = GetOptionsTable_EnchantGroup('inspect', 'enchant')
	Inspect.args.gems = GetOptionsTable_Gems('inspect', 'gems')
	Inspect.args.itemLevel = GetOptionsTable_ItemLevelGroup('inspect', 'itemLevel')
	Inspect.args.levelText = GetOptionsTable_LevelText('inspect', 'levelText')
	Inspect.args.slotBackground = GetOptionsTable_SlotBackground('inspect', 'slotBackground')
	Inspect.args.warningIndicator = GetOptionsTable_WarningIndicator('inspect', 'warningIndicator')
	Inspect.args.summary = GetEquipmentSummaryOptions('inspect')
	Inspect.args.transmog = GetTransmogOptions('inspect')
	for _, page in ipairs({ 'character', 'inspect' }) do
		for _, section in ipairs({ 'enchant', 'gems', 'summary' }) do
			local which, groupName = page, section
			local args = Armory.args[which].args[groupName].args
			args.resetSpacer = ACH:Spacer(999, 'full')
			args.reset = {
				type = 'execute', name = L["Reset Section"], order = 1000,
				desc = L["Restore this section's default settings for this window."],
				confirm = true,
				confirmText = L["Reset this section to its defaults? Other settings are kept."],
				disabled = false,
				func = function() module:ResetSection(which, groupName) end,
			}
		end
	end
	Inspect.args.copyCharacter = {
		type = 'execute', name = L["Copy Character Settings"], order = 99,
		desc = L["Copy shared layout and warning settings from Character. Character-only settings are omitted."],
		confirm = true,
		confirmText = L["Replace shared Inspect settings with Character settings? Inspect anchors stay valid."],
		func = function() module:CopyCharacterToInspect() end,
	}

	--* Enchant String Replacement
	local StringReplacement = ACH:Group(L["Enchant Strings"], nil, 2)
	Armory.args.stringReplacement = StringReplacement
	StringReplacement.args.header3 = ACH:Header(L["Direct Enchant String Replacement"], 21)
	StringReplacement.args.scope = ACH:Description(L["Replacement text is global. Usage toggles affect only the current profile."], 20)
	StringReplacement.args.desc = ACH:Description(L["Replace displayed enchant text by enchant ID. Hover an enchanted item to find its ID. Replacements can also name enchants missing from the bundled database."], 22, 'medium')
	StringReplacement.args.spacer1 = ACH:Spacer(24, 'full')
	StringReplacement.args.selectID = ACH:Input(L["Enchant ID"], L["Hover an enchanted item in Character or Inspect to view its enchant ID. Enable Enchant ID Tooltip Info and disable Missing Only to show IDs already in the database."], 25, nil, nil, function() return EnchantIDSelected end, function(info, value) EnchantIDSelected = value end, nil, nil, function(_, value) local id = tonumber(value) return (id and id > 0 and id == math.floor(id)) and true or L["Enter a positive enchant ID."] end)
	StringReplacement.args.string = ACH:Input(function() local enchantName = EnchantIDSelected and EnchantIDSelected ~= '' and E.Libs.GetEnchantList.LibGetEnchantDB[tonumber(EnchantIDSelected)] if EnchantIDSelected and EnchantIDSelected ~= '' then return format(L["|cFFCA3C3CDefault String|r: |cff00fc00%s|r"], enchantName or L["Not In Database"]) else return L["No Enchant ID Selected"] end end, function() if EnchantIDSelected and EnchantIDSelected ~= '' then return format(L["|cFFCA3C3CEnchant ID:|r |cffFFD100%s|r|n|cFFCA3C3CModified String:|r |cff00fc00%s|r"], EnchantIDSelected, E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] or L["Not Modified"]) end return '' end, 26, nil, 'full', function() return EnchantIDSelected and EnchantIDSelected ~= '' and (E.global.reforgedArmory.enchantStrings.UserReplaced[tonumber(EnchantIDSelected)] or E.Libs.GetEnchantList.LibGetEnchantDB[tonumber(EnchantIDSelected)]) or nil end, function(_, value) HandleReplacement(value) end, function() if not EnchantIDSelected or EnchantIDSelected == '' then return true end return false end)

	StringReplacement.args.useReplacement = ACH:Toggle(L["Use in This Profile"], nil, 27, nil, nil, 'full',
		function() return not E.db.reforgedArmory.enchant.disabledReplacements[tonumber(EnchantIDSelected)] end,
		function(_, value)
			E.db.reforgedArmory.enchant.disabledReplacements[tonumber(EnchantIDSelected)] = not value or nil
			module:UpdateOptions(nil, true)
		end, function()
			local id = tonumber(EnchantIDSelected)
			return not id or E.global.reforgedArmory.enchantStrings.UserReplaced[id] == nil
		end)
	StringReplacement.args.header4 = ACH:Header(L["Enchant Abbreviations"], 30)
	StringReplacement.args.desc2 = ACH:Description(L["Replace parts of displayed enchant text with abbreviations. Direct enchant ID replacements take priority and are not abbreviated."], 31, 'medium')
	StringReplacement.args.spacer2 = ACH:Spacer(32, 'full')
	StringReplacement.args.abbreviate = ACH:Toggle(L["Abbreviate"], L["Use abbreviations for displayed enchant text."], 33, nil, nil, nil, function() return E.db.reforgedArmory.enchant.abbreviate end, function(info, value) E.db.reforgedArmory.enchant.abbreviate = value module:UpdateOptions(nil, true) end)
	StringReplacement.args.spacer3 = ACH:Spacer(34, 'full')
	StringReplacement.args.abbreviations = ACH:Group(L["Abbreviations"], nil, 35, nil, function(info) return actionPath(info, 'enchant', 'abbreviations') end, function(info, ...) actionPath(info, 'enchant', 'abbreviations', nil, ...) end)
	StringReplacement.args.abbreviations.inline = true
	StringReplacement.args.abbreviations.args = {}
	Engine.RefreshReplacementOptions()
	Armory.args.profiles = E.Libs.AceDBOptions:GetOptionsTable(module.Database)
	Armory.args.profiles.order = 90
	Armory.args.sharing = Engine.BuildSharingOptions()
	Armory.args.datatext = GetDatatextOptions()
	return Armory
end

function Engine.AttachDataTextOptions()
	local elv = Engine.ElvUI
	local data = elv and elv.Options and elv.Options.args and elv.Options.args.datatexts
	local settings = data and data.args and data.args.settings and data.args.settings.args
	if not settings or not Engine.Options or not module.Broker then return end
	local group = settings.LDB_ReforgedArmory
	if not group then
		group = { type = 'group', name = 'LDB: ReforgedArmory', args = {} }
		settings.LDB_ReforgedArmory = group
	end
	local source = Engine.Options.args.datatext
	-- Keep the host's Label/Icon/Text controls and its settings store intact.
	group.args.reforgedArmory = { type = 'group', name = 'ReforgedArmory', order = 50,
		inline = true, args = source.args, get = source.get, set = source.set }
end

function Engine.OpenOptions(section)
	Engine.RefreshElvUI()
	local elv = Engine.ElvUI
	if elv and type(elv.ToggleOptions) == 'function' then
		local path = section == 'datatext' and 'datatexts,settings,LDB_ReforgedArmory'
			or ('rrp,'..ELVUI_OPTIONS_KEY..(section and ','..section or ''))
		elv:ToggleOptions(path)
		return
	end
	E.Libs.AceConfigDialog:Open(AddOnName)
	if section then E.Libs.AceConfigDialog:SelectGroup(AddOnName, section) end
end

local function GetMainCategory(elv)
	local locale = ElvUI[2] or L
	local function text(key, fallback)
		return locale[key] or fallback
	end

	local category = elv.Options.args.rrp
	if not category then
		category = ACH:Group('|cff00FF98Repooc Reforged|r |cffA330C9'..text("Plugins", L["Plugins"])..'|r', nil, 6)
		elv.Options.args.rrp = category
	end

	-- Fill missing sections independently; plugin load order is not guaranteed.
	category.args = category.args or {}
	local help = category.args.help or ACH:Group(text("Help", L["Help"]), nil, 99)
	category.args.help = help
	help.args = help.args or {}
	if not help.args.support then
		help.args.support = ACH:Group(text("Support", L["Support"]), nil, 1)
		help.args.support.inline = true
	end
	local support = help.args.support
	support.args = support.args or {}
	local links = {
		{ 'curse', text("Addons on CurseForge", L["Addons on CurseForge"]), 'https://legacy.curseforge.com/members/repooc/projects' },
		{ 'wago', text("Addons on Wago", L["Addons on Wago"]), 'https://addons.wago.io/user/Repooc' },
		{ 'discord', text("Discord", L["Discord"]), 'https://repoocreforged.dev/discord' }
	}
	for index, link in ipairs(links) do
		local url = link[3]
		if not support.args[link[1]] then
			support.args[link[1]] = {
				type = 'execute', name = link[2], order = index,
				func = function() elv:StaticPopup_Show('ELVUI_EDITBOX', nil, nil, url) end
			}
		end
	end

	if not (help.args.supporters and help.args.supporters.args and help.args.supporters.args.string) then
		local function gradient(name, ...)
			return elv.TextGradient and elv:TextGradient(name, ...) or name
		end

		local supporters = {
			'|cFF08E8DEBotanica|r',
			gradient('Eltreum', 0.50, 0.70, 1, 0.67, 0.95, 1),
			'Jiberish',
			gradient('Simpy but my name needs to be longer.', 0.18, 1.00, 0.49, 0.32, 0.85, 1.00, 0.55, 0.38, 0.85, 1.00, 0.55, 0.71, 1.00, 0.68, 0.32),
			'|cFFb8bb26Thurin|r',
			'Tsxy'
		}
		table.sort(supporters, function(a, b)
			return a:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '') < b:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
		end)
		if not help.args.supporters then
			help.args.supporters = ACH:Group(text("Supporters", L["Supporters"]), nil, 8)
			help.args.supporters.inline = true
		end
		help.args.supporters.args = help.args.supporters.args or {}
		help.args.supporters.args.string = ACH:Description('|cff00FF98Repooc Reforged|r |cffA330C9'..text("Community", L["Community"])..'|r|n'..table.concat(supporters, '|n'), 1, 'medium')
	end

	return category
end

function Engine.RegisterOptions()
    local options = Engine.BuildOptions()
    E.Libs.AceConfig:RegisterOptionsTable(AddOnName, options)
    E.Libs.AceConfigDialog:SetDefaultSize(AddOnName, 900, 650)
    module:RegisterChatCommand('ra', function() Engine.OpenOptions() end)
    module:RegisterChatCommand('reforgedarmory', function() Engine.OpenOptions() end)
    Engine.SettingsCategory = E.Libs.AceConfigDialog:AddToBlizOptions(AddOnName, 'ReforgedArmory')

    local elv = Engine.ElvUI
    local plugins = elv and elv.Libs and elv.Libs.EP
    if plugins then
        plugins:RegisterPlugin(AddOnName, function()
            local category = GetMainCategory(elv)
            category.args[ELVUI_OPTIONS_KEY] = options
            Engine.AttachDataTextOptions()
        end, nil, module.Version)
    end
end
