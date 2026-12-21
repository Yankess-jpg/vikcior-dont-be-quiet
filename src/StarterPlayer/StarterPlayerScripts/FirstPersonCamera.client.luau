local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local playerScripts = player:WaitForChild("PlayerScripts")
local gameStarted = ReplicatedStorage:WaitForChild("GameState"):WaitForChild("GameStarted")

local controls = nil
task.spawn(function()
	local pmInst = playerScripts:FindFirstChild("PlayerModule") or playerScripts:WaitForChild("PlayerModule", 3)
	if not pmInst then return end
	local ok, pm = pcall(require, pmInst)
	if ok and pm and pm.GetControls then
		controls = pm:GetControls()
	end
end)

local lookCameraOrigin = nil
local lookYaw, lookPitch = 0, 0
local lookLeftHeld, lookRightHeld = false, false

local function initializeDeskLook()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local pitch, yaw = cam.CFrame:ToOrientation()
	lookCameraOrigin = cam.CFrame.Position
	lookPitch, lookYaw = pitch, yaw
	lookLeftHeld, lookRightHeld = false, false
end

player:GetAttributeChangedSignal("DeskLookAround"):Connect(function()
	if player:GetAttribute("DeskLookAround") == true then initializeDeskLook() end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or player:GetAttribute("DeskLookAround") ~= true then return end
	if input.KeyCode == Enum.KeyCode.A then lookLeftHeld = true
	elseif input.KeyCode == Enum.KeyCode.D then lookRightHeld = true end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.A then lookLeftHeld = false
	elseif input.KeyCode == Enum.KeyCode.D then lookRightHeld = false end
end)

local savedCameraCFrame = nil
player:SetAttribute("MonitorTargetCFrame", nil)
local savedWalkSpeed = 16
local savedJumpPower = 50
local savedJumpHeight = 7.2
local savedAutoRotate = true

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function isPhoneOpen()
	local pg = playerGui:FindFirstChild("PhoneUI")
	return pg ~= nil and pg:IsA("ScreenGui") and pg.Enabled
end

local function applyCameraAndControlMode()
	if not gameStarted.Value then
		-- Let ClassMenuClient handle camera/cursor while in lobby/menu
		return
	end

	local usingPC = player:GetAttribute("UsingDeskComputer") == true
	local cam = workspace.CurrentCamera
	local hum = getHumanoid()

	if usingPC then
		if cam then
			savedCameraCFrame = cam.CFrame
			cam.CameraType = Enum.CameraType.Scriptable
		end

		if controls then
			pcall(function() controls:Disable() end)
		end
		if hum then
			if hum.WalkSpeed > 0 then savedWalkSpeed = hum.WalkSpeed end
			if hum.JumpPower > 0 then savedJumpPower = hum.JumpPower end
			if hum.JumpHeight > 0 then savedJumpHeight = hum.JumpHeight end
			savedAutoRotate = hum.AutoRotate
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
			hum.AutoRotate = false
		end

		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 12
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	else
		if controls then
			pcall(function() controls:Enable() end)
		end
		if hum then
			hum.WalkSpeed = savedWalkSpeed > 0 and savedWalkSpeed or 16
			hum.JumpPower = savedJumpPower > 0 and savedJumpPower or 50
			hum.JumpHeight = savedJumpHeight > 0 and savedJumpHeight or 7.2
			hum.AutoRotate = savedAutoRotate
		end
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			if hum then
				cam.CameraSubject = hum
			end
		end
		savedCameraCFrame = nil
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		if not isPhoneOpen() then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	if not gameStarted.Value then return end
	local usingPC = player:GetAttribute("UsingDeskComputer") == true
	local phoneOpen = isPhoneOpen()
	local cam = workspace.CurrentCamera

	if usingPC then
		local lookingAround = player:GetAttribute("DeskLookAround") == true
		local targetCF = player:GetAttribute("MonitorTargetCFrame")
		if lookingAround then
			if cam then
				if not lookCameraOrigin then initializeDeskLook() end
				cam.CameraType = Enum.CameraType.Scriptable
				local mouseDelta = UserInputService:GetMouseDelta()
				lookYaw += ((lookLeftHeld and 1 or 0) - (lookRightHeld and 1 or 0)) * 1.8 * dt - mouseDelta.X * 0.0028
				lookPitch = math.clamp(lookPitch - mouseDelta.Y * 0.0028, -1.15, 1.15)
				cam.CFrame = CFrame.new(lookCameraOrigin) * CFrame.fromOrientation(lookPitch, lookYaw, 0)
			end
		else
			if cam and not player:GetAttribute("UsingDeskComputerZoom") then
				if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
				if typeof(targetCF) == "CFrame" then cam.CFrame = targetCF elseif savedCameraCFrame then cam.CFrame = savedCameraCFrame end
			end
		end
		UserInputService.MouseBehavior = lookingAround and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = not lookingAround
	else
		if cam and cam.CameraType ~= Enum.CameraType.Custom then
			cam.CameraType = Enum.CameraType.Custom
			local hum = getHumanoid()
			if hum then cam.CameraSubject = hum end
		end
		if phoneOpen then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.1)
	applyCameraAndControlMode()
end)

player:GetAttributeChangedSignal("UsingDeskComputer"):Connect(applyCameraAndControlMode)
gameStarted.Changed:Connect(function()
	if gameStarted.Value then
		task.defer(applyCameraAndControlMode)
	end
end)

player:SetAttribute("UsingDeskComputer", false)
