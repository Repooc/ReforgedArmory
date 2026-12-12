local _, Engine = ...
local module, L = Engine.module, Engine.L
local PREFIX = '!ReforgedArmory:1!'
local MAX_TEXT, MAX_DATA = 16384, 131072
local flavors = { [1] = 'Retail', [2] = 'Classic', [5] = 'Burning Crusade',
    [11] = 'Wrath', [14] = 'Cataclysm', [18] = 'Forever', [19] = 'Mists' }

function module:IsProfileSharingAvailable()
    if not C_EncodingUtil or not Enum or not Enum.CompressionMethod or not Enum.CompressionLevel then return false end
    for _, name in ipairs({ 'SerializeCBOR', 'DeserializeCBOR', 'CompressString',
        'DecompressString', 'EncodeBase64', 'DecodeBase64' }) do
        if type(C_EncodingUtil[name]) ~= 'function' then return false end
    end
    return true
end

function module:GetProfileGameFlavor()
    return flavors[WOW_PROJECT_ID] or tostring(WOW_PROJECT_ID)
end

local function fail()
    error(L["Invalid or unsupported profile settings."], 0)
end

local function text(value, limit, allowEmpty)
    return type(value) == 'string' and #value <= limit and (allowEmpty or #value > 0)
        and not value:find('[%z\1-\31\127]')
end

local function enchantID(key)
    return type(key) == 'number' and key > 0 and key <= 10000000 and key == math.floor(key)
end

local alignments = { LEFT = true, CENTER = true, RIGHT = true, LASTTAB = true }

local function statsEntry(source, category)
	if type(source) ~= 'table' then fail() end
	local allowed = category and { hidden = true, collapsed = true, order = true, stats = true }
		or { hidden = true, order = true }
	for key in pairs(source) do if not allowed[key] then fail() end end
	local result = { hidden = false, order = 1 }
	for _, key in ipairs(category and { 'hidden', 'collapsed' } or { 'hidden' }) do
		local value = source[key]
		if value ~= nil and type(value) ~= 'boolean' then fail() end
		result[key] = value or false
	end
	local order = source.order or 1
	if type(order) ~= 'number' or order ~= order or order < 1 or order > 1000 or order ~= math.floor(order) then fail() end
	result.order = order
	return result
end

local function statsCategories(source)
	if type(source) ~= 'table' then fail() end
	local result, count = {}, 0
	for key, category in pairs(source) do
		count = count + 1
		if count > 50 or not text(key, 80) or not key:match('^[%w_]+$') then fail() end
		local entry = statsEntry(category, true)
		entry.stats = {}
		if category.stats ~= nil and type(category.stats) ~= 'table' then fail() end
		local rows = 0
		for stat, options in pairs(category.stats or {}) do
			rows = rows + 1
			if rows > 100 or not text(stat, 80) or not stat:match('^[%w_]+$') then fail() end
			entry.stats[stat] = statsEntry(options, false)
		end
		result[key] = entry
	end
	return result
end

local function renderingValue(key, value, parent, section)
	local allowed
	if key == 'anchorPoint' then
		if parent == 'transmog' or parent == 'warningIndicator' then
			allowed = { AUTO = true, TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
		elseif section == 'transmog' or section == 'warningIndicator' then
			allowed = parent == 'bar' and Engine.Durability.Bar.SideSlotsValidAnchorPoints.SLOT
				or Engine.Durability.Bar.MHOHRangedSlotsValidAnchorPoints.SLOT
		elseif section == 'durability' then
			if parent == 'textOnly' then
				allowed = { TOPLEFT = true, TOPRIGHT = true, CENTER = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
			else
				allowed = Engine.Durability.Bar.SideSlotsValidAnchorPoints.SLOT
			end
		elseif parent == 'enchant' then
			allowed = Engine.Values.SIDE_SLOTS_ANCHORPOINTS
		else
			allowed = Engine.Values.MIRROR_ANCHORPOINT
		end
	elseif key == 'growthDirection' then
		allowed = parent == 'enchant' and Engine.Values.SIDE_SLOTS_DIRECTION_TO_POINT.LEFT or Engine.Values.DIRECTION_TO_POINT
	elseif key == 'alignment' then
		allowed = alignments
	elseif key == 'hoverMode' and parent == 'enchant' then
		allowed = { EXPAND = true, TOOLTIP = true }
	elseif key == 'style' and parent == 'durability' then
		allowed = { BAR = true, TEXT = true }
	elseif key == 'style' and parent == 'warningIndicator' then
		allowed = { BAR = true, ICON = true }
	elseif key == 'style' and parent == 'transmog' then
		allowed = { TEXTURE = true, BAR = true }
	elseif key == 'texture' and parent == 'warningIndicator' then
		allowed = { ALERT = true, QUEST = true, FILLED = true, BRACKET = true, THIN_BRACKET = true, DOT = true }
	elseif key == 'texture' and parent == 'transmog' then
		allowed = { FILLED = true, BRACKET = true, THIN_BRACKET = true, DOT = true }
	elseif (parent == 'stats' or parent == 'nativeItemLevel') and (key == 'labelAlignment' or key == 'valueAlignment' or key == 'headerAlignment') then
		allowed = { LEFT = true, CENTER = true, RIGHT = true }
	end
	if allowed and not allowed[value] then fail() end
end

-- Copy only known settings. Defaults supply omitted fields without retaining
-- deserialized references, cycles, metatables, or unknown executable data.
local function settings(source, defaults, exporting, parent, section)
    if type(source) ~= 'table' then fail() end
    local result = {}
    for key in pairs(source) do
        if defaults[key] == nil and not exporting then fail() end
    end
    for key, default in pairs(defaults) do
        local value = source[key]
        if value == nil then value = default end
        if key == 'categories' and parent == 'stats' then
            result[key] = statsCategories(value)
        elseif key == 'excludedSlots' or key == 'disabledReplacements' or key == 'disabledAbbreviations' then
            if type(value) ~= 'table' then fail() end
            local map, count = {}, 0
            for entry, disabled in pairs(value) do
                count = count + 1
                if count > 1000 or type(disabled) ~= 'boolean' then fail() end
                if key == 'excludedSlots' then
                    if type(entry) ~= 'number' or entry < 1 or entry > 19 or entry ~= math.floor(entry) then fail() end
                elseif key == 'disabledReplacements' then
                    if not enchantID(entry) then fail() end
                elseif not text(entry, 256) then fail() end
                if disabled then map[entry] = true end
            end
            result[key] = map
        elseif type(default) == 'table' then
            local childSection = (key == 'enchant' or key == 'durability' or key == 'summary' or key == 'transmog' or key == 'warningIndicator') and key or section
            result[key] = settings(value, default, exporting, key, childSection)
        else
            if type(value) ~= type(default) then fail() end
            if type(value) == 'number' then
                if value ~= value or math.abs(value) > 10000 then fail() end
                if key == 'r' or key == 'g' or key == 'b' or key == 'a' then
                    if value < 0 or value > 1 then fail() end
                elseif key == 'fontSize' or key == 'size' then
                    if value <= 0 then fail() end
                elseif key == 'thickness' then
                    if value < 0 then fail() end
                elseif key == 'maxWidth' then
                    if value < 0 or value > 600 then fail() end
                elseif key == 'labelSize' or key == 'valueSize' or key == 'headerSize' then
                    if value < 6 or value > 32 then fail() end
                elseif key == 'rowSpacing' then
                    if value < 0 or value > 20 then fail() end
                elseif key == 'categorySpacing' then
                    if value < 0 or value > 40 then fail() end
                elseif parent == 'stats' and key == 'valueWidth' then
                    if value < 24 or value > 120 then fail() end
                elseif parent == 'stats' and key == 'columnSpacing' then
                    if value < 0 or value > 30 then fail() end
                elseif parent == 'stats' and key == 'horizontalPadding' then
                    if value < 0 or value > 20 then fail() end
                elseif parent == 'stats' and key == 'headerPadding' then
                    if value < 0 or value > 16 then fail() end
                elseif parent == 'transmog' and key == 'glowOffset' then
                    if value < 0 or value > 8 then fail() end
                end
            elseif type(value) == 'string' then
                if not text(value, 256, true) then fail() end
                renderingValue(key, value, parent, section)
            end
            result[key] = value
        end
    end
    return result
end

local function profileSettings(source, exporting)
    return settings(source, Engine.ProfileDefaults.reforgedArmory, exporting)
end

local function replacementSettings(source)
    if type(source) ~= 'table' then fail() end
    for key in pairs(source) do
        if key ~= 'UserReplaced' and key ~= 'Abbreviations' then fail() end
    end
    local result = { UserReplaced = {}, Abbreviations = {} }
    for kind, entries in pairs(result) do
        if type(source[kind]) ~= 'table' then fail() end
        local count = 0
        for key, value in pairs(source[kind]) do
            count = count + 1
            if count > 1000 or not text(value, 1024, true) then fail() end
            if kind == 'UserReplaced' then
                if not enchantID(key) then fail() end
            elseif not text(key, 256) then fail() end
            entries[key] = value
        end
    end
    return result
end

local function encode(payload)
    if not text(payload.profileName, 80) or not text(payload.addonVersion, 80)
        or not text(payload.gameFlavor, 80) then fail() end
    local serialized = C_EncodingUtil.SerializeCBOR(payload)
    if #serialized > MAX_DATA then fail() end
    local compressed = C_EncodingUtil.CompressString(serialized, Enum.CompressionMethod.Zlib, Enum.CompressionLevel.OptimizeForSize)
    local encoded = PREFIX .. C_EncodingUtil.EncodeBase64(compressed)
    if #encoded > MAX_TEXT then fail() end
    return encoded
end

function module:ExportProfile(includeReplacements)
    if not self:IsProfileSharingAvailable() then return nil, L["Profile sharing requires an updated game client."] end
    local ok, result = pcall(function()
        local payload = {
            formatVersion = 1, addonVersion = self.Version,
            gameFlavor = self:GetProfileGameFlavor(), profileName = self.Database:GetCurrentProfile(),
            profile = profileSettings(self.Database.profile, true),
        }
        if includeReplacements then
            local definitions = self.Database.global.enchantStrings
            local enabled = { UserReplaced = {}, Abbreviations = {} }
            local usage = payload.profile.enchant
            for key, value in pairs(definitions.UserReplaced) do
                if not usage.disabledReplacements[key] then enabled.UserReplaced[key] = value end
            end
            for key, value in pairs(definitions.Abbreviations) do
                if not usage.disabledAbbreviations[key] then enabled.Abbreviations[key] = value end
            end
            payload.replacements = replacementSettings(enabled)
        end
        return encode(payload)
    end)
    if ok then return result end
    return nil, L["Unable to export these profile settings."]
end

function module:DecodeProfile(input)
    if not self:IsProfileSharingAvailable() then return nil, L["Profile sharing requires an updated game client."] end
    if type(input) ~= 'string' or #input > MAX_TEXT * 2 then return nil, L["Invalid profile string or unsupported format version."] end
    input = input:gsub('%s', '')
    if #input > MAX_TEXT or input:sub(1, #PREFIX) ~= PREFIX then
        return nil, L["Invalid profile string or unsupported format version."]
    end
    local ok, result = pcall(function()
        local encoded = input:sub(#PREFIX + 1)
        if #encoded == 0 or #encoded % 4 ~= 0 or not encoded:match('^[a-zA-Z0-9+/]*=?=?$') then fail() end
        local decoded = C_EncodingUtil.DecodeBase64(encoded)
        if not decoded then fail() end
        local serialized = C_EncodingUtil.DecompressString(decoded, Enum.CompressionMethod.Zlib)
        if not serialized or #serialized > MAX_DATA then fail() end
        local payload = C_EncodingUtil.DeserializeCBOR(serialized)
        if type(payload) ~= 'table' then fail() end
        if payload.formatVersion ~= 1 or not text(payload.addonVersion, 80)
            or not text(payload.gameFlavor, 80) or not text(payload.profileName, 80) then fail() end
        local clean = { formatVersion = 1, addonVersion = payload.addonVersion,
            gameFlavor = payload.gameFlavor, profileName = payload.profileName,
            profile = profileSettings(payload.profile) }
        if payload.replacements ~= nil then clean.replacements = replacementSettings(payload.replacements) end
        return clean
    end)
    if ok then return result end
    return nil, L["Invalid or unsupported profile settings."]
end

function module:GetReplacementConflictCount(payload)
    local count = 0
    for kind, entries in pairs(payload.replacements or {}) do
        local existing = self.Database.global.enchantStrings[kind]
        for key, value in pairs(entries) do
            if existing[key] ~= nil and existing[key] ~= value then count = count + 1 end
        end
    end
    return count
end

function module:ImportProfile(input, name, includeReplacements, overwriteConflicts)
    local payload, message = self:DecodeProfile(input)
    if not payload then return nil, message end
    name = type(name) == 'string' and name:match('^%s*(.-)%s*$') or ''
    if not text(name, 80) or name:find('|', 1, true) then return nil, L["Enter a new profile name (1-80 characters)."] end
    for _, existing in ipairs(self.Database:GetProfiles()) do
        if existing == name then return nil, L["A profile with that name already exists."] end
    end
    if InCombatLockdown() then return nil, L["Leave combat before importing a profile."] end

    if includeReplacements and payload.replacements then
        local definitions = self.Database.global.enchantStrings
        for kind, entries in pairs(payload.replacements) do
            for key, value in pairs(entries) do
                if definitions[kind][key] == nil or overwriteConflicts then definitions[kind][key] = value end
            end
        end
        -- Definitions omitted by the sender must not activate recipient-only
        -- replacements in the imported profile. Other profiles retain their flags.
        for key in pairs(definitions.UserReplaced) do
            payload.profile.enchant.disabledReplacements[key] = payload.replacements.UserReplaced[key] == nil or nil
        end
        for key in pairs(definitions.Abbreviations) do
            payload.profile.enchant.disabledAbbreviations[key] = payload.replacements.Abbreviations[key] == nil or nil
        end
    end
    self.Database.profiles[name] = payload.profile
    self.Database:SetProfile(name)
    if Engine.RefreshReplacementOptions then Engine.RefreshReplacementOptions() end
    return name
end
