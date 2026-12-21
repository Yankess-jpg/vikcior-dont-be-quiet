-- ClassroomEventsClient: Papierowe powiadomienia wydarzeń (Sprawdzian SQL 45s + Przeciążenie sieci)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local T = require(ReplicatedStorage:WaitForChild("SchoolTheme"))
local C, F = T.Color, T.Font
local mk, corner, stroke = T.mk, T.corner, T.stroke

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local randomEventUI = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RandomEventUI")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("ClassroomEventsHUD")
if old then old:Destroy() end

local gui = mk("ScreenGui", {
	Name = "ClassroomEventsHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 112,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = gameStarted.Value,
}, playerGui)

local uScale = mk("UIScale", { Scale = 1 }, gui)
local function updateScale()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X > 0 and vp.Y > 0 then
		uScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.06)
	end
end
updateScale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local quizCard = mk("Frame", {
	Name = "SqlQuizCard",
	Position = UDim2.fromOffset(18, 18),
	Size = UDim2.fromOffset(296, 68),
	Rotation = -0.8,
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
corner(quizCard, 2)
local quizSt = stroke(quizCard, C.penBlue, 1.5)
local qTape = T.addTape(quizCard, 48, 2, 0.5)
qTape.Size = UDim2.fromOffset(48, 10)

local quizHeader = mk("TextLabel", {
	Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0.70, 0, 0, 14), BackgroundTransparency = 1,
	Text = "SPRAWDZIAN phpMyAdmin", TextColor3 = C.penBlue, Font = F.Stamp, TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
}, quizCard)
local quizTime = mk("TextLabel", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.new(0.28, 0, 0, 18),
	BackgroundTransparency = 1, Text = "45s", TextColor3 = C.penRed, Font = F.Mono, TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Right,
}, quizCard)
local quizDesc = mk("TextLabel", {
	Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 28), BackgroundTransparency = 1,
	Text = "Zmień ocenę ucznia w phpMyAdmin", TextColor3 = C.ink, Font = F.Hand, TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
}, quizCard)
local quizTrack = mk("Frame", {
	Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 5),
	BackgroundColor3 = C.paperDark, BorderSizePixel = 0,
}, quizCard)
local quizFill = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.penBlue, BorderSizePixel = 0 }, quizTrack)

local netCard = mk("Frame", {
	Name = "NetworkAlertCard",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -18, 0, 18),
	Size = UDim2.fromOffset(264, 52),
	Rotation = 0.8,
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	Visible = (Workspace:GetAttribute("SchoolInternetOff") == true),
}, gui)
corner(netCard, 2)
stroke(netCard, C.penRed, 1.5)
local nTape = T.addTape(netCard, 44, -2, 0.5)
nTape.Size = UDim2.fromOffset(44, 10)
mk("TextLabel", {
	Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
	Text = "AWARIA SIECI  •  Szkola_Sala29", TextColor3 = C.penRed, Font = F.Stamp, TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
}, netCard)
mk("TextLabel", {
	Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1,
	Text = "Zresetuj Ethernet Switch [E]", TextColor3 = C.ink, Font = F.Hand, TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
}, netCard)

local quizDuration = 45
local function updateNetVisibility()
	netCard.Visible = gameStarted.Value and (Workspace:GetAttribute("SchoolInternetOff") == true)
end
Workspace:GetAttributeChangedSignal("SchoolInternetOff"):Connect(updateNetVisibility)
gameStarted:GetPropertyChangedSignal("Value"):Connect(function()
	gui.Enabled = gameStarted.Value
	if not gameStarted.Value then
		quizCard.Visible = false
		netCard.Visible = false
	else
		updateNetVisibility()
	end
end)

randomEventUI.OnClientEvent:Connect(function(kind, payload)
	if kind == "sql_quiz_start" and type(payload) == "table" then
		quizDuration = tonumber(payload.duration or payload.timeLeft) or 45
		local left = tonumber(payload.timeLeft) or quizDuration
		quizDesc.Text = string.format("Zmień ocenę: %s → %d", tostring(payload.targetName), tonumber(payload.targetGrade) or 5)
		quizTime.Text = left .. "s"
		quizFill.Size = UDim2.fromScale(1, 1)
		quizFill.BackgroundColor3 = C.penBlue
		quizSt.Color = C.penBlue
		quizHeader.TextColor3 = C.penBlue
		quizCard.Visible = true
	elseif kind == "sql_quiz_tick" then
		local sec = math.max(0, tonumber(payload) or 0)
		quizTime.Text = sec .. "s"
		local frac = math.clamp(sec / math.max(1, quizDuration), 0, 1)
		TweenService:Create(quizFill, TweenInfo.new(0.25, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(frac, 1) }):Play()
		if sec <= 10 then
			quizFill.BackgroundColor3 = C.penRed
			quizSt.Color = C.penRed
			quizHeader.TextColor3 = C.penRed
		end
	elseif kind == "sql_quiz_end" then
		quizCard.Visible = false
	elseif kind == "network_overload" then
		updateNetVisibility()
	elseif kind == "network_restored" then
		netCard.Visible = false
	elseif kind == "clear_all" then
		quizCard.Visible = false
		netCard.Visible = false
	end
end)
