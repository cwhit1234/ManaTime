local addonName, MT = ...

-- =====================================================================
--  Bars.lua
--  StatusBar-based bars for the five-second rule and the mana tick,
--  styled live from the active profile, with a lock/unlock mover
--  overlay. Each bar is independently movable and stores its own anchor
--  in the profile.
--
--  Visibility is driven entirely by the five-second window: the bars
--  appear on a mana spend and fade out once regen resumes. While
--  unlocked they are forced visible and animate, so they can be placed
--  and styled without casting anything.
-- =====================================================================

local Bars = {}
MT.Bars = Bars

local BAR_KEYS = { "fsr", "tick" }

local WHITE = [[Interface\Buttons\WHITE8X8]]
local SPARK = [[Interface\CastingBar\UI-CastingBar-Spark]]

local function LabelFor(key)
	local L = MT.L
	if key == "fsr" then return L["Five Second Rule"] end
	return L["Mana Tick"]
end

-- ---------------------------------------------------------------------
--  Frame construction
-- ---------------------------------------------------------------------
local function CreateBar(key)
	local f = CreateFrame("Frame", "ManaTimeBar_" .. key, UIParent, "BackdropTemplate")
	f.key = key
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
		MT.Config.Set("bars." .. key .. ".point", point, true)
		MT.Config.Set("bars." .. key .. ".relPoint", relPoint, true)
		MT.Config.Set("bars." .. key .. ".x", x, true)
		MT.Config.Set("bars." .. key .. ".y", y, true)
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
	f.mover = mover

	f:Hide()
	return f
end

-- ---------------------------------------------------------------------
--  Styling / layout
-- ---------------------------------------------------------------------
function Bars.ApplyStyle(bar)
	local key = bar.key
	local get = MT.Config.Get
	local barCfg = get("bars." .. key)

	bar:SetSize(barCfg.width, barCfg.height)

	if bar.SetBackdrop then
		bar:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		local bg, border = get("colors.bg"), get("colors.border")
		bar:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
		bar:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
	end

	bar.sb:SetStatusBarTexture(MT.Media.Texture(get("texture")))
	bar._regen = nil                  -- force UpdateBar to re-apply the fill color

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
	bar.label:SetText(LabelFor(key))

	bar.spark:SetHeight(barCfg.height * 2.1)
end

function Bars.ApplyLayout(bar)
	local barCfg = MT.Config.Get("bars." .. bar.key)
	bar:ClearAllPoints()
	bar:SetPoint(barCfg.point or "CENTER", UIParent, barCfg.relPoint or "CENTER",
		barCfg.x or 0, barCfg.y or 0)
end

function Bars.ApplyLock()
	local locked = MT.Config.Get("locked")
	for _, bar in pairs(Bars.bars) do
		bar:EnableMouse(not locked)
		bar.mover.text:SetText(LabelFor(bar.key))
		bar.mover:SetShown(not locked)
	end
end

function Bars.ApplyAll()
	if not Bars.bars then return end
	for _, bar in pairs(Bars.bars) do
		Bars.ApplyStyle(bar)
		Bars.ApplyLayout(bar)
	end
	Bars.ApplyLock()
end

-- ---------------------------------------------------------------------
--  Per-frame update
-- ---------------------------------------------------------------------
-- `remaining` counts down to zero; `duration` is the full span. `regen`
-- marks the moment the five-second window closed: the bar is filled solid
-- in the regen color so the shift is visible while it fades out.
local function DrawBar(bar, remaining, duration, regen)
	local frac
	if regen then
		frac = 1
	else
		if not duration or duration <= 0 then duration = 1 end
		if not remaining or remaining < 0 then remaining = 0 end
		frac = remaining / duration
		if frac > 1 then frac = 1 end
		if MT.Config.Get("fillDirection") == "fill" then
			frac = 1 - frac
		end
	end
	bar.sb:SetValue(frac)

	-- Only touch the vertex color when the state actually flips.
	if bar._regen ~= regen then
		bar._regen = regen
		local barCfg = MT.Config.Get("bars." .. bar.key)
		local c = (regen and barCfg.regenColor) or barCfg.color
		bar.sb:SetStatusBarColor(c[1], c[2], c[3], c[4])
	end

	local w = bar.sb:GetWidth() * frac
	bar.spark:ClearAllPoints()
	bar.spark:SetPoint("CENTER", bar.sb, "LEFT", w, 0)
	bar.spark:SetShown(frac > 0.001 and frac < 0.999)

	if bar.timer:IsShown() then
		bar.timer:SetFormattedText("%.1f", regen and 0 or remaining)
	end
end

function Bars.OnUpdate(elapsed)
	if not Bars.bars then return end

	local core     = MT.ManaCore
	local now      = GetTime()
	local unlocked = not MT.Config.Get("locked")

	local _, fsrDuration  = core.GetFSR()
	local tickRem, tickDuration = core.GetTick()

	-- The window closing does not hide the bars immediately: they hold the
	-- regen color and fade, which is what makes the color shift readable.
	-- StartFSR clears fsrEndedAt, so a re-cast cancels a running fade.
	local fadeTime = MT.Config.Get("fadeTime") or 0
	local fadeAlpha
	if core.fsrEndedAt and fadeTime > 0 then
		local since = now - core.fsrEndedAt
		if since >= 0 and since < fadeTime then
			fadeAlpha = 1 - (since / fadeTime)
		end
	end

	local regen  = (not core.fsrActive) and (fadeAlpha ~= nil)
	local live   = core.fsrActive or regen

	-- Demo sweep so the bars can be positioned and styled without casting.
	if unlocked then
		Bars.demoT = ((Bars.demoT or 0) + elapsed) % fsrDuration
	end
	local demoT = Bars.demoT or 0

	local alpha
	if unlocked or core.fsrActive then
		alpha = 1
	else
		alpha = fadeAlpha or 0
	end

	local fsrRemaining
	if core.fsrActive then
		fsrRemaining = core.GetFSR()
	elseif regen then
		fsrRemaining = 0
	else
		fsrRemaining = fsrDuration - demoT
	end

	-- The tick cadence is only known once a regen tick has been observed.
	-- Until then the bar would be showing a guess, so it stays hidden --
	-- except while unlocked, where it sweeps the demo clock instead.
	local tickKnown = core.tickAnchor ~= nil
	if unlocked and not tickKnown then
		tickRem = tickDuration - (demoT % tickDuration)
	end

	for key, bar in pairs(Bars.bars) do
		-- Unlocked bypasses the mana-user gate so the bars can always be placed.
		local show = MT.Config.Get("bars." .. key .. ".enabled")
			and (unlocked or (core.isManaUser and live and (key ~= "tick" or tickKnown)))
		bar:SetShown(show and true or false)

		if show then
			bar:SetAlpha(alpha)
			if key == "fsr" then
				DrawBar(bar, fsrRemaining, fsrDuration, regen)
			else
				DrawBar(bar, tickRem, tickDuration, false)
			end
		end
	end
end

-- ---------------------------------------------------------------------
--  Init
-- ---------------------------------------------------------------------
function Bars.Initialize()
	Bars.bars = {}
	for _, key in ipairs(BAR_KEYS) do
		Bars.bars[key] = CreateBar(key)
	end
	MT.Config.OnChange(Bars.ApplyAll)
	Bars.ApplyAll()
end
