local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ROUND_DURATION = 300 -- 300 sekund (5 minut)

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local startRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StartGame")

local function ensureValue(parent, className, name, default)
	local obj = parent:FindFirstChild(name)
	if not obj then
		obj = Instance.new(className)
		obj.Name = name
		obj.Value = default
		obj.Parent = parent
	end
	return obj
end

local roundDurationVal = ensureValue(gs, "IntValue", "RoundDuration", ROUND_DURATION)
roundDurationVal.Value = ROUND_DURATION
local roundTimeLeftVal = ensureValue(gs, "IntValue", "RoundTimeLeft", ROUND_DURATION)
local roundPhaseVal = ensureValue(gs, "StringValue", "RoundPhase", "LOBBY")
local roundToken = 0

local function getAvailableDeskNumbers()
	local list = {}
	local classroom = Workspace:FindFirstChild("Classroom")
	local desks = classroom and classroom:FindFirstChild("Decks")
	if desks then
		for _, ch in ipairs(desks:GetChildren()) do
			local n = tonumber(string.match(ch.Name, "^BiurkoSzkolne_(%d+)$"))
			if n then table.insert(list, n) end
		end
	end
	if #list == 0 then
		for i = 1, 18 do table.insert(list, i) end
	end
	table.sort(list)
	return list
end

local usedDesks = {} -- [deskNum] = player

local function assignDesk(player)
	if player:GetAttribute("AssignedDeskNumber") then
		return
	end
	local all = getAvailableDeskNumbers()
	local free = {}
	for _, n in ipairs(all) do
		if not usedDesks[n] then
			table.insert(free, n)
		end
	end
	local pool = (#free > 0) and free or all
	local chosen = pool[math.random(1, #pool)]
	usedDesks[chosen] = player

	local padded = string.format("%02d", chosen)
	player:SetAttribute("AssignedDeskNumber", chosen)
	player:SetAttribute("AssignedDeskId", "BiurkoSzkolne_" .. chosen)
end

local function startGameRound()
	if gameStarted.Value then return end
	roundToken += 1
	local myToken = roundToken

	usedDesks = {}
	roundDurationVal.Value = ROUND_DURATION
	roundTimeLeftVal.Value = ROUND_DURATION
	roundPhaseVal.Value = "PLAYING"
	Workspace:SetAttribute("SchoolPowerOff", false)
	Workspace:SetAttribute("SchoolInternetOff", false)
	local rageVal = gs:FindFirstChild("TeacherRage")
	if rageVal then rageVal.Value = 0 end
	gameStarted.Value = true

	local allPlayers = Players:GetPlayers()
	for idx, p in ipairs(allPlayers) do
		p:SetAttribute("AssignedDeskNumber", nil)
		p:SetAttribute("AssignedDeskId", nil)
		assignDesk(p)
		-- Postaw gracza wewnątrz Sali 29 (obok drzwi / środka sali), z twarzą w stronę biurka nauczyciela
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local col = ((idx - 1) % 3) - 1
			local row = math.floor((idx - 1) / 3)
			local spawnPos = Vector3.new(-118 + col * 3.2, 3.0, -14 + row * 3.0)
			local lookAt = Vector3.new(-123, 3.0, -32)
			hrp.CFrame = CFrame.new(spawnPos, lookAt)
		end
	end

	task.spawn(function()
		local endTime = os.clock() + ROUND_DURATION
		while myToken == roundToken and gameStarted.Value do
			local remaining = math.max(0, math.ceil(endTime - os.clock()))
			if roundTimeLeftVal.Value ~= remaining then
				roundTimeLeftVal.Value = remaining
			end
			if remaining <= 0 then
				break
			end
			task.wait(0.25)
		end

		if myToken == roundToken and gameStarted.Value then
			roundTimeLeftVal.Value = 0
			roundPhaseVal.Value = "ENDED"
			Workspace:SetAttribute("SchoolPowerOff", false)
			local rageVal = gs:FindFirstChild("TeacherRage")
			if rageVal then rageVal.Value = 0 end
			gameStarted.Value = false
			task.delay(6, function()
				if myToken == roundToken and roundPhaseVal.Value == "ENDED" then
					roundPhaseVal.Value = "LOBBY"
					roundTimeLeftVal.Value = ROUND_DURATION
				end
			end)
		end
	end)
end

startRemote.OnServerEvent:Connect(function()
	startGameRound()
end)

Players.PlayerAdded:Connect(function(player)
	if gameStarted.Value then
		assignDesk(player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local num = player:GetAttribute("AssignedDeskNumber")
	if num and usedDesks[num] == player then
		usedDesks[num] = nil
	end
end)

_G.StartSchoolGameRound = startGameRound
