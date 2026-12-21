local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local teacherRageVal = gs:WaitForChild("TeacherRage", 10)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local randomEventUI = remotes:WaitForChild("RandomEventUI")
local eDziennikSync = remotes:WaitForChild("EDziennikSync")
local cikCiokAction = remotes:WaitForChild("CikCiokAction")
local noticeRemote = remotes:WaitForChild("PlayerNotice")
local infraRemote = remotes:FindFirstChild("InfrastructureState")

-- =========================================================================
-- 1. e-DZIENNIK (oceny, uwagi, frekwencja każdego gracza)
-- =========================================================================
local journals = {} -- [userId] = { name = string, grades = {number}, remarks = {string}, attendance = "Obecny" }

local function serializeJournals()
	local out = {}
	for uid, data in pairs(journals) do
		out[tostring(uid)] = {
			name = data.name,
			grades = data.grades,
			remarks = data.remarks,
			attendance = data.attendance,
		}
	end
	return out
end

local function broadcastJournals()
	eDziennikSync:FireAllClients(serializeJournals())
end

local function ensureJournal(player)
	if not player then return nil end
	if not journals[player.UserId] then
		journals[player.UserId] = {
			name = player.DisplayName,
			grades = { 3 },
			remarks = {},
			attendance = "Obecny",
		}
	end
	return journals[player.UserId]
end

_G.AddJournalGrade = function(player, grade)
	local j = ensureJournal(player)
	if not j then return end
	table.insert(j.grades, grade)
	if #j.grades > 12 then table.remove(j.grades, 1) end
	broadcastJournals()
end

_G.AddJournalRemark = function(player, text)
	local j = ensureJournal(player)
	if not j then return end
	table.insert(j.remarks, tostring(text))
	if #j.remarks > 10 then table.remove(j.remarks, 1) end
	broadcastJournals()
end

Players.PlayerAdded:Connect(function(p)
	ensureJournal(p)
	task.delay(1, function()
		if p.Parent then
			eDziennikSync:FireClient(p, serializeJournals())
		end
	end)
end)
for _, p in ipairs(Players:GetPlayers()) do
	ensureJournal(p)
end
Players.PlayerRemoving:Connect(function(p)
	journals[p.UserId] = nil
	broadcastJournals()
end)

-- =========================================================================
-- 2. SPRAWDZIAN NA CZAS (45s w phpMyAdmin)
-- =========================================================================
local QUIZ_STUDENTS = {
	{ id = 1, name = "Gabryś" },
	{ id = 2, name = "Wojtek" },
	{ id = 3, name = "Tomek" },
	{ id = 4, name = "Dawid" },
	{ id = 5, name = "Filip" },
}
local activeSqlQuiz = nil

_G.OnSqlDatabaseUpdated = function(player, databases)
	if not activeSqlQuiz or activeSqlQuiz.completed[player] then return end
	local db = type(databases) == "table" and databases.klasa_t4cwl
	local rows = db and db.rows
	if type(rows) ~= "table" then return end

	for _, r in ipairs(rows) do
		if tonumber(r.id) == activeSqlQuiz.targetId and tonumber(r.ocena) == activeSqlQuiz.targetGrade then
			activeSqlQuiz.completed[player] = true
			if _G.AddJournalGrade then _G.AddJournalGrade(player, 5) end
			if _G.AddJournalRemark then _G.AddJournalRemark(player, "Zdany sprawdzian SQL (5)") end
			randomEventUI:FireClient(player, "sql_quiz_end", true)
			noticeRemote:FireClient(player, "✓ Sprawdzian SQL zdany! Ocena: 5")
			break
		end
	end
end

local function triggerSqlQuiz()
	if activeSqlQuiz then return end
	local target = QUIZ_STUDENTS[math.random(1, #QUIZ_STUDENTS)]
	local targetGrade = (math.random(1, 2) == 1) and 5 or 6
	local quiz = {
		targetId = target.id,
		targetName = target.name,
		targetGrade = targetGrade,
		completed = {},
	}
	activeSqlQuiz = quiz

	local QUIZ_DURATION = 45
	randomEventUI:FireAllClients("sql_quiz_start", {
		targetId = target.id,
		targetName = target.name,
		targetGrade = targetGrade,
		timeLeft = QUIZ_DURATION,
		duration = QUIZ_DURATION,
	})
	noticeRemote:FireAllClients(string.format("SPRAWDZIAN (45s): Zmień ocenę %s na %d w phpMyAdmin!", target.name, targetGrade))

	task.spawn(function()
		for sec = QUIZ_DURATION - 1, 0, -1 do
			task.wait(1)
			if not gameStarted.Value then
				activeSqlQuiz = nil
				randomEventUI:FireAllClients("sql_quiz_end", false)
				return
			end
			randomEventUI:FireAllClients("sql_quiz_tick", sec)
		end

		local anyFailed = false
		for _, p in ipairs(Players:GetPlayers()) do
			if not quiz.completed[p] then
				anyFailed = true
				if _G.AddJournalGrade then _G.AddJournalGrade(p, 1) end
				if _G.AddJournalRemark then _G.AddJournalRemark(p, "Oblany sprawdzian SQL (1)") end
				randomEventUI:FireClient(p, "sql_quiz_end", false)
				noticeRemote:FireClient(p, "Koniec czasu! Dostajesz 1 ze sprawdzianu SQL!")
			end
		end
		if anyFailed and teacherRageVal then
			teacherRageVal.Value = math.min(100, teacherRageVal.Value + 10)
		end
		activeSqlQuiz = nil
	end)
end

-- =========================================================================
-- 3. PRZECIĄŻENIE SIECI (Szkola_Sala29 pada -> reset w Ethernet Switch)
-- =========================================================================
local function triggerNetworkOverload()
	if Workspace:GetAttribute("SchoolInternetOff") == true then return end
	Workspace:SetAttribute("SchoolInternetOff", true)
	if infraRemote then
		local compOff = (Workspace:GetAttribute("SchoolPowerOff") == true) or (Workspace:GetAttribute("ComputersPowerOff") == true)
		infraRemote:FireAllClients(compOff, true)
	end
	noticeRemote:FireAllClients("⚡ PRZECIĄŻENIE SIECI! Internet w Szkola_Sala29 padł — zresetuj Ethernet Switch!")
	randomEventUI:FireAllClients("network_overload")
end

-- Wizualny stan LED-ów w Workspace["Ethernet Switch"] + komunikat po resecie
do
	local ethSwitch = Workspace:FindFirstChild("Ethernet Switch")
	local leds = {}
	if ethSwitch then
		for _, d in ipairs(ethSwitch:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "LEDS" then
				table.insert(leds, d)
			end
		end
	end
	local function setEthLedColor(col)
		for _, ld in ipairs(leds) do
			if ld.Parent then ld.Color = col end
		end
	end
	local blinkRunning = false
	local function syncEthState()
		local off = (Workspace:GetAttribute("SchoolInternetOff") == true)
		if off then
			if not blinkRunning then
				blinkRunning = true
				task.spawn(function()
					local redOn = true
					while Workspace:GetAttribute("SchoolInternetOff") == true do
						setEthLedColor(redOn and Color3.fromRGB(235, 38, 38) or Color3.fromRGB(64, 18, 18))
						redOn = not redOn
						task.wait(0.35)
					end
					blinkRunning = false
					setEthLedColor(Color3.fromRGB(54, 210, 92))
					randomEventUI:FireAllClients("network_restored")
					if gameStarted.Value then
						noticeRemote:FireAllClients("Internet w Szkola_Sala29 przywrócony!")
					end
				end)
			end
		else
			setEthLedColor(Color3.fromRGB(54, 210, 92))
		end
	end
	syncEthState()
	Workspace:GetAttributeChangedSignal("SchoolInternetOff"):Connect(syncEthState)
end

-- =========================================================================
-- 4. KONFISKATA TELEFONU (na 30s na BiurkoNauczyciela)
-- =========================================================================
local confiscated = {} -- [player] = { prop = Model/Part, timerId = number }

local function returnPhoneToPlayer(player, reasonText)
	local rec = confiscated[player]
	if not rec then return end
	confiscated[player] = nil
	if rec.prop and rec.prop.Parent then
		rec.prop:Destroy()
	end
	player:SetAttribute("PhoneConfiscated", false)
	if player.Parent then
		local starterPhone = game:GetService("StarterPack"):FindFirstChild("Telefon")
		local bp = player:FindFirstChildOfClass("Backpack")
		local char = player.Character
		local alreadyHas = (bp and bp:FindFirstChild("Telefon")) or (char and char:FindFirstChild("Telefon"))
		if starterPhone and bp and not alreadyHas then
			local clone = starterPhone:Clone()
			clone.Parent = bp
		end
		randomEventUI:FireClient(player, "phone_returned")
		if reasonText then
			noticeRemote:FireClient(player, reasonText)
		end
	end
end

local function confiscatePhone(player)
	if confiscated[player] or not player.Character then return end
	local char = player.Character
	local heldPhone = char:FindFirstChild("Telefon")
	if not heldPhone then return end
	heldPhone:Destroy()

	player:SetAttribute("PhoneConfiscated", true)
	if _G.AddJournalRemark then _G.AddJournalRemark(player, "Przyłapany z telefonem na lekcji") end
	if teacherRageVal then
		teacherRageVal.Value = math.min(100, teacherRageVal.Value + 12)
	end

	-- Spawn physical confiscated phone on BiurkoNauczyciela
	local decks = Workspace:FindFirstChild("Classroom") and Workspace.Classroom:FindFirstChild("Decks")
	local tDesk = decks and decks:FindFirstChild("BiurkoNauczyciela")
	local prop = nil
	if tDesk then
		local cf = tDesk:GetBoundingBox()
		prop = Instance.new("Part")
		prop.Name = "ConfiscatedPhone_" .. player.Name
		prop.Size = Vector3.new(0.5, 0.08, 0.9)
		prop.Color = Color3.fromRGB(15, 23, 42)
		prop.Material = Enum.Material.SmoothPlastic
		prop.Anchored = true
		prop.CanCollide = false
		prop.CFrame = CFrame.new(cf.Position + Vector3.new(math.random(-12, 12) * 0.1, 1.45, 0.3)) * CFrame.Angles(0, math.rad(math.random(-25, 25)), 0)
		prop.Parent = Workspace

		local pr = Instance.new("ProximityPrompt")
		pr.Name = "RecoverPhonePrompt"
		pr.ActionText = "Odzyskaj telefon"
		pr.ObjectText = "Telefon (" .. player.DisplayName .. ")"
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.HoldDuration = 0.4
		pr.MaxActivationDistance = 8
		pr.RequiresLineOfSight = false
		pr.Style = Enum.ProximityPromptStyle.Custom
		pr:SetAttribute("PromptCategory", "sabotage")
		pr:SetAttribute("InteractionType", "phone")
		pr:SetAttribute("InteractionBadge", "TELEFON")
		pr.Parent = prop

		pr.Triggered:Connect(function(triggerPlayer)
			if triggerPlayer ~= player then return end
			local pHrp = triggerPlayer.Character and triggerPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not pHrp or (pHrp.Position - prop.Position).Magnitude > pr.MaxActivationDistance + 3 then return end
			returnPhoneToPlayer(player, "Odzyskałeś swój telefon z biurka nauczyciela!")
		end)
	end

	local token = os.clock()
	confiscated[player] = { prop = prop, token = token }
	randomEventUI:FireClient(player, "phone_confiscated", 30)
	noticeRemote:FireClient(player, "📱 Nauczyciel skonfiskował Ci telefon na 30s! Zakradnij się do jego biurka!")

	task.delay(30, function()
		local cur = confiscated[player]
		if cur and cur.token == token then
			returnPhoneToPlayer(player, "📱 Nauczyciel oddał Ci telefon po 30 sekundach.")
		end
	end)
end

-- Check teacher line of sight for confiscated phones every 0.8s
task.spawn(function()
	while true do
		task.wait(0.8)
		if not gameStarted.Value then continue end
		local npc = Workspace:FindFirstChild("NauczycielR6")
		local npcHead = npc and npc:FindFirstChild("Head")
		if not npcHead then continue end

		for _, p in ipairs(Players:GetPlayers()) do
			if not confiscated[p] and p.Character and p.Character:FindFirstChild("Telefon") then
				local hrp = p.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local toPlayer = hrp.Position - npcHead.Position
					local dist = toPlayer.Magnitude
					if dist > 0.1 and dist < 26 and npcHead.CFrame.LookVector:Dot(toPlayer.Unit) > 0.38 then
						confiscatePhone(p)
					end
				end
			end
		end
	end
end)

-- =========================================================================
-- 5. KAŁUŻA WODY -> POŚLIZG PRZY SPRINCIE (CollectionService "WaterPuddle" — zero skanowania Workspace!)
-- =========================================================================
local slipCooldown = {}
local cikCooldown = {}
Players.PlayerRemoving:Connect(function(p)
	slipCooldown[p] = nil
	cikCooldown[p] = nil
	local rec = confiscated[p]
	if rec then
		confiscated[p] = nil
		if rec.prop and rec.prop.Parent then rec.prop:Destroy() end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		if not gameStarted.Value then continue end
		local puddles = CollectionService:GetTagged("WaterPuddle")
		if #puddles == 0 then continue end
		local playersList = Players:GetPlayers()
		for _, obj in ipairs(puddles) do
			if obj.Parent and obj:IsA("BasePart") then
				for _, p in ipairs(playersList) do
					local char = p.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 and not hum.Sit then
						local d = Vector3.new(hrp.Position.X - obj.Position.X, 0, hrp.Position.Z - obj.Position.Z).Magnitude
						if d <= 1.8 and hum.WalkSpeed > 18 and hum.MoveDirection.Magnitude > 0.1 then
							local now = os.clock()
							if not slipCooldown[p] or now - slipCooldown[p] > 3.5 then
								slipCooldown[p] = now
								hum.Sit = true
								randomEventUI:FireClient(p, "slipped")
								noticeRemote:FireClient(p, "Poślizgnąłeś się na kałuży wody!")
								task.delay(1.1, function()
									if hum.Parent then hum.Sit = false end
								end)
							end
						end
					end
				end
			end
		end
	end
end)

-- =========================================================================
-- 6. CIKCIOK (regeneruje Nudę, ale głośny dźwięk podnosi Gniew Nauczyciela)
-- =========================================================================
cikCiokAction.OnServerEvent:Connect(function(player, action, volume)
	if not gameStarted.Value or action ~= "watching" then return end
	local now = os.clock()
	if cikCooldown[player] and now - cikCooldown[player] < 0.9 then return end
	cikCooldown[player] = now

	if _G.BoostBoredom then
		_G.BoostBoredom(player, 6)
	end
	local vol = tonumber(volume) or 0
	if vol > 15 then
		if teacherRageVal then
			teacherRageVal.Value = math.min(100, teacherRageVal.Value + 4)
		end
		if _G.TeacherInvestigate and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
			_G.TeacherInvestigate(player.Character.HumanoidRootPart.Position, "?!", 4.0)
		end
	end
end)

-- =========================================================================
-- 7. PĘTLA LOSOWYCH WYDARZEŃ (co 45-75s podczas lekcji, z cooldownem i bez nakładania!)
-- =========================================================================
local lastEventAt = 0
local EVENT_COOLDOWN = 45
gameStarted:GetPropertyChangedSignal("Value"):Connect(function()
	if not gameStarted.Value then
		activeSqlQuiz = nil
		Workspace:SetAttribute("SchoolInternetOff", false)
		randomEventUI:FireAllClients("clear_all")
	else
		lastEventAt = os.clock() - 10
	end
end)

task.spawn(function()
	while true do
		task.wait(math.random(45, 75))
		if not gameStarted.Value then continue end
		if activeSqlQuiz or Workspace:GetAttribute("SchoolInternetOff") == true then continue end
		if os.clock() - lastEventAt < EVENT_COOLDOWN then continue end
		local roll = math.random(1, 100)
		if roll <= 42 then
			lastEventAt = os.clock()
			triggerNetworkOverload()
		elseif roll <= 86 then
			lastEventAt = os.clock()
			triggerSqlQuiz()
		end
	end
end)
