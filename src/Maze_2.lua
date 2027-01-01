-- Maze Camera Zoom Control - Fixed and Optimized
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Wait for RemoteEvents with timeout to prevent hanging
local lockEvent = ReplicatedStorage:FindFirstChild("LockZoom")
local unlockEvent = ReplicatedStorage:FindFirstChild("UnlockZoom")

-- Only connect if events exist
if lockEvent then
    lockEvent.OnClientEvent:Connect(function()
        player.CameraMinZoomDistance = 5
        player.CameraMaxZoomDistance = 5
    end)
else
    warn("[Maze] LockZoom RemoteEvent not found in ReplicatedStorage")
end

if unlockEvent then
    unlockEvent.OnClientEvent:Connect(function()
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 400
    end)
else
    warn("[Maze] UnlockZoom RemoteEvent not found in ReplicatedStorage")
end

print("[Maze] Camera zoom control initialized!")

