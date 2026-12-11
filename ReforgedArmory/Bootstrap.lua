local AddOnName, Engine = ...

Engine.Name = AddOnName
Engine.L = setmetatable({}, { __index = function(_, key) return key end })
Engine.ProfileDefaults = {}
Engine.GlobalDefaults = {}
Engine.module = LibStub('AceAddon-3.0'):NewAddon(AddOnName, 'AceEvent-3.0', 'AceHook-3.0', 'AceTimer-3.0', 'AceConsole-3.0')
Engine.EnchantsTable = { UserReplaced = {} }

local GetMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local module = Engine.module
module.Title = GetMetadata(AddOnName, 'Title') or AddOnName
module.CleanTitle = GetMetadata(AddOnName, 'X-CleanTitle') or AddOnName
module.Version = GetMetadata(AddOnName, 'Version') or 'development'
if module.Version:find('@', 1, true) then
    module.Version = (GetMetadata(AddOnName, 'X-PreviousVersion') or 'development') .. '-git'
end
module.Configs = {}
