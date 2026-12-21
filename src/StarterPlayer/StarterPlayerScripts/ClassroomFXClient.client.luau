-- ClassroomFXClient: Pulowane efekty cząsteczkowe i dźwięki 3D (ProSoundEffects) po stronie klienta
-- Zero spamu Instance.new() / Destroy() na serwerze i zero bezczynnych pętli Heartbeat!
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fxRemote = remotes:WaitForChild("ClassroomFX", 15)
if not fxRemote then return end

-- Oficjalne, darmowe assety ProSoundEffects
local SFX = {
	extinguisher = "rbxassetid://9113044491", -- Aerosol Spray 5 (CO2 / proszek)
	switch       = "rbxassetid://9120484518", -- Wall Light Switch 2
	network      = "rbxassetid://9118727603", -- Rotary Switch 2
	water        = "rbxassetid://9117941991", -- Puddle Impact Splash
	crackle      = "rbxassetid://9119241415", -- Gritty rock/ember pop
	chair        = "rbxassetid://9113770254", -- Chair Drop 9 (drewno)
	chalk        = "rbxassetid://9117189686", -- Dry brush / kreda
	lighter      = "rbxassetid://9125399660", -- Crisp snap click
	pickup       = "rbxassetid://9119999603", -- Soft prop set-down/pickup
}

local fxFolder = Workspace:FindFirstChild("_ClientClassroomFX")
if fxFolder then fxFolder:Destroy() end
fxFolder = Instance.new("Folder")
fxFolder.Name = "_ClientClassroomFX"
fxFolder.Parent = Workspace

-- Pula węzłów FX (Part + Attachment + Sound + ParticleEmitter)
local pool = {}
local function acquireNode(pos, lookAtPos)
	local node = table.remove(pool)
	if not node then
		local p = Instance.new("Part")
		p.Name = "FXNode"
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Transparency = 1
		p.CastShadow = false
		local att = Instance.new("Attachment", p)
		local snd = Instance.new("Sound", p)
		snd.RollOffMode = Enum.RollOffMode.InverseTapered
		snd.RollOffMinDistance = 6
		snd.RollOffMaxDistance = 52
		local pe = Instance.new("ParticleEmitter", att)
		pe.Enabled = false
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		p.Parent = fxFolder
		node = { part = p, att = att, snd = snd, pe = pe }
	end
	if lookAtPos and (lookAtPos - pos).Magnitude > 0.05 then
		node.part.CFrame = CFrame.lookAt(pos, lookAtPos)
	else
		node.part.CFrame = CFrame.new(pos)
	end
	return node
end

local function releaseNode(node, delaySec)
	task.delay(delaySec, function()
		if not node or not node.part or not node.part.Parent then return end
		node.pe.Enabled = false
		node.pe.Rate = 0
		node.snd:Stop()
		if #pool < 14 then
			table.insert(pool, node)
		else
			node.part:Destroy()
		end
	end)
end

local function play3DSound(node, id, vol, speed)
	if not id then return end
	node.snd.SoundId = id
	node.snd.Volume = vol or 0.5
	node.snd.PlaybackSpeed = speed or (0.94 + math.random() * 0.12)
	node.snd.TimePosition = 0
	pcall(function() node.snd:Play() end)
end

local function subtleCameraPunch(strength)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local orig = cam.FieldOfView
	local tw1 = TweenService:Create(cam, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = orig + strength })
	tw1:Play()
	tw1.Completed:Once(function()
		TweenService:Create(cam, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = orig }):Play()
	end)
end

local function playExtinguisherSpray(originPos, targetPos, shooterUserId)
	local dirVec = targetPos - originPos
	local dist = math.clamp(dirVec.Magnitude, 2, 16)

	-- 1. Strumień piany/proszku CO2 z dyszy w kierunku nauczyciela
	local jet = acquireNode(originPos, targetPos)
	jet.pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	jet.pe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(236, 244, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 224, 236)),
	})
	jet.pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.45, 1.35),
		NumberSequenceKeypoint.new(1, 2.8),
	})
	jet.pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.65, 0.32),
		NumberSequenceKeypoint.new(1, 1),
	})
	jet.pe.Lifetime = NumberRange.new(0.32, 0.58)
	jet.pe.Speed = NumberRange.new(dist * 2.1, dist * 2.8)
	jet.pe.SpreadAngle = Vector2.new(12, 10)
	jet.pe.EmissionDirection = Enum.NormalId.Front
	jet.pe.Drag = 2.6
	jet.pe.Acceleration = Vector3.new(0, -1.8, 0)
	jet.pe.LightEmission = 0.08
	jet.pe.Rate = 110
	jet.pe.Enabled = true
	play3DSound(jet, SFX.extinguisher, 0.72, 0.96 + math.random() * 0.08)

	task.delay(1.15, function()
		if jet.pe then jet.pe.Enabled = false end
	end)
	releaseNode(jet, 2.9)

	-- 2. Gęsta chmura proszku unosząca się wokół celu (opada powoli przez 4s)
	local cloud = acquireNode(targetPos)
	cloud.pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	cloud.pe.Color = ColorSequence.new(Color3.fromRGB(242, 246, 252))
	cloud.pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.6),
		NumberSequenceKeypoint.new(0.4, 3.8),
		NumberSequenceKeypoint.new(1, 5.2),
	})
	cloud.pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.34),
		NumberSequenceKeypoint.new(0.6, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	cloud.pe.Lifetime = NumberRange.new(1.4, 2.3)
	cloud.pe.Speed = NumberRange.new(1.0, 2.8)
	cloud.pe.SpreadAngle = Vector2.new(180, 180)
	cloud.pe.Drag = 3.0
	cloud.pe.Acceleration = Vector3.new(0, -0.8, 0)
	cloud.pe.LightEmission = 0.04
	cloud.pe.Rate = 0
	cloud.pe:Emit(32)
	task.delay(0.35, function()
		if cloud.pe then cloud.pe:Emit(20) end
	end)
	releaseNode(cloud, 3.6)

	if shooterUserId == player.UserId then
		subtleCameraPunch(2.4)
	end
end

local function playBugBurn(pos)
	local n = acquireNode(pos)
	n.pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	n.pe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 100)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 118, 28)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(68, 42, 32)),
	})
	n.pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	n.pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	n.pe.Lifetime = NumberRange.new(0.35, 0.75)
	n.pe.Speed = NumberRange.new(2.2, 6.0)
	n.pe.SpreadAngle = Vector2.new(160, 160)
	n.pe.Acceleration = Vector3.new(0, 4.5, 0)
	n.pe.LightEmission = 0.85
	n.pe.Rate = 0
	n.pe:Emit(24)
	play3DSound(n, SFX.crackle, 0.42, 1.35 + math.random() * 0.18)
	releaseNode(n, 1.3)

	local sm = acquireNode(pos + Vector3.new(0, 0.15, 0))
	sm.pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	sm.pe.Color = ColorSequence.new(Color3.fromRGB(58, 52, 48))
	sm.pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1.8),
	})
	sm.pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	sm.pe.Lifetime = NumberRange.new(0.8, 1.4)
	sm.pe.Speed = NumberRange.new(1.2, 2.4)
	sm.pe.SpreadAngle = Vector2.new(30, 30)
	sm.pe.Acceleration = Vector3.new(0, 1.5, 0)
	sm.pe.LightEmission = 0
	sm.pe.Rate = 0
	sm.pe:Emit(10)
	releaseNode(sm, 1.8)
end

local function playBugScare(pos)
	local n = acquireNode(pos + Vector3.new(0, 0.1, 0))
	n.pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	n.pe.Color = ColorSequence.new(Color3.fromRGB(196, 184, 158))
	n.pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	n.pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	n.pe.Lifetime = NumberRange.new(0.28, 0.52)
	n.pe.Speed = NumberRange.new(1.4, 3.2)
	n.pe.SpreadAngle = Vector2.new(180, 35)
	n.pe.Acceleration = Vector3.new(0, 0.4, 0)
	n.pe.LightEmission = 0
	n.pe.Rate = 0
	n.pe:Emit(9)
	play3DSound(n, SFX.crackle, 0.24, 1.85 + math.random() * 0.25)
	releaseNode(n, 0.9)
end

local function playBurst(pos, col1, col2, count, size0, size1, speedMin, speedMax, soundId, vol, pitch, tex, lightEm)
	local n = acquireNode(pos)
	n.pe.Texture = tex or "rbxasset://textures/particles/smoke_main.dds"
	n.pe.Color = ColorSequence.new(col1, col2 or col1)
	n.pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size0 or 0.35), NumberSequenceKeypoint.new(1, size1 or 1.2) })
	n.pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	n.pe.Lifetime = NumberRange.new(0.32, 0.72)
	n.pe.Speed = NumberRange.new(speedMin or 1.5, speedMax or 4.5)
	n.pe.SpreadAngle = Vector2.new(160, 160)
	n.pe.Acceleration = Vector3.new(0, -1.5, 0)
	n.pe.LightEmission = lightEm or 0
	n.pe.Rate = 0
	n.pe:Emit(count or 12)
	if soundId then play3DSound(n, soundId, vol, pitch) end
	releaseNode(n, 1.5)
end

fxRemote.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "extinguisher_spray" and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
		playExtinguisherSpray(a, b, c)
	elseif kind == "bug_burn" and typeof(a) == "Vector3" then
		playBugBurn(a)
	elseif kind == "bug_scare" and typeof(a) == "Vector3" then
		playBugScare(a)
	elseif kind == "water_spit" and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
		local n = acquireNode(a, b)
		n.pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		n.pe.Color = ColorSequence.new(Color3.fromRGB(140, 210, 255), Color3.fromRGB(220, 244, 255))
		n.pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0.08) })
		n.pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		n.pe.Lifetime = NumberRange.new(0.28, 0.55)
		n.pe.Speed = NumberRange.new(8, 16)
		n.pe.SpreadAngle = Vector2.new(16, 16)
		n.pe.EmissionDirection = Enum.NormalId.Front
		n.pe.Acceleration = Vector3.new(0, -16, 0)
		n.pe.LightEmission = 0.25
		n.pe.Rate = 0
		n.pe:Emit(20)
		play3DSound(n, SFX.water, 0.45, 1.15 + math.random() * 0.15)
		releaseNode(n, 1.2)
	elseif kind == "chair_place" and typeof(a) == "Vector3" then
		playBurst(a + Vector3.new(0, 0.2, 0), Color3.fromRGB(214, 206, 188), Color3.fromRGB(178, 168, 148), 10, 0.35, 1.3, 1.2, 2.8, SFX.chair, 0.45, 0.95 + math.random() * 0.1)
	elseif kind == "chalk_draw" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(246, 244, 232), Color3.fromRGB(220, 224, 214), 10, 0.25, 0.9, 0.8, 2.2, SFX.chalk, 0.32, 1.25)
	elseif kind == "chalk_wipe" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(240, 242, 236), Color3.fromRGB(205, 212, 204), 18, 0.5, 1.9, 1.0, 2.6, SFX.chalk, 0.38, 0.85)
	elseif kind == "smartboard_hack" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(74, 222, 128), Color3.fromRGB(16, 185, 129), 18, 0.25, 0.05, 2.5, 7.0, SFX.network, 0.42, 1.35, "rbxasset://textures/particles/sparkles_main.dds", 0.9)
	elseif kind == "fuse_flip" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(255, 228, 118), Color3.fromRGB(255, 142, 42), 14, 0.22, 0.04, 3.0, 7.5, SFX.switch, 0.65, b and 0.72 or 1.05, "rbxasset://textures/particles/sparkles_main.dds", 0.95)
	elseif kind == "lighter_toggle" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(255, 215, 110), Color3.fromRGB(255, 120, 30), b and 10 or 4, 0.16, 0.03, 1.5, 3.8, SFX.lighter, 0.34, b and 1.65 or 1.2, "rbxasset://textures/particles/sparkles_main.dds", 0.9)
	elseif kind == "flower_eat" and typeof(a) == "Vector3" then
		playBurst(a + Vector3.new(0, 0.8, 0), Color3.fromRGB(238, 92, 134), Color3.fromRGB(76, 168, 86), 12, 0.22, 0.08, 1.5, 4.0, SFX.pickup, 0.28, 1.3)
	elseif kind == "desk_burn" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(255, 200, 78), Color3.fromRGB(235, 76, 22), 26, 0.38, 0.08, 2.5, 7.5, SFX.crackle, 0.55, 0.9, "rbxasset://textures/particles/sparkles_main.dds", 0.9)
	elseif kind == "pickup_prop" and typeof(a) == "Vector3" then
		playBurst(a, Color3.fromRGB(232, 224, 206), Color3.fromRGB(196, 186, 162), 6, 0.2, 0.65, 0.8, 2.0, SFX.pickup, 0.30, 1.15)
	end
end)
