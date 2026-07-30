local addonName, MT = ...

-- =====================================================================
--  Core.lua
--  Addon bootstrap: initializes storage and modules, drives the bar
--  animation, and owns the slash commands. All timing lives in
--  ManaCore.lua.
-- =====================================================================

local Core = {}
MT.Core = Core

MT.initialized = false

local frame = CreateFrame("Frame", "ManaTimeBootstrap", UIParent)
Core.frame = frame

-- ---------------------------------------------------------------------
--  Startup
-- ---------------------------------------------------------------------
local function OnPlayerLogin()
	if MT.initialized then return end

	MT.ManaCore.Initialize()
	MT.Bars.Initialize()

	if MT.Panel and MT.Panel.Initialize then
		MT.Panel.Initialize()
	end

	MT.initialized = true
end

-- ---------------------------------------------------------------------
--  Event handling (bootstrap only)
-- ---------------------------------------------------------------------
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == addonName then
			MT.Config.Initialize()
		end
	elseif event == "PLAYER_LOGIN" then
		OnPlayerLogin()
	elseif event == "PLAYER_ENTERING_WORLD" then
		if MT.initialized then
			MT.Bars.ApplyAll()
		end
	end
end)

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

-- Display driver (reads derived state each frame; no timing math here).
-- ManaCore must tick first so the bar reads fresh state, and it is driven
-- from here rather than from its own frame because this one is always
-- shown -- a hidden frame's OnUpdate never runs again.
frame:SetScript("OnUpdate", function()
	if not MT.initialized then return end
	MT.ManaCore.Update()
	MT.Bars.OnUpdate()
end)

-- ---------------------------------------------------------------------
--  Slash commands
-- ---------------------------------------------------------------------
local function SetLocked(locked)
	MT.Config.Set("locked", locked)   -- fires listeners -> bars re-apply lock/visibility
end
MT.SetLocked = SetLocked

-- Only /manatime. The short /mt is already taken in-game, and claiming it
-- would quietly break whatever the player expects it to do.
SLASH_MANATIME1 = "/manatime"
local PREFIX = "|cff33aaffManaTime|r"

SlashCmdList["MANATIME"] = function(msg)
	local cmd = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local L = MT.L
	if cmd == "lock" then
		SetLocked(true)
		print(PREFIX .. ": " .. L["Lock bars"])
	elseif cmd == "unlock" or cmd == "move" then
		SetLocked(false)
		print(PREFIX .. ": " .. L["Drag the bars to reposition them, then lock."])
	elseif cmd == "toggle" then
		SetLocked(not MT.Config.Get("locked"))
		local locked = MT.Config.Get("locked")
		print(PREFIX .. ": " .. (locked and L["Lock bars"] or L["Drag the bars to reposition them, then lock."]))
	elseif cmd == "config" or cmd == "options" or cmd == "" then
		if MT.OpenConfig then
			MT.OpenConfig()
		end
	else
		print(PREFIX .. " " .. L["Commands:"])
		print("  " .. L["/manatime config - open options"])
		print("  " .. L["/manatime unlock - unlock the bar for moving"])
		print("  " .. L["/manatime lock - lock the bar"])
		print("  " .. L["/manatime toggle - toggle lock"])
	end
end
