-- CameraZoomController (LocalScript in StarterPlayerScripts)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local zoomLockEvent   = ReplicatedStorage:WaitForChild("ZoomLockEvent", 8)
local zoomUnlockEvent = ReplicatedStorage:WaitForChild("ZoomUnlockEvent", 8)

local DEFAULT_MIN = 0.5
local DEFAULT_MAX = 70   -- change if your game uses different default

if zoomLockEvent then
	zoomLockEvent.OnClientEvent:Connect(function()
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		-- Optional: force first person
		-- player.CameraMode = Enum.CameraMode.LockFirstPerson
	end)
end

if zoomUnlockEvent then
	zoomUnlockEvent.OnClientEvent:Connect(function()
		player.CameraMinZoomDistance = DEFAULT_MIN
		player.CameraMaxZoomDistance = DEFAULT_MAX
		-- player.CameraMode = Enum.CameraMode.Classic   -- if you forced it earlier
	end)
end