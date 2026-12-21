-- ThemedPromptClient v5: Spójny system interakcji Sali 29 (Dziennik Lekcyjny)
-- * World-anchored BillboardGui pin + pojedynczy współdzielony Highlight rim glow
-- * Własne ikony wektorowe (zero brzydkich ramek i zero emoji-tofu!)
-- * Wyróżnione typy: Robaki, Gaśnica, Krzesła, Bezpieczniki/Prąd, Sieć, Tablica, Smartboard, Biurko, Alarm, Kwiat, Woda, Ogień, Telefon
-- * Zablokowane akcje (np. spal robaka bez zapalniczki) są WIDOCZNE jako stonowana podpowiedź z shake-feedbackiem zamiast znikać!
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local gsPrompt = ReplicatedStorage:WaitForChild("GameState")
local gameStartedPrompt = gsPrompt:WaitForChild("GameStarted")

local T = require(ReplicatedStorage:WaitForChild("SchoolTheme"))
local C, F = T.Color, T.Font
local mk, corner, stroke = T.mk, T.corner, T.stroke

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("ThemedInteractionPrompt")
if old then old:Destroy() end

local gui = mk("ScreenGui", {
	Name = "ThemedInteractionPrompt",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 55,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- Responsywne skalowanie stosu (dopasowane do wszystkich rozdzielczości)
local stackWrap = mk("Frame", {
	Name = "PromptStack",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.63),
	Size = UDim2.fromOffset(304, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, gui)
local stackScale = mk("UIScale", { Scale = 1 }, stackWrap)
local function updateScale()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X > 0 and vp.Y > 0 then
		stackScale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.08)
	end
end
updateScale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 6),
}, stackWrap)

-- ===== KONFIGURACJA TYPÓW INTERAKCJI (SALA 29 PALETTE) =====
local TYPE_META = {
	bug          = { badge = "ROBAK",    accent = Color3.fromRGB(184, 72, 22),  tint = Color3.fromRGB(252, 240, 228) },
	extinguisher = { badge = "GAŚNICA",  accent = Color3.fromRGB(184, 34, 34),  tint = Color3.fromRGB(252, 236, 234) },
	chair        = { badge = "KRZESŁO",  accent = Color3.fromRGB(108, 72, 42),  tint = Color3.fromRGB(246, 238, 226) },
	power        = { badge = "PRĄD",     accent = Color3.fromRGB(182, 118, 18), tint = Color3.fromRGB(252, 245, 224) },
	network      = { badge = "SIEĆ",     accent = Color3.fromRGB(26, 98, 148),  tint = Color3.fromRGB(232, 242, 250) },
	chalkboard   = { badge = "TABLICA",  accent = Color3.fromRGB(40, 104, 66),  tint = Color3.fromRGB(234, 244, 236) },
	smartboard   = { badge = "EKRAN",    accent = Color3.fromRGB(30, 88, 142),  tint = Color3.fromRGB(232, 240, 250) },
	desk         = { badge = "BIURKO",   accent = Color3.fromRGB(116, 76, 42),  tint = Color3.fromRGB(246, 238, 226) },
	alarm        = { badge = "ALARM",    accent = Color3.fromRGB(186, 32, 32),  tint = Color3.fromRGB(252, 234, 234) },
	flower       = { badge = "KWIAT",    accent = Color3.fromRGB(48, 118, 66),  tint = Color3.fromRGB(234, 246, 236) },
	water        = { badge = "WODA",     accent = Color3.fromRGB(30, 112, 168), tint = Color3.fromRGB(232, 244, 252) },
	lighter      = { badge = "OGIEŃ",    accent = Color3.fromRGB(204, 88, 24),  tint = Color3.fromRGB(252, 240, 228) },
	phone        = { badge = "TELEFON",  accent = Color3.fromRGB(44, 58, 86),   tint = Color3.fromRGB(234, 238, 246) },
	default      = { badge = "SALA 29",  accent = C.penBlue,                    tint = C.paper },
}

local function resolveType(prompt)
	local t = prompt:GetAttribute("InteractionType")
	if type(t) == "string" and TYPE_META[t] then return t end
	local nm = prompt.Name:lower()
	if nm:find("bug") then return "bug"
	elseif nm:find("extinguisher") then return "extinguisher"
	elseif nm:find("chair") then return "chair"
	elseif nm:find("power") then return "power"
	elseif nm:find("board") and nm:find("hack") then return "smartboard"
	elseif nm:find("board") then return "chalkboard"
	elseif nm:find("alarm") then return "alarm"
	elseif nm:find("flower") or nm:find("pot") then return "flower"
	elseif nm:find("water") then return "water"
	elseif nm:find("lighter") then return "lighter"
	elseif nm:find("phone") then return "phone"
	elseif nm:find("desk") then return "desk"
	elseif nm:find("infra") then return "network" end
	return "default"
end

-- ===== WEKTOROWE IKONY KATEGORII (100% ostrość na każdej rozdzielczości) =====
local function drawIcon(parent, iType, col)
	local holder = mk("Frame", {
		Name = "Icon",
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, parent)

	local function box(x, y, w, h, r, rot, bg)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			Rotation = rot or 0,
			BackgroundColor3 = bg or col,
			BorderSizePixel = 0,
		}, holder)
		if r then corner(f, r) end
		return f
	end

	if iType == "bug" then
		-- Sylwetka robaka: odwłok, główka, czułki, odnóża
		box(9, 10.5, 7, 9, 4)
		box(9, 5, 4.5, 3.5, 2)
		box(6, 2.5, 1.4, 4, -28)
		box(12, 2.5, 1.4, 4, 28)
		box(4, 8.5, 4.5, 1.4, 1, -20)
		box(14, 8.5, 4.5, 1.4, 1, 20)
		box(3.5, 12.5, 5, 1.4, 1, 20)
		box(14.5, 12.5, 5, 1.4, 1, -20)
	elseif iType == "extinguisher" then
		-- Gaśnica: butla, etykieta, zawór, dysza
		box(9, 11, 7.5, 11, 3)
		box(9, 11.5, 5.5, 3.2, 1, 0, Color3.fromRGB(246, 242, 232))
		box(9, 4.2, 4, 2.2, 1)
		box(13.5, 4.5, 5, 1.6, 1, 18)
		box(6.5, 3.6, 3.2, 1.2, 1, -18)
	elseif iType == "chair" then
		-- Krzesło szkolne (profil boczny)
		box(5.5, 6.5, 2, 7.5, 1)
		box(9.5, 10.5, 9, 2, 1)
		box(5.5, 13.5, 1.8, 6.5, 1)
		box(13, 13.5, 1.8, 6.5, 1)
	elseif iType == "power" then
		-- Błyskawica (bezpieczniki / prąd)
		box(10, 5.5, 3.6, 8, 1, 24)
		box(9, 9.2, 7.2, 2.4, 1, 0)
		box(8, 13, 3.6, 7.5, 1, 24)
	elseif iType == "network" then
		-- Węzeł / Wi-Fi (Ethernet Switch)
		box(9, 13.5, 3.2, 3.2, 2)
		box(9, 9.8, 8.5, 2, 1)
		box(9, 6.2, 13.5, 2, 1)
	elseif iType == "chalkboard" or iType == "smartboard" then
		-- Tablica / monitor w ramce
		local frame = box(9, 8.5, 15, 10.5, 2, 0, Color3.fromRGB(248, 245, 236))
		stroke(frame, col, 1.8)
		if iType == "chalkboard" then
			box(9, 14.5, 11, 1.5, 1)
			box(6.5, 8.5, 5, 1.4, 1)
			box(10, 10.5, 6, 1.2, 1)
		else
			box(9, 15, 6.5, 1.8, 1)
			box(9, 8.5, 9.5, 5, 1)
		end
	elseif iType == "alarm" then
		-- Dzwonek / syrena alarmowa
		box(9, 10.5, 10, 8.5, 4)
		box(9, 14.5, 13.5, 2, 1)
		box(9, 4.5, 3, 2, 1)
	elseif iType == "lighter" then
		-- Płomyk
		box(9, 10.5, 8, 9.5, 4, 0)
		box(9, 5.8, 4.8, 6.2, 3, 0)
		box(9, 11.5, 3.8, 4.5, 2, 0, Color3.fromRGB(255, 224, 128))
	elseif iType == "water" then
		-- Kropla
		box(9, 11.5, 8.5, 8.5, 5)
		box(9, 6.5, 4.5, 5.5, 2, 45)
	elseif iType == "flower" then
		-- Kwiatek w doniczce
		box(9, 13.5, 7.5, 5.5, 1)
		box(9, 8.5, 1.6, 5.5, 1)
		box(9, 5, 4.8, 4.8, 3, 0, Color3.fromRGB(220, 74, 112))
	elseif iType == "phone" then
		local ph = box(9, 9, 9.5, 14.5, 2, 0, Color3.fromRGB(246, 244, 238))
		stroke(ph, col, 1.8)
		box(9, 13.8, 2.2, 2.2, 2)
	elseif iType == "desk" then
		box(9, 6.8, 15, 2.4, 1)
		box(4, 11.5, 2.2, 8.5, 1)
		box(14, 11.5, 2.2, 8.5, 1)
	else
		box(9, 9, 7, 7, 2, 45)
	end
	return holder
end

-- ===== WSPÓŁDZIELONY HIGHLIGHT + WORLD BILLBOARD PIN =====
local highlight = Workspace:FindFirstChild("_Sala29InteractHighlight")
if highlight then highlight:Destroy() end
highlight = Instance.new("Highlight")
highlight.Name = "_Sala29InteractHighlight"
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.FillTransparency = 0.88
highlight.OutlineTransparency = 0.30
highlight.Enabled = false
highlight.Parent = Workspace

local worldPin = playerGui:FindFirstChild("_Sala29WorldPin")
if worldPin then worldPin:Destroy() end
worldPin = Instance.new("BillboardGui")
worldPin.Name = "_Sala29WorldPin"
worldPin.Size = UDim2.fromOffset(36, 36)
worldPin.StudsOffset = Vector3.new(0, 1.8, 0)
worldPin.AlwaysOnTop = true
worldPin.LightInfluence = 0
worldPin.MaxDistance = 20
worldPin.ResetOnSpawn = false
worldPin.Enabled = false
worldPin.Parent = playerGui

local pinCard = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(26, 26),
	BackgroundColor3 = C.paper,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
	Rotation = 45,
}, worldPin)
corner(pinCard, 4)
local pinStroke = stroke(pinCard, C.penBlue, 1.8, 0.1)
local pinIconHost = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(18, 18),
	BackgroundTransparency = 1,
	Rotation = -45,
}, pinCard)
local pinScale = mk("UIScale", { Scale = 1 }, pinCard)
local pinIconType = nil

local function updateWorldIndicator(primaryPrompt)
	if not primaryPrompt or not primaryPrompt.Parent then
		highlight.Enabled = false
		highlight.Adornee = nil
		worldPin.Enabled = false
		worldPin.Adornee = nil
		return
	end
	local iType = resolveType(primaryPrompt)
	local meta = TYPE_META[iType] or TYPE_META.default
	local par = primaryPrompt.Parent
	local adorneeModel = par:FindFirstAncestorOfClass("Model")
	local targetObj = (adorneeModel and adorneeModel ~= Workspace and adorneeModel.Name ~= "Classroom") and adorneeModel or par

	highlight.FillColor = meta.accent
	highlight.OutlineColor = meta.accent
	highlight.Adornee = targetObj
	highlight.Enabled = true

	worldPin.Adornee = par:IsA("BasePart") and par or (par:IsA("Attachment") and par or nil)
	local offY = 1.65
	if iType == "bug" then offY = 1.05
	elseif iType == "extinguisher" then offY = 2.05
	elseif iType == "chalkboard" or iType == "smartboard" then offY = 2.4
	elseif iType == "power" or iType == "network" then offY = 1.45 end
	worldPin.StudsOffset = Vector3.new(0, offY, 0)
	pinStroke.Color = meta.accent
	if pinIconType ~= iType then
		pinIconType = iType
		pinIconHost:ClearAllChildren()
		drawIcon(pinIconHost, iType, meta.accent)
	end
	if not worldPin.Enabled then
		worldPin.Enabled = true
		pinScale.Scale = 0.65
		TweenService:Create(pinScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- ===== LOGIKA KOLEJNOŚCI I WYMAGAŃ KONTEKSTOWYCH =====
local KEY_ORDER = { E = 1, F = 2, X = 3, R = 4, C = 5, Z = 6 }

local function keyName(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Touch then return "TAP" end
	if inputType == Enum.ProximityPromptInputType.Gamepad then return prompt.GamepadKeyCode.Name:gsub("Button", "") end
	return prompt.KeyboardKeyCode.Name
end

-- Zwraca: (showCard, isLocked, hintText)
local function checkPromptState(prompt)
	if not prompt or not prompt.Parent then return false, false, nil end
	if prompt.Name == "ReturnChairPrompt" then
		local show = player:GetAttribute("CarryingItem") == "Chair"
			and player:GetAttribute("HeldChairDeskName") == prompt:GetAttribute("DeskName")
		return show, false, nil
	end
	if prompt:GetAttribute("RequiresLitLighter") == true then
		local carrying = player:GetAttribute("CarryingItem")
		local lit = player:GetAttribute("LighterLit") == true
		if carrying ~= "Lighter" then
			return true, true, "Wymaga zapalniczki"
		elseif not lit then
			return true, true, "Odpal zapalniczkę [R]"
		end
		return true, false, nil
	end
	local reqItem = prompt:GetAttribute("RequiresItem")
	if type(reqItem) == "string" and reqItem ~= "" then
		if player:GetAttribute("CarryingItem") ~= reqItem then
			return true, true, "Wymaga przedmiotu"
		end
	end
	return true, false, nil
end

local knownPrompts = {}
local cards = {}

local function resetCard(entry)
	if entry.holdTween then entry.holdTween:Cancel(); entry.holdTween = nil end
	entry.fill.Size = UDim2.fromScale(0, 1)
	entry.keyCap.BackgroundColor3 = entry.locked and Color3.fromRGB(216, 210, 198) or Color3.fromRGB(232, 226, 212)
	entry.keyText.TextColor3 = entry.locked and C.inkMuted or C.ink
	entry.keySt.Color = entry.locked and Color3.fromRGB(168, 160, 146) or Color3.fromRGB(138, 128, 108)
	entry.outline.Color = entry.locked and Color3.fromRGB(196, 186, 166) or entry.accent
	entry.outline.Transparency = entry.locked and 0.45 or 0.32
	entry.holding = false
end

local function shakeLocked(entry)
	if not entry or not entry.frame or not entry.frame.Parent then return end
	local sfx = game:GetService("SoundService"):FindFirstChild("SchoolSFX")
	local deny = sfx and sfx:FindFirstChild("PromptDeny")
	if deny then
		deny.TimePosition = 0
		pcall(function() deny:Play() end)
	end
	local orig = entry.outline.Color
	entry.outline.Color = C.penRed
	entry.outline.Transparency = 0
	TweenService:Create(entry.cScale, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Scale = 0.96 }):Play()
	task.delay(0.07, function()
		if entry.frame and entry.frame.Parent then
			TweenService:Create(entry.cScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	task.delay(0.28, function()
		if entry.frame and entry.frame.Parent then
			entry.outline.Color = orig
			entry.outline.Transparency = 0.45
		end
	end)
end

local function flashSuccess(entry)
	if not entry or not entry.frame or not entry.frame.Parent then return end
	entry.frame.BackgroundColor3 = Color3.fromRGB(224, 244, 228)
	entry.outline.Color = C.penGreen
	entry.outline.Transparency = 0
	TweenService:Create(entry.cScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 1.04 }):Play()
	task.delay(0.12, function()
		if entry.frame and entry.frame.Parent then
			TweenService:Create(entry.frame, TweenInfo.new(0.22), { BackgroundColor3 = entry.tint }):Play()
			TweenService:Create(entry.cScale, TweenInfo.new(0.18), { Scale = 1 }):Play()
		end
	end)
end

local function animateHold(prompt, entry)
	if entry.holding or not prompt or not prompt.Parent then return end
	if entry.locked then
		shakeLocked(entry)
		return
	end
	entry.holding = true
	entry.keyCap.BackgroundColor3 = entry.accent
	entry.keyText.TextColor3 = Color3.fromRGB(250, 248, 242)
	entry.keySt.Color = entry.accent
	entry.outline.Color = entry.accent
	entry.outline.Transparency = 0
	local d = prompt.HoldDuration
	if d > 0 then
		entry.fill.Size = UDim2.fromScale(0, 1)
		entry.holdTween = TweenService:Create(entry.fill, TweenInfo.new(d, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) })
		entry.holdTween:Play()
	else
		entry.fill.Size = UDim2.fromScale(1, 1)
	end
end

local function beginHold(prompt)
	local entry = cards[prompt]
	if not entry or entry.holding then return end
	if entry.locked then
		shakeLocked(entry)
		return
	end
	prompt:InputHoldBegin()
	animateHold(prompt, entry)
end

local function endHold(prompt)
	local entry = cards[prompt]
	if not entry or not entry.holding then return end
	prompt:InputHoldEnd()
	resetCard(entry)
end

local function destroyCard(prompt)
	local entry = cards[prompt]
	if not entry then return end
	endHold(prompt)
	for _, c in ipairs(entry.conns) do c:Disconnect() end
	if entry.frame then entry.frame:Destroy() end
	cards[prompt] = nil
end

local function applyCardLockVisual(entry, locked, lockHint, prompt)
	entry.locked = locked
	if locked then
		entry.frame.BackgroundTransparency = 0.22
		entry.objLbl.TextColor3 = C.inkMuted
		entry.actLbl.TextColor3 = C.inkSoft
		entry.actLbl.Text = (prompt.ActionText ~= "" and prompt.ActionText or "Użyj") .. "  •  " .. (lockHint or "Zablokowane")
		entry.stripe.BackgroundTransparency = 0.55
		entry.iconBox.BackgroundTransparency = 0.55
	else
		entry.frame.BackgroundTransparency = 0.04
		entry.objLbl.TextColor3 = entry.accent
		entry.actLbl.TextColor3 = C.ink
		entry.actLbl.Text = prompt.ActionText ~= "" and prompt.ActionText or "Użyj"
		entry.stripe.BackgroundTransparency = 0
		entry.iconBox.BackgroundTransparency = 0.10
	end
	if not entry.holding then resetCard(entry) end
end

local PL_UPPER_MAP = {
	["ą"] = "Ą", ["ć"] = "Ć", ["ę"] = "Ę", ["ł"] = "Ł",
	["ń"] = "Ń", ["ó"] = "Ó", ["ś"] = "Ś", ["ź"] = "Ź", ["ż"] = "Ż",
}
local function plUpper(s)
	s = string.upper(s)
	for lo, up in pairs(PL_UPPER_MAP) do
		s = s:gsub(lo, up)
	end
	return s
end

local function formatCardHeader(badgeText, objTitle)
	local b = plUpper(badgeText or "")
	local o = plUpper(objTitle or "")
	if o == "" then return b end
	if o:find(b, 1, true) then
		return o
	end
	return b .. "  •  " .. o
end

local function buildCard(prompt, inputType, orderIdx, locked, lockHint)
	local iType = resolveType(prompt)
	local meta = TYPE_META[iType] or TYPE_META.default
	local accent = meta.accent
	local badgeText = prompt:GetAttribute("InteractionBadge") or meta.badge
	local objTitle = prompt.ObjectText ~= "" and prompt.ObjectText or badgeText

	local card = mk("Frame", {
		Name = "PromptSlip_" .. prompt.Name,
		Size = UDim2.fromOffset(296, 48),
		LayoutOrder = orderIdx,
		BackgroundColor3 = meta.tint,
		BackgroundTransparency = locked and 0.22 or 0.04,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, stackWrap)
	corner(card, 3)
	local outline = stroke(card, accent, 1.3, locked and 0.45 or 0.32)

	-- Lewy pasek kategorii (spójny w całej Sali 29)
	local stripe = mk("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 4, 1, 0),
		BackgroundColor3 = accent,
		BackgroundTransparency = locked and 0.55 or 0,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, card)

	-- Subtelna ikonka kategorii w okrągłym badge'u
	local iconBox = mk("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, -1),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Color3.fromRGB(252, 249, 242),
		BackgroundTransparency = locked and 0.55 or 0.10,
		BorderSizePixel = 0,
	}, card)
	corner(iconBox, 4)
	stroke(iconBox, accent, 1.1, 0.45)
	drawIcon(iconBox, iType, accent)

	-- Teksty: etykieta kategorii + nazwa obiektu / akcja
	local objLbl = mk("TextLabel", {
		Position = UDim2.fromOffset(46, 6),
		Size = UDim2.new(1, -98, 0, 13),
		BackgroundTransparency = 1,
		Text = formatCardHeader(badgeText, objTitle),
		TextColor3 = locked and C.inkMuted or accent,
		Font = F.Stamp,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)
	local actLbl = mk("TextLabel", {
		Position = UDim2.fromOffset(46, 19),
		Size = UDim2.new(1, -98, 0, 21),
		BackgroundTransparency = 1,
		Text = locked and ((prompt.ActionText ~= "" and prompt.ActionText or "Użyj") .. "  •  " .. (lockHint or "Zablokowane"))
			or (prompt.ActionText ~= "" and prompt.ActionText or "Użyj"),
		TextColor3 = locked and C.inkSoft or C.ink,
		Font = F.BodyBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)

	-- Wypukły klawisz akcji po prawej stronie ([E] / [F] / [X])
	local keyCap = mk("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, -1),
		Size = UDim2.fromOffset(32, 30),
		BackgroundColor3 = locked and Color3.fromRGB(216, 210, 198) or Color3.fromRGB(232, 226, 212),
		BorderSizePixel = 0,
	}, card)
	corner(keyCap, 4)
	local keySt = stroke(keyCap, locked and Color3.fromRGB(168, 160, 146) or Color3.fromRGB(138, 128, 108), 1.4)
	local keyText = mk("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = keyName(prompt, inputType),
		TextColor3 = locked and C.inkMuted or C.ink,
		Font = F.Mono,
		TextSize = 14,
	}, keyCap)

	-- Pasek postępu przytrzymania na dolnej krawędzi
	local track = mk("Frame", {
		Position = UDim2.new(0, 4, 1, -4),
		Size = UDim2.new(1, -4, 0, 4),
		BackgroundColor3 = C.paperDark,
		BorderSizePixel = 0,
	}, card)
	local fill = mk("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
	}, track)

	local touchBtn = mk("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Visible = (inputType == Enum.ProximityPromptInputType.Touch),
		ZIndex = 6,
	}, card)

	local cScale = mk("UIScale", { Scale = 0.90 }, card)
	TweenService:Create(cScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local entry = {
		frame = card,
		cScale = cScale,
		stripe = stripe,
		iconBox = iconBox,
		keyCap = keyCap,
		keyText = keyText,
		keySt = keySt,
		outline = outline,
		objLbl = objLbl,
		actLbl = actLbl,
		fill = fill,
		touchBtn = touchBtn,
		accent = accent,
		tint = meta.tint,
		locked = locked,
		inputType = inputType,
		holding = false,
		holdTween = nil,
		conns = {},
	}

	table.insert(entry.conns, prompt.PromptButtonHoldBegan:Connect(function() animateHold(prompt, entry) end))
	table.insert(entry.conns, prompt.PromptButtonHoldEnded:Connect(function() resetCard(entry) end))
	table.insert(entry.conns, prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		local _, isL, hint = checkPromptState(prompt)
		applyCardLockVisual(entry, isL, hint, prompt)
	end))
	table.insert(entry.conns, prompt:GetPropertyChangedSignal("ObjectText"):Connect(function()
		local b = prompt:GetAttribute("InteractionBadge") or meta.badge
		local o = prompt.ObjectText ~= "" and string.upper(prompt.ObjectText) or b
		entry.objLbl.Text = formatCardHeader(b, o)
	end))
	table.insert(entry.conns, touchBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			beginHold(prompt)
		end
	end))
	table.insert(entry.conns, touchBtn.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
			endHold(prompt)
		end
	end))

	cards[prompt] = entry
end

local function syncStack()
	local allowed = gameStartedPrompt.Value and (player:GetAttribute("UsingDeskComputer") ~= true)
	if not allowed then
		for p in pairs(cards) do destroyCard(p) end
		updateWorldIndicator(nil)
		return
	end

	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local pPos = hrp and hrp.Position
	local bestByKey = {}
	local nearestOverall = nil
	local nearestDist = math.huge

	for prompt, inputType in pairs(knownPrompts) do
		local show, locked, lockHint = checkPromptState(prompt)
		if show and prompt and prompt.Parent then
			local dist = 999
			if pPos then
				local par = prompt.Parent
				if par:IsA("BasePart") then dist = (par.Position - pPos).Magnitude
				elseif par:IsA("Attachment") then dist = (par.WorldPosition - pPos).Magnitude end
			end
			local keyId = keyName(prompt, inputType)
			local cur = bestByKey[keyId]
			if not cur or dist < cur.dist then
				bestByKey[keyId] = { prompt = prompt, inputType = inputType, dist = dist, locked = locked, lockHint = lockHint }
			end
			if dist < nearestDist then
				nearestDist = dist
				nearestOverall = prompt
			end
		end
	end

	local visibleList = {}
	for _, item in pairs(bestByKey) do table.insert(visibleList, item) end
	table.sort(visibleList, function(a, b)
		local ka = KEY_ORDER[a.prompt.KeyboardKeyCode.Name] or 99
		local kb = KEY_ORDER[b.prompt.KeyboardKeyCode.Name] or 99
		if ka ~= kb then return ka < kb end
		return a.prompt.Name < b.prompt.Name
	end)

	local keepSet = {}
	for _, it in ipairs(visibleList) do keepSet[it.prompt] = true end
	for p in pairs(cards) do
		if not keepSet[p] then destroyCard(p) end
	end

	for idx, it in ipairs(visibleList) do
		local entry = cards[it.prompt]
		if not entry then
			buildCard(it.prompt, it.inputType, idx, it.locked, it.lockHint)
		else
			entry.frame.LayoutOrder = idx
			entry.keyText.Text = keyName(it.prompt, it.inputType)
			entry.touchBtn.Visible = (it.inputType == Enum.ProximityPromptInputType.Touch)
			applyCardLockVisual(entry, it.locked, it.lockHint, it.prompt)
		end
	end

	updateWorldIndicator(nearestOverall)
end

gameStartedPrompt:GetPropertyChangedSignal("Value"):Connect(syncStack)
player:GetAttributeChangedSignal("UsingDeskComputer"):Connect(syncStack)
player:GetAttributeChangedSignal("CarryingItem"):Connect(syncStack)
player:GetAttributeChangedSignal("HeldChairDeskName"):Connect(syncStack)
player:GetAttributeChangedSignal("LighterLit"):Connect(syncStack)

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if not prompt or not prompt.Parent then return end
	prompt.Style = Enum.ProximityPromptStyle.Custom
	knownPrompts[prompt] = inputType
	syncStack()
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	knownPrompts[prompt] = nil
	destroyCard(prompt)
	syncStack()
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local entry = cards[prompt]
	if entry then flashSuccess(entry) end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	for prompt, entry in pairs(cards) do
		if prompt and prompt.Parent and not entry.touchBtn.Visible then
			if input.KeyCode == prompt.KeyboardKeyCode or input.KeyCode == prompt.GamepadKeyCode then
				beginHold(prompt)
				return
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	for prompt, entry in pairs(cards) do
		if prompt and prompt.Parent and not entry.touchBtn.Visible then
			if input.KeyCode == prompt.KeyboardKeyCode or input.KeyCode == prompt.GamepadKeyCode then
				endHold(prompt)
			end
		end
	end
end)
