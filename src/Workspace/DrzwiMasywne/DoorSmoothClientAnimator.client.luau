local RunService = game:GetService("RunService")

local doorModel = script.Parent
local leaf = doorModel:WaitForChild("SkrzydloPrzeciwpozarowe")
local hingePivot = leaf:WaitForChild("HingePivot")
local handleMotor = hingePivot:WaitForChild("HandleMotor")
local header = doorModel:WaitForChild("OscieznicaStalowa"):WaitForChild("Nadproze")
local audioPlayer = header:FindFirstChild("SlamAudioPlayer")

local closedCF = hingePivot.CFrame

local state = "closed" -- "closed" | "kicking" | "open_settled" | "closing"
local angle = 0
local vel = 0
local chaosTime = 0
local lastSoundTime = 0

local handleAngle = 0
local handleVel = 0
local handleTarget = 0

local rng = Random.new(1)

local function playSlamSound(intensity)
	if not audioPlayer then return end
	local asset = doorModel:GetAttribute("SlamAudioAsset")
	if typeof(asset) ~= "string" or asset == "" then return end
	local now = os.clock()
	if now - lastSoundTime < 0.08 then return end
	lastSoundTime = now
	if audioPlayer.Asset ~= asset then audioPlayer.Asset = asset end
	audioPlayer.PlaybackSpeed = rng:NextNumber(0.86, 1.14)
	audioPlayer.Volume = math.clamp(intensity, 0.4, 2.0)
	audioPlayer.TimePosition = 0
	audioPlayer:Play()
end

local renderConn = nil
local function stopLoop()
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
end

local function stepDoor(dt)
	dt = math.min(dt, 0.033)
	local maxOpen = doorModel:GetAttribute("OpenAngle") or 112
	local chaos = doorModel:GetAttribute("ChaosIntensity") or 1.0
	local restOpen = maxOpen - 10

	if state == "closed" then
		angle = 0
		vel = 0
		handleTarget = 0

	elseif state == "kicking" then
		chaosTime += dt
		local drag = -vel * 1.55
		local tremor = 0
		if chaosTime < 0.85 then
			local env = (1 - chaosTime / 0.85) ^ 1.5
			tremor = math.sin(chaosTime * 42) * 140 * chaos * env
		end
		vel += (drag + tremor) * dt
		angle += vel * dt

		if angle >= maxOpen then
			angle = maxOpen
			local impact = math.abs(vel)
			if impact > 75 then
				playSlamSound(impact / 340)
				vel = -impact * rng:NextNumber(0.42, 0.54)
				handleVel += rng:NextNumber(-360, 260)
			else
				vel = -vel * 0.25
			end
		elseif angle < restOpen - 20 and vel < 0 then
			vel = math.abs(vel) * rng:NextNumber(0.50, 0.65) + 60 * chaos
			handleTarget = 0
		end

		if chaosTime > 1.15 and math.abs(vel) < 28 then
			state = "open_settled"
			handleTarget = 0
		end

	elseif state == "open_settled" then
		local spring = (restOpen - angle) * 22 - vel * 8.5
		vel += spring * dt
		angle = math.clamp(angle + vel * dt, 0, maxOpen)
		handleTarget = 0

	elseif state == "closing" then
		vel -= 520 * dt
		angle += vel * dt
		if angle <= 0 then
			angle = 0
			local impact = -vel
			if impact > 70 then
				playSlamSound(impact / 300)
				vel = impact * 0.22
				handleVel -= 160
			else
				vel = 0
				state = "closed"
			end
		end
	end

	local hForce = (handleTarget - handleAngle) * 200 - handleVel * 15
	handleVel += hForce * dt
	handleAngle = math.clamp(handleAngle + handleVel * dt, -44, 6)
	handleMotor.Transform = CFrame.Angles(0, 0, math.rad(handleAngle))
	hingePivot.CFrame = closedCF * CFrame.Angles(0, math.rad(angle), 0)

	-- Wyłącz RenderStepped gdy drzwi i klamka całkowicie się ustabilizują
	if state == "closed" and math.abs(handleAngle) < 0.05 and math.abs(handleVel) < 0.5 then
		handleAngle = 0
		handleVel = 0
		handleMotor.Transform = CFrame.identity
		stopLoop()
	elseif state == "open_settled" and math.abs(restOpen - angle) < 0.05 and math.abs(vel) < 0.5 and math.abs(handleAngle) < 0.05 and math.abs(handleVel) < 0.5 then
		angle = restOpen
		vel = 0
		handleAngle = 0
		handleVel = 0
		handleMotor.Transform = CFrame.identity
		hingePivot.CFrame = closedCF * CFrame.Angles(0, math.rad(angle), 0)
		stopLoop()
	end
end

local function ensureLoop()
	if not renderConn then
		renderConn = RunService.RenderStepped:Connect(stepDoor)
	end
end

local function triggerKickOpen()
	local seed = doorModel:GetAttribute("KickSeed") or 1
	rng = Random.new(seed * 9973 + 17)
	local chaos = doorModel:GetAttribute("ChaosIntensity") or 1.0

	state = "kicking"
	chaosTime = 0
	vel = rng:NextNumber(680, 840) * chaos
	handleTarget = -42
	handleVel = -540
	playSlamSound(1.8)
	ensureLoop()
end

doorModel:GetAttributeChangedSignal("IsOpen"):Connect(function()
	local open = doorModel:GetAttribute("IsOpen")
	if open then
		triggerKickOpen()
	else
		state = "closing"
		vel = math.min(vel, -60)
		handleTarget = 0
		ensureLoop()
	end
end)

-- Sync if client joins while door is already open
if doorModel:GetAttribute("IsOpen") then
	local maxOpen = doorModel:GetAttribute("OpenAngle") or 112
	angle = maxOpen - 10
	state = "open_settled"
	hingePivot.CFrame = closedCF * CFrame.Angles(0, math.rad(angle), 0)
end
