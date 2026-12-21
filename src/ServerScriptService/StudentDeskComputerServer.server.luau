local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openDeskRemote = remotes:WaitForChild("OpenDeskComputer")
local stateRemote = remotes:WaitForChild("DeskComputerState")

local desksFolder = Workspace:WaitForChild("Classroom"):WaitForChild("Decks")

local function deepCopy(val)
	if type(val) ~= "table" then
		return val
	end
	local copy = {}
	for k, v in pairs(val) do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function createDefaultDeskState(deskId, deskNumber)
	local padded = string.format("%02d", deskNumber)
	return {
		deskId = deskId,
		deskNumber = deskNumber,
		padded = padded,
		user = nil, -- nil | "student" | "admin"
		screenActivity = { open = {}, minimized = {}, positions = {} },
		powerState = "on", -- "on" | "off"
		theme = "light", -- "light" (XP Luna) | "dark"
		wallpaper = "default",
		brightness = 100,
		rotation = 0,
		sensitivity = 1.0,
		fontSize = 100,
		soundOn = true,
		currentNet = "Szkola_Sala29",
		schoolInternet = true,
		services = {
			apache = false,
			mysql = false,
		},
		selectedDbName = "klasa_t4cwl",
		databases = {
			klasa_t4cwl = {
				tableName = "uczniowie",
				columns = { "id", "imie", "ksywka", "ocena" },
				rows = {
					{ id = 1, imie = "Gabryś", ksywka = "Jejbiel", ocena = 2 },
					{ id = 2, imie = "Wojtek", ksywka = "Weagle", ocena = 4 },
					{ id = 3, imie = "Tomek", ksywka = "Tomatom", ocena = 3 },
					{ id = 4, imie = "Dawid", ksywka = "hubel", ocena = 3 },
					{ id = 5, imie = "Filip", ksywka = "flips", ocena = 4 },
				},
			},
			sklep_online = {
				tableName = "produkty",
				columns = { "id", "nazwa", "cena", "ilosc" },
				rows = {
					{ id = 1, nazwa = "Klawiatura RGB", cena = 199, ilosc = 12 },
					{ id = 2, nazwa = "Myszka gamingowa", cena = 129, ilosc = 7 },
				},
			},
			szkola_dziennik = {
				tableName = "uwagi",
				columns = { "id", "uczen", "tresc", "punkty" },
				rows = {
					{ id = 1, uczen = "Gabryś", tresc = "Krzyczy na lekcji", punkty = -10 },
					{ id = 2, uczen = "Bartek K.", tresc = "Pluje na ziemię", punkty = -15 },
				},
			},
		},
		notepadText = table.concat({
			string.format("ZADANIE OD NAUCZYCIELA (T4Cwl – Sala 29, Stanowisko %s)", padded),
			"--------------------------------------------------",
			"1. Uruchom usługi Apache oraz MySQL w panelu kszamp.",
			"2. W przeglądarce wejdź na localhost/phpmyadmin.",
			"3. Wybierz odpowiednią bazę danych lub utwórz nową, jeśli wymaga tego treść zadania.",
			"4. Samodzielnie ułóż polecenia SQL (np. SELECT, UPDATE, CREATE DATABASE) – możesz dopytać o składnię w chatTPG.",
			"5. Zweryfikuj wynik działania zapytania w tabeli.",
			"",
			string.format("Tutaj możesz dopisywać własne notatki (Biurko %s):", padded),
			"",
		}, "\n"),
		chatHistory = {
			{ role = "ai", text = string.format("Hej! Jestem chatTPG na stanowisku %s. W czym potrzebujesz pomocy?", padded) },
		},
		savedDrawings = {},
		snakeHighScore = 0,
		tetrisHighScore = 0,
	}
end

local deskStates = {}
local connectedSeats = {}
local activeOccupants = {} -- [seat] = player
local deskOccupants = {} -- [deskNumber] = player
local seatDeskInfo = {} -- [seat] = { deskId, deskNumber }
local displayedDesks = {} -- [deskNumber] = true after first use; the image stays on the LCD

local function getOrCreateDeskState(deskId, deskNumber)
	if not deskStates[deskNumber] then
		deskStates[deskNumber] = createDefaultDeskState(deskId, deskNumber)
	end
	return deskStates[deskNumber]
end

local function bindDesk(desk)
	local deskNum = tonumber(string.match(desk.Name, "^BiurkoSzkolne_(%d+)$"))
	if not deskNum then return end

	local function bindSeat(seat)
		if not seat:IsA("Seat") or connectedSeats[seat] then return end
		connectedSeats[seat] = true
		seat:SetAttribute("DeskNumber", deskNum)
		seat:SetAttribute("DeskId", desk.Name)
		seatDeskInfo[seat] = { deskId = desk.Name, deskNumber = deskNum }
		getOrCreateDeskState(desk.Name, deskNum)

		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occ = seat.Occupant
			if occ then
				local char = occ.Parent
				local player = char and game:GetService("Players"):GetPlayerFromCharacter(char)
				if player then
					activeOccupants[seat] = player
					deskOccupants[deskNum] = player
					displayedDesks[deskNum] = true
					openDeskRemote:FireAllClients(desk.Name, deskNum, deepCopy(getOrCreateDeskState(desk.Name, deskNum)), player.UserId)
				end
			else
				local previousPlayer = activeOccupants[seat]
				activeOccupants[seat] = nil
				if deskOccupants[deskNum] == previousPlayer then
					deskOccupants[deskNum] = nil
				end
				openDeskRemote:FireAllClients(desk.Name, deskNum, deepCopy(getOrCreateDeskState(desk.Name, deskNum)), nil)
			end
		end)
	end

	local seat = desk:FindFirstChildWhichIsA("Seat", true)
	if seat then bindSeat(seat) end
	desk.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Seat") then
			bindSeat(descendant)
		end
	end)
end

for _, desk in ipairs(desksFolder:GetChildren()) do
	bindDesk(desk)
end
desksFolder.ChildAdded:Connect(bindDesk)

local ALLOWED_KEYS = {
	user = true,
	screenActivity = true,
	powerState = true,
	theme = true,
	wallpaper = true,
	brightness = true,
	rotation = true,
	sensitivity = true,
	fontSize = true,
	soundOn = true,
	currentNet = true,
	schoolInternet = true,
	services = true,
	selectedDbName = true,
	databases = true,
	notepadText = true,
	chatHistory = true,
	savedDrawings = true,
	snakeHighScore = true,
	tetrisHighScore = true,
}

stateRemote.OnServerEvent:Connect(function(player, deskNumber, key, value)
	if type(deskNumber) ~= "number" or not deskStates[deskNumber] then
		return
	end
	if deskOccupants[deskNumber] ~= player then
		return
	end
	if type(key) ~= "string" or not ALLOWED_KEYS[key] then
		return
	end

	local state = deskStates[deskNumber]
	if key == "notepadText" and type(value) == "string" then
		state[key] = string.sub(value, 1, 8000)
	elseif key == "brightness" and type(value) == "number" then
		state[key] = math.clamp(value, 10, 250)
	elseif key == "rotation" and (value == 0 or value == 180) then
		state[key] = value
	elseif key == "sensitivity" and type(value) == "number" then
		state[key] = math.clamp(value, 0.1, 5.0)
	elseif key == "fontSize" and type(value) == "number" then
		state[key] = math.clamp(value, 50, 200)
	elseif key == "savedDrawings" and type(value) == "table" then
		-- Cap to 12 drawings per desk
		local capped = {}
		for i = 1, math.min(#value, 12) do
			if type(value[i]) == "table" then
				capped[i] = deepCopy(value[i])
			end
		end
		state[key] = capped
	elseif key == "chatHistory" and type(value) == "table" then
		local capped = {}
		local startIdx = math.max(1, #value - 30)
		for i = startIdx, #value do
			if type(value[i]) == "table" then
				table.insert(capped, {
					role = tostring(value[i].role or "ai"),
					text = string.sub(tostring(value[i].text or ""), 1, 400),
				})
			end
		end
		state[key] = capped
	else
		state[key] = deepCopy(value)
	end

	-- Keep every client's per-player SurfaceGui in sync with the server-owned desk state.
	stateRemote:FireAllClients(deskNumber, key, deepCopy(state[key]), player.UserId)

	if key == "databases" and _G.OnSqlDatabaseUpdated then
		_G.OnSqlDatabaseUpdated(player, state.databases)
	end

	-- Trigger school tasks when player completes desk actions
	if _G.CompleteSchoolTask then
		if key == "powerState" and value == "off" then
			_G.CompleteSchoolTask(player, "shutdown_pc", deskNumber)
		elseif key == "rotation" and value == 180 then
			_G.CompleteSchoolTask(player, "rotate_pc", deskNumber)
		elseif key == "services" and type(value) == "table" and value.apache == true then
			_G.CompleteSchoolTask(player, "start_apache", deskNumber)
		elseif key == "savedDrawings" and type(value) == "table" and #value > 0 then
			_G.CompleteSchoolTask(player, "save_paint", deskNumber)
		end
	end
end)

-- Global classroom power and network switches
local infrastructureRemotes = ReplicatedStorage:WaitForChild("Remotes")
local infrastructureRemote = infrastructureRemotes:FindFirstChild("InfrastructureState")
if not infrastructureRemote then
	infrastructureRemote = Instance.new("RemoteEvent")
	infrastructureRemote.Name = "InfrastructureState"
	infrastructureRemote.Parent = infrastructureRemotes
end

local function areComputersOff()
	return (Workspace:GetAttribute("SchoolPowerOff") == true)
		or (Workspace:GetAttribute("ComputersPowerOff") == true)
end

local function broadcastInfrastructure()
	infrastructureRemote:FireAllClients(
		areComputersOff(),
		Workspace:GetAttribute("SchoolInternetOff") == true
	)
end

local function setInfrastructure(kind, isOff)
	if kind == "computers" then
		Workspace:SetAttribute("ComputersPowerOff", isOff)
	elseif kind == "power" then
		Workspace:SetAttribute("SchoolPowerOff", isOff)
	elseif kind == "internet" then
		Workspace:SetAttribute("SchoolInternetOff", isOff)
	end
	broadcastInfrastructure()
end

local function bindInfrastructureSwitch(modelName, kind, offText, onText, objectText)
	local model = Workspace:FindFirstChild(modelName)
	if not model or not model:IsA("Model") then
		warn("Infrastructure switch model not found: " .. modelName)
		return
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		warn("Infrastructure switch has no BasePart: " .. modelName)
		return
	end
	local prompt = part:FindFirstChild("InfrastructurePrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "InfrastructurePrompt"
		prompt.Parent = part
	end
	prompt.HoldDuration = (kind == "internet") and 2.2 or 3.5
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.ObjectText = objectText
	prompt:SetAttribute("PromptCategory", "sabotage")
	prompt:SetAttribute("InteractionType", kind == "internet" and "network" or "power")
	prompt:SetAttribute("InteractionBadge", kind == "internet" and "SIEĆ" or "ZASILANIE")
	local busy = false
	local function isKindOff()
		if kind == "computers" then
			return Workspace:GetAttribute("ComputersPowerOff") == true
		elseif kind == "power" then
			return Workspace:GetAttribute("SchoolPowerOff") == true
		elseif kind == "internet" then
			return Workspace:GetAttribute("SchoolInternetOff") == true
		end
		return false
	end
	local function refreshPrompt()
		prompt.ActionText = isKindOff() and onText or offText
	end
	refreshPrompt()
	if kind == "computers" then
		Workspace:GetAttributeChangedSignal("ComputersPowerOff"):Connect(refreshPrompt)
	elseif kind == "internet" then
		Workspace:GetAttributeChangedSignal("SchoolInternetOff"):Connect(refreshPrompt)
	end
	prompt.Triggered:Connect(function(player)
		if busy or not player or not player.Character then return end
		local hrp = player.Character:FindFirstChild("HumanoidRootPart")
		if not hrp or (hrp.Position - part.Position).Magnitude > prompt.MaxActivationDistance + 3 then return end
		busy = true
		prompt.Enabled = false
		setInfrastructure(kind, not isKindOff())
		refreshPrompt()
		task.delay(0.5, function()
			busy = false
			if prompt.Parent then prompt.Enabled = true end
		end)
	end)
end

if Workspace:GetAttribute("SchoolPowerOff") == nil then Workspace:SetAttribute("SchoolPowerOff", false) end
if Workspace:GetAttribute("ComputersPowerOff") == nil then Workspace:SetAttribute("ComputersPowerOff", false) end
if Workspace:GetAttribute("SchoolInternetOff") == nil then Workspace:SetAttribute("SchoolInternetOff", false) end
Workspace:GetAttributeChangedSignal("SchoolPowerOff"):Connect(broadcastInfrastructure)
bindInfrastructureSwitch("PowerSwitch", "computers", "Wyłącz komputery", "Włącz komputery", "Zasilanie komputerów")
bindInfrastructureSwitch("Ethernet Switch", "internet", "Wyłącz internet", "Zresetuj sieć", "Ethernet Switch")

Players = game:GetService("Players")
Players.PlayerAdded:Connect(function(player)
	task.delay(1, function()
		if player.Parent then
			infrastructureRemote:FireClient(player, areComputersOff(), Workspace:GetAttribute("SchoolInternetOff") == true)
			for seat, info in pairs(seatDeskInfo) do
				if displayedDesks[info.deskNumber] then
					local occupant = activeOccupants[seat]
					local occupantUserId = occupant and occupant.Parent and occupant.UserId or nil
					openDeskRemote:FireClient(player, info.deskId, info.deskNumber, deepCopy(getOrCreateDeskState(info.deskId, info.deskNumber)), occupantUserId)
				end
			end
		end
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	infrastructureRemote:FireClient(player, areComputersOff(), Workspace:GetAttribute("SchoolInternetOff") == true)
end
