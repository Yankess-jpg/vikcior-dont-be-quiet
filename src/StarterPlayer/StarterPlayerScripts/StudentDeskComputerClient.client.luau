local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldLookPrompt = playerGui:FindFirstChild("DeskLookPrompt")
if oldLookPrompt then oldLookPrompt:Destroy() end
local lookPromptGui = Instance.new("ScreenGui")
lookPromptGui.Name = "DeskLookPrompt"
lookPromptGui.ResetOnSpawn = false
lookPromptGui.IgnoreGuiInset = true
lookPromptGui.DisplayOrder = 120
lookPromptGui.Enabled = false
lookPromptGui.Parent = playerGui
local lookPromptCard = Instance.new("Frame")
lookPromptCard.AnchorPoint = Vector2.new(1, 1)
lookPromptCard.Position = UDim2.new(1, -20, 1, -18)
lookPromptCard.Size = UDim2.fromOffset(264, 40)
lookPromptCard.BackgroundColor3 = Color3.fromRGB(241, 235, 222)
lookPromptCard.BorderSizePixel = 0
lookPromptCard.Parent = lookPromptGui
local lookPromptCorner = Instance.new("UICorner")
lookPromptCorner.CornerRadius = UDim.new(0, 2)
lookPromptCorner.Parent = lookPromptCard
local lookPromptStroke = Instance.new("UIStroke")
lookPromptStroke.Color = Color3.fromRGB(168, 152, 122)
lookPromptStroke.Thickness = 1.2
lookPromptStroke.Parent = lookPromptCard
local lookRail = Instance.new("Frame")
lookRail.Size = UDim2.new(0, 3, 1, 0)
lookRail.BackgroundColor3 = Color3.fromRGB(174, 36, 36)
lookRail.BorderSizePixel = 0
lookRail.Parent = lookPromptCard
local lookPromptLabel = Instance.new("TextLabel")
lookPromptLabel.Position = UDim2.fromOffset(10, 0)
lookPromptLabel.Size = UDim2.new(1, -16, 1, 0)
lookPromptLabel.BackgroundTransparency = 1
lookPromptLabel.Text = "[V] Wróć wzrokiem na monitor"
lookPromptLabel.TextColor3 = Color3.fromRGB(26, 33, 42)
lookPromptLabel.Font = Enum.Font.PatrickHand
lookPromptLabel.TextSize = 18
lookPromptLabel.Parent = lookPromptCard

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openDeskRemote = remotes:WaitForChild("OpenDeskComputer")
local stateRemote = remotes:WaitForChild("DeskComputerState")
local infrastructureRemote = remotes:WaitForChild("InfrastructureState")
local globalPowerOff = (workspace:GetAttribute("SchoolPowerOff") == true) or (workspace:GetAttribute("ComputersPowerOff") == true)
local globalInternetOff = workspace:GetAttribute("SchoolInternetOff") == true

local ADMIN_PASS = "ZAQ!2wsx"
local SHADY_WORDS = { "darmowe", "free", "crack", "torrent", "hack", "casino", "xxx", "prezent", "iphone", "zarabiaj" }

local NETWORKS = {
	{ ssid = "Szkola_Sala29", secured = false, internet = "school" },
	{ ssid = "Realme C67", secured = false, internet = true },
	{ ssid = "rosyjski dron szpiegowski", secured = false, internet = true },
	{ ssid = "olegej", secured = true, password = "oleg123", internet = true },
}

local WALLPAPERS = {
	default = { name = "Domyślna" },
	matrix = { name = "Matrix" },
	synth = { name = "Synthwave" },
	bsod = { name = "Fake BSOD" },
	doge = { name = "Rozciągnięty Pieseł" },
	pixel = { name = "Rozpikselowany Mem" },
	wide = { name = "Szeroki Kot" },
}
local WALLPAPER_ORDER = { "default", "matrix", "synth", "bsod", "doge", "pixel", "wide" }

local PAINT_COLS, PAINT_ROWS = 24, 15
local PAINT_PALETTE = {
	"#000000", "#ffffff", "#ef4444", "#f97316", "#eab308",
	"#22c55e", "#0ea5e9", "#6366f1", "#d946ef", "#92400e",
}

local APPS_META = {
	{ id = "kszamp", name = "kszamp", icon = "SRV", color = Color3.fromRGB(249, 115, 22), header = Color3.fromRGB(234, 88, 12), textDark = false },
	{ id = "browser", name = "Przeglądarka", icon = "WWW", color = Color3.fromRGB(14, 165, 233), header = Color3.fromRGB(2, 6, 23), textDark = false },
	{ id = "notepad", name = "Notatnik", icon = "TXT", color = Color3.fromRGB(251, 191, 36), header = Color3.fromRGB(245, 158, 11), textDark = true },
	{ id = "snake", name = "Snake", icon = "SNK", color = Color3.fromRGB(16, 185, 129), header = Color3.fromRGB(5, 150, 105), textDark = false },
	{ id = "tetris", name = "Tetris", icon = "TET", color = Color3.fromRGB(147, 51, 234), header = Color3.fromRGB(126, 34, 206), textDark = false },
	{ id = "paint", name = "Paint", icon = "PNT", color = Color3.fromRGB(236, 72, 153), header = Color3.fromRGB(219, 39, 119), textDark = false },
	{ id = "explorer", name = "Eksplorator", icon = "DIR", color = Color3.fromRGB(202, 138, 4), header = Color3.fromRGB(202, 138, 4), textDark = false },
	{ id = "settings", name = "Ustawienia", icon = "CFG", color = Color3.fromRGB(71, 85, 105), header = Color3.fromRGB(30, 41, 59), textDark = false },
}

local APP_MAP = {}
for _, a in ipairs(APPS_META) do
	APP_MAP[a.id] = a
end

local TETRIS_SHAPES = {
	{ { 1, 1, 1, 1 } },
	{ { 1, 1 }, { 1, 1 } },
	{ { 0, 1, 0 }, { 1, 1, 1 } },
	{ { 1, 1, 0 }, { 0, 1, 1 } },
}

local ADS_LIST = {
	{ "WYGRAŁEŚ iPhone 15!!!", "Jesteś 1 000 000. odwiedzającym! Odbierz nagrodę.", "ODBIERZ" },
	{ "⚠ Twój komputer jest zainfekowany", "Wykryto 37 wirusów. Kliknij, aby je usunąć.", "USUŃ WIRUSY" },
	{ "Gorące single w Twojej okolicy", "Sala 29 – 0 km od Ciebie", "POZNAJ" },
	{ "Pobierz więcej RAM-u", "100% za darmo, bez rejestracji.", "POBIERZ" },
	{ "Zarabiaj 5000 zł dziennie", "Z domu, bez wysiłku. Ostatnie wolne miejsca.", "DOŁĄCZ" },
}

local function hexToColor3(hex)
	if type(hex) ~= "string" then return Color3.new(1, 1, 1) end
	hex = string.gsub(hex, "#", "")
	if #hex ~= 6 then return Color3.new(1, 1, 1) end
	local r = tonumber(string.sub(hex, 1, 2), 16) or 255
	local g = tonumber(string.sub(hex, 3, 4), 16) or 255
	local b = tonumber(string.sub(hex, 5, 6), 16) or 255
	return Color3.fromRGB(r, g, b)
end

local function isShadyUrl(url)
	local lower = string.lower(tostring(url or ""))
	for _, w in ipairs(SHADY_WORDS) do
		if string.find(lower, w, 1, true) then
			return true
		end
	end
	return false
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(71, 85, 105)
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local textScaleByLayer = setmetatable({}, { __mode = "k" })

local function make(className, props, parent)
	local inst = Instance.new(className)
	if className == "TextBox" then
		inst.Text = ""
	end
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		local layer = parent
		while layer and not layer:IsA("LayerCollector") do layer = layer.Parent end
		local baseSize = inst.TextSize
		inst:SetAttribute("ComputerBaseFontSize", baseSize)
		inst.TextSize = math.max(1, math.round(baseSize * (layer and textScaleByLayer[layer] or 1)))
	end
	inst.Parent = parent
	return inst
end

local function clearChildren(parent, keepLayout)
	for _, child in ipairs(parent:GetChildren()) do
		if not keepLayout or (not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding")) then
			child:Destroy()
		end
	end
end

local function createSlider(parent, labelText, initialText, minVal, maxVal, stepVal, initialVal, accentColor, onChange, inputToGuiPosition)
	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
	}, parent)

	make("TextLabel", {
		Size = UDim2.new(0.7, 0, 0, 18),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = labelText,
		TextColor3 = Color3.fromRGB(203, 213, 225),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
	}, row)

	local valLbl = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.3, 0, 0, 18),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = initialText,
		TextColor3 = accentColor,
		Font = Enum.Font.Code,
		TextSize = 11,
	}, row)

	local track = make("Frame", {
		Position = UDim2.fromOffset(0, 25),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Color3.fromRGB(51, 65, 85),
		Active = true,
	}, row)
	corner(track, 4)

	local fill = make("Frame", {
		Size = UDim2.fromScale(math.clamp((initialVal - minVal) / (maxVal - minVal), 0, 1), 1),
		BackgroundColor3 = accentColor,
		BorderSizePixel = 0,
	}, track)
	corner(fill, 4)

	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(math.clamp((initialVal - minVal) / (maxVal - minVal), 0, 1), 0, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Active = true,
	}, track)
	corner(knob, 8)

	local dragging = false
	local function setFromX(absX)
		local width = math.max(1, track.AbsoluteSize.X)
		local ratio = math.clamp((absX - track.AbsolutePosition.X) / width, 0, 1)
		local raw = minVal + (maxVal - minVal) * ratio
		local snapped = math.floor((raw / stepVal) + 0.5) * stepVal
		snapped = math.clamp(snapped, minVal, maxVal)
		local snappedRatio = (snapped - minVal) / (maxVal - minVal)
		fill.Size = UDim2.fromScale(snappedRatio, 1)
		knob.Position = UDim2.new(snappedRatio, 0, 0.5, 0)
		onChange(snapped, valLbl)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			local pointer = inputToGuiPosition and inputToGuiPosition(input.Position) or input.Position
			setFromX(pointer.X)
		end
	end)
	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local pointer = inputToGuiPosition and inputToGuiPosition(input.Position) or input.Position
			setFromX(pointer.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return row, valLbl
end

-- Build meme & gradient wallpapers matching the HTML CSS/SVG 1-to-1
local function buildWallpaperLayer(container, wpId, customPixels)
	clearChildren(container, false)
	if customPixels then
		container.BackgroundColor3 = Color3.new(1, 1, 1)
		local grid = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, container)
		for py = 1, PAINT_ROWS do
			for px = 1, PAINT_COLS do
				local col = customPixels[(py - 1) * PAINT_COLS + px]
				make("Frame", {
					Position = UDim2.fromScale((px - 1) / PAINT_COLS, (py - 1) / PAINT_ROWS),
					Size = UDim2.fromScale(1 / PAINT_COLS + 0.002, 1 / PAINT_ROWS + 0.002),
					BackgroundColor3 = hexToColor3(col or "#ffffff"),
					BorderSizePixel = 0,
				}, grid)
			end
		end
		return
	end

	if wpId == "matrix" then
		container.BackgroundColor3 = Color3.fromRGB(2, 44, 34)
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(6, 78, 59), Color3.fromRGB(2, 6, 23)), Rotation = 135 }, container)
		for i = 0, 28 do
			make("Frame", {
				Position = UDim2.fromScale(0, i / 28),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Color3.fromRGB(16, 185, 129),
				BackgroundTransparency = 0.9,
				BorderSizePixel = 0,
			}, container)
		end
	elseif wpId == "synth" then
		container.BackgroundColor3 = Color3.fromRGB(59, 7, 100)
		make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(59, 7, 100)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(131, 24, 67)), ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 23, 42)) }), Rotation = 135 }, container)
	elseif wpId == "bsod" then
		container.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
		make("TextLabel", {
			Position = UDim2.fromScale(0.1, 0.25), Size = UDim2.fromScale(0.8, 0.18), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left, Text = ":(", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 72,
		}, container)
		make("TextLabel", {
			Position = UDim2.fromScale(0.1, 0.45), Size = UDim2.fromScale(0.75, 0.15), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "Twoja tapeta udaje Blue Screen.", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 20, TextWrapped = true,
		}, container)
	elseif wpId == "doge" then
		-- Matches SVG wallpaper-meme-doge
		container.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
		local earL = make("Frame", { Position = UDim2.fromScale(0.18, 0.12), Size = UDim2.fromScale(0.14, 0.34), Rotation = -25, BackgroundColor3 = Color3.fromRGB(202, 138, 4), BorderSizePixel = 0 }, container)
		corner(earL, 16)
		local earR = make("Frame", { Position = UDim2.fromScale(0.68, 0.12), Size = UDim2.fromScale(0.14, 0.34), Rotation = 25, BackgroundColor3 = Color3.fromRGB(202, 138, 4), BorderSizePixel = 0 }, container)
		corner(earR, 16)
		local face = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.62), BackgroundColor3 = Color3.fromRGB(253, 224, 71), BorderSizePixel = 0 }, container)
		corner(face, 240)
		stroke(face, Color3.fromRGB(161, 98, 7), 6)
		local eyeL = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.37, 0.44), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, container)
		corner(eyeL, 16)
		local hiL = make("Frame", { Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = Color3.new(1, 1, 1) }, eyeL)
		corner(hiL, 5)
		local eyeR = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.63, 0.44), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, container)
		corner(eyeR, 16)
		local hiR = make("Frame", { Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = Color3.new(1, 1, 1) }, eyeR)
		corner(hiR, 5)
		local nose = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(56, 26), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, container)
		corner(nose, 14)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromScale(0.95, 0.14), BackgroundTransparency = 1, Text = "ROZCIĄGNIĘTY PIESEŁ", TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.GothamBlack, TextSize = 32 }, container)
	elseif wpId == "pixel" then
		-- Matches tiled SVG wallpaper-meme-pixel
		container.BackgroundColor3 = Color3.fromRGB(17, 24, 39)
		for row = 0, 3 do
			for col = 0, 6 do
				local tile = make("Frame", { Position = UDim2.fromScale(col / 7, row / 4), Size = UDim2.fromScale(1 / 7, 1 / 4), BackgroundColor3 = Color3.fromRGB(31, 41, 55), BorderSizePixel = 0 }, container)
				make("Frame", { Position = UDim2.fromScale(0.18, 0.18), Size = UDim2.fromScale(0.62, 0.62), BackgroundColor3 = Color3.fromRGB(245, 158, 11), BorderSizePixel = 0 }, tile)
				make("Frame", { Position = UDim2.fromScale(0.31, 0.31), Size = UDim2.fromScale(0.12, 0.12), BackgroundColor3 = Color3.fromRGB(17, 24, 39), BorderSizePixel = 0 }, tile)
				make("Frame", { Position = UDim2.fromScale(0.56, 0.31), Size = UDim2.fromScale(0.12, 0.12), BackgroundColor3 = Color3.fromRGB(17, 24, 39), BorderSizePixel = 0 }, tile)
				make("Frame", { Position = UDim2.fromScale(0.31, 0.56), Size = UDim2.fromScale(0.37, 0.12), BackgroundColor3 = Color3.fromRGB(239, 68, 68), BorderSizePixel = 0 }, tile)
				make("Frame", { Position = UDim2.fromScale(0.06, 0.81), Size = UDim2.fromScale(0.87, 0.12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, tile)
			end
		end
	elseif wpId == "wide" then
		-- Matches SVG wallpaper-meme-wide
		container.BackgroundColor3 = Color3.fromRGB(49, 46, 129)
		local earL = make("Frame", { Position = UDim2.fromScale(0.15, 0.14), Size = UDim2.fromScale(0.12, 0.3), Rotation = -20, BackgroundColor3 = Color3.fromRGB(226, 232, 240), BorderSizePixel = 0 }, container)
		corner(earL, 12)
		local earR = make("Frame", { Position = UDim2.fromScale(0.73, 0.14), Size = UDim2.fromScale(0.12, 0.3), Rotation = 20, BackgroundColor3 = Color3.fromRGB(226, 232, 240), BorderSizePixel = 0 }, container)
		corner(earR, 12)
		local head = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.9, 0.46), BackgroundColor3 = Color3.fromRGB(248, 250, 252), BorderSizePixel = 0 }, container)
		corner(head, 90)
		local eyeL = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.31, 0.46), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(15, 23, 42) }, container)
		corner(eyeL, 14)
		local eyeR = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.69, 0.46), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(15, 23, 42) }, container)
		corner(eyeR, 14)
		local nose = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromOffset(30, 18), BackgroundColor3 = Color3.fromRGB(251, 113, 133) }, container)
		corner(nose, 8)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.fromScale(0.95, 0.14), BackgroundTransparency = 1, Text = "W  I  D  E     K  O  T", TextColor3 = Color3.fromRGB(253, 224, 71), Font = Enum.Font.GothamBlack, TextSize = 36 }, container)
	else
		-- Klasyczna tapeta Windows XP "Bliss" (błękitne niebo, chmurki, zielone wzgórza)
		container.BackgroundColor3 = Color3.new(1, 1, 1)
		container.ClipsDescendants = true
		make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 112, 206)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(112, 178, 242)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(206, 232, 252)),
			}),
			Rotation = 90,
		}, container)
		for _, cl in ipairs({ {0.42, 0.22, 0.22, 0.08}, {0.66, 0.18, 0.28, 0.11}, {0.48, 0.30, 0.19, 0.07} }) do
			local c = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cl[1], cl[2]), Size = UDim2.fromScale(cl[3], cl[4]), BackgroundColor3 = Color3.fromRGB(246, 250, 255), BackgroundTransparency = 0.20, BorderSizePixel = 0 }, container)
			corner(c, 999)
		end
		local hillFar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.76, 0.56), Size = UDim2.fromScale(1.18, 0.85), BackgroundColor3 = Color3.fromRGB(108, 172, 42), BorderSizePixel = 0 }, container)
		corner(hillFar, 420)
		local hillNear = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.30, 0.61), Size = UDim2.fromScale(1.40, 0.90), BackgroundColor3 = Color3.fromRGB(78, 148, 28), BorderSizePixel = 0 }, container)
		corner(hillNear, 460)
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(138, 204, 52), Color3.fromRGB(48, 112, 16)), Rotation = 90 }, hillNear)
	end
end

-- Pure-Luau crisp Lucide-style vector icon drawer (matches user screenshot)
local function drawAppIcon(parent, iconId, sizePx, color)
	local holder = make("Frame", {
		Name = "IconGlyph_" .. tostring(iconId),
		Size = UDim2.fromOffset(sizePx, sizePx),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)

	local function bar(x, y, w, h, col, r, strokeOnly)
		local f = make("Frame", {
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = col or color,
			BackgroundTransparency = strokeOnly and 1 or 0,
			BorderSizePixel = 0,
		}, holder)
		if r and r > 0 then corner(f, r) end
		if strokeOnly then stroke(f, col or color, math.max(1.5, sizePx * 0.08)) end
		return f
	end

	if iconId == "kszamp" then
		-- Two stacked server racks with indicator dots
		bar(0.12, 0.14, 0.76, 0.30, color, 3, true)
		bar(0.24, 0.25, 0.09, 0.09, color, 4, false)
		bar(0.40, 0.26, 0.36, 0.06, color, 2, false)
		bar(0.12, 0.56, 0.76, 0.30, color, 3, true)
		bar(0.24, 0.67, 0.09, 0.09, color, 4, false)
		bar(0.40, 0.68, 0.36, 0.06, color, 2, false)
	elseif iconId == "browser" then
		-- Globe circle + vertical ellipse + equator line
		bar(0.10, 0.10, 0.80, 0.80, color, math.floor(sizePx * 0.5), true)
		bar(0.32, 0.10, 0.36, 0.80, color, math.floor(sizePx * 0.35), true)
		bar(0.12, 0.46, 0.76, 0.08, color, 2, false)
	elseif iconId == "notepad" then
		-- Document page with 3 text lines
		bar(0.18, 0.08, 0.64, 0.84, color, 3, true)
		bar(0.31, 0.28, 0.38, 0.08, color, 2, false)
		bar(0.31, 0.46, 0.38, 0.08, color, 2, false)
		bar(0.31, 0.64, 0.26, 0.08, color, 2, false)
	elseif iconId == "snake" then
		-- Gamepad outline with d-pad & two buttons
		bar(0.08, 0.24, 0.84, 0.52, color, math.floor(sizePx * 0.24), true)
		bar(0.24, 0.46, 0.20, 0.08, color, 2, false)
		bar(0.30, 0.40, 0.08, 0.20, color, 2, false)
		bar(0.62, 0.40, 0.10, 0.10, color, 5, false)
		bar(0.71, 0.51, 0.10, 0.10, color, 5, false)
	elseif iconId == "tetris" then
		-- 4 modular blocks cluster
		bar(0.14, 0.14, 0.32, 0.32, color, 2, true)
		bar(0.54, 0.14, 0.32, 0.32, color, 2, true)
		bar(0.14, 0.54, 0.32, 0.32, color, 2, true)
		bar(0.54, 0.54, 0.32, 0.32, color, 2, true)
	elseif iconId == "paint" then
		-- Artist palette circle with paint dots
		bar(0.10, 0.10, 0.80, 0.80, color, math.floor(sizePx * 0.5), true)
		bar(0.28, 0.30, 0.14, 0.14, color, 5, false)
		bar(0.52, 0.24, 0.14, 0.14, color, 5, false)
		bar(0.60, 0.48, 0.14, 0.14, color, 5, false)
		bar(0.34, 0.60, 0.14, 0.14, color, 5, false)
	elseif iconId == "explorer" then
		-- Crisp folder outline without overlapping horizontal seam
		bar(0.10, 0.26, 0.80, 0.56, color, 3, true)
		bar(0.14, 0.17, 0.32, 0.14, color, 2, false)
	elseif iconId == "settings" then
		-- Gear ring + center hole + cardinal teeth
		bar(0.20, 0.20, 0.60, 0.60, color, math.floor(sizePx * 0.4), true)
		bar(0.38, 0.38, 0.24, 0.24, color, math.floor(sizePx * 0.2), true)
		bar(0.43, 0.06, 0.14, 0.16, color, 2, false)
		bar(0.43, 0.78, 0.14, 0.16, color, 2, false)
		bar(0.06, 0.43, 0.16, 0.14, color, 2, false)
		bar(0.78, 0.43, 0.16, 0.14, color, 2, false)
	elseif iconId == "logout" then
		-- Door bracket + crisp rotated exit arrowhead
		bar(0.12, 0.16, 0.34, 0.68, color, 2, true)
		bar(0.36, 0.45, 0.46, 0.10, color, 2, false)
		local a1 = bar(0.64, 0.34, 0.22, 0.09, color, 2, false)
		a1.Rotation = 45
		local a2 = bar(0.64, 0.57, 0.22, 0.09, color, 2, false)
		a2.Rotation = -45
	elseif iconId == "power" then
		-- Power ring + top vertical stem
		bar(0.16, 0.22, 0.68, 0.64, color, math.floor(sizePx * 0.45), true)
		bar(0.45, 0.08, 0.10, 0.36, color, 2, false)
	end

	return holder
end

local deskInstances = {}
local currentlyOpenDesk = nil
local zoomBusy = false

infrastructureRemote.OnClientEvent:Connect(function(powerOff, internetOff)
	globalPowerOff = powerOff == true
	globalInternetOff = internetOff == true
	for _, instance in pairs(deskInstances) do
		if instance.setInfrastructure then instance.setInfrastructure(globalPowerOff, globalInternetOff) end
	end
end)

local function createDeskUI(deskId, deskNumber, initialState)
	local lookingAround = false
	local padded = string.format("%02d", deskNumber)
	local guiName = "SchoolComputerUI_" .. padded

	local old = playerGui:FindFirstChild(guiName)
	if old then old:Destroy() end

	local gui = make("ScreenGui", {
		Name = guiName,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40 + deskNumber,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	gui:SetAttribute("DeskNumber", deskNumber)
	gui:SetAttribute("DeskId", deskId)

	local state = initialState or {}
	state.deskId = deskId
	state.deskNumber = deskNumber
	state.padded = padded
	state.services = state.services or { apache = false, mysql = false }
	state.databases = state.databases or {}
	state.selectedDbName = state.selectedDbName or "klasa_t4cwl"
	state.chatHistory = state.chatHistory or { { role = "ai", text = "Hej! W czym potrzebujesz pomocy?" } }
	state.savedDrawings = state.savedDrawings or {}
	state.currentNet = state.currentNet or "Szkola_Sala29"
	state.schoolInternet = (state.schoolInternet == nil) and true or state.schoolInternet
	state.theme = state.theme or "dark"
	state.wallpaper = state.wallpaper or "default"
	state.theme = "light"
	state.brightness = state.brightness or 100
	state.rotation = state.rotation or 0
	state.sensitivity = state.sensitivity or 1.0
	state.fontSize = math.clamp(state.fontSize or 100, 80, 110)
	textScaleByLayer[gui] = state.fontSize / 100
	state.soundOn = (state.soundOn == nil) and true or state.soundOn
	state.powerState = state.powerState or "on"

	local function syncState(key, value)
		state[key] = value
		stateRemote:FireServer(deskNumber, key, value)
	end

	local function isOnline()
		for _, n in ipairs(NETWORKS) do
			if n.ssid == state.currentNet then
				return (((n.internet == "school") and (state.schoolInternet == true) and (not globalInternetOff)) or (n.internet == true))
			end
		end
		return false
	end

	-- Subtle darkened room backdrop + Modal button so cursor unlocks in LockFirstPerson
	local modalUnlock = make("TextButton", {
		Name = "ModalCursorUnlock",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(2, 6, 23),
		BackgroundTransparency = 0.58,
		Text = "",
		Modal = true,
		AutoButtonColor = false,
		ZIndex = 1,
	}, gui)

	-- Crisp full-featured ScreenGui Monitor Bezel (works on Desktop, Tablet & Mobile with 1:1 mouse dragging)
	local monitorShell = make("Frame", {
		Name = "MonitorBezel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.49),
		Size = UDim2.fromScale(0.88, 0.80),
		BackgroundColor3 = Color3.fromRGB(18, 20, 24),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, gui)
	corner(monitorShell, 14)
	stroke(monitorShell, Color3.fromRGB(55, 65, 81), 3)

	-- Wide desktop monitor aspect ratio
	make("UIAspectRatioConstraint", {
		AspectRatio = 1.72,
		AspectType = Enum.AspectType.FitWithinMaxSize,
		DominantAxis = Enum.DominantAxis.Width,
	}, monitorShell)

	-- Inner glass border
	local innerBezel = make("Frame", {
		Name = "InnerBezel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.48, 0),
		Size = UDim2.new(1, -20, 1, -46),
		BackgroundColor3 = Color3.fromRGB(2, 6, 23),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, monitorShell)
	corner(innerBezel, 6)
	stroke(innerBezel, Color3.fromRGB(30, 41, 59), 2)

	-- Slim bottom monitor chin with HST badge, desk number and power LED
	make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.fromOffset(220, 16),
		BackgroundTransparency = 1,
		Text = string.format("HST  •  PC-%s", padded),
		TextColor3 = Color3.fromRGB(100, 116, 139),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 5,
	}, monitorShell)

	local led = make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -10),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = Color3.fromRGB(34, 197, 94),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, monitorShell)
	corner(led, 4)

	-- Render the shared desktop on the physical LCD. Each client owns its
	-- SurfaceGui copy so input remains local while the server synchronizes state.
	local displayDesk = workspace:FindFirstChild("Classroom")
	local decks = displayDesk and displayDesk:FindFirstChild("Decks")
	local deskModel = decks and decks:FindFirstChild(deskId)
	local computerModel = deskModel and deskModel:FindFirstChild("ZestawKomputerowy")
	local displayPart = computerModel and computerModel:FindFirstChild("Monitor_MatrycaLCD")
	if not displayPart and deskModel then
		local computer = deskModel:FindFirstChild("Computer")
		local monitor = computer and computer:FindFirstChild("HST Monitor")
		local other = monitor and monitor:FindFirstChild("Other")
		displayPart = other and other:FindFirstChild("Screen")
	end
	local deskSeat = deskModel and deskModel:FindFirstChildWhichIsA("Seat", true)

	local surfaceGui = nil
	local bezelGui = nil
	if displayPart and displayPart:IsA("BasePart") then
		surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Name = "ComputerSurface_" .. padded
		surfaceGui.Adornee = displayPart
		surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		surfaceGui.CanvasSize = Vector2.new(
			math.max(1, math.round(displayPart.Size.X * 440)),
			math.max(1, math.round(displayPart.Size.Y * 440))
		)
		surfaceGui.LightInfluence = 0
		surfaceGui.AlwaysOnTop = false
		surfaceGui.Active = false
		surfaceGui.Enabled = false
		surfaceGui.MaxDistance = 0
		surfaceGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		surfaceGui.ResetOnSpawn = false
		local towardSeat = deskSeat and (deskSeat.Position - displayPart.Position)
		local facesSeat = towardSeat and displayPart.CFrame.LookVector:Dot(towardSeat) >= 0
		surfaceGui.Face = facesSeat and Enum.NormalId.Front or Enum.NormalId.Back
		textScaleByLayer[surfaceGui] = state.fontSize / 100
		surfaceGui.Parent = playerGui
	else
		warn("Nie znaleziono matrycy monitora dla stanowiska " .. tostring(deskId))
	end

	local function inputToSurfaceCanvas(screenPosition)
		if not surfaceGui or not displayPart then return screenPosition end
		local camera = workspace.CurrentCamera
		if not camera then return screenPosition end
		-- InputObject.Position already accounts for the GUI inset. Subtracting it again shifted the ray away from the visible pointer.
		-- ScreenPointToRay uses the same inset-aware screen coordinates as InputObject.Position.
		local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
		local frontFace = surfaceGui.Face == Enum.NormalId.Front
		local normal = frontFace and displayPart.CFrame.LookVector or -displayPart.CFrame.LookVector
		local localFaceZ = frontFace and -displayPart.Size.Z / 2 or displayPart.Size.Z / 2
		local planePoint = displayPart.CFrame:PointToWorldSpace(Vector3.new(0, 0, localFaceZ))
		local denominator = ray.Direction:Dot(normal)
		if math.abs(denominator) < 1e-5 then return screenPosition end
		local distance = (planePoint - ray.Origin):Dot(normal) / denominator
		if distance < 0 then return screenPosition end
		local localPoint = displayPart.CFrame:PointToObjectSpace(ray.Origin + ray.Direction * distance)
		local xRatio = localPoint.X / displayPart.Size.X + 0.5
		if not frontFace then xRatio = 1 - xRatio end
		local yRatio = 0.5 - localPoint.Y / displayPart.Size.Y
		return Vector2.new(xRatio * surfaceGui.CanvasSize.X, yRatio * surfaceGui.CanvasSize.Y)
	end

	local stage = make("Frame", {
		Name = "MonitorStage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(12, 18, 32),
		ClipsDescendants = true,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, surfaceGui or innerBezel)
	monitorShell.Visible = surfaceGui == nil
	modalUnlock:Destroy()

	local scalableUiObjects = {}
	local currentUiScale = math.clamp(state.fontSize / 100, 0.8, 1.1)
	local function applyComputerFontScale(value)
		local scale = math.clamp(value / 100, 0.8, 1.1)
		currentUiScale = scale
		textScaleByLayer[gui] = scale
		if surfaceGui then textScaleByLayer[surfaceGui] = scale end
		for _, root in ipairs({ gui, surfaceGui }) do
			if root then
				for _, item in ipairs(root:GetDescendants()) do
					if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
						local baseSize = item:GetAttribute("ComputerBaseFontSize")
						if baseSize then item.TextSize = math.max(1, math.round(baseSize * scale)) end
					end
				end
			end
		end
		for _, scaleObject in ipairs(scalableUiObjects) do
			if scaleObject.Parent then scaleObject.Scale = scale end
		end
	end
	applyComputerFontScale(state.fontSize)

	local desktop = make("Frame", {
		Name = "Desktop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(15, 23, 42),
		BorderSizePixel = 0,
	}, stage)

	local wallpaperLayer = make("Frame", {
		Name = "WallpaperLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, desktop)

	local brightnessOverlay = make("Frame", {
		Name = "BrightnessOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		ZIndex = 999,
		Active = false,
		BorderSizePixel = 0,
	}, stage)

	local function applyMonitorTransform()
		stage.Rotation = state.rotation or 0
		local b = math.clamp(state.brightness or 100, 10, 250)
		if b < 100 then
			brightnessOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
			brightnessOverlay.BackgroundTransparency = b / 100
		elseif b > 100 then
			brightnessOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
			brightnessOverlay.BackgroundTransparency = math.clamp(1 - ((b - 100) / 250), 0.35, 1)
		else
			brightnessOverlay.BackgroundTransparency = 1
		end
	end

	-- Windows UI sound feedback (respects state.soundOn)
	local winSndFolder = Instance.new("Folder")
	winSndFolder.Name = "WinSounds"
	winSndFolder.Parent = gui
	local function mkWinSnd(name, id, vol, speed)
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Volume = vol
		s.PlaybackSpeed = speed or 1
		s.Parent = winSndFolder
		return s
	end
	local winClickSnd = mkWinSnd("Click", "rbxassetid://6895079853", 0.12, 1.15)
	local winNotifySnd = mkWinSnd("Notify", "rbxassetid://6895079853", 0.15, 0.9)
	local winErrSnd = mkWinSnd("Error", "rbxassetid://9066167010", 0.16, 0.92)
	local function playWinSound(kind)
		if state.soundOn == false then return end
		local s = (kind == "error" and winErrSnd) or (kind == "notify" and winNotifySnd) or winClickSnd
		pcall(function() s:Play() end)
	end

	-- Themeable refs (Windows 11 Dark / Light Fluent palette)
	local themeWindows = {}
	local themePanels = {}
	local themeHeaders = {}
	local taskbar, startMenu, wifiPanel

	local function applyTheme(mode)
		state.theme = mode
		local light = (mode == "light")
		local bgMain = light and Color3.fromRGB(236, 233, 216) or Color3.fromRGB(38, 44, 52)
		local bgHeader = light and Color3.fromRGB(0, 85, 234) or Color3.fromRGB(28, 62, 134)
		local bgBar = light and Color3.fromRGB(36, 94, 219) or Color3.fromRGB(24, 58, 132)
		local borderCol = light and Color3.fromRGB(0, 60, 168) or Color3.fromRGB(56, 92, 164)
		local titleCol = Color3.fromRGB(255, 255, 255)
		for _, w in ipairs(themeWindows) do
			w.BackgroundColor3 = bgMain
			local s = w:FindFirstChildOfClass("UIStroke")
			if s then s.Color = borderCol end
		end
		for _, hInfo in ipairs(themeHeaders) do
			if hInfo.header then hInfo.header.BackgroundColor3 = bgHeader end
			if hInfo.title then hInfo.title.TextColor3 = titleCol end
			if hInfo.div then hInfo.div.BackgroundColor3 = borderCol end
		end
		for _, p in ipairs(themePanels) do
			p.BackgroundColor3 = bgMain
		end
		if taskbar then taskbar.BackgroundColor3 = bgBar end
		if startMenu then startMenu.BackgroundColor3 = bgMain end
		if wifiPanel then wifiPanel.BackgroundColor3 = bgMain end
	end

	-- Etykiety przyklejone do ramki monitora (styl papierowej kartki)
	local pcDock = make("Frame", {
		Name = "PCControlDock",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -20),
		Size = UDim2.fromOffset(374, 42),
		BackgroundColor3 = Color3.fromRGB(241, 235, 222),
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ZIndex = 98,
		Visible = false,
	}, gui)
	corner(pcDock, 2)
	stroke(pcDock, Color3.fromRGB(168, 152, 122), 1.3)

	local lookBtn = make("TextButton", {
		Name = "LookAround",
		Position = UDim2.fromOffset(6, 5),
		Size = UDim2.fromOffset(172, 32),
		BackgroundColor3 = Color3.fromRGB(30, 48, 38),
		AutoButtonColor = false,
		Text = "Rozejrzyj się  [V]",
		TextColor3 = Color3.fromRGB(238, 234, 220),
		Font = Enum.Font.SourceSansBold,
		TextSize = 13,
		ZIndex = 99,
	}, pcDock)
	corner(lookBtn, 2)
	lookBtn.MouseEnter:Connect(function() TweenService:Create(lookBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(44, 68, 54) }):Play() end)
	lookBtn.MouseLeave:Connect(function() TweenService:Create(lookBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(30, 48, 38) }):Play() end)

	local exitBtn = make("TextButton", {
		Name = "ExitMonitor",
		Position = UDim2.fromOffset(184, 5),
		Size = UDim2.fromOffset(184, 32),
		BackgroundColor3 = Color3.fromRGB(174, 36, 36),
		AutoButtonColor = false,
		Text = "",
		ZIndex = 99,
	}, pcDock)
	corner(exitBtn, 2)
	exitBtn.MouseEnter:Connect(function() TweenService:Create(exitBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(198, 48, 48) }):Play() end)
	exitBtn.MouseLeave:Connect(function() TweenService:Create(exitBtn, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(174, 36, 36) }):Play() end)
	do
		local xBox = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 100 }, exitBtn)
		local l1 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 2), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 100 }, xBox)
		corner(l1, 1)
		local l2 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 2), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 100 }, xBox)
		corner(l2, 1)
		make("TextLabel", {
			Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -36, 1, 0), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("Odejdź od PC-%s", padded),
			TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 100,
		}, exitBtn)
	end

	lookBtn.Activated:Connect(function()
		playWinSound("click")
		lookingAround = true
		gui.Enabled = false
		pcDock.Visible = false
		if surfaceGui then surfaceGui.Active = false end
		lookPromptGui.Enabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		player:SetAttribute("DeskLookAround", true)
		local cam = workspace.CurrentCamera
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if cam and hum then cam.CameraType = Enum.CameraType.Custom; cam.CameraSubject = hum end
	end)

	-- Windows 11 Notification Toast (bottom-right above taskbar)
	local toast = make("TextLabel", {
		Name = "Toast",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -56),
		Size = UDim2.fromOffset(300, 38),
		BackgroundColor3 = Color3.fromRGB(32, 32, 36),
		TextColor3 = Color3.fromRGB(244, 244, 245),
		Font = Enum.Font.GothamSemibold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Visible = false,
		ZIndex = 120,
	}, desktop)
	corner(toast, 8)
	stroke(toast, Color3.fromRGB(0, 120, 212), 1.5)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, toast)

	local toastSerial = 0
	local function showToast(msg)
		toastSerial += 1
		local cur = toastSerial
		toast.Text = tostring(msg)
		toast.Visible = true
		toast.Position = UDim2.new(1, -14, 1, -44)
		TweenService:Create(toast, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(1, -14, 1, -56) }):Play()
		playWinSound("notify")
		task.delay(2.8, function()
			if cur == toastSerial then toast.Visible = false end
		end)
	end

	-- Desktop click catcher (dismisses Start Menu / Wi-Fi panel like real Windows)
	local desktopClickCatcher = make("TextButton", {
		Name = "DesktopClickCatcher",
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 1,
	}, desktop)

	-- Desktop Icons (Windows 2-column grid with all 8 apps)
	local iconsPanel = make("Frame", {
		Name = "DesktopIcons",
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.new(0, 184, 1, -72),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, desktop)
	table.insert(scalableUiObjects, make("UIScale", { Scale = currentUiScale }, iconsPanel))
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(84, 78),
		CellPadding = UDim2.fromOffset(8, 8),
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, iconsPanel)

	-- Windows layer
	local windowsLayer = make("Frame", {
		Name = "WindowsLayer",
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		ZIndex = 10,
	}, desktop)

	local openApps = {}
	local minimizedApps = {}
	local appWindows = {}
	local activeApp = nil
	local applyingRemoteActivity = false
	local frozenApp = nil
	local bsodActive = false
	local topZ = 20

	local renderTaskbar, renderBrowserPage, renderExplorer, resetSnake, resetTetris, renderPaintGrid
	local loginScreen, powerScreen, bsodScreen, rickrollScreen, showLogin, shutdownPC, bootPC, triggerBSOD, triggerFreeze, spawnAd

	local function isVisibleApp(id)
		return openApps[id] == true and minimizedApps[id] ~= true
	end

	local buildExtraActivity = function() return {} end
	local lastScreenSync = 0
	local screenSyncQueued = false
	local function syncScreenActivity()
		if applyingRemoteActivity then return end
		local now = os.clock()
		if now - lastScreenSync < 0.08 then
			if not screenSyncQueued then
				screenSyncQueued = true
				task.delay(0.08, function()
					screenSyncQueued = false
					syncScreenActivity()
				end)
			end
			return
		end
		lastScreenSync = now
		local snapshot = {
			open = {}, minimized = {}, activeApp = activeApp, positions = {},
			startMenuVisible = startMenu and startMenu.Visible or false,
			wifiPanelVisible = wifiPanel and wifiPanel.Visible or false,
		}
		for id, isOpen in pairs(openApps) do if isOpen then snapshot.open[id] = true end end
		for id, isMinimized in pairs(minimizedApps) do if isMinimized then snapshot.minimized[id] = true end end
		for id, win in pairs(appWindows) do
			local pos = win.Position
			snapshot.positions[id] = { pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset }
		end
		for key, value in pairs(buildExtraActivity()) do snapshot[key] = value end
		syncState("screenActivity", snapshot)
	end

	local function focusApp(id)
		if startMenu then startMenu.Visible = false end
		if wifiPanel then wifiPanel.Visible = false end
		activeApp = id
		for appId, w in pairs(appWindows) do
			local st = w:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = (appId == id) and Color3.fromRGB(0, 120, 212) or ((state.theme == "light") and Color3.fromRGB(203, 213, 225) or Color3.fromRGB(64, 64, 70))
				st.Thickness = (appId == id) and 1.5 or 1
			end
		end
		local w = appWindows[id]
		if w then
			topZ += 1
			w.ZIndex = topZ
		end
		if renderTaskbar then renderTaskbar() end
		syncScreenActivity()
	end

	local function openApp(id)
		local w = appWindows[id]
		if not w then return end
		playWinSound("click")
		local wasOpen = openApps[id] == true
		openApps[id] = true
		minimizedApps[id] = nil
		w.Visible = true
		if not wasOpen then
			if id == "snake" and resetSnake then resetSnake() end
			if id == "tetris" and resetTetris then resetTetris() end
		end
		if id == "browser" and renderBrowserPage then renderBrowserPage() end
		if id == "explorer" and renderExplorer then renderExplorer() end
		if id == "paint" and renderPaintGrid then renderPaintGrid() end
		focusApp(id)
		syncScreenActivity()
	end

	local function minimizeApp(id)
		local w = appWindows[id]
		if not w then return end
		minimizedApps[id] = true
		w.Visible = false
		if activeApp == id then activeApp = nil end
		if renderTaskbar then renderTaskbar() end
		syncScreenActivity()
	end

	local function closeApp(id)
		local w = appWindows[id]
		if not w then return end
		if frozenApp == id then
			local ov = w:FindFirstChild("FreezeOverlay")
			if ov then ov:Destroy() end
			frozenApp = nil
		end
		openApps[id] = nil
		minimizedApps[id] = nil
		w.Visible = false
		if activeApp == id then activeApp = nil end
		if renderTaskbar then renderTaskbar() end
		syncScreenActivity()
	end

	local function toggleApp(id)
		if not openApps[id] or minimizedApps[id] then openApp(id)
		elseif activeApp == id then minimizeApp(id)
		else focusApp(id) end
	end

	local function showDesktop()
		if startMenu then startMenu.Visible = false end
		if wifiPanel then wifiPanel.Visible = false end
		for id, isOpen in pairs(openApps) do
			if isOpen and not minimizedApps[id] then minimizeApp(id) end
		end
	end

	local selectedDesktopIcon = nil
	local desktopIconStrokes = {}

	desktopClickCatcher.Activated:Connect(function()
		if startMenu then startMenu.Visible = false end
		if wifiPanel then wifiPanel.Visible = false end
		selectedDesktopIcon = nil
		for _, st in pairs(desktopIconStrokes) do st.Transparency = 1 end
	end)

	for i, id in ipairs({ "kszamp", "browser", "notepad", "paint", "explorer", "settings", "snake", "tetris" }) do
		local meta = APP_MAP[id]
		local btn = make("TextButton", {
			Name = "Icon_" .. id,
			Size = UDim2.fromOffset(84, 78),
			BackgroundColor3 = Color3.fromRGB(0, 120, 212),
			BackgroundTransparency = 1,
			Text = "",
			LayoutOrder = i,
			AutoButtonColor = false,
		}, iconsPanel)
		corner(btn, 6)
		local icStroke = stroke(btn, Color3.fromRGB(96, 205, 255), 1, 1)
		desktopIconStrokes[id] = icStroke

		local badge = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(42, 42),
			BackgroundColor3 = meta.color,
			BorderSizePixel = 0,
		}, btn)
		corner(badge, 10)
		local glyphColor = meta.textDark and Color3.fromRGB(15, 23, 42) or Color3.new(1, 1, 1)
		local glyph = drawAppIcon(badge, id, 24, glyphColor)
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -4, 0, 20),
			BackgroundTransparency = 1,
			Text = meta.name,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.25,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, btn)
		btn.MouseEnter:Connect(function()
			if selectedDesktopIcon ~= id then btn.BackgroundTransparency = 0.84 end
		end)
		btn.MouseLeave:Connect(function()
			if selectedDesktopIcon ~= id then btn.BackgroundTransparency = 1 end
		end)
		btn.Activated:Connect(function()
			selectedDesktopIcon = id
			for k, st in pairs(desktopIconStrokes) do st.Transparency = (k == id) and 0.25 or 1 end
			openApp(id)
		end)
	end

	-- Windows 11 Fluent Window Builder (proper — □ ✕ order, clamped drag, dbl-click maximize)
	local function createWindow(id, size, pos, headerTitle)
		local meta = APP_MAP[id]
		local win = make("Frame", {
			Name = "Win_" .. id,
			Position = pos,
			Size = size,
			BackgroundColor3 = Color3.fromRGB(236, 233, 216),
			Visible = false,
			ClipsDescendants = true,
			Active = true,
			ZIndex = 20,
		}, windowsLayer)
		table.insert(scalableUiObjects, make("UIScale", { Scale = currentUiScale }, win))
		corner(win, 4)
		stroke(win, Color3.fromRGB(0, 60, 168), 2, 0)
		table.insert(themeWindows, win)

		local header = make("Frame", {
			Name = "Header",
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = Color3.fromRGB(0, 85, 234),
			BorderSizePixel = 0,
			Active = true,
		}, win)
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(48, 128, 250), Color3.fromRGB(0, 72, 204)), Rotation = 90 }, header)
		-- Subtle Windows accent strip on top edge of titlebar
		make("Frame", {
			Size = UDim2.new(0, 3, 1, 0),
			BackgroundColor3 = meta.color,
			BorderSizePixel = 0,
		}, header)
		local headerDiv = make("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.fromRGB(52, 52, 58),
			BorderSizePixel = 0,
		}, header)

		local wg = drawAppIcon(header, id, 15, Color3.new(1, 1, 1))
		wg.AnchorPoint = Vector2.new(0, 0.5)
		wg.Position = UDim2.new(0, 12, 0.5, 0)
		local titleLbl = make("TextLabel", {
			Size = UDim2.new(1, -142, 1, 0),
			Position = UDim2.fromOffset(32, 0),
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = headerTitle or meta.name,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			Font = Enum.Font.SourceSansBold,
			TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, header)
		table.insert(themeHeaders, { header = header, title = titleLbl, div = headerDiv })

		local controls = make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(114, 34),
			BackgroundTransparency = 1,
		}, header)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, controls)

		local maximized = false
		local savedPos, savedSize = pos, size
		local function toggleMaximize()
			maximized = not maximized
			if maximized then
				savedPos, savedSize = win.Position, win.Size
				win.Position = UDim2.fromOffset(0, 0)
				win.Size = UDim2.fromScale(1, 1)
			else
				win.Position, win.Size = savedPos, savedSize
			end
			focusApp(id)
		end

		local ctrlCol = Color3.fromRGB(228, 228, 231)

		-- 1. Minimize (—)
		local minBtn = make("TextButton", {
			Name = "MinimizeBtn",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(38, 34),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, controls)
		local dash = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			Size = UDim2.fromOffset(11, 1.5),
			BackgroundColor3 = ctrlCol,
			BorderSizePixel = 0,
		}, minBtn)
		minBtn.MouseEnter:Connect(function() minBtn.BackgroundTransparency = 0.88 end)
		minBtn.MouseLeave:Connect(function() minBtn.BackgroundTransparency = 1 end)
		minBtn.Activated:Connect(function() playWinSound("click") minimizeApp(id) end)

		-- 2. Maximize (□)
		local maxBtn = make("TextButton", {
			Name = "MaximizeBtn",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(38, 34),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, controls)
		local sq = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, maxBtn)
		corner(sq, 1)
		stroke(sq, ctrlCol, 1.3)
		maxBtn.MouseEnter:Connect(function() maxBtn.BackgroundTransparency = 0.88 end)
		maxBtn.MouseLeave:Connect(function() maxBtn.BackgroundTransparency = 1 end)
		maxBtn.Activated:Connect(function() playWinSound("click") toggleMaximize() end)

		-- 3. Close (✕ — authentic Windows red #E81123 hover)
		local clsBtn = make("TextButton", {
			Name = "CloseBtn",
			LayoutOrder = 3,
			Size = UDim2.fromOffset(38, 34),
			BackgroundColor3 = Color3.fromRGB(232, 17, 35),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, controls)
		local x1 = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(12, 1.5),
			Rotation = 45,
			BackgroundColor3 = ctrlCol,
			BorderSizePixel = 0,
		}, clsBtn)
		local x2 = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(12, 1.5),
			Rotation = -45,
			BackgroundColor3 = ctrlCol,
			BorderSizePixel = 0,
		}, clsBtn)
		clsBtn.MouseEnter:Connect(function()
			clsBtn.BackgroundTransparency = 0
			x1.BackgroundColor3 = Color3.new(1, 1, 1)
			x2.BackgroundColor3 = Color3.new(1, 1, 1)
		end)
		clsBtn.MouseLeave:Connect(function()
			clsBtn.BackgroundTransparency = 1
			x1.BackgroundColor3 = ctrlCol
			x2.BackgroundColor3 = ctrlCol
		end)
		clsBtn.Activated:Connect(function() playWinSound("click") closeApp(id) end)

		local body = make("Frame", {
			Name = "Body",
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 1, -34),
			BackgroundTransparency = 1,
		}, win)

		win.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				focusApp(id)
			end
		end)

		local dragging = false
		local dragStart, startPos
		local lastHeaderClick = 0
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local now = os.clock()
				if now - lastHeaderClick < 0.32 then
					lastHeaderClick = 0
					toggleMaximize()
					return
				end
				lastHeaderClick = now
				if maximized then return end
				dragging = true
				dragStart = inputToSurfaceCanvas(input.Position)
				startPos = win.Position
				focusApp(id)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if not dragging then return end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local sens = state.sensitivity or 1.0
				local delta = inputToSurfaceCanvas(input.Position) - dragStart
				local maxW = math.max(200, windowsLayer.AbsoluteSize.X - 80)
				local maxH = math.max(120, windowsLayer.AbsoluteSize.Y - 40)
				local newX = math.clamp(startPos.X.Offset + math.floor(delta.X * sens), -win.AbsoluteSize.X + 80, maxW)
				local newY = math.clamp(startPos.Y.Offset + math.floor(delta.Y * sens), 0, maxH)
				win.Position = UDim2.new(startPos.X.Scale, newX, startPos.Y.Scale, newY)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local wasDragging = dragging
				dragging = false
				if wasDragging then syncScreenActivity() end
			end
		end)

		appWindows[id] = win
		return body, win
	end

	-- 1. KSZAMP CONTROL PANEL
	local kszampBody = createWindow("kszamp", UDim2.fromOffset(390, 310), UDim2.fromOffset(214, 24), "kszamp Control Panel")
	make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, kszampBody)

	local kszampLog = make("TextLabel", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 110),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.35, TextColor3 = Color3.fromRGB(52, 211, 153),
		Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true, Text = string.format("[kszamp] Gotowy do uruchomienia usług... (PC-%s)", padded),
	}, kszampBody)
	corner(kszampLog, 6)
	stroke(kszampLog, Color3.fromRGB(30, 41, 59), 1)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, kszampLog)

	local serviceRows = {}
	local function updateServiceRow(name)
		local r = serviceRows[name]
		if not r then return end
		local active = state.services[name] == true
		r.status.Text = active and "Running" or "Stopped"
		r.status.TextColor3 = active and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(251, 113, 133)
		r.btn.Text = active and "Stop" or "Start"
		r.btn.BackgroundColor3 = active and Color3.fromRGB(225, 29, 72) or Color3.fromRGB(5, 150, 105)
	end
	local function toggleService(name)
		state.services[name] = not state.services[name]
		updateServiceRow(name)
		kszampLog.Text = kszampLog.Text .. "\n[" .. name .. "] " .. (state.services[name] and "Uruchomiono." or "Zatrzymano.")
		syncState("services", state.services)
		if openApps.browser and renderBrowserPage then renderBrowserPage() end
	end
	for i, svc in ipairs({ { id = "apache", label = "Apache" }, { id = "mysql", label = "MySQL" } }) do
		local row = make("Frame", { Position = UDim2.fromOffset(0, (i - 1) * 72), Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, kszampBody)
		corner(row, 8)
		stroke(row, Color3.fromRGB(51, 65, 85), 1)
		make("TextLabel", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(150, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = svc.label, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13 }, row)
		local st = make("TextLabel", { Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(150, 18), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Stopped", TextColor3 = Color3.fromRGB(251, 113, 133), Font = Enum.Font.Gotham, TextSize = 11 }, row)
		local bt = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(78, 30), BackgroundColor3 = Color3.fromRGB(5, 150, 105), Text = "Start", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, row)
		corner(bt, 5)
		bt.Activated:Connect(function() toggleService(svc.id) end)
		serviceRows[svc.id] = { status = st, btn = bt }
		updateServiceRow(svc.id)
	end

	-- 2. NOTATNIK
	local notepadBody = createWindow("notepad", UDim2.fromOffset(390, 290), UDim2.fromOffset(246, 72), "Notatnik")
	local notepadBox = make("TextBox", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(2, 6, 23), TextColor3 = Color3.fromRGB(241, 245, 249),
		Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		MultiLine = true, ClearTextOnFocus = false, TextWrapped = true, Text = state.notepadText or "",
	}, notepadBody)
	make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, notepadBox)
	notepadBox.FocusLost:Connect(function() syncState("notepadText", notepadBox.Text) end)

	-- 3. PRZEGLĄDARKA + OFFLINE DINO
	local browserBody = createWindow("browser", UDim2.fromOffset(660, 400), UDim2.fromOffset(210, 24), "Przeglądarka")
	local tabsBar = make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(2, 6, 23), BorderSizePixel = 0 }, browserBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3), VerticalAlignment = Enum.VerticalAlignment.Bottom }, tabsBar)

	local navBar = make("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(30, 41, 59), BorderSizePixel = 0 }, browserBody)
	local backBtn = make("TextButton", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(26, 24), BackgroundColor3 = Color3.fromRGB(51, 65, 85), Text = "←", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, navBar)
	corner(backBtn, 5)
	local fwdBtn = make("TextButton", { Position = UDim2.fromOffset(36, 5), Size = UDim2.fromOffset(26, 24), BackgroundColor3 = Color3.fromRGB(51, 65, 85), Text = "→", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, navBar)
	corner(fwdBtn, 5)
	local urlBox = make("TextBox", {
		Position = UDim2.fromOffset(68, 5), Size = UDim2.new(1, -132, 0, 24), BackgroundColor3 = Color3.fromRGB(15, 23, 42),
		TextColor3 = Color3.fromRGB(241, 245, 249), Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Text = "localhost/phpmyadmin",
	}, navBar)
	corner(urlBox, 12)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, urlBox)
	local goBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 5), Size = UDim2.fromOffset(52, 24), BackgroundColor3 = Color3.fromRGB(2, 132, 199), Text = "Idź", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, navBar)
	corner(goBtn, 12)

	local bmBar = make("Frame", { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(15, 23, 42), BorderSizePixel = 0 }, browserBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Center }, bmBar)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, bmBar)
	make("TextLabel", { Size = UDim2.fromOffset(54, 18), BackgroundTransparency = 1, Text = "Ulubione:", TextColor3 = Color3.fromRGB(100, 116, 139), Font = Enum.Font.Gotham, TextSize = 10 }, bmBar)

	local browserContent = make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 90), Size = UDim2.new(1, 0, 1, -90), BackgroundColor3 = Color3.fromRGB(15, 23, 42),
		BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6,
	}, browserBody)

	local browserTabs = { { id = 1, url = "localhost/phpmyadmin", history = { "localhost/phpmyadmin" }, historyIdx = 1 } }
	local activeTabId, nextTabId = 1, 2
	local dinoState = nil

	local function getActiveTab()
		for _, t in ipairs(browserTabs) do if t.id == activeTabId then return t end end
		return browserTabs[1]
	end
	local function tabTitle(url)
		if url == "localhost/phpmyadmin" then return "phpMyAdmin"
		elseif url == "localhost/strona" then return "projekt/index.php"
		elseif url == "chattpg.ai" then return "chatTPG"
		elseif url == "google.pl" then return "Google"
		elseif url == "newtab" then return "Nowa karta"
		else return string.sub(url, 1, 16) end
	end

	spawnAd = function()
		if state.powerState ~= "on" then return end
		local a = ADS_LIST[math.random(1, #ADS_LIST)]
		local ad = make("Frame", {
			Position = UDim2.fromOffset(math.random(60, 440), math.random(50, 260)), Size = UDim2.fromOffset(256, 132),
			BackgroundColor3 = Color3.fromRGB(254, 249, 195), ZIndex = 90,
		}, desktop)
		corner(ad, 6)
		stroke(ad, Color3.fromRGB(220, 38, 38), 2)
		local top = make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.fromRGB(220, 38, 38), BorderSizePixel = 0 }, ad)
		make("TextLabel", { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1, Text = "REKLAMA", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, top)
		local xBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, top)
		xBtn.Activated:Connect(function() ad:Destroy() if math.random() < 0.3 then spawnAd() end end)
		make("TextLabel", { Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 28), BackgroundTransparency = 1, Text = a[1], TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.GothamBold, TextSize = 12, TextWrapped = true }, ad)
		make("TextLabel", { Position = UDim2.fromOffset(10, 60), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1, Text = a[2], TextColor3 = Color3.fromRGB(51, 65, 85), Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true }, ad)
		local go = make("TextButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(110, 26), BackgroundColor3 = Color3.fromRGB(22, 163, 74), Text = a[3], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, ad)
		corner(go, 5)
		go.Activated:Connect(function() ad:Destroy() spawnAd() spawnAd() end)
	end

	local function navigateBrowser(raw)
		local tab = getActiveTab()
		local url = string.gsub(string.gsub(tostring(raw or "newtab"), "^%s*(.-)%s*$", "%1"), "^https?://", "")
		if url == "" then url = "newtab" end
		tab.url = url
		if tab.history[tab.historyIdx] ~= url then
			for i = #tab.history, tab.historyIdx + 1, -1 do table.remove(tab.history, i) end
			table.insert(tab.history, url)
			tab.historyIdx = #tab.history
		end
		if isOnline() and isShadyUrl(url) then
			task.delay(0.9, function() spawnAd() task.wait(0.35) spawnAd() end)
		end
		if renderBrowserPage then renderBrowserPage() end
		syncScreenActivity()
	end

	backBtn.Activated:Connect(function()
		local t = getActiveTab()
		if t.historyIdx > 1 then t.historyIdx -= 1 t.url = t.history[t.historyIdx] renderBrowserPage() syncScreenActivity() end
	end)
	fwdBtn.Activated:Connect(function()
		local t = getActiveTab()
		if t.historyIdx < #t.history then t.historyIdx += 1 t.url = t.history[t.historyIdx] renderBrowserPage() syncScreenActivity() end
	end)
	goBtn.Activated:Connect(function() navigateBrowser(urlBox.Text) end)
	urlBox.FocusLost:Connect(function(enter) if enter then navigateBrowser(urlBox.Text) end end)

	for _, bm in ipairs({
		{ label = "localhost/phpmyadmin", url = "localhost/phpmyadmin", col = Color3.fromRGB(125, 211, 252) },
		{ label = "localhost/strona", url = "localhost/strona", col = Color3.fromRGB(110, 231, 183) },
		{ label = "chatTPG", url = "chattpg.ai", col = Color3.fromRGB(216, 180, 254) },
		{ label = "Google", url = "google.pl", col = Color3.fromRGB(203, 213, 225) },
		{ label = "darmowe-gry.pl", url = "darmowe-gry.pl", col = Color3.fromRGB(252, 211, 77) },
	}) do
		local b = make("TextButton", { Size = UDim2.fromOffset(#bm.label * 6.5 + 14, 18), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = bm.label, TextColor3 = bm.col, Font = Enum.Font.GothamSemibold, TextSize = 10 }, bmBar)
		corner(b, 4)
		b.Activated:Connect(function() navigateBrowser(bm.url) end)
	end

	local function renderTabs()
		clearChildren(tabsBar, true)
		for _, t in ipairs(browserTabs) do
			local act = t.id == activeTabId
			local tb = make("Frame", { Size = UDim2.fromOffset(122, 26), BackgroundColor3 = act and Color3.fromRGB(30, 41, 59) or Color3.fromRGB(15, 23, 42), BorderSizePixel = 0 }, tabsBar)
			corner(tb, 6)
			local sel = make("TextButton", { Size = UDim2.new(1, -22, 1, 0), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = tabTitle(t.url), TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(148, 163, 184), Font = act and Enum.Font.GothamBold or Enum.Font.Gotham, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd }, tb)
			sel.Activated:Connect(function() activeTabId = t.id renderBrowserPage() end)
			local x = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "×", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.GothamBold, TextSize = 12 }, tb)
			x.Activated:Connect(function()
				if #browserTabs == 1 then
					browserTabs[1] = { id = browserTabs[1].id, url = "newtab", history = { "newtab" }, historyIdx = 1 }
				else
					local idx = 1
					for i, item in ipairs(browserTabs) do if item.id == t.id then idx = i break end end
					table.remove(browserTabs, idx)
					if activeTabId == t.id then activeTabId = browserTabs[math.max(1, idx - 1)].id end
				end
				renderBrowserPage()
			end)
		end
		local addTab = make("TextButton", { Size = UDim2.fromOffset(26, 24), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = "+", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14 }, tabsBar)
		corner(addTab, 5)
		addTab.Activated:Connect(function()
			local nt = { id = nextTabId, url = "newtab", history = { "newtab" }, historyIdx = 1 }
			nextTabId += 1
			table.insert(browserTabs, nt)
			activeTabId = nt.id
			renderBrowserPage()
		end)
	end

	renderBrowserPage = function()
		renderTabs()
		dinoState = nil
		local tab = getActiveTab()
		urlBox.Text = tab.url
		clearChildren(browserContent, false)

		local isLocal = (tab.url == "newtab") or (string.sub(tab.url, 1, 9) == "localhost")
		if not isLocal and not isOnline() then
			browserContent.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 26), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Brak zasięgu", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 22 }, browserContent)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 58), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Nie masz połączenia z internetem (" .. tab.url .. ").", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 12 }, browserContent)
			local wfBtn = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 86), Size = UDim2.fromOffset(146, 28), BackgroundColor3 = Color3.fromRGB(2, 132, 199), Text = "Sprawdź sieci Wi-Fi", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, browserContent)
			corner(wfBtn, 6)
			wfBtn.Activated:Connect(function() wifiPanel.Visible = true syncScreenActivity() end)

			-- Playable Dino canvas!
			local dinoCanvas = make("TextButton", {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 128), Size = UDim2.fromOffset(560, 150),
				BackgroundColor3 = Color3.fromRGB(2, 6, 23), Text = "", AutoButtonColor = false, ClipsDescendants = true,
			}, browserContent)
			corner(dinoCanvas, 6)
			stroke(dinoCanvas, Color3.fromRGB(51, 65, 85), 1)
			make("Frame", { Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(71, 85, 105), BorderSizePixel = 0 }, dinoCanvas)
			local dinoSpr = make("Frame", { Position = UDim2.fromOffset(40, 94), Size = UDim2.fromOffset(24, 28), BackgroundColor3 = Color3.fromRGB(226, 232, 240), BorderSizePixel = 0 }, dinoCanvas)
			make("Frame", { Position = UDim2.fromOffset(16, 4), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(2, 6, 23), BorderSizePixel = 0 }, dinoSpr)
			local dScoreLbl = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(110, 18), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right, Text = "Wynik: 0", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Code, TextSize = 11 }, dinoCanvas)
			local dOverLbl = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(420, 26), BackgroundTransparency = 1, Text = "Koniec gry – spacja lub kliknięcie, aby zagrać", TextColor3 = Color3.fromRGB(248, 250, 252), Font = Enum.Font.Code, TextSize = 12, Visible = false }, dinoCanvas)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 286), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Spacja lub kliknięcie – skok", TextColor3 = Color3.fromRGB(100, 116, 139), Font = Enum.Font.Gotham, TextSize = 10 }, browserContent)

			dinoState = { y = 0, vy = 0, obs = {}, speed = 5, score = 0, over = false, gap = 220, spr = dinoSpr, canvas = dinoCanvas, scoreLbl = dScoreLbl, overLbl = dOverLbl }
			local function jump()
				if not dinoState then return end
				if dinoState.over then renderBrowserPage() return end
				if dinoState.y <= 0 then dinoState.vy = 11 end
			end
			dinoCanvas.Activated:Connect(jump)
			dinoState.jump = jump
			return
		end

		if tab.url == "newtab" then
			browserContent.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 70), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Nowa karta", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 18 }, browserContent)
			local b1 = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -66, 0, 120), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = Color3.fromRGB(2, 132, 199), Text = "phpMyAdmin", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, browserContent)
			corner(b1, 6)
			b1.Activated:Connect(function() navigateBrowser("localhost/phpmyadmin") end)
			local b2 = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 66, 0, 120), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = Color3.fromRGB(147, 51, 234), Text = "chatTPG", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, browserContent)
			corner(b2, 6)
			b2.Activated:Connect(function() navigateBrowser("chattpg.ai") end)
			return
		end

		if tab.url == "chattpg.ai" then
			browserContent.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
			local list = make("Frame", { Size = UDim2.new(1, -24, 0, 0), Position = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y }, browserContent)
			make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
			for i, m in ipairs(state.chatHistory) do
				local msg = make("TextLabel", {
					Size = UDim2.new(0.85, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = m.role == "ai" and Color3.fromRGB(30, 41, 59) or Color3.fromRGB(79, 70, 229),
					TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left, Text = m.text, LayoutOrder = i,
				}, list)
				corner(msg, 8)
				make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, msg)
			end
			local row = make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = 9999 }, list)
			local inp = make("TextBox", {
				Size = UDim2.new(1, -84, 0, 30), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = Color3.fromRGB(15, 23, 42),
				TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 12, PlaceholderText = "Napisz wiadomość...", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
			}, row)
			corner(inp, 6)
			stroke(inp, Color3.fromRGB(51, 65, 85), 1)
			make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, inp)
			local send = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 6), Size = UDim2.fromOffset(76, 30), BackgroundColor3 = Color3.fromRGB(147, 51, 234), Text = "Wyślij", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, row)
			corner(send, 6)
			local function doSend()
				local txt = string.gsub(inp.Text, "^%s*(.-)%s*$", "%1")
				if txt == "" then return end
				table.insert(state.chatHistory, { role = "user", text = txt })
				local lower = string.lower(txt)
				local reply = "Mogę pomóc Ci z zapytaniami SQL (SELECT, UPDATE, CREATE DATABASE) albo wyjaśnić strukturę tabel."
				if string.find(lower, "update") then reply = "Przykład składni: UPDATE uczniowie SET ocena = 5 WHERE id = 1;"
				elseif string.find(lower, "select") then reply = "Przykład: SELECT * FROM uczniowie;"
				elseif string.find(lower, "baz") then reply = "Nową bazę możesz utworzyć poleceniem CREATE DATABASE nazwa_bazy; lub w panelu po lewej." end
				table.insert(state.chatHistory, { role = "ai", text = reply })
				syncState("chatHistory", state.chatHistory)
				renderBrowserPage()
			end
			send.Activated:Connect(doSend)
			inp.FocusLost:Connect(function(enter) if enter then doSend() end end)
			return
		end

		if string.sub(tab.url, 1, 9) == "localhost" then
			if not state.services.apache or not state.services.mysql then
				browserContent.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
				make("TextLabel", { Position = UDim2.new(0, 0, 0, 100), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Ta witryna jest nieosiągalna", TextColor3 = Color3.fromRGB(251, 113, 133), Font = Enum.Font.GothamBold, TextSize = 20 }, browserContent)
				make("TextLabel", { Position = UDim2.new(0, 0, 0, 132), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "ERR_CONNECTION_REFUSED (" .. tab.url .. ")", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Code, TextSize = 11 }, browserContent)
				return
			end
			if string.sub(tab.url, 1, 16) == "localhost/strona" then
				browserContent.BackgroundColor3 = Color3.new(1, 1, 1)
				local pad = make("Frame", { Position = UDim2.fromOffset(24, 20), Size = UDim2.new(1, -48, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, browserContent)
				make("UIListLayout", { Padding = UDim.new(0, 8) }, pad)
				make("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Moja strona", TextColor3 = Color3.fromRGB(67, 56, 202), Font = Enum.Font.GothamBold, TextSize = 24 }, pad)
				make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "projekt/index.php działa na Apache + MySQL ✓", TextColor3 = Color3.fromRGB(71, 85, 105), Font = Enum.Font.Gotham, TextSize = 13 }, pad)
				local db = state.databases.klasa_t4cwl
				if db and db.rows then
					for _, r in ipairs(db.rows) do
						make("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(241, 245, 249), TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("  • %s – ocena %s", tostring(r.imie), tostring(r.ocena)), TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.GothamSemibold, TextSize = 12 }, pad)
					end
				end
				return
			end

			browserContent.BackgroundColor3 = Color3.fromRGB(241, 245, 249)
			local wrapper = make("Frame", { Size = UDim2.new(1, 0, 0, 390), BackgroundTransparency = 1 }, browserContent)
			local sidebar = make("Frame", { Size = UDim2.new(0, 160, 1, 0), BackgroundColor3 = Color3.fromRGB(226, 232, 240), BorderSizePixel = 0 }, wrapper)
			make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, sidebar)
			make("UIListLayout", { Padding = UDim.new(0, 4) }, sidebar)
			make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "phpMyAdmin", TextColor3 = Color3.fromRGB(51, 65, 85), Font = Enum.Font.GothamBold, TextSize = 12 }, sidebar)
			local dbNames = {}
			for k in pairs(state.databases) do table.insert(dbNames, k) end
			table.sort(dbNames)
			for _, dbName in ipairs(dbNames) do
				local act = dbName == state.selectedDbName
				local b = make("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = act and Color3.fromRGB(79, 70, 229) or Color3.fromRGB(203, 213, 225), TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. dbName, TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(51, 65, 85), Font = Enum.Font.Code, TextSize = 11 }, sidebar)
				corner(b, 4)
				b.Activated:Connect(function() syncState("selectedDbName", dbName) renderBrowserPage() end)
			end
			local newDbBox = make("TextBox", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.Code, TextSize = 10, PlaceholderText = "nowa_baza", ClearTextOnFocus = false }, sidebar)
			corner(newDbBox, 4)
			local newDbBtn = make("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.fromRGB(5, 150, 105), Text = "+ Utwórz bazę", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10 }, sidebar)
			corner(newDbBtn, 4)
			newDbBtn.Activated:Connect(function()
				local n = string.lower(string.gsub(newDbBox.Text, "[^%w_]", "_"))
				if n == "" then showToast("Podaj nazwę nowej bazy danych.") return end
				if state.databases[n] then showToast("Taka baza już istnieje.") return end
				state.databases[n] = { tableName = "dane", columns = { "id", "nazwa", "wartosc" }, rows = { { id = 1, nazwa = "rekord_1", wartosc = "100" } } }
				syncState("databases", state.databases)
				syncState("selectedDbName", n)
				showToast("Utworzono bazę: " .. n)
				renderBrowserPage()
			end)
			local curDb = state.databases[state.selectedDbName] or state.databases[dbNames[1]]
			local main = make("Frame", { Position = UDim2.fromOffset(170, 12), Size = UDim2.new(1, -182, 1, -24), BackgroundTransparency = 1 }, wrapper)
			make("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("Baza: %s / tabela: %s", state.selectedDbName, curDb.tableName), TextColor3 = Color3.fromRGB(49, 46, 129), Font = Enum.Font.GothamBold, TextSize = 12 }, main)
			local sqlBox = make("TextBox", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.Code, TextSize = 12, MultiLine = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "SELECT * FROM " .. curDb.tableName .. ";" }, main)
			corner(sqlBox, 6)
			stroke(sqlBox, Color3.fromRGB(203, 213, 225), 1)
			make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8) }, sqlBox)
			local execBtn = make("TextButton", { Position = UDim2.fromOffset(0, 102), Size = UDim2.fromOffset(92, 28), BackgroundColor3 = Color3.fromRGB(79, 70, 229), Text = "Wykonaj", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, main)
			corner(execBtn, 6)
			local sqlOut = make("Frame", { Position = UDim2.fromOffset(0, 138), Size = UDim2.new(1, 0, 0, 210), BackgroundTransparency = 1 }, main)
			make("UIListLayout", { Padding = UDim.new(0, 2) }, sqlOut)
			execBtn.Activated:Connect(function()
				clearChildren(sqlOut, true)
				local q = string.gsub(sqlBox.Text, "^%s*(.-)%s*$", "%1")
				local upper = string.upper(q)
				if string.sub(upper, 1, 15) == "CREATE DATABASE" then
					local name = string.match(q, "[Cc][Rr][Ee][Aa][Tt][Ee]%s+[Dd][Aa][Tt][Aa][Bb][Aa][Ss][Ee]%s+([%w_]+)")
					if name then
						name = string.lower(name)
						if not state.databases[name] then
							state.databases[name] = { tableName = "dane", columns = { "id", "nazwa" }, rows = { { id = 1, nazwa = "test" } } }
						end
						syncState("databases", state.databases)
						syncState("selectedDbName", name)
						renderBrowserPage()
						return
					end
				elseif string.sub(upper, 1, 6) == "SELECT" then
					make("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(226, 232, 240), TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. table.concat(curDb.columns, "  |  "), TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.Code, TextSize = 11 }, sqlOut)
					for _, r in ipairs(curDb.rows) do
						local vals = {}
						for _, c in ipairs(curDb.columns) do table.insert(vals, tostring(r[c])) end
						make("TextLabel", { Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, Text = "  " .. table.concat(vals, "  |  "), TextColor3 = Color3.fromRGB(51, 65, 85), Font = Enum.Font.Code, TextSize = 10 }, sqlOut)
					end
					return
				elseif string.sub(upper, 1, 6) == "UPDATE" then
					local ocena = tonumber(string.match(upper, "OCENA%s*=%s*(%d+)"))
					local id = tonumber(string.match(upper, "ID%s*=%s*(%d+)"))
					if ocena and id and state.selectedDbName == "klasa_t4cwl" then
						for _, r in ipairs(curDb.rows) do if r.id == id then r.ocena = ocena end end
						syncState("databases", state.databases)
					end
					local okLbl = make("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(209, 250, 229), Text = "  ✓ Wykonano UPDATE w " .. state.selectedDbName, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(6, 95, 70), Font = Enum.Font.GothamSemibold, TextSize = 11 }, sqlOut)
					corner(okLbl, 5)
					return
				end
				local errLbl = make("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.fromRGB(255, 228, 230), Text = "  ✗ Błąd składni SQL.", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(159, 18, 57), Font = Enum.Font.GothamSemibold, TextSize = 11 }, sqlOut)
				corner(errLbl, 5)
			end)
			return
		end

		if string.sub(tab.url, 1, 7) == "google." then
			browserContent.BackgroundColor3 = Color3.new(1, 1, 1)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 80), Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, RichText = true, Text = '<font color="#3b82f6">G</font><font color="#ef4444">o</font><font color="#eab308">o</font><font color="#3b82f6">g</font><font color="#22c55e">l</font><font color="#ef4444">e</font>', Font = Enum.Font.GothamBlack, TextSize = 46 }, browserContent)
			local s = make("TextBox", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 152), Size = UDim2.fromOffset(360, 36), BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.Gotham, TextSize = 13, PlaceholderText = "Szukaj w Google", ClearTextOnFocus = false }, browserContent)
			corner(s, 18)
			stroke(s, Color3.fromRGB(203, 213, 225), 1)
			s.FocusLost:Connect(function(enter) if enter and s.Text ~= "" and rickrollScreen then rickrollScreen.Visible = true end end)
			return
		end
		if isShadyUrl(tab.url) then
			browserContent.BackgroundColor3 = Color3.fromRGB(253, 224, 71)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 100), Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = "DARMOWE GRY!!!", TextColor3 = Color3.fromRGB(185, 28, 28), Font = Enum.Font.GothamBlack, TextSize = 32 }, browserContent)
			make("TextLabel", { Position = UDim2.new(0, 0, 0, 146), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "100% za darmo, bez wirusów (naprawdę)", TextColor3 = Color3.fromRGB(15, 23, 42), Font = Enum.Font.GothamBold, TextSize = 14 }, browserContent)
			return
		end
		browserContent.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
		make("TextLabel", { Position = UDim2.new(0, 0, 0, 100), Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Nie znaleziono witryny", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 18 }, browserContent)
		make("TextLabel", { Position = UDim2.new(0, 0, 0, 132), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "Nie można odnaleźć " .. tab.url .. ".", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 12 }, browserContent)
	end

	-- 4. SNAKE
	local snakeBody = createWindow("snake", UDim2.fromOffset(340, 410), UDim2.fromOffset(260, 100), "Snake")
	local snakeScoreLbl = make("TextLabel", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(180, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Wynik: 0", TextColor3 = Color3.fromRGB(52, 211, 153), Font = Enum.Font.GothamBold, TextSize = 12 }, snakeBody)
	local snakeResetBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(72, 24), BackgroundColor3 = Color3.fromRGB(5, 150, 105), Text = "Restart", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, snakeBody)
	corner(snakeResetBtn, 5)
	local snakeGridFrame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(280, 280), BackgroundColor3 = Color3.fromRGB(2, 6, 23) }, snakeBody)
	corner(snakeGridFrame, 6)
	stroke(snakeGridFrame, Color3.fromRGB(51, 65, 85), 1)
	local snakeCells = {}
	for y = 1, 14 do
		snakeCells[y] = {}
		for x = 1, 14 do
			snakeCells[y][x] = make("Frame", { Position = UDim2.fromOffset((x - 1) * 20 + 1, (y - 1) * 20 + 1), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.fromRGB(2, 6, 23), BorderSizePixel = 0 }, snakeGridFrame)
		end
	end
	local snake, snakeDir, snakeFood, snakeScore = {}, { x = 1, y = 0 }, { x = 10, y = 10 }, 0
	local function drawSnake()
		for y = 1, 14 do for x = 1, 14 do snakeCells[y][x].BackgroundColor3 = Color3.fromRGB(2, 6, 23) end end
		snakeCells[snakeFood.y][snakeFood.x].BackgroundColor3 = Color3.fromRGB(244, 63, 94)
		for _, s in ipairs(snake) do
			if s.y >= 1 and s.y <= 14 and s.x >= 1 and s.x <= 14 then snakeCells[s.y][s.x].BackgroundColor3 = Color3.fromRGB(16, 185, 129) end
		end
	end
	resetSnake = function()
		snake = { { x = 6, y = 6 }, { x = 5, y = 6 } }
		snakeDir = { x = 1, y = 0 }
		snakeScore = 0
		snakeScoreLbl.Text = "Wynik: 0"
		snakeFood = { x = math.random(1, 14), y = math.random(1, 14) }
		drawSnake()
	end
	snakeResetBtn.Activated:Connect(resetSnake)
	local sCtrls = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(220, 30), BackgroundTransparency = 1 }, snakeBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, sCtrls)
	for _, d in ipairs({ { "←", -1, 0 }, { "↑", 0, -1 }, { "↓", 0, 1 }, { "→", 1, 0 } }) do
		local b = make("TextButton", { Size = UDim2.fromOffset(44, 28), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = d[1], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13 }, sCtrls)
		corner(b, 5)
		b.Activated:Connect(function() if (d[2] ~= 0 and snakeDir.x ~= -d[2]) or (d[3] ~= 0 and snakeDir.y ~= -d[3]) then snakeDir = { x = d[2], y = d[3] } end end)
	end
	resetSnake()

	-- 5. TETRIS
	local tetrisBody = createWindow("tetris", UDim2.fromOffset(310, 460), UDim2.fromOffset(340, 60), "Tetris")
	local tetrisScoreLbl = make("TextLabel", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(150, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Punkty: 0", TextColor3 = Color3.fromRGB(216, 180, 254), Font = Enum.Font.GothamBold, TextSize = 12 }, tetrisBody)
	local tetrisResetBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(72, 24), BackgroundColor3 = Color3.fromRGB(147, 51, 234), Text = "Restart", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, tetrisBody)
	corner(tetrisResetBtn, 5)
	local tetrisFrame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(220, 352), BackgroundColor3 = Color3.fromRGB(2, 6, 23) }, tetrisBody)
	corner(tetrisFrame, 6)
	stroke(tetrisFrame, Color3.fromRGB(51, 65, 85), 1)
	local tetrisCells = {}
	for y = 1, 16 do
		tetrisCells[y] = {}
		for x = 1, 10 do
			tetrisCells[y][x] = make("Frame", { Position = UDim2.fromOffset((x - 1) * 22 + 1, (y - 1) * 22 + 1), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Color3.fromRGB(2, 6, 23), BorderSizePixel = 0 }, tetrisFrame)
		end
	end
	local tGrid, tScore, curPiece = {}, 0, nil
	local function collides(nx, ny, shape)
		for r = 1, #shape do for c = 1, #shape[r] do if shape[r][c] == 1 then
			local x, y = nx + c - 1, ny + r - 1
			if x < 1 or x > 10 or y > 16 then return true end
			if y >= 1 and tGrid[y][x] == 1 then return true end
		end end end
		return false
	end
	local function spawnPiece() curPiece = { x = 4, y = 1, shape = TETRIS_SHAPES[math.random(1, #TETRIS_SHAPES)] } end
	local function drawTetris()
		for y = 1, 16 do for x = 1, 10 do tetrisCells[y][x].BackgroundColor3 = tGrid[y][x] == 1 and Color3.fromRGB(168, 85, 247) or Color3.fromRGB(2, 6, 23) end end
		if curPiece then for r = 1, #curPiece.shape do for c = 1, #curPiece.shape[r] do if curPiece.shape[r][c] == 1 then
			local x, y = curPiece.x + c - 1, curPiece.y + r - 1
			if y >= 1 and y <= 16 and x >= 1 and x <= 10 then tetrisCells[y][x].BackgroundColor3 = Color3.fromRGB(232, 121, 249) end
		end end end end
	end
	resetTetris = function()
		tGrid = {}
		for y = 1, 16 do tGrid[y] = {} for x = 1, 10 do tGrid[y][x] = 0 end end
		tScore = 0
		tetrisScoreLbl.Text = "Punkty: 0"
		spawnPiece()
		drawTetris()
	end
	local function moveTetris(dx) if curPiece and not collides(curPiece.x + dx, curPiece.y, curPiece.shape) then curPiece.x += dx drawTetris() end end
	local function rotateTetris()
		if not curPiece then return end
		local s, rot = curPiece.shape, {}
		for c = 1, #s[1] do rot[c] = {} for r = #s, 1, -1 do table.insert(rot[c], s[r][c]) end end
		if not collides(curPiece.x, curPiece.y, rot) then curPiece.shape = rot drawTetris() end
	end
	local function dropTetris()
		if not curPiece then return end
		if not collides(curPiece.x, curPiece.y + 1, curPiece.shape) then curPiece.y += 1
		else
			for r = 1, #curPiece.shape do for c = 1, #curPiece.shape[r] do if curPiece.shape[r][c] == 1 then
				local y, x = curPiece.y + r - 1, curPiece.x + c - 1
				if y >= 1 and y <= 16 and x >= 1 and x <= 10 then tGrid[y][x] = 1 end
			end end end
			for y = 16, 1, -1 do
				local full = true
				for x = 1, 10 do if tGrid[y][x] == 0 then full = false break end end
				if full then table.remove(tGrid, y) table.insert(tGrid, 1, { 0,0,0,0,0,0,0,0,0,0 }) tScore += 100 tetrisScoreLbl.Text = "Punkty: " .. tScore end
			end
			spawnPiece()
			if collides(curPiece.x, curPiece.y, curPiece.shape) then resetTetris() end
		end
		drawTetris()
	end
	tetrisResetBtn.Activated:Connect(resetTetris)
	local tCtrls = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(230, 28), BackgroundTransparency = 1 }, tetrisBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, tCtrls)
	for _, binfo in ipairs({ { "←", function() moveTetris(-1) end }, { "Obrót", rotateTetris }, { "→", function() moveTetris(1) end }, { "↓", dropTetris } }) do
		local b = make("TextButton", { Size = UDim2.fromOffset(50, 26), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = binfo[1], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, tCtrls)
		corner(b, 5)
		b.Activated:Connect(binfo[2])
	end
	resetTetris()

	-- 6. PAINT (Pędzel, Gumka, Linia, Prostokąt, Elipsa, Wypełnij + Ustaw jako tapetę)
	local paintBody = createWindow("paint", UDim2.fromOffset(540, 390), UDim2.fromOffset(214, 24), "Paint")
	local paintTool, paintColor, paintDrawing = "pen", "#000000", false
	local paintStartIdx, paintBaseSnap = nil, nil
	local paintPixels, paintUndo, paintCellBtns = {}, {}, {}
	for i = 1, PAINT_COLS * PAINT_ROWS do paintPixels[i] = "#ffffff" end
	buildExtraActivity = function()
		local tab = getActiveTab()
		return {
			browserUrl = tab and tab.url or nil,
			paintPixels = copyPixels(paintPixels),
			paintTool = paintTool,
			paintColor = paintColor,
		}
	end

	local pTools = make("Frame", { Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1 }, paintBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) }, pTools)
	local pTools2 = make("Frame", { Position = UDim2.fromOffset(8, 36), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1 }, paintBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, pTools2)

	local function copyPixels(src)
		local dst = {}
		for i = 1, #src do dst[i] = src[i] end
		return dst
	end
	local function pushPaintUndo()
		table.insert(paintUndo, copyPixels(paintPixels))
		if #paintUndo > 15 then table.remove(paintUndo, 1) end
	end
	renderPaintGrid = function()
		for i = 1, PAINT_COLS * PAINT_ROWS do
			if paintCellBtns[i] then paintCellBtns[i].BackgroundColor3 = hexToColor3(paintPixels[i]) end
		end
	end
	local function savePaint()
		local idx = #state.savedDrawings + 1
		local name = string.format("Rysunek %d.png", idx)
		table.insert(state.savedDrawings, { name = name, pixels = copyPixels(paintPixels) })
		syncState("savedDrawings", state.savedDrawings)
		showToast("Zapisano w Eksploratorze: " .. name)
		if isVisibleApp("explorer") and renderExplorer then renderExplorer() end
	end

	for _, tinfo in ipairs({
		{ "Pędzel", "pen" }, { "Gumka", "eraser" }, { "Linia", "line" }, { "Prostokąt", "rect" }, { "Elipsa", "ellipse" }, { "Wypełnij", "fill" },
	}) do
		local b = make("TextButton", { Size = UDim2.fromOffset(66, 24), BackgroundColor3 = (paintTool == tinfo[2]) and Color3.fromRGB(219, 39, 119) or Color3.fromRGB(30, 41, 59), Text = tinfo[1], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10 }, pTools)
		corner(b, 5)
		b.Activated:Connect(function() paintTool = tinfo[2] end)
	end
	for _, ainfo in ipairs({
		{ "Cofnij", 54, Color3.fromRGB(51, 65, 85), function() local s = table.remove(paintUndo) if s then paintPixels = s renderPaintGrid() end end },
		{ "Wyczyść", 58, Color3.fromRGB(51, 65, 85), function() pushPaintUndo() for i = 1, #paintPixels do paintPixels[i] = "#ffffff" end renderPaintGrid() end },
		{ "Zapisz", 54, Color3.fromRGB(5, 150, 105), savePaint },
		{ "Tapeta", 56, Color3.fromRGB(79, 70, 229), function() buildWallpaperLayer(wallpaperLayer, nil, copyPixels(paintPixels)) showToast("Ustawiono rysunek jako tapetę.") end },
	}) do
		local b = make("TextButton", { Size = UDim2.fromOffset(ainfo[2], 22), BackgroundColor3 = ainfo[3], Text = ainfo[1], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10 }, pTools2)
		corner(b, 5)
		b.Activated:Connect(ainfo[4])
	end
	for _, hex in ipairs(PAINT_PALETTE) do
		local cb = make("TextButton", { Size = UDim2.fromOffset(20, 20), BackgroundColor3 = hexToColor3(hex), Text = "" }, pTools2)
		corner(cb, 4)
		stroke(cb, Color3.fromRGB(100, 116, 139), 1)
		cb.Activated:Connect(function() paintColor = hex if paintTool == "eraser" then paintTool = "pen" end end)
	end

	local pCanvas = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.fromOffset(PAINT_COLS * 21, PAINT_ROWS * 20), BackgroundColor3 = Color3.new(1, 1, 1) }, paintBody)
	stroke(pCanvas, Color3.fromRGB(71, 85, 105), 1)

	local function idxToXY(i) return (i - 1) % PAINT_COLS + 1, math.floor((i - 1) / PAINT_COLS) + 1 end
	local function setPX(x, y, col)
		if x >= 1 and x <= PAINT_COLS and y >= 1 and y <= PAINT_ROWS then
			paintPixels[(y - 1) * PAINT_COLS + x] = col
		end
	end
	local function drawShapePreview(aIdx, bIdx)
		paintPixels = copyPixels(paintBaseSnap)
		local x1, y1 = idxToXY(aIdx)
		local x2, y2 = idxToXY(bIdx)
		if paintTool == "line" then
			local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
			for s = 0, steps do setPX(math.floor(x1 + (x2 - x1) * s / steps + 0.5), math.floor(y1 + (y2 - y1) * s / steps + 0.5), paintColor) end
		elseif paintTool == "rect" then
			local lx, rx = math.min(x1, x2), math.max(x1, x2)
			local ty, by = math.min(y1, y2), math.max(y1, y2)
			for x = lx, rx do setPX(x, ty, paintColor) setPX(x, by, paintColor) end
			for y = ty, by do setPX(lx, y, paintColor) setPX(rx, y, paintColor) end
		elseif paintTool == "ellipse" then
			local cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
			local rx, ry = math.max(0.5, math.abs(x2 - x1) / 2), math.max(0.5, math.abs(y2 - y1) / 2)
			for a = 0, 360, 8 do
				local rad = math.rad(a)
				setPX(math.floor(cx + math.cos(rad) * rx + 0.5), math.floor(cy + math.sin(rad) * ry + 0.5), paintColor)
			end
		end
		renderPaintGrid()
	end
	local function paintAt(i)
		if paintTool == "fill" then
			local target = paintPixels[i]
			if target == paintColor then return end
			pushPaintUndo()
			local q, seen = { i }, {}
			while #q > 0 do
				local cur = table.remove(q)
				if not seen[cur] and cur >= 1 and cur <= PAINT_COLS * PAINT_ROWS and paintPixels[cur] == target then
					seen[cur] = true
					paintPixels[cur] = paintColor
					local x = (cur - 1) % PAINT_COLS
					if x > 0 then table.insert(q, cur - 1) end
					if x < PAINT_COLS - 1 then table.insert(q, cur + 1) end
					table.insert(q, cur - PAINT_COLS)
					table.insert(q, cur + PAINT_COLS)
				end
			end
			renderPaintGrid()
		elseif paintTool == "line" or paintTool == "rect" or paintTool == "ellipse" then
			if paintStartIdx and paintBaseSnap then drawShapePreview(paintStartIdx, i) end
		else
			paintPixels[i] = (paintTool == "eraser") and "#ffffff" or paintColor
			paintCellBtns[i].BackgroundColor3 = hexToColor3(paintPixels[i])
		end
		syncScreenActivity()
	end
	for y = 1, PAINT_ROWS do for x = 1, PAINT_COLS do
		local i = (y - 1) * PAINT_COLS + x
		local cell = make("TextButton", { Position = UDim2.fromOffset((x - 1) * 21, (y - 1) * 20), Size = UDim2.fromOffset(21, 20), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Text = "", AutoButtonColor = false }, pCanvas)
		cell.MouseButton1Down:Connect(function()
			if paintTool ~= "fill" then pushPaintUndo() end
			paintDrawing = true
			paintStartIdx = i
			paintBaseSnap = copyPixels(paintPixels)
			paintAt(i)
		end)
		cell.MouseEnter:Connect(function() if paintDrawing and paintTool ~= "fill" then paintAt(i) end end)
		paintCellBtns[i] = cell
	end end
	UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then paintDrawing = false end end)

	-- 7. EKSPLORATOR
	local explorerBody = createWindow("explorer", UDim2.fromOffset(480, 380), UDim2.fromOffset(170, 80), "Eksplorator – Obrazy")
	local expScroll = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5 }, explorerBody)
	make("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, expScroll)
	renderExplorer = function()
		clearChildren(expScroll, false)
		if #state.savedDrawings == 0 then
			make("TextLabel", { Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1, Text = "Brak zapisanych rysunków.\nNarysuj coś w Paincie i kliknij „Zapisz”.", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true }, expScroll)
			return
		end
		make("UIGridLayout", { CellSize = UDim2.fromOffset(142, 126), CellPadding = UDim2.fromOffset(10, 10) }, expScroll)
		for i, drw in ipairs(state.savedDrawings) do
			local card = make("Frame", { BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, expScroll)
			corner(card, 8)
			local preview = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(126, 62), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, card)
			if drw.pixels then
				for py = 1, PAINT_ROWS do for px = 1, PAINT_COLS do
					local col = drw.pixels[(py - 1) * PAINT_COLS + px]
					if col and col ~= "#ffffff" then
						make("Frame", { Position = UDim2.fromOffset((px - 1) * 5.2, (py - 1) * 4.1), Size = UDim2.fromOffset(5.5, 4.3), BackgroundColor3 = hexToColor3(col), BorderSizePixel = 0 }, preview)
					end
				end end
			end
			make("TextLabel", { Position = UDim2.fromOffset(8, 74), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = drw.name, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd }, card)
			local bRow = make("Frame", { Position = UDim2.fromOffset(8, 96), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1 }, card)
			make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 3) }, bRow)
			local openB = make("TextButton", { Size = UDim2.fromOffset(42, 20), BackgroundColor3 = Color3.fromRGB(219, 39, 119), Text = "Otwórz", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 9 }, bRow)
			corner(openB, 4)
			openB.Activated:Connect(function() if drw.pixels then paintPixels = copyPixels(drw.pixels) openApp("paint") renderPaintGrid() end end)
			local wpB = make("TextButton", { Size = UDim2.fromOffset(42, 20), BackgroundColor3 = Color3.fromRGB(79, 70, 229), Text = "Tapeta", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 9 }, bRow)
			corner(wpB, 4)
			wpB.Activated:Connect(function() if drw.pixels then buildWallpaperLayer(wallpaperLayer, nil, copyPixels(drw.pixels)) end end)
			local delB = make("TextButton", { Size = UDim2.fromOffset(36, 20), BackgroundColor3 = Color3.fromRGB(71, 85, 105), Text = "Usuń", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 9 }, bRow)
			corner(delB, 4)
			delB.Activated:Connect(function() table.remove(state.savedDrawings, i) syncState("savedDrawings", state.savedDrawings) renderExplorer() end)
		end
	end

	-- 8. USTAWIENIA (1:1 z suwakami, motywem jasny/ciemny, Wi-Fi, tapetami)
	local settingsBody = createWindow("settings", UDim2.fromOffset(440, 390), UDim2.fromOffset(145, 24), "Ustawienia")
	local setScroll = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5 }, settingsBody)
	make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, setScroll)
	make("UIListLayout", { Padding = UDim.new(0, 10) }, setScroll)

	local wifiCard = make("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, setScroll)
	corner(wifiCard, 8)
	stroke(wifiCard, Color3.fromRGB(51, 65, 85), 1)
	make("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(120, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Wi-Fi", TextColor3 = Color3.fromRGB(203, 213, 225), Font = Enum.Font.GothamBold, TextSize = 11 }, wifiCard)
	local settingsWifiSub = make("TextLabel", { Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -120, 0, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 10 }, wifiCard)
	local settingsWifiBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(88, 28), BackgroundColor3 = Color3.fromRGB(79, 70, 229), Text = "Zmień sieć", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, wifiCard)
	corner(settingsWifiBtn, 6)

	local function settingsTitle(t)
		return make("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = t, TextColor3 = Color3.fromRGB(203, 213, 225), Font = Enum.Font.GothamBold, TextSize = 11 }, setScroll)
	end

	settingsTitle("Motyw")
	local thRow = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, setScroll)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, thRow)
	for _, th in ipairs({ { "Ciemny", "dark" }, { "Jasny", "light" } }) do
		local b = make("TextButton", { Size = UDim2.fromOffset(80, 28), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = th[1], TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamSemibold, TextSize = 11 }, thRow)
		corner(b, 6)
		b.Activated:Connect(function() syncState("theme", th[2]) applyTheme(th[2]) end)
	end

	settingsTitle("Obrót monitora")
	local rotRow = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, setScroll)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, rotRow)
	for _, deg in ipairs({ 0, 180 }) do
		local b = make("TextButton", { Size = UDim2.fromOffset(64, 28), BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = deg .. "°", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamSemibold, TextSize = 11 }, rotRow)
		corner(b, 6)
		b.Activated:Connect(function() syncState("rotation", deg) applyMonitorTransform() end)
	end

	createSlider(setScroll, "Jasność ekranu", (state.brightness or 100) .. "%", 10, 250, 5, state.brightness or 100, Color3.fromRGB(56, 189, 248), function(v, lbl)
		lbl.Text = v .. "%"
		syncState("brightness", v)
		applyMonitorTransform()
	end, inputToSurfaceCanvas)
	createSlider(setScroll, "Czułość myszki", string.format("%.1fx", state.sensitivity or 1.0), 0.1, 5.0, 0.1, state.sensitivity or 1.0, Color3.fromRGB(52, 211, 153), function(v, lbl)
		lbl.Text = string.format("%.1fx", v)
		syncState("sensitivity", v)
	end, inputToSurfaceCanvas)
	createSlider(setScroll, "Rozmiar tekstu i UI", (state.fontSize or 100) .. "%", 80, 110, 5, state.fontSize or 100, Color3.fromRGB(251, 191, 36), function(v, lbl)
		lbl.Text = v .. "%"
		syncState("fontSize", v)
		applyComputerFontScale(v)
	end, inputToSurfaceCanvas)

	settingsTitle("Tapeta")
	local wpGrid = make("Frame", { Size = UDim2.new(1, 0, 0, 114), BackgroundTransparency = 1 }, setScroll)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(142, 32), CellPadding = UDim2.fromOffset(6, 6) }, wpGrid)
	for _, wpId in ipairs(WALLPAPER_ORDER) do
		local wp = WALLPAPERS[wpId]
		local b = make("TextButton", { BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = wp.name, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamSemibold, TextSize = 11 }, wpGrid)
		corner(b, 6)
		b.Activated:Connect(function() syncState("wallpaper", wpId) buildWallpaperLayer(wallpaperLayer, wpId) showToast("Tapeta: " .. wp.name) end)
	end

	-- WINDOWS 11 TASKBAR (46px Mica/Acrylic dark bar, Windows logo, working Search, System Tray)
	taskbar = make("Frame", {
		Name = "Taskbar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Color3.fromRGB(36, 94, 219), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 80,
	}, desktop)
	make("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(84, 148, 250), BorderSizePixel = 0 }, taskbar)

	-- Klasyczny zielony przycisk Start Windows XP
	local startBtn = make("TextButton", {
		Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(78, 42),
		BackgroundColor3 = Color3.fromRGB(59, 148, 53), BackgroundTransparency = 0,
		AutoButtonColor = false, Text = "start", TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.SourceSansBold, TextSize = 18,
	}, taskbar)
	corner(startBtn, 6)
	make("UIStroke", { Color = Color3.fromRGB(34, 96, 28), Thickness = 1.5 }, startBtn)
	make("UIPadding", { PaddingRight = UDim.new(0, 12) }, startBtn)
	startBtn.MouseEnter:Connect(function() startBtn.BackgroundColor3 = Color3.fromRGB(72, 168, 64) end)
	startBtn.MouseLeave:Connect(function() startBtn.BackgroundColor3 = Color3.fromRGB(59, 148, 53) end)
	do
		local sg = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, startBtn)
		local paneCols = {
			{ Color3.fromRGB(242, 80, 34), Color3.fromRGB(127, 186, 0) },
			{ Color3.fromRGB(0, 164, 239), Color3.fromRGB(255, 185, 0) },
		}
		for ry = 0, 1 do
			for rx = 0, 1 do
				local sq = make("Frame", {
					Position = UDim2.fromOffset(rx * 10, ry * 10),
					Size = UDim2.fromOffset(8, 8),
					BackgroundColor3 = paneCols[ry + 1][rx + 1],
					BorderSizePixel = 0,
				}, sg)
				corner(sq, 1)
			end
		end
	end

	-- Working Windows Search box on Taskbar
	local tbSearchWrap = make("Frame", {
		Position = UDim2.fromOffset(88, 7), Size = UDim2.fromOffset(148, 30),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0,
	}, taskbar)
	corner(tbSearchWrap, 16)
	stroke(tbSearchWrap, Color3.fromRGB(22, 62, 138), 1)
	make("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(18, 32),
		BackgroundTransparency = 1, Text = "Q", TextColor3 = Color3.fromRGB(148, 163, 184),
		Font = Enum.Font.GothamBold, TextSize = 11,
	}, tbSearchWrap)
	local tbSearchBox = make("TextBox", {
		Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -36, 1, 0),
		BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(20, 24, 32),
		PlaceholderText = "Szukaj...", PlaceholderColor3 = Color3.fromRGB(108, 118, 134),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
	}, tbSearchWrap)

	local tbApps = make("Frame", { Position = UDim2.fromOffset(244, 5), Size = UDim2.new(1, -456, 0, 34), BackgroundTransparency = 1 }, taskbar)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center }, tbApps)

	-- Helper: Windows-style vector Speaker icon (ON = 3 arcs, MUTE = X)
	local function drawSpeakerIcon(btn, isOn, col)
		clearChildren(btn, false)
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 16), BackgroundTransparency = 1 }, btn)
		-- Speaker box (left)
		make("Frame", { Position = UDim2.fromOffset(1, 5), Size = UDim2.fromOffset(4, 6), BackgroundColor3 = col, BorderSizePixel = 0 }, g)
		-- Speaker cone (angled top/bottom + vertical front)
		local cone = make("Frame", { Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(5, 10), BackgroundColor3 = col, BorderSizePixel = 0 }, g)
		local cTop = make("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(6, 2), Rotation = -32, BackgroundColor3 = col, BorderSizePixel = 0 }, g)
		local cBot = make("Frame", { Position = UDim2.fromOffset(3, 11), Size = UDim2.fromOffset(6, 2), Rotation = 32, BackgroundColor3 = col, BorderSizePixel = 0 }, g)
		if isOn then
			-- 3 sound wave bars matching screenshot
			for i, h in ipairs({ 5, 9, 13 }) do
				local arc = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(10 + (i - 1) * 3, 8), Size = UDim2.fromOffset(2, h), BackgroundColor3 = col, BorderSizePixel = 0 }, g)
				corner(arc, 1)
			end
		else
			-- Crisp mute X matching screenshot
			local x1 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(8, 2), Rotation = 45, BackgroundColor3 = col, BorderSizePixel = 0 }, g)
			corner(x1, 1)
			local x2 = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(8, 2), Rotation = -45, BackgroundColor3 = col, BorderSizePixel = 0 }, g)
			corner(x2, 1)
		end
	end

	-- Helper: Real PC Windows-style Wi-Fi signal icon (bars + dot, red slash when offline)
	local function drawWifiIcon(btn, online, col)
		clearChildren(btn, false)
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 16), BackgroundTransparency = 1 }, btn)
		local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(9, 14), Size = UDim2.fromOffset(3, 3), BackgroundColor3 = col, BorderSizePixel = 0 }, g)
		corner(dot, 2)
		for i, info in ipairs({ { w = 8, y = 10 }, { w = 12, y = 7 }, { w = 16, y = 4 } }) do
			local arc = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9, info.y), Size = UDim2.fromOffset(info.w, 2), BackgroundColor3 = col, BorderSizePixel = 0 }, g)
			corner(arc, 1)
		end
		if not online then
			local sl = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(18, 2), Rotation = -40, BackgroundColor3 = Color3.fromRGB(244, 63, 94), BorderSizePixel = 0 }, g)
			corner(sl, 1)
		end
	end

	-- System Tray: POL language badge + Wi-Fi + Speaker + Clock/Date + Show Desktop
	make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -172, 0.5, 0), Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1, Text = "POL", TextColor3 = Color3.fromRGB(212, 212, 216),
		Font = Enum.Font.GothamSemibold, TextSize = 10,
	}, taskbar)

	local wifiBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -134, 0.5, 0), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "" }, taskbar)
	corner(wifiBtn, 6)
	wifiBtn.MouseEnter:Connect(function() wifiBtn.BackgroundTransparency = 0.88 end)
	wifiBtn.MouseLeave:Connect(function() wifiBtn.BackgroundTransparency = 1 end)
	drawWifiIcon(wifiBtn, isOnline(), Color3.fromRGB(228, 228, 231))

	local volBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -98, 0.5, 0), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "" }, taskbar)
	corner(volBtn, 6)
	volBtn.MouseEnter:Connect(function() volBtn.BackgroundTransparency = 0.88 end)
	volBtn.MouseLeave:Connect(function() volBtn.BackgroundTransparency = 1 end)
	drawSpeakerIcon(volBtn, state.soundOn, Color3.fromRGB(228, 228, 231))
	volBtn.Activated:Connect(function()
		syncState("soundOn", not state.soundOn)
		drawSpeakerIcon(volBtn, state.soundOn, Color3.fromRGB(228, 228, 231))
		if state.soundOn then playWinSound("click") end
		showToast(state.soundOn and "Dźwięk włączony" or "Dźwięk wyciszony")
	end)

	local clockLbl = make("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(76, 34), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right, Text = "12:00\nPC " .. padded, TextColor3 = Color3.fromRGB(228, 228, 231), Font = Enum.Font.GothamMedium, TextSize = 10 }, taskbar)
	local showDeskBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(8, 34), BackgroundColor3 = Color3.fromRGB(72, 72, 80), BackgroundTransparency = 0.4, Text = "" }, taskbar)
	showDeskBtn.Activated:Connect(function() playWinSound("click") showDesktop() end)

	local function updateWifiStatusUI()
		local on = isOnline()
		drawWifiIcon(wifiBtn, on, on and Color3.fromRGB(228, 228, 231) or Color3.fromRGB(251, 113, 133))
		settingsWifiSub.Text = state.currentNet .. " • " .. (on and "internet dostępny" or "brak internetu")
	end

	renderTaskbar = function()
		clearChildren(tbApps, true)
		for _, a in ipairs(APPS_META) do
			if openApps[a.id] then
				local act = (activeApp == a.id and not minimizedApps[a.id])
				local b = make("TextButton", {
					Size = UDim2.fromOffset(116, 34),
					BackgroundColor3 = act and Color3.fromRGB(54, 54, 62) or Color3.fromRGB(36, 36, 42),
					BackgroundTransparency = act and 0.1 or 0.45,
					AutoButtonColor = false,
					Text = "",
				}, tbApps)
				corner(b, 6)
				local tgCol = (a.id == "settings") and Color3.fromRGB(212, 212, 216) or a.color
				local tg = drawAppIcon(b, a.id, 15, tgCol)
				tg.AnchorPoint = Vector2.new(0, 0.5)
				tg.Position = UDim2.new(0, 9, 0.5, -1)
				make("TextLabel", {
					Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -34, 1, -3), BackgroundTransparency = 1,
					TextXAlignment = Enum.TextXAlignment.Left, Text = a.name,
					TextColor3 = minimizedApps[a.id] and Color3.fromRGB(161, 161, 170) or Color3.fromRGB(244, 244, 245),
					Font = act and Enum.Font.GothamBold or Enum.Font.Gotham, TextSize = 11,
					TextTruncate = Enum.TextTruncate.AtEnd,
				}, b)
				-- Windows 11 bottom indicator pill (wide blue = active, short gray = open)
				local pill = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -2),
					Size = act and UDim2.fromOffset(20, 3) or UDim2.fromOffset(8, 3),
					BackgroundColor3 = act and Color3.fromRGB(76, 194, 255) or Color3.fromRGB(161, 161, 170),
					BorderSizePixel = 0,
				}, b)
				corner(pill, 2)
				b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.05 end)
				b.MouseLeave:Connect(function() b.BackgroundTransparency = act and 0.1 or 0.45 end)
				b.Activated:Connect(function() playWinSound("click") toggleApp(a.id) end)
			end
		end
	end

	-- WINDOWS 11 START MENU (Pinned 4x2 Grid + Search filter + User/Power footer)
	startMenu = make("Frame", {
		Name = "StartMenu", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -54), Size = UDim2.fromOffset(396, 332),
		BackgroundColor3 = Color3.fromRGB(236, 233, 216), BackgroundTransparency = 0, Visible = false, ZIndex = 90,
	}, desktop)
	corner(startMenu, 6)
	stroke(startMenu, Color3.fromRGB(0, 85, 234), 2)

	-- Search inside Start Menu
	local smSearch = make("TextBox", {
		Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 32),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), TextColor3 = Color3.fromRGB(24, 28, 36),
		PlaceholderText = "Wpisz nazwę aplikacji (np. Paint, kszamp)...", PlaceholderColor3 = Color3.fromRGB(116, 124, 138),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	}, startMenu)
	corner(smSearch, 16)
	stroke(smSearch, Color3.fromRGB(0, 120, 212), 1, 0.35)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, smSearch)

	make("TextLabel", {
		Position = UDim2.fromOffset(18, 54), Size = UDim2.new(1, -36, 0, 18), BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "Programy (Sala 29)", TextColor3 = Color3.fromRGB(0, 60, 168),
		Font = Enum.Font.GothamBold, TextSize = 11,
	}, startMenu)

	local smGrid = make("Frame", {
		Position = UDim2.fromOffset(16, 76), Size = UDim2.new(1, -32, 0, 188), BackgroundTransparency = 1,
	}, startMenu)
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(86, 86),
		CellPadding = UDim2.fromOffset(6, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, smGrid)

	local smAppButtons = {}
	for i, a in ipairs(APPS_META) do
		local b = make("TextButton", {
			LayoutOrder = i, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
		}, smGrid)
		corner(b, 8)
		local bgTile = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = a.color, BorderSizePixel = 0,
		}, b)
		corner(bgTile, 9)
		local gCol = a.textDark and Color3.fromRGB(15, 23, 42) or Color3.new(1, 1, 1)
		local g = drawAppIcon(bgTile, a.id, 22, gCol)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(0.5, 0.5)
		make("TextLabel", {
			Position = UDim2.fromOffset(2, 56), Size = UDim2.new(1, -4, 0, 22), BackgroundTransparency = 1,
			Text = a.name, TextColor3 = Color3.fromRGB(244, 244, 245), Font = Enum.Font.GothamMedium, TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, b)
		b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.88 end)
		b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
		b.Activated:Connect(function() startMenu.Visible = false openApp(a.id) end)
		table.insert(smAppButtons, { btn = b, meta = a })
	end

	local function filterStartApps(query)
		local q = string.lower(tostring(query or ""))
		for _, item in ipairs(smAppButtons) do
			local hay = string.lower(item.meta.name .. " " .. item.meta.id)
			item.btn.Visible = (q == "") or (string.find(hay, q, 1, true) ~= nil)
		end
	end
	smSearch:GetPropertyChangedSignal("Text"):Connect(function() filterStartApps(smSearch.Text) end)
	smSearch.FocusLost:Connect(function(enter)
		if not enter then return end
		local q = string.lower(smSearch.Text)
		if q == "" then return end
		for _, item in ipairs(smAppButtons) do
			if item.btn.Visible then
				smSearch.Text = ""
				filterStartApps("")
				startMenu.Visible = false
				openApp(item.meta.id)
				return
			end
		end
	end)

	-- Sync taskbar search bar with Start Menu search
	tbSearchBox.Focused:Connect(function()
		wifiPanel.Visible = false
		startMenu.Visible = true
	end)
	tbSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		smSearch.Text = tbSearchBox.Text
		filterStartApps(tbSearchBox.Text)
		if tbSearchBox.Text ~= "" then startMenu.Visible = true end
	end)
	tbSearchBox.FocusLost:Connect(function(enter)
		if not enter then return end
		local q = string.lower(tbSearchBox.Text)
		if q == "" then return end
		for _, item in ipairs(smAppButtons) do
			if item.btn.Visible then
				tbSearchBox.Text = ""
				smSearch.Text = ""
				filterStartApps("")
				startMenu.Visible = false
				openApp(item.meta.id)
				return
			end
		end
	end)

	-- Start Menu Bottom User & Power Bar (Windows 11 footer)
	local smFooter = make("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = Color3.fromRGB(24, 24, 28), BorderSizePixel = 0,
	}, startMenu)
	corner(smFooter, 10)
	make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(54, 54, 62), BorderSizePixel = 0 }, smFooter)

	local smAv = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Color3.fromRGB(0, 120, 212), BorderSizePixel = 0,
	}, smFooter)
	corner(smAv, 15)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "U", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13 }, smAv)

	local startUserLbl = make("TextLabel", { Position = UDim2.fromOffset(54, 10), Size = UDim2.fromOffset(170, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Uczeń_" .. padded .. "_Sala_29", TextColor3 = Color3.fromRGB(244, 244, 245), Font = Enum.Font.GothamBold, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd }, smFooter)
	make("TextLabel", { Position = UDim2.fromOffset(54, 27), Size = UDim2.fromOffset(170, 14), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "PC-" .. padded .. " • Sala 29", TextColor3 = Color3.fromRGB(161, 161, 170), Font = Enum.Font.Gotham, TextSize = 10 }, smFooter)

	local logoutBtn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -102, 0.5, 0), Size = UDim2.fromOffset(82, 32),
		BackgroundColor3 = Color3.fromRGB(44, 44, 50), AutoButtonColor = false, Text = "",
	}, smFooter)
	corner(logoutBtn, 6)
	local lg = drawAppIcon(logoutBtn, "logout", 14, Color3.fromRGB(228, 228, 231))
	lg.AnchorPoint = Vector2.new(0, 0.5)
	lg.Position = UDim2.new(0, 8, 0.5, 0)
	make("TextLabel", { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Wyloguj", TextColor3 = Color3.fromRGB(228, 228, 231), Font = Enum.Font.GothamMedium, TextSize = 11 }, logoutBtn)
	logoutBtn.MouseEnter:Connect(function() logoutBtn.BackgroundColor3 = Color3.fromRGB(58, 58, 66) end)
	logoutBtn.MouseLeave:Connect(function() logoutBtn.BackgroundColor3 = Color3.fromRGB(44, 44, 50) end)
	logoutBtn.Activated:Connect(function() playWinSound("click") startMenu.Visible = false for id in pairs(openApps) do closeApp(id) end syncState("user", nil) showLogin() end)

	local pwrBtn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(82, 32),
		BackgroundColor3 = Color3.fromRGB(153, 27, 27), AutoButtonColor = false, Text = "",
	}, smFooter)
	corner(pwrBtn, 6)
	local pg = drawAppIcon(pwrBtn, "power", 14, Color3.new(1, 1, 1))
	pg.AnchorPoint = Vector2.new(0, 0.5)
	pg.Position = UDim2.new(0, 8, 0.5, 0)
	make("TextLabel", { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Wyłącz", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, pwrBtn)
	pwrBtn.MouseEnter:Connect(function() pwrBtn.BackgroundColor3 = Color3.fromRGB(185, 28, 28) end)
	pwrBtn.MouseLeave:Connect(function() pwrBtn.BackgroundColor3 = Color3.fromRGB(153, 27, 27) end)
	pwrBtn.Activated:Connect(function() playWinSound("click") shutdownPC() end)

	startBtn.Activated:Connect(function()
		playWinSound("click")
		wifiPanel.Visible = false
		startMenu.Visible = not startMenu.Visible
		if startMenu.Visible then
			smSearch.Text = ""
			filterStartApps("")
		end
		syncScreenActivity()
	end)

	-- WIFI PANEL (with password input for olegej / oleg123)
	wifiPanel = make("Frame", {
		Name = "WifiPanel", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -50), Size = UDim2.fromOffset(288, 250),
		BackgroundColor3 = Color3.fromRGB(15, 23, 42), Visible = false, ZIndex = 90, AutomaticSize = Enum.AutomaticSize.Y,
	}, desktop)
	corner(wifiPanel, 12)
	stroke(wifiPanel, Color3.fromRGB(51, 65, 85), 1)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, wifiPanel)
	make("UIListLayout", { Padding = UDim.new(0, 4) }, wifiPanel)
	local pendingNet, connectingNet, wifiErr = nil, nil, nil
	local renderWifi
	local function connectTo(ssid)
		connectingNet = ssid
		pendingNet = nil
		wifiErr = nil
		renderWifi()
		task.delay(1.2, function()
			connectingNet = nil
			syncState("currentNet", ssid)
			showToast("Połączono z siecią " .. ssid)
			updateWifiStatusUI()
			if wifiPanel.Visible then renderWifi() end
			if openApps.browser and renderBrowserPage then renderBrowserPage() end
		end)
	end
	renderWifi = function()
		clearChildren(wifiPanel, true)
		make("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Wi-Fi", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, wifiPanel)
		for _, n in ipairs(NETWORKS) do
			local cur = (n.ssid == state.currentNet)
			local busy = (connectingNet == n.ssid)
			local stText = busy and "Łączenie..." or (cur and (isOnline() and "Połączono" or "Połączono, brak internetu") or (n.secured and "Zabezpieczona" or "Otwarta"))
			local b = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = cur and Color3.fromRGB(30, 58, 138) or Color3.fromRGB(30, 41, 59),
				TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("  %s%s\n  %s", n.ssid, n.secured and " [LOCK]" or "", stText),
				TextColor3 = cur and Color3.fromRGB(52, 211, 153) or Color3.new(1, 1, 1), Font = Enum.Font.GothamSemibold, TextSize = 11,
			}, wifiPanel)
			corner(b, 8)
			b.Activated:Connect(function()
				if cur or connectingNet then return end
				wifiErr = nil
				if n.secured then pendingNet = n.ssid renderWifi() else connectTo(n.ssid) end
			end)
			if pendingNet == n.ssid then
				local pRow = make("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 }, wifiPanel)
				local inp = make("TextBox", { Size = UDim2.new(1, -68, 1, 0), BackgroundColor3 = Color3.fromRGB(30, 41, 59), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 11, PlaceholderText = "Hasło", ClearTextOnFocus = false }, pRow)
				corner(inp, 5)
				stroke(inp, Color3.fromRGB(71, 85, 105), 1)
				local go = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(62, 28), BackgroundColor3 = Color3.fromRGB(2, 132, 199), Text = "Połącz", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, pRow)
				corner(go, 5)
				local function tryPass()
					if inp.Text == n.password then connectTo(n.ssid)
					else wifiErr = n.ssid renderWifi() end
				end
				go.Activated:Connect(tryPass)
				inp.FocusLost:Connect(function(enter) if enter then tryPass() end end)
				if wifiErr == n.ssid then
					make("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "  Nieprawidłowe hasło.", TextColor3 = Color3.fromRGB(251, 113, 133), Font = Enum.Font.Gotham, TextSize = 10 }, wifiPanel)
				end
			end
		end
	end
	local function toggleWifi()
		startMenu.Visible = false
		wifiPanel.Visible = not wifiPanel.Visible
		pendingNet = nil wifiErr = nil
		if wifiPanel.Visible then renderWifi() end
		syncScreenActivity()
	end
	wifiBtn.Activated:Connect(toggleWifi)
	settingsWifiBtn.Activated:Connect(toggleWifi)

	-- OVERLAYS: RICKROLL, POWER SCREEN, BSOD, LOGIN SCREEN
	rickrollScreen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false, ZIndex = 105 }, desktop)
	make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(0.8, 0, 0, 80), BackgroundTransparency = 1, Text = "NEVER GONNA GIVE YOU UP!\n(Rickroll • Stanowisko " .. padded .. ")", TextColor3 = Color3.fromRGB(253, 224, 71), Font = Enum.Font.GothamBlack, TextSize = 26, TextWrapped = true }, rickrollScreen)
	local rrClose = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.3, Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14 }, rickrollScreen)
	corner(rrClose, 16)
	rrClose.Activated:Connect(function() rickrollScreen.Visible = false end)

	powerScreen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false, ZIndex = 120 }, desktop)
	local globalPowerOverlay = make("Frame", { Name="GlobalPowerOutage", Size=UDim2.fromScale(1,1), BackgroundColor3=Color3.new(0,0,0), BorderSizePixel=0, Visible=globalPowerOff, ZIndex=130 }, desktop)
	bsodScreen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 120, 215), Visible = false, ZIndex = 115 }, desktop)

	-- WINDOWS 11 BOOT & LOGIN SCREEN
	bootPC = function()
		clearChildren(powerScreen, false)
		powerScreen.Visible = true
		-- 4-pane Windows logo on boot
		local logo = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.40, 0), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1 }, powerScreen)
		for ry = 0, 1 do
			for rx = 0, 1 do
				local sq = make("Frame", { Position = UDim2.fromOffset(rx * 34, ry * 34), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.fromRGB(0, 164, 239), BorderSizePixel = 0 }, logo)
				corner(sq, 2)
			end
		end
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.fromOffset(300, 20), BackgroundTransparency = 1, Text = "Microsoft Windows XP Edu  •  Sala 29  •  PC-" .. padded, TextColor3 = Color3.fromRGB(203, 213, 225), Font = Enum.Font.GothamMedium, TextSize = 13 }, powerScreen)
		local barBg = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.61, 0), Size = UDim2.fromOffset(210, 5), BackgroundColor3 = Color3.fromRGB(36, 36, 42), BorderSizePixel = 0 }, powerScreen)
		corner(barBg, 3)
		local barFill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(0, 164, 239), BorderSizePixel = 0 }, barBg)
		corner(barFill, 3)
		task.spawn(function()
			local t = 0
			while t < 1.8 do
				t += 0.05
				barFill.Size = UDim2.fromScale(math.clamp(t / 1.8, 0, 1), 1)
				task.wait(0.05)
			end
			powerScreen.Visible = false
			syncState("powerState", "on")
			showLogin()
		end)
	end

	local function showPowerOffButton()
		clearChildren(powerScreen, false)
		powerScreen.Visible = true
		local btn = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = Color3.new(0, 0, 0), Text = "ON", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.GothamBold, TextSize = 26 }, powerScreen)
		corner(btn, 32)
		stroke(btn, Color3.fromRGB(51, 65, 85), 2)
		btn.Activated:Connect(bootPC)
	end

	shutdownPC = function()
		startMenu.Visible = false
		wifiPanel.Visible = false
		rickrollScreen.Visible = false
		clearChildren(powerScreen, false)
		powerScreen.Visible = true
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(260, 28), BackgroundTransparency = 1, Text = "Zamykanie systemu...", TextColor3 = Color3.fromRGB(226, 232, 240), Font = Enum.Font.GothamSemibold, TextSize = 14 }, powerScreen)
		task.delay(1.8, function()
			for id in pairs(openApps) do closeApp(id) end
			state.services.apache = false state.services.mysql = false
			updateServiceRow("apache") updateServiceRow("mysql")
			syncState("services", state.services)
			syncState("powerState", "off")
			showPowerOffButton()
		end)
	end

	triggerBSOD = function()
		if bsodActive then return end
		bsodActive = true
		clearChildren(bsodScreen, false)
		bsodScreen.Visible = true
		make("TextLabel", { Position = UDim2.fromScale(0.1, 0.18), Size = UDim2.fromScale(0.8, 0.18), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = ":(", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 72 }, bsodScreen)
		make("TextLabel", { Position = UDim2.fromScale(0.1, 0.4), Size = UDim2.fromScale(0.75, 0.1), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Na Twoim komputerze wystąpił problem i trzeba go uruchomić ponownie.", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 18, TextWrapped = true }, bsodScreen)
		local pctLbl = make("TextLabel", { Position = UDim2.fromScale(0.1, 0.52), Size = UDim2.fromScale(0.5, 0.06), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "0% ukończono", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 14 }, bsodScreen)
		make("TextLabel", { Position = UDim2.fromScale(0.1, 0.6), Size = UDim2.fromScale(0.7, 0.05), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Kod zatrzymania: KRYTYCZNY_BLAD_SALI_29", TextColor3 = Color3.fromRGB(224, 242, 254), Font = Enum.Font.Code, TextSize = 12 }, bsodScreen)
		task.spawn(function()
			local pct = 0
			while pct < 100 do
				pct = math.min(100, pct + math.random(3, 8))
				pctLbl.Text = pct .. "% ukończono"
				task.wait(0.15)
			end
			local rb = make("TextButton", { Position = UDim2.fromScale(0.1, 0.69), Size = UDim2.fromOffset(170, 34), BackgroundColor3 = Color3.new(1, 1, 1), Text = "Uruchom ponownie", TextColor3 = Color3.fromRGB(29, 78, 216), Font = Enum.Font.GothamBold, TextSize = 13 }, bsodScreen)
			corner(rb, 6)
			rb.Activated:Connect(function()
				bsodScreen.Visible = false
				bsodActive = false
				for id in pairs(openApps) do closeApp(id) end
				bootPC()
			end)
		end)
	end

	triggerFreeze = function()
		if frozenApp then return end
		local vis = {}
		for id in pairs(openApps) do if isVisibleApp(id) and id ~= "settings" then table.insert(vis, id) end end
		if #vis == 0 then return end
		local id = vis[math.random(1, #vis)]
		local win = appWindows[id]
		frozenApp = id
		local ov = make("Frame", { Name = "FreezeOverlay", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundColor3 = Color3.fromRGB(2, 6, 23), BackgroundTransparency = 0.3, ZIndex = 50 }, win)
		local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(250, 120), BackgroundColor3 = Color3.fromRGB(30, 41, 59) }, ov)
		corner(card, 10)
		stroke(card, Color3.fromRGB(71, 85, 105), 1)
		make("TextLabel", { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Program nie odpowiada", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13 }, card)
		make("TextLabel", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = APP_MAP[id].name .. " przestał reagować.", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 11 }, card)
		local killB = make("TextButton", { Position = UDim2.fromOffset(18, 74), Size = UDim2.fromOffset(122, 28), BackgroundColor3 = Color3.fromRGB(225, 29, 72), Text = "Zamknij program", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11 }, card)
		corner(killB, 6)
		killB.Activated:Connect(function() closeApp(id) end)
		local waitB = make("TextButton", { Position = UDim2.fromOffset(148, 74), Size = UDim2.fromOffset(82, 28), BackgroundColor3 = Color3.fromRGB(51, 65, 85), Text = "Czekaj", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamSemibold, TextSize = 11 }, card)
		corner(waitB, 6)
		waitB.Activated:Connect(function() ov.Visible = false task.delay(4, function() if frozenApp == id then ov.Visible = true end end) end)
	end

	-- LOGIN SCREEN (Windows 11 Sign-in with white base so UIGradient renders vivid blue)
	loginScreen = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 118 }, desktop)
	make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(30, 58, 138), Color3.fromRGB(2, 6, 23)), Rotation = 45 }, loginScreen)

	local function loginAs(role)
		syncState("user", role)
		loginScreen.Visible = false
		startUserLbl.Text = (role == "admin") and "Administrator" or ("Uczeń_" .. padded .. "_Sala_29")
		openApp("notepad")
		openApp("kszamp")
	end

	showLogin = function()
		clearChildren(loginScreen, false)
		loginScreen.Visible = true
		make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 48, 156)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(90, 126, 220)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 48, 156)),
			}),
			Rotation = 135,
		}, loginScreen)

		local now = os.date("*t")
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.fromOffset(420, 56),
			BackgroundTransparency = 1, Text = string.format("%02d:%02d", now.hour, now.min),
			TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 52,
		}, loginScreen)
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.25, 0), Size = UDim2.fromOffset(420, 22),
			BackgroundTransparency = 1, Text = string.format("Windows XP Edu (Sala 29)  •  Stanowisko %s", padded),
			TextColor3 = Color3.fromRGB(191, 219, 254), Font = Enum.Font.GothamMedium, TextSize = 13,
		}, loginScreen)

		local stBtn = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -92, 0.52, 0), Size = UDim2.fromOffset(156, 140), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.9, AutoButtonColor = false, Text = "" }, loginScreen)
		corner(stBtn, 12)
		stroke(stBtn, Color3.fromRGB(147, 197, 253), 1, 0.5)
		stBtn.MouseEnter:Connect(function() stBtn.BackgroundTransparency = 0.8 end)
		stBtn.MouseLeave:Connect(function() stBtn.BackgroundTransparency = 0.9 end)
		local stCircle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(66, 66), BackgroundColor3 = Color3.fromRGB(0, 120, 212) }, stBtn)
		corner(stCircle, 33)
		make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "U", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 28 }, stCircle)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Uczeń", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14 }, stBtn)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "Kliknij, aby wejść", TextColor3 = Color3.fromRGB(191, 219, 254), Font = Enum.Font.Gotham, TextSize = 10 }, stBtn)
		stBtn.Activated:Connect(function() playWinSound("click") loginAs("student") end)

		local adBtn = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 92, 0.52, 0), Size = UDim2.fromOffset(156, 140), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.9, AutoButtonColor = false, Text = "" }, loginScreen)
		corner(adBtn, 12)
		stroke(adBtn, Color3.fromRGB(147, 197, 253), 1, 0.5)
		adBtn.MouseEnter:Connect(function() adBtn.BackgroundTransparency = 0.8 end)
		adBtn.MouseLeave:Connect(function() adBtn.BackgroundTransparency = 0.9 end)
		local adCircle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(66, 66), BackgroundColor3 = Color3.fromRGB(220, 38, 38) }, adBtn)
		corner(adCircle, 33)
		make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "A", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 28 }, adCircle)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "Administrator", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14 }, adBtn)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "Wymaga hasła", TextColor3 = Color3.fromRGB(254, 202, 202), Font = Enum.Font.Gotham, TextSize = 10 }, adBtn)

		local passRow = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.72, 0), Size = UDim2.fromOffset(312, 36), BackgroundTransparency = 1, Visible = false }, loginScreen)
		local passBox = make("TextBox", { Size = UDim2.fromOffset(252, 34), BackgroundColor3 = Color3.fromRGB(22, 26, 36), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 13, PlaceholderText = "Hasło administratora", PlaceholderColor3 = Color3.fromRGB(148, 163, 184), ClearTextOnFocus = false }, passRow)
		corner(passBox, 6)
		stroke(passBox, Color3.fromRGB(0, 120, 212), 1.4)
		make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, passBox)
		local passGo = make("TextButton", { Position = UDim2.fromOffset(260, 0), Size = UDim2.fromOffset(52, 34), BackgroundColor3 = Color3.fromRGB(0, 120, 212), Text = "→", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 18 }, passRow)
		corner(passGo, 6)
		local passErr = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.80, 0), Size = UDim2.fromOffset(280, 18), BackgroundTransparency = 1, Text = "Nieprawidłowe hasło. Spróbuj ponownie.", TextColor3 = Color3.fromRGB(252, 165, 165), Font = Enum.Font.GothamSemibold, TextSize = 12, Visible = false }, loginScreen)
		adBtn.Activated:Connect(function() playWinSound("click") passRow.Visible = true passErr.Visible = false passBox:CaptureFocus() end)
		local function tryAdmin()
			if passBox.Text == ADMIN_PASS then
				playWinSound("click")
				loginAs("admin")
			else
				playWinSound("error")
				passErr.Visible = true
				task.spawn(function()
					for _, dx in ipairs({ -6, 6, -4, 4, 0 }) do
						passRow.Position = UDim2.new(0.5, dx, 0.72, 0)
						task.wait(0.03)
					end
				end)
			end
		end
		passGo.Activated:Connect(tryAdmin)
		passBox.FocusLost:Connect(function(enter) if enter then tryAdmin() end end)

		-- Windows bottom-right Power button on Lock/Sign-in screen
		local lockPwr = make("TextButton", {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -16), Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, AutoButtonColor = false, Text = "",
		}, loginScreen)
		corner(lockPwr, 8)
		local lpg = drawAppIcon(lockPwr, "power", 18, Color3.new(1, 1, 1))
		lpg.AnchorPoint = Vector2.new(0.5, 0.5)
		lpg.Position = UDim2.fromScale(0.5, 0.5)
		lockPwr.Activated:Connect(function() playWinSound("click") shutdownPC() end)
	end

	-- Apply initial appearance
	buildWallpaperLayer(wallpaperLayer, state.wallpaper)
	applyTheme(state.theme)
	applyMonitorTransform()
	updateWifiStatusUI()

	-- Heartbeat loops for Clock, Snake, Tetris, Dino
	local snakeAcc, tetrisAcc, clockAcc = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		if not gui.Enabled then return end
		clockAcc += dt
		if clockAcc >= 1 then
			clockAcc = 0
			local t = os.date("*t")
			clockLbl.Text = string.format("%02d:%02d\n%02d.%02d.%d", t.hour, t.min, t.day, t.month, t.year)
		end

		if isVisibleApp("snake") and frozenApp ~= "snake" then
			snakeAcc += dt
			if snakeAcc >= 0.16 then
				snakeAcc = 0
				local head = { x = snake[1].x + snakeDir.x, y = snake[1].y + snakeDir.y }
				local hit = head.x < 1 or head.y < 1 or head.x > 14 or head.y > 14
				if not hit then for _, s in ipairs(snake) do if s.x == head.x and s.y == head.y then hit = true break end end end
				if hit then resetSnake()
				else
					table.insert(snake, 1, head)
					if head.x == snakeFood.x and head.y == snakeFood.y then
						snakeScore += 1 snakeScoreLbl.Text = "Wynik: " .. snakeScore
						snakeFood = { x = math.random(1, 14), y = math.random(1, 14) }
						if snakeScore > (state.snakeHighScore or 0) then syncState("snakeHighScore", snakeScore) end
					else table.remove(snake) end
					drawSnake()
				end
			end
		end

		if isVisibleApp("tetris") and frozenApp ~= "tetris" then
			tetrisAcc += dt
			if tetrisAcc >= 0.55 then tetrisAcc = 0 dropTetris() end
		end

		if dinoState and isVisibleApp("browser") and frozenApp ~= "browser" and not dinoState.over then
			local d = dinoState
			d.y += d.vy * dt * 60
			d.vy -= 0.7 * dt * 60
			if d.y <= 0 then d.y = 0 d.vy = 0 end
			d.speed = 5 + d.score / 400
			d.score += d.speed / 30 * dt * 60
			d.gap -= d.speed * dt * 60
			if d.gap <= 0 then
				local w, h = math.random(14, 28), math.random(24, 44)
				local f = make("Frame", { Position = UDim2.fromOffset(560, 122 - h), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(16, 185, 129), BorderSizePixel = 0 }, d.canvas)
				table.insert(d.obs, { x = 560, w = w, h = h, frame = f })
				d.gap = math.random(240, 460)
			end
			for i = #d.obs, 1, -1 do
				local o = d.obs[i]
				o.x -= d.speed * dt * 60
				o.frame.Position = UDim2.fromOffset(math.floor(o.x), 122 - o.h)
				if o.x < 62 and o.x + o.w > 44 and d.y < o.h - 4 then
					d.over = true
					d.overLbl.Visible = true
				end
				if o.x + o.w < 0 then
					o.frame:Destroy()
					table.remove(d.obs, i)
				end
			end
			d.spr.Position = UDim2.fromOffset(40, math.floor(94 - d.y))
			d.scoreLbl.Text = "Wynik: " .. math.floor(d.score)
		end
	end)

	-- Keyboard controls (V restores camera smoothly; ESC dismisses overlays/menus cleanly)
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if lookingAround then
			if input.KeyCode == Enum.KeyCode.V then
				lookingAround = false
				lookPromptGui.Enabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				UserInputService.MouseIconEnabled = true
				gui.Enabled = true
				pcDock.Visible = true
				if surfaceGui then surfaceGui.Enabled = true; surfaceGui.Active = true end
				if bezelGui then bezelGui.Enabled = true end
				player:SetAttribute("DeskLookAround", false)
				local cam = workspace.CurrentCamera
				local targetCF = player:GetAttribute("MonitorTargetCFrame")
				if cam and typeof(targetCF) == "CFrame" then
					cam.CameraType = Enum.CameraType.Scriptable
					TweenService:Create(cam, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = targetCF }):Play()
				end
			end
			return
		end
		if not gui.Enabled then return end
		local kc = input.KeyCode
		if kc == Enum.KeyCode.Escape then
			if rickrollScreen.Visible then
				rickrollScreen.Visible = false
			elseif startMenu.Visible or wifiPanel.Visible then
				startMenu.Visible = false
				wifiPanel.Visible = false
			else
				showDesktop()
			end
		elseif activeApp == "snake" and isVisibleApp("snake") and frozenApp ~= "snake" then
			if (kc == Enum.KeyCode.Up or kc == Enum.KeyCode.W) and snakeDir.y ~= 1 then snakeDir = { x = 0, y = -1 }
			elseif (kc == Enum.KeyCode.Down or kc == Enum.KeyCode.S) and snakeDir.y ~= -1 then snakeDir = { x = 0, y = 1 }
			elseif (kc == Enum.KeyCode.Left or kc == Enum.KeyCode.A) and snakeDir.x ~= 1 then snakeDir = { x = -1, y = 0 }
			elseif (kc == Enum.KeyCode.Right or kc == Enum.KeyCode.D) and snakeDir.x ~= -1 then snakeDir = { x = 1, y = 0 } end
		elseif activeApp == "tetris" and isVisibleApp("tetris") and frozenApp ~= "tetris" then
			if kc == Enum.KeyCode.Left or kc == Enum.KeyCode.A then moveTetris(-1)
			elseif kc == Enum.KeyCode.Right or kc == Enum.KeyCode.D then moveTetris(1)
			elseif kc == Enum.KeyCode.Up or kc == Enum.KeyCode.W then rotateTetris()
			elseif kc == Enum.KeyCode.Down or kc == Enum.KeyCode.S then dropTetris() end
		elseif dinoState and isVisibleApp("browser") and activeApp == "browser" and (kc == Enum.KeyCode.Space or kc == Enum.KeyCode.Up) then
			dinoState.jump()
		end
	end)

	local function closeDeskOverlay()
		lookingAround = false
		lookPromptGui.Enabled = false
		player:SetAttribute("DeskLookAround", false)
		if surfaceGui then surfaceGui.Enabled = true; surfaceGui.Active = false end
		if bezelGui then bezelGui.Enabled = false end
		pcDock.Visible = false
		gui.Enabled = false
		local cam = workspace.CurrentCamera
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local head = char and char:FindFirstChild("Head")
		local zoomBackTarget = (head and cam) and CFrame.new(head.Position, head.Position + head.CFrame.LookVector * 5) or nil

		if cam and zoomBackTarget and player:GetAttribute("UsingDeskComputer") == true then
			player:SetAttribute("UsingDeskComputerZoom", true)
			local t = TweenService:Create(cam, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = zoomBackTarget })
			t:Play()
			t.Completed:Wait()
			player:SetAttribute("UsingDeskComputerZoom", false)
		end

		if currentlyOpenDesk == deskNumber then
			currentlyOpenDesk = nil
			player:SetAttribute("UsingDeskComputer", false)
		end

		-- Stand up from the desk chair cleanly
		if hum and hum.Sit then
			hum.Sit = false
		end
	end
	exitBtn.Activated:Connect(closeDeskOverlay)

	-- Auto-close PC cleanly if the player stands up from the chair (e.g. pressing Space)
	local function watchSeatExit(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		hum.Seated:Connect(function(isSeated)
			if not isSeated and currentlyOpenDesk == deskNumber and not zoomBusy then
				closeDeskOverlay()
			end
		end)
	end
	if player.Character then watchSeatExit(player.Character) end
	player.CharacterAdded:Connect(watchSeatExit)

	if state.powerState == "off" then showPowerOffButton()
	elseif not state.user then showLogin()
	else startUserLbl.Text = (state.user == "admin") and "Administrator" or ("Uczeń_" .. padded .. "_Sala_29") end

	local function applyScreenActivity(snapshot)
		if type(snapshot) ~= "table" then return end
		applyingRemoteActivity = true
		local openSet = snapshot.open or {}
		for id, isOpen in pairs(openApps) do
			if isOpen and not openSet[id] then closeApp(id) end
		end
		for id, isOpen in pairs(openSet) do
			if isOpen and appWindows[id] then openApp(id) end
		end
		for id, isMinimized in pairs(snapshot.minimized or {}) do
			if isMinimized and openApps[id] then minimizeApp(id) end
		end
		for id, pos in pairs(snapshot.positions or {}) do
			local win = appWindows[id]
			if win and type(pos) == "table" then
				win.Position = UDim2.new(pos[1] or 0, pos[2] or 0, pos[3] or 0, pos[4] or 0)
			end
		end
		if snapshot.browserUrl then
			local tab = getActiveTab()
			if tab then tab.url = snapshot.browserUrl end
			if openApps.browser and renderBrowserPage then renderBrowserPage() end
		end
		if type(snapshot.paintPixels) == "table" then
			paintPixels = copyPixels(snapshot.paintPixels)
			if renderPaintGrid then renderPaintGrid() end
		end
		if snapshot.paintTool then paintTool = snapshot.paintTool end
		if snapshot.paintColor then paintColor = snapshot.paintColor end
		if startMenu then startMenu.Visible = snapshot.startMenuVisible == true end
		if wifiPanel then wifiPanel.Visible = snapshot.wifiPanelVisible == true end
		if snapshot.activeApp and openApps[snapshot.activeApp] then focusApp(snapshot.activeApp) end
		applyingRemoteActivity = false
	end

	return {
		gui = gui,
		setInfrastructure = function(powerOff, internetOff)
			globalPowerOff = powerOff == true
			globalInternetOff = internetOff == true
			globalPowerOverlay.Visible = globalPowerOff
			updateWifiStatusUI()
			if wifiPanel.Visible then renderWifi() end
			if openApps.browser and renderBrowserPage then renderBrowserPage() end
		end,
		open = function(serverState, activeUser)
			lookingAround = false
			lookPromptGui.Enabled = false
			player:SetAttribute("DeskLookAround", false)
			if type(serverState) == "table" then
				state.screenActivity = serverState.screenActivity
				state.user = serverState.user
				state.powerState = serverState.powerState or state.powerState
				state.theme = serverState.theme or state.theme
				state.wallpaper = serverState.wallpaper or state.wallpaper
				state.brightness = serverState.brightness or state.brightness
				state.rotation = serverState.rotation or state.rotation
				state.sensitivity = serverState.sensitivity or state.sensitivity
				state.fontSize = math.clamp(serverState.fontSize or state.fontSize, 80, 110)
				applyComputerFontScale(state.fontSize)
				state.currentNet = serverState.currentNet or state.currentNet
				state.schoolInternet = (serverState.schoolInternet == nil) and state.schoolInternet or serverState.schoolInternet
				if serverState.services then state.services = serverState.services updateServiceRow("apache") updateServiceRow("mysql") end
				if serverState.databases then state.databases = serverState.databases end
				if serverState.selectedDbName then state.selectedDbName = serverState.selectedDbName end
				if serverState.notepadText and not notepadBox:IsFocused() then notepadBox.Text = serverState.notepadText end
				if serverState.chatHistory then state.chatHistory = serverState.chatHistory end
				if serverState.savedDrawings then state.savedDrawings = serverState.savedDrawings end
				buildWallpaperLayer(wallpaperLayer, state.wallpaper)
				applyTheme(state.theme)
				applyMonitorTransform()
				updateWifiStatusUI()
			end
			applyScreenActivity(state.screenActivity)
			local isActiveUser = activeUser == true
			if isActiveUser then
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				UserInputService.MouseIconEnabled = true
			end
			gui.Enabled = isActiveUser
			pcDock.Visible = isActiveUser
			if surfaceGui then surfaceGui.Enabled = true; surfaceGui.Active = isActiveUser end
			if bezelGui then bezelGui.Enabled = isActiveUser end
			if state.powerState == "off" then showPowerOffButton()
			elseif not state.user then showLogin()
			else loginScreen.Visible = false end
		end,
		close = closeDeskOverlay,
		applyState = function(key, value)
			state[key] = value
			if key == "screenActivity" and type(value) == "table" then
				applyScreenActivity(value)
			elseif key == "services" then
				updateServiceRow("apache")
				updateServiceRow("mysql")
			elseif key == "wallpaper" then
				buildWallpaperLayer(wallpaperLayer, value)
			elseif key == "theme" then
				applyTheme(value)
			elseif key == "rotation" or key == "brightness" then
				applyMonitorTransform()
			elseif key == "notepadText" then
				if not notepadBox:IsFocused() then notepadBox.Text = tostring(value or "") end
			elseif key == "databases" or key == "selectedDbName" or key == "chatHistory" then
				if openApps.browser and renderBrowserPage then renderBrowserPage() end
			elseif key == "savedDrawings" then
				if openApps.explorer and renderExplorer then renderExplorer() end
			elseif key == "currentNet" or key == "schoolInternet" then
				updateWifiStatusUI()
				if wifiPanel.Visible then renderWifi() end
				if openApps.browser and renderBrowserPage then renderBrowserPage() end
			elseif key == "powerState" then
				if value == "off" then showPowerOffButton()
				elseif not state.user then showLogin()
				else loginScreen.Visible = false end
			elseif key == "user" then
				if value == nil then showLogin() else loginScreen.Visible = false end
			end
		end,
	}
end

local function zoomCameraToMonitor(deskId)
	local cam = workspace.CurrentCamera
	local classroom = workspace:FindFirstChild("Classroom")
	local decks = classroom and classroom:FindFirstChild("Decks")
	local desk = decks and decks:FindFirstChild(deskId)
	if not cam or not desk then return false end

	local zk = desk:FindFirstChild("ZestawKomputerowy")
	local screen = zk and zk:FindFirstChild("Monitor_MatrycaLCD")
	if not screen then
		local monitor = desk:FindFirstChild("Computer") and desk.Computer:FindFirstChild("HST Monitor")
		screen = monitor and monitor:FindFirstChild("Other") and monitor.Other:FindFirstChild("Screen")
	end
	local seat = desk:FindFirstChildWhichIsA("Seat", true)
	if not screen or not seat then return false end

	-- Compute flat direction from screen toward the player's chair so we ALWAYS sit in front of the glass
	local screenPos = screen.Position
	local toSeat = Vector3.new(seat.Position.X - screenPos.X, 0, seat.Position.Z - screenPos.Z)
	if toSeat.Magnitude < 0.05 then
		toSeat = -screen.CFrame.LookVector
	else
		toSeat = toSeat.Unit
	end

	local targetCamPos = screenPos + toSeat * 2.1 + Vector3.new(0, 0.08, 0)
	local targetCF = CFrame.new(targetCamPos, screenPos)

	player:SetAttribute("UsingDeskComputerZoom", true)
	player:SetAttribute("UsingDeskComputer", true)
	cam.CameraType = Enum.CameraType.Scriptable

	local tween = TweenService:Create(
		cam,
		TweenInfo.new(0.55, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
		{ CFrame = targetCF }
	)
	tween:Play()
	tween.Completed:Wait()
	player:SetAttribute("MonitorTargetCFrame", targetCF)
	player:SetAttribute("UsingDeskComputerZoom", false)
	return true
end

openDeskRemote.OnClientEvent:Connect(function(deskId, deskNumber, serverState, occupantUserId)
	if type(deskNumber) ~= "number" then return end
	local gs = ReplicatedStorage:FindFirstChild("GameState")
	local startedVal = gs and gs:FindFirstChild("GameStarted")
	local isLocalOccupant = occupantUserId == player.UserId
	if isLocalOccupant and startedVal and startedVal.Value ~= true then
		return
	end

	if not deskInstances[deskNumber] then
		deskInstances[deskNumber] = createDeskUI(deskId, deskNumber, serverState or {})
	end
	if isLocalOccupant then
		if zoomBusy then return end
		zoomBusy = true
		if currentlyOpenDesk and deskInstances[currentlyOpenDesk] then
			deskInstances[currentlyOpenDesk].close()
			currentlyOpenDesk = nil
		end
		if not zoomCameraToMonitor(deskId) then
			deskInstances[deskNumber].open(serverState, false)
			zoomBusy = false
			return
		end
		currentlyOpenDesk = deskNumber
		deskInstances[deskNumber].open(serverState, true)
		zoomBusy = false
	else
		if currentlyOpenDesk == deskNumber then
			deskInstances[deskNumber].close()
		elseif occupantUserId == nil then
			deskInstances[deskNumber].open(serverState, false)
		else
			deskInstances[deskNumber].open(serverState, false)
		end
	end
end)

stateRemote.OnClientEvent:Connect(function(deskNumber, key, value, sourceUserId)
	if type(deskNumber) ~= "number" or type(key) ~= "string" then return end
	local deskUI = deskInstances[deskNumber]
	if deskUI and deskUI.applyState then
		deskUI.applyState(key, value, sourceUserId)
	end
end)
