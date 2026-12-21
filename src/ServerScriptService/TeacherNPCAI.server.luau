-- TeacherNPCAI v3: Baza przy biurku + żywy idle + reakcyjne podchodzenie i animacja chodu (zero błędów fizyki)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local npc = Workspace:FindFirstChild("NauczycielR6")
if not npc then return end
local hrp = npc:FindFirstChild("HumanoidRootPart")
local head = npc:FindFirstChild("Head")
local torso = npc:FindFirstChild("Torso")
local lArm = npc:FindFirstChild("Left Arm")
local rArm = npc:FindFirstChild("Right Arm")
local lLeg = npc:FindFirstChild("Left Leg")
local rLeg = npc:FindFirstChild("Right Leg")
if not (hrp and head and torso and lArm and rArm and lLeg and rLeg) then return end
npc.PrimaryPart = hrp

-- Zapisz bazowe pozycje lokalne względem HumanoidRootPart + przypisz R6Details do najbliższej części R6
local basePivot = npc:GetPivot()
local basePos = basePivot.Position
local _, baseYaw = basePivot:ToEulerAnglesYXZ()

local limbs = { Head = head, Torso = torso, ["Left Arm"] = lArm, ["Right Arm"] = rArm, ["Left Leg"] = lLeg, ["Right Leg"] = rLeg }
local limbBaseRel = {}
local limbDetails = {}
for name, part in pairs(limbs) do
	limbBaseRel[name] = basePivot:ToObjectSpace(part.CFrame)
	limbDetails[name] = {}
end

local detFolder = npc:FindFirstChild("R6Details")
if detFolder then
	for _, d in ipairs(detFolder:GetDescendants()) do
		if d:IsA("BasePart") then
			local bestName, bestDist = "Torso", math.huge
			for name, part in pairs(limbs) do
				local dist = (d.Position - part.Position).Magnitude
				if dist < bestDist then
					bestDist = dist
					bestName = name
				end
			end
			local ownerPart = limbs[bestName]
			table.insert(limbDetails[bestName], {
				part = d,
				rel = ownerPart.CFrame:ToObjectSpace(d.CFrame),
			})
		end
	end
end

-- Zachowaj też oczy Rage jeśli PhoneTasksServer je utworzy później (przesuwane przez Head)
local function applyLimbPose(rootCF, name, offsetCF)
	local part = limbs[name]
	local targetCF = rootCF * limbBaseRel[name] * (offsetCF or CFrame.identity)
	part.CFrame = targetCF
	local dets = limbDetails[name]
	if dets then
		for _, item in ipairs(dets) do
			if item.part and item.part.Parent then
				item.part.CFrame = targetCF * item.rel
			end
		end
	end
end

-- Spójna papierowa karteczka ostrzegawcza nad głową (tylko podczas reakcji!)
local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local teacherRageVal = gs:WaitForChild("TeacherRage", 10)
local shoutRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShoutAction")

local alertGui = head:FindFirstChild("TeacherAlertBadge")
if alertGui then alertGui:Destroy() end
alertGui = Instance.new("BillboardGui")
alertGui.Name = "TeacherAlertBadge"
alertGui.Size = UDim2.fromOffset(40, 44)
alertGui.StudsOffset = Vector3.new(0, 2.4, 0)
alertGui.AlwaysOnTop = true
alertGui.Enabled = false
alertGui.Adornee = head
alertGui.Parent = head

local bg = Instance.new("Frame", alertGui)
bg.Name = "Bg"; bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = Color3.fromRGB(241, 235, 222)
bg.BorderSizePixel = 0; bg.Rotation = -4
Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 2)
local st = Instance.new("UIStroke", bg)
st.Name = "St"; st.Color = Color3.fromRGB(174, 36, 36); st.Thickness = 2.4
local lbl = Instance.new("TextLabel", bg)
lbl.Name = "Txt"; lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1
lbl.Text = "!"; lbl.TextColor3 = Color3.fromRGB(174, 36, 36); lbl.Font = Enum.Font.SpecialElite; lbl.TextSize = 26

-- Stan AI: "DESK_IDLE" (baza przy biurku), "INVESTIGATE" (podchodzi do wydarzenia), "RETURN" (wraca za biurko)
local currentPos = basePos
local currentYaw = baseYaw
local targetYaw = baseYaw
local aiMode = "DESK_IDLE"
local idlePose = "typing" -- "typing" | "scan" | "glasses" | "stare"
local nextIdleSwitch = os.clock() + 3.5
local investigateTarget = nil
local investigateLookAt = nil
local investigateUntil = 0
local alertUntil = 0
local alertPlayer = nil
local walkPhase = 0
local lastFootPos = basePos

-- Bezpieczne granice Sali 29 dla spaceru reakcyjnego (bez wchodzenia w ściany i ławki!)
local function clampToSala(pos)
	return Vector3.new(
		math.clamp(pos.X, -133.5, -108.5),
		basePos.Y,
		math.clamp(pos.Z, -36.5, -6.0)
	)
end

local function setAlert(symbol, col, duration, player)
	alertUntil = os.clock() + (duration or 3.4)
	alertPlayer = player
	st.Color = col
	lbl.Text = symbol
	lbl.TextColor3 = col
	alertGui.Enabled = true
end

local function goInvestigate(worldPos, lookAtPos, duration, symbol, player)
	investigateTarget = clampToSala(worldPos)
	investigateLookAt = lookAtPos or worldPos
	investigateUntil = os.clock() + (duration or 5.5)
	aiMode = "INVESTIGATE"
	if symbol then setAlert(symbol, Color3.fromRGB(174, 36, 36), duration or 4.0, player) end
end

local function findNearestPlayer()
	local nearest, bestDist = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		local pHrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if pHrp and hum and hum.Health > 0 then
			local d = (pHrp.Position - currentPos).Magnitude
			if d < bestDist then bestDist = d; nearest = p end
		end
	end
	return nearest, bestDist
end

-- LOS helper (używany przez PhoneTasksServer)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
_G.IsTeacherLookingAt = function(player)
	if not player or not player.Character then return false end
	local pHrp = player.Character:FindFirstChild("HumanoidRootPart")
	if not pHrp then return false end
	local origin = head.Position
	local toPlayer = pHrp.Position - origin
	local dist = toPlayer.Magnitude
	if dist > 65 then return false end
	if dist < 5 then return true end
	local lookDir = CFrame.Angles(0, currentYaw, 0).LookVector
	if lookDir:Dot(toPlayer.Unit) < 0.25 then return false end
	rayParams.FilterDescendantsInstances = { npc, player.Character }
	return Workspace:Raycast(origin, toPlayer, rayParams) == nil
end

-- Reakcja na krzyk [G] — podejdź bliżej ucznia (nie przez całą salę przez ławki, tylko korytarzem!)
shoutRemote.OnServerEvent:Connect(function(player)
	if not gameStarted.Value then return end
	local pHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if pHrp then
		local approach = Vector3.new(pHrp.Position.X, basePos.Y, math.min(pHrp.Position.Z - 4.0, -14.0))
		goInvestigate(approach, pHrp.Position, 5.2, "!", player)
	else
		setAlert("!", Color3.fromRGB(174, 36, 36), 3.4, player)
	end
end)

-- Reakcja na wyłączony prąd / bezpieczniki -> idzie do skrzynki bezpieczników!
Workspace:GetAttributeChangedSignal("SchoolPowerOff"):Connect(function()
	if not gameStarted.Value then return end
	if Workspace:GetAttribute("SchoolPowerOff") == true then
		goInvestigate(Vector3.new(-109.2, basePos.Y, -25.8), Vector3.new(-104.9, 5.0, -25.8), 6.2, "?!", nil)
	end
end)

-- Reakcja na alarm próbny
Workspace:GetAttributeChangedSignal("SchoolAlarmActive"):Connect(function()
	if not gameStarted.Value then return end
	if Workspace:GetAttribute("SchoolAlarmActive") == true then
		goInvestigate(Vector3.new(-109.5, basePos.Y, -29.2), Vector3.new(-105.0, 5.0, -29.2), 5.8, "?!", nil)
	end
end)

-- Reakcja na wzrost Rage (wysoki Rage = nauczyciel podchodzi w stronę najbliższego ucznia / tablicy!)
local lastRage = teacherRageVal and teacherRageVal.Value or 0
if teacherRageVal then
	teacherRageVal:GetPropertyChangedSignal("Value"):Connect(function()
		local r = teacherRageVal.Value
		if r > lastRage and gameStarted.Value then
			local nearest = findNearestPlayer()
			local pHrp = nearest and nearest.Character and nearest.Character:FindFirstChild("HumanoidRootPart")
			if pHrp and r >= 40 then
				local approach = Vector3.new(pHrp.Position.X, basePos.Y, math.clamp(pHrp.Position.Z - 4.5, -35, -14))
				goInvestigate(approach, pHrp.Position, 4.8, "!", nearest)
			else
				setAlert("!", Color3.fromRGB(174, 36, 36), 3.2, nearest)
			end
		end
		lastRage = r
	end)
end

-- API opcjonalne dla innych skryptów serwerowych (np. hakowanie tablicy)
_G.TeacherInvestigate = function(worldPos, label, duration)
	if not gameStarted.Value then return end
	goInvestigate(worldPos, worldPos, duration or 5.0, label or "?", nil)
end

local function lerpAngle(a, b, t)
	local diff = math.atan2(math.sin(b - a), math.cos(b - a))
	return a + diff * math.clamp(t, 0, 1)
end

local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	local targetStep = gameStarted.Value and 0.033 or 0.10 -- 30 Hz w trakcie lekcji, 10 Hz w lobby
	if accum < targetStep then return end
	local stepDt = accum
	accum = 0

	local now = os.clock()
	local rage = teacherRageVal and teacherRageVal.Value or 0
	local angry = (rage > 50)
	local furious = (rage >= 75)
	local isMoving = false

	-- 1. Logika stanów AI
	if aiMode == "INVESTIGATE" then
		if now >= investigateUntil or not gameStarted.Value then
			aiMode = "RETURN"
		elseif investigateTarget then
			local toTarget = Vector3.new(investigateTarget.X - currentPos.X, 0, investigateTarget.Z - currentPos.Z)
			if toTarget.Magnitude > 0.35 then
				local spd = furious and 7.2 or (angry and 6.0 or 4.8)
				local step = math.min(toTarget.Magnitude, spd * stepDt)
				currentPos += toTarget.Unit * step
				targetYaw = math.atan2(-toTarget.X, -toTarget.Z)
				isMoving = true
			elseif investigateLookAt then
				local lookDir = investigateLookAt - currentPos
				if lookDir.Magnitude > 0.3 then
					targetYaw = math.atan2(-lookDir.X, -lookDir.Z)
				end
			end
		end
	elseif aiMode == "RETURN" then
		local toBase = Vector3.new(basePos.X - currentPos.X, 0, basePos.Z - currentPos.Z)
		if toBase.Magnitude > 0.25 then
			local spd = 4.5
			local step = math.min(toBase.Magnitude, spd * stepDt)
			currentPos += toBase.Unit * step
			targetYaw = math.atan2(-toBase.X, -toBase.Z)
			isMoving = true
		else
			currentPos = basePos
			targetYaw = baseYaw
			aiMode = "DESK_IDLE"
			nextIdleSwitch = now + 2.5
		end
	else -- DESK_IDLE: baza przy biurku + żywe animacje (pisanie, rozglądanie, okulary, wpatrywanie!)
		if now >= nextIdleSwitch then
			local rRoll = math.random()
			if angry and rRoll < 0.48 then
				idlePose = "stare"
				nextIdleSwitch = now + math.random(22, 38) / 10
			elseif rRoll < 0.36 then
				idlePose = "typing"
				nextIdleSwitch = now + math.random(40, 68) / 10
			elseif rRoll < 0.68 then
				idlePose = "scan"
				nextIdleSwitch = now + math.random(30, 50) / 10
			else
				idlePose = "glasses"
				nextIdleSwitch = now + 2.2
			end
			if idlePose == "scan" then
				targetYaw = baseYaw + math.rad(math.random(-54, 54))
			elseif idlePose == "stare" then
				local nearest = findNearestPlayer()
				local pHrp = nearest and nearest.Character and nearest.Character:FindFirstChild("HumanoidRootPart")
				if pHrp then
					local d = pHrp.Position - currentPos
					targetYaw = math.atan2(-d.X, -d.Z)
				end
			else
				targetYaw = baseYaw + math.rad(math.random(-14, 14))
			end
		end
	end

	-- Ukryj karteczkę po czasie alertu
	if now >= alertUntil and alertGui.Enabled then
		alertGui.Enabled = false
		alertPlayer = nil
	end

	-- 2. Obrót płynny
	local turnSpd = furious and 6.4 or (angry and 5.0 or (isMoving and 5.2 or 2.8))
	currentYaw = lerpAngle(currentYaw, targetYaw, stepDt * turnSpd)

	-- 3. Animacja kończyn (chód albo żywy idle przy biurku!)
	local breath = math.sin(now * (angry and 3.2 or 1.9)) * 0.032
	local bob = breath
	local headOff = CFrame.identity
	local torsoOff = CFrame.identity
	local lArmOff = CFrame.identity
	local rArmOff = CFrame.identity
	local lLegOff = CFrame.identity
	local rLegOff = CFrame.identity

	if isMoving then
		walkPhase += stepDt * (furious and 11.0 or (angry and 9.2 or 7.5))
		local swing = math.sin(walkPhase)
		bob = math.abs(math.cos(walkPhase)) * 0.09
		lLegOff = CFrame.new(0, 0.4, 0) * CFrame.Angles(swing * 0.52, 0, 0) * CFrame.new(0, -0.4, 0)
		rLegOff = CFrame.new(0, 0.4, 0) * CFrame.Angles(-swing * 0.52, 0, 0) * CFrame.new(0, -0.4, 0)
		lArmOff = CFrame.new(0, 0.5, 0) * CFrame.Angles(-swing * 0.42, 0, 0) * CFrame.new(0, -0.5, 0)
		rArmOff = CFrame.new(0, 0.5, 0) * CFrame.Angles(swing * 0.42, 0, 0) * CFrame.new(0, -0.5, 0)
		headOff = CFrame.Angles(0, math.sin(walkPhase * 0.5) * 0.08, 0)
	elseif aiMode == "INVESTIGATE" then
		-- Zatrzymał się przy miejscu zdarzenia: pochylona głowa, ręce na biodrach / groźny gest
		headOff = CFrame.Angles(math.rad(-6), math.sin(now * 2.2) * 0.25, 0)
		rArmOff = CFrame.new(0, 0.5, 0) * CFrame.Angles(math.rad(34) + math.sin(now * 3.0) * 0.06, 0, 0) * CFrame.new(0, -0.5, 0)
		lArmOff = CFrame.new(0, 0.5, 0) * CFrame.Angles(math.rad(12), 0, 0) * CFrame.new(0, -0.5, 0)
	else
		if idlePose == "typing" then
			-- Praca przy laptopie / dzienniku (naturalnie pochylone przedramiona do przodu!)
			local tapL = math.sin(now * 10.5) * 0.045
			local tapR = math.cos(now * 11.8) * 0.045
			headOff = CFrame.Angles(math.rad(10), math.sin(now * 0.9) * 0.07, 0)
			torsoOff = CFrame.Angles(math.rad(3), 0, 0)
			lArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(36) + tapL, 0, 0) * CFrame.new(0, -0.55, 0)
			rArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(36) + tapR, 0, 0) * CFrame.new(0, -0.55, 0)
		elseif idlePose == "glasses" then
			-- Poprawianie okularów prawą ręką
			local lift = math.sin(math.clamp((now - (nextIdleSwitch - 2.2)) / 2.2, 0, 1) * math.pi)
			headOff = CFrame.Angles(math.rad(4 * lift), math.rad(8 * lift), 0)
			rArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(68 * lift), 0, 0) * CFrame.new(0, -0.55, 0)
			lArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(8), 0, 0) * CFrame.new(0, -0.55, 0)
		elseif idlePose == "stare" then
			-- Podejrzliwe wpatrywanie się w stronę ucznia
			headOff = CFrame.Angles(math.rad(4), math.sin(now * 1.4) * 0.05, math.rad(3))
			torsoOff = CFrame.Angles(math.rad(3), 0, 0)
			lArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(14), 0, 0) * CFrame.new(0, -0.55, 0)
			rArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(14), 0, 0) * CFrame.new(0, -0.55, 0)
		else -- "scan"
			headOff = CFrame.Angles(math.sin(now * 1.1) * 0.04, math.sin(now * 1.4) * 0.14, 0)
			lArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(4) + breath * 1.5, 0, 0) * CFrame.new(0, -0.55, 0)
			rArmOff = CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(4) - breath * 1.5, 0, 0) * CFrame.new(0, -0.55, 0)
		end
	end

	local rootCF = CFrame.new(currentPos.X, basePos.Y + bob, currentPos.Z) * CFrame.Angles(0, currentYaw, 0)
	hrp.CFrame = rootCF
	applyLimbPose(rootCF, "Torso", torsoOff)
	applyLimbPose(rootCF, "Head", headOff)
	applyLimbPose(rootCF, "Left Arm", lArmOff)
	applyLimbPose(rootCF, "Right Arm", rArmOff)
	applyLimbPose(rootCF, "Left Leg", lLegOff)
	applyLimbPose(rootCF, "Right Leg", rLegOff)
end)
