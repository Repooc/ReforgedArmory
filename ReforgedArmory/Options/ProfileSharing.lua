local _, Engine = ...
local module, L = Engine.module, Engine.L

function Engine.BuildSharingOptions()
    local exportText, importText, profileName, status = '', '', '', ''
    local includeExport, includeImport, overwrite = false, false, false
    local preview
    local function changed()
        Engine.Runtime.Libs.AceConfigRegistry:NotifyChange(Engine.Name)
    end

    local function previewText()
        if not preview then return status end
        local lines = {
            string.format(L["Profile: %s"], preview.profileName),
            string.format(L["Addon version: %s"], preview.addonVersion),
            string.format(L["Game flavor: %s"], preview.gameFlavor),
        }
        if preview.gameFlavor ~= module:GetProfileGameFlavor() then
            lines[#lines + 1] = L["This profile was exported from a different game flavor. Review settings after import."]
        end
        if preview.replacements then
            lines[#lines + 1] = string.format(L["Conflicting global replacement definitions: %d"], module:GetReplacementConflictCount(preview))
        else
            lines[#lines + 1] = L["No global replacement definitions included."]
        end
        return table.concat(lines, '\n')
    end
    return { type = 'group', name = L["Sharing"], order = 91, args = {
        description = { type = 'description', order = 0,
            name = L["Share your Character, Inspect, warning, datatext, and replacement usage settings. Import creates and activates a new profile; existing profiles are preserved."] },
        includeExport = { type = 'toggle', order = 1, width = 'full', name = L["Include enabled replacement definitions"],
            desc = L["Replacement definitions are global. Only definitions enabled in this profile are exported."],
            get = function() return includeExport end, set = function(_, value) includeExport = value; exportText = '' end },
        export = { type = 'execute', order = 2, name = L["Generate Export"], func = function()
            local message
            exportText, message = module:ExportProfile(includeExport)
            exportText = exportText or ''
            if message then module:Print(message) end
            changed()
        end },
        exportText = { type = 'input', order = 3, width = 'full', multiline = 8, name = L["Export String"],
            desc = L["Select the string and press Ctrl+C to copy."],
            get = function() return exportText end, set = function() end },
        importHeader = { type = 'header', order = 4, name = L["Import Profile"] },
        importText = { type = 'input', order = 5, width = 'full', multiline = 8, name = L["Import String"],
            get = function() return importText end, set = function(_, value)
                importText = value
                preview, status = nil, ''
                includeImport, overwrite = false, false
            end },
        preview = { type = 'execute', order = 6, name = L["Preview Import"], func = function()
            preview, status = module:DecodeProfile(importText)
            status = status or ''
            if preview then profileName = preview.profileName .. ' (' .. L["Imported"] .. ')' end
            changed()
        end },
        metadata = { type = 'description', order = 7, name = previewText },
        profileName = { type = 'input', order = 8, width = 'full', name = L["New Profile Name"],
            get = function() return profileName end, set = function(_, value) profileName = value end,
            disabled = function() return not preview end },
        includeImport = { type = 'toggle', order = 9, width = 'full', name = L["Import included replacement definitions"],
            desc = L["Adds global definitions and applies their usage to the new profile. Global text changes can affect every profile. Existing conflicting text is kept unless overwrite is enabled."],
            get = function() return includeImport end, set = function(_, value) includeImport = value; overwrite = false end,
            disabled = function() return not preview or not preview.replacements end },
        overwrite = { type = 'toggle', order = 10, width = 'full', name = L["Overwrite conflicting global replacement text"],
            desc = L["Overwriting global text affects all profiles using those definitions."],
            get = function() return overwrite end, set = function(_, value) overwrite = value end,
            disabled = function() return not includeImport or not preview or module:GetReplacementConflictCount(preview) == 0 end },
        import = { type = 'execute', order = 11, name = L["Import Profile"],
            disabled = function() return not preview or InCombatLockdown() end,
            confirm = function()
                if includeImport then return L["Create and activate this profile and update global replacement definitions? Global text changes can affect all profiles."] end
                return L["Create and activate this new profile?"]
            end,
            func = function()
                local name, message = module:ImportProfile(importText, profileName, includeImport, overwrite)
                if name then
                    status = string.format(L["Imported profile: %s"], name)
                    preview, importText, includeImport, overwrite = nil, '', false, false
                else
                    module:Print(message)
                end
                changed()
            end },
    } }
end
