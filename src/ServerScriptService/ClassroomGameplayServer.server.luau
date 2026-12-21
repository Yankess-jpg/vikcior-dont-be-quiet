-- ClassroomGameplayServer v3: Centralne CollectionService, walidacja anty-exploit, poolowane efekty przez ClassroomFX, reset rundy, [F] Przegonić robaka
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ServerStorage = game:GetService("ServerStorage")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local actionRemote = remotes:FindFirstChild("ClassroomAction")
if not actionRemote then
	actionRemote = Instance.new("RemoteEvent")
	actionRemote.Name = "ClassroomAction"
	actionRemote.Parent = remotes
end
local fxRemote = remotes:FindFirstChild("ClassroomFX")
if not fxRemote then
	fxRemote = Instance.new("RemoteEvent")
	fxRemote.Name = "ClassroomFX"
	fxRemote.Parent = remotes
end
local noticeRemote = remotes:WaitForChild("PlayerNotice")

local playerCooldowns = {}
Players.PlayerRemoving:Connect(function(p)
	playerCooldowns[p] = nil
end)

local function checkCooldown(player, key, cd)
	local now = os.clock()
	local map = playerCooldowns[player]
	if not map then
		map = {}
		playerCooldowns[player] = map
	end
	if map[key] and (now - map[key]) < cd then
		return false
	end
	map[key] = now
	return true
end

local function validatePrompt(player, part, maxDist, key, cd)
	if not player or not player.Parent then return false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not part or not part.Parent then return false end
	if (hrp.Position - part.Position).Magnitude > (maxDist or 10) + 3.5 then return false end
	if key and cd and not checkCooldown(player, key, cd) then return false end
	return true
end

local function emitFX(kind, ...)
	fxRemote:FireAllClients(kind, ...)
end

local classroom = Workspace:WaitForChild("Classroom")
local props = classroom:WaitForChild("InteractiveProps")
local desksFolder = classroom:WaitForChild("Decks")

local placedChairsFolder = classroom:FindFirstChild("PlacedChairs")
if not placedChairsFolder then
	placedChairsFolder = Instance.new("Folder")
	placedChairsFolder.Name = "PlacedChairs"
	placedChairsFolder.Parent = classroom
end

local function completeTask(player, taskId, deskNum)
	if _G.CompleteSchoolTask then
		_G.CompleteSchoolTask(player, taskId, deskNum)
	end
end

local function notify(player, msg)
	if player and player.Parent then
		noticeRemote:FireClient(player, msg)
	end
end

local function getTeacherPart()
	local npc = Workspace:FindFirstChild("NauczycielR6")
	return npc and (npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("Torso") or npc:FindFirstChild("Head"))
end

local function distToTeacher(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local tp = getTeacherPart()
	if not hrp or not tp then return 999 end
	return (hrp.Position - tp.Position).Magnitude
end

local performUseHeld -- deklaracja w przód

-- ===== GENERATOR PRAWDZIWYCH 3D TOOLI TRZYMANYCH W RĘKU =====
local TOOL_NAMES = {
	Chair = "Krzesło",
	Extinguisher = "Gaśnica",
	Pot = "Doniczka",
	BurnedBug = "Spalony Robak",
	Lighter = "Zapalniczka",
}

local function removePropTool(player, kind)
	local tName = TOOL_NAMES[kind]
	if not tName then return end
	for _, container in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		if container then
			for _, ch in ipairs(container:GetChildren()) do
				if ch:IsA("Tool") and (ch.Name == tName or ch:GetAttribute("PropKind") == kind) then
					ch:Destroy()
				end
			end
		end
	end
	if player:GetAttribute("CarryingItem") == kind then
		player:SetAttribute("CarryingItem", "")
	end
end

local function buildHeldPropTool(kind)
	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAMES[kind] or kind
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("PropKind", kind)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Massless = true
	handle.Material = Enum.Material.SmoothPlastic
	handle.Parent = tool

	local function addPart(size, offsetCF, col, mat, shape, name, refl, sphereMesh)
		local p = Instance.new("Part")
		if name then p.Name = name end
		p.Size = size
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Reflectance = refl or 0
		p.CanCollide = false
		p.Massless = true
		if shape then p.Shape = shape end
		if sphereMesh then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Parent = p
		end
		p.CFrame = handle.CFrame * offsetCF
		p.Parent = tool
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
		return p
	end

	if kind == "Chair" then
		-- Realistyczne krzesło szkolne trzymane w ręku za oparcie/bok
		handle.Size = Vector3.new(0.22, 1.5, 0.22)
		handle.Color = Color3.fromRGB(165, 170, 180)
		handle.Material = Enum.Material.Metal
		tool.Grip = CFrame.new(0.35, -0.45, -0.55) * CFrame.Angles(math.rad(-12), math.rad(15), math.rad(8))
		addPart(Vector3.new(1.7, 0.16, 1.7), CFrame.new(-0.7, 0.0, 0.7), Color3.fromRGB(38, 42, 50), Enum.Material.Plastic)
		addPart(Vector3.new(1.7, 1.45, 0.16), CFrame.new(-0.7, 0.78, -0.08), Color3.fromRGB(38, 42, 50), Enum.Material.Plastic)
		addPart(Vector3.new(0.14, 1.45, 0.14), CFrame.new(-1.42, -0.72, 0.0), Color3.fromRGB(165, 170, 180), Enum.Material.Metal)
		addPart(Vector3.new(0.14, 1.45, 0.14), CFrame.new(-1.42, -0.72, 1.4), Color3.fromRGB(165, 170, 180), Enum.Material.Metal)
		addPart(Vector3.new(0.14, 1.45, 0.14), CFrame.new(0.0, -0.72, 1.4), Color3.fromRGB(165, 170, 180), Enum.Material.Metal)
	elseif kind == "Extinguisher" then
		-- Realistyczna gaśnica GP-4 ABC w ręce: uchwyt w dłoni, manometr, biała etykieta, wężyk i dysza do przodu
		handle.Size = Vector3.new(0.12, 0.10, 0.50)
		handle.Color = Color3.fromRGB(32, 34, 38)
		handle.Material = Enum.Material.Metal
		-- Punkt uchwytu w dłoni (1. i 3. osoba: butla zwisa pionowo poniżej dłoni, dysza celuje przed gracza)
		tool.Grip = CFrame.new(0.0, -0.05, 0.10) * CFrame.Angles(math.rad(-8), 0, 0)
		local gripAtt = Instance.new("Attachment", handle); gripAtt.Name = "GripAttachment"
		-- Dźwignia spustowa nad rączką
		addPart(Vector3.new(0.09, 0.06, 0.44), CFrame.new(0, 0.14, -0.02) * CFrame.Angles(math.rad(16), 0, 0), Color3.fromRGB(36, 38, 42), Enum.Material.Metal, nil, "Trigger")
		-- Zawleczka i manometr
		addPart(Vector3.new(0.26, 0.08, 0.08), CFrame.new(0.06, 0.08, -0.18), Color3.fromRGB(224, 184, 36), Enum.Material.Metal, nil, "SafetyPin")
		addPart(Vector3.new(0.30, 0.30, 0.30), CFrame.new(0, -0.14, -0.24), Color3.fromRGB(34, 36, 40), Enum.Material.Metal, nil, "Valve")
		addPart(Vector3.new(0.15, 0.15, 0.08), CFrame.new(0.14, -0.12, -0.34), Color3.fromRGB(48, 196, 86), Enum.Material.SmoothPlastic, nil, "Gauge")
		-- Pionowa czerwona butla z kopułą, gumową podstawą i białą etykietą
		addPart(Vector3.new(1.75, 0.72, 0.72), CFrame.new(0, -1.16, -0.24) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(178, 22, 22), Enum.Material.Metal, Enum.PartType.Cylinder, "Cylinder", 0.04)
		addPart(Vector3.new(0.70, 0.36, 0.70), CFrame.new(0, -0.28, -0.24), Color3.fromRGB(178, 22, 22), Enum.Material.Metal, nil, "TopDome", 0.04, true)
		addPart(Vector3.new(0.20, 0.75, 0.75), CFrame.new(0, -2.02, -0.24) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(28, 30, 32), Enum.Material.Rubber, Enum.PartType.Cylinder, "BaseBoot")
		addPart(Vector3.new(0.62, 0.74, 0.74), CFrame.new(0, -1.10, -0.24) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 236, 224), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, "LabelBand")
		-- Wężyk i szeroka dysza skierowana dokładnie DO PRZODU (-Z)
		addPart(Vector3.new(0.11, 0.11, 0.62), CFrame.new(-0.20, -0.24, -0.56) * CFrame.Angles(math.rad(-14), math.rad(16), 0), Color3.fromRGB(22, 24, 26), Enum.Material.Rubber, nil, "Hose")
		local nozzle = addPart(Vector3.new(0.22, 0.22, 0.44), CFrame.new(-0.28, -0.32, -0.96), Color3.fromRGB(18, 20, 22), Enum.Material.SmoothPlastic, nil, "Nozzle")
		local tip = Instance.new("Attachment", nozzle); tip.Name = "NozzleTip"; tip.Position = Vector3.new(0, 0, -0.24)
	elseif kind == "Pot" then
		-- Doniczka z kwiatkiem w ręce
		handle.Size = Vector3.new(0.85, 0.8, 0.85)
		handle.Color = Color3.fromRGB(168, 86, 52)
		handle.Material = Enum.Material.Concrete
		tool.Grip = CFrame.new(0, -0.25, -0.45)
		addPart(Vector3.new(0.72, 0.12, 0.72), CFrame.new(0, 0.38, 0), Color3.fromRGB(58, 40, 26), Enum.Material.Ground)
		addPart(Vector3.new(0.1, 0.65, 0.1), CFrame.new(0, 0.72, 0), Color3.fromRGB(46, 128, 52), Enum.Material.Grass)
		addPart(Vector3.new(0.46, 0.4, 0.46), CFrame.new(0, 1.12, 0), Color3.fromRGB(232, 72, 118), Enum.Material.SmoothPlastic)
	elseif kind == "BurnedBug" then
		-- Segmentowany spalony robak w dłoni (chitynowe segmenty + odnóża + delikatny dymek)
		handle.Size = Vector3.new(0.38, 0.16, 0.46)
		handle.Color = Color3.fromRGB(40, 26, 18)
		handle.Material = Enum.Material.Slate
		handle.Reflectance = 0.08
		local bm = Instance.new("SpecialMesh", handle); bm.MeshType = Enum.MeshType.Sphere
		tool.Grip = CFrame.new(0, -0.08, -0.28) * CFrame.Angles(math.rad(12), 0, 0)
		addPart(Vector3.new(0.40, 0.17, 0.22), CFrame.new(0, 0.01, -0.14), Color3.fromRGB(48, 30, 20), Enum.Material.Slate, nil, "Seg_Thorax", 0.08, true)
		addPart(Vector3.new(0.38, 0.15, 0.22), CFrame.new(0, 0.01,  0.14), Color3.fromRGB(34, 22, 16), Enum.Material.Slate, nil, "Seg_1", 0.06, true)
		addPart(Vector3.new(0.26, 0.12, 0.20), CFrame.new(0, 0.00,  0.34), Color3.fromRGB(28, 18, 14), Enum.Material.Slate, nil, "Seg_Tail", 0.05, true)
		addPart(Vector3.new(0.22, 0.13, 0.20), CFrame.new(0, -0.01, -0.32), Color3.fromRGB(26, 18, 14), Enum.Material.Slate, nil, "Head", 0.10, true)
		for _, side in ipairs({ -1, 1 }) do
			addPart(Vector3.new(0.24, 0.025, 0.03), CFrame.new(side * 0.24, -0.02, -0.14) * CFrame.Angles(0, math.rad(side * 24), math.rad(-side * 16)), Color3.fromRGB(28, 18, 14), Enum.Material.Slate, nil, "LegF_" .. side)
			addPart(Vector3.new(0.24, 0.025, 0.03), CFrame.new(side * 0.24, -0.02,  0.08) * CFrame.Angles(0, 0, math.rad(-side * 18)), Color3.fromRGB(28, 18, 14), Enum.Material.Slate, nil, "LegM_" .. side)
			addPart(Vector3.new(0.02, 0.02, 0.34), CFrame.new(side * 0.10, 0.04, -0.52) * CFrame.Angles(math.rad(14), math.rad(-side * 20), 0), Color3.fromRGB(32, 22, 16), Enum.Material.Slate, nil, "Ant_" .. side)
		end
		-- Subtelny żar + lekki dymek (nie zasłania widoku w 1. osobie!)
		local ember = addPart(Vector3.new(0.10, 0.04, 0.12), CFrame.new(0.04, 0.08, 0.02), Color3.fromRGB(240, 108, 28), Enum.Material.Neon, nil, "Ember")
		local sm = Instance.new("Smoke")
		sm.Size = 0.28; sm.RiseVelocity = 1.1; sm.Opacity = 0.24; sm.Color = Color3.fromRGB(70, 66, 62); sm.Parent = ember
	elseif kind == "Lighter" then
		-- Realistyczna zapalniczka jednorazowa w dłoni (osłona, kółko krzesiwa, przycisk gazu, dysza + FlameTip)
		handle.Size = Vector3.new(0.18, 0.54, 0.32)
		handle.Color = Color3.fromRGB(214, 38, 32)
		handle.Reflectance = 0.02
		-- Uchwyt tak by kciuk wypadał przy kółku krzesiwa i nie zasłaniał ekranu w 1. osobie
		tool.Grip = CFrame.new(0.0, -0.14, -0.12) * CFrame.Angles(math.rad(-6), math.rad(10), 0)
		local gripAtt = Instance.new("Attachment", handle); gripAtt.Name = "GripAttachment"
		addPart(Vector3.new(0.18, 0.07, 0.32), CFrame.new(0, -0.29, 0), Color3.fromRGB(178, 26, 22), Enum.Material.SmoothPlastic, nil, "BodyBase", 0.10)
		local guard = addPart(Vector3.new(0.16, 0.17, 0.21), CFrame.new(0, 0.34, -0.04), Color3.fromRGB(212, 216, 222), Enum.Material.Metal, nil, "WindGuard", 0.35)
		addPart(Vector3.new(0.12, 0.08, 0.11), CFrame.new(0, 0.30, 0.11), Color3.fromRGB(218, 38, 32), Enum.Material.SmoothPlastic, nil, "GasButton")
		addPart(Vector3.new(0.08, 0.11, 0.11), CFrame.new(0, 0.36, 0.08), Color3.fromRGB(146, 150, 156), Enum.Material.Metal, Enum.PartType.Cylinder, "SparkWheel", 0.25)
		local jet = addPart(Vector3.new(0.05, 0.08, 0.05), CFrame.new(0, 0.40, -0.07), Color3.fromRGB(196, 168, 72), Enum.Material.Metal, nil, "ValveJet")
		local tip = Instance.new("Attachment", jet); tip.Name = "FlameTip"; tip.Position = Vector3.new(0, 0.06, 0)
		-- Mały, czytelny płomyk — NA START WYŁĄCZONY (odpala się LPM lub [R]!)
		local fl = Instance.new("Fire")
		fl.Name = "LighterFlame"
		fl.Size = 0.36
		fl.Heat = 1.2
		fl.Enabled = false
		fl.Parent = tip
		local pl = Instance.new("PointLight")
		pl.Name = "FlameLight"
		pl.Color = Color3.fromRGB(255, 168, 72)
		pl.Range = 9
		pl.Brightness = 1.15
		pl.Enabled = false
		pl.Parent = tip
	end

	return tool
end

local function giveAndEquipProp(player, kind)
	if kind ~= "Lighter" then
		-- Zdejmij poprzedni ciężki przedmiot jeśli gracz niósł coś innego (oprócz zapalniczki)
		for _, k in ipairs({ "Chair", "Extinguisher", "Pot", "BurnedBug" }) do
			if k ~= kind then removePropTool(player, k) end
		end
	end
	removePropTool(player, kind)

	local function setToolLighterLit(t, isLit)
		if not t then return end
		local fl = t:FindFirstChild("LighterFlame", true)
		local pl = t:FindFirstChild("FlameLight", true)
		if fl then fl.Enabled = isLit end
		if pl then pl.Enabled = isLit end
		player:SetAttribute("LighterLit", isLit)
	end

	local tool = buildHeldPropTool(kind)
	if kind == "Lighter" then
		setToolLighterLit(tool, false)
	end
	tool.Equipped:Connect(function()
		player:SetAttribute("CarryingItem", kind)
		if kind == "Lighter" then
			setToolLighterLit(tool, false)
		end
	end)
	tool.Unequipped:Connect(function()
		if kind == "Lighter" then
			setToolLighterLit(tool, false)
		end
		if player:GetAttribute("CarryingItem") == kind then
			player:SetAttribute("CarryingItem", "")
		end
	end)
	tool.Activated:Connect(function()
		if kind == "Lighter" then
			local nextLit = not (player:GetAttribute("LighterLit") == true)
			setToolLighterLit(tool, nextLit)
			notify(player, nextLit and "Zapalniczka odpalona! Teraz możesz podpalać." or "Zapalniczka zgaszona.")
		else
			performUseHeld(player, kind)
		end
	end)

	local bp = player:FindFirstChild("Backpack")
	if bp then tool.Parent = bp end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and tool.Parent then
		hum:EquipTool(tool)
		player:SetAttribute("CarryingItem", kind)
	end
end

-- ===== 1. SYSTEM PODNOSZENIA I STAWIANIA KRZESEŁ (WIEŻA + BLOKADA DRZWI) =====
local chairStacks = {}
local heldChairModels = {}
local heldChairPivots = {}
local chairHomePivots = {}
local doorBlockedCount = 0

local bindChairPickup
local function placeHeldChairModel(player, pos)
	local chairModel = heldChairModels[player]
	if not chairModel or not chairModel:IsA("Model") then return false end
	local boxCF, boxSize = chairModel:GetBoundingBox()
	local targetBoxCenter = Vector3.new(pos.X, pos.Y + boxSize.Y / 2, pos.Z)
	local targetPivot = CFrame.new(targetBoxCenter) * (boxCF - boxCF.Position) * (chairModel:GetPivot() - boxCF.Position)
	local originalDesk = desksFolder:FindFirstChild(chairModel:GetAttribute("OriginalDeskName") or "")
	local planarDistance = originalDesk and Vector3.new(pos.X - originalDesk:GetPivot().Position.X, 0, pos.Z - originalDesk:GetPivot().Position.Z).Magnitude or math.huge
	if originalDesk and planarDistance <= 5 then
		chairModel.Parent = originalDesk
		chairModel.Name = "KrzesloISO"
	else
		chairModel.Parent = placedChairsFolder
		chairModel.Name = "PlacedChair_" .. tostring(player.UserId)
	end
	chairModel:PivotTo(targetPivot)
	heldChairModels[player] = nil
	heldChairPivots[player] = nil
	player:SetAttribute("HeldChairDeskName", "")
	if bindChairPickup then bindChairPickup(chairModel) end
	return true
end

local function spawnPlacedChair(pos, stackLevel)
	local m = Instance.new("Model")
	m.Name = "PlacedChair_" .. (#placedChairsFolder:GetChildren() + 1)
	m.Parent = placedChairsFolder

	local seatY = pos.Y + 1.55
	local function cp(size, cf, col, mat)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = true
		p.Parent = m
		return p
	end

	local rot = CFrame.Angles(0, math.rad((stackLevel - 1) * 18), 0)
	local baseCF = CFrame.new(pos.X, seatY, pos.Z) * rot
	local seat = cp(Vector3.new(1.85, 0.18, 1.85), baseCF, Color3.fromRGB(38, 42, 50), Enum.Material.Plastic)
	cp(Vector3.new(1.85, 1.55, 0.18), baseCF * CFrame.new(0, 0.85, -0.84), Color3.fromRGB(38, 42, 50), Enum.Material.Plastic)
	for _, ox in ipairs({ -0.78, 0.78 }) do
		for _, oz in ipairs({ -0.78, 0.78 }) do
			cp(Vector3.new(0.14, 1.5, 0.14), baseCF * CFrame.new(ox, -0.78, oz), Color3.fromRGB(165, 170, 180), Enum.Material.Metal)
		end
	end
	m.PrimaryPart = seat
	m:SetAttribute("StackLevel", stackLevel)
	return m
end

bindChairPickup = function(source)
	if not source or not source:IsA("Model") then return end
	local chairModel
	local originalDesk
	if string.match(source.Name, "^BiurkoSzkolne_%d+$") then
		originalDesk = source
		chairModel = source:FindFirstChild("KrzesloISO")
	else
		chairModel = source
		originalDesk = desksFolder:FindFirstChild(source:GetAttribute("OriginalDeskName") or "")
	end
	if not chairModel or not chairModel:IsA("Model") then return end
	if not chairHomePivots[chairModel] then
		chairHomePivots[chairModel] = chairModel:GetPivot()
	end
	local seat = chairModel:FindFirstChildWhichIsA("Seat", true)
	if not seat or seat:FindFirstChild("PickupChairPrompt") then return end
	if originalDesk then chairModel:SetAttribute("OriginalDeskName", originalDesk.Name) end

	local pr = Instance.new("ProximityPrompt")
	pr.Name = "PickupChairPrompt"
	pr.ActionText = "Podnieś krzesło"
	pr.ObjectText = "Krzesło ucznia"
	pr.HoldDuration = 0.45
	pr.KeyboardKeyCode = Enum.KeyCode.F
	pr.MaxActivationDistance = 8
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr:SetAttribute("PromptCategory", "physical")
	pr:SetAttribute("InteractionType", "chair")
	pr:SetAttribute("InteractionBadge", "KRZESŁO")
	pr.Parent = seat

	pr.Triggered:Connect(function(player)
		local carried = player:GetAttribute("CarryingItem") or ""
		if heldChairModels[player] or carried ~= "" then
			notify(player, carried == "Chair" and "Masz już krzesło w ekwipunku!" or "Zwolnij slot w ekwipunku przed podniesieniem krzesła.")
			return
		end
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp or (hrp.Position - seat.Position).Magnitude > pr.MaxActivationDistance + 2 then return end
		if seat.Occupant then
			notify(player, "Najpierw wstań z krzesła, aby je podnieść.")
			return
		end
		heldChairModels[player] = chairModel
		heldChairPivots[player] = chairHomePivots[chairModel] or chairModel:GetPivot()
		player:SetAttribute("HeldChairDeskName", originalDesk and originalDesk.Name or "")
		pr:Destroy()
		chairModel.Parent = ServerStorage
		giveAndEquipProp(player, "Chair")
		notify(player, "Krzesło trafiło do wolnego slotu. Kliknij [LPM] lub [R], aby je postawić.")
	end)
end

local function returnHeldChairToDesk(player, desk)
	local chairModel = heldChairModels[player]
	local deskName = player:GetAttribute("HeldChairDeskName") or ""
	desk = desk or desksFolder:FindFirstChild(deskName)
	if not chairModel or not desk or desk.Name ~= deskName or player:GetAttribute("CarryingItem") ~= "Chair" then
		return false
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - desk:GetPivot().Position).Magnitude > 12 then
		notify(player, "Podejdź bliżej biurka, aby odstawić krzesło.")
		return false
	end
	if desk:FindFirstChild("KrzesloISO") then
		notify(player, "Przy tym biurku jest już krzesło.")
		return false
	end

	chairModel.Parent = desk
	chairModel.Name = "KrzesloISO"
	if heldChairPivots[player] then chairModel:PivotTo(heldChairPivots[player]) end
	heldChairModels[player] = nil
	heldChairPivots[player] = nil
	player:SetAttribute("HeldChairDeskName", "")
	removePropTool(player, "Chair")
	bindChairPickup(desk)
	notify(player, "Odstawiłeś krzesło przy biurku.")
	return true
end

local function bindChairReturn(desk)
	if not desk or not string.match(desk.Name, "^BiurkoSzkolne_%d+$") then return end
	local chairInDesk = desk:FindFirstChild("KrzesloISO")
	local attachPart = desk.PrimaryPart
	if attachPart and chairInDesk and attachPart:IsDescendantOf(chairInDesk) then attachPart = nil end
	if not attachPart then
		for _, descendant in ipairs(desk:GetDescendants()) do
			if descendant:IsA("BasePart") and (not chairInDesk or not descendant:IsDescendantOf(chairInDesk)) then
				attachPart = descendant
				break
			end
		end
	end
	if not attachPart or attachPart:FindFirstChild("ReturnChairPrompt") then return end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ReturnChairPrompt"
	prompt.ActionText = "Odstaw krzesło"
	prompt.ObjectText = "Przywróć przy biurku"
	prompt.HoldDuration = 0.35
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt:SetAttribute("PromptCategory", "primary")
	prompt:SetAttribute("InteractionType", "chair")
	prompt:SetAttribute("InteractionBadge", "KRZESŁO")
	prompt:SetAttribute("DeskName", desk.Name)
	prompt.Parent = attachPart

	prompt.Triggered:Connect(function(player)
		if player:GetAttribute("HeldChairDeskName") ~= desk.Name then return end
		returnHeldChairToDesk(player, desk)
	end)
end

local function bindDeskInteractions(desk)
	bindChairPickup(desk)
	bindChairReturn(desk)
end
for _, d in ipairs(desksFolder:GetChildren()) do bindDeskInteractions(d) end
desksFolder.ChildAdded:Connect(bindDeskInteractions)

-- ===== 2. TABLICA SZKOLNA =====
local boardSurf = props:FindFirstChild("TablicaSzkolna") and props.TablicaSzkolna:FindFirstChild("Surface")
if boardSurf then
	local boardLbl = boardSurf:FindFirstChild("BoardGui") and boardSurf.BoardGui:FindFirstChild("BoardText")
	local drawP = boardSurf:FindFirstChild("DrawBoardPrompt")
	local wipeP = boardSurf:FindFirstChild("WipeBoardPrompt")
	if drawP then
		drawP.Triggered:Connect(function(player)
			if not validatePrompt(player, boardSurf, drawP.MaxActivationDistance, "draw_board", 0.8) then return end
			if boardLbl then
				boardLbl.Text = "  ( ͡° ͜ʖ ͡°)   SALA 29 RZĄDZI!\n  [BAZGROŁY UCZNIA: " .. string.upper(player.DisplayName) .. "]"
				boardLbl.TextColor3 = Color3.fromRGB(255, 240, 150)
			end
			emitFX("chalk_draw", boardSurf.Position)
			completeTask(player, "draw_board")
		end)
	end
	if wipeP then
		wipeP.Triggered:Connect(function(player)
			if not validatePrompt(player, boardSurf, wipeP.MaxActivationDistance, "wipe_board", 0.8) then return end
			if boardLbl then
				boardLbl.Text = ""
				boardLbl.TextColor3 = Color3.fromRGB(238, 245, 236)
			end
			emitFX("chalk_wipe", boardSurf.Position)
			completeTask(player, "wipe_board")
		end)
	end
end

-- ===== 3. TABLICA INTERAKTYWNA =====
local smartScreen = props:FindFirstChild("TablicaInteraktywna") and props.TablicaInteraktywna:FindFirstChild("Screen")
if smartScreen then
	local hackP = smartScreen:FindFirstChild("HackBoardPrompt")
	local bg = smartScreen:FindFirstChild("SmartGui") and smartScreen.SmartGui:FindFirstChild("Bg")
	local txt = bg and bg:FindFirstChild("StatusText")
	if hackP then
		hackP.Triggered:Connect(function(player)
			if not validatePrompt(player, smartScreen, hackP.MaxActivationDistance, "hack_board", 1.0) then return end
			if bg then bg.BackgroundColor3 = Color3.fromRGB(8, 28, 12) end
			if txt then
				txt.Text = ">>> SYSTEM ZHAKOWANY <<<\nROOT@SALA29:~# ACCESS GRANTED\nHACKER: " .. string.upper(player.DisplayName)
				txt.TextColor3 = Color3.fromRGB(74, 222, 128)
			end
			emitFX("smartboard_hack", smartScreen.Position)
			completeTask(player, "hack_smartboard")
		end)
	end
end

-- ===== 4. ALARM PRÓBNY =====
local alarmModel = props:FindFirstChild("AlarmPozarowy")
if alarmModel and alarmModel.PrimaryPart then
	local alarmP = alarmModel.PrimaryPart:FindFirstChild("FireAlarmPrompt")
	local beacon = alarmModel:FindFirstChild("Beacon")
	local light = beacon and beacon:FindFirstChild("AlarmLight")
	local alarmActive = false
	if alarmP then
		alarmP.Triggered:Connect(function(player)
			if not validatePrompt(player, alarmModel.PrimaryPart, alarmP.MaxActivationDistance, "fire_alarm", 1.0) then return end
			completeTask(player, "fire_alarm")
			if alarmActive then return end
			alarmActive = true
			Workspace:SetAttribute("SchoolAlarmActive", true)
			task.delay(4.5, function() Workspace:SetAttribute("SchoolAlarmActive", false) end)
			noticeRemote:FireAllClients("ALARM PRÓBNY WŁĄCZONY W SALI 29!")
			local snd = Instance.new("Sound")
			snd.SoundId = "rbxassetid://9114224721"
			snd.Volume = 0.65
			snd.Looped = true
			snd.Parent = alarmModel.PrimaryPart
			pcall(function() snd:Play() end)
			task.spawn(function()
				for i = 1, 20 do
					if light then light.Brightness = (i % 2 == 0) and 4 or 0 end
					if beacon then beacon.Color = (i % 2 == 0) and Color3.fromRGB(255, 30, 30) or Color3.fromRGB(90, 15, 15) end
					task.wait(0.45)
				end
				if light then light.Brightness = 0 end
				snd:Stop()
				snd:Destroy()
				alarmActive = false
			end)
		end)
	end
end

-- ===== 5. GAŚNICA =====
local extModel = props:FindFirstChild("Gasnica")
if extModel and extModel.PrimaryPart then
	local extP = extModel.PrimaryPart:FindFirstChild("PickupExtinguisherPrompt")
	if extP then
		extP.Triggered:Connect(function(player)
			if not validatePrompt(player, extModel.PrimaryPart, extP.MaxActivationDistance, "pickup_ext", 0.5) then return end
			giveAndEquipProp(player, "Extinguisher")
			emitFX("pickup_prop", extModel.PrimaryPart.Position, "extinguisher")
			notify(player, "Trzymasz gaśnicę w ręku! Podejdź do nauczyciela i kliknij [LPM] lub [R].")
		end)
	end
end

-- ===== 6. DONICZKI Z KWIATKAMI =====
for i = 1, 3 do
	local m = props:FindFirstChild("DoniczkaKwiat_" .. i)
	if m and m.PrimaryPart then
		local eatP = m.PrimaryPart:FindFirstChild("EatFlowerPrompt")
		local pickP = m.PrimaryPart:FindFirstChild("PickupPotPrompt")
		local flower = m:FindFirstChild("Flower")
		if eatP then
			eatP.Triggered:Connect(function(player)
				if not validatePrompt(player, m.PrimaryPart, eatP.MaxActivationDistance, "eat_flower", 0.6) then return end
				if flower and flower.Transparency < 1 then
					flower.Transparency = 1
					task.delay(20, function() if flower and flower.Parent then flower.Transparency = 0 end end)
				end
				emitFX("flower_eat", m.PrimaryPart.Position)
				completeTask(player, "eat_flower")
			end)
		end
		if pickP then
			pickP.Triggered:Connect(function(player)
				if not validatePrompt(player, m.PrimaryPart, pickP.MaxActivationDistance, "pickup_pot", 0.5) then return end
				giveAndEquipProp(player, "Pot")
				emitFX("pickup_prop", m.PrimaryPart.Position, "flower")
				notify(player, "Trzymasz doniczkę w ręku! Podejdź do nauczyciela i kliknij [LPM] lub [R].")
			end)
		end
	end
end

-- ===== 7. BUTELKA WODY =====
local waterModel = props:FindFirstChild("ButelkaWody")
if waterModel and waterModel.PrimaryPart then
	local drinkP = waterModel.PrimaryPart:FindFirstChild("DrinkWaterPrompt")
	if drinkP then
		drinkP.Triggered:Connect(function(player)
			if not validatePrompt(player, waterModel.PrimaryPart, drinkP.MaxActivationDistance, "drink_water", 0.6) then return end
			player:SetAttribute("HasWaterInMouth", true)
			emitFX("pickup_prop", waterModel.PrimaryPart.Position, "water")
			notify(player, "Napiłeś się wody! Naciśnij [Q], aby wypluć na podłogę lub nauczyciela.")
		end)
	end
end

-- ===== 8. ZAPALNICZKA & ROBAKI =====
local lighterModel = props:FindFirstChild("Zapalniczka")
if lighterModel and lighterModel.PrimaryPart then
	local lP = lighterModel.PrimaryPart:FindFirstChild("PickupLighterPrompt")
	if lP then
		lP.Triggered:Connect(function(player)
			if not validatePrompt(player, lighterModel.PrimaryPart, lP.MaxActivationDistance, "pickup_lighter", 0.5) then return end
			player:SetAttribute("HasLighter", true)
			giveAndEquipProp(player, "Lighter")
			emitFX("lighter_toggle", lighterModel.PrimaryPart.Position, false)
			notify(player, "Trzymasz zapalniczkę! Kliknij [LPM] lub [R], żeby ją odpalić.")
		end)
	end
end

local function setBugModelState(m, visible)
	if not m then return end
	m:SetAttribute("BugBurned", not visible)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			if visible then
				local orig = d:GetAttribute("_origTransp")
				d.Transparency = (orig ~= nil) and orig or 0
			else
				if d:GetAttribute("_origTransp") == nil then
					d:SetAttribute("_origTransp", d.Transparency)
				end
				d.Transparency = 1
			end
		elseif d:IsA("ProximityPrompt") then
			d.Enabled = visible
		end
	end
end
do
	local gsRef = ReplicatedStorage:FindFirstChild("GameState")
	local gStartedRef = gsRef and gsRef:FindFirstChild("GameStarted")
	if gStartedRef then
		gStartedRef:GetPropertyChangedSignal("Value"):Connect(function()
			if gStartedRef.Value then
				for bi = 1, 4 do
					setBugModelState(props:FindFirstChild("Robak_" .. bi), true)
				end
			end
		end)
	end
end

local function bindBugPrompts(m)
	if not m or not m:IsA("Model") or not m.PrimaryPart then return end
	local body = m.PrimaryPart
	local burnP = body:FindFirstChild("BurnBugPrompt")
	if burnP and not burnP:GetAttribute("_dbqBound") then
		burnP:SetAttribute("_dbqBound", true)
		burnP.Style = Enum.ProximityPromptStyle.Custom
		burnP:SetAttribute("InteractionType", "bug")
		burnP:SetAttribute("InteractionBadge", "ROBAK")
		burnP.Triggered:Connect(function(player)
			if not validatePrompt(player, body, burnP.MaxActivationDistance, "burn_bug", 0.6) then return end
			if m:GetAttribute("BugBurned") == true then return end
			if player:GetAttribute("CarryingItem") ~= "Lighter" or player:GetAttribute("LighterLit") ~= true then
				notify(player, "Najpierw weź i odpal zapalniczkę ([LPM] lub [R])!")
				return
			end
			emitFX("bug_burn", body.Position)
			setBugModelState(m, false)
			completeTask(player, "burn_bug")
			giveAndEquipProp(player, "BurnedBug")
			notify(player, "Spaliłeś robaka i trzymasz go w ręku! Kliknij [LPM] lub [R] blisko nauczyciela.")
		end)
	end

	-- Nowa interakcja: [F] Przegonić robaka (lekka animacja ucieczki + chmurka kurzu + dźwięk!)
	local scareP = body:FindFirstChild("ScareBugPrompt")
	if not scareP then
		scareP = Instance.new("ProximityPrompt")
		scareP.Name = "ScareBugPrompt"
		scareP.ActionText = "Przegoń robaka"
		scareP.ObjectText = burnP and burnP.ObjectText or "Robak"
		scareP.KeyboardKeyCode = Enum.KeyCode.F
		scareP.HoldDuration = 0.25
		scareP.MaxActivationDistance = 8.5
		scareP.RequiresLineOfSight = false
		scareP.Style = Enum.ProximityPromptStyle.Custom
		scareP:SetAttribute("PromptCategory", "physical")
		scareP:SetAttribute("InteractionType", "bug")
		scareP:SetAttribute("InteractionBadge", "ROBAK")
		scareP.Parent = body
	end
	if not scareP:GetAttribute("_dbqBound") then
		scareP:SetAttribute("_dbqBound", true)
		scareP.Triggered:Connect(function(player)
			if not validatePrompt(player, body, scareP.MaxActivationDistance, "scare_bug", 0.6) then return end
			if m:GetAttribute("BugBurned") == true then return end
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			emitFX("bug_scare", body.Position)
			if _G.ScareBug then
				_G.ScareBug(m, hrp.Position)
			end
			notify(player, "Przegoniłeś robaka! Zwiał po podłodze.")
		end)
	end
end

for _, m in ipairs(CollectionService:GetTagged("LiveBug")) do
	bindBugPrompts(m)
end
for i = 1, 4 do
	local m = props:FindFirstChild("Robak_" .. i)
	if m then
		CollectionService:AddTag(m, "LiveBug")
		bindBugPrompts(m)
	end
end
CollectionService:GetInstanceAddedSignal("LiveBug"):Connect(bindBugPrompts)

-- ===== 9. BIURKO NAUCZYCIELA =====
local tDesk = desksFolder:FindFirstChild("BiurkoNauczyciela")
if tDesk then
	local anchor = tDesk.PrimaryPart or tDesk:FindFirstChildWhichIsA("BasePart", true)
	if anchor then
		local sitP = anchor:FindFirstChild("SitTeacherDeskPrompt")
		local moveP = anchor:FindFirstChild("MoveTeacherDeskPrompt")
		local burnP = anchor:FindFirstChild("BurnTeacherDeskPrompt")
		local deskMoved = false

		if sitP then
			sitP.Triggered:Connect(function(player)
				if not validatePrompt(player, anchor, sitP.MaxActivationDistance, "sit_tdesk", 0.5) then return end
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hrp and hum then
					local cf = tDesk:GetBoundingBox()
					hrp.CFrame = CFrame.new(cf.X, cf.Y + 2.8, cf.Z)
					hum.Sit = true
				end
				completeTask(player, "sit_teacher_desk")
			end)
		end

		if moveP then
			moveP.Triggered:Connect(function(player)
				if not validatePrompt(player, anchor, moveP.MaxActivationDistance, "move_tdesk", 0.8) then return end
				if not deskMoved then
					deskMoved = true
					local curCF = tDesk:GetBoundingBox()
					local targetCF = CFrame.new(-123.4, curCF.Y, -14.0) * (curCF - curCF.Position)
					tDesk:PivotTo(targetCF)
					emitFX("chair_place", targetCF.Position, 1)
				end
				completeTask(player, "move_teacher_desk")
			end)
		end

		if burnP then
			burnP.Triggered:Connect(function(player)
				if not validatePrompt(player, anchor, burnP.MaxActivationDistance, "burn_tdesk", 1.0) then return end
				if player:GetAttribute("CarryingItem") ~= "Lighter" or player:GetAttribute("LighterLit") ~= true then
					notify(player, "Najpierw weź i odpal zapalniczkę ([LPM] lub [R])!")
					return
				end
				-- FIX: wcześniej zmienna `cf` była nil -> crash!
				local deskCF = tDesk:GetBoundingBox()
				emitFX("desk_burn", deskCF.Position + Vector3.new(0, 1.4, 0))
				local fire = Instance.new("Fire")
				fire.Size = 8
				fire.Heat = 10
				fire.Parent = anchor
				local smoke = Instance.new("Smoke")
				smoke.Size = 6
				smoke.Opacity = 0.45
				smoke.Parent = anchor
				Debris:AddItem(fire, 12)
				Debris:AddItem(smoke, 12)
				-- Charred scorch mark trace on teacher's desk
				local scorch = Instance.new("Part")
				scorch.Name = "DeskScorchMark"
				scorch.Size = Vector3.new(2.2, 0.04, 1.6)
				scorch.Color = Color3.fromRGB(24, 22, 20)
				scorch.Material = Enum.Material.Slate
				scorch.Transparency = 0.15
				scorch.Anchored = true
				scorch.CanCollide = false
				scorch.CanTouch = false
				scorch.CanQuery = false
				scorch.CFrame = CFrame.new(deskCF.Position + Vector3.new(0, 1.44, 0)) * CFrame.Angles(0, math.rad(math.random(-20, 20)), 0)
				scorch.Parent = Workspace
				Debris:AddItem(scorch, 45)
				completeTask(player, "burn_teacher_desk")
			end)
		end

		-- Reset biurka i postawionych krzeseł między rundami
		local gsRef2 = ReplicatedStorage:FindFirstChild("GameState")
		local gStartedRef2 = gsRef2 and gsRef2:FindFirstChild("GameStarted")
		if gStartedRef2 then
			local origDeskPivot = tDesk:GetPivot()
			gStartedRef2:GetPropertyChangedSignal("Value"):Connect(function()
				if gStartedRef2.Value then
					if deskMoved then
						deskMoved = false
						tDesk:PivotTo(origDeskPivot)
					end
					table.clear(chairStacks)
					doorBlockedCount = 0
				end
			end)
		end
	end
end

-- ===== 10. UŻYWANIE TRZYMANEGO REKWIZYTU (LPM na Toolu LUB klawisz [R]) =====
performUseHeld = function(player, kind)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not kind or kind == "" then return end

	if kind == "Chair" then
		local placePos = hrp.Position + hrp.CFrame.LookVector * 3.2
		placePos = Vector3.new(placePos.X, -0.1, placePos.Z)

		local matchedStack = nil
		for _, st in ipairs(chairStacks) do
			local d = Vector3.new(st.pos.X - placePos.X, 0, st.pos.Z - placePos.Z).Magnitude
			if d < 4.5 then matchedStack = st break end
		end

		if matchedStack then
			matchedStack.height += 1
			local yOffset = (matchedStack.height - 1) * 1.65
			if not placeHeldChairModel(player, Vector3.new(matchedStack.pos.X, -0.1 + yOffset, matchedStack.pos.Z)) then
				spawnPlacedChair(Vector3.new(matchedStack.pos.X, -0.1 + yOffset, matchedStack.pos.Z), matchedStack.height)
			end
			removePropTool(player, "Chair")
			emitFX("chair_place", Vector3.new(matchedStack.pos.X, -0.1 + yOffset, matchedStack.pos.Z), matchedStack.height)
			notify(player, string.format("Wieża z krzeseł: wysokość %d / 3!", matchedStack.height))
			if matchedStack.height >= 3 then completeTask(player, "chair_tower") end
		else
			table.insert(chairStacks, { pos = placePos, height = 1 })
			if not placeHeldChairModel(player, placePos) then
				spawnPlacedChair(placePos, 1)
			end
			removePropTool(player, "Chair")
			emitFX("chair_place", placePos, 1)

			local door = Workspace:FindFirstChild("DrzwiMasywne")
			if door then
				local dCF = door:GetBoundingBox()
				if (placePos - dCF.Position).Magnitude < 10.5 then
					doorBlockedCount += 1
					notify(player, string.format("Krzesło pod drzwiami (%d / 2)!", doorBlockedCount))
					if doorBlockedCount >= 2 then completeTask(player, "block_door_chairs") end
				else
					notify(player, "Postawiłeś krzesło! Przynieś kolejne, aby zbudować wieżę.")
				end
			end
		end

	elseif kind == "Extinguisher" then
		if distToTeacher(player) > 14 then
			notify(player, "Podejdź bliżej nauczyciela, aby odpalić gaśnicę!")
			return
		end
		local tp = getTeacherPart()
		if tp then
			-- Pobierz pozycję dyszy trzymanej gaśnicy (strumień leci OD dyszy DO nauczyciela!)
			local extTool = char:FindFirstChild("Gaśnica")
			local nozzleTip = extTool and extTool:FindFirstChild("NozzleTip", true)
			local originPos = (nozzleTip and nozzleTip.WorldPosition) or (hrp.Position + hrp.CFrame.LookVector * 1.8 + Vector3.new(0, 0.5, 0))
			emitFX("extinguisher_spray", originPos, tp.Position, player.UserId)
		end
		removePropTool(player, "Extinguisher")
		completeTask(player, "extinguisher_teacher")

	elseif kind == "Pot" then
		if distToTeacher(player) > 20 then
			notify(player, "Podejdź bliżej nauczyciela, aby rzucić doniczką!")
			return
		end
		local tp = getTeacherPart()
		if tp then
			local proj = Instance.new("Part")
			proj.Size = Vector3.new(0.85, 0.85, 0.85)
			proj.Color = Color3.fromRGB(168, 86, 52)
			proj.Material = Enum.Material.Concrete
			proj.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 1, 0))
			proj.AssemblyLinearVelocity = (tp.Position - hrp.Position).Unit * 48 + Vector3.new(0, 8, 0)
			proj.Parent = Workspace
			Debris:AddItem(proj, 4)
		end
		removePropTool(player, "Pot")
		completeTask(player, "throw_pot_teacher")

	elseif kind == "BurnedBug" then
		if distToTeacher(player) > 20 then
			notify(player, "Podejdź bliżej nauczyciela, aby rzucić spalonym robakiem!")
			return
		end
		local tp = getTeacherPart()
		if tp then
			local proj = Instance.new("Part")
			proj.Size = Vector3.new(0.42, 0.22, 0.6)
			proj.Color = Color3.fromRGB(32, 24, 20)
			proj.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 1, 0))
			proj.AssemblyLinearVelocity = (tp.Position - hrp.Position).Unit * 45 + Vector3.new(0, 6, 0)
			proj.Parent = Workspace
			Debris:AddItem(proj, 4)
		end
		removePropTool(player, "BurnedBug")
		completeTask(player, "throw_bug_teacher")
	end
end

Players.PlayerRemoving:Connect(function(player)
	local chairModel = heldChairModels[player]
	if chairModel and chairModel.Parent then
		local originalDesk = desksFolder:FindFirstChild(chairModel:GetAttribute("OriginalDeskName") or "")
		if originalDesk then
			chairModel.Name = "KrzesloISO"
			chairModel.Parent = originalDesk
			if heldChairPivots[player] then chairModel:PivotTo(heldChairPivots[player]) end
			bindChairPickup(originalDesk)
		else
			chairModel.Parent = desksFolder
		end
	end
	heldChairModels[player] = nil
	heldChairPivots[player] = nil
	player:SetAttribute("HeldChairDeskName", "")
end)

local actionCooldown = {}
Players.PlayerRemoving:Connect(function(p) actionCooldown[p] = nil end)
actionRemote.OnServerEvent:Connect(function(player, action)
	if type(action) ~= "string" then return end
	local now = os.clock()
	if actionCooldown[player] and now - actionCooldown[player] < 0.2 then return end
	actionCooldown[player] = now
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	if action == "toggle_lighter" then
		if player:GetAttribute("CarryingItem") ~= "Lighter" then return end
		local tool = char and char:FindFirstChild("Zapalniczka")
		if tool then
			local nextLit = not (player:GetAttribute("LighterLit") == true)
			local fl = tool:FindFirstChild("LighterFlame", true)
			local pl = tool:FindFirstChild("FlameLight", true)
			if fl then fl.Enabled = nextLit end
			if pl then pl.Enabled = nextLit end
			player:SetAttribute("LighterLit", nextLit)
			emitFX("lighter_toggle", hrp.Position + hrp.CFrame.LookVector * 1.1 + Vector3.new(0, 0.4, 0), nextLit)
			notify(player, nextLit and "Zapalniczka odpalona! Teraz możesz podpalać." or "Zapalniczka zgaszona.")
		end
		return
	elseif action == "return_chair_to_desk" then
		returnHeldChairToDesk(player)
	elseif action == "use_or_place" then
		local carrying = player:GetAttribute("CarryingItem") or ""
		if carrying ~= "" and carrying ~= "Lighter" then
			performUseHeld(player, carrying)
		end
	elseif action == "spit_water" then
		if player:GetAttribute("HasWaterInMouth") ~= true then return end
		player:SetAttribute("HasWaterInMouth", false)

		if distToTeacher(player) <= 12 then
			local tp = getTeacherPart()
			if tp then
				emitFX("water_spit", hrp.Position + Vector3.new(0, 1.4, 0), tp.Position, true)
			end
			completeTask(player, "spit_water_teacher")
		else
			local puddlePos = Vector3.new(hrp.Position.X + hrp.CFrame.LookVector.X * 2.5, -0.05, hrp.Position.Z + hrp.CFrame.LookVector.Z * 2.5)
			local puddle = Instance.new("Part")
			puddle.Name = "WaterPuddle"
			puddle.Size = Vector3.new(2.8, 0.05, 2.8)
			puddle.Color = Color3.fromRGB(96, 185, 245)
			puddle.Material = Enum.Material.Glass
			puddle.Transparency = 0.35
			puddle.Anchored = true
			puddle.CanCollide = false
			puddle.CanTouch = false
			puddle.CanQuery = false
			puddle.CFrame = CFrame.new(puddlePos)
			CollectionService:AddTag(puddle, "WaterPuddle")
			puddle.Parent = Workspace
			Debris:AddItem(puddle, 35)
			emitFX("water_spit", hrp.Position + Vector3.new(0, 1.4, 0), puddlePos, false)
			completeTask(player, "spit_water_floor")
		end
	end
end)

-- ===== SKRZYNKA BEZPIECZNIKÓW: Wyłącz / Włącz prąd w Sali 29 =====
do
	local cw = Workspace:FindFirstChild("Classroom")
	local propsF = cw and cw:FindFirstChild("InteractiveProps")
	local fuseModel = propsF and propsF:FindFirstChild("SkrzynkaBezpiecznikow")
	local fuseBox = fuseModel and fuseModel.PrimaryPart
	local fusePrompt = fuseBox and fuseBox:FindFirstChild("TogglePowerPrompt")
	local lever = fuseModel and fuseModel:FindFirstChild("FuseLever")
	local statusLed = fuseModel and fuseModel:FindFirstChild("FuseStatusLed")
	if fusePrompt then
		fusePrompt.Style = Enum.ProximityPromptStyle.Custom
		fusePrompt:SetAttribute("PromptCategory", "sabotage")
		fusePrompt:SetAttribute("InteractionType", "power")
		fusePrompt:SetAttribute("InteractionBadge", "PRĄD")
		local function syncFuseVisual()
			local off = Workspace:GetAttribute("SchoolPowerOff") == true
			fusePrompt.ActionText = off and "Włącz prąd" or "Wyłącz prąd"
			if statusLed then
				statusLed.Color = off and Color3.fromRGB(220, 42, 36) or Color3.fromRGB(58, 210, 82)
			end
			if lever then
				local baseP = fuseBox.Position + Vector3.new(-0.30, -0.15, 0.45)
				lever.CFrame = CFrame.new(baseP) * CFrame.Angles(0, 0, off and math.rad(28) or math.rad(-25))
			end
		end
		syncFuseVisual()
		Workspace:GetAttributeChangedSignal("SchoolPowerOff"):Connect(syncFuseVisual)

		local lastToggle = 0
		fusePrompt.Triggered:Connect(function(player)
			if not validatePrompt(player, fuseBox, fusePrompt.MaxActivationDistance, "fuse_toggle", 0.9) then return end
			if os.clock() - lastToggle < 1.2 then return end
			lastToggle = os.clock()
			local nextOff = not (Workspace:GetAttribute("SchoolPowerOff") == true)
			Workspace:SetAttribute("SchoolPowerOff", nextOff)
			emitFX("fuse_flip", fuseBox.Position, nextOff)
			local infra = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("InfrastructureState")
			local computersOff = nextOff or (Workspace:GetAttribute("ComputersPowerOff") == true)
			if infra then
				infra:FireAllClients(computersOff, Workspace:GetAttribute("SchoolInternetOff") == true)
			end
			local Lighting = game:GetService("Lighting")
			if nextOff then
				if Lighting:GetAttribute("_origBright") == nil then
					Lighting:SetAttribute("_origBright", Lighting.Brightness)
					Lighting:SetAttribute("_origAmbient", Lighting.Ambient)
				end
				Lighting.Brightness = 0.45
				Lighting.Ambient = Color3.fromRGB(28, 18, 22)
				-- O(1) przez CollectionService (zero Workspace:GetDescendants!)
				for _, d in ipairs(CollectionService:GetTagged("ClassroomLight")) do
					if d:IsA("Light") and d.Parent then
						if d:GetAttribute("_origBright") == nil then d:SetAttribute("_origBright", d.Brightness) end
						d.Brightness = 0
					end
				end
				for _, d in ipairs(CollectionService:GetTagged("ClassroomLampNeon")) do
					if d:IsA("BasePart") and d.Parent then
						if d:GetAttribute("_origColor") == nil then d:SetAttribute("_origColor", d.Color) end
						d:SetAttribute("_wasLampNeon", true)
						d.Material = Enum.Material.SmoothPlastic
						d.Color = Color3.fromRGB(48, 52, 56)
					end
				end
				noticeRemote:FireAllClients(player.DisplayName .. " wyłączył prąd w Sali 29!")
				if _G.TeacherInvestigate then
					_G.TeacherInvestigate(Vector3.new(-109.2, 3.0, -25.8), "?!", 6.0)
				end
			else
				if Lighting:GetAttribute("_origBright") ~= nil then
					Lighting.Brightness = Lighting:GetAttribute("_origBright")
				end
				if Lighting:GetAttribute("_origAmbient") ~= nil then
					Lighting.Ambient = Lighting:GetAttribute("_origAmbient")
				end
				for _, d in ipairs(CollectionService:GetTagged("ClassroomLight")) do
					if d:IsA("Light") and d.Parent and d:GetAttribute("_origBright") ~= nil then
						d.Brightness = d:GetAttribute("_origBright")
					end
				end
				for _, d in ipairs(CollectionService:GetTagged("ClassroomLampNeon")) do
					if d:IsA("BasePart") and d.Parent and d:GetAttribute("_origColor") ~= nil then
						d.Material = Enum.Material.Neon
						d.Color = d:GetAttribute("_origColor")
					end
				end
				noticeRemote:FireAllClients("Prąd w Sali 29 przywrócony.")
			end
		end)
	end
end
