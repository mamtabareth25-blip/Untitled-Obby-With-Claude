--[[
	Professional Obby Loading Screen (Enhanced)
	Location: ReplicatedFirst -> LocalScript
	
	Enhancements:
	- Title breathing animation & Loading Bar shimmer effect.
	- Skip button hover/click animations.
	- Failsafe timeout (prevents infinite loading on bad connections).
	- Scans both Workspace and ReplicatedStorage for assets.
	- Cleaned up typos and optimized asset rendering.
--]]

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Immediately remove the default Roblox loading screen
ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Constants
local MAX_LOAD_TIME = 15 -- Force finish loading after 15 seconds to prevent soft-locks
local MIN_LOAD_TIME = 5 -- Minimum time to show the screen so it doesn't just flash on high-end PCs

-- ==========================================
-- 1. UI CONSTRUCTION (Procedural Generation)
-- ==========================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CustomLoadingScreen"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 9999
screenGui.Parent = playerGui

-- Dark Background
local background = Instance.new("Frame")
background.Name = "Background"
background.Size = UDim2.new(1, 0, 1, 0)
background.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
background.BorderSizePixel = 0
background.Parent = screenGui

-- Game Title
local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(0.8, 0, 0.15, 0)
title.Position = UDim2.new(0.5, 0, 0.35, 0)
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = "Untitled Obby Game"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextScaled = true
title.Parent = background

local titleGradient = Instance.new("UIGradient")
titleGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 160, 180))
})
titleGradient.Rotation = 90
titleGradient.Parent = title

-- Loading Bar Background
local barBackground = Instance.new("Frame")
barBackground.Name = "BarBackground"
barBackground.Size = UDim2.new(0.6, 0, 0.03, 0)
barBackground.Position = UDim2.new(0.5, 0, 0.75, 0)
barBackground.AnchorPoint = Vector2.new(0.5, 0.5)
barBackground.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
barBackground.BorderSizePixel = 0
barBackground.Parent = background

local barShadow = Instance.new("UIStroke")
barShadow.Color = Color3.fromRGB(0, 0, 0)
barShadow.Thickness = 2
barShadow.Transparency = 0.5
barShadow.Parent = barBackground

local barCorner1 = Instance.new("UICorner")
barCorner1.CornerRadius = UDim.new(1, 0)
barCorner1.Parent = barBackground

-- Loading Bar Fill
local barFill = Instance.new("Frame")
barFill.Name = "BarFill"
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
barFill.BorderSizePixel = 0
barFill.Parent = barBackground

local barCorner2 = Instance.new("UICorner")
barCorner2.CornerRadius = UDim.new(1, 0)
barCorner2.Parent = barFill

local barGradient = Instance.new("UIGradient")
barGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 85, 0)),    -- Intense Orange
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 170, 0)), -- Yellow highlight
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 60))     -- Intense Red
})
barGradient.Parent = barFill

-- Loading Percentage Text
local percentageText = Instance.new("TextLabel")
percentageText.Name = "PercentageText"
percentageText.Size = UDim2.new(1, 0, 2, 0)
percentageText.Position = UDim2.new(0.5, 0, -1.8, 0)
percentageText.AnchorPoint = Vector2.new(0.5, 0.5)
percentageText.BackgroundTransparency = 1
percentageText.Font = Enum.Font.GothamBold
percentageText.Text = "0%"
percentageText.TextColor3 = Color3.fromRGB(255, 255, 255)
percentageText.TextScaled = true
percentageText.Parent = barBackground

-- Dynamic Tips Text
local tipText = Instance.new("TextLabel")
tipText.Name = "TipText"
tipText.Size = UDim2.new(0.8, 0, 0.04, 0)
tipText.Position = UDim2.new(0.5, 0, 0.82, 0)
tipText.AnchorPoint = Vector2.new(0.5, 0.5)
tipText.BackgroundTransparency = 1
tipText.Font = Enum.Font.GothamMedium
tipText.Text = "Loading assets..."
tipText.TextColor3 = Color3.fromRGB(180, 180, 200)
tipText.TextScaled = true
tipText.Parent = background

-- Skip Button (Hidden initially)
local skipButton = Instance.new("TextButton")
skipButton.Name = "SkipButton"
skipButton.Size = UDim2.new(0.12, 0, 0.06, 0)
skipButton.Position = UDim2.new(0.97, 0, 0.95, 0)
skipButton.AnchorPoint = Vector2.new(1, 1)
skipButton.BackgroundColor3 = Color3.fromRGB(255, 85, 0)
skipButton.BackgroundTransparency = 1
skipButton.TextTransparency = 1
skipButton.Font = Enum.Font.GothamBold
skipButton.Text = "SKIP >"
skipButton.TextColor3 = Color3.fromRGB(255, 255, 255)
skipButton.TextScaled = true
skipButton.AutoButtonColor = false -- We handle this custom
skipButton.Parent = background

local skipCorner = Instance.new("UICorner")
skipCorner.CornerRadius = UDim.new(0.3, 0)
skipCorner.Parent = skipButton

-- Background Blur Effect
local blurEffect = Instance.new("BlurEffect")
blurEffect.Size = 24
blurEffect.Parent = Lighting

-- Sound
local loadingSound = Instance.new("Sound")
loadingSound.SoundId = "rbxassetid://183784928"
loadingSound.Volume = 0
loadingSound.Looped = true
loadingSound.Parent = screenGui
loadingSound:Play()
TweenService:Create(loadingSound, TweenInfo.new(2), {Volume = 0.5}):Play()


-- ==========================================
-- 2. ANIMATIONS & DYNAMIC TIPS
-- ==========================================

-- Title Breathing Animation
local titleTween = TweenService:Create(title, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Size = UDim2.new(0.82, 0, 0.16, 0)
})
titleTween:Play()

-- Bar Gradient Shimmer Animation
local shimmerTween = TweenService:Create(barGradient, TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), {
	Offset = Vector2.new(1, 0)
})
barGradient.Offset = Vector2.new(-1, 0)
shimmerTween:Play()

-- Skip Button Interactions
skipButton.MouseEnter:Connect(function()
	if skipButton.BackgroundTransparency < 1 then
		TweenService:Create(skipButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(255, 120, 50)}):Play()
	end
end)

skipButton.MouseLeave:Connect(function()
	if skipButton.BackgroundTransparency < 1 then
		TweenService:Create(skipButton, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(255, 85, 0)}):Play()
	end
end)

skipButton.MouseButton1Down:Connect(function()
	if skipButton.BackgroundTransparency < 1 then
		TweenService:Create(skipButton, TweenInfo.new(0.1), {Size = UDim2.new(0.11, 0, 0.05, 0)}):Play()
	end
end)

skipButton.MouseButton1Up:Connect(function()
	if skipButton.BackgroundTransparency < 1 then
		TweenService:Create(skipButton, TweenInfo.new(0.1), {Size = UDim2.new(0.12, 0, 0.06, 0)}):Play()
	end
end)

-- Tips
local tips = {
	"Be aware of the increasing difficulty of the levels.",
	"Use Shift-Lock to make precise jumps around tight corners.",
	"Some platforms might disappear when you touch them...",
	"Take a deep breath. The stages get harder as you progress!",
	"Look for shortcuts, but be careful not to fall!"
}

local tipCoroutine = task.spawn(function()
	local index = 1
	while true do
		TweenService:Create(tipText, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
		task.wait(0.5)

		tipText.Text = tips[index]
		TweenService:Create(tipText, TweenInfo.new(0.5), {TextTransparency = 0}):Play()

		index = (index % #tips) + 1
		task.wait(3.5)
	end
end)


-- ==========================================
-- 3. ASSET LOADING & PROGRESS LOGIC
-- ==========================================

local function gatherAssets()
	local assets = {}
	-- Scans both Workspace and ReplicatedStorage to cache the most important visuals
	local scanTargets = {workspace, ReplicatedStorage}

	for _, target in ipairs(scanTargets) do
		for _, instance in pairs(target:GetDescendants()) do
			if instance:IsA("MeshPart") or instance:IsA("Decal") or instance:IsA("Texture") or instance:IsA("Sound") or instance:IsA("ImageLabel") or instance:IsA("Animation") then
				table.insert(assets, instance)
			end
		end
	end
	return assets
end

local assetsToLoad = gatherAssets()
local totalAssets = #assetsToLoad
local loadedAssets = 0
local targetProgress = 0
local visualProgress = 0
local isLoading = true

local renderConnection
renderConnection = RunService.RenderStepped:Connect(function(deltaTime)
	if isLoading then
		-- Lerp visual progress towards actual progress (Clamp ensures it never breaks limits)
		visualProgress = math.clamp(visualProgress + (targetProgress - visualProgress) * (deltaTime * 5), 0, 1)
		barFill.Size = UDim2.new(visualProgress, 0, 1, 0)
		percentageText.Text = math.floor(visualProgress * 100) .. "%"
	end
end)

local function finishLoading()
	if not isLoading then return end
	isLoading = false

	if renderConnection then renderConnection:Disconnect() end
	if titleTween then titleTween:Cancel() end
	if shimmerTween then shimmerTween:Cancel() end

	-- Force full display smoothly
	barFill.Size = UDim2.new(1, 0, 1, 0)
	percentageText.Text = "100%"

	task.cancel(tipCoroutine)
	TweenService:Create(tipText, TweenInfo.new(0.3), {TextTransparency = 1}):Play()
	task.wait(0.3)
	tipText.Text = "Time To Rock!"
	TweenService:Create(tipText, TweenInfo.new(0.3), {TextTransparency = 0, TextColor3 = Color3.fromRGB(255, 170, 0)}):Play()

	-- Stop sound smoothly
	TweenService:Create(loadingSound, TweenInfo.new(1), {Volume = 0}):Play()

	task.wait(1) 

	-- Fade out Sequence
	local fadeInfo = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	for _, element in pairs(background:GetDescendants()) do
		if element:IsA("TextLabel") or element:IsA("TextButton") then
			TweenService:Create(element, fadeInfo, {TextTransparency = 1, BackgroundTransparency = 1}):Play()
		elseif element:IsA("Frame") then
			TweenService:Create(element, fadeInfo, {BackgroundTransparency = 1}):Play()
		elseif element:IsA("UIStroke") then
			TweenService:Create(element, fadeInfo, {Transparency = 1}):Play()
		end
	end

	TweenService:Create(background, fadeInfo, {BackgroundTransparency = 1}):Play()
	TweenService:Create(blurEffect, fadeInfo, {Size = 0}):Play()

	task.wait(1.1)

	-- Deep Cleanup
	blurEffect:Destroy()
	screenGui:Destroy()
end

-- Button connection
skipButton.MouseButton1Click:Connect(finishLoading)

-- Show skip button after 5 seconds
task.delay(5, function()
	if isLoading then
		TweenService:Create(skipButton, TweenInfo.new(1), {BackgroundTransparency = 0, TextTransparency = 0}):Play()
	end
end)

-- Hard Timeout Failsafe (If player's internet is slow/broken, force them in after max time)
task.delay(MAX_LOAD_TIME, function()
	if isLoading then
		targetProgress = 1
		finishLoading()
	end
end)

-- Execution
if totalAssets > 0 then
	local minWaitFinished = false
	task.delay(MIN_LOAD_TIME, function()
		minWaitFinished = true
		if loadedAssets >= totalAssets then
			finishLoading()
		end
	end)

	ContentProvider:PreloadAsync(assetsToLoad, function(assetId, assetFetchStatus)
		loadedAssets = loadedAssets + 1
		targetProgress = loadedAssets / totalAssets

		if loadedAssets >= totalAssets and minWaitFinished then
			finishLoading()
		end
	end)
else
	-- Empty baseplate fallback
	targetProgress = 1
	task.wait(MIN_LOAD_TIME)
	finishLoading()
end