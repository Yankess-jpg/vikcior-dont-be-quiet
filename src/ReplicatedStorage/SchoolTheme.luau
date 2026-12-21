-- SchoolTheme: Wspólna tożsamość wizualna DON'T BE QUIET (Dziennik Lekcyjny / Zeszyt w kratkę / Tablica)
local TweenService = game:GetService("TweenService")

local T = {}

T.Color = {
	paper = Color3.fromRGB(241, 235, 222),
	paperWarm = Color3.fromRGB(233, 225, 208),
	paperDark = Color3.fromRGB(218, 208, 188),
	manila = Color3.fromRGB(208, 188, 148),
	tape = Color3.fromRGB(228, 218, 186),
	ruleBlue = Color3.fromRGB(186, 204, 216),
	marginRed = Color3.fromRGB(198, 92, 86),
	ink = Color3.fromRGB(26, 33, 42),
	inkSoft = Color3.fromRGB(76, 86, 98),
	inkMuted = Color3.fromRGB(118, 124, 128),
	penRed = Color3.fromRGB(174, 36, 36),
	penRedHover = Color3.fromRGB(198, 48, 48),
	penBlue = Color3.fromRGB(34, 76, 136),
	penGreen = Color3.fromRGB(44, 108, 64),
	ochre = Color3.fromRGB(164, 104, 28),
	chalkboard = Color3.fromRGB(30, 48, 38),
	chalkboardDark = Color3.fromRGB(22, 35, 28),
	chalk = Color3.fromRGB(238, 234, 220),
	chalkDim = Color3.fromRGB(176, 186, 174),
	wood = Color3.fromRGB(98, 68, 44),
	shadow = Color3.fromRGB(16, 18, 16),
}

T.Font = {
	Display = Enum.Font.Merriweather,     -- Drukowany dziennik / tytuł
	Stamp = Enum.Font.SpecialElite,       -- Pieczątki / maszyna do pisania / kody
	Hand = Enum.Font.PatrickHand,         -- Odręczne notatki ucznia
	Body = Enum.Font.SourceSansSemibold,  -- Czysta czytelna treść
	BodyBold = Enum.Font.SourceSansBold,
	Mono = Enum.Font.Code,                -- Zegar i liczby
}

function T.mk(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

function T.corner(o, r)
	return T.mk("UICorner", { CornerRadius = UDim.new(0, r or 2) }, o)
end

function T.stroke(o, col, th, tr)
	return T.mk("UIStroke", {
		Color = col or T.Color.inkMuted,
		Thickness = th or 1,
		Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

-- Subtelny cień kartki na biurku / ekranie
function T.addPaperShadow(parent, offsetY)
	offsetY = offsetY or 4
	local sh = T.mk("Frame", {
		Name = "PaperShadow",
		Position = UDim2.fromOffset(3, offsetY),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 12, 10),
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		ZIndex = math.max(0, (parent.ZIndex or 1) - 1),
	}, parent)
	T.corner(sh, 2)
	return sh
end

-- Pasek półprzezroczystej taśmy malarskiej u góry kartki
function T.addTape(parent, width, rotation, xScale)
	local tape = T.mk("Frame", {
		Name = "MaskingTape",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(xScale or 0.5, 0, 0, -2),
		Size = UDim2.fromOffset(width or 68, 16),
		Rotation = rotation or -2,
		BackgroundColor3 = T.Color.tape,
		BackgroundTransparency = 0.22,
		BorderSizePixel = 0,
		ZIndex = (parent.ZIndex or 1) + 4,
	}, parent)
	T.stroke(tape, Color3.fromRGB(184, 170, 138), 1, 0.55)
	return tape
end

-- Linie zeszytu w linię + czerwony margines
function T.addLinedPaper(parent, spacing, startY, marginX, maxHeight)
	spacing = spacing or 24
	startY = startY or 40
	local h = maxHeight or (parent.Size.Y.Scale == 0 and parent.Size.Y.Offset or 520)
	local z = (parent.ZIndex or 1) + 1
	local container = T.mk("Frame", {
		Name = "PaperLines",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = z,
	}, parent)
	local maxY = h - 8
	local y = startY
	while y <= maxY do
		T.mk("Frame", {
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = T.Color.ruleBlue,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = z,
		}, container)
		y += spacing
	end
	if marginX and marginX > 0 then
		T.mk("Frame", {
			Position = UDim2.fromOffset(marginX, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = T.Color.marginRed,
			BackgroundTransparency = 0.42,
			BorderSizePixel = 0,
			ZIndex = z,
		}, container)
	end
	return container
end

-- Pieczątka szkolna (np. OTWARTE, NA KOD, MAŁE, DUŻE)
function T.makeStamp(parent, text, pos, size, color, rotation, ts)
	local f = T.mk("Frame", {
		Position = pos,
		Size = size,
		Rotation = rotation or 0,
		BackgroundTransparency = 1,
		ZIndex = (parent.ZIndex or 1) + 2,
	}, parent)
	T.corner(f, 2)
	T.stroke(f, color, 1.5, 0.15)
	local l = T.mk("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color,
		Font = T.Font.Stamp,
		TextSize = ts or 11,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = f.ZIndex + 1,
	}, f)
	return f, l
end

function T.tween(obj, props, dur)
	local tw = TweenService:Create(obj, TweenInfo.new(dur or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function T.formatTime(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

return T
