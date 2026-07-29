local addonName, MT = ...

-- =====================================================================
--  Bars.lua
--  One StatusBar with three states, styled live from the active profile
--  and repositioned by dragging while unlocked.
--
--    tick   the resting state: the bar rides the server's two-second
--           mana regen tick.
--    fsr    a mana spend recolors the same bar and it counts down the
--           five seconds of suspended regen.
--    regen  a brief flash as the window closes and regen resumes,
--           before the bar settles back into tick colors.
-- =====================================================================

local Bars = {}
MT.Bars = Bars

local WHITE = [[Interface\Buttons\WHITE8X8]]
local SPARK = [[Interface\CastingBar\UI-CastingBar-Spark]]

-- ---------------------------------------------------------------------
--  Frame construction
-- ---------------------------------------------------------------------
local function CreateBar()
	local f = CreateFrame("Frame", "ManaTimeBar", UIParent, "BackdropTemplate")
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:EnableMouse(false)
	f:SetScript("OnDragStart", function(self)
		if not MT.Config.Get("locked") then self:StartMoving() end
	end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, relPoint, x, y = self:GetPoint()
		MT.Config.Set("bar.point", point, true)
		MT.Config.Set("bar.relPoint", relPoint, true)
		MT.Config.Set("bar.x", x, true)
		MT.Config.Set("bar.y", y, true)
	end)

	local sb = CreateFrame("StatusBar", nil, f)
	sb:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
	sb:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
	sb:SetMinMaxValues(0, 1)
	sb:SetValue(0)
	f.sb = sb

	local spark = sb:CreateTexture(nil, "OVERLAY")
	spark:SetTexture(SPARK)
	spark:SetBlendMode("ADD")
	spark:SetWidth(16)
	f.spark = spark

	f.label = sb:CreateFontString(nil, "OVERLAY")
	f.label:SetPoint("LEFT", sb, "LEFT", 4, 0)
	f.timer = sb:CreateFontString(nil, "OVERLAY")
	f.timer:SetPoint("RIGHT", sb, "RIGHT", -4, 0)

	-- Mover overlay: a highlighted labeled box shown only while unlocked.
	local mover = CreateFrame("Frame", nil, f, "BackdropTemplate")
	mover:SetAllPoints(f)
	mover:SetFrameStrata("HIGH")
	mover:EnableMouse(false)
	mover:Hide()
	if mover.SetBackdrop then
		mover:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		mover:SetBackdropColor(0.10, 0.55, 1.0, 0.40)
		mover:SetBackdropBorderColor(0.35, 0.80, 1.0, 1.0)
	else
		local mbg = mover:CreateTexture(nil, "BACKGROUND")
		mbg:SetAllPoints()
		mbg:SetColorTexture(0.10, 0.55, 1.0, 0.40)
	end
	mover.text = mover:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	mover.text:SetPoint("CENTER")
	mover.text:SetText("ManaTime")
	f.mover = mover

	f:Hide()
	return f
end

-- ---------------------------------------------------------------------
--  Styling / layout
-- ---------------------------------------------------------------------
function Bars.ApplyStyle()
	local bar = Bars.bar
	if not bar then return end
	local get = MT.Config.Get
	local barCfg = get("bar")

	bar:SetSize(barCfg.width, barCfg.height)

	if bar.SetBackdrop then
		bar:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		local bg, border = get("colors.bg"), get("colors.border")
		bar:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
		bar:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
	end

	bar.sb:SetStatusBarTexture(MT.Media.Texture(get("texture")))
	bar._state = nil                  -- force OnUpdate to re-apply the fill color

	local font = MT.Media.Font(get("font"))
	local size = get("fontSize")
	local outline = get("fontOutline")
	local flags = (outline == "NONE") and "" or outline
	bar.label:SetFont(font, size, flags)
	bar.timer:SetFont(font, size, flags)
	local tc = get("colors.text")
	bar.label:SetTextColor(tc[1], tc[2], tc[3], tc[4])
	bar.timer:SetTextColor(tc[1], tc[2], tc[3], tc[4])
	bar.label:SetShown(get("showLabel"))
	bar.timer:SetShown(get("showTimerText"))

	bar.spark:SetHeight(barCfg.height * 2.1)
end

function Bars.ApplyLayout()
	local bar = Bars.bar
	if not bar then return end
	local barCfg = MT.Config.Get("bar")
	bar:ClearAllPoints()
	bar:SetPoint(barCfg.point or "CENTER", UIParent, barCfg.relPoint or "CENTER",
		barCfg.x or 0, barCfg.y or 0)
end

function Bars.ApplyLock()
	local bar = Bars.bar
	if not bar then return end
	local locked = MT.Config.Get("locked")
	bar:EnableMouse(not locked)
	bar.mover:SetShown(not locked)
end

function Bars.ApplyAll()
	if not Bars.bar then return end
	Bars.ApplyStyle()
	Bars.ApplyLayout()
	Bars.ApplyLock()
end

-- ---------------------------------------------------------------------
--  Per-frame update
-- ---------------------------------------------------------------------
-- The fill color and the label both key off the state, so they are only
-- touched on a transition rather than every frame.
local function ApplyState(bar, state)
	if bar._state == state then return end
	bar._state = state

	local barCfg = MT.Config.Get("bar")
	local c
	if state == "fsr" then
		c = barCfg.fsrColor
	elseif state == "regen" then
		c = barCfg.regenColor
	else
		c = barCfg.tickColor
	end
	bar.sb:SetStatusBarColor(c[1], c[2], c[3], c[4])

	local L = MT.L
	bar.label:SetText((state == "fsr") and L["Five Second Rule"] or L["Mana Tick"])
end

function Bars.OnUpdate()
	local bar = Bars.bar
	if not bar then return end

	local core     = MT.ManaCore
	local unlocked = not MT.Config.Get("locked")

	local show = MT.Config.Get("enabled") and (core.isManaUser or unlocked)
	bar:SetShown(show and true or false)
	if not show then return end

	-- State. The five-second window owns the bar while it runs; when it
	-- closes the bar returns to the tick immediately and only the color
	-- lingers, so the cue never costs you sight of the next tick.
	local state, remaining, duration
	if core.fsrActive then
		state = "fsr"
		remaining, duration = core.GetFSR()
	else
		remaining, duration = core.GetTick()
		local flash = MT.Config.Get("regenFlash") or 0
		if core.fsrEndedAt and flash > 0 and (GetTime() - core.fsrEndedAt) < flash then
			state = "regen"
		else
			state = "tick"
		end
	end

	ApplyState(bar, state)

	if not duration or duration <= 0 then duration = 1 end
	if not remaining or remaining < 0 then remaining = 0 end
	local frac = remaining / duration
	if frac > 1 then frac = 1 end
	if MT.Config.Get("fillDirection") == "fill" then
		frac = 1 - frac
	end
	bar.sb:SetValue(frac)

	local w = bar.sb:GetWidth() * frac
	bar.spark:ClearAllPoints()
	bar.spark:SetPoint("CENTER", bar.sb, "LEFT", w, 0)
	bar.spark:SetShown(frac > 0.001 and frac < 0.999)

	if bar.timer:IsShown() then
		bar.timer:SetFormattedText("%.1f", remaining)
	end
end

-- ---------------------------------------------------------------------
--  Init
-- ---------------------------------------------------------------------
function Bars.Initialize()
	Bars.bar = CreateBar()
	MT.Config.OnChange(Bars.ApplyAll)
	Bars.ApplyAll()
end
