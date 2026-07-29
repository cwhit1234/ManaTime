local addonName, MT = ...

-- =====================================================================
--  ManaCore.lua
--  The timing engine. Tracks two independent things and exposes them as
--  derived state; it draws nothing.
--
--   * The five-second rule: spending mana suspends Spirit-based mana
--     regeneration for 5 seconds.
--   * The mana tick: the server regenerates on a continuous 2-second
--     cadence. Ticks that land inside the five-second window return
--     nothing, which is exactly what makes them worth showing.
-- =====================================================================

local ManaCore = {}
MT.ManaCore = ManaCore

local FSR_DURATION     = 5.0
local TICK_PERIOD      = 2.0

-- How far apart the cast event and the mana decrease may arrive and still
-- be considered the same spell. They race, so either order must work.
local MATCH_WINDOW     = 0.5

-- A mana gain counts as a regen tick only if it lands this close to the
-- predicted 2-second grid; anything else is an out-of-band gain (Life Tap,
-- a potion, Evocation) and must not drag the anchor off the real cadence.
local TICK_TOLERANCE   = 0.35

-- If nothing has looked like a tick for this long the anchor is stale
-- (zoned, died, respecced), so re-anchor unconditionally on the next gain.
local TICK_RESYNC_AFTER = 10.0

local MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0

ManaCore.isManaUser = false
ManaCore.fsrActive  = false
ManaCore.fsrStart   = 0
ManaCore.fsrEnd     = 0
ManaCore.fsrEndedAt = nil     -- GetTime() the window closed; drives the flash
ManaCore.tickAnchor = nil     -- GetTime() of the last accepted regen tick
ManaCore.tickSynced = false   -- false while tickAnchor is only a provisional guess

local lastMana                -- nil until the first observation
local pendingCast             -- GetTime() of a mana-costing cast, unmatched
local pendingSpend            -- GetTime() of a mana decrease, unmatched

local frame = CreateFrame("Frame", "ManaTimeCore", UIParent)
ManaCore.frame = frame

-- ---------------------------------------------------------------------
--  Helpers
-- ---------------------------------------------------------------------
-- Does this spell have a nonzero *base* mana cost? Base cost is all the API
-- offers, which is why a matching mana decrease is also required below --
-- a Clearcasting proc makes the cast free while the reported cost stays put.
local function SpellCostsMana(spellID)
	if not spellID then return false end

	local costs
	if C_Spell and C_Spell.GetSpellPowerCost then
		costs = C_Spell.GetSpellPowerCost(spellID)
	elseif GetSpellPowerCost then
		costs = GetSpellPowerCost(spellID)
	end

	-- No cost API on this client: don't gate here. The mana decrease is
	-- still required, so nothing free can slip through.
	if type(costs) ~= "table" then return true end

	for _, cost in ipairs(costs) do
		if cost.type == MANA and (cost.cost or 0) > 0 then
			return true
		end
	end
	return false
end

local function StartFSR(startTime)
	ManaCore.fsrActive  = true
	ManaCore.fsrStart   = startTime
	ManaCore.fsrEnd     = startTime + FSR_DURATION
	ManaCore.fsrEndedAt = nil
end
ManaCore.StartFSR = StartFSR

-- A mana gain. Accept it as a tick only when it sits on the 2-second grid,
-- and re-anchor when it does so small clock drift can't accumulate.
local function NoteTick(now)
	local anchor = ManaCore.tickAnchor

	-- The first real gain after login or a zone change defines the grid.
	-- Until then the anchor is only a placeholder that keeps the bar moving,
	-- so it must not be allowed to reject the tick that would correct it.
	if not anchor or not ManaCore.tickSynced then
		ManaCore.tickAnchor  = now
		ManaCore.tickSynced  = true
		return
	end

	local dt = now - anchor
	if dt >= TICK_RESYNC_AFTER then
		ManaCore.tickAnchor = now
		return
	end

	local off = dt % TICK_PERIOD
	local err = math.min(off, TICK_PERIOD - off)
	if err <= TICK_TOLERANCE then
		ManaCore.tickAnchor = now
	end
end

local function RefreshManaUser()
	local wasManaUser = ManaCore.isManaUser
	ManaCore.isManaUser = (UnitPowerMax("player", MANA) or 0) > 0

	-- Re-baseline rather than diff across the gap, so a power-type change
	-- or a zone-in can't look like a spend.
	lastMana     = ManaCore.isManaUser and UnitPower("player", MANA) or nil
	pendingCast  = nil
	pendingSpend = nil

	-- Start the tick clock on a placeholder so the bar has something to show
	-- from the first frame; the next observed gain replaces it with the truth.
	ManaCore.tickAnchor = GetTime()
	ManaCore.tickSynced = false

	if wasManaUser and not ManaCore.isManaUser then
		ManaCore.fsrActive  = false
		ManaCore.fsrEndedAt = nil
	end
end

-- ---------------------------------------------------------------------
--  Event handling
-- ---------------------------------------------------------------------
local function OnManaChanged()
	if not ManaCore.isManaUser then return end

	local now  = GetTime()
	local cur  = UnitPower("player", MANA)
	local prev = lastMana
	lastMana = cur

	if prev == nil or cur == prev then return end

	if cur < prev then
		-- Mana left the bar. That is only the five-second rule if it was
		-- *spent*: Mana Burn and Drain Mana take mana without starting it,
		-- so a matching cast is required.
		if pendingCast and (now - pendingCast) <= MATCH_WINDOW then
			StartFSR(pendingCast)      -- the cast came first; it is the true start
			pendingCast = nil
		else
			pendingSpend = now
		end
	else
		NoteTick(now)
	end
end

local function OnSpellSucceeded(spellID)
	if not ManaCore.isManaUser then return end
	if not SpellCostsMana(spellID) then return end

	local now = GetTime()
	if pendingSpend and (now - pendingSpend) <= MATCH_WINDOW then
		StartFSR(pendingSpend)         -- the decrease came first; it is the true start
		pendingSpend = nil
	else
		pendingCast = now
	end
end

frame:SetScript("OnEvent", function(_, event, ...)
	if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" then
		local _, powerType = ...
		if powerType == "MANA" then
			OnManaChanged()
		end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		local _, _, spellID = ...
		OnSpellSucceeded(spellID)
	elseif event == "UNIT_DISPLAYPOWER" or event == "PLAYER_ENTERING_WORLD"
		or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
		RefreshManaUser()
	end
end)

-- ---------------------------------------------------------------------
--  Derived state (read by Bars)
-- ---------------------------------------------------------------------
-- Seconds left in the five-second window, and its full duration.
function ManaCore.GetFSR()
	if not ManaCore.fsrActive then return 0, FSR_DURATION end
	local rem = ManaCore.fsrEnd - GetTime()
	if rem < 0 then rem = 0 end
	return rem, FSR_DURATION
end

-- Seconds until the next regen tick, and the tick period. Extrapolated from
-- the last accepted tick, which is the whole point: during the five-second
-- window no mana arrives to observe, and that is when it matters most.
function ManaCore.GetTick()
	local anchor = ManaCore.tickAnchor
	if not anchor then return TICK_PERIOD, TICK_PERIOD end
	local rem = TICK_PERIOD - ((GetTime() - anchor) % TICK_PERIOD)
	if rem <= 0 or rem > TICK_PERIOD then rem = TICK_PERIOD end
	return rem, TICK_PERIOD
end

-- ---------------------------------------------------------------------
--  Per-frame tick (driven from Core)
-- ---------------------------------------------------------------------
function ManaCore.Update()
	if ManaCore.fsrActive and GetTime() >= ManaCore.fsrEnd then
		ManaCore.fsrActive  = false
		ManaCore.fsrEndedAt = ManaCore.fsrEnd
	end
end

-- ---------------------------------------------------------------------
--  Init
-- ---------------------------------------------------------------------
function ManaCore.Initialize()
	RefreshManaUser()

	-- Both power events are registered: they overlap heavily, but the diff
	-- below is idempotent (an unchanged value is a no-op), so the redundancy
	-- costs nothing and means a missed update can't swallow a spend.
	frame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
	frame:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
	frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	frame:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:RegisterEvent("PLAYER_ALIVE")
	frame:RegisterEvent("PLAYER_UNGHOST")
end
