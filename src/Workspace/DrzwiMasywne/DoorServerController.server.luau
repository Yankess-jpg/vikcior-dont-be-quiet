local Players = game:GetService("Players")

local doorModel = script.Parent
local leaf = doorModel:WaitForChild("SkrzydloPrzeciwpozarowe")
local coreSlab = leaf:WaitForChild("RdzenStalowy")
local header = doorModel:WaitForChild("OscieznicaStalowa"):WaitForChild("Nadproze")

local doorCenterPos = (header.CFrame * CFrame.new(0, -4.0, 0)).Position

local isOpen = false
local kickCount = 0

local function getNearestPlayerDistance()
	local minDist = math.huge
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - doorCenterPos).Magnitude
			if d < minDist then
				minDist = d
			end
		end
	end
	return minDist
end

-- Lekki tick 0.15s (~6.6 Hz) zamiast pętli Heartbeat 60 Hz
task.spawn(function()
	while doorModel.Parent do
		local radius = doorModel:GetAttribute("TriggerDistance") or 6.5
		local dist = getNearestPlayerDistance()

		if not isOpen and dist <= radius then
			isOpen = true
			kickCount += 1
			coreSlab.CanCollide = false
			doorModel:SetAttribute("KickSeed", kickCount)
			doorModel:SetAttribute("IsOpen", true)
		elseif isOpen and dist > radius + 0.3 then
			isOpen = false
			doorModel:SetAttribute("IsOpen", false)
			task.delay(0.55, function()
				if not isOpen and coreSlab and coreSlab.Parent then
					coreSlab.CanCollide = true
				end
			end)
		end
		task.wait(0.15)
	end
end)
