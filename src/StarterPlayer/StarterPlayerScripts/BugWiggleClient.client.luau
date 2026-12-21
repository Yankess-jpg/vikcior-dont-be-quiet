-- BugWiggleClient v2: CollectionService ("LiveBug"), distance culling (>30 stud), czyszczenie połączeń
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local entries = {}
local byModel = {}

local function registerBug(model)
	if not model:IsA("Model") or byModel[model] then return end
	if not (model:GetAttribute("IsLiveBug") or CollectionService:HasTag(model, "LiveBug")) then return end
	local body = model.PrimaryPart or model:FindFirstChild("BugBody")
	if not body then return end
	local baseCF = body.CFrame
	local parts = {}
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("BasePart") and d ~= body then
			local kind = nil
			if d.Name:find("Antenna_") then kind = "ant"
			elseif d.Name == "Seg_Tail" or d.Name == "Seg_2" then kind = "tail"
			elseif d.Name:find("Leg_") then kind = "leg"
			elseif d.Name == "Head" then kind = "head" end
			if kind then
				table.insert(parts, { part = d, rel = baseCF:ToObjectSpace(d.CFrame), kind = kind, side = d.Name:find("%-1") and -1 or 1 })
			end
		end
	end
	local entry = { model = model, body = body, phase = math.random() * 6.28, parts = parts }
	byModel[model] = entry
	table.insert(entries, entry)
end

for _, m in ipairs(CollectionService:GetTagged("LiveBug")) do
	registerBug(m)
end
CollectionService:GetInstanceAddedSignal("LiveBug"):Connect(registerBug)
CollectionService:GetInstanceRemovedSignal("LiveBug"):Connect(function(inst)
	local e = byModel[inst]
	if e then
		byModel[inst] = nil
		for i = #entries, 1, -1 do
			if entries[i] == e then table.remove(entries, i) break end
		end
	end
end)

local accum = 0
RunService.Heartbeat:Connect(function(dt)
	accum += dt
	if accum < 0.08 then return end -- ~12.5 Hz lekko
	accum = 0
	if #entries == 0 then return end
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	local now = os.clock()
	for i = #entries, 1, -1 do
		local e = entries[i]
		if not e.model.Parent or not e.body.Parent then
			byModel[e.model] = nil
			table.remove(entries, i)
		elseif e.model:GetAttribute("BugBurned") ~= true then
			if camPos and (e.body.Position - camPos).Magnitude > 32 then
				continue
			end
			local t = now * 3.4 + e.phase
			local cf = e.body.CFrame
			for _, it in ipairs(e.parts) do
				if it.part.Parent then
					if it.kind == "ant" then
						it.part.CFrame = cf * it.rel * CFrame.Angles(math.sin(t * 2.1 + it.side) * 0.14, math.cos(t * 1.7) * 0.18 * it.side, 0)
					elseif it.kind == "tail" then
						it.part.CFrame = cf * it.rel * CFrame.Angles(0, math.sin(t * 1.4) * 0.12, 0)
					elseif it.kind == "head" then
						it.part.CFrame = cf * it.rel * CFrame.Angles(0, math.sin(t * 1.1) * 0.08, 0)
					elseif it.kind == "leg" then
						it.part.CFrame = cf * it.rel * CFrame.Angles(0, 0, math.sin(t * 3.4 + it.side * 1.5) * 0.12)
					end
				end
			end
		end
	end
end)

local localPlayer = Players.LocalPlayer
local charConn = nil
local function watchCharForBugTool(char)
	if charConn then charConn:Disconnect(); charConn = nil end
	if not char then return end
	charConn = char.ChildAdded:Connect(function(ch)
		if ch:IsA("Tool") and (ch.Name == "Spalony Robak" or ch:GetAttribute("PropKind") == "BurnedBug") then
			local ember = ch:FindFirstChild("Ember")
			task.spawn(function()
				while ch.Parent == char do
					if ember and ember.Parent then
						ember.Color = (math.sin(os.clock() * 7) > 0) and Color3.fromRGB(255, 130, 36) or Color3.fromRGB(186, 62, 18)
					end
					task.wait(0.16)
				end
			end)
		end
	end)
end
if localPlayer.Character then watchCharForBugTool(localPlayer.Character) end
localPlayer.CharacterAdded:Connect(watchCharForBugTool)
localPlayer.CharacterRemoving:Connect(function()
	if charConn then charConn:Disconnect(); charConn = nil end
end)
