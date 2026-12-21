-- BugWanderServer v2: CollectionService ("LiveBug"), cache RaycastParams, adaptacyjny tick + ucieczka po przegonieniu [F]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local cw = Workspace:WaitForChild("Classroom", 10)
local props = cw and cw:WaitForChild("InteractiveProps", 10)
local gs = ReplicatedStorage:FindFirstChild("GameState")
local gameStarted = gs and gs:FindFirstChild("GameStarted")

local MIN_X, MAX_X = -135.5, -108.5
local MIN_Z, MAX_Z = -35.5, 5.5
local FLOOR_Y = 0.09

local bugs = {}
local bugByModel = {}

local function makeBugEntry(m)
	if not m or not m:IsA("Model") or bugByModel[m] then return end
	local body = m.PrimaryPart or m:FindFirstChild("BugBody")
	if not body then return end
	m.PrimaryPart = body
	local pos = body.Position
	local startPos = Vector3.new(math.clamp(pos.X, MIN_X, MAX_X), FLOOR_Y, math.clamp(pos.Z, MIN_Z, MAX_Z))
	local yaw = math.random() * math.pi * 2
	m:PivotTo(CFrame.new(startPos) * CFrame.Angles(0, yaw, 0))

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = props and { m, props } or { m }
	rp.RespectCanCollide = true

	local entry = {
		model = m,
		pos = startPos,
		yaw = yaw,
		targetYaw = yaw,
		speed = math.random(9, 16) / 10,
		baseSpeed = math.random(9, 16) / 10,
		nextTurnAt = os.clock() + math.random(12, 34) / 10,
		pauseUntil = 0,
		scaredUntil = 0,
		rayParams = rp,
	}
	bugByModel[m] = entry
	table.insert(bugs, entry)
end

for _, m in ipairs(CollectionService:GetTagged("LiveBug")) do
	makeBugEntry(m)
end
if props then
	for i = 1, 4 do
		local m = props:FindFirstChild("Robak_" .. i)
		if m then
			CollectionService:AddTag(m, "LiveBug")
			makeBugEntry(m)
		end
	end
end
CollectionService:GetInstanceAddedSignal("LiveBug"):Connect(makeBugEntry)
CollectionService:GetInstanceRemovedSignal("LiveBug"):Connect(function(inst)
	local e = bugByModel[inst]
	if e then
		bugByModel[inst] = nil
		for i = #bugs, 1, -1 do
			if bugs[i] == e then table.remove(bugs, i) break end
		end
	end
end)

-- API do przeganiania robaka (wywoływane z ClassroomGameplayServer)
_G.ScareBug = function(model, awayFromPos)
	local b = bugByModel[model]
	if not b or not b.model.Parent then return false end
	local now = os.clock()
	local away = Vector3.new(b.pos.X - awayFromPos.X, 0, b.pos.Z - awayFromPos.Z)
	if away.Magnitude < 0.05 then away = Vector3.new(math.random(-10, 10), 0, math.random(-10, 10)) end
	local unit = away.Unit
	b.targetYaw = math.atan2(-unit.X, -unit.Z) + math.rad(math.random(-22, 22))
	b.yaw = b.targetYaw
	b.scaredUntil = now + 2.6
	b.pauseUntil = 0
	b.speed = 6.2
	b.nextTurnAt = now + 2.6
	return true
end

local function lerpAngle(a, b, t)
	local diff = math.atan2(math.sin(b - a), math.cos(b - a))
	return a + diff * math.clamp(t, 0, 1)
end

local function hasNearbyPlayer()
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - Vector3.new(-122, 2, -16)).Magnitude < 55 then
			return true
		end
	end
	return false
end

local lastStep = os.clock()
task.spawn(function()
	while true do
		local inRound = (gameStarted == nil) or gameStarted.Value
		local interval = (inRound and hasNearbyPlayer()) and 0.1 or 0.35
		task.wait(interval)

		local now = os.clock()
		local stepDt = math.clamp(now - lastStep, 0.05, 0.4)
		lastStep = now

		for i = #bugs, 1, -1 do
			local b = bugs[i]
			if not b.model.Parent or not b.model.PrimaryPart then
				bugByModel[b.model] = nil
				table.remove(bugs, i)
				continue
			end
			if b.model:GetAttribute("BugBurned") == true then
				continue
			end

			if now < b.scaredUntil then
				b.speed = 6.2
			elseif b.speed > b.baseSpeed + 0.2 then
				b.speed = b.baseSpeed
			end

			if now < b.pauseUntil then
				b.yaw = lerpAngle(b.yaw, b.targetYaw, stepDt * 3.0)
				b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, b.yaw, 0))
			else
				if now >= b.nextTurnAt then
					if math.random() < 0.24 then
						b.pauseUntil = now + math.random(6, 16) / 10
						b.nextTurnAt = b.pauseUntil + math.random(14, 34) / 10
					else
						b.targetYaw = b.yaw + math.rad(math.random(-110, 110))
						b.baseSpeed = math.random(9, 18) / 10
						b.speed = b.baseSpeed
						b.nextTurnAt = now + math.random(12, 32) / 10
					end
				end

				b.yaw = lerpAngle(b.yaw, b.targetYaw, stepDt * (now < b.scaredUntil and 10 or 4.5))
				local fwd = CFrame.Angles(0, b.yaw, 0).LookVector
				local nextPos = b.pos + fwd * (b.speed * stepDt)

				local blocked = (nextPos.X < MIN_X or nextPos.X > MAX_X or nextPos.Z < MIN_Z or nextPos.Z > MAX_Z)
				if not blocked then
					local hit = Workspace:Raycast(Vector3.new(b.pos.X, FLOOR_Y + 0.25, b.pos.Z), fwd * 1.15, b.rayParams)
					if hit and hit.Instance and hit.Instance.Position.Y > 0.25 then
						blocked = true
					end
				end

				if blocked then
					b.targetYaw = b.yaw + math.rad(math.random(110, 200))
					b.nextTurnAt = now + 0.9
				else
					b.pos = Vector3.new(nextPos.X, FLOOR_Y, nextPos.Z)
				end
				b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, b.yaw, 0))
			end
		end
	end
end)
