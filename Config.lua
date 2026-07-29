local addonName, MT = ...

-- =====================================================================
--  Config.lua
--  Platynator-style storage: an account-wide ManaTimeDB holding a
--  Profiles table, plus a per-character ManaTimeActiveProfile string
--  naming which profile this character uses. No Ace3 / AceDB.
-- =====================================================================

local Config = {}
MT.Config = Config

local DEFAULT_PROFILE = "Default"

-- ---------------------------------------------------------------------
--  Defaults (single source of truth; deep-merged into every profile)
-- ---------------------------------------------------------------------
local defaults = {
	version       = 1,

	locked        = true,      -- movers hidden / bars click-through when true

	-- Shared style
	texture       = "ManaTime Flat",
	font          = "Friz Quadrata TT",
	fontSize      = 12,
	fontOutline   = "OUTLINE", -- "NONE" | "OUTLINE" | "THICKOUTLINE"
	showLabel     = true,
	showTimerText = true,

	-- "drain": bar starts full and empties as the timer runs out.
	-- "fill":  bar starts empty and fills as the timer runs out.
	fillDirection = "drain",

	-- Seconds the bars take to fade away once the five-second rule ends.
	-- The fade is what gives the regen color time to register.
	fadeTime      = 0.75,

	colors = {
		bg     = { 0.05, 0.05, 0.05, 0.80 },
		border = { 0.00, 0.00, 0.00, 1.00 },
		text   = { 1.00, 1.00, 1.00, 1.00 },
	},

	-- Per-bar settings. `color` is the fill color for that specific bar;
	-- the FSR bar additionally has `regenColor`, shown once the window ends.
	bars = {
		fsr = {
			enabled = true, width = 260, height = 22,
			point = "CENTER", relPoint = "CENTER", x = 0, y = -140,
			color      = { 0.30, 0.55, 0.95, 1.00 },
			regenColor = { 0.30, 0.85, 0.40, 1.00 },
		},
		tick = {
			enabled = true, width = 260, height = 22,
			point = "CENTER", relPoint = "CENTER", x = 0, y = -166,
			color = { 0.55, 0.40, 0.90, 1.00 },
		},
	},
}
Config.defaults = defaults

-- ---------------------------------------------------------------------
--  Small table helpers
-- ---------------------------------------------------------------------
local function CopyTable(src)
	local dst = {}
	for k, v in pairs(src) do
		if type(v) == "table" then
			dst[k] = CopyTable(v)
		else
			dst[k] = v
		end
	end
	return dst
end
Config.CopyTable = CopyTable

-- Fill any key present in `src` but missing in `dst` (recursively).
local function DeepMergeDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			DeepMergeDefaults(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

-- ---------------------------------------------------------------------
--  Change listeners (bars + config panel subscribe to re-apply live)
-- ---------------------------------------------------------------------
Config.listeners = {}

function Config.OnChange(fn)
	table.insert(Config.listeners, fn)
end

function Config.NotifyChanged()
	for _, fn in ipairs(Config.listeners) do
		fn()
	end
end

-- ---------------------------------------------------------------------
--  Dotted-path get / set  (e.g. "bars.fsr.width", "colors.bg")
-- ---------------------------------------------------------------------
function Config.Get(path)
	local node = Config.current
	for key in string.gmatch(path, "[^.]+") do
		if type(node) ~= "table" then return nil end
		node = node[key]
	end
	return node
end

-- Set a value by path. Set silent = true to skip the change notification
-- (useful when applying many values, then calling NotifyChanged once).
function Config.Set(path, value, silent)
	local keys = {}
	for key in string.gmatch(path, "[^.]+") do
		keys[#keys + 1] = key
	end
	if #keys == 0 then return end
	local node = Config.current
	for i = 1, #keys - 1 do
		local k = keys[i]
		if type(node[k]) ~= "table" then node[k] = {} end
		node = node[k]
	end
	node[keys[#keys]] = value
	if not silent then
		Config.NotifyChanged()
	end
end

-- ---------------------------------------------------------------------
--  Initialization (called on ADDON_LOADED)
-- ---------------------------------------------------------------------
function Config.Initialize()
	if type(_G.ManaTimeDB) ~= "table" then
		_G.ManaTimeDB = {}
	end
	local db = _G.ManaTimeDB
	if type(db.profiles) ~= "table" then
		db.profiles = {}
	end
	if db.version == nil then
		db.version = defaults.version
	end

	-- Per-character active profile pointer (a plain string).
	if type(_G.ManaTimeActiveProfile) ~= "string" then
		_G.ManaTimeActiveProfile = DEFAULT_PROFILE
	end

	-- Ensure the named profile exists; fall back to Default.
	if type(db.profiles[_G.ManaTimeActiveProfile]) ~= "table" then
		if type(db.profiles[DEFAULT_PROFILE]) ~= "table" then
			db.profiles[DEFAULT_PROFILE] = {}
		end
		_G.ManaTimeActiveProfile = DEFAULT_PROFILE
	end

	Config.current = db.profiles[_G.ManaTimeActiveProfile]
	DeepMergeDefaults(Config.current, defaults)
end

-- ---------------------------------------------------------------------
--  Profile management
-- ---------------------------------------------------------------------
function Config.GetActiveProfileName()
	return _G.ManaTimeActiveProfile
end

function Config.GetProfileNames()
	local names = {}
	for name in pairs(_G.ManaTimeDB.profiles) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- Create a new profile. If `clone` is true it is a copy of the current
-- profile; otherwise it starts from defaults. Switches to it.
function Config.MakeProfile(name, clone)
	if not name or name == "" then return end
	local profiles = _G.ManaTimeDB.profiles
	if clone then
		profiles[name] = CopyTable(Config.current)
	else
		profiles[name] = {}
		DeepMergeDefaults(profiles[name], defaults)
	end
	Config.ChangeProfile(name)
end

function Config.ChangeProfile(name)
	local profiles = _G.ManaTimeDB.profiles
	if type(profiles[name]) ~= "table" then return end
	_G.ManaTimeActiveProfile = name
	Config.current = profiles[name]
	DeepMergeDefaults(Config.current, defaults)
	Config.NotifyChanged()
end

function Config.DeleteProfile(name)
	local profiles = _G.ManaTimeDB.profiles
	if name == DEFAULT_PROFILE then return end          -- never delete Default
	if _G.ManaTimeActiveProfile == name then
		Config.ChangeProfile(DEFAULT_PROFILE)
	end
	profiles[name] = nil
end

function Config.ResetProfile()
	local name = _G.ManaTimeActiveProfile
	_G.ManaTimeDB.profiles[name] = {}
	Config.current = _G.ManaTimeDB.profiles[name]
	DeepMergeDefaults(Config.current, defaults)
	Config.NotifyChanged()
end
