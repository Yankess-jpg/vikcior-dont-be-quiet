-- DON'T BE QUIET — Menu Główne & Lobby (Art Direction: Polski Dziennik Lekcyjny + Live Sala 29)
-- Całkowicie przeprojektowane od zera: zero centralnych ciemnych ramek, zero stylu SaaS/CCTV.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")

local T = require(ReplicatedStorage:WaitForChild("SchoolTheme"))
local C, F = T.Color, T.Font
local mk, corner, stroke, tween = T.mk, T.corner, T.stroke, T.tween

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local isMatchServer = gs:WaitForChild("IsMatchServer")
local roundDurationVal = gs:WaitForChild("RoundDuration", 5)
local roundTimeLeftVal = gs:WaitForChild("RoundTimeLeft", 5)
local roundPhaseVal = gs:WaitForChild("RoundPhase", 5)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local createUI = remotes:WaitForChild("CreateClassUI")
local joinUI = remotes:WaitForChild("JoinClassUI")
local leaveUI = remotes:WaitForChild("LeaveClassUI")
local startUI = remotes:WaitForChild("StartClassUI")
local regenerateUI = remotes:WaitForChild("RegenerateClassUI")
local updateUI = remotes:WaitForChild("UpdateLobbyUI")
local codeRemote = remotes:WaitForChild("LobbyCodeUI")
local noticeRemote = remotes:WaitForChild("LobbyNotice")
local getList = remotes:WaitForChild("GetLobbyList")

for _, name in ipairs({"RoundLobbyUI", "RoundTimerHUD"}) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local gui = mk("ScreenGui", {
	Name = "RoundLobbyUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 150,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = (not gameStarted.Value) and (not isMatchServer.Value),
}, playerGui)

-- Subtelne dźwięki papieru / stempla / kliknięcia (bez spamu)
local sndFolder = mk("Folder", { Name = "LobbySounds" }, gui)
local function mkSnd(name, id, vol, speed)
	return mk("Sound", { Name = name, SoundId = id, Volume = vol, PlaybackSpeed = speed or 1 }, sndFolder)
end
local sndPaper = mkSnd("Paper", "rbxassetid://6895079853", 0.14, 0.78)
local sndTap = mkSnd("Tap", "rbxassetid://6895079853", 0.10, 1.25)
local sndErr = mkSnd("Error", "rbxassetid://9066167010", 0.16, 0.88)
local function play(s) pcall(function() s:Play() end) end

-- ===== Pełnoekranowa żywa kamera w Sali 29 (bez ciemnego pudełka!) =====
local CAM_ORIGIN = Vector3.new(-109.2, 5.6, -15.5)
local CAM_TARGET = Vector3.new(-124.6, 3.0, -33.0)
local function getLobbyCamCF()
	local t = os.clock()
	local swayX = math.sin(t * 0.24) * 2.6
	local swayY = math.cos(t * 0.18) * 0.28
	return CFrame.new(CAM_ORIGIN + Vector3.new(0, swayY, 0), CAM_TARGET + Vector3.new(swayX, 0, 0))
end

local savedMove
local function getHumanoid()
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function lockControls()
	if gameStarted.Value or isMatchServer.Value or not gui.Enabled then return end
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = getLobbyCamCF()
	end
	local h = getHumanoid()
	if h then
		if not savedMove then savedMove = { h.WalkSpeed, h.JumpPower, h.JumpHeight, h.AutoRotate } end
		h.WalkSpeed, h.JumpPower, h.JumpHeight, h.AutoRotate = 0, 0, 0, false
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end
local function unlockControls()
	local h = getHumanoid()
	if h and savedMove then
		h.WalkSpeed, h.JumpPower, h.JumpHeight, h.AutoRotate = savedMove[1], savedMove[2], savedMove[3], savedMove[4]
	end
	savedMove = nil
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		if h then cam.CameraSubject = h end
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = false
end
local function updateLobbyVisibility()
	if gameStarted.Value or isMatchServer.Value then
		gui.Enabled = false
		unlockControls()
	else
		gui.Enabled = true
		lockControls()
	end
end
gameStarted:GetPropertyChangedSignal("Value"):Connect(updateLobbyVisibility)
isMatchServer:GetPropertyChangedSignal("Value"):Connect(updateLobbyVisibility)
if gui.Enabled then lockControls() end
player.CharacterAdded:Connect(function()
	task.wait(0.15)
	if gui.Enabled and not gameStarted.Value and not isMatchServer.Value then lockControls() end
end)
RunService.RenderStepped:Connect(function()
	if gui.Enabled and not gameStarted.Value and not isMatchServer.Value then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = getLobbyCamCF()
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end)

-- ===== Pomocniki do stylowych przycisków atramentowych =====
local function inkButton(parent, text, pos, size, kind, ts)
	local bg, fg, bCol = C.paperWarm, C.ink, C.inkMuted
	if kind == "red" then
		bg, fg, bCol = C.penRed, C.paper, C.penRed
	elseif kind == "blue" then
		bg, fg, bCol = C.penBlue, C.paper, C.penBlue
	elseif kind == "green" then
		bg, fg, bCol = C.penGreen, C.paper, C.penGreen
	elseif kind == "chalk" then
		bg, fg, bCol = C.chalkboard, C.chalk, C.chalkboardDark
	elseif kind == "off" then
		bg, fg, bCol = C.paperDark, C.inkMuted, C.paperDark
	end
	local b = mk("TextButton", {
		Text = text, Position = pos, Size = size,
		BackgroundColor3 = bg, BorderSizePixel = 0, AutoButtonColor = false,
		TextColor3 = fg, Font = (kind == "red" and F.BodyBold or F.BodyBold), TextSize = ts or 14,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = (parent.ZIndex or 1) + 2,
	}, parent)
	corner(b, 2)
	local st = stroke(b, bCol, 1, (kind == "plain") and 0.45 or 0)
	b:SetAttribute("_kind", kind or "plain")
	b:SetAttribute("_dis", kind == "off")
	b.MouseEnter:Connect(function()
		if b:GetAttribute("_dis") then return end
		tween(b, { BackgroundTransparency = 0.14 }, 0.1)
	end)
	b.MouseLeave:Connect(function()
		tween(b, { BackgroundTransparency = 0 }, 0.12)
	end)
	b.MouseButton1Click:Connect(function()
		if b:GetAttribute("_dis") then return end
		play(sndTap)
	end)
	return b, st
end

local function setInkBtn(b, st, kind, disabled, newText)
	b:SetAttribute("_kind", kind or "plain")
	b:SetAttribute("_dis", disabled == true)
	b.Active = not (disabled == true)
	if newText ~= nil then b.Text = newText end
	local k = disabled and "off" or (kind or "plain")
	local bg, fg, bCol = C.paperWarm, C.ink, C.inkMuted
	if k == "red" then bg, fg, bCol = C.penRed, C.paper, C.penRed
	elseif k == "blue" then bg, fg, bCol = C.penBlue, C.paper, C.penBlue
	elseif k == "green" then bg, fg, bCol = C.penGreen, C.paper, C.penGreen
	elseif k == "chalk" then bg, fg, bCol = C.chalkboard, C.chalk, C.chalkboardDark
	elseif k == "off" then bg, fg, bCol = C.paperDark, C.inkMuted, C.paperDark end
	b.BackgroundColor3 = bg
	b.TextColor3 = fg
	if st then st.Color = bCol; st.Transparency = (k == "plain") and 0.45 or 0 end
end

local function txtLbl(parent, text, pos, size, col, font, ts, align)
	return mk("TextLabel", {
		Text = text, Position = pos, Size = size, BackgroundTransparency = 1,
		TextColor3 = col or C.ink, Font = font or F.Body, TextSize = ts or 14,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = (parent.ZIndex or 1) + 2,
	}, parent)
end

-- ===== Tło: Delikatna winieta po lewej stronie (klasa zostaje jasna i żywa!) =====
local leftScrim = mk("Frame", {
	Size = UDim2.new(0.54, 0, 1, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ZIndex = 1,
}, gui)
mk("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(16, 20, 18), Color3.fromRGB(16, 20, 18)),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.20),
		NumberSequenceKeypoint.new(0.62, 0.48),
		NumberSequenceKeypoint.new(1, 1.0),
	}),
}, leftScrim)

local scaleTargets = {}
local function attachScale(f)
	local s = mk("UIScale", { Scale = 1 }, f)
	table.insert(scaleTargets, s)
	return s
end
local function updateScale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	local sc = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.66, 1.05)
	for _, s in ipairs(scaleTargets) do
		if s.Parent then s.Scale = sc end
	end
end
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- ===== LEGITYMACJA UCZNIA (prawy górny róg — mała papierowa karta ID) =====
local idCard = mk("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 20),
	Size = UDim2.fromOffset(224, 62),
	Rotation = 1.2,
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	ZIndex = 20,
}, gui)
corner(idCard, 2)
stroke(idCard, C.manila, 1.2)
attachScale(idCard)
local idTape = T.addTape(idCard, 52, -3, 0.5); idTape.Position = UDim2.new(0.5, 0, 0, -9)
mk("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = C.penBlue, BorderSizePixel = 0, ZIndex = 21 }, idCard)
txtLbl(idCard, "LEGITYMACJA UCZNIA  •  SALA 29", UDim2.fromOffset(8, 0), UDim2.new(1, -16, 0, 14), C.paper, F.Stamp, 8)
local idAv = mk("ImageLabel", {
	Position = UDim2.fromOffset(8, 20), Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = C.paperDark, BorderSizePixel = 0, Image = "", ZIndex = 21,
}, idCard)
stroke(idAv, C.inkMuted, 1, 0.4)
task.spawn(function()
	local ok, url = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and url then idAv.Image = url end
end)
txtLbl(idCard, player.DisplayName, UDim2.fromOffset(48, 20), UDim2.new(1, -56, 0, 18), C.ink, F.BodyBold, 14)
local idPing = txtLbl(idCard, "Łącze: -- ms", UDim2.fromOffset(48, 38), UDim2.new(1, -56, 0, 14), C.inkSoft, F.Mono, 10)
task.spawn(function()
	while gui.Parent do
		if gui.Enabled then
			local ok, p = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
			idPing.Text = string.format("Łącze: %d ms", (ok and p) or 0)
		end
		task.wait(2.5)
	end
end)

-- ===== STAN =====
local state = {
	createMax = 6,
	createPrivate = false,
	inLobby = false,
	isHost = false,
	list = {},
	accessCode = "",
	modalItem = nil,
	view = "home",
	filter = "ALL",
	search = "",
	creating = false,
	starting = false,
}

-- ============================================================================
-- LEWA KOLUMNA TYTUŁOWA (OSADZONA BEZPOŚREDNIO W PRZESTRZENI 3D — ZERO PUDEŁKA!)
-- ============================================================================
local heroRail = mk("Frame", {
	Position = UDim2.fromOffset(58, 0),
	Size = UDim2.new(0, 460, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 10,
}, gui)
attachScale(heroRail)

-- Mały napis szkolny u góry
local eyebrow = mk("TextLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.30, 0),
	Size = UDim2.fromOffset(360, 20),
	BackgroundTransparency = 1,
	Text = "SZKOŁA TECHNICZNA  •  PRACOWNIA NR 29",
	TextColor3 = C.tape,
	Font = F.Stamp,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.55,
	ZIndex = 11,
}, heroRail)

-- Wielki charakterystyczny tytuł bez żadnej ramki
local titleTop = mk("TextLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.37, 0),
	Size = UDim2.fromOffset(480, 66),
	BackgroundTransparency = 1,
	Text = "DON'T BE",
	TextColor3 = C.chalk,
	Font = F.Display,
	TextSize = 54,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeColor3 = Color3.fromRGB(16, 18, 16),
	TextStrokeTransparency = 0.45,
	ZIndex = 11,
}, heroRail)

local titleBot = mk("TextLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.455, 0),
	Size = UDim2.fromOffset(480, 66),
	BackgroundTransparency = 1,
	Text = "QUIET",
	TextColor3 = Color3.fromRGB(246, 238, 222),
	Font = F.Display,
	TextSize = 64,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeColor3 = Color3.fromRGB(16, 18, 16),
	TextStrokeTransparency = 0.4,
	ZIndex = 11,
}, heroRail)

-- Ręczne czerwone podkreślenie nauczyciela pod tytułem
local redUnderline = mk("Frame", {
	Position = UDim2.new(0, 0, 0.512, 0),
	Size = UDim2.fromOffset(224, 5),
	Rotation = -1.2,
	BackgroundColor3 = C.penRed,
	BorderSizePixel = 0,
	ZIndex = 12,
}, heroRail)
corner(redUnderline, 2)

-- Krótki opis ręcznym pismem
mk("TextLabel", {
	Position = UDim2.new(0, 2, 0.532, 0),
	Size = UDim2.fromOffset(390, 28),
	BackgroundTransparency = 1,
	Text = "Pięć minut do dzwonka. Rób zadania i nie daj się przyłapać.",
	TextColor3 = C.chalkDim,
	Font = F.Hand,
	TextSize = 21,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.55,
	ZIndex = 11,
}, heroRail)

-- Przyciski główne: typograficzne, z płynnym wysunięciem i czerwoną kreską po lewej
local function makeHeroOption(yScale, labelText, subText, isPrimary)
	local btn = mk("TextButton", {
		Position = UDim2.new(0, 0, yScale, 0),
		Size = UDim2.fromOffset(310, 58),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 12,
	}, heroRail)
	local bar = mk("Frame", {
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(0, isPrimary and 5 or 3, 1, -16),
		BackgroundColor3 = isPrimary and C.penRed or C.tape,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, btn)
	local main = mk("TextLabel", {
		Position = UDim2.fromOffset(18, 4),
		Size = UDim2.new(1, -20, 0, 32),
		BackgroundTransparency = 1,
		Text = labelText,
		TextColor3 = isPrimary and C.chalk or Color3.fromRGB(224, 220, 208),
		Font = F.Display,
		TextSize = isPrimary and 28 or 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.5,
		ZIndex = 13,
	}, btn)
	local sub = mk("TextLabel", {
		Position = UDim2.fromOffset(18, 35),
		Size = UDim2.new(1, -20, 0, 18),
		BackgroundTransparency = 1,
		Text = subText,
		TextColor3 = C.chalkDim,
		Font = F.Body,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.65,
		ZIndex = 13,
	}, btn)
	btn.MouseEnter:Connect(function()
		tween(main, { Position = UDim2.fromOffset(26, 4) }, 0.14)
		tween(sub, { Position = UDim2.fromOffset(26, 35) }, 0.14)
		tween(bar, { Size = UDim2.new(0, 7, 1, -12), Position = UDim2.fromOffset(0, 6) }, 0.14)
		play(sndTap)
	end)
	btn.MouseLeave:Connect(function()
		tween(main, { Position = UDim2.fromOffset(18, 4) }, 0.14)
		tween(sub, { Position = UDim2.fromOffset(18, 35) }, 0.14)
		tween(bar, { Size = UDim2.new(0, isPrimary and 5 or 3, 1, -16), Position = UDim2.fromOffset(0, 8) }, 0.14)
	end)
	return btn, sub
end

local homeCreate = makeHeroOption(0.615, "Załóż klasę", "Stwórz własny pokój i zaproś innych", true)
local homeJoin, homeJoinSub = makeHeroOption(0.715, "Dołącz do klasy", "Otwarte pokoje i klasy na kod: 0 aktywnych", false)

-- Mała stopka na dole po lewej
local heroFoot = mk("TextLabel", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, -22),
	Size = UDim2.fromOffset(420, 18),
	BackgroundTransparency = 1,
	Text = "Czas trwania lekcji: 5:00  •  Po starcie przeniesienie na prywatny serwer",
	TextColor3 = C.chalkDim,
	Font = F.Body,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.6,
	ZIndex = 11,
}, heroRail)

-- ============================================================================
-- ARKUSZ 1: KARTA TWORZENIA KLASY (CREATE — przypięta kremowa karta dziennika)
-- ============================================================================
local createSheet = mk("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -46, 0.52, 0),
	Size = UDim2.fromOffset(448, 470),
	Rotation = -0.6,
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 24,
}, gui)
corner(createSheet, 2)
stroke(createSheet, C.manila, 1.5)
attachScale(createSheet)
T.addTape(createSheet, 76, 3, 0.5)
T.addLinedPaper(createSheet, 28, 76, 36, 466)

-- Pasek nagłówka
txtLbl(createSheet, "KARTA NOWEJ KLASY", UDim2.fromOffset(48, 18), UDim2.new(1, -70, 0, 16), C.penRed, F.Stamp, 11)
txtLbl(createSheet, "Załóż pokój", UDim2.fromOffset(48, 34), UDim2.new(1, -70, 0, 32), C.ink, F.Display, 24)
mk("Frame", { Position = UDim2.fromOffset(48, 72), Size = UDim2.new(1, -72, 0, 2), BackgroundColor3 = C.ink, BorderSizePixel = 0, ZIndex = 26 }, createSheet)

-- 1. Mapa (jedna mapa domyślna)
txtLbl(createSheet, "WYBRANA SALA", UDim2.fromOffset(48, 86), UDim2.new(1, -72, 0, 16), C.inkSoft, F.Stamp, 10)
local mapRow = mk("Frame", {
	Position = UDim2.fromOffset(48, 106), Size = UDim2.new(1, -72, 0, 62),
	BackgroundColor3 = C.chalkboard, BorderSizePixel = 0, ZIndex = 26,
}, createSheet)
corner(mapRow, 2)
stroke(mapRow, C.wood, 2)
txtLbl(mapRow, "Sala 29 (Informatyczna)", UDim2.fromOffset(14, 10), UDim2.new(1, -110, 0, 24), C.chalk, F.Display, 16)
txtLbl(mapRow, "Domyślna mapa  •  Lekcja: 5 minut (300 s)", UDim2.fromOffset(14, 34), UDim2.new(1, -28, 0, 18), C.chalkDim, F.Hand, 16)
T.makeStamp(mapRow, "1 / 1", UDim2.new(1, -68, 0, 16), UDim2.fromOffset(54, 28), C.tape, 4, 12)

-- 2. Limit graczy + presety
txtLbl(createSheet, "LIMIT UCZNIÓW (1–18)", UDim2.fromOffset(48, 184), UDim2.new(1, -150, 0, 16), C.inkSoft, F.Stamp, 10)
local cSlotInfo = txtLbl(createSheet, "6 miejsc", UDim2.new(1, -124, 0, 184), UDim2.fromOffset(100, 16), C.penBlue, F.Hand, 16, Enum.TextXAlignment.Right)
local cMinus = inkButton(createSheet, "−", UDim2.fromOffset(48, 206), UDim2.fromOffset(48, 40), "plain", 22)
local cValBox = mk("Frame", { Position = UDim2.fromOffset(104, 206), Size = UDim2.new(1, -208, 0, 40), BackgroundColor3 = C.paperWarm, BorderSizePixel = 0, ZIndex = 26 }, createSheet)
stroke(cValBox, C.inkMuted, 1, 0.4)
local cValue = txtLbl(cValBox, "6 uczniów", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), C.ink, F.Hand, 22, Enum.TextXAlignment.Center)
local cPlus = inkButton(createSheet, "+", UDim2.new(1, -96, 0, 206), UDim2.fromOffset(48, 40), "plain", 22)

local presetRow = mk("Frame", { Position = UDim2.fromOffset(48, 254), Size = UDim2.new(1, -72, 0, 28), BackgroundTransparency = 1, ZIndex = 26 }, createSheet)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, presetRow)
local presetBtns = {}
for _, n in ipairs({ 2, 4, 6, 12, 18 }) do
	local pb, pst = inkButton(presetRow, tostring(n), UDim2.new(), UDim2.new(0.2, -4.8, 1, 0), "plain", 13)
	presetBtns[n] = { btn = pb, st = pst }
end

-- 3. Widoczność (Otwarte / Na kod)
txtLbl(createSheet, "DOSTĘP DO KLASY", UDim2.fromOffset(48, 298), UDim2.new(1, -72, 0, 16), C.inkSoft, F.Stamp, 10)
local cPub, cPubSt = inkButton(createSheet, "Publiczna (otwarta)", UDim2.fromOffset(48, 320), UDim2.new(0.5, -40, 0, 40), "green", 14)
local cPriv, cPrivSt = inkButton(createSheet, "Prywatna (na kod)", UDim2.new(0.5, 16, 0, 320), UDim2.new(0.5, -40, 0, 40), "plain", 14)
local cHint = mk("TextLabel", {
	Position = UDim2.fromOffset(48, 366), Size = UDim2.new(1, -72, 0, 34), BackgroundTransparency = 1,
	Text = "", TextColor3 = C.inkSoft, Font = F.Hand, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 26,
}, createSheet)

local cBack = inkButton(createSheet, "Wróć", UDim2.new(0, 48, 1, -56), UDim2.fromOffset(104, 40), "plain", 14)
local cConfirm, cConfirmSt = inkButton(createSheet, "Zapisz i otwórz klasę", UDim2.new(0, 162, 1, -56), UDim2.new(1, -186, 0, 40), "red", 15)

local function refreshCreateUI()
	cValue.Text = state.createMax .. (state.createMax == 1 and " uczeń" or " uczniów")
	cSlotInfo.Text = state.createMax .. " / 18"
	for n, p in pairs(presetBtns) do
		setInkBtn(p.btn, p.st, (state.createMax == n) and "blue" or "plain", false)
	end
	setInkBtn(cPub, cPubSt, (not state.createPrivate) and "green" or "plain", false)
	setInkBtn(cPriv, cPrivSt, state.createPrivate and "red" or "plain", false)
	cHint.Text = state.createPrivate
		and "Wygenerujemy kod wejścia. Pokój pojawi się na liście, ale wejdą tylko osoby z kodem."
		or "Każdy uczeń może wejść bezpośrednio z listy klas."
end
refreshCreateUI()
cMinus.MouseButton1Click:Connect(function() state.createMax = math.max(1, state.createMax - 1) refreshCreateUI() end)
cPlus.MouseButton1Click:Connect(function() state.createMax = math.min(18, state.createMax + 1) refreshCreateUI() end)
for n, p in pairs(presetBtns) do
	p.btn.MouseButton1Click:Connect(function() state.createMax = n refreshCreateUI() end)
end
cPub.MouseButton1Click:Connect(function() state.createPrivate = false refreshCreateUI() end)
cPriv.MouseButton1Click:Connect(function() state.createPrivate = true refreshCreateUI() end)

-- ============================================================================
-- ARKUSZ 2: DZIENNIK KLASOWY (OTWARTA DWUSTRONNA KSIĘGA: LISTA + EDYTOR)
-- ============================================================================
local journal = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(1020, 540),
	BackgroundColor3 = Color3.fromRGB(64, 46, 34), -- Skórzana oprawa dziennika!
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 24,
}, gui)
corner(journal, 4)
stroke(journal, Color3.fromRGB(40, 28, 20), 2)
attachScale(journal)

-- Środkowy grzbiet otwartej księgi (cień)
local spine = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(1, -410, 0, 0),
	Size = UDim2.new(0, 8, 1, 0),
	BackgroundColor3 = Color3.fromRGB(46, 32, 22),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 29,
}, journal)

-- LEWA STRONA: SPIS AKTYWNYCH KLAS
local listPage = mk("Frame", {
	Position = UDim2.fromOffset(12, 10),
	Size = UDim2.new(1, -24, 1, -20),
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	ZIndex = 25,
}, journal)
corner(listPage, 2)
T.addLinedPaper(listPage, 28, 92, 34, 514)

txtLbl(listPage, "SPIS KLAS  •  SALA 29", UDim2.fromOffset(44, 14), UDim2.fromOffset(260, 14), C.penRed, F.Stamp, 10)
txtLbl(listPage, "Dostępne pokoje", UDim2.fromOffset(44, 28), UDim2.fromOffset(280, 28), C.ink, F.Display, 22)
local listCount = txtLbl(listPage, "0 klas", UDim2.new(1, -286, 0, 32), UDim2.fromOffset(92, 18), C.inkSoft, F.Hand, 16, Enum.TextXAlignment.Right)
local refreshBtn, refreshBtnSt = inkButton(listPage, "Odśwież", UDim2.new(1, -184, 0, 22), UDim2.fromOffset(82, 28), "plain", 12)
local joinBack = inkButton(listPage, "Wróć", UDim2.new(1, -94, 0, 22), UDim2.fromOffset(78, 28), "plain", 12)

local searchBox = mk("TextBox", {
	Position = UDim2.fromOffset(44, 62), Size = UDim2.new(1, -312, 0, 30),
	BackgroundColor3 = C.paperWarm, BorderSizePixel = 0, Text = "", TextColor3 = C.ink,
	PlaceholderText = "Szukaj hosta lub numeru pokoju...", PlaceholderColor3 = C.inkMuted,
	Font = F.Body, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 27,
}, listPage)
corner(searchBox, 2)
stroke(searchBox, C.inkMuted, 1, 0.45)
mk("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, searchBox)

local fAll, fAllSt = inkButton(listPage, "Wszystkie", UDim2.new(1, -260, 0, 62), UDim2.fromOffset(80, 30), "blue", 12)
local fPub, fPubSt = inkButton(listPage, "Otwarte", UDim2.new(1, -174, 0, 62), UDim2.fromOffset(76, 30), "plain", 12)
local fPriv, fPrivSt = inkButton(listPage, "Na kod", UDim2.new(1, -92, 0, 62), UDim2.fromOffset(74, 30), "plain", 12)

local scroll = mk("ScrollingFrame", {
	Position = UDim2.fromOffset(44, 104), Size = UDim2.new(1, -60, 1, -118),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	ScrollBarImageColor3 = C.manila, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 27,
}, listPage)
mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
mk("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, scroll)

-- PRAWA STRONA: EDYTOR WŁASNEJ KLASY (tylko gdy w lobby!)
local editorPage = mk("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 10),
	Size = UDim2.new(0, 396, 1, -20),
	BackgroundColor3 = C.paperWarm,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 25,
}, journal)
corner(editorPage, 2)
T.addLinedPaper(editorPage, 28, 72, 24, 514)

local edTitle = txtLbl(editorPage, "TWOJA KLASA", UDim2.fromOffset(36, 14), UDim2.new(1, -56, 0, 14), C.penRed, F.Stamp, 10)
local edId = txtLbl(editorPage, "POKÓJ #------", UDim2.fromOffset(36, 28), UDim2.new(1, -56, 0, 28), C.ink, F.Display, 22)
local edCountStamp, edCountLbl = T.makeStamp(editorPage, "1/6", UDim2.new(1, -84, 0, 22), UDim2.fromOffset(62, 28), C.penBlue, -4, 14)

txtLbl(editorPage, "LIMIT UCZNIÓW", UDim2.fromOffset(36, 70), UDim2.new(1, -56, 0, 14), C.inkSoft, F.Stamp, 9)
local eMinus = inkButton(editorPage, "−", UDim2.fromOffset(36, 86), UDim2.fromOffset(42, 32), "plain", 18)
local eValBox = mk("Frame", { Position = UDim2.fromOffset(84, 86), Size = UDim2.new(1, -196, 0, 32), BackgroundColor3 = C.paper, BorderSizePixel = 0, ZIndex = 27 }, editorPage)
stroke(eValBox, C.inkMuted, 1, 0.5)
local eValue = txtLbl(eValBox, "6", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), C.ink, F.Hand, 20, Enum.TextXAlignment.Center)
local ePlus = inkButton(editorPage, "+", UDim2.new(1, -104, 0, 86), UDim2.fromOffset(42, 32), "plain", 18)

txtLbl(editorPage, "SALA & CZAS LEKCJI", UDim2.fromOffset(36, 128), UDim2.new(1, -56, 0, 14), C.inkSoft, F.Stamp, 9)
local eMapBox = mk("Frame", { Position = UDim2.fromOffset(36, 144), Size = UDim2.new(1, -56, 0, 30), BackgroundColor3 = C.chalkboard, BorderSizePixel = 0, ZIndex = 27 }, editorPage)
corner(eMapBox, 2)
txtLbl(eMapBox, "Sala 29 (Informatyczna)  •  5:00", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), C.chalk, F.Hand, 16, Enum.TextXAlignment.Center)

txtLbl(editorPage, "WIDOCZNOŚĆ", UDim2.fromOffset(36, 184), UDim2.new(1, -56, 0, 14), C.inkSoft, F.Stamp, 9)
local ePub, ePubSt = inkButton(editorPage, "Publiczna", UDim2.fromOffset(36, 200), UDim2.new(0.5, -32, 0, 32), "green", 13)
local ePriv, ePrivSt = inkButton(editorPage, "Na kod", UDim2.new(0.5, 10, 0, 200), UDim2.new(0.5, -32, 0, 32), "plain", 13)

local codeRow = mk("Frame", { Position = UDim2.fromOffset(36, 240), Size = UDim2.new(1, -56, 0, 56), BackgroundTransparency = 1, Visible = false, ZIndex = 27 }, editorPage)
txtLbl(codeRow, "KOD DOSTĘPU (TYLKO DLA HOSTA)", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 14), C.penRed, F.Stamp, 9)
local codeBox = mk("TextBox", {
	Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, -138, 0, 34), BackgroundColor3 = C.paper, BorderSizePixel = 0,
	Font = F.Stamp, TextSize = 18, TextColor3 = C.penRed, Text = "", TextEditable = false, ClearTextOnFocus = false, ZIndex = 28,
}, codeRow)
stroke(codeBox, C.penRed, 1.4, 0.25)
local copyBtn = inkButton(codeRow, "Kopiuj", UDim2.new(1, -132, 0, 18), UDim2.fromOffset(62, 34), "plain", 11)
local regenBtn = inkButton(codeRow, "Nowy", UDim2.new(1, -64, 0, 18), UDim2.fromOffset(64, 34), "plain", 11)

local membersHeader = txtLbl(editorPage, "LISTA OBECNOŚCI", UDim2.fromOffset(36, 304), UDim2.new(1, -56, 0, 14), C.inkSoft, F.Stamp, 9)
local membersScroll = mk("ScrollingFrame", {
	Position = UDim2.fromOffset(36, 320), Size = UDim2.new(1, -56, 1, -432),
	BackgroundColor3 = C.paper, BorderSizePixel = 0, ScrollBarThickness = 4,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 27,
}, editorPage)
stroke(membersScroll, C.inkMuted, 1, 0.5)
mk("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, membersScroll)
local membersLbl = mk("TextLabel", {
	Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	Font = F.Hand, TextSize = 18, TextColor3 = C.penBlue, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Text = "", ZIndex = 28,
}, membersScroll)

local edStatus = txtLbl(editorPage, "", UDim2.new(0, 36, 1, -104), UDim2.new(1, -56, 0, 16), C.inkSoft, F.Hand, 14, Enum.TextXAlignment.Center)
local startBtn, startBtnSt = inkButton(editorPage, "Rozpocznij lekcję", UDim2.new(0, 36, 1, -82), UDim2.new(1, -56, 0, 40), "red", 15)
local leaveBtn = inkButton(editorPage, "Opuść pokój", UDim2.new(0, 36, 1, -36), UDim2.new(1, -56, 0, 28), "plain", 12)

-- ===== MODAL KODU (PRZYPIĘTA FISZKA) =====
local modal = mk("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 18, 16),
	BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 40,
}, gui)
local modalBackdrop = mk("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 40 }, modal)
local mBox = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(390, 224), Rotation = -0.8, BackgroundColor3 = C.paper, BorderSizePixel = 0, ZIndex = 42,
}, modal)
corner(mBox, 2)
stroke(mBox, C.manila, 1.5)
attachScale(mBox)
T.addTape(mBox, 68, 2, 0.5)
txtLbl(mBox, "KLASA PRYWATNA", UDim2.fromOffset(22, 16), UDim2.new(1, -44, 0, 14), C.penRed, F.Stamp, 10)
txtLbl(mBox, "Wpisz kod wejścia", UDim2.fromOffset(22, 32), UDim2.new(1, -44, 0, 26), C.ink, F.Display, 21)
local mSub = txtLbl(mBox, "", UDim2.fromOffset(22, 60), UDim2.new(1, -44, 0, 16), C.inkSoft, F.Hand, 16)
local mInput = mk("TextBox", {
	Position = UDim2.fromOffset(22, 86), Size = UDim2.new(1, -44, 0, 42), BackgroundColor3 = C.paperWarm, BorderSizePixel = 0,
	Font = F.Stamp, TextSize = 22, TextColor3 = C.ink, PlaceholderText = "NP. K7M2P", PlaceholderColor3 = C.inkMuted,
	Text = "", ClearTextOnFocus = false, MaxVisibleGraphemes = 10, ZIndex = 44,
}, mBox)
local mInputSt = stroke(mInput, C.inkMuted, 1.2)
local mErr = txtLbl(mBox, "", UDim2.fromOffset(22, 134), UDim2.new(1, -44, 0, 18), C.penRed, F.Hand, 16)
local mCancel = inkButton(mBox, "Anuluj", UDim2.new(0, 22, 1, -56), UDim2.fromOffset(116, 40), "plain", 14)
local mOk, mOkSt = inkButton(mBox, "Wejdź", UDim2.new(0, 148, 1, -56), UDim2.new(1, -170, 0, 40), "red", 15)

-- ===== POWIADOMIENIE (PRZYPOMNIENIE Z DZIENNIKA) =====
local toast = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(440, 38), BackgroundColor3 = C.chalkboard, BorderSizePixel = 0, Visible = false, ZIndex = 60,
}, gui)
corner(toast, 2)
local toastSt = stroke(toast, C.wood, 1.5)
local toastLbl = txtLbl(toast, "", UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), C.chalk, F.Stamp, 12, Enum.TextXAlignment.Center)

local NOTICES = {
	WRONG_CODE = "Zły kod dostępu — spróbuj ponownie.",
	FULL = "Ta klasa jest już pełna.",
	NOT_FOUND = "Ten pokój nie jest już dostępny.",
	LIMIT = "Osiągnięto limit klas na serwerze.",
	ALREADY = "Jesteś już zapisany do klasy.",
	RESERVE_ERROR = "Nie udało się utworzyć prywatnego serwera.",
	TELEPORT_ERROR = "Teleport nie powiódł się — spróbuj ponownie.",
}
local toastTok = 0
local function showToast(msg, isOk)
	toastTok += 1
	local mine = toastTok
	toastLbl.Text = msg
	toast.BackgroundColor3 = isOk and C.penGreen or C.penRed
	toastSt.Color = isOk and C.chalkboard or Color3.fromRGB(120, 20, 20)
	toast.Visible = true
	task.delay(3.6, function()
		if mine == toastTok then toast.Visible = false end
	end)
end

-- ===== LOGIKA MODALA =====
local function shakeModal()
	task.spawn(function()
		for _, dx in ipairs({ -7, 7, -4, 4, 0 }) do
			mBox.Position = UDim2.new(0.5, dx, 0.5, 0)
			task.wait(0.03)
		end
		mBox.Position = UDim2.fromScale(0.5, 0.5)
	end)
end
local function closeModal()
	modal.Visible = false
	state.modalItem = nil
	mInput.Text = ""
	mErr.Text = ""
	mInputSt.Color = C.inkMuted
	setInkBtn(mOk, mOkSt, "red", false, "Wejdź")
end
local function openModal(item)
	state.modalItem = item
	mSub.Text = "Host: " .. tostring(item.hostName) .. "  •  " .. tostring(item.mapName)
	mInput.Text = ""
	mErr.Text = ""
	mInputSt.Color = C.inkMuted
	setInkBtn(mOk, mOkSt, "red", false, "Wejdź")
	modal.Visible = true
	mInput:CaptureFocus()
end
mInput:GetPropertyChangedSignal("Text"):Connect(function()
	local cl = string.upper((string.gsub(mInput.Text, "[^%w]", "")))
	if mInput.Text ~= cl then mInput.Text = cl end
end)
local function submitModal()
	local item = state.modalItem
	if not item then return end
	local code = string.upper((string.gsub(mInput.Text, "[^%w]", "")))
	if #code < 3 then
		mErr.Text = "Wpisz poprawny kod!"
		mInputSt.Color = C.penRed
		play(sndErr)
		shakeModal()
		return
	end
	mErr.Text = ""
	setInkBtn(mOk, mOkSt, "red", true, "Sprawdzanie...")
	joinUI:FireServer(item.id, code)
	task.delay(3, function()
		if modal.Visible and mOk:GetAttribute("_dis") then
			setInkBtn(mOk, mOkSt, "red", false, "Wejdź")
		end
	end)
end
mOk.MouseButton1Click:Connect(submitModal)
mInput.FocusLost:Connect(function(enter) if enter then submitModal() end end)
mCancel.MouseButton1Click:Connect(closeModal)
modalBackdrop.MouseButton1Click:Connect(closeModal)

-- ===== RENDER LISTY POKOI =====
local showView
local function updateFilterBtns()
	setInkBtn(fAll, fAllSt, state.filter == "ALL" and "blue" or "plain", false)
	setInkBtn(fPub, fPubSt, state.filter == "PUBLIC" and "green" or "plain", false)
	setInkBtn(fPriv, fPrivSt, state.filter == "PRIVATE" and "red" or "plain", false)
end
updateFilterBtns()

local function renderList()
	for _, ch in ipairs(scroll:GetChildren()) do
		if ch:IsA("GuiObject") then ch:Destroy() end
	end
	local myId = player:GetAttribute("ClassLobbyId") or ""
	local q = string.lower(state.search or "")
	local shown = 0

	for i, item in ipairs(state.list) do
		local okF = (state.filter == "ALL") or (state.filter == "PUBLIC" and not item.isPrivate) or (state.filter == "PRIVATE" and item.isPrivate)
		local hay = string.lower(tostring(item.hostName) .. " " .. tostring(item.id) .. " " .. tostring(item.mapName))
		local okQ = (q == "") or (string.find(hay, q, 1, true) ~= nil)
		if okF and okQ then
			shown += 1
			local isMine = state.inLobby and item.id == myId
			local full = item.count >= item.maxPlayers

			local row = mk("Frame", {
				LayoutOrder = i, Size = UDim2.new(1, 0, 0, 56),
				BackgroundColor3 = isMine and Color3.fromRGB(232, 238, 224) or C.paperWarm,
				BorderSizePixel = 0, ZIndex = 27,
			}, scroll)
			corner(row, 2)
			stroke(row, isMine and C.penGreen or C.manila, isMine and 1.5 or 1)

			txtLbl(row, tostring(item.hostName), UDim2.fromOffset(12, 8), UDim2.new(0.36, 0, 0, 22), C.ink, F.BodyBold, 16)
			txtLbl(row, "Pokój #" .. tostring(item.id) .. "  •  " .. tostring(item.mapName), UDim2.fromOffset(12, 30), UDim2.new(0.42, 0, 0, 18), C.inkSoft, F.Hand, 14)

			txtLbl(row, string.format("%d / %d", item.count, item.maxPlayers), UDim2.new(0.54, 0, 0, 16), UDim2.new(0.12, 0, 0, 24), full and C.penRed or C.ink, F.Hand, 20, Enum.TextXAlignment.Center)

			T.makeStamp(row, item.isPrivate and "NA KOD" or "OTWARTE", UDim2.new(0.67, 0, 0.5, -13), UDim2.fromOffset(68, 26), item.isPrivate and C.penRed or C.penGreen, -2, 10)

			local btnTxt, btnKind, btnDis = "Dołącz", "red", false
			if isMine then btnTxt, btnKind, btnDis = "Twoja", "green", true
			elseif state.inLobby then btnTxt, btnKind, btnDis = "—", "off", true
			elseif full then btnTxt, btnKind, btnDis = "Pełna", "off", true end
			local b, bst = inkButton(row, btnTxt, UDim2.new(1, -94, 0.5, -16), UDim2.fromOffset(82, 32), btnKind, 13)
			if btnDis then
				setInkBtn(b, bst, btnKind, true, btnTxt)
			else
				b.MouseButton1Click:Connect(function()
					if item.isPrivate then openModal(item)
					else
						setInkBtn(b, bst, "red", true, "...")
						joinUI:FireServer(item.id, "")
					end
				end)
			end
		end
	end

	if shown == 0 then
		local empty = mk("Frame", { Size = UDim2.new(1, 0, 0, 140), BackgroundTransparency = 1, ZIndex = 27 }, scroll)
		local isFilt = (#state.list > 0)
		txtLbl(empty, isFilt and "Brak klas pasujących do wyszukiwania." or "Żadna klasa nie trwa jeszcze w Sali 29.", UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 26), C.ink, F.Hand, 21, Enum.TextXAlignment.Center)
		txtLbl(empty, isFilt and "Wyczyść filtry, żeby zobaczyć wszystkie pokoje." or "Załóż pierwszy pokój i zaproś kolegów.", UDim2.fromOffset(0, 54), UDim2.new(1, 0, 0, 20), C.inkSoft, F.Body, 13, Enum.TextXAlignment.Center)
		if not isFilt and not state.inLobby then
			local cta = inkButton(empty, "Załóż pierwszą klasę", UDim2.new(0.5, -96, 0, 86), UDim2.fromOffset(192, 36), "red", 13)
			cta.MouseButton1Click:Connect(function() showView("create") end)
		elseif isFilt then
			local clr = inkButton(empty, "Wyczyść filtry", UDim2.new(0.5, -76, 0, 86), UDim2.fromOffset(152, 34), "plain", 13)
			clr.MouseButton1Click:Connect(function()
				state.filter = "ALL"; state.search = ""; searchBox.Text = ""
				updateFilterBtns(); renderList()
			end)
		end
	end

	listCount.Text = string.format("%d %s", #state.list, (#state.list == 1 and "klasa" or "klas"))
	homeJoinSub.Text = string.format("Otwarte pokoje i klasy na kod: %d aktywnych", #state.list)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	state.search = searchBox.Text
	if journal.Visible then renderList() end
end)
fAll.MouseButton1Click:Connect(function() state.filter = "ALL"; updateFilterBtns(); renderList() end)
fPub.MouseButton1Click:Connect(function() state.filter = "PUBLIC"; updateFilterBtns(); renderList() end)
fPriv.MouseButton1Click:Connect(function() state.filter = "PRIVATE"; updateFilterBtns(); renderList() end)

local refreshing = false
local function refreshList(manual)
	if refreshing then return end
	refreshing = true
	if manual then setInkBtn(refreshBtn, refreshBtnSt, "plain", true, "...") end
	task.spawn(function()
		local ok, data = pcall(function() return getList:InvokeServer() end)
		refreshing = false
		if manual then setInkBtn(refreshBtn, refreshBtnSt, "plain", false, "Odśwież") end
		state.list = (ok and type(data) == "table") and data or {}
		homeJoinSub.Text = string.format("Otwarte pokoje i klasy na kod: %d aktywnych", #state.list)
		if journal.Visible then renderList() end
	end)
end
refreshBtn.MouseButton1Click:Connect(function() refreshList(true) end)
task.spawn(function()
	refreshList(false)
	while gui.Parent do
		task.wait(3)
		if gui.Enabled then refreshList(false) end
	end
end)

-- ===== WIDOKI =====
local function layoutJournal()
	if state.inLobby then
		journal.Size = UDim2.fromOffset(1020, 540)
		listPage.Size = UDim2.new(1, -424, 1, -20)
		editorPage.Visible = true
		spine.Visible = true
		joinBack.Visible = false
	else
		journal.Size = UDim2.fromOffset(780, 520)
		listPage.Size = UDim2.new(1, -24, 1, -20)
		editorPage.Visible = false
		spine.Visible = false
		joinBack.Visible = true
	end
end

showView = function(name)
	state.view = name
	heroRail.Visible = (name == "home" or name == "create")
	createSheet.Visible = (name == "create")
	journal.Visible = (name == "browser")
	if name == "create" then
		play(sndPaper)
	elseif name == "browser" then
		play(sndPaper)
		layoutJournal()
		renderList()
		refreshList(false)
	end
end

homeCreate.MouseButton1Click:Connect(function() showView("create") end)
homeJoin.MouseButton1Click:Connect(function() showView("browser") end)
cBack.MouseButton1Click:Connect(function() showView("home") end)
joinBack.MouseButton1Click:Connect(function() showView("home") end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp or not gui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.Escape then
		if modal.Visible then closeModal()
		elseif state.view == "create" then showView("home")
		elseif state.view == "browser" and not state.inLobby then showView("home") end
	end
end)

cConfirm.MouseButton1Click:Connect(function()
	if state.creating then return end
	state.creating = true
	setInkBtn(cConfirm, cConfirmSt, "red", true, "Tworzenie...")
	createUI:FireServer({ maxPlayers = state.createMax, mapId = "SALA29", isPrivate = state.createPrivate })
	task.delay(4, function()
		if state.creating then
			state.creating = false
			setInkBtn(cConfirm, cConfirmSt, "red", false, "Zapisz i otwórz klasę")
		end
	end)
end)

-- ===== SYNC Z SERWEREM =====
local function syncLobby()
	local status = player:GetAttribute("ClassStatus") or "IDLE"
	local active = (status == "WAITING" or status == "TELEPORTING")
	local wasIn = state.inLobby
	state.inLobby = active
	state.isHost = active and player:GetAttribute("ClassIsHost") == true

	if active then
		state.creating = false
		setInkBtn(cConfirm, cConfirmSt, "red", false, "Zapisz i otwórz klasę")
		closeModal()

		local priv = player:GetAttribute("ClassIsPrivate") == true
		local maxP = player:GetAttribute("ClassMaxPlayers") or 0
		local count = player:GetAttribute("ClassPlayerCount") or 0
		local host = state.isHost

		edTitle.Text = host and "TWOJA KLASA (EDYTOR)" or "TWOJA KLASA"
		edId.Text = "Pokój #" .. tostring(player:GetAttribute("ClassLobbyId") or "")
		edCountLbl.Text = string.format("%d/%d", count, maxP)
		eValue.Text = tostring(maxP)
		setInkBtn(ePub, ePubSt, not priv and "green" or "plain", not host)
		setInkBtn(ePriv, ePrivSt, priv and "red" or "plain", not host)
		membersLbl.Text = tostring(player:GetAttribute("ClassMemberNames") or "")

		eMinus.Visible, ePlus.Visible = host, host
		codeRow.Visible = host and priv
		regenBtn.Visible = host
		if codeRow.Visible then
			membersHeader.Position = UDim2.fromOffset(36, 304)
			membersScroll.Position = UDim2.fromOffset(36, 320)
			membersScroll.Size = UDim2.new(1, -56, 1, -432)
		else
			membersHeader.Position = UDim2.fromOffset(36, 242)
			membersScroll.Position = UDim2.fromOffset(36, 258)
			membersScroll.Size = UDim2.new(1, -56, 1, -370)
		end

		if status == "TELEPORTING" then
			startBtn.Visible = true
			setInkBtn(startBtn, startBtnSt, "red", true, "Przenoszenie...")
			edStatus.Text = "Przygotowanie prywatnego serwera..."
		elseif host then
			state.starting = false
			startBtn.Visible = true
			setInkBtn(startBtn, startBtnSt, "red", false, "Rozpocznij lekcję")
			edStatus.Text = "Przeniesie całą klasę na prywatny serwer (5:00)"
		else
			startBtn.Visible = false
			edStatus.Text = "Poczekaj, aż gospodarz rozpocznie lekcję"
		end

		if not wasIn or state.view ~= "browser" then showView("browser") else layoutJournal(); renderList() end
	else
		state.starting = false
		if wasIn then
			state.accessCode = ""; codeBox.Text = ""; showView("home")
		elseif state.view == "browser" then layoutJournal() end
	end
end
for _, a in ipairs({ "ClassStatus", "ClassLobbyId", "ClassMaxPlayers", "ClassIsPrivate", "ClassPlayerCount", "ClassMemberNames", "ClassIsHost" }) do
	player:GetAttributeChangedSignal(a):Connect(syncLobby)
end

codeRemote.OnClientEvent:Connect(function(code)
	state.accessCode = tostring(code or "")
	codeBox.Text = state.accessCode
end)
noticeRemote.OnClientEvent:Connect(function(kind)
	state.creating = false
	setInkBtn(cConfirm, cConfirmSt, "red", false, "Zapisz i otwórz klasę")
	local msg = NOTICES[kind] or tostring(kind)
	play(sndErr)
	if modal.Visible and kind == "WRONG_CODE" then
		mErr.Text = msg; mInputSt.Color = C.penRed; setInkBtn(mOk, mOkSt, "red", false, "Wejdź"); shakeModal()
		return
	end
	showToast(msg, false)
	refreshList(false)
end)

eMinus.MouseButton1Click:Connect(function() if state.isHost then updateUI:FireServer({ maxPlayers = (player:GetAttribute("ClassMaxPlayers") or 6) - 1 }) end end)
ePlus.MouseButton1Click:Connect(function() if state.isHost then updateUI:FireServer({ maxPlayers = (player:GetAttribute("ClassMaxPlayers") or 6) + 1 }) end end)
ePub.MouseButton1Click:Connect(function() if state.isHost then updateUI:FireServer({ isPrivate = false }) end end)
ePriv.MouseButton1Click:Connect(function() if state.isHost then updateUI:FireServer({ isPrivate = true }) end end)
regenBtn.MouseButton1Click:Connect(function() if state.isHost then regenerateUI:FireServer(); showToast("Wylosowano nowy kod dostępu.", true) end end)
copyBtn.MouseButton1Click:Connect(function()
	if state.accessCode == "" then return end
	if type(setclipboard) == "function" and pcall(setclipboard, state.accessCode) then
		showToast("Skopiowano kod: " .. state.accessCode, true)
	else
		codeBox:CaptureFocus(); codeBox.SelectionStart = 1; codeBox.CursorPosition = #codeBox.Text + 1
		showToast("Zaznaczono kod — użyj Ctrl+C.", true)
	end
end)
startBtn.MouseButton1Click:Connect(function()
	if state.isHost and not state.starting then
		state.starting = true; setInkBtn(startBtn, startBtnSt, "red", true, "Uruchamianie...")
		startUI:FireServer()
	end
end)
leaveBtn.MouseButton1Click:Connect(function() leaveUI:FireServer() end)

-- ============================================================================
-- ZEGAR LEKCJI W GRZE (wisząca szkolna tabliczka kredowa — 300 sekund / 05:00)
-- ============================================================================
local timerHud = mk("ScreenGui", {
	Name = "RoundTimerHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 120,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local hudScale = mk("UIScale", { Scale = 1 }, timerHud)
local function updateHudScale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X > 0 and vp.Y > 0 then
		hudScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.08)
	end
end
updateHudScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateHudScale)
end

local plaque = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(186, 44),
	BackgroundColor3 = C.chalkboard,
	BorderSizePixel = 0,
}, timerHud)
corner(plaque, 2)
local plaqueSt = stroke(plaque, C.wood, 2.5)
txtLbl(plaque, "DZWONEK ZA", UDim2.fromOffset(12, 5), UDim2.fromOffset(76, 13), C.chalkDim, F.Stamp, 9)
txtLbl(plaque, "SALA 29", UDim2.fromOffset(12, 20), UDim2.fromOffset(76, 16), C.tape, F.Hand, 16)
mk("Frame", { Position = UDim2.fromOffset(92, 8), Size = UDim2.new(0, 1, 1, -16), BackgroundColor3 = C.chalkDim, BackgroundTransparency = 0.65, BorderSizePixel = 0 }, plaque)
local timerValLbl = txtLbl(plaque, "05:00", UDim2.fromOffset(98, 0), UDim2.new(1, -104, 1, 0), C.chalk, F.Mono, 23, Enum.TextXAlignment.Center)

-- Koniec lekcji: odbita czerwona pieczątka na kartce
local endStamp = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.44),
	Size = UDim2.fromOffset(420, 140),
	Rotation = -3,
	BackgroundColor3 = C.paper,
	BorderSizePixel = 0,
	Visible = false,
}, timerHud)
corner(endStamp, 2)
stroke(endStamp, C.penRed, 3)
txtLbl(endStamp, "DZWONEK!", UDim2.fromOffset(0, 18), UDim2.new(1, 0, 0, 56), C.penRed, F.Stamp, 46, Enum.TextXAlignment.Center)
txtLbl(endStamp, "KONIEC LEKCJI W SALI 29 (5:00)", UDim2.fromOffset(0, 82), UDim2.new(1, 0, 0, 28), C.ink, F.Hand, 22, Enum.TextXAlignment.Center)

local function syncTimerHud()
	local phase = roundPhaseVal and roundPhaseVal.Value or "LOBBY"
	local left = roundTimeLeftVal and roundTimeLeftVal.Value or (roundDurationVal and roundDurationVal.Value or 300)
	local active = gameStarted.Value or (phase == "PLAYING") or (phase == "ENDED")
	timerHud.Enabled = active
	timerValLbl.Text = T.formatTime(left)
	local urgent = (left <= 30 and left > 0)
	timerValLbl.TextColor3 = urgent and Color3.fromRGB(255, 168, 152) or C.chalk
	plaqueSt.Color = urgent and C.penRed or C.wood
	endStamp.Visible = (phase == "ENDED")
end
if roundTimeLeftVal then roundTimeLeftVal:GetPropertyChangedSignal("Value"):Connect(syncTimerHud) end
if roundPhaseVal then roundPhaseVal:GetPropertyChangedSignal("Value"):Connect(syncTimerHud) end
gameStarted:GetPropertyChangedSignal("Value"):Connect(syncTimerHud)
syncTimerHud()

updateScale()
showView("home")
syncLobby()
