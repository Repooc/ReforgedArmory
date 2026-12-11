local _, Engine = ...
local G = {}
Engine.GlobalDefaults = G

G.reforgedArmory = {
	enchantStrings = {
		UserReplaced = {}, --* Strings that are in the lib database that the user replaced
		Abbreviations = {
			['Agility'] = 'Agi',
			['Attack Power'] = 'AP',
			['Critical Strike'] = 'Crit',
			['Damage'] = 'Dmg',
			['Defense Rating'] = 'Def',
			['Dodge'] = '',
			['Intellect'] = 'Int',
			['Minor Movement Speed'] = 'Speed',
			['Minor Run Speed Increase'] = 'Speed',
			['Resilience'] = 'Resil',
			['Spell Power'] = 'SP',
			['Spirit'] = '',
			['Stamina'] = 'Sta',
			['Strength'] = 'Str',
		},
	}
}
