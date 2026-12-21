-- WallClockClient: Synchronizuje zegar ścienny 3D w Sali 29 z czasem lekcji (RoundTimeLeft)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local gs = ReplicatedStorage:WaitForChild("GameState")
local roundTimeLeft = gs:WaitForChild("RoundTimeLeft", 10)
local gameStarted = gs:WaitForChild("GameStarted", 10)

local function findHands()
	local cw = Workspace:FindFirstChild("Classroom")
	local det = cw and cw:FindFirstChild("SalaDetails")
	local clk = det and det:FindFirstChild("WallClock3D")
	local face = clk and clk:FindFirstChild("ClockDialPlate")
	local gui = face and face:FindFirstChild("ClockFaceGui")
	local dial = gui and gui:FindFirstChildOfClass("Frame")
	if not dial then return nil, nil end
	return dial:FindFirstChild("MinuteHand"), dial:FindFirstChild("SecondHand")
end

local minHand, secHand = findHands()
local function updateClock()
	if not (minHand and secHand) then
		minHand, secHand = findHands()
		if not (minHand and secHand) then return end
	end
	if gameStarted and gameStarted.Value and roundTimeLeft then
		local left = math.max(0, roundTimeLeft.Value)
		local sec = left % 60
		local minLeft = left / 60
		secHand.Rotation = (60 - sec) * 6
		minHand.Rotation = (5 - minLeft) * 12 -- 5 minutowa lekcja widocznie przesuwa wskazówkę
	else
		local t = os.date("*t")
		secHand.Rotation = t.sec * 6
		minHand.Rotation = t.min * 6
	end
end

if roundTimeLeft then roundTimeLeft:GetPropertyChangedSignal("Value"):Connect(updateClock) end
if gameStarted then gameStarted:GetPropertyChangedSignal("Value"):Connect(updateClock) end
updateClock()
