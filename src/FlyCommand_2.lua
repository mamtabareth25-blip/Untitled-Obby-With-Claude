-- FlyCommand_local.lua
-- LocalScript — Place inside StarterPlayerScripts
-- Handles /fly and /unfly for: aarav24247, idk_khokha, idk_himanshu
-- Server scripts fire AdminRemote with "Fly", true/false to trigger this

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

-- ─── ADMIN LIST ───────────────────────────────────────────────
local ADMINS = {
	["aarav24247"]  = true,
	["idk_khokha"]  = true,
	["idk_himanshu"] = true,
}

-- ─── FLY SETTINGS ─────────────────────────────────────────────
local FLY_SPEED       = 60    -- Normal fly speed (studs/sec)
local SPRINT_SPEED    = 120   -- Speed when holding Shift while flying
local VERTICAL_SPEED  = 40    -- Up/Down speed
local TWEEN_TIME      = 0.25  -- Smoothing time for velocity transitions

-- ─── STATE ────────────────────────────────────────────────────
local isFlying       = false
local flyConnection  = nil
local bodyVelocity   = nil
local bodyGyro       = nil

-- ─── WAIT FOR REMOTE ──────────────────────────────────────────
local AdminRemote = ReplicatedStorage:WaitForChild("AdminRemote", 10)

-- ─── GUI: FLY INDICATOR ───────────────────────────────────────
local function createFlyGui()
	-- Remove old one if it exists
	local old = PlayerGui:FindFirstChild("FlyIndicatorGui")
	if old then old:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FlyIndicatorGui"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = PlayerGui

	local frame = Instance.new("Frame")
	frame.Name = "FlyFrame"
	frame.Size = UDim2.new(0, 140, 0, 38)
	frame.Position = UDim2.new(0.5, -70, 0, 12)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.Parent = screenGui

	local corner = Instance.new("UICorner", frame)
	corner.CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke", frame)
	stroke.Color = Color3.fromRGB(100, 180, 255)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.3

	local label = Instance.new("TextLabel")
	label.Name = "FlyLabel"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = "✈  FLY MODE"
	label.TextColor3 = Color3.fromRGB(100, 200, 255)
	label.TextSize = 16
	label.Font = Enum.Font.GothamBold
	label.Parent = frame

	-- Pulse animation
	local tweenIn = TweenService:Create(stroke, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Transparency = 0.7})
	tweenIn:Play()

	return screenGui
end

local flyGui = nil

-- ─── CLEAN UP FLY ─────────────────────────────────────────────
local function cleanupFly()
	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end
	if bodyVelocity and bodyVelocity.Parent then
		bodyVelocity:Destroy()
		bodyVelocity = nil
	end
	if bodyGyro and bodyGyro.Parent then
		bodyGyro:Destroy()
		bodyGyro = nil
	end
	if flyGui then
		flyGui:Destroy()
		flyGui = nil
	end
end

-- ─── START FLY ────────────────────────────────────────────────
local function startFly()
	if isFlying then return end

	local character = LocalPlayer.Character
	if not character then return end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid then return end

	isFlying = true
	humanoid.PlatformStand = true  -- Disables default movement while flying

	-- Create BodyVelocity for movement
	bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.Name = "FlyVelocity"
	bodyVelocity.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bodyVelocity.Velocity = Vector3.zero
	bodyVelocity.Parent = hrp

	-- Create BodyGyro to keep player upright and facing camera
	bodyGyro = Instance.new("BodyGyro")
	bodyGyro.Name = "FlyGyro"
	bodyGyro.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
	bodyGyro.P = 1e4
	bodyGyro.D = 500
	bodyGyro.CFrame = hrp.CFrame
	bodyGyro.Parent = hrp

	-- Show GUI
	flyGui = createFlyGui()

	-- ─── FLY LOOP ─────────────────────────────────────────────
	flyConnection = RunService.Heartbeat:Connect(function(dt)
		-- Re-grab character references in case of respawn
		character = LocalPlayer.Character
		if not character then cleanupFly() isFlying = false return end
		hrp = character:FindFirstChild("HumanoidRootPart")
		humanoid = character:FindFirstChildOfClass("Humanoid")
		if not hrp or not humanoid then cleanupFly() isFlying = false return end

		-- Reattach constraints if they got parented away
		if not bodyVelocity or not bodyVelocity.Parent then
			cleanupFly(); isFlying = false; return
		end

		local speed = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and SPRINT_SPEED or FLY_SPEED
		local camCF  = Camera.CFrame
		local moveDir = Vector3.zero

		-- WASD / Arrow Keys — relative to camera look direction
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
			moveDir = moveDir + camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
			moveDir = moveDir - camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			moveDir = moveDir - camCF.RightVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			moveDir = moveDir + camCF.RightVector
		end

		-- Space = up, Ctrl = down (vertical axis, world-space)
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			moveDir = moveDir + Vector3.new(0, 1, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
			moveDir = moveDir - Vector3.new(0, 1, 0)
		end

		-- Normalize horizontal and apply vertical separately
		local horizontal = Vector3.new(moveDir.X, 0, moveDir.Z)
		local vertical   = Vector3.new(0, moveDir.Y, 0)

		local targetVelocity = Vector3.zero
		if horizontal.Magnitude > 0 then
			targetVelocity = targetVelocity + horizontal.Unit * speed
		end
		if vertical.Magnitude > 0 then
			targetVelocity = targetVelocity + vertical.Unit * VERTICAL_SPEED
		end

		-- Smooth velocity transition
		bodyVelocity.Velocity = bodyVelocity.Velocity:Lerp(targetVelocity, math.min(dt / TWEEN_TIME, 1))

		-- Keep character facing camera yaw (no pitch tilt)
		bodyGyro.CFrame = CFrame.new(hrp.Position, hrp.Position + Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z))
	end)
end

-- ─── STOP FLY ─────────────────────────────────────────────────
local function stopFly()
	if not isFlying then return end
	isFlying = false
	cleanupFly()

	local character = LocalPlayer.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.PlatformStand = false  -- Restore normal movement
		end
	end
end

-- ─── SELF-ACTIVATE: Admin types /fly or /unfly in chat ────────
-- This handles the case where the admin uses the command on THEMSELVES
-- from ANY of the three admin server scripts, all of which fire AdminRemote.

if ADMINS[LocalPlayer.Name] then
	-- Listen for server-fired events
	if AdminRemote then
		AdminRemote.OnClientEvent:Connect(function(action, value)
			if action == "Fly" then
				if value == true then
					startFly()
				elseif value == false then
					stopFly()
				end
			end
		end)
	end

	-- Also allow the admin to toggle fly themselves with F key as a shortcut
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.F then
			if isFlying then
				stopFly()
			else
				startFly()
			end
		end
	end)
end

-- ─── HANDLE CHARACTER RESPAWN ─────────────────────────────────
LocalPlayer.CharacterAdded:Connect(function()
	if isFlying then
		-- Stop fly cleanly on respawn (server will re-fire if admin re-enables)
		isFlying = false
		cleanupFly()
	end
end)