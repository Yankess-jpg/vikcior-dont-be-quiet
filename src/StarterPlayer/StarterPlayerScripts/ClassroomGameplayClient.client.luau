-- ClassroomGameplayClient v3: Polska Szkoła (Cierpliwość nauczyciela, Krzyk [G], Fiszkowe akcje [R/Q], Pieczątka śmierci z nudy)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local T = require(ReplicatedStorage:WaitForChild("SchoolTheme"))
local C, F = T.Color, T.Font
local mk, corner, stroke = T.mk, T.corner, T.stroke

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local teacherRageVal = gs:WaitForChild("TeacherRage", 10)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shoutRemote = remotes:WaitForChild("ShoutAction")
local actionRemote = remotes:WaitForChild("ClassroomAction", 10)
local noticeRemote = remotes:WaitForChild("PlayerNotice", 10)

local old = playerGui:FindFirstChild("ClassroomGameplayHUD")
if old then old:Destroy() end

local gui = mk("ScreenGui", {
	Name = "ClassroomGameplayHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 115,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = gameStarted.Value,
}, playerGui)

local hudScale = mk("UIScale", { Scale = 1 }, gui)
local function updateScale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X > 0 and vp.Y > 0 then
		hudScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.08)
	end
end
updateScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- ===== 1. RAGE NAUCZYCIELA (minimalna kredowa listewka tuż pod zegarem lekcji) =====
local rageBox = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(296, 36),
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
}, gui)
corner(rageBox, 2)
local rageSt = stroke(rageBox, C.manila, 1.2)

local rageLbl = mk("TextLabel", {
	Position = UDim2.fromOffset(10, 4), Size = UDim2.new(0.76, 0, 0, 14), BackgroundTransparency = 1,
	Text = "GNIEW NAUCZYCIELA", TextColor3 = C.inkSoft,
	Font = F.Stamp, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
}, rageBox)
local ragePctLbl = mk("TextLabel", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 3), Size = UDim2.new(0.24, 0, 0, 14),
	BackgroundTransparency = 1, Text = "0%", TextColor3 = C.penRed,
	Font = F.Mono, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
}, rageBox)

local rageTrack = mk("Frame", {
	Position = UDim2.fromOffset(10, 20), Size = UDim2.new(1, -20, 0, 10),
	BackgroundColor3 = C.paperDark, BorderSizePixel = 0,
}, rageBox)
local rageFill = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ochre, BorderSizePixel = 0 }, rageTrack)
mk("Frame", { Position = UDim2.fromScale(0.50, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.ink, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 4 }, rageTrack)
mk("Frame", { Position = UDim2.fromScale(0.75, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.penRed, BorderSizePixel = 0, ZIndex = 4 }, rageTrack)

local function updateRageUI()
	local r = teacherRageVal and math.clamp(teacherRageVal.Value, 0, 100) or 0
	ragePctLbl.Text = math.floor(r + 0.5) .. "%"
	TweenService:Create(rageFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(r / 100, 1) }):Play()
	if r >= 75 then
		rageFill.BackgroundColor3 = C.penRed
		rageSt.Color = C.penRed
		rageLbl.Text = "SZAŁ  •  PRĄD WYŁĄCZONY"
		rageLbl.TextColor3 = C.penRed
	elseif r > 50 then
		rageFill.BackgroundColor3 = C.penRed
		rageSt.Color = C.penRed
		rageLbl.Text = "WŚCIEKŁY  •  CZERWONE OCZY"
		rageLbl.TextColor3 = C.penRed
	else
		rageFill.BackgroundColor3 = C.ochre
		rageSt.Color = C.manila
		rageLbl.Text = "GNIEW NAUCZYCIELA"
		rageLbl.TextColor3 = C.inkSoft
	end
end
if teacherRageVal then teacherRageVal:GetPropertyChangedSignal("Value"):Connect(updateRageUI) end
updateRageUI()

-- ===== 2. PASEK KRZYKU [G] (taśma miernicza hałasu nad hotbarem) =====
local shoutBox = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -152),
	Size = UDim2.fromOffset(396, 58),
	BackgroundColor3 = C.paper,
	Visible = false,
	BorderSizePixel = 0,
}, gui)
corner(shoutBox, 2)
local shoutSt = stroke(shoutBox, C.penGreen, 1.5)
T.addTape(shoutBox, 56, -2, 0.5)

local shoutTitle = mk("TextLabel", {
	Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1,
	Text = "KRZYK [G]: 0% — cicho (11% ryzyka)", TextColor3 = C.ink,
	Font = F.Hand, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
}, shoutBox)
local shoutTrack = mk("Frame", {
	Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 14),
	BackgroundColor3 = C.paperDark, BorderSizePixel = 0,
}, shoutBox)
local shoutFill = mk("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.penGreen, BorderSizePixel = 0 }, shoutTrack)
mk("Frame", { Position = UDim2.fromScale(0.12, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 4 }, shoutTrack)
mk("Frame", { Position = UDim2.fromScale(0.50, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 4 }, shoutTrack)

local chargingShout = false
local shoutCharge = 0
local lastShoutRelease = 0
local shoutRenderConn = nil

local function stopShoutLoop()
	if shoutRenderConn then
		shoutRenderConn:Disconnect()
		shoutRenderConn = nil
	end
end

local function stepShoutCharge(dt)
	if not chargingShout then stopShoutLoop() return end
	if not gameStarted.Value or player:GetAttribute("UsingDeskComputer") == true then
		chargingShout = false; shoutBox.Visible = false; stopShoutLoop(); return
	end
	shoutCharge = math.min(100, shoutCharge + dt * 48)
	local pct = math.floor(shoutCharge + 0.5)
	shoutFill.Size = UDim2.fromScale(pct / 100, 1)
	if pct <= 12 then
		shoutFill.BackgroundColor3 = C.penGreen; shoutSt.Color = C.penGreen
		shoutTitle.Text = string.format("Krzyk [G]: %d%%  —  małe ryzyko (11%% | +12%% nudy)", pct)
	elseif pct <= 50 then
		shoutFill.BackgroundColor3 = C.ochre; shoutSt.Color = C.ochre
		shoutTitle.Text = string.format("Krzyk [G]: %d%%  —  średnie ryzyko (33%% | +25%% nudy)", pct)
	else
		shoutFill.BackgroundColor3 = C.penRed; shoutSt.Color = C.penRed
		shoutTitle.Text = string.format("Krzyk [G]: %d%%  —  duże ryzyko (66%% | +50%% nudy)", pct)
	end
end

-- ===== 3. KARTKA AKCJI PRZEDMIOTU W RĘKU (dół-lewo, znika gdy otwarty telefon) =====
local actionDock = mk("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 18, 1, -18),
	Size = UDim2.fromOffset(276, 84),
	BackgroundTransparency = 1,
}, gui)
mk("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom }, actionDock)

local function makeActionChip(bgCol, txtCol, stCol)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = bgCol,
		Text = "", AutoButtonColor = false, Visible = false,
		TextColor3 = txtCol, Font = F.Hand, TextSize = 17,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, actionDock)
	corner(b, 2)
	stroke(b, stCol, 1.3)
	return b
end
local useBtn = makeActionChip(C.paper, C.ink, C.penBlue)
local useBtnStroke = useBtn:FindFirstChildOfClass("UIStroke")
local spitBtn = makeActionChip(Color3.fromRGB(232, 244, 252), Color3.fromRGB(30, 112, 168), Color3.fromRGB(30, 112, 168))
spitBtn.Text = "[Q]  Wypluj wodę (podłoga / nauczyciel)"

local CARRY_LABELS = {
	Chair = "[R / klik] Odstaw przy biurku • LPM: postaw",
	Extinguisher = "[LPM / R]  Odpal gaśnicę na nauczyciela",
	Pot = "[LPM / R]  Rzuć doniczką w nauczyciela",
	BurnedBug = "[LPM / R]  Rzuć spalonym robakiem",
}
local CARRY_ACCENTS = {
	Chair = Color3.fromRGB(108, 72, 42),
	Extinguisher = Color3.fromRGB(184, 34, 34),
	Pot = Color3.fromRGB(48, 118, 66),
	BurnedBug = Color3.fromRGB(184, 72, 22),
	Lighter = Color3.fromRGB(204, 88, 24),
}
local function isPhoneOpen()
	local pui = playerGui:FindFirstChild("PhoneUI")
	return pui ~= nil and pui.Enabled == true
end
local function refreshActionButtons()
	if isPhoneOpen() then useBtn.Visible = false; spitBtn.Visible = false; return end
	local carry = player:GetAttribute("CarryingItem") or ""
	local acc = CARRY_ACCENTS[carry] or C.penBlue
	if carry == "Lighter" then
		useBtn.Text = (player:GetAttribute("LighterLit") == true) and "[LPM / R] Zgaś zapalniczkę" or "[LPM / R] Odpal zapalniczkę"
		useBtn.Visible = true
	elseif CARRY_LABELS[carry] then
		useBtn.Text = CARRY_LABELS[carry]
		useBtn.Visible = true
	else
		useBtn.Visible = false
	end
	if useBtnStroke then useBtnStroke.Color = acc end
	useBtn.TextColor3 = (carry == "Extinguisher" or carry == "BurnedBug" or carry == "Lighter") and acc or C.ink
	spitBtn.Visible = (player:GetAttribute("HasWaterInMouth") == true)
end
player:GetAttributeChangedSignal("CarryingItem"):Connect(refreshActionButtons)
player:GetAttributeChangedSignal("LighterLit"):Connect(refreshActionButtons)
player:GetAttributeChangedSignal("HasWaterInMouth"):Connect(refreshActionButtons)
task.spawn(function()
	local pui = playerGui:WaitForChild("PhoneUI", 10)
	if pui then pui:GetPropertyChangedSignal("Enabled"):Connect(refreshActionButtons) end
end)
refreshActionButtons()
useBtn.Activated:Connect(function()
	if not actionRemote then return end
	local carry = player:GetAttribute("CarryingItem") or ""
	if carry == "Lighter" then
		actionRemote:FireServer("toggle_lighter")
	elseif carry == "Chair" then
		actionRemote:FireServer("return_chair_to_desk")
	else
		actionRemote:FireServer("use_or_place")
	end
end)
spitBtn.Activated:Connect(function() if actionRemote then actionRemote:FireServer("spit_water") end end)

-- ===== 4. KOMUNIKAT NA KARTCE + PIECZĄTKA ŚMIERCI Z NUDY =====
local noticeBanner = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 98),
	Size = UDim2.fromOffset(420, 34),
	BackgroundColor3 = C.paper,
	Visible = false,
	BorderSizePixel = 0,
}, gui)
corner(noticeBanner, 2)
local noticeSt = stroke(noticeBanner, C.penRed, 1.5)
local noticeTxt = mk("TextLabel", {
	Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
	Text = "", TextColor3 = C.ink, Font = F.Hand, TextSize = 17,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, noticeBanner)

local deathOverlay = mk("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 16, 14),
	BackgroundTransparency = 0.25, Visible = false, ZIndex = 80,
}, gui)
local deathCard = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromOffset(460, 180), Rotation = -2.5, BackgroundColor3 = C.paper, BorderSizePixel = 0, ZIndex = 81,
}, deathOverlay)
corner(deathCard, 2)
stroke(deathCard, C.penRed, 3)
mk("TextLabel", {
	Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1,
	Text = "UMARŁEŚ Z NUDY", TextColor3 = C.penRed, Font = F.Stamp, TextSize = 40, ZIndex = 82,
}, deathCard)
mk("TextLabel", {
	Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
	Text = "Ocena: 1 (niedostateczny) — Nuda spadła do 0%.",
	TextColor3 = C.ink, Font = F.Hand, TextSize = 21, ZIndex = 82,
}, deathCard)
mk("TextLabel", {
	Position = UDim2.fromOffset(0, 126), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
	Text = "Rób zadania lub krzycz [G], żeby przetrwać do dzwonka!",
	TextColor3 = C.inkSoft, Font = F.Body, TextSize = 14, ZIndex = 82,
}, deathCard)

local noticeToken = 0
if noticeRemote then
	noticeRemote.OnClientEvent:Connect(function(msg)
		local s = tostring(msg or "")
		if string.find(s, "UMARŁEŚ Z NUDY", 1, true) then
			deathOverlay.Visible = true
			task.delay(4.5, function() deathOverlay.Visible = false end)
		end
		noticeToken += 1
		local mine = noticeToken
		noticeTxt.Text = s
		local isDanger = string.find(s, "PRZYŁAPAŁ", 1, true) or string.find(s, "PRĄD", 1, true) or string.find(s, "UMARŁ", 1, true) or string.find(s, "SZAŁ", 1, true)
		noticeSt.Color = isDanger and C.penRed or C.penGreen
		noticeTxt.TextColor3 = isDanger and C.penRed or C.penGreen
		noticeBanner.Visible = true
		task.delay(3.6, function() if mine == noticeToken then noticeBanner.Visible = false end end)
	end)
end

-- ===== 5. KLAWISZE [G], [R], [Q] =====
UserInputService.InputBegan:Connect(function(input, gp)
	if gp or not gameStarted.Value then return end
	if player:GetAttribute("UsingDeskComputer") == true then return end
	if input.KeyCode == Enum.KeyCode.G then
		if os.clock() - lastShoutRelease < 4.0 then return end
		chargingShout = true; shoutCharge = 0; shoutBox.Visible = true
		if not shoutRenderConn then shoutRenderConn = RunService.RenderStepped:Connect(stepShoutCharge) end
	elseif input.KeyCode == Enum.KeyCode.R then
		local c = player:GetAttribute("CarryingItem") or ""
		if c == "Lighter" and actionRemote then
			actionRemote:FireServer("toggle_lighter")
		elseif c ~= "" and actionRemote then
			actionRemote:FireServer(c == "Chair" and "return_chair_to_desk" or "use_or_place")
		end
	elseif input.KeyCode == Enum.KeyCode.Q then
		if player:GetAttribute("HasWaterInMouth") == true and actionRemote then actionRemote:FireServer("spit_water") end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.G and chargingShout then
		chargingShout = false; shoutBox.Visible = false; stopShoutLoop(); lastShoutRelease = os.clock()
		shoutRemote:FireServer(math.floor(shoutCharge + 0.5))
	end
end)

local function syncHudVis()
	gui.Enabled = gameStarted.Value and (player:GetAttribute("UsingDeskComputer") ~= true)
	refreshActionButtons()
end
gameStarted:GetPropertyChangedSignal("Value"):Connect(syncHudVis)
player:GetAttributeChangedSignal("UsingDeskComputer"):Connect(syncHudVis)
syncHudVis()
