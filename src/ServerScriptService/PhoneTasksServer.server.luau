-- PhoneTasksServer: 20 zadań (3 tiery ryzyka), Borebar (100% -> 0% = śmierć z nudy), Teacher Rage (0% -> 100%), Charge-Shout [G]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local phoneChatRemote = remotes:WaitForChild("PhoneChat")
local phoneActionRemote = remotes:WaitForChild("PhoneAction")
local taskUpdateRemote = remotes:WaitForChild("TaskUpdate")
local fatigueUpdateRemote = remotes:WaitForChild("FatigueUpdate") -- teraz wysyła Boredom (100 -> 0)
local shoutRemote = remotes:WaitForChild("ShoutAction")
local noticeRemote = remotes:FindFirstChild("PlayerNotice")
if not noticeRemote then
	noticeRemote = Instance.new("RemoteEvent")
	noticeRemote.Name = "PlayerNotice"
	noticeRemote.Parent = remotes
end

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStartedValue = gs:WaitForChild("GameStarted")

local teacherRageVal = gs:FindFirstChild("TeacherRage")
if not teacherRageVal then
	teacherRageVal = Instance.new("NumberValue")
	teacherRageVal.Name = "TeacherRage"
	teacherRageVal.Value = 0
	teacherRageVal.Parent = gs
end

local MAX_DESK_NUMBER = 18

local function countDesks()
	local classroom = Workspace:FindFirstChild("Classroom")
	local desks = classroom and classroom:FindFirstChild("Decks")
	if desks then
		local n = 0
		for _, ch in ipairs(desks:GetChildren()) do
			if tonumber(string.match(ch.Name, "^BiurkoSzkolne_(%d+)$")) then n += 1 end
		end
		if n > 0 then return n end
	end
	return MAX_DESK_NUMBER
end

-- Nagrody Borebar wg poziomu ryzyka
local TIER_REWARD = { low = 12, medium = 25, high = 50 }
local TIER_CATCH = { low = 0.15, medium = 0.35, high = 0.60 }
local TIER_LABEL = { low = "MAŁE", medium = "ŚREDNIE", high = "DUŻE" }

-- Wszystkie 20 zadań z projektu gry
local TASK_POOL = {
	-- MAŁO RYZYKOWNE (+12%)
	{ id = "sit_teacher_desk", tier = "low", title = "[MAŁE] Usiądź na biurku nauczyciela" },
	{ id = "shutdown_pc", tier = "low", dynamicDesk = true, titleFmt = "[MAŁE] Wyłącz komputer nr %d" },
	{ id = "eat_flower", tier = "low", title = "[MAŁE] Urwij kwiatka z parapetu i go zjedz" },
	{ id = "photo_teacher_group", tier = "low", title = "[MAŁE] Zrób zdjęcie nauczycielowi i wyślij na grupę" },

	-- ŚREDNIO RYZYKOWNE (+25%)
	{ id = "block_door_chairs", tier = "medium", title = "[ŚREDNIE] Zablokuj drzwi krzesłami (min. 2)" },
	{ id = "draw_board", tier = "medium", title = "[ŚREDNIE] Narysuj bazgroły na tablicy" },
	{ id = "spit_water_floor", tier = "medium", title = "[ŚREDNIE] Napij się wody i wypluj ją na podłogę" },
	{ id = "burn_bug", tier = "medium", title = "[ŚREDNIE] Znajdź robaka i spal go zapalniczką" },
	{ id = "hack_smartboard", tier = "medium", title = "[ŚREDNIE] Zhakuj tablicę interaktywną" },
	{ id = "wipe_board", tier = "medium", title = "[ŚREDNIE] Wytrzyj tablicę szkolną" },
	{ id = "fire_alarm", tier = "medium", title = "[ŚREDNIE] Włącz przycisk alarmu próbnego" },

	-- DUŻO RYZYKOWNE (+50%)
	{ id = "chair_tower", tier = "high", title = "[DUŻE] Zbuduj wieżę z krzeseł (min. 3)" },
	{ id = "extinguisher_teacher", tier = "high", title = "[DUŻE] Weź gaśnicę i odpal ją na nauczyciela" },
	{ id = "call_police_assault", tier = "high", title = "[DUŻE] Zadzwoń na policję i zgłoś napaść w sali 29" },
	{ id = "spit_water_teacher", tier = "high", title = "[DUŻE] Napij się wody i wypluj ją na nauczyciela" },
	{ id = "throw_bug_teacher", tier = "high", title = "[DUŻE] Rzuć spalonym robakiem w nauczyciela" },
	{ id = "throw_pot_teacher", tier = "high", title = "[DUŻE] Rzuć doniczką w nauczyciela" },
	{ id = "burn_teacher_desk", tier = "high", title = "[DUŻE] Podpal biurko nauczyciela zapalniczką" },
	{ id = "call_kebab_big", tier = "high", title = "[DUŻE] Zadzwoń po dużego kebaba (Telefon)" },
	{ id = "move_teacher_desk", tier = "high", title = "[DUŻE] Przestaw biurko nauczyciela na środek sali" },
}

local TASK_BY_ID = {}
for _, t in ipairs(TASK_POOL) do
	TASK_BY_ID[t.id] = t
end

local playerTasks = {}    -- [player] = { tasks = { ... }, cooldownEnd = nil }
local playerBoredom = {}  -- [player] = 100..0 (0 = umiera z nudy!)
local gangbengHistory = {}

-- ===== EFEKTY TEACHER RAGE (>50% czerwone oczy, >75% wyłącza prąd, >=100% max szał + prąd OFF) =====
local CollectionService = game:GetService("CollectionService")
local lastPowerCutAt = 0

local function setClassroomPowerOff()
	if Workspace:GetAttribute("SchoolPowerOff") == true then return end
	if os.clock() - lastPowerCutAt < 12 then return end
	lastPowerCutAt = os.clock()
	Workspace:SetAttribute("SchoolPowerOff", true)
	local infra = remotes:FindFirstChild("InfrastructureState")
	if infra then
		infra:FireAllClients(true, Workspace:GetAttribute("SchoolInternetOff") == true)
	end
	-- Przygaś światła i lampy sufitowe w sali (O(1) przez CollectionService — zero GetDescendants!)
	local Lighting = game:GetService("Lighting")
	if Lighting:GetAttribute("_origBright") == nil then
		Lighting:SetAttribute("_origBright", Lighting.Brightness)
		Lighting:SetAttribute("_origAmbient", Lighting.Ambient)
	end
	Lighting.Brightness = 0.14
	Lighting.Ambient = Color3.fromRGB(10, 8, 10)
	for _, d in ipairs(CollectionService:GetTagged("ClassroomLight")) do
		if d:IsA("Light") and d.Parent then
			if d:GetAttribute("_origBright") == nil then
				d:SetAttribute("_origBright", d.Brightness)
			end
			d.Brightness = 0
		end
	end
	for _, d in ipairs(CollectionService:GetTagged("ClassroomLampNeon")) do
		if d:IsA("BasePart") and d.Parent then
			if d:GetAttribute("_origColor") == nil then
				d:SetAttribute("_origColor", d.Color)
			end
			d:SetAttribute("_wasLampNeon", true)
			d.Material = Enum.Material.SmoothPlastic
			d.Color = Color3.fromRGB(48, 52, 56)
		end
	end
	noticeRemote:FireAllClients("NAUCZYCIEL W SZALE WYŁĄCZYŁ PRĄD W SALI 29!")
end

Workspace:GetAttributeChangedSignal("SchoolPowerOff"):Connect(function()
	if Workspace:GetAttribute("SchoolPowerOff") == false then
		local Lighting = game:GetService("Lighting")
		if Lighting:GetAttribute("_origBright") ~= nil then
			Lighting.Brightness = Lighting:GetAttribute("_origBright")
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
	end
end)

local function updateTeacherVisuals(rage)
	local npc = Workspace:FindFirstChild("NauczycielR6")
	local head = npc and npc:FindFirstChild("Head")
	if not head then return end

	local eyesGlow = (rage > 50)
	local eyeL = head:FindFirstChild("RageEyeL")
	local eyeR = head:FindFirstChild("RageEyeR")
	local light = head:FindFirstChild("TeacherRageEyeLight")

	if eyesGlow then
		if not eyeL then
			eyeL = Instance.new("Part")
			eyeL.Name = "RageEyeL"
			eyeL.Size = Vector3.new(0.18, 0.14, 0.12)
			eyeL.Color = Color3.fromRGB(255, 24, 24)
			eyeL.Material = Enum.Material.Neon
			eyeL.CanCollide = false
			eyeL.Massless = true
			eyeL.CFrame = head.CFrame * CFrame.new(-0.20, 0.09, -0.56)
			local w = Instance.new("WeldConstraint")
			w.Part0 = head
			w.Part1 = eyeL
			w.Parent = eyeL
			eyeL.Parent = head
		end
		if not eyeR then
			eyeR = Instance.new("Part")
			eyeR.Name = "RageEyeR"
			eyeR.Size = Vector3.new(0.18, 0.14, 0.12)
			eyeR.Color = Color3.fromRGB(255, 24, 24)
			eyeR.Material = Enum.Material.Neon
			eyeR.CanCollide = false
			eyeR.Massless = true
			eyeR.CFrame = head.CFrame * CFrame.new(0.20, 0.09, -0.56)
			local w = Instance.new("WeldConstraint")
			w.Part0 = head
			w.Part1 = eyeR
			w.Parent = eyeR
			eyeR.Parent = head
		end
		if not light then
			light = Instance.new("PointLight")
			light.Name = "TeacherRageEyeLight"
			light.Color = Color3.fromRGB(255, 30, 30)
			light.Range = 14
			light.Brightness = 2.6
			light.Parent = head
		end
		eyeL.Transparency = 0
		eyeR.Transparency = 0
		light.Enabled = true
	else
		if eyeL then eyeL.Transparency = 1 end
		if eyeR then eyeR.Transparency = 1 end
		if light then light.Enabled = false end
	end

	if rage > 75 then
		setClassroomPowerOff()
	end
end

local function addTeacherRage(amount, caughtPlayer, reason)
	local prev = teacherRageVal.Value
	local nextVal = math.clamp(prev + amount, 0, 100)
	teacherRageVal.Value = nextVal
	updateTeacherVisuals(nextVal)
	if caughtPlayer and caughtPlayer.Parent then
		noticeRemote:FireClient(caughtPlayer, string.format("NAUCZYCIEL CIĘ PRZYŁAPAŁ! (+%d%% RAGE)%s", amount, reason and (" — " .. reason) or ""))
	end
	if prev <= 50 and nextVal > 50 then
		noticeRemote:FireAllClients("Oczy nauczyciela świecą na czerwono! (RAGE > 50%)")
	elseif prev < 100 and nextVal >= 100 then
		setClassroomPowerOff()
		noticeRemote:FireAllClients("RAGE 100%! NAUCZYCIEL WPADŁ W SZAŁ I ODCIĄŁ PRĄD!")
	end
end

_G.AddTeacherRage = addTeacherRage

teacherRageVal:GetPropertyChangedSignal("Value"):Connect(function()
	updateTeacherVisuals(teacherRageVal.Value)
end)

-- Losuj 3 zadania (1 mało, 1 średnio, 1 dużo ryzykowne) dla świetnego balansu ryzyko/nagroda
local function pickTasks()
	local maxDesk = countDesks()
	local byTier = { low = {}, medium = {}, high = {} }
	for _, t in ipairs(TASK_POOL) do
		table.insert(byTier[t.tier], t)
	end
	local chosen = {}
	for _, tier in ipairs({ "low", "medium", "high" }) do
		local list = byTier[tier]
		if #list > 0 then
			local item = list[math.random(1, #list)]
			if item.dynamicDesk then
				local deskNum = math.random(1, maxDesk)
				table.insert(chosen, {
					id = item.id,
					tier = tier,
					targetDesk = deskNum,
					title = string.format(item.titleFmt, deskNum),
					done = false,
				})
			else
				table.insert(chosen, {
					id = item.id,
					tier = tier,
					title = item.title,
					done = false,
				})
			end
		end
	end
	return chosen
end

local function sendTaskUpdate(player)
	local data = playerTasks[player]
	if not data then return end
	local remaining = 0
	if data.cooldownEnd then
		remaining = math.max(0, math.ceil(data.cooldownEnd - os.clock()))
	end
	taskUpdateRemote:FireClient(player, data.tasks, remaining)
end

_G.BoostBoredom = function(player, amount)
	if not player or not playerBoredom[player] then return end
	playerBoredom[player] = math.min(100, (playerBoredom[player] or 0) + (tonumber(amount) or 5))
	fatigueUpdateRemote:FireClient(player, math.floor(playerBoredom[player] + 0.5))
end

local function sendBoredomUpdate(player)
	local b = playerBoredom[player]
	if b == nil then return end
	fatigueUpdateRemote:FireClient(player, math.floor(b + 0.5))
end

local function addBoredom(player, delta)
	if not player or not player.Parent then return end
	playerBoredom[player] = math.clamp((playerBoredom[player] or 100) + delta, 0, 100)
	sendBoredomUpdate(player)
end

local function checkCaughtByTeacher(player, chance, label)
	local adjusted = chance
	if _G.IsTeacherLookingAt then
		local ok, seen = pcall(_G.IsTeacherLookingAt, player)
		if ok then
			adjusted = seen and math.min(0.95, chance + 0.12) or math.max(0.05, chance - 0.10)
		end
	end
	if math.random() <= adjusted then
		addTeacherRage(20, player, label)
		return true
	end
	return false
end

local function completeTask(player, taskId, deskNumber)
	if not player or not player.Parent or not gameStartedValue.Value then return end
	local data = playerTasks[player]
	if not data then return end

	local meta = TASK_BY_ID[taskId]
	local tier = meta and meta.tier or "low"
	local reward = TIER_REWARD[tier] or 12
	local catchChance = TIER_CATCH[tier] or 0.15

	local completedAssigned = false
	if not data.cooldownEnd then
		for _, t in ipairs(data.tasks) do
			local deskMatches = (t.targetDesk == nil) or (t.targetDesk == deskNumber)
			if t.id == taskId and deskMatches and not t.done then
				t.done = true
				completedAssigned = true
			end
		end
	end

	-- Nawet jeśli gracz zrobił zadanie z puli poza aktywną 3-ką, dajemy mniejszy bonus albo pełny gdy było na liście
	if completedAssigned then
		addBoredom(player, reward)
		noticeRemote:FireClient(player, string.format("ZADANIE WYKONANE (%s): +%d%% NUDA", TIER_LABEL[tier], reward))
		checkCaughtByTeacher(player, catchChance, meta and meta.title or taskId)

		local allDone = true
		for _, t in ipairs(data.tasks) do
			if not t.done then allDone = false break end
		end
		if allDone then
			data.cooldownEnd = os.clock() + 15
		end
		sendTaskUpdate(player)
	else
		-- Działanie sandboxowe spoza aktualnej listy: połowa nagrody Borebar + normalna szansa przyłapania
		addBoredom(player, math.floor(reward * 0.5))
		noticeRemote:FireClient(player, string.format("AKCJA WYKONANA: +%d%% NUDA", math.floor(reward * 0.5)))
		checkCaughtByTeacher(player, catchChance, "Przyłapany na akcji")
	end
end

_G.CompleteSchoolTask = completeTask

local function initPlayer(player)
	playerBoredom[player] = 100
	playerTasks[player] = {
		tasks = pickTasks(),
		cooldownEnd = nil,
	}
	player.CharacterAdded:Connect(function()
		-- Po odrodzeniu przywracamy Borebar na 100%
		playerBoredom[player] = 100
		sendBoredomUpdate(player)
	end)
	task.delay(0.5, function()
		if player.Parent then
			sendTaskUpdate(player)
			sendBoredomUpdate(player)
			for _, msg in ipairs(gangbengHistory) do
				phoneChatRemote:FireClient(player, "gangbeng", msg.senderId, msg.senderName, msg.text)
			end
		end
	end)
end

Players.PlayerAdded:Connect(initPlayer)
for _, p in ipairs(Players:GetPlayers()) do initPlayer(p) end

Players.PlayerRemoving:Connect(function(player)
	playerTasks[player] = nil
	playerBoredom[player] = nil
end)

-- Reset przy starcie nowej rundy
gameStartedValue:GetPropertyChangedSignal("Value"):Connect(function()
	if gameStartedValue.Value then
		teacherRageVal.Value = 0
		updateTeacherVisuals(0)
		for _, p in ipairs(Players:GetPlayers()) do
			playerBoredom[p] = 100
			playerTasks[p] = { tasks = pickTasks(), cooldownEnd = nil }
			sendBoredomUpdate(p)
			sendTaskUpdate(p)
		end
	end
end)

-- Główna pętla 1s:
-- • Borebar: -1% co sekundę; przy 0% gracz UMIERA Z NUDY
-- • Teacher Rage: -1 punkt co 10 sekund
-- • Cooldown nowych zadań
task.spawn(function()
	local rageDecayAcc = 0
	while true do
		task.wait(1)
		if not gameStartedValue.Value then
			continue
		end

		rageDecayAcc += 1
		if rageDecayAcc >= 10 then
			rageDecayAcc = 0
			if teacherRageVal.Value > 0 then
				teacherRageVal.Value = math.max(0, teacherRageVal.Value - 1)
				updateTeacherVisuals(teacherRageVal.Value)
			end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local b = (playerBoredom[player] or 100) - 1
				playerBoredom[player] = math.max(0, b)
				sendBoredomUpdate(player)

				if playerBoredom[player] <= 0 then
					hum.Health = 0
					noticeRemote:FireClient(player, "UMARŁEŚ Z NUDY! (BOREBAR = 0%)")
					noticeRemote:FireAllClients(player.DisplayName .. " umarł z nudy!")
				end
			end

			local data = playerTasks[player]
			if data and data.cooldownEnd then
				if os.clock() >= data.cooldownEnd then
					data.cooldownEnd = nil
					data.tasks = pickTasks()
				end
				sendTaskUpdate(player)
			end
		end
	end
end)

-- Filtrowanie wiadomości na grupie
local function filterText(sender, rawText)
	rawText = string.sub(tostring(rawText or ""), 1, 200)
	local ok, result = pcall(function()
		local filterResult = TextService:FilterStringAsync(rawText, sender.UserId)
		return filterResult:GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(result) == "string" then return result end
	return nil
end

local function isCameraAimedAtTeacher(camCF)
	local npc = Workspace:FindFirstChild("NauczycielR6")
	local head = npc and (npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart"))
	if not head then return false end
	local toNpc = head.Position - camCF.Position
	if toNpc.Magnitude > 42 then return false end
	return camCF.LookVector:Dot(toNpc.Unit) > 0.55
end

phoneChatRemote.OnServerEvent:Connect(function(sender, channel, targetUserId, rawText, photoFov)
	if channel == "photo" then
		if typeof(rawText) ~= "CFrame" then return end
		local fov = math.clamp(tonumber(photoFov) or 70, 40, 100)
		if targetUserId == "gangbeng" then
			local entry = { senderId = sender.UserId, senderName = sender.DisplayName, text = "", photoCFrame = rawText, photoFov = fov }
			table.insert(gangbengHistory, entry)
			if #gangbengHistory > 40 then table.remove(gangbengHistory, 1) end
			for _, recipient in ipairs(Players:GetPlayers()) do
				phoneChatRemote:FireClient(recipient, "gangbeng", sender.UserId, sender.DisplayName, "", 0, rawText, fov)
			end
			if isCameraAimedAtTeacher(rawText) then
				completeTask(sender, "photo_teacher_group")
			end
			return
		end
		if type(targetUserId) ~= "number" then return end
		local targetPlayer = Players:GetPlayerByUserId(targetUserId)
		if not targetPlayer or targetPlayer == sender then return end
		phoneChatRemote:FireClient(sender, "dm", sender.UserId, sender.DisplayName, "", targetPlayer.UserId, rawText, fov)
		phoneChatRemote:FireClient(targetPlayer, "dm", sender.UserId, sender.DisplayName, "", sender.UserId, rawText, fov)
		return
	end
	if type(rawText) ~= "string" then return end
	local trimmed = string.gsub(rawText, "^%s*(.-)%s*$", "%1")
	if trimmed == "" then return end
	local filtered = filterText(sender, trimmed)
	if not filtered then return end

	if channel == "gangbeng" then
		local entry = { senderId = sender.UserId, senderName = sender.DisplayName, text = filtered }
		table.insert(gangbengHistory, entry)
		if #gangbengHistory > 40 then table.remove(gangbengHistory, 1) end
		for _, p in ipairs(Players:GetPlayers()) do
			phoneChatRemote:FireClient(p, "gangbeng", sender.UserId, sender.DisplayName, filtered)
		end
	elseif channel == "dm" and type(targetUserId) == "number" then
		local targetPlayer = Players:GetPlayerByUserId(targetUserId)
		if not targetPlayer then return end
		phoneChatRemote:FireClient(sender, "dm", sender.UserId, sender.DisplayName, filtered, targetUserId)
		if targetPlayer ~= sender then
			phoneChatRemote:FireClient(targetPlayer, "dm", sender.UserId, sender.DisplayName, filtered, sender.UserId)
			if targetPlayer:GetAttribute("PhoneMuted") ~= true and _G.TeacherInvestigate and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
				_G.TeacherInvestigate(targetPlayer.Character.HumanoidRootPart.Position, "?", 3.0)
			end
		end
	end
end)

phoneActionRemote.OnServerEvent:Connect(function(player, action, arg)
	if action == "call" then
		if arg == "KEBAB" or arg == "KEBAB_BIG" then
			completeTask(player, "call_kebab_big")
			if _G.AddJournalRemark then _G.AddJournalRemark(player, "Zamówił kebaba na lekcję") end
		elseif arg == "POLICJA" or arg == "POLICE_ASSAULT" then
			completeTask(player, "call_police_assault")
		end
	end
end)

-- ===== CHARGE-SHOUT [G] (0-12% małe 11% | 13-50% średnie 33% | 51-100% duże 66%) =====
local shoutCooldowns = {}

local function playShoutAudioOnHead(head, volumeMult)
	local gameAudio = ReplicatedStorage:FindFirstChild("GameAudio")
	local soundsFolder = gameAudio and gameAudio:FindFirstChild("Sounds")
	local shoutTemplate = soundsFolder and soundsFolder:FindFirstChild("ShoutAudio")
	if not shoutTemplate or not shoutTemplate:IsA("AudioPlayer") or shoutTemplate.Asset == "" then
		return
	end
	local emitter = head:FindFirstChild("ShoutEmitter")
	if not emitter or not emitter:IsA("AudioEmitter") then
		emitter = Instance.new("AudioEmitter")
		emitter.Name = "ShoutEmitter"
		emitter.Parent = head
	end
	local wire = emitter:FindFirstChild("ShoutWire")
	if not wire or not wire:IsA("Wire") then
		wire = Instance.new("Wire")
		wire.Name = "ShoutWire"
		wire.Parent = emitter
	end
	wire.SourceInstance = shoutTemplate
	wire.TargetInstance = emitter
	shoutTemplate.Volume = math.clamp(0.4 + volumeMult * 1.4, 0.4, 1.8)
	shoutTemplate.TimePosition = 0
	shoutTemplate:Play()
end

shoutRemote.OnServerEvent:Connect(function(player, rawChargePct)
	if not gameStartedValue.Value then return end
	local now = os.clock()
	if shoutCooldowns[player] and now - shoutCooldowns[player] < 4.0 then
		return
	end
	shoutCooldowns[player] = now

	local pct = math.clamp(math.floor(tonumber(rawChargePct) or 10), 0, 100)
	local tier, catchChance, reward, shoutWord
	if pct <= 12 then
		tier, catchChance, reward, shoutWord = "low", 0.11, 12, "ehem..."
	elseif pct <= 50 then
		tier, catchChance, reward, shoutWord = "medium", 0.33, 25, "EJ! VICIOR!"
	else
		tier, catchChance, reward, shoutWord = "high", 0.66, 50, "VICIOOOOR!!!"
	end

	addBoredom(player, reward)
	local caught = checkCaughtByTeacher(player, catchChance, string.format("Krzyk %d%%", pct))
	if not caught then
		noticeRemote:FireClient(player, string.format("KRZYK %d%% (%s): +%d%% NUDA", pct, TIER_LABEL[tier], reward))
	end

	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	playShoutAudioOnHead(head, pct / 100)
	shoutRemote:FireAllClients(player, pct)

	local old = head:FindFirstChild("ShoutBubble")
	if old then old:Destroy() end

	local bb = Instance.new("BillboardGui")
	bb.Name = "ShoutBubble"
	bb.Size = UDim2.fromOffset(140 + pct, 38 + math.floor(pct * 0.2))
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = head
	bb.Parent = head

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = (tier == "high") and Color3.fromRGB(239, 68, 68) or ((tier == "medium") and Color3.fromRGB(245, 158, 11) or Color3.fromRGB(254, 240, 138))
	lbl.Text = shoutWord
	lbl.TextColor3 = (tier == "low") and Color3.fromRGB(15, 23, 42) or Color3.new(1, 1, 1)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = bb
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 10)
	task.delay(2.2, function() if bb.Parent then bb:Destroy() end end)
end)
