-- SchoolAudioClient v3: Realistyczne SFX (ProSoundEffects) dla dzwonka, bezpieczników, interakcji i napięcia
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local gs = ReplicatedStorage:WaitForChild("GameState")
local gameStarted = gs:WaitForChild("GameStarted")
local roundPhase = gs:WaitForChild("RoundPhase", 10)
local teacherRage = gs:WaitForChild("TeacherRage", 10)

local folder = SoundService:FindFirstChild("SchoolSFX")
if folder then folder:Destroy() end
folder = Instance.new("Folder")
folder.Name = "SchoolSFX"
folder.Parent = SoundService

local function makeSound(name, soundId, vol, speed)
	local snd = Instance.new("Sound")
	snd.Name = name
	snd.SoundId = soundId
	snd.Volume = vol
	snd.PlaybackSpeed = speed or 1
	snd.Parent = folder
	return snd
end

local bellPing    = makeSound("SchoolBell", "rbxasset://sounds/electronicpingshort.wav", 0.32, 0.72)
local rageThump   = makeSound("RageThump", "rbxassetid://9113770254", 0.20, 0.55)
local powerFlip   = makeSound("PowerFlip", "rbxassetid://9120484518", 0.36, 0.85)
local promptShow  = makeSound("PromptHover", "rbxassetid://9120484518", 0.08, 1.85)
local promptTick  = makeSound("PromptTick", "rbxassetid://9118727603", 0.16, 1.35)
local promptDeny  = makeSound("PromptDeny", "rbxassetid://9125399660", 0.14, 0.85)

local function playOneShot(snd, speed)
	if not snd then return end
	if speed then snd.PlaybackSpeed = speed end
	snd.TimePosition = 0
	pcall(function() snd:Play() end)
end

local function ringSchoolBell(times)
	task.spawn(function()
		for i = 1, (times or 3) do
			playOneShot(bellPing, 0.72 + (i % 2) * 0.03)
			task.wait(0.24)
		end
	end)
end

local lastStarted = gameStarted.Value
gameStarted:GetPropertyChangedSignal("Value"):Connect(function()
	local now = gameStarted.Value
	if now and not lastStarted then
		ringSchoolBell(3)
	end
	lastStarted = now
end)

if roundPhase then
	roundPhase:GetPropertyChangedSignal("Value"):Connect(function()
		if roundPhase.Value == "ENDED" then
			ringSchoolBell(5)
		end
	end)
end

Workspace:GetAttributeChangedSignal("SchoolPowerOff"):Connect(function()
	local off = Workspace:GetAttribute("SchoolPowerOff") == true
	playOneShot(powerFlip, off and 0.65 or 1.08)
end)

local lastHoverAt = 0
ProximityPromptService.PromptShown:Connect(function()
	if not gameStarted.Value then return end
	local now = os.clock()
	if now - lastHoverAt < 0.18 then return end
	lastHoverAt = now
	playOneShot(promptShow, 1.75 + math.random() * 0.2)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local iType = prompt and prompt:GetAttribute("InteractionType")
	if iType == "bug" then
		playOneShot(promptTick, 1.65)
	elseif iType == "power" or iType == "network" then
		playOneShot(powerFlip, 0.95)
	elseif iType == "extinguisher" or iType == "alarm" then
		playOneShot(promptTick, 1.1)
	else
		playOneShot(promptTick, 1.35 + math.random() * 0.12)
	end
end)

local lastRage = teacherRage and teacherRage.Value or 0
if teacherRage then
	teacherRage:GetPropertyChangedSignal("Value"):Connect(function()
		local r = teacherRage.Value
		if r > lastRage and gameStarted.Value then
			playOneShot(rageThump, 0.52 + math.clamp(r / 200, 0, 0.25))
		end
		lastRage = r
	end)
end
