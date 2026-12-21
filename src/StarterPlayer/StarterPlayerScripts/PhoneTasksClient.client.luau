local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gameState = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gameState:WaitForChild("GameStarted")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local phoneChatRemote = remotes:WaitForChild("PhoneChat")
local phoneActionRemote = remotes:WaitForChild("PhoneAction")
local taskUpdateRemote = remotes:WaitForChild("TaskUpdate")
local fatigueUpdateRemote = remotes:WaitForChild("FatigueUpdate")
local shoutRemote = remotes:WaitForChild("ShoutAction")

-- Disable Roblox's default Backpack hotbar so our unified school-themed slot dock replaces it cleanly
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then break end
		task.wait(0.25)
	end
end)

local function corner(p, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = p
	return c
end

local function stroke(p, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(71, 85, 105)
	s.Thickness = th or 1
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

local function make(cls, props, parent)
	local inst = Instance.new(cls)
	if cls == "TextBox" then
		inst.Text = ""
	end
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function clearChildren(parent, keepLayout)
	for _, ch in ipairs(parent:GetChildren()) do
		if not keepLayout or (not ch:IsA("UIListLayout") and not ch:IsA("UIGridLayout") and not ch:IsA("UIPadding")) then
			ch:Destroy()
		end
	end
end

-- Remove any old versions
for _, name in ipairs({ "LobbyUI", "FatigueHUD", "StaminaHUD", "TasksHUD", "SchoolDockHUD", "PhoneUI" }) do
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
end

-- =========================================================================
-- (Uses existing ClassMenuClient lobby/menu)

-- =========================================================================
-- 2. UNIFIED SCHOOL BOTTOM DOCK (Stamina + Zmęczenie + Assigned PC + Slots)
-- =========================================================================
local dockGui = make("ScreenGui", {
	Name = "SchoolDockHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 15,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}, playerGui)

local dock = make("Frame", {
	Name = "DockPanel",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(548, 122),
	BackgroundColor3 = Color3.fromRGB(241, 235, 222),
	BackgroundTransparency = 0.03,
	ZIndex = 2,
}, dockGui)
corner(dock, 2)
stroke(dock, Color3.fromRGB(168, 152, 122), 1.5)
-- Cienka drewniana listwa / linijka u góry paska
make("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.fromRGB(98, 68, 44), BorderSizePixel = 0, ZIndex = 4 }, dock)

-- Top row: Assigned Desk Tag + Kondycja + Nuda
local barsRow = make("Frame", {
	Position = UDim2.fromOffset(12, 10),
	Size = UDim2.new(1, -24, 0, 40),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, dock)

-- Etykieta ławki (tabliczka kredowa)
local deskBadge = make("Frame", {
	Size = UDim2.fromOffset(102, 40),
	BackgroundColor3 = Color3.fromRGB(30, 48, 38),
	ZIndex = 3,
}, barsRow)
corner(deskBadge, 2)
stroke(deskBadge, Color3.fromRGB(98, 68, 44), 1.5)
local deskBadgeTitle = make("TextLabel", {
	Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 11), BackgroundTransparency = 1,
	Text = "ŁAWKA", TextColor3 = Color3.fromRGB(204, 214, 198), Font = Enum.Font.SpecialElite, TextSize = 10, ZIndex = 4,
}, deskBadge)
local deskBadgeNum = make("TextLabel", {
	Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
	Text = "#--", TextColor3 = Color3.fromRGB(242, 238, 224), Font = Enum.Font.Code, TextSize = 18, ZIndex = 4,
}, deskBadge)

local function updateAssignedDeskBadge()
	local n = player:GetAttribute("AssignedDeskNumber")
	if type(n) == "number" then
		deskBadgeNum.Text = string.format("#%02d", n)
	else
		deskBadgeNum.Text = "#--"
	end
end
player:GetAttributeChangedSignal("AssignedDeskNumber"):Connect(updateAssignedDeskBadge)
updateAssignedDeskBadge()

-- Pasek kondycji (Stamina)
local stWrap = make("Frame", {
	Position = UDim2.fromOffset(116, 0),
	Size = UDim2.fromOffset(198, 40),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, barsRow)
local stLabel = make("TextLabel", {
	Size = UDim2.new(0.72, 0, 0, 13), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Text = "KONDYCJA [SHIFT]", TextColor3 = Color3.fromRGB(36, 44, 54), Font = Enum.Font.SpecialElite, TextSize = 10, ZIndex = 4,
}, stWrap)
local stPct = make("TextLabel", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.28, 0, 0, 13), BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "100%", TextColor3 = Color3.fromRGB(24, 62, 118), Font = Enum.Font.Code, TextSize = 12, ZIndex = 4,
}, stWrap)
local stBg = make("Frame", {
	Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 17),
	BackgroundColor3 = Color3.fromRGB(218, 208, 188), BorderSizePixel = 0, ZIndex = 3,
}, stWrap)
corner(stBg, 2)
stroke(stBg, Color3.fromRGB(168, 152, 122), 1)
local stFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(34, 76, 136), BorderSizePixel = 0, ZIndex = 4 }, stBg)
corner(stFill, 2)

-- Pasek nudy (Borebar: 100% -> 0% = śmierć z nudy!)
local fatWrap = make("Frame", {
	Position = UDim2.fromOffset(326, 0),
	Size = UDim2.fromOffset(198, 40),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, barsRow)
make("TextLabel", {
	Size = UDim2.new(0.72, 0, 0, 13), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	Text = "NUDA (BOREBAR)", TextColor3 = Color3.fromRGB(36, 44, 54), Font = Enum.Font.SpecialElite, TextSize = 10, ZIndex = 4,
}, fatWrap)
local fatPct = make("TextLabel", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.28, 0, 0, 13), BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "100%", TextColor3 = Color3.fromRGB(34, 96, 54), Font = Enum.Font.Code, TextSize = 12, ZIndex = 4,
}, fatWrap)
local fatBg = make("Frame", {
	Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 17),
	BackgroundColor3 = Color3.fromRGB(218, 208, 188), BorderSizePixel = 0, ZIndex = 3,
}, fatWrap)
corner(fatBg, 2)
stroke(fatBg, Color3.fromRGB(168, 152, 122), 1)
local fatFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(44, 108, 64), BorderSizePixel = 0, ZIndex = 4 }, fatBg)
corner(fatFill, 2)

fatigueUpdateRemote.OnClientEvent:Connect(function(val)
	local v = math.clamp(tonumber(val) or 100, 0, 100)
	fatPct.Text = v .. "%"
	fatFill.Size = UDim2.fromScale(v / 100, 1)
	if v > 50 then
		fatFill.BackgroundColor3 = Color3.fromRGB(44, 108, 64)
		fatPct.TextColor3 = Color3.fromRGB(44, 108, 64)
	elseif v > 20 then
		fatFill.BackgroundColor3 = Color3.fromRGB(164, 104, 28)
		fatPct.TextColor3 = Color3.fromRGB(164, 104, 28)
	else
		fatFill.BackgroundColor3 = Color3.fromRGB(174, 36, 36)
		fatPct.TextColor3 = Color3.fromRGB(174, 36, 36)
	end
end)

-- Bottom row: Custom School Hotbar Slots (Slot 1 = Telefon, plus any other tools)
local slotsRow = make("Frame", {
	Position = UDim2.fromOffset(12, 56),
	Size = UDim2.new(1, -24, 0, 58),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, dock)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, slotsRow)

local slotTools = {}

local function toggleEquipTool(tool)
	if not tool or not tool.Parent then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if tool.Parent == char then
		hum:UnequipTools()
	else
		hum:EquipTool(tool)
	end
end

local function drawSlotIcon(slotBtn, toolName, equipped)
	local fg = equipped and Color3.fromRGB(238, 234, 220) or Color3.fromRGB(26, 33, 42)
	local fgSub = equipped and Color3.fromRGB(186, 180, 162) or Color3.fromRGB(78, 86, 94)
	if toolName == "Telefon" then
		local ph = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(14, 22),
			BackgroundColor3 = Color3.fromRGB(14, 48, 72), ZIndex = 5,
		}, slotBtn)
		corner(ph, 3)
		stroke(ph, equipped and Color3.fromRGB(238, 234, 220) or Color3.fromRGB(56, 189, 248), 1.2)
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(2, 2), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 6 }, ph)
		make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(5, 2), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 6 }, ph)
	elseif toolName == "Krzesło" then
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(20, 22), BackgroundTransparency = 1, ZIndex = 5 }, slotBtn)
		make("Frame", { Position = UDim2.fromOffset(3, 2), Size = UDim2.fromOffset(3, 12), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
		make("Frame", { Position = UDim2.fromOffset(3, 11), Size = UDim2.fromOffset(14, 3), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
		make("Frame", { Position = UDim2.fromOffset(3, 14), Size = UDim2.fromOffset(2, 7), BackgroundColor3 = fgSub, BorderSizePixel = 0, ZIndex = 5 }, g)
		make("Frame", { Position = UDim2.fromOffset(15, 14), Size = UDim2.fromOffset(2, 7), BackgroundColor3 = fgSub, BorderSizePixel = 0, ZIndex = 5 }, g)
	elseif toolName == "Gaśnica" then
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(18, 23), BackgroundTransparency = 1, ZIndex = 5 }, slotBtn)
		local cyl = make("Frame", { Position = UDim2.fromOffset(5, 6), Size = UDim2.fromOffset(9, 16), BackgroundColor3 = Color3.fromRGB(204, 38, 38), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(cyl, 3)
		make("Frame", { Position = UDim2.fromOffset(7, 3), Size = UDim2.fromOffset(5, 3), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
		make("Frame", { Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(5, 2), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
	elseif toolName == "Doniczka" then
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(20, 23), BackgroundTransparency = 1, ZIndex = 5 }, slotBtn)
		local fl = make("Frame", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(8, 7), BackgroundColor3 = Color3.fromRGB(232, 72, 118), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(fl, 4)
		make("Frame", { Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(2, 6), BackgroundColor3 = Color3.fromRGB(58, 128, 68), BorderSizePixel = 0, ZIndex = 5 }, g)
		local pot = make("Frame", { Position = UDim2.fromOffset(4, 13), Size = UDim2.fromOffset(12, 9), BackgroundColor3 = Color3.fromRGB(168, 86, 52), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(pot, 2)
	elseif toolName == "Zapalniczka" then
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(18, 23), BackgroundTransparency = 1, ZIndex = 5 }, slotBtn)
		local fl = make("Frame", { Position = UDim2.fromOffset(7, 2), Size = UDim2.fromOffset(5, 6), BackgroundColor3 = Color3.fromRGB(245, 158, 11), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(fl, 3)
		make("Frame", { Position = UDim2.fromOffset(5, 8), Size = UDim2.fromOffset(8, 3), BackgroundColor3 = Color3.fromRGB(200, 206, 214), BorderSizePixel = 0, ZIndex = 5 }, g)
		local bd = make("Frame", { Position = UDim2.fromOffset(5, 11), Size = UDim2.fromOffset(8, 11), BackgroundColor3 = Color3.fromRGB(196, 36, 36), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(bd, 2)
	elseif toolName == "Spalony Robak" then
		local g = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromOffset(20, 18), BackgroundTransparency = 1, ZIndex = 5 }, slotBtn)
		local bd = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(12, 8), BackgroundColor3 = Color3.fromRGB(82, 58, 44), BorderSizePixel = 0, ZIndex = 5 }, g)
		corner(bd, 4)
		for _, ox in ipairs({ -7, 7 }) do
			make("Frame", { Position = UDim2.new(0.5, ox - 1, 0.5, -2), Size = UDim2.fromOffset(3, 2), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
			make("Frame", { Position = UDim2.new(0.5, ox - 1, 0.5, 2), Size = UDim2.fromOffset(3, 2), BackgroundColor3 = fg, BorderSizePixel = 0, ZIndex = 5 }, g)
		end
	end
end

local function refreshSlots()
	clearChildren(slotsRow, true)
	slotTools = {}

	local char = player.Character
	local bp = player:FindFirstChildOfClass("Backpack")
	local seen = {}

	local function collect(container)
		if not container then return end
		for _, ch in ipairs(container:GetChildren()) do
			if ch:IsA("Tool") and not seen[ch] then
				seen[ch] = true
				table.insert(slotTools, ch)
			end
		end
	end
	collect(char)
	collect(bp)

	table.sort(slotTools, function(a, b)
		if a.Name == "Telefon" and b.Name ~= "Telefon" then return true end
		if b.Name == "Telefon" and a.Name ~= "Telefon" then return false end
		return a.Name < b.Name
	end)

	local maxSlots = math.max(5, #slotTools)
	for i = 1, maxSlots do
		local tool = slotTools[i]
		local equipped = (tool ~= nil and char ~= nil and tool.Parent == char)
		local slotBtn = make("TextButton", {
			Size = UDim2.fromOffset(92, 54),
			BackgroundColor3 = equipped and Color3.fromRGB(30, 48, 38) or Color3.fromRGB(228, 219, 200),
			BackgroundTransparency = tool and 0 or 0.35,
			AutoButtonColor = false,
			Text = "",
			ZIndex = 4,
		}, slotsRow)
		corner(slotBtn, 2)
		stroke(slotBtn, equipped and Color3.fromRGB(174, 36, 36) or Color3.fromRGB(168, 152, 122), equipped and 1.8 or 1, tool and 0 or 0.35)

		if equipped then
			make("Frame", {
				Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 3),
				BackgroundColor3 = Color3.fromRGB(174, 36, 36), BorderSizePixel = 0, ZIndex = 6,
			}, slotBtn)
		end

		make("TextLabel", {
			Position = UDim2.fromOffset(5, 2), Size = UDim2.fromOffset(14, 12), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left, Text = tostring(i),
			TextColor3 = equipped and Color3.fromRGB(238, 234, 220) or Color3.fromRGB(118, 124, 128),
			Font = Enum.Font.Code, TextSize = 11, ZIndex = 5,
		}, slotBtn)

		if tool then
			drawSlotIcon(slotBtn, tool.Name, equipped)
			make("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -6, 0, 13),
				BackgroundTransparency = 1, Text = tool.Name,
				TextColor3 = equipped and Color3.fromRGB(238, 234, 220) or Color3.fromRGB(26, 33, 42),
				Font = Enum.Font.SourceSansBold, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5,
			}, slotBtn)
			slotBtn.Activated:Connect(function()
				toggleEquipTool(tool)
			end)
		end
	end
end

-- Number keybinds 1..9 for custom school hotbar
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not gameStarted.Value then return end
	if player:GetAttribute("UsingDeskComputer") == true then return end
	local num = nil
	if input.KeyCode == Enum.KeyCode.One then num = 1
	elseif input.KeyCode == Enum.KeyCode.Two then num = 2
	elseif input.KeyCode == Enum.KeyCode.Three then num = 3
	elseif input.KeyCode == Enum.KeyCode.Four then num = 4
	elseif input.KeyCode == Enum.KeyCode.Five then num = 5 end
	if num and slotTools[num] then
		toggleEquipTool(slotTools[num])
	end
end)

-- =========================================================================
-- 3. ZADANIA (Wydarta kartka z zeszytu w linię, taśma malarska, pismo ręczne)
-- =========================================================================
local tasksGui = make("ScreenGui", {
	Name = "TasksHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 14,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}, playerGui)

local noteCard = make("Frame", {
	Name = "NotebookCard",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -26, 1, -22),
	Size = UDim2.fromOffset(356, 232),
	Rotation = -1.2,
	BackgroundColor3 = Color3.fromRGB(241, 235, 222),
	BorderSizePixel = 0,
	ZIndex = 2,
}, tasksGui)
corner(noteCard, 2)
stroke(noteCard, Color3.fromRGB(184, 168, 138), 1.3)

-- Pasek taśmy malarskiej u góry
local nTape = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(64, 15),
	Rotation = 2.5, BackgroundColor3 = Color3.fromRGB(228, 218, 186), BackgroundTransparency = 0.22, BorderSizePixel = 0, ZIndex = 8,
}, noteCard)
stroke(nTape, Color3.fromRGB(178, 164, 132), 1, 0.55)

-- Czerwony margines + niebieskie linie zeszytu
make("Frame", { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.fromRGB(198, 92, 86), BackgroundTransparency = 0.42, BorderSizePixel = 0, ZIndex = 3 }, noteCard)
for i = 0, 6 do
	make("Frame", { Position = UDim2.fromOffset(0, 42 + i * 28), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(178, 198, 214), BackgroundTransparency = 0.38, BorderSizePixel = 0, ZIndex = 3 }, noteCard)
end

make("TextLabel", {
	Position = UDim2.fromOffset(38, 12), Size = UDim2.new(1, -48, 0, 22), BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "LISTA RZECZY DO ZROBIENIA",
	TextColor3 = Color3.fromRGB(164, 28, 28), Font = Enum.Font.SpecialElite, TextSize = 14, ZIndex = 5,
}, noteCard)

local tasksList = make("Frame", { Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -20, 1, -50), BackgroundTransparency = 1, ZIndex = 4 }, noteCard)
make("UIListLayout", { Padding = UDim.new(0, 6) }, tasksList)

local function renderTasks(tasks, cooldownSec)
	clearChildren(tasksList, true)
	if cooldownSec and cooldownSec > 0 then
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 104), BackgroundTransparency = 1, TextWrapped = true,
			Text = string.format("Wszystko odhaczone!\n\nKolejne pomysły za: %ds", cooldownSec),
			TextColor3 = Color3.fromRGB(44, 108, 64), Font = Enum.Font.PatrickHand, TextSize = 20, ZIndex = 5,
		}, tasksList)
		return
	end
	if type(tasks) ~= "table" then return end
	for _, t in ipairs(tasks) do
		local inkCol = (t.tier == "high") and Color3.fromRGB(174, 36, 36) or ((t.tier == "medium") and Color3.fromRGB(164, 104, 28) or Color3.fromRGB(44, 108, 64))
		local row = make("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, ZIndex = 5 }, tasksList)
		make("TextLabel", {
			Position = UDim2.fromOffset(2, 6), Size = UDim2.fromOffset(20, 24), BackgroundTransparency = 1,
			Text = t.done and "✓" or "○",
			TextColor3 = t.done and Color3.fromRGB(174, 36, 36) or inkCol,
			Font = Enum.Font.PatrickHand, TextSize = 22, ZIndex = 6,
		}, row)
		local cleanTitle = string.gsub(tostring(t.title), "^%[.-%]%s*", "")
		local tagWord = (t.tier == "high") and "+50%  •  duże" or ((t.tier == "medium") and "+25%  •  średnie" or "+12%  •  małe")
		make("TextLabel", {
			Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -32, 0, 36), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
			Text = cleanTitle,
			TextColor3 = t.done and Color3.fromRGB(118, 122, 126) or Color3.fromRGB(18, 22, 28),
			Font = Enum.Font.PatrickHand, TextSize = 19, ZIndex = 6,
		}, row)
		make("TextLabel", {
			Position = UDim2.fromOffset(30, 36), Size = UDim2.new(1, -32, 0, 15), BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = t.done and "zrobione" or tagWord,
			TextColor3 = t.done and Color3.fromRGB(174, 36, 36) or inkCol,
			Font = Enum.Font.SpecialElite, TextSize = 11, ZIndex = 6,
		}, row)
		if t.done then
			make("Frame", { Position = UDim2.fromOffset(26, 15), Size = UDim2.new(1, -34, 0, 2), BackgroundColor3 = Color3.fromRGB(174, 36, 36), Rotation = -1, BorderSizePixel = 0, ZIndex = 7 }, row)
		end
	end
end

taskUpdateRemote.OnClientEvent:Connect(renderTasks)

-- Shout hotkey (G)
-- Preload ShoutAudio locally via modern Roblox Audio API (AudioPlayer -> Wire -> AudioDeviceOutput)
local localShoutPlayer = Instance.new("AudioPlayer")
localShoutPlayer.Name = "LocalShoutPlayer"
localShoutPlayer.Asset = "rbxassetid://117022789568634"
localShoutPlayer.Volume = 1.5
localShoutPlayer.Looping = false
localShoutPlayer.Parent = playerGui

local localAudioOutput = Instance.new("AudioDeviceOutput")
localAudioOutput.Name = "LocalShoutOutput"
localAudioOutput.Parent = playerGui

local localShoutWire = Instance.new("Wire")
localShoutWire.Name = "LocalShoutWire"
localShoutWire.SourceInstance = localShoutPlayer
localShoutWire.TargetInstance = localAudioOutput
localShoutWire.Parent = localShoutPlayer

local function playShoutAudio(shouter)
	local saTemplate = ReplicatedStorage:FindFirstChild("GameAudio")
		and ReplicatedStorage.GameAudio:FindFirstChild("Sounds")
		and ReplicatedStorage.GameAudio.Sounds:FindFirstChild("ShoutAudio")
	local asset = (saTemplate and saTemplate:IsA("AudioPlayer") and saTemplate.Asset ~= "") and saTemplate.Asset or "rbxassetid://117022789568634"

	if shouter == player then
		-- Clear 2D playback directly to player's speakers/headphones
		if localShoutPlayer.Asset ~= asset then
			localShoutPlayer.Asset = asset
		end
		localShoutPlayer.TimePosition = 0
		localShoutPlayer:Play()
	else
		-- 3D positional playback from the other player's head
		local char = shouter and shouter.Character
		local head = char and char:FindFirstChild("Head")
		if not head then return end

		local emitter = head:FindFirstChild("ShoutEmitter")
		if not emitter then
			emitter = Instance.new("AudioEmitter")
			emitter.Name = "ShoutEmitter"
			emitter.Parent = head
		end
		local ap = head:FindFirstChild("ShoutPlayer")
		if not ap then
			ap = Instance.new("AudioPlayer")
			ap.Name = "ShoutPlayer"
			ap.Volume = 1.5
			ap.Looping = false
			ap.Parent = head
		end
		local w = emitter:FindFirstChild("ShoutWire")
		if not w then
			w = Instance.new("Wire")
			w.Name = "ShoutWire"
			w.Parent = emitter
		end
		ap.Asset = asset
		w.SourceInstance = ap
		w.TargetInstance = emitter
		ap.TimePosition = 0
		ap:Play()
	end
end

shoutRemote.OnClientEvent:Connect(function(shouter)
	playShoutAudio(shouter)
end)

-- Charge-Shout [G] jest teraz obsługiwany w ClassroomGameplayClient (przytrzymanie G: 0% -> 100%)

-- =========================================================================
-- 4. TELEFON UI (Slot 1 tool: Kontakty + mesunger — GUARANTEED VISIBLE APPS)
-- =========================================================================
local phoneGui = make("ScreenGui", {
	Name = "PhoneUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 30,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}, playerGui)

make("TextButton", {
	Name = "PhoneModalUnlock", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Text = "", Modal = true, AutoButtonColor = false, ZIndex = 1,
}, phoneGui)

-- =========================================================================
-- 4. TELEFON MOTOROLA UI (Hello UI / Moto G — punch-hole, okrągły zegar Moto)
-- =========================================================================
local phoneFrame = make("Frame", {
	Name = "Smartphone",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 24, 0.48, 0),
	Size = UDim2.fromOffset(308, 578),
	BackgroundColor3 = Color3.fromRGB(14, 16, 20),
	ZIndex = 2,
}, phoneGui)
corner(phoneFrame, 28)
stroke(phoneFrame, Color3.fromRGB(76, 84, 96), 2.2)

-- Boczne przyciski Motoroli (głośność + zasilanie po prawej krawędzi)
local volUp = make("Frame", { Position = UDim2.new(1, 1, 0, 128), Size = UDim2.fromOffset(3, 46), BackgroundColor3 = Color3.fromRGB(70, 78, 90), BorderSizePixel = 0, ZIndex = 2 }, phoneFrame)
corner(volUp, 2)
local volDn = make("Frame", { Position = UDim2.new(1, 1, 0, 180), Size = UDim2.fromOffset(3, 46), BackgroundColor3 = Color3.fromRGB(70, 78, 90), BorderSizePixel = 0, ZIndex = 2 }, phoneFrame)
corner(volDn, 2)
local pwrSide = make("Frame", { Position = UDim2.new(1, 1, 0, 248), Size = UDim2.fromOffset(3, 34), BackgroundColor3 = Color3.fromRGB(96, 106, 120), BorderSizePixel = 0, ZIndex = 2 }, phoneFrame)
corner(pwrSide, 2)

-- Dolny napis "motorola" na brodzie obudowy
make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(120, 14),
	BackgroundTransparency = 1, Text = "motorola", TextColor3 = Color3.fromRGB(130, 140, 155),
	Font = Enum.Font.GothamMedium, TextSize = 10, ZIndex = 6,
}, phoneFrame)

local pScreen = make("Frame", {
	Name = "Screen",
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -24),
	BackgroundColor3 = Color3.new(1, 1, 1),
	ClipsDescendants = true,
	ZIndex = 3,
}, phoneFrame)
corner(pScreen, 22)
make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 28, 52)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14, 58, 86)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 18, 30)),
	}),
	Rotation = 145,
}, pScreen)

-- Charakterystyczny centralny punch-hole aparat Motoroli
local punchHole = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 9), Size = UDim2.fromOffset(14, 14),
	BackgroundColor3 = Color3.fromRGB(6, 8, 12), BorderSizePixel = 0, ZIndex = 22,
}, pScreen)
corner(punchHole, 7)
stroke(punchHole, Color3.fromRGB(36, 48, 66), 1)
local lensGlint = make("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = Color3.fromRGB(48, 92, 148), BorderSizePixel = 0, ZIndex = 23 }, punchHole)
corner(lensGlint, 2)

local pClock = make("TextLabel", {
	Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(56, 16), BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "12:00", TextColor3 = Color3.fromRGB(240, 245, 250),
	Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 15,
}, pScreen)

make("TextLabel", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 8), Size = UDim2.fromOffset(76, 16), BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Right, Text = "5G  •  84%", TextColor3 = Color3.fromRGB(215, 228, 240),
	Font = Enum.Font.Code, TextSize = 10, ZIndex = 15,
}, pScreen)

local pBody = make("Frame", {
	Name = "Body",
	Position = UDim2.fromOffset(0, 30),
	Size = UDim2.new(1, 0, 1, -56),
	BackgroundTransparency = 1,
	ZIndex = 10,
}, pScreen)

local homeBar = make("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(110, 18),
	BackgroundTransparency = 1, Text = "", ZIndex = 20,
}, pScreen)
local pill = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(96, 4), BackgroundColor3 = Color3.fromRGB(230, 238, 246), BackgroundTransparency = 0.15, ZIndex = 21 }, homeBar)
corner(pill, 2)

local function makePhotoSnapshot(photoCFrame, photoFov, isLive)
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local captureCFrame = typeof(photoCFrame) == "CFrame" and photoCFrame or cam.CFrame
	local captureFov = math.clamp(tonumber(photoFov) or cam.FieldOfView, 32, 100)
	local view = Instance.new("ViewportFrame")
	view.Name = "PhotoSnapshot"
	view.BackgroundColor3 = Color3.fromRGB(168, 198, 224)
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(215, 220, 228)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(-1, -1.5, -0.5)
	local world = Instance.new("WorldModel")
	world.Parent = view

	local count = 0
	local maxParts = isLive and 2600 or 2000
	local maxDist = isLive and 95 or 140
	local tanHalf = math.tan(math.rad(captureFov / 2))
	local seen = {}

	local function tryClone(obj)
		if count >= maxParts or seen[obj] then return end
		if obj:IsA("BasePart") and obj.Archivable and obj.Transparency < 0.95 and obj.Size.Magnitude < 1500 then
			local shouldInclude = false
			-- Always include large room structure (floors, walls, ceiling)
			if obj.Size.Magnitude >= 18 then
				shouldInclude = true
			else
				local dist = (obj.Position - captureCFrame.Position).Magnitude
				if dist <= maxDist then
					if isLive then
						shouldInclude = true
					else
						local rel = captureCFrame:PointToObjectSpace(obj.Position)
						local limit = math.max(16, math.abs(rel.Z) * tanHalf * 2.1)
						if rel.Z < 2 and math.abs(rel.X) < limit and math.abs(rel.Y) < limit then
							shouldInclude = true
						end
					end
				end
			end

			if shouldInclude then
				seen[obj] = true
				local ok, copy = pcall(function() return obj:Clone() end)
				if ok and copy then
					copy.Anchored = true
					copy.CanCollide = false
					copy.Parent = world
					count += 1
				end
			end
		end
	end

	-- Priority 1: Teacher NPC & players
	local npc = workspace:FindFirstChild("NauczycielR6")
	if npc then
		for _, obj in ipairs(npc:GetDescendants()) do tryClone(obj) end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			for _, obj in ipairs(p.Character:GetDescendants()) do tryClone(obj) end
		end
	end

	-- Priority 2: Structural parts & Classroom
	local cl = workspace:FindFirstChild("Classroom")
	if cl then
		-- First pass: larger parts (walls, floor, ceiling, desks, boards) so room never disappears
		for _, obj in ipairs(cl:GetDescendants()) do
			if count >= maxParts then break end
			if obj:IsA("BasePart") and obj.Size.Magnitude >= 3 then
				tryClone(obj)
			end
		end
		-- Second pass: smaller details (props, keyboards, mice, etc.)
		for _, obj in ipairs(cl:GetDescendants()) do
			if count >= maxParts then break end
			tryClone(obj)
		end
	end

	-- Priority 3: Any remaining workspace objects
	if count < maxParts then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if count >= maxParts then break end
			tryClone(obj)
		end
	end

	local snap = Instance.new("Camera")
	snap.CFrame = captureCFrame
	snap.FieldOfView = captureFov
	snap.Parent = view
	view.CurrentCamera = snap
	return view
end

local gangbengMsgs = {}
local dmMsgs = {}
local savedPhotos = {} -- { cframe, fov, filter, label, timeStr }
local selectedPhotoIdx = nil
local galleryPickTarget = nil
local cameraZoom = 1.0 -- 0.7 | 1.0 | 2.0
local activeViewfinderCam = nil
local activeViewfinderLabel = nil
local activeViewfinderReticle = nil
local activeChat = nil
local currentPhoneView = "home"
local renderPhone

phoneChatRemote.OnClientEvent:Connect(function(channel, senderId, senderName, text, peerId, photoCFrame, photoFov)
	local entry = { senderId = senderId, senderName = senderName, text = text, photoCFrame = photoCFrame, photoFov = photoFov }
	if channel == "gangbeng" then
		table.insert(gangbengMsgs, entry)
	elseif channel == "dm" and peerId then
		dmMsgs[peerId] = dmMsgs[peerId] or {}
		table.insert(dmMsgs[peerId], entry)
	end
	if phoneGui.Enabled and currentPhoneView == "mesunger" then
		renderPhone()
	end
end)

local function openCallScreen(name, greeting, accentColor, options, autoCompleteAction)
	currentPhoneView = "call"
	clearChildren(pBody, false)
	local panel = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 20, 32), ZIndex = 11 }, pBody)

	local circle = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = accentColor, ZIndex = 12 }, panel)
	corner(circle, 28)
	stroke(circle, Color3.fromRGB(186, 230, 253), 1.5, 0.45)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.sub(name, 1, 1), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 24, ZIndex = 13 }, circle)
	make("TextLabel", { Position = UDim2.new(0, 10, 0, 74), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1, Text = name, TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 12 }, panel)

	local statusLbl = make("TextLabel", {
		Position = UDim2.new(0, 12, 0, 100), Size = UDim2.new(1, -24, 0, 62),
		BackgroundColor3 = Color3.fromRGB(18, 34, 52), Text = "Łączenie...",
		TextColor3 = Color3.fromRGB(165, 190, 212), Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, ZIndex = 12,
	}, panel)
	corner(statusLbl, 14)
	stroke(statusLbl, Color3.fromRGB(48, 82, 112), 1, 0.35)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, statusLbl)

	local choicesBox = make("Frame", {
		Position = UDim2.new(0, 12, 0, 170), Size = UDim2.new(1, -24, 0, 232),
		BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 12,
	}, panel)
	make("UIListLayout", { Padding = UDim.new(0, 6) }, choicesBox)

	local hangBtn = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(132, 36),
		BackgroundColor3 = Color3.fromRGB(204, 34, 42), Text = "Rozłącz", TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 13,
	}, panel)
	corner(hangBtn, 18)
	hangBtn.Activated:Connect(function() currentPhoneView = "contacts" renderPhone() end)

	task.delay(0.85, function()
		if currentPhoneView ~= "call" or not statusLbl.Parent then return end
		statusLbl.Text = greeting
		statusLbl.TextColor3 = Color3.fromRGB(240, 246, 252)
		choicesBox.Visible = true

		for _, opt in ipairs(options or {}) do
			local btn = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 36),
				BackgroundColor3 = Color3.fromRGB(18, 34, 52),
				Text = opt.text,
				TextColor3 = Color3.fromRGB(235, 244, 252),
				Font = Enum.Font.GothamSemibold,
				TextSize = 11,
				TextWrapped = true,
				ZIndex = 13,
			}, choicesBox)
			corner(btn, 12)
			stroke(btn, Color3.fromRGB(56, 189, 248), 1, 0.45)
			make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, btn)
			btn.Activated:Connect(function()
				choicesBox.Visible = false
				statusLbl.Text = opt.reply
				statusLbl.TextColor3 = Color3.fromRGB(110, 231, 183)
				if autoCompleteAction then
					phoneActionRemote:FireServer("call", autoCompleteAction)
				end
			end)
		end
	end)
end

renderPhone = function()
	activeViewfinderCam = nil
	activeViewfinderLabel = nil
	activeViewfinderReticle = nil
	clearChildren(pBody, false)

	if currentPhoneView == "home" then
		-- Kultowy okrągły widżet zegara + pogody Motoroli (Hello UI / Moto Widget)
		local motoRing = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(162, 162),
			BackgroundColor3 = Color3.fromRGB(12, 28, 46), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 11,
		}, pBody)
		corner(motoRing, 81)
		stroke(motoRing, Color3.fromRGB(56, 189, 248), 2.5, 0.15)
		make("TextLabel", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "MOTO  •  SALA 29", TextColor3 = Color3.fromRGB(125, 211, 252), Font = Enum.Font.Code, TextSize = 9, ZIndex = 12 }, motoRing)
		make("TextLabel", { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Text = pClock.Text, TextColor3 = Color3.fromRGB(248, 250, 255), Font = Enum.Font.GothamBlack, TextSize = 42, ZIndex = 12 }, motoRing)
		make("TextLabel", { Position = UDim2.fromOffset(0, 102), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "19°C  •  BATERIA 84%", TextColor3 = Color3.fromRGB(186, 230, 253), Font = Enum.Font.GothamMedium, TextSize = 10, ZIndex = 12 }, motoRing)

		-- Pasek wyszukiwania Android / Google (styl Motoroli)
		local searchPill = make("Frame", {
			Position = UDim2.fromOffset(18, 206), Size = UDim2.new(1, -36, 0, 36),
			BackgroundColor3 = Color3.fromRGB(20, 34, 50), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 11,
		}, pBody)
		corner(searchPill, 18)
		stroke(searchPill, Color3.fromRGB(72, 118, 156), 1, 0.35)
		make("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(18, 36), BackgroundTransparency = 1, Text = "G", TextColor3 = Color3.fromRGB(96, 195, 255), Font = Enum.Font.GothamBlack, TextSize = 15, ZIndex = 12 }, searchPill)
		make("TextLabel", { Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Szukaj w telefonie...", TextColor3 = Color3.fromRGB(165, 190, 212), Font = Enum.Font.Gotham, TextSize = 11, ZIndex = 12 }, searchPill)

		-- Dolny dock 3 aplikacji w stylu Android / Motorola (Telefon, Aparat, Wiadomości)
		local grid = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(244, 92), BackgroundTransparency = 1, ZIndex = 12 }, pBody)

		-- App 1: Kontakty (Telefon)
		local cApp = make("TextButton", { Name = "App_Kontakty", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(78, 88), BackgroundTransparency = 1, Text = "", ZIndex = 13 }, grid)
		local cIcon = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromRGB(16, 185, 129), ZIndex = 14 }, cApp)
		corner(cIcon, 28)
		stroke(cIcon, Color3.fromRGB(167, 243, 208), 1.5, 0.35)
		local phHead = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15 }, cIcon)
		corner(phHead, 7)
		local phBody = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromOffset(24, 14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15 }, cIcon)
		corner(phBody, 7)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Telefon", TextColor3 = Color3.fromRGB(237, 241, 248), Font = Enum.Font.GothamMedium, TextSize = 11, ZIndex = 14 }, cApp)
		cApp.Activated:Connect(function() currentPhoneView = "contacts" renderPhone() end)

		-- App 2: Aparat (nowa aplikacja oparta o grę i SchoolTheme)
		local aApp = make("TextButton", { Name = "App_Aparat", Position = UDim2.fromOffset(83, 0), Size = UDim2.fromOffset(78, 88), BackgroundTransparency = 1, Text = "", ZIndex = 13 }, grid)
		local aIcon = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromRGB(51, 65, 85), ZIndex = 14 }, aApp)
		corner(aIcon, 28)
		stroke(aIcon, Color3.fromRGB(250, 204, 21), 1.5, 0.25)
		local camB = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(30, 22), BackgroundColor3 = Color3.fromRGB(241, 235, 222), BorderSizePixel = 0, ZIndex = 15 }, aIcon)
		corner(camB, 5)
		make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 1), Size = UDim2.fromOffset(12, 5), BackgroundColor3 = Color3.fromRGB(241, 235, 222), BorderSizePixel = 0, ZIndex = 15 }, camB)
		local camLens = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(30, 48, 38), BorderSizePixel = 0, ZIndex = 16 }, camB)
		corner(camLens, 6)
		stroke(camLens, Color3.fromRGB(56, 189, 248), 1.2, 0.1)
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Aparat", TextColor3 = Color3.fromRGB(237, 241, 248), Font = Enum.Font.GothamMedium, TextSize = 11, ZIndex = 14 }, aApp)
		aApp.Activated:Connect(function() currentPhoneView = "camera" renderPhone() end)

		-- App 3: Wiadomości (mesunger)
		local mApp = make("TextButton", { Name = "App_Mesunger", Position = UDim2.fromOffset(166, 0), Size = UDim2.fromOffset(78, 88), BackgroundTransparency = 1, Text = "", ZIndex = 13 }, grid)
		local mIcon = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Color3.fromRGB(37, 99, 235), ZIndex = 14 }, mApp)
		corner(mIcon, 28)
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(14, 165, 233), Color3.fromRGB(59, 130, 246)), Rotation = 45 }, mIcon)
		stroke(mIcon, Color3.fromRGB(191, 219, 254), 1.5, 0.35)
		local bub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(26, 20), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 15 }, mIcon)
		corner(bub, 9)
		make("Frame", { Position = UDim2.fromOffset(5, 15), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, bub)
		for d = 1, 3 do
			local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.24 + (d - 1) * 0.26, 0, 0.5, 0), Size = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(37, 99, 235), ZIndex = 16 }, bub)
			corner(dot, 2)
		end
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Wiadomości", TextColor3 = Color3.fromRGB(238, 242, 248), Font = Enum.Font.GothamMedium, TextSize = 11, ZIndex = 14 }, mApp)
		mApp.Activated:Connect(function() activeChat = nil currentPhoneView = "mesunger" renderPhone() end)

	elseif currentPhoneView == "camera" then
		local cam = workspace.CurrentCamera
		local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromRGB(11, 23, 36), ZIndex = 12 }, pBody)
		local back = make("TextButton", { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "←", TextColor3 = Color3.fromRGB(224, 242, 254), Font = Enum.Font.GothamBold, TextSize = 17, ZIndex = 13 }, hdr)
		back.Activated:Connect(function() currentPhoneView = "home" renderPhone() end)
		make("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "APARAT • SALA 29", TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.Code, TextSize = 11, ZIndex = 13 }, hdr)

		-- Live 3D Viewfinder with all room models
		local vfWrap = make("Frame", {
			Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 1, -148),
			BackgroundColor3 = Color3.fromRGB(168, 198, 224), ClipsDescendants = true, ZIndex = 12,
		}, pBody)
		corner(vfWrap, 14)
		stroke(vfWrap, Color3.fromRGB(56, 189, 248), 1.2, 0.35)

		local liveView = makePhotoSnapshot(cam and cam.CFrame, 70 / cameraZoom, true)
		if liveView then
			liveView.Size = UDim2.fromScale(1, 1)
			liveView.ZIndex = 12
			liveView.Parent = vfWrap
			activeViewfinderCam = liveView.CurrentCamera
		end

		-- Focus reticle & live target detection badge
		local reticle = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromOffset(72, 72), BackgroundTransparency = 1, ZIndex = 15,
		}, vfWrap)
		local reticleStroke = stroke(reticle, Color3.fromRGB(241, 235, 222), 1.5, 0.3)
		corner(reticle, 6)
		activeViewfinderReticle = reticleStroke

		local detectBadge = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.new(1, -16, 0, 22), BackgroundColor3 = Color3.fromRGB(15, 23, 42), BackgroundTransparency = 0.25,
			Text = "SALA 29 • GOTOWY", TextColor3 = Color3.fromRGB(241, 235, 222), Font = Enum.Font.Code, TextSize = 10, ZIndex = 16,
		}, vfWrap)
		corner(detectBadge, 8)
		activeViewfinderLabel = detectBadge

		-- Zoom selector pills (0.7x | 1x | 2x)
		local zoomRow = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.fromOffset(132, 24), BackgroundColor3 = Color3.fromRGB(15, 23, 42), BackgroundTransparency = 0.25, ZIndex = 16,
		}, vfWrap)
		corner(zoomRow, 12)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, zoomRow)
		for _, z in ipairs({ 0.7, 1.0, 2.0 }) do
			local act = (math.abs(cameraZoom - z) < 0.05)
			local zb = make("TextButton", {
				Size = UDim2.fromOffset(38, 20), BackgroundColor3 = act and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(30, 41, 59),
				Text = (z == 1.0) and "1x" or (tostring(z) .. "x"),
				TextColor3 = act and Color3.fromRGB(15, 23, 42) or Color3.new(1, 1, 1),
				Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 17,
			}, zoomRow)
			corner(zb, 10)
			zb.Activated:Connect(function()
				cameraZoom = z
				if activeViewfinderCam then
					activeViewfinderCam.FieldOfView = math.clamp(70 / cameraZoom, 32, 98)
				end
				renderPhone()
			end)
		end

		local shutterFlash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 30 }, pScreen)

		-- Bottom shutter bar: Galeria | Shutter
		local ctrlBar = make("Frame", {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -10), Size = UDim2.new(1, -16, 0, 88),
			BackgroundTransparency = 1, ZIndex = 14,
		}, pBody)

		local galBtn = make("TextButton", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(58, 58),
			BackgroundColor3 = Color3.fromRGB(30, 41, 59), Text = "", ClipsDescendants = true, ZIndex = 15,
		}, ctrlBar)
		corner(galBtn, 12)
		stroke(galBtn, Color3.fromRGB(148, 163, 184), 1.5, 0.3)
		if #savedPhotos > 0 then
			local latest = savedPhotos[#savedPhotos]
			local thumb = makePhotoSnapshot(latest.cframe, latest.fov)
			if thumb then thumb.Size = UDim2.fromScale(1, 1) thumb.ZIndex = 15 thumb.Parent = galBtn end
		end
		make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, 0, 0, 16),
			BackgroundColor3 = Color3.fromRGB(15, 23, 42), BackgroundTransparency = 0.25,
			Text = "Galeria (" .. #savedPhotos .. ")", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 9, ZIndex = 16,
		}, galBtn)
		galBtn.Activated:Connect(function() selectedPhotoIdx = nil currentPhoneView = "gallery" renderPhone() end)

		local shutterOuter = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(66, 66),
			BackgroundColor3 = Color3.fromRGB(241, 235, 222), Text = "", ZIndex = 15,
		}, ctrlBar)
		corner(shutterOuter, 33)
		stroke(shutterOuter, Color3.fromRGB(56, 189, 248), 2.5, 0.15)
		local shutterInner = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(52, 52),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 16,
		}, shutterOuter)
		corner(shutterInner, 26)
		stroke(shutterInner, Color3.fromRGB(15, 23, 42), 2, 0.3)

		shutterOuter.Activated:Connect(function()
			local c = workspace.CurrentCamera
			if not c then return end
			local captureFov = math.clamp(70 / cameraZoom, 32, 98)
			table.insert(savedPhotos, {
				cframe = c.CFrame,
				fov = captureFov,
				label = detectBadge.Text,
				timeStr = pClock.Text,
			})
			if #savedPhotos > 12 then
				table.remove(savedPhotos, 1)
			end
			shutterFlash.Visible = true
			shutterFlash.BackgroundTransparency = 0.35
			task.spawn(function()
				for step = 1, 6 do
					task.wait(0.03)
					if shutterFlash.Parent then shutterFlash.BackgroundTransparency = step / 6 end
				end
				if shutterFlash.Parent then shutterFlash.Visible = false end
			end)
			task.delay(0.22, function()
				if currentPhoneView == "camera" then renderPhone() end
			end)
		end)

	elseif currentPhoneView == "gallery" then
		local picking = (galleryPickTarget ~= nil)
		local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(11, 23, 36), ZIndex = 12 }, pBody)
		local back = make("TextButton", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "←", TextColor3 = Color3.fromRGB(224, 242, 254), Font = Enum.Font.GothamBold, TextSize = 17, ZIndex = 13 }, hdr)
		back.Activated:Connect(function()
			if selectedPhotoIdx then
				selectedPhotoIdx = nil
			elseif picking then
				activeChat = galleryPickTarget
				galleryPickTarget = nil
				currentPhoneView = "mesunger"
			else
				currentPhoneView = "camera"
			end
			renderPhone()
		end)
		local hdrTitle = picking and "Wybierz zdjęcie" or (selectedPhotoIdx and ("Zdjęcie #" .. selectedPhotoIdx) or ("Galeria (" .. #savedPhotos .. ")"))
		make("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = hdrTitle, TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 13 }, hdr)

		if selectedPhotoIdx and savedPhotos[selectedPhotoIdx] then
			local ph = savedPhotos[selectedPhotoIdx]
			local preview = makePhotoSnapshot(ph.cframe, ph.fov)
			if preview then
				preview.Position = UDim2.fromOffset(12, 46)
				preview.Size = UDim2.new(1, -24, 0, 188)
				preview.Parent = pBody
				preview.ZIndex = 13
				corner(preview, 12)
			end
			make("TextLabel", { Position = UDim2.fromOffset(14, 240), Size = UDim2.new(1, -28, 0, 22), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("%s  •  %s", tostring(ph.timeStr or ""), tostring(ph.label or "Sala 29")), TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Code, TextSize = 10, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, pBody)

			local sendGroupBtn = make("TextButton", {
				Position = UDim2.fromOffset(12, 270), Size = UDim2.new(1, -24, 0, 38),
				BackgroundColor3 = Color3.fromRGB(14, 165, 233), Text = "Wyślij na grupę gangbeng",
				TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 13,
			}, pBody)
			corner(sendGroupBtn, 12)
			sendGroupBtn.Activated:Connect(function()
				phoneChatRemote:FireServer("photo", "gangbeng", ph.cframe, ph.fov)
				activeChat = { mode = "gangbeng" }
				currentPhoneView = "mesunger"
				renderPhone()
			end)

			local delBtn = make("TextButton", {
				Position = UDim2.fromOffset(12, 316), Size = UDim2.new(1, -24, 0, 34),
				BackgroundColor3 = Color3.fromRGB(174, 36, 36), Text = "Usuń zdjęcie",
				TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 13,
			}, pBody)
			corner(delBtn, 12)
			delBtn.Activated:Connect(function()
				table.remove(savedPhotos, selectedPhotoIdx)
				selectedPhotoIdx = nil
				renderPhone()
			end)
		elseif #savedPhotos == 0 then
			make("TextLabel", { Position = UDim2.fromOffset(20, 104), Size = UDim2.new(1, -40, 0, 56), BackgroundTransparency = 1, Text = "Brak zapisanych zdjęć.\nNajpierw zrób fotkę w aplikacji Aparat!", TextColor3 = Color3.fromRGB(148, 163, 184), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, ZIndex = 13 }, pBody)
			local openCamBtn = make("TextButton", {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 174), Size = UDim2.fromOffset(148, 36),
				BackgroundColor3 = Color3.fromRGB(14, 165, 233), Text = "Otwórz Aparat", TextColor3 = Color3.new(1, 1, 1),
				Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 13,
			}, pBody)
			corner(openCamBtn, 14)
			openCamBtn.Activated:Connect(function()
				galleryPickTarget = nil
				currentPhoneView = "camera"
				renderPhone()
			end)
		else
			local gridScroll = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 1, -50), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ZIndex = 12 }, pBody)
			make("UIGridLayout", { CellSize = UDim2.fromOffset(120, 96), CellPadding = UDim2.fromOffset(8, 8) }, gridScroll)
			for idx = #savedPhotos, 1, -1 do
				local ph = savedPhotos[idx]
				local card = make("TextButton", { BackgroundColor3 = Color3.fromRGB(16, 30, 46), Text = "", ClipsDescendants = true, ZIndex = 13 }, gridScroll)
				corner(card, 10)
				stroke(card, picking and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(56, 189, 248), 1.2, 0.3)
				local snap = makePhotoSnapshot(ph.cframe, ph.fov)
				if snap then snap.Size = UDim2.fromScale(1, 1) snap.ZIndex = 13 snap.Parent = card end
				make("TextLabel", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.fromRGB(10, 16, 24), BackgroundTransparency = 0.25, Text = picking and ("Wyślij #" .. idx) or ("#" .. idx .. " • " .. tostring(ph.timeStr or "")), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Code, TextSize = 9, ZIndex = 15 }, card)
				card.Activated:Connect(function()
					if picking then
						local target = galleryPickTarget
						galleryPickTarget = nil
						if target.mode == "gangbeng" then
							phoneChatRemote:FireServer("photo", "gangbeng", ph.cframe, ph.fov)
						else
							phoneChatRemote:FireServer("photo", target.userId, ph.cframe, ph.fov)
						end
						activeChat = target
						currentPhoneView = "mesunger"
						renderPhone()
					else
						selectedPhotoIdx = idx
						renderPhone()
					end
				end)
			end
		end

	elseif currentPhoneView == "contacts" then
		local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(11, 23, 36), ZIndex = 12 }, pBody)
		make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(34, 62, 88), BorderSizePixel = 0, ZIndex = 13 }, hdr)
		local back = make("TextButton", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "←", TextColor3 = Color3.fromRGB(224, 242, 254), Font = Enum.Font.GothamBold, TextSize = 17, ZIndex = 13 }, hdr)
		back.Activated:Connect(function() currentPhoneView = "home" renderPhone() end)
		make("TextLabel", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Telefon", TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 13 }, hdr)

		local list = make("Frame", { Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -20, 1, -54), BackgroundTransparency = 1, ZIndex = 12 }, pBody)
		make("UIListLayout", { Padding = UDim.new(0, 10) }, list)

		local function pickRandomGreeting(pool)
			return pool[math.random(1, #pool)]
		end
		local function pickRandomOptions(pool, count)
			local copy = {}
			for _, item in ipairs(pool) do table.insert(copy, item) end
			local out = {}
			for _ = 1, math.min(count, #copy) do
				local idx = math.random(1, #copy)
				table.insert(out, table.remove(copy, idx))
			end
			return out
		end

		for _, c in ipairs({
			{
				name = "KEBAB",
				num = "500-KEB-AB",
				col = Color3.fromRGB(234, 88, 12),
				greetings = {
					"Alo alo szefie! Sultan Kebab, co dzisiaj wariacie? Mięso świeże, sosik palce lizać!",
					"Salam alejkum mordo! Tu Król Rollo, już nóż ostrzę! Co robimy?",
					"Halooo habibi! Kogo my tu słyszymy? Dziś wołowinka taka miękka że aż płacze!",
					"Siemano szefuniu! Złoty Rożen przy telefonie, znowu cała Sala 29 głodna?",
					"Oooo stały klient! Dla Ciebie szefie zawsze więcej mięsa niż kapusty! Zamawiaj!",
				},
				options = {
					{ text = "Mały łagodny na cienkim", reply = "Dobra szefie, mały łagodny na cienkim! Zaraz zawijam, palce lizać!" },
					{ text = "Osiem kebabów dla całej klasy", reply = "Osiem sztuk?! O kurde habibi, włączam turbo rożen! Gratis ayran dorzucam!" },
					{ text = "Duży mieszany, extra ostry", reply = "Uuu szefie odważny! Extra ostry leci — jutro będzie piekło dwa razy!" },
					{ text = "Sam mięso w bułce, zero surówki", reply = "Klasyka wariacie! Tylko mięsko, tylko moc, surówka dla królików!" },
					{ text = "Mega rollo z fetą i frytkami", reply = "Ale bydle zamówiłeś szefie! Ledwo się w folię mieści, 10 minut i leci!" },
					{ text = "Czy jest jeszcze sos własny?", reply = "No jasne mordo, sos własny świeżutki, robiony z rana! Bierz dużego!" },
					{ text = "Box z frytkami i sosem mieszanym", reply = "Boxik idealny pod ławkę szefie, nauczyciel nawet nie zauważy!" },
					{ text = "Dwa razy podwójne mięso", reply = "Eeee szefie bogaty! Wrzucam podwójną porcję, ledwo bułkę zamknę!" },
					{ text = "Kebab wege z falafelem", reply = "Dla mnie bomba habibi, falafel chrupiący jak złoto, już pakuję!" },
					{ text = "Wszystko bez cebuli, błagam", reply = "Zero cebuli, zero problemu mordo! Chociaż z cebulą smakuje lepiej, mówię szczerze!" },
					{ text = "Dorzuć colę zero i sos ostry", reply = "Cola zero na diecie i extra ostry do tego, lubię taki balans szefie!" },
					{ text = "Ile trzeba czekać na dostawę?", reply = "Jak mój bratanek nie stanie w korku, to za 7 minut pod oknem Sali 29!" },
				},
			},
			{
				name = "POLICJA",
				num = "997",
				col = Color3.fromRGB(37, 99, 235),
				greetings = {
					"Numer alarmowy 997, dyspozytor słucha. Jakie zgłoszenie?",
					"Komenda Główna, proszę podać lokalizację i rodzaj zdarzenia.",
					"Halo, policja! Czy znowu dzwonicie z Sali 29?",
					"Służba dyżurna 997. W czym mogę pomóc?",
					"Pogotowie policyjne, nagrywanie rozmowy włączone. Słucham.",
				},
				options = {
					{ text = "Zgłoś napaść w sali 29!", reply = "Uwaga! Zgłoszenie napaści w Sali 29 przyjęte! Patrol na sygnale już jedzie!" },
					{ text = "Zgłoś nauczyciela za nękanie", reply = "Przyjęto zgłoszenie. Patrol już jedzie do Sali 29 wyjaśnić sprawę." },
					{ text = "Zgłoś pożar", reply = "Uwaga! Wysyłamy straż pożarną i radiowóz na sygnale!" },
					{ text = "Zgłoś kradzież komputera", reply = "Zanotowano. Funkcjonariusze zabezpieczą ślady na miejscu." },
					{ text = "Przepraszam, pomyliłem numer", reply = "Proszę nie blokować linii alarmowej. Miłej lekcji." },
					{ text = "Ktoś zamówił 8 kebabów na lekcję", reply = "Proszę zostawić jeden dla dzielnicowego. Patrol w drodze!" },
					{ text = "W klasie padł internet", reply = "To nie jest sprawa policyjna... ale łączę się z wami w bólu." },
					{ text = "Monitor obrócił się do góry nogami", reply = "Wysyłamy technika kryminalistyki z klawiszami Ctrl+Alt+Strzałka." },
					{ text = "Kolega krzyczy 'VICIOR!' na całą salę", reply = "Znowu on?! Zaraz wystawimy mandat za zakłócanie ciszy!" },
					{ text = "Włączył się BSOD na sprawdzianie", reply = "Spokojnie, odnotowane jako siła wyższa. Powodzenia!" },
					{ text = "Podejrzany wirus z darmowe-gry.pl", reply = "Zabezpieczyć stanowisko! Nie klikać w 'Odbierz iPhone 15'!" },
				},
			},
		}) do
			local card = make("Frame", { Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = Color3.fromRGB(16, 30, 46), ZIndex = 13 }, list)
			corner(card, 16)
			stroke(card, Color3.fromRGB(44, 76, 104), 1, 0.45)
			local av = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = c.col, ZIndex = 14 }, card)
			corner(av, 20)
			make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.sub(c.name, 1, 1), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBlack, TextSize = 16, ZIndex = 15 }, av)
			make("TextLabel", { Position = UDim2.fromOffset(58, 12), Size = UDim2.fromOffset(100, 20), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = c.name, TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 14 }, card)
			make("TextLabel", { Position = UDim2.fromOffset(58, 32), Size = UDim2.fromOffset(100, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = c.num, TextColor3 = Color3.fromRGB(150, 180, 205), Font = Enum.Font.Code, TextSize = 10, ZIndex = 14 }, card)
			local callBtn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(66, 32), BackgroundColor3 = Color3.fromRGB(16, 185, 129), Text = "Zadzwoń", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 14 }, card)
			corner(callBtn, 16)
			callBtn.Activated:Connect(function() openCallScreen(c.name, pickRandomGreeting(c.greetings), c.col, pickRandomOptions(c.options, 5), c.name) end)
		end

	elseif currentPhoneView == "mesunger" then
		local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(11, 23, 36), ZIndex = 12 }, pBody)
		make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(34, 62, 88), BorderSizePixel = 0, ZIndex = 13 }, hdr)
		local back = make("TextButton", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "←", TextColor3 = Color3.fromRGB(224, 242, 254), Font = Enum.Font.GothamBold, TextSize = 17, ZIndex = 13 }, hdr)
		back.Activated:Connect(function()
			if activeChat then activeChat = nil else currentPhoneView = "home" end
			renderPhone()
		end)
		local titleText = activeChat and ((activeChat.mode == "gangbeng") and "gangbeng (klasa)" or activeChat.name) or "Wiadomości"
		make("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = titleText, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, hdr)

		if not activeChat then
			local list = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 1, -48), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ZIndex = 12 }, pBody)
			make("UIListLayout", { Padding = UDim.new(0, 6) }, list)

			local gbBtn = make("TextButton", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Color3.fromRGB(14, 42, 68), Text = "", ZIndex = 13 }, list)
			corner(gbBtn, 14)
			stroke(gbBtn, Color3.fromRGB(56, 189, 248), 1.2, 0.25)
			make("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "●  gangbeng", TextColor3 = Color3.fromRGB(125, 211, 252), Font = Enum.Font.GothamBlack, TextSize = 13, ZIndex = 14 }, gbBtn)
			make("TextLabel", { Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "Czat grupowy • Sala 29", TextColor3 = Color3.fromRGB(186, 230, 253), Font = Enum.Font.Gotham, TextSize = 10, ZIndex = 14 }, gbBtn)
			gbBtn.Activated:Connect(function() activeChat = { mode = "gangbeng" } renderPhone() end)

			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= player then
					local dmBtn = make("TextButton", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromRGB(16, 30, 46), Text = "", ZIndex = 13 }, list)
					corner(dmBtn, 12)
					stroke(dmBtn, Color3.fromRGB(44, 76, 104), 1, 0.5)
					make("TextLabel", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = other.DisplayName, TextColor3 = Color3.fromRGB(240, 246, 252), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 14 }, dmBtn)
					make("TextLabel", { Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -24, 0, 14), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Text = "@" .. other.Name, TextColor3 = Color3.fromRGB(150, 180, 205), Font = Enum.Font.Gotham, TextSize = 10, ZIndex = 14 }, dmBtn)
					dmBtn.Activated:Connect(function() activeChat = { mode = "dm", userId = other.UserId, name = other.DisplayName } renderPhone() end)
				end
			end
		else
			local msgs = (activeChat.mode == "gangbeng") and gangbengMsgs or (dmMsgs[activeChat.userId] or {})
			local scroll = make("ScrollingFrame", { Position = UDim2.fromOffset(8, 40), Size = UDim2.new(1, -16, 1, -86), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromScale(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ZIndex = 12 }, pBody)
			make("UIListLayout", { Padding = UDim.new(0, 5) }, scroll)

			for _, m in ipairs(msgs) do
				local isMe = (m.senderId == player.UserId)
				if m.photoCFrame then
					local card = make("Frame", { Size=UDim2.new(0.82,0,0,156), BackgroundColor3=isMe and Color3.fromRGB(54,63,80) or Color3.fromRGB(38,45,57), BorderSizePixel=0, ZIndex=13 }, scroll)
					corner(card, 12)
					make("TextLabel", { Position=UDim2.fromOffset(10,5), Size=UDim2.new(1,-20,0,18), BackgroundTransparency=1, TextXAlignment=Enum.TextXAlignment.Left, Text=(isMe and "Twoje zdjęcie" or m.senderName.." • zdjęcie"), TextColor3=Color3.fromRGB(224,231,240), Font=Enum.Font.GothamSemibold, TextSize=10, ZIndex=14 }, card)
					local photo = makePhotoSnapshot(m.photoCFrame,m.photoFov)
					if photo then photo.Position=UDim2.fromOffset(7,27) photo.Size=UDim2.new(1,-14,0,120) photo.Parent=card photo.ZIndex=14 corner(photo,8) end
				else
					local bubble = make("TextLabel", { Size=UDim2.new(0.88,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=isMe and Color3.fromRGB(55,87,145) or Color3.fromRGB(48,55,67), TextColor3=Color3.fromRGB(245,247,250), Font=Enum.Font.Gotham, TextSize=11, TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left, Text=(isMe and "" or (m.senderName..": "))..m.text, ZIndex=13 }, scroll)
					corner(bubble,10)
					make("UIPadding", { PaddingTop=UDim.new(0,7), PaddingBottom=UDim.new(0,7), PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10) }, bubble)
				end
			end

			local inputRow = make("Frame", { AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,8,1,-4),Size=UDim2.new(1,-16,0,38),BackgroundTransparency=1,ZIndex=13 },pBody)
			local photoButton = make("TextButton", { Size=UDim2.fromOffset(38,38), BackgroundColor3=Color3.fromRGB(57,68,84), Text="", TextColor3=Color3.fromRGB(245,247,250), Font=Enum.Font.GothamBold, TextSize=8, ZIndex=14 }, inputRow)
			corner(photoButton,12)
			stroke(photoButton,Color3.fromRGB(112,128,150),1,0.2)
			local cameraBody = make("Frame", { AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.53), Size=UDim2.fromOffset(22,16), BackgroundColor3=Color3.fromRGB(229,236,245), BorderSizePixel=0, ZIndex=15 }, photoButton)
			corner(cameraBody,4)
			make("Frame", { Position=UDim2.fromOffset(4,-3), Size=UDim2.fromOffset(8,4), BackgroundColor3=Color3.fromRGB(229,236,245), BorderSizePixel=0, ZIndex=15 }, cameraBody)
			local cameraLens=make("Frame", { AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(8,8), BackgroundColor3=Color3.fromRGB(57,68,84), BorderSizePixel=0, ZIndex=16 }, cameraBody)
			corner(cameraLens,5)
			photoButton.Activated:Connect(function()
				if activeChat.mode ~= "dm" and activeChat.mode ~= "gangbeng" then return end
				galleryPickTarget = activeChat
				selectedPhotoIdx = nil
				currentPhoneView = "gallery"
				renderPhone()
			end)
			local box = make("TextBox", {
				Position = UDim2.fromOffset(44, 0),
				Size = UDim2.new(1, -104, 1, 0), BackgroundColor3 = Color3.fromRGB(16, 30, 46), TextColor3 = Color3.fromRGB(240, 246, 252),
				Font = Enum.Font.Gotham, TextSize = 11, PlaceholderText = "Wiadomość...", PlaceholderColor3 = Color3.fromRGB(140, 168, 192), ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 14,
			}, inputRow)
			corner(box, 18)
			stroke(box, Color3.fromRGB(52, 86, 118), 1)
			make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 8) }, box)
			local send = make("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(54, 38),
				BackgroundColor3 = Color3.fromRGB(14, 165, 233), Text = "Wyślij", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 14,
			}, inputRow)
			corner(send, 18)

			local function doSend()
				local txt = string.gsub(box.Text, "^%s*(.-)%s*$", "%1")
				if txt == "" then return end
				box.Text = ""
				if activeChat.mode == "gangbeng" then phoneChatRemote:FireServer("gangbeng", nil, txt)
				else phoneChatRemote:FireServer("dm", activeChat.userId, txt) end
			end
			send.Activated:Connect(doSend)
			box.FocusLost:Connect(function(enter) if enter then doSend() end end)
		end
	end
end

homeBar.Activated:Connect(function()
	galleryPickTarget = nil
	selectedPhotoIdx = nil
	currentPhoneView = "home"
	activeChat = nil
	renderPhone()
end)

-- =========================================================================
-- 5. VISIBILITY GATING (Lobby vs In-Game vs Using Desk PC) & SYNC
-- =========================================================================
local function updateAllVisibility()
	local started = gameStarted.Value == true
	local usingPC = player:GetAttribute("UsingDeskComputer") == true

	dockGui.Enabled = started and not usingPC
	tasksGui.Enabled = started and not usingPC

	if (not started or usingPC) and phoneGui.Enabled then
		phoneGui.Enabled = false
	end
end

gameStarted.Changed:Connect(function()
	updateAllVisibility()
	if gameStarted.Value then
		refreshSlots()
		updateAssignedDeskBadge()
	end
end)
player:GetAttributeChangedSignal("UsingDeskComputer"):Connect(updateAllVisibility)

-- Event-driven stamina bar (zero redundant 60 Hz UI writes!)
local function refreshStaminaBar()
	local sv = player:GetAttribute("StaminaValue") or 100
	local exh = player:GetAttribute("StaminaExhausted") == true
	stPct.Text = sv .. "%"
	stFill.Size = UDim2.fromScale(math.clamp(sv / 100, 0, 1), 1)
	if exh then
		stFill.BackgroundColor3 = Color3.fromRGB(174, 36, 36)
		stPct.TextColor3 = Color3.fromRGB(174, 36, 36)
		stLabel.Text = "ZADYSZKA..."
	elseif sv > 50 then
		stFill.BackgroundColor3 = Color3.fromRGB(34, 76, 136)
		stPct.TextColor3 = Color3.fromRGB(34, 76, 136)
		stLabel.Text = "KONDYCJA [SHIFT]"
	elseif sv > 25 then
		stFill.BackgroundColor3 = Color3.fromRGB(164, 104, 28)
		stPct.TextColor3 = Color3.fromRGB(164, 104, 28)
		stLabel.Text = "KONDYCJA [SHIFT]"
	else
		stFill.BackgroundColor3 = Color3.fromRGB(174, 36, 36)
		stPct.TextColor3 = Color3.fromRGB(174, 36, 36)
		stLabel.Text = "KONDYCJA [SHIFT]"
	end
end
player:GetAttributeChangedSignal("StaminaValue"):Connect(refreshStaminaBar)
player:GetAttributeChangedSignal("StaminaExhausted"):Connect(refreshStaminaBar)
refreshStaminaBar()

local clockAcc = 0
RunService.Heartbeat:Connect(function(dt)
	-- Live Aparat viewfinder sync & target detection (NauczycielR6 / BiurkoSzkolne)
	if phoneGui.Enabled and currentPhoneView == "camera" and activeViewfinderCam then
		local cam = workspace.CurrentCamera
		if cam then
			activeViewfinderCam.CFrame = cam.CFrame
			if activeViewfinderLabel and activeViewfinderReticle then
				local detected = "SALA 29 • GOTOWY"
				local detCol = Color3.fromRGB(241, 235, 222)
				local npc = workspace:FindFirstChild("NauczycielR6")
				local npcRoot = npc and (npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChildWhichIsA("BasePart"))
				if npcRoot then
					local toNpc = npcRoot.Position - cam.CFrame.Position
					local dist = toNpc.Magnitude
					if dist > 0.1 and dist < 55 and cam.CFrame.LookVector:Dot(toNpc.Unit) >= 0.72 then
						local rageVal = gameState:FindFirstChild("TeacherRage")
						local r = rageVal and rageVal.Value or 0
						local mood = (r >= 75 and "SZAŁ!") or (r > 50 and "WŚCIEKŁY") or "Spokojny"
						detected = string.format("CEL: NAUCZYCIEL (%s)", mood)
						detCol = (r > 50) and Color3.fromRGB(248, 113, 113) or Color3.fromRGB(250, 204, 21)
					end
				end
				activeViewfinderLabel.Text = detected
				activeViewfinderLabel.TextColor3 = detCol
				activeViewfinderReticle.Color = detCol
			end
		end
	end

	clockAcc += dt
	if clockAcc >= 1 then
		clockAcc = 0
		local t = os.date("*t")
		pClock.Text = string.format("%02d:%02d", t.hour, t.min)
	end
end)

-- Watch Backpack + Character for tools and Telefon equip/unequip
local function hookTool(tool)
	if not tool or not tool:IsA("Tool") or tool.Name ~= "Telefon" then return end
	if tool:GetAttribute("PhoneHooked") then return end
	tool:SetAttribute("PhoneHooked", true)

	tool.Equipped:Connect(function()
		refreshSlots()
		if not gameStarted.Value or player:GetAttribute("UsingDeskComputer") == true then return end
		currentPhoneView = "home"
		activeChat = nil
		renderPhone()
		phoneGui.Enabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
	tool.Unequipped:Connect(function()
		refreshSlots()
		phoneGui.Enabled = false
		if player:GetAttribute("UsingDeskComputer") ~= true then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		end
	end)
end

local function watchContainer(container)
	if not container then return end
	container.ChildAdded:Connect(function(ch)
		hookTool(ch)
		refreshSlots()
	end)
	container.ChildRemoved:Connect(refreshSlots)
	for _, ch in ipairs(container:GetChildren()) do
		hookTool(ch)
	end
	refreshSlots()
end

player.CharacterAdded:Connect(function(char)
	watchContainer(char)
	watchContainer(player:WaitForChild("Backpack"))
end)
if player.Character then watchContainer(player.Character) end
task.spawn(function() watchContainer(player:WaitForChild("Backpack")) end)

updateAllVisibility()
renderPhone()

-- Responsywne skalowanie HUD-u i telefonu Motoroli na telefonach / tabletach / mniejszych oknach
local responsiveScales = {}
for _, frame in ipairs({ dock, noteCard, phoneFrame }) do
	local u = Instance.new("UIScale")
	u.Parent = frame
	table.insert(responsiveScales, u)
end
local function applyResponsiveHudScale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	local s = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.68, 1.0)
	for _, u in ipairs(responsiveScales) do
		if u.Parent then u.Scale = s end
	end
end
applyResponsiveHudScale()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveHudScale)
end
