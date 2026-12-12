local _, Engine = ...
local module = Engine.module
local unpack = unpack or table.unpack
local E = {
    Libs = {},
    db = {},
    global = {},
    private = { skins = { blizzard = { enable = false } } },
    media = { bordercolor = { 0.2, 0.2, 0.2 }, hexvaluecolor = '|cff16c3f2', blankTex = 'Interface\\Buttons\\WHITE8X8' },
    Border = 1,
    TexCoords = { 0.08, 0.92, 0.08, 0.92 },
    InfoColor = '|cff16c3f2',
    Mists = WOW_PROJECT_MISTS_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_MISTS_CLASSIC or false,
}
Engine.Runtime = E

for _, name in ipairs({ 'AceConfig-3.0', 'AceConfigDialog-3.0', 'AceConfigRegistry-3.0', 'AceGUI-3.0', 'AceDBOptions-3.0' }) do
    E.Libs[name:gsub('%-3%.0$', '')] = LibStub(name)
end
E.Libs.GetEnchantList = LibStub('LibGetEnchant-1.0-ReforgedArmory')

-- SharedMedia is optional; native fonts and textures keep a bare installation usable.
local fallbackMedia = {
    font = { ['Friz Quadrata TT'] = STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF', ['PT Sans Narrow'] = STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF' },
    statusbar = { Blizzard = 'Interface\\TargetingFrame\\UI-StatusBar' },
}
local media = {}
function media:Fetch(kind, name)
    local shared = LibStub('LibSharedMedia-3.0', true)
    if shared then return shared:Fetch(kind, name) end
    local values = fallbackMedia[kind] or fallbackMedia.font
    return values[name] or select(2, next(values))
end

function media:HashTable(kind)
    local shared = LibStub('LibSharedMedia-3.0', true)
    return shared and shared:HashTable(kind) or fallbackMedia[kind] or {}
end

function media:List(kind)
    local names = {}
    for name in pairs(self:HashTable(kind)) do names[#names + 1] = name end
    table.sort(names)
    return names
end
E.Libs.LSM = media

function E:GetModule() return module end

function E:Delay(seconds, callback, ...)
    local args, count = { ... }, select('#', ...)
    return module:ScheduleTimer(function() callback(unpack(args, 1, count)) end, seconds)
end

function E:ColorGradient(percent, ...)
    local colors, count = { ... }, select('#', ...) / 3
    percent = math.max(0, math.min(1, percent or 0))
    if count < 2 then return unpack(colors) end
    local position = percent * (count - 1)
    local index = math.min(math.floor(position), count - 2)
    local fraction = position - index
    local offset = index * 3
    return colors[offset + 1] + (colors[offset + 4] - colors[offset + 1]) * fraction,
        colors[offset + 2] + (colors[offset + 5] - colors[offset + 2]) * fraction,
        colors[offset + 3] + (colors[offset + 6] - colors[offset + 3]) * fraction
end

local function ItemInfo(link)
    local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if getInfo and link then return getInfo(link) end
end

local function UsesRangedSlot()
    local id = WOW_PROJECT_ID
    return id == WOW_PROJECT_CLASSIC or id == WOW_PROJECT_BURNING_CRUSADE_CLASSIC
        or (WOW_PROJECT_CAMELOT and id == WOW_PROJECT_CAMELOT)
        or id == WOW_PROJECT_WRATH_CLASSIC or id == WOW_PROJECT_CATACLYSM_CLASSIC
end

function E:CalculateAverageItemLevel(levels, unit)
    local total, count = 0, 0
    unit = unit or 'player'
    for slot = 1, (UsesRangedSlot() and 18 or 17) do
        if slot ~= 4 then
            if GetInventoryItemLink(unit, slot) and not tonumber(levels[slot]) then return end
            total, count = total + (tonumber(levels[slot]) or 0), count + 1
        end
    end
    -- A two-handed weapon occupies both weapon positions when offhand is empty.
    local mainLink = GetInventoryItemLink(unit, 16)
    local offLink = GetInventoryItemLink(unit, 17)
    local equipLoc = mainLink and select(9, ItemInfo(mainLink))
    if not offLink and equipLoc == 'INVTYPE_2HWEAPON' then total = total + (tonumber(levels[16]) or 0) end
    return count > 0 and math.floor(total / count + 0.5) or nil
end

function E:GetPlayerItemLevel()
    local getAverage = GetAverageItemLevel or C_PaperDollInfo and C_PaperDollInfo.GetAverageItemLevel
    if getAverage then
        local total, equipped = getAverage()
        if type(equipped) == 'number' and equipped > 0 then
            return math.floor((total or equipped) + 0.5), math.floor(equipped + 0.5)
        end
    end
    local levels = {}
    local getDetailed = C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
    for slot = 1, 18 do
        local link = GetInventoryItemLink('player', slot)
        if link then levels[slot] = getDetailed and getDetailed(link) or select(4, ItemInfo(link)) end
    end
    local average = self:CalculateAverageItemLevel(levels, 'player')
    return average, average
end

-- Only addon-created regions receive convenience methods. Blizzard objects and
-- global frame metatables remain untouched, including when ElvUI is absent.
local methods = {}
function methods:Size(width, height) self:SetSize(width, height or width) end

function methods:Width(width) self:SetWidth(width) end

function methods:Height(height) self:SetHeight(height) end

function methods:Point(...) self:SetPoint(...) end

function methods:SetInside(parent, x, y)
    parent, x, y = parent or self:GetParent(), x or 0, y or 0
    self:ClearAllPoints()
    self:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -y)
    self:SetPoint('BOTTOMRIGHT', parent, 'BOTTOMRIGHT', -x, y)
end

function methods:SetOutside(parent, x, y)
    parent, x, y = parent or self:GetParent(), x or 1, y or 1
    self:ClearAllPoints()
    self:SetPoint('TOPLEFT', parent, 'TOPLEFT', -x, y)
    self:SetPoint('BOTTOMRIGHT', parent, 'BOTTOMRIGHT', x, -y)
end

function methods:SetTemplate()
    if not self.SetBackdrop then return end
    self:SetBackdrop({ bgFile = E.media.blankTex, edgeFile = E.media.blankTex, edgeSize = 1 })
    self:SetBackdropColor(0.06, 0.06, 0.06, 0.9)
    self:SetBackdropBorderColor(unpack(E.media.bordercolor))
end

local FontStyles = {
	NONE = { '', false },
	OUTLINE = { 'OUTLINE', false },
	THICKOUTLINE = { 'THICKOUTLINE', false },
	MONOCHROME = { 'MONOCHROME', false },
	MONOCHROMEOUTLINE = { 'MONOCHROME,OUTLINE', false },
	MONOCHROMETHICKOUTLINE = { 'MONOCHROME,THICKOUTLINE', false },
	SHADOW = { '', true },
	SHADOWOUTLINE = { 'OUTLINE', true },
	SHADOWTHICKOUTLINE = { 'THICKOUTLINE', true },
	['MONOCHROME,OUTLINE'] = { 'MONOCHROME,OUTLINE', false },
	['MONOCHROME,THICKOUTLINE'] = { 'MONOCHROME,THICKOUTLINE', false },
}

function Engine.ApplyFont(region, font, size, flags)
	local style = FontStyles[flags] or FontStyles.NONE
	font = font or STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF'
	if not region:SetFont(font, size or 12, style[1]) then
		region:SetFont(STANDARD_TEXT_FONT or 'Fonts\\FRIZQT__.TTF', size or 12, style[1])
	end
	region:SetShadowColor(0, 0, 0, 1)
	region:SetShadowOffset(style[2] and 1 or 0, style[2] and -1 or 0)
end

function methods:FontTemplate(font, size, flags)
	Engine.ApplyFont(self, font, size, flags)
end

local function Decorate(region)
    for name, method in pairs(methods) do region[name] = method end
    return region
end

function Engine.CreateFrame(kind, name, parent, template, ...)
    if BackdropTemplateMixin and not (template and template:find('BackdropTemplate', 1, true)) then
        template = template and (template .. ',BackdropTemplate') or 'BackdropTemplate'
    end
    local frame = CreateFrame(kind, name, parent, template, ...)
    if Engine.ElvUI and type(frame.SetTemplate) == 'function' then
        frame.ElvUISetTemplate = frame.SetTemplate
    end
    return Decorate(frame)
end

function Engine.CreateTexture(parent, ...) return Decorate(parent:CreateTexture(...)) end

function Engine.CreateFontString(parent, ...) return Decorate(parent:CreateFontString(...)) end

Engine.ScanTooltip = CreateFrame('GameTooltip', 'RA_ScanTooltip', UIParent, 'GameTooltipTemplate')
E.ScanTooltip = Engine.ScanTooltip

function Engine.RefreshElvUI()
    local actual = type(ElvUI) == 'table' and ElvUI[1]
    Engine.ElvUI = actual
    if not actual then return end
    if actual.private and actual.private.skins then E.private.skins = actual.private.skins end
    if actual.media then
        E.media.bordercolor = actual.media.bordercolor or E.media.bordercolor
        E.media.hexvaluecolor = actual.media.hexvaluecolor or E.media.hexvaluecolor
    end
    E.Border = actual.Border or 1
end

function Engine.NotifyOptionsChanged()
	E.Libs.AceConfigRegistry:NotifyChange(Engine.Name)
	local elv = Engine.ElvUI
	local registry = elv and elv.Libs and elv.Libs.AceConfigRegistry
	if registry then registry:NotifyChange('ElvUI') end
end

Engine.RefreshElvUI()
