local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gameStarted = ReplicatedStorage:WaitForChild("GameState"):WaitForChild("GameStarted")

-- Remove legacy standalone StaminaHUD so unified school dock renders it cleanly
local old = playerGui:FindFirstChild("StaminaHUD")
if old then old:Destroy() end

local WALK_SPEED = 16
local SPRINT_SPEED = 25
local MAX_STAMINA = 100
local DRAIN_RATE = 22
local REGEN_RATE = 16
local REGEN_DELAY = 0.8
local EXHAUST_RECOVERY = 25

local stamina = MAX_STAMINA
local exhausted = false
local regenTimer = 0
local shiftHeld = false

player:SetAttribute("StaminaValue", stamina)
player:SetAttribute("StaminaExhausted", false)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		shiftHeld = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		shiftHeld = false
	end
end)

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end

player.CharacterAdded:Connect(function()
	stamina = MAX_STAMINA
	exhausted = false
	regenTimer = 0
	player:SetAttribute("StaminaValue", stamina)
	player:SetAttribute("StaminaExhausted", false)
end)

RunService.Heartbeat:Connect(function(dt)
	local usingPC = player:GetAttribute("UsingDeskComputer") == true
	if usingPC or not gameStarted.Value then
		return
	end

	local humanoid = getHumanoid()
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local isMoving = humanoid.MoveDirection.Magnitude > 0.05
	local wantsSprint = shiftHeld and isMoving and not exhausted and stamina > 0

	if wantsSprint then
		humanoid.WalkSpeed = SPRINT_SPEED
		stamina = math.max(0, stamina - DRAIN_RATE * dt)
		regenTimer = REGEN_DELAY
		if stamina <= 0 then
			exhausted = true
			humanoid.WalkSpeed = WALK_SPEED
		end
	else
		humanoid.WalkSpeed = WALK_SPEED
		if regenTimer > 0 then
			regenTimer = math.max(0, regenTimer - dt)
		else
			stamina = math.min(MAX_STAMINA, stamina + REGEN_RATE * dt)
			if exhausted and stamina >= EXHAUST_RECOVERY then
				exhausted = false
			end
		end
	end

	player:SetAttribute("StaminaValue", math.floor(stamina + 0.5))
	player:SetAttribute("StaminaExhausted", exhausted)
end)
