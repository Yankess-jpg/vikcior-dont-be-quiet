local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local model = Workspace:FindFirstChild("Model")
if not model then
	return
end
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local openPanel = remotes:WaitForChild("OpenModelPanel")
local prompt = model:FindFirstChild("ModelInteractionPrompt", true)

if not prompt or not prompt:IsA("ProximityPrompt") then
	return
end

prompt.Triggered:Connect(function(player)
	openPanel:FireClient(player, model.Name)
end)
