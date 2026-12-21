local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("GameplayCrosshair")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "GameplayCrosshair"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local dot = Instance.new("Frame")
dot.Name = "CenterDot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = Color3.fromRGB(250, 250, 250)
dot.BackgroundTransparency = 0.08
dot.BorderSizePixel = 0
dot.ZIndex = 1
dot.Parent = gui

local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = dot

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(15, 18, 22)
outline.Thickness = 1
outline.Parent = dot

local function refresh()
	local inComputer = player:GetAttribute("UsingDeskComputer") == true
	local lookingAround = player:GetAttribute("DeskLookAround") == true
	gui.Enabled = not inComputer and not lookingAround
	-- Keep the crosshair dot in normal play; show the mouse pointer only on the computer UI.
	UserInputService.MouseIconEnabled = inComputer and not lookingAround
end

player:GetAttributeChangedSignal("UsingDeskComputer"):Connect(refresh)
player:GetAttributeChangedSignal("DeskLookAround"):Connect(refresh)
refresh()
