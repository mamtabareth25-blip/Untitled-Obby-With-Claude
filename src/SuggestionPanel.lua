-- Place this script inside: StarterPlayer -> StarterPlayerScripts
-- Name it: SuggestionClient
-- Note: This script automatically generates the UI! You do not need to build it in StarterGui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Ensure RemoteEvent exists
local suggestionEvent = ReplicatedStorage:WaitForChild("SuggestionEvent", 10)

-- ── CONFIGURATION ────────────────────────────────────────────────────────────
local MAX_CHARS = 300
local COOLDOWN_SEC = 60
local CATEGORIES = { "💡 Idea", "🐛 Bug", "❓ Question", "🎨 Design", "⚙️ Other" }

-- Colors based on the provided image
local Theme = {
	Background = Color3.fromRGB(24, 24, 34),
	DarkBackground = Color3.fromRGB(16, 16, 24),
	Primary = Color3.fromRGB(110, 80, 220),
	PrimaryHover = Color3.fromRGB(130, 100, 240),
	Text = Color3.fromRGB(240, 240, 240),
	SubText = Color3.fromRGB(160, 160, 180),
	Error = Color3.fromRGB(255, 80, 80),
	Success = Color3.fromRGB(80, 255, 120),
	Border = Color3.fromRGB(45, 45, 65)
}
-- ─────────────────────────────────────────────────────────────────────────────

-- ── BUILD THE UI ─────────────────────────────────────────────────────────────
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SuggestionGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Toggle Button (On the right side of screen)
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleSuggestionBtn"
toggleBtn.Size = UDim2.new(0, 50, 0, 50)
toggleBtn.Position = UDim2.new(1, -20, 0.5, 0)
toggleBtn.AnchorPoint = Vector2.new(1, 0.5)
toggleBtn.BackgroundColor3 = Theme.Primary
toggleBtn.Text = "💡"
toggleBtn.TextSize = 24
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = screenGui

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 12)
toggleCorner.Parent = toggleBtn

-- Main Panel
local mainPanel = Instance.new("CanvasGroup")
mainPanel.Name = "MainPanel"
mainPanel.Size = UDim2.new(0, 480, 0, 360)
mainPanel.Position = UDim2.new(0.5, 0, 0.5, 0)
mainPanel.AnchorPoint = Vector2.new(0.5, 0.5)
mainPanel.BackgroundColor3 = Theme.Background
mainPanel.GroupTransparency = 1 -- Hidden initially
mainPanel.Visible = false
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = mainPanel

-- Title
local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -40, 0, 50)
titleText.Position = UDim2.new(0, 20, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "✉️ Send a Suggestion"
titleText.TextColor3 = Theme.Text
titleText.TextSize = 20
titleText.Font = Enum.Font.GothamBold
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = mainPanel

-- Close Button
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -20, 0, 10)
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "✕"
closeBtn.TextColor3 = Theme.SubText
closeBtn.TextSize = 20
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = mainPanel

-- Category Container
local catFrame = Instance.new("Frame")
catFrame.Size = UDim2.new(1, -40, 0, 40)
catFrame.Position = UDim2.new(0, 20, 0, 55)
catFrame.BackgroundTransparency = 1
catFrame.Parent = mainPanel

local catLayout = Instance.new("UIListLayout")
catLayout.FillDirection = Enum.FillDirection.Horizontal
catLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
catLayout.Padding = UDim.new(0, 8)
catLayout.Parent = catFrame

-- Text Box Container
local textBoxFrame = Instance.new("Frame")
textBoxFrame.Size = UDim2.new(1, -40, 0, 160)
textBoxFrame.Position = UDim2.new(0, 20, 0, 110)
textBoxFrame.BackgroundColor3 = Theme.DarkBackground
textBoxFrame.Parent = mainPanel

local textCorner = Instance.new("UICorner")
textCorner.CornerRadius = UDim.new(0, 8)
textCorner.Parent = textBoxFrame

local textStroke = Instance.new("UIStroke")
textStroke.Color = Theme.Border
textStroke.Thickness = 1
textStroke.Parent = textBoxFrame

local textBox = Instance.new("TextBox")
textBox.Size = UDim2.new(1, -20, 1, -20)
textBox.Position = UDim2.new(0.5, 0, 0.5, 0)
textBox.AnchorPoint = Vector2.new(0.5, 0.5)
textBox.BackgroundTransparency = 1
textBox.Text = ""
textBox.PlaceholderText = "Type your message here... (10 to " .. MAX_CHARS .. " characters)"
textBox.PlaceholderColor3 = Theme.SubText
textBox.TextColor3 = Theme.Text
textBox.TextSize = 14
textBox.Font = Enum.Font.GothamMedium
textBox.TextXAlignment = Enum.TextXAlignment.Left
textBox.TextYAlignment = Enum.TextYAlignment.Top
textBox.ClearTextOnFocus = false
textBox.MultiLine = true
textBox.TextWrapped = true
textBox.Parent = textBoxFrame

local charCounter = Instance.new("TextLabel")
charCounter.Size = UDim2.new(0, 100, 0, 20)
charCounter.Position = UDim2.new(1, -10, 1, -25)
charCounter.AnchorPoint = Vector2.new(1, 0)
charCounter.BackgroundTransparency = 1
charCounter.Text = "0 / " .. MAX_CHARS
charCounter.TextColor3 = Theme.SubText
charCounter.TextSize = 12
charCounter.Font = Enum.Font.Gotham
charCounter.TextXAlignment = Enum.TextXAlignment.Right
charCounter.Parent = textBoxFrame

-- Submit Button
local submitBtn = Instance.new("TextButton")
submitBtn.Size = UDim2.new(1, -40, 0, 45)
submitBtn.Position = UDim2.new(0.5, 0, 1, -20)
submitBtn.AnchorPoint = Vector2.new(0.5, 1)
submitBtn.BackgroundColor3 = Theme.Primary
submitBtn.Text = "Submit"
submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
submitBtn.TextSize = 16
submitBtn.Font = Enum.Font.GothamBold
submitBtn.Parent = mainPanel

local submitCorner = Instance.new("UICorner")
submitCorner.CornerRadius = UDim.new(0, 8)
submitCorner.Parent = submitBtn

-- Status Text
local statusText = Instance.new("TextLabel")
statusText.Size = UDim2.new(1, -40, 0, 20)
statusText.Position = UDim2.new(0.5, 0, 1, -70)
statusText.AnchorPoint = Vector2.new(0.5, 1)
statusText.BackgroundTransparency = 1
statusText.Text = ""
statusText.TextColor3 = Theme.Error
statusText.TextSize = 13
statusText.Font = Enum.Font.GothamMedium
statusText.Parent = mainPanel

-- ── LOGIC & FUNCTIONALITY ────────────────────────────────────────────────────
local selectedCategory = CATEGORIES[1]
local isSubmitting = false
local lastSubmitTime = 0
local categoryButtons = {}

-- Utility: Tween function
local function tween(object, properties, time)
	local twInfo = TweenInfo.new(time or 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TweenService:Create(object, twInfo, properties):Play()
end

-- Generate Category Buttons
for i, catName in ipairs(CATEGORIES) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 80, 1, 0)
	btn.BackgroundColor3 = (i == 1) and Theme.Primary or Theme.DarkBackground
	btn.Text = catName
	btn.TextColor3 = Theme.Text
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.AutoButtonColor = false
	btn.Parent = catFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Border
	stroke.Thickness = 1
	stroke.Enabled = (i ~= 1)
	stroke.Parent = btn

	categoryButtons[btn] = catName

	btn.MouseButton1Click:Connect(function()
		selectedCategory = catName
		for b, _ in pairs(categoryButtons) do
			local isSelected = (b == btn)
			tween(b, {BackgroundColor3 = isSelected and Theme.Primary or Theme.DarkBackground}, 0.2)
			b.UIStroke.Enabled = not isSelected
		end
	end)
end

-- Text Box Logic
textBox:GetPropertyChangedSignal("Text"):Connect(function()
	local text = textBox.Text
	if #text > MAX_CHARS then
		textBox.Text = string.sub(text, 1, MAX_CHARS)
		text = textBox.Text
	end
	charCounter.Text = #text .. " / " .. MAX_CHARS
	charCounter.TextColor3 = (#text >= MAX_CHARS) and Theme.Error or Theme.SubText
end)

-- Toggle UI Logic
local isPanelOpen = false
local function togglePanel()
	isPanelOpen = not isPanelOpen
	if isPanelOpen then
		mainPanel.Visible = true
		mainPanel.Size = UDim2.new(0, 450, 0, 340) -- Start slightly smaller for pop effect
		tween(mainPanel, {GroupTransparency = 0}, 0.3)
		tween(mainPanel, {Size = UDim2.new(0, 480, 0, 360)}, 0.4)
	else
		tween(mainPanel, {GroupTransparency = 1}, 0.2)
		tween(mainPanel, {Size = UDim2.new(0, 450, 0, 340)}, 0.2)
		task.delay(0.2, function()
			if not isPanelOpen then mainPanel.Visible = false end
		end)
	end
end

toggleBtn.MouseButton1Click:Connect(togglePanel)
closeBtn.MouseButton1Click:Connect(togglePanel)

-- Submit Logic
local function showStatus(msg, color, delayTime)
	statusText.Text = msg
	statusText.TextColor3 = color
	task.delay(delayTime, function()
		if statusText.Text == msg then statusText.Text = "" end
	end)
end

submitBtn.MouseButton1Click:Connect(function()
	if isSubmitting then return end

	-- Check cooldown locally
	local now = tick()
	local remaining = math.ceil(COOLDOWN_SEC - (now - lastSubmitTime))
	if remaining > 0 then
		showStatus("⏳ Please wait " .. remaining .. "s before sending again.", Theme.Error, 3)
		return
	end

	local message = textBox.Text:match("^%s*(.-)%s*$") or ""
	if #message < 10 then
		showStatus("⚠️ Please write at least 10 characters.", Theme.Error, 3)
		tween(textStroke, {Color = Theme.Error}, 0.15)
		task.delay(1, function() tween(textStroke, {Color = Theme.Border}, 0.3) end)
		return
	end

	isSubmitting = true
	lastSubmitTime = now
	submitBtn.Text = "Sending..."
	tween(submitBtn, {BackgroundColor3 = Theme.PrimaryHover}, 0.2)

	-- Fire Server
	if suggestionEvent then
		suggestionEvent:FireServer(selectedCategory, message)
	end

	-- Fake delay for UX feel
	task.delay(0.8, function()
		isSubmitting = false
		submitBtn.Text = "Submit"
		tween(submitBtn, {BackgroundColor3 = Theme.Primary}, 0.2)

		textBox.Text = ""
		showStatus("✅ Suggestion sent successfully! Thank you.", Theme.Success, 4)
		task.delay(2, togglePanel) -- Auto close after 2 seconds
	end)
end)

-- Hover Effects
submitBtn.MouseEnter:Connect(function()
	if not isSubmitting then tween(submitBtn, {BackgroundColor3 = Theme.PrimaryHover}, 0.15) end
end)
submitBtn.MouseLeave:Connect(function()
	if not isSubmitting then tween(submitBtn, {BackgroundColor3 = Theme.Primary}, 0.15) end
end)

closeBtn.MouseEnter:Connect(function() tween(closeBtn, {TextColor3 = Theme.Error}, 0.15) end)
closeBtn.MouseLeave:Connect(function() tween(closeBtn, {TextColor3 = Theme.SubText}, 0.15) end)

toggleBtn.MouseEnter:Connect(function() tween(toggleBtn, {BackgroundColor3 = Theme.PrimaryHover}, 0.15) end)
toggleBtn.MouseLeave:Connect(function() tween(toggleBtn, {BackgroundColor3 = Theme.Primary}, 0.15) end)