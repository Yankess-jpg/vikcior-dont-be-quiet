-- Lobby: tworzenie, lista, edycja ustawien, kody dostepu prywatnych lobby, start -> ReservedServer
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")

-- 0 = ten sam Place jako podserwer; wklej PlaceId, jesli gra ma byc w osobnym Place
local GAME_PLACE_ID = 0
local MAX_LOBBIES = 100
local ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

-- Na razie jedna mapa (placeholder). Kolejne dopisz tutaj.
local MAPS = {
	SALA29 = { name = "SALA 29 (KLASA)" },
}
local DEFAULT_MAP = "SALA29"

local function targetPlaceId()
	return (GAME_PLACE_ID ~= 0) and GAME_PLACE_ID or game.PlaceId
end

local gs = ReplicatedStorage:WaitForChild("GameState")
local isMatchServerVal = gs:WaitForChild("IsMatchServer")
local gameStartedVal = gs:WaitForChild("GameStarted")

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

-- Serwer gry (ReservedServer): chowa lobby i startuje runde
local IS_MATCH_SERVER = (game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0)
isMatchServerVal.Value = IS_MATCH_SERVER

if IS_MATCH_SERVER then
	local roundStarted = false
	local function handlePlayer(player)
		if player.Presence ~= Enum.PlayerPresence.Connected then
			player:GetPropertyChangedSignal("Presence"):Wait()
		end
		if not player.Parent then return end
		local joinData = player:GetJoinData()
		local tData = joinData and joinData.TeleportData
		if type(tData) == "table" and not gs:GetAttribute("ActiveLobbyId") then
			gs:SetAttribute("ActiveLobbyId", tData.lobbyId or "")
			gs:SetAttribute("ActiveMapId", tData.mapId or DEFAULT_MAP)
			gs:SetAttribute("ActiveMaxPlayers", tData.maxPlayers or 18)
			gs:SetAttribute("ActiveHostUserId", tData.hostUserId or player.UserId)
			gs:SetAttribute("ActiveLobbyPrivate", tData.isPrivate == true)
		end
		if not roundStarted then
			roundStarted = true
			if _G.StartSchoolGameRound then
				_G.StartSchoolGameRound()
			else
				gameStartedVal.Value = true
			end
		end
	end
	Players.PlayerAdded:Connect(function(p) task.spawn(handlePlayer, p) end)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(handlePlayer, p) end
	return
end

-- ============================================================================
-- LOBBY (serwer z menu)
-- ============================================================================
-- Uwaga: lista lobby obejmuje lobby z TEGO serwera. Lobby miedzy serwerami to osobny etap.
local sessions = {}   -- [id] = session
local membership = {} -- [Player] = id
local sessionCount = 0
local rng = Random.new()
local createdCounter = 0

local function randomString(n)
	local chars = table.create(n)
	for i = 1, n do
		local idx = rng:NextInteger(1, #ALPHABET)
		chars[i] = string.sub(ALPHABET, idx, idx)
	end
	return table.concat(chars)
end

local function newId()
	for _ = 1, 50 do
		local id = randomString(6)
		if not sessions[id] then return id end
	end
	return nil
end

local function cleanText(raw)
	if typeof(raw) ~= "string" then return "" end
	return (string.upper((string.gsub(raw, "[^%w]", ""))))
end

local function notice(player, kind)
	noticeRemote:FireClient(player, kind)
end

local function publishSession(s)
	local names = {}
	for m in pairs(s.members) do
		if m.Parent then
			table.insert(names, (m == s.owner) and (m.Name .. " [HOST]") or m.Name)
		end
	end
	table.sort(names)
	local list = table.concat(names, "\n")
	local status = s.teleporting and "TELEPORTING" or "WAITING"
	for m in pairs(s.members) do
		if m.Parent then
			m:SetAttribute("ClassLobbyId", s.id)
			m:SetAttribute("ClassMapId", s.mapId)
			m:SetAttribute("ClassMaxPlayers", s.maxPlayers)
			m:SetAttribute("ClassIsPrivate", s.isPrivate)
			m:SetAttribute("ClassPlayerCount", s.count)
			m:SetAttribute("ClassMemberNames", list)
			m:SetAttribute("ClassIsHost", m == s.owner)
			m:SetAttribute("ClassStatus", status)
			-- kod dostepu dostaje tylko host (atrybuty graczy sa widoczne dla wszystkich, wiec idzie remote'em)
			codeRemote:FireClient(m, (m == s.owner and s.isPrivate) and s.password or "")
		end
	end
end

local function clearAttributes(player)
	if not player.Parent then return end
	player:SetAttribute("ClassLobbyId", "")
	player:SetAttribute("ClassMapId", "")
	player:SetAttribute("ClassMaxPlayers", 0)
	player:SetAttribute("ClassIsPrivate", false)
	player:SetAttribute("ClassPlayerCount", 0)
	player:SetAttribute("ClassMemberNames", "")
	player:SetAttribute("ClassIsHost", false)
	player:SetAttribute("ClassStatus", "IDLE")
	codeRemote:FireClient(player, "")
end

local function leaveSession(player)
	local id = membership[player]
	membership[player] = nil
	local s = id and sessions[id]
	if s and s.members[player] then
		s.members[player] = nil
		s.count -= 1
		if s.count <= 0 then
			sessions[id] = nil
			sessionCount = math.max(0, sessionCount - 1)
		else
			if s.owner == player then
				s.owner = next(s.members)
				s.ownerName = s.owner and s.owner.Name or "HOST"
			end
			publishSession(s)
		end
	end
	clearAttributes(player)
end

local function addMember(player, s)
	if membership[player] then return false end
	s.members[player] = true
	s.count += 1
	membership[player] = s.id
	if not s.owner then
		s.owner = player
		s.ownerName = player.Name
	end
	publishSession(s)
	return true
end

local function reserveServer(placeId, id)
	if RunService:IsStudio() then
		return true, "STUDIO_" .. id
	end
	local ok, code = pcall(function()
		return TeleportService:ReserveServerAsync(placeId)
	end)
	if ok and type(code) == "string" and code ~= "" then
		return true, code
	end
	warn("[Lobby] ReserveServerAsync failed:", code)
	return false, nil
end

local function teleportAll(list, s)
	if RunService:IsStudio() then
		-- w Studio TeleportAsync nie dziala, wiec symulujemy wejscie na serwer gry
		if _G.StartSchoolGameRound then
			_G.StartSchoolGameRound()
		else
			gameStartedVal.Value = true
		end
		return true
	end
	local opts = Instance.new("TeleportOptions")
	opts.ReservedServerAccessCode = s.reservedCode
	opts:SetTeleportData({
		lobbyId = s.id,
		mapId = s.mapId,
		maxPlayers = s.maxPlayers,
		hostUserId = s.owner and s.owner.UserId or 0,
		isPrivate = s.isPrivate,
	})
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(s.placeId, list, opts)
	end)
	if not ok then warn("[Lobby] TeleportAsync failed:", err) end
	return ok
end

TeleportService.TeleportInitFailed:Connect(function(player)
	local id = membership[player]
	local s = id and sessions[id]
	if s then
		s.teleporting = false
		s.started = false
		publishSession(s)
	end
	notice(player, "TELEPORT_ERROR")
end)

-- Lista dostepnych lobby (publiczne ORAZ prywatne; hasla prywatnych nigdy nie trafiaja do klienta)
getList.OnServerInvoke = function()
	local out = {}
	for id, s in pairs(sessions) do
		if not s.started and s.count > 0 then
			table.insert(out, {
				id = id,
				hostName = s.ownerName or "HOST",
				mapName = MAPS[s.mapId] and MAPS[s.mapId].name or s.mapId,
				count = s.count,
				maxPlayers = s.maxPlayers,
				isPrivate = s.isPrivate,
				order = s.order,
			})
		end
	end
	table.sort(out, function(a, b) return a.order < b.order end)
	return out
end

createUI.OnServerEvent:Connect(function(player, cfg)
	if typeof(cfg) ~= "table" then return end
	if membership[player] then notice(player, "ALREADY") return end
	if sessionCount >= MAX_LOBBIES then notice(player, "LIMIT") return end

	local maxPlayers = math.clamp(math.floor(tonumber(cfg.maxPlayers) or 6), 1, 18)
	local mapId = (typeof(cfg.mapId) == "string" and MAPS[cfg.mapId]) and cfg.mapId or DEFAULT_MAP
	local isPrivate = (cfg.isPrivate == true)

	local id = newId()
	if not id then notice(player, "LIMIT") return end

	local placeId = targetPlaceId()
	local ok, reservedCode = reserveServer(placeId, id)
	if not ok then notice(player, "RESERVE_ERROR") return end

	createdCounter += 1
	local s = {
		id = id,
		order = createdCounter,
		reservedCode = reservedCode,
		placeId = placeId,
		mapId = mapId,
		maxPlayers = maxPlayers,
		isPrivate = isPrivate,
		password = isPrivate and randomString(5) or nil,
		owner = nil,
		ownerName = player.Name,
		members = {},
		count = 0,
		started = false,
		teleporting = false,
	}
	sessions[id] = s
	sessionCount += 1
	addMember(player, s)
end)

-- Edycja ustawien przez hosta
updateUI.OnServerEvent:Connect(function(player, cfg)
	if typeof(cfg) ~= "table" then return end
	local s = sessions[membership[player]]
	if not s or s.owner ~= player or s.started or s.teleporting then return end

	if cfg.maxPlayers ~= nil then
		local n = tonumber(cfg.maxPlayers)
		if n then
			s.maxPlayers = math.clamp(math.floor(n), math.max(1, s.count), 18)
		end
	end
	if typeof(cfg.mapId) == "string" and MAPS[cfg.mapId] then
		s.mapId = cfg.mapId
	end
	if typeof(cfg.isPrivate) == "boolean" then
		s.isPrivate = cfg.isPrivate
		if s.isPrivate and not s.password then
			s.password = randomString(5)
		elseif not s.isPrivate then
			s.password = nil
		end
	end
	publishSession(s)
end)

regenerateUI.OnServerEvent:Connect(function(player)
	local s = sessions[membership[player]]
	if not s or s.owner ~= player or not s.isPrivate or s.started then return end
	s.password = randomString(5)
	publishSession(s)
end)

-- Dolaczanie: id lobby + (dla prywatnych) kod dostepu, sprawdzany tutaj na serwerze
joinUI.OnServerEvent:Connect(function(player, rawId, rawCode)
	if membership[player] then notice(player, "ALREADY") return end
	local id = cleanText(rawId)
	local s = sessions[id]
	if not s or s.started or s.teleporting then notice(player, "NOT_FOUND") return end
	if s.isPrivate and cleanText(rawCode) ~= s.password then
		notice(player, "WRONG_CODE")
		return
	end
	if s.count >= s.maxPlayers then notice(player, "FULL") return end
	addMember(player, s)
end)

leaveUI.OnServerEvent:Connect(function(player)
	leaveSession(player)
end)

startUI.OnServerEvent:Connect(function(player)
	local s = sessions[membership[player]]
	if not s or s.owner ~= player or s.started or s.teleporting then return end
	s.teleporting = true
	s.started = true
	publishSession(s)

	local list = {}
	for m in pairs(s.members) do
		if m.Parent then table.insert(list, m) end
	end
	if not teleportAll(list, s) then
		s.teleporting = false
		s.started = false
		publishSession(s)
		notice(player, "TELEPORT_ERROR")
	end
end)

Players.PlayerRemoving:Connect(leaveSession)
