-- DevSuggestionPanel.lua
-- Place in: StarterPlayerScripts
-- Opens a searchable developer inbox with filters and safe deletion.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local DEVELOPER_USER_IDS = {
	5766601544,
}

local isDev = false
for _, id in ipairs(DEVELOPER_USER_IDS) do
	if player.UserId == id then
		isDev = true
		break
	end
end

if not isDev then
	return
end

local fetchFunc = ReplicatedStorage:WaitForChild("FetchSuggestionsFunc", 15)
local deleteFunc = ReplicatedStorage:WaitForChild("DeleteSuggestionFunc", 15)
if not fetchFunc or not deleteFunc then
	warn("[DevViewer] Missing remotes in ReplicatedStorage.")
	return
end

local C = {
	panel = Color3.fromRGB(22, 18, 30),
	topBar = Color3.fromRGB(30, 24, 40),
	border = Color3.fromRGB(60, 50, 78),
	accent = Color3.fromRGB(100, 170, 255),
	accentSoft = Color3.fromRGB(76, 125, 190),
	cardBg = Color3.fromRGB(31, 25, 43),
	cardHover = Color3.fromRGB(40, 31, 55),
	text = Color3.fromRGB(245, 242, 255),
	subtext = Color3.fromRGB(172, 164, 194),
	input = Color3.fromRGB(27, 22, 38),
	success = Color3.fromRGB(85, 200, 150),
	danger = Color3.fromRGB(235, 90, 110),
	tag = {
		Idea = Color3.fromRGB(255, 196, 76),
		Bug = Color3.fromRGB(255, 92, 120),
		Question = Color3.fromRGB(90, 210, 255),
		Design = Color3.fromRGB(216, 118, 255),
		Other = Color3.fromRGB(160, 165, 180),
	},
}

local FILTER_CATS = { "All", "Idea", "Bug", "Question", "Design", "Other" }

local isPanelOpen = false
local isLoading = false
local activeFilter = "All"
local searchQuery = ""
local suggestions = {}
local summary = {
	Total = 0,
	ByCategory = {},
}
local cardFrames = {}
local refreshConn
local renderCards

local function tw(instance, props, duration, style, direction)
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(duration or 0.2, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	tween:Play()
	return tween
end

local function corner(radius, parent)
	local uiCorner = Instance.new("UICorner")
	uiCorner.CornerRadius = UDim.new(0, radius)
	uiCorner.Parent = parent
	return uiCorner
end

local function stroke(color, thickness, parent)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = color
	uiStroke.Thickness = thickness
	uiStroke.Parent = parent
	return uiStroke
end

local function padding(top, bottom, left, right, parent)
	local uiPadding = Instance.new("UIPadding")
	uiPadding.PaddingTop = UDim.new(0, top)
	uiPadding.PaddingBottom = UDim.new(0, bottom)
	uiPadding.PaddingLeft = UDim.new(0, left)
	uiPadding.PaddingRight = UDim.new(0, right)
	uiPadding.Parent = parent
	return uiPadding
end

local function label(text, size, color, font, parent, alignment)
	local textLabel = Instance.new("TextLabel")
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextSize = size
	textLabel.TextColor3 = color
	textLabel.Font = font or Enum.Font.GothamMedium
	textLabel.TextXAlignment = alignment or Enum.TextXAlignment.Left
	textLabel.TextWrapped = true
	textLabel.Parent = parent
	return textLabel
end

local function button(text, size, parent)
	local btn = Instance.new("TextButton")
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = C.cardBg
	btn.Text = text
	btn.TextSize = size or 14
	btn.TextColor3 = C.subtext
	btn.Font = Enum.Font.GothamMedium
	btn.Parent = parent
	return btn
end

local function formatTime(timestamp)
	if timestamp <= 0 then
		return "Unknown time"
	end
	return os.date("%b %d, %Y  %I:%M %p", timestamp)
end

local function matchesSearch(entry)
	if searchQuery == "" then
		return true
	end
	local haystack = string.lower(string.format("%s %s %s", entry.Username, entry.Category, entry.Message))
	return string.find(haystack, string.lower(searchQuery), 1, true) ~= nil
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DevSuggestionGui"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 100
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local backdrop = Instance.new("TextButton")
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(4, 3, 10)
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.Text = ""
backdrop.AutoButtonColor = false
backdrop.Visible = false
backdrop.ZIndex = 1
backdrop.Parent = screenGui

local panel = Instance.new("CanvasGroup")
panel.Name = "DevPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.52)
panel.Size = UDim2.new(0, 860, 0, 640)
panel.BackgroundColor3 = C.panel
panel.BorderSizePixel = 0
panel.GroupTransparency = 1
panel.Visible = false
panel.ZIndex = 2
panel.Parent = screenGui
corner(18, panel)
stroke(Color3.fromRGB(10, 10, 14), 2, panel)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(680, 520)
sizeConstraint.MaxSize = Vector2.new(960, 720)
sizeConstraint.Parent = panel

local accentBar = Instance.new("Frame")
accentBar.Size = UDim2.new(1, 0, 0, 4)
accentBar.BorderSizePixel = 0
accentBar.BackgroundColor3 = C.accent
accentBar.Parent = panel

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 78)
topBar.Position = UDim2.new(0, 0, 0, 4)
topBar.BackgroundColor3 = C.topBar
topBar.BorderSizePixel = 0
topBar.ZIndex = 3
topBar.Parent = panel
stroke(C.border, 1, topBar)

local titleLbl = label("Developer Inbox", 24, C.text, Enum.Font.GothamBlack, topBar)
titleLbl.Size = UDim2.new(0, 240, 0, 28)
titleLbl.Position = UDim2.new(0, 24, 0, 14)
titleLbl.ZIndex = 4

local subLbl = label("Search, filter, and clear submitted feedback", 13, C.subtext, Enum.Font.Gotham, topBar)
subLbl.Size = UDim2.new(0, 340, 0, 18)
subLbl.Position = UDim2.new(0, 24, 0, 42)
subLbl.ZIndex = 4

local countBadge = Instance.new("Frame")
countBadge.AutomaticSize = Enum.AutomaticSize.X
countBadge.Size = UDim2.new(0, 0, 0, 28)
countBadge.Position = UDim2.new(0, 280, 0, 14)
countBadge.BackgroundColor3 = C.cardBg
countBadge.BorderSizePixel = 0
countBadge.ZIndex = 4
countBadge.Parent = topBar
corner(14, countBadge)
stroke(C.accent, 1, countBadge)
padding(0, 0, 12, 12, countBadge)

local countLbl = label("0 items", 14, C.accent, Enum.Font.GothamBold, countBadge, Enum.TextXAlignment.Center)
countLbl.Size = UDim2.new(0, 0, 1, 0)
countLbl.AutomaticSize = Enum.AutomaticSize.X
countLbl.ZIndex = 5

local infoLbl = label("", 12, C.subtext, Enum.Font.Gotham, topBar, Enum.TextXAlignment.Right)
infoLbl.Size = UDim2.new(0, 220, 0, 18)
infoLbl.Position = UDim2.new(1, -320, 0, 44)
infoLbl.ZIndex = 4

local refreshBtn = button("Refresh", 13, topBar)
refreshBtn.Size = UDim2.new(0, 90, 0, 34)
refreshBtn.Position = UDim2.new(1, -154, 0, 20)
refreshBtn.TextColor3 = C.text
refreshBtn.ZIndex = 4
corner(17, refreshBtn)
stroke(C.border, 1, refreshBtn)

local closeBtn = button("Close", 13, topBar)
closeBtn.Size = UDim2.new(0, 90, 0, 34)
closeBtn.Position = UDim2.new(1, -52, 0, 20)
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.TextColor3 = C.text
closeBtn.ZIndex = 4
corner(17, closeBtn)
stroke(C.border, 1, closeBtn)

local controls = Instance.new("Frame")
controls.Size = UDim2.new(1, -48, 0, 94)
controls.Position = UDim2.new(0, 24, 0, 100)
controls.BackgroundTransparency = 1
controls.ZIndex = 3
controls.Parent = panel

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, 0, 0, 40)
searchBox.BackgroundColor3 = C.input
searchBox.BorderSizePixel = 0
searchBox.ClearTextOnFocus = false
searchBox.PlaceholderText = "Search by username, category, or message"
searchBox.PlaceholderColor3 = C.subtext
searchBox.Text = ""
searchBox.TextColor3 = C.text
searchBox.TextSize = 15
searchBox.Font = Enum.Font.Gotham
searchBox.ZIndex = 4
searchBox.Parent = controls
corner(12, searchBox)
stroke(C.border, 1, searchBox)
padding(0, 0, 14, 14, searchBox)

local filterBar = Instance.new("Frame")
filterBar.Size = UDim2.new(1, 0, 0, 40)
filterBar.Position = UDim2.new(0, 0, 0, 52)
filterBar.BackgroundTransparency = 1
filterBar.ZIndex = 3
filterBar.Parent = controls

local filterLayout = Instance.new("UIListLayout")
filterLayout.FillDirection = Enum.FillDirection.Horizontal
filterLayout.VerticalAlignment = Enum.VerticalAlignment.Center
filterLayout.Padding = UDim.new(0, 8)
filterLayout.Parent = filterBar

local filterBtns = {}

local summaryStrip = Instance.new("Frame")
summaryStrip.Size = UDim2.new(1, -48, 0, 36)
summaryStrip.Position = UDim2.new(0, 24, 0, 198)
summaryStrip.BackgroundTransparency = 1
summaryStrip.ZIndex = 3
summaryStrip.Parent = panel

local summaryLayout = Instance.new("UIListLayout")
summaryLayout.FillDirection = Enum.FillDirection.Horizontal
summaryLayout.Padding = UDim.new(0, 10)
summaryLayout.Parent = summaryStrip

local summaryChips = {}
for _, cat in ipairs({ "Idea", "Bug", "Question", "Design", "Other" }) do
	local chip = Instance.new("Frame")
	chip.Size = UDim2.new(0, 110, 1, 0)
	chip.BackgroundColor3 = C.cardBg
	chip.BorderSizePixel = 0
	chip.Parent = summaryStrip
	corner(10, chip)
	stroke(C.border, 1, chip)

	local chipTitle = label(cat, 12, C.subtext, Enum.Font.GothamMedium, chip)
	chipTitle.Position = UDim2.new(0, 12, 0, 6)
	chipTitle.Size = UDim2.new(1, -24, 0, 12)

	local chipCount = label("0", 16, C.tag[cat], Enum.Font.GothamBold, chip)
	chipCount.Position = UDim2.new(0, 12, 0, 18)
	chipCount.Size = UDim2.new(1, -24, 0, 14)

	summaryChips[cat] = chipCount
end

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -48, 1, -258)
scrollFrame.Position = UDim2.new(0, 24, 0, 246)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 5
scrollFrame.ScrollBarImageColor3 = C.accent
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new()
scrollFrame.ZIndex = 3
scrollFrame.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 12)
listLayout.Parent = scrollFrame

padding(0, 24, 0, 8, scrollFrame)

local statusLbl = label("", 16, C.subtext, Enum.Font.Gotham, scrollFrame, Enum.TextXAlignment.Center)
statusLbl.Size = UDim2.new(1, -8, 0, 80)
statusLbl.LayoutOrder = 999
statusLbl.ZIndex = 4

local function clearCards()
	for _, frame in ipairs(cardFrames) do
		frame:Destroy()
	end
	cardFrames = {}
end

local function updateSummaryUi()
	local total = summary.Total or #suggestions
	countLbl.Text = string.format("%d item%s", total, total == 1 and "" or "s")

	for cat, chipCount in pairs(summaryChips) do
		chipCount.Text = tostring((summary.ByCategory and summary.ByCategory[cat]) or 0)
	end

	if summary.LastUpdated and summary.LastUpdated > 0 then
		infoLbl.Text = "Last sync: " .. formatTime(summary.LastUpdated)
	else
		infoLbl.Text = ""
	end
end

local function setFilter(cat)
	activeFilter = cat

	for _, entry in ipairs(filterBtns) do
		local selected = entry.Category == cat
		tw(entry.Button, {
			BackgroundColor3 = selected and C.accentSoft or C.cardBg,
		}, 0.15)
		entry.Button.TextColor3 = selected and C.text or C.subtext
		tw(entry.Stroke, { Transparency = selected and 0 or 1 }, 0.15)
	end

	renderCards()
end

for _, cat in ipairs(FILTER_CATS) do
	local btn = button(cat, 14, filterBar)
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.Size = UDim2.new(0, 0, 0, 34)
	btn.BackgroundColor3 = cat == "All" and C.accentSoft or C.cardBg
	btn.TextColor3 = cat == "All" and C.text or C.subtext
	btn.ZIndex = 4
	corner(17, btn)
	padding(0, 0, 14, 14, btn)

	local btnStroke = stroke(C.accent, 1, btn)
	btnStroke.Transparency = cat == "All" and 0 or 1

	btn.MouseButton1Click:Connect(function()
		setFilter(cat)
	end)

	btn.MouseEnter:Connect(function()
		if activeFilter ~= cat then
			tw(btn, { BackgroundColor3 = C.input }, 0.12)
		end
	end)

	btn.MouseLeave:Connect(function()
		if activeFilter ~= cat then
			tw(btn, { BackgroundColor3 = C.cardBg }, 0.12)
		end
	end)

	table.insert(filterBtns, {
		Button = btn,
		Category = cat,
		Stroke = btnStroke,
	})
end

local function removeSuggestionByKey(key)
	for index = #suggestions, 1, -1 do
		if suggestions[index].Key == key then
			table.remove(suggestions, index)
			break
		end
	end

	summary.Total = #suggestions
	summary.ByCategory = { Idea = 0, Bug = 0, Question = 0, Design = 0, Other = 0 }

	for _, entry in ipairs(suggestions) do
		summary.ByCategory[entry.Category] = (summary.ByCategory[entry.Category] or 0) + 1
	end
end

renderCards = function()
	clearCards()
	statusLbl.Text = ""

	local filtered = {}
	for _, entry in ipairs(suggestions) do
		local categoryMatches = activeFilter == "All" or entry.Category == activeFilter
		if categoryMatches and matchesSearch(entry) then
			table.insert(filtered, entry)
		end
	end

	updateSummaryUi()

	if #filtered == 0 then
		if #suggestions == 0 then
			statusLbl.Text = "Inbox is empty."
		elseif searchQuery ~= "" then
			statusLbl.Text = "No results matched the current search."
		else
			statusLbl.Text = "No suggestions in this category."
		end
		return
	end

	for i, entry in ipairs(filtered) do
		local card = Instance.new("CanvasGroup")
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.Size = UDim2.new(1, -8, 0, 0)
		card.BackgroundColor3 = C.cardBg
		card.BorderSizePixel = 0
		card.LayoutOrder = i
		card.GroupTransparency = 1
		card.ZIndex = 4
		card.Parent = scrollFrame
		corner(14, card)
		stroke(C.border, 1, card)
		padding(18, 18, 18, 18, card)

		local cardLayout = Instance.new("UIListLayout")
		cardLayout.FillDirection = Enum.FillDirection.Vertical
		cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
		cardLayout.Padding = UDim.new(0, 10)
		cardLayout.Parent = card

		local header = Instance.new("Frame")
		header.Size = UDim2.new(1, 0, 0, 24)
		header.BackgroundTransparency = 1
		header.LayoutOrder = 1
		header.Parent = card

		local userLbl = label("@" .. entry.Username, 15, C.text, Enum.Font.GothamBold, header)
		userLbl.Size = UDim2.new(0.5, 0, 1, 0)
		userLbl.ZIndex = 5

		local timeLbl = label(formatTime(entry.Timestamp), 13, C.subtext, Enum.Font.Gotham, header, Enum.TextXAlignment.Right)
		timeLbl.Size = UDim2.new(0.5, 0, 1, 0)
		timeLbl.Position = UDim2.new(0.5, 0, 0, 0)
		timeLbl.ZIndex = 5

		local tagFrame = Instance.new("Frame")
		tagFrame.Size = UDim2.new(0, 96, 0, 24)
		tagFrame.BackgroundColor3 = C.tag[entry.Category] or C.subtext
		tagFrame.BackgroundTransparency = 0.82
		tagFrame.BorderSizePixel = 0
		tagFrame.LayoutOrder = 2
		tagFrame.Parent = card
		corner(8, tagFrame)
		stroke(C.tag[entry.Category] or C.subtext, 1, tagFrame)

		local tagLbl = label(entry.Category, 12, C.tag[entry.Category] or C.subtext, Enum.Font.GothamBold, tagFrame, Enum.TextXAlignment.Center)
		tagLbl.Size = UDim2.fromScale(1, 1)
		tagLbl.ZIndex = 5

		local msgLbl = label(entry.Message, 15, C.subtext, Enum.Font.Gotham, card)
		msgLbl.Size = UDim2.new(1, 0, 0, 0)
		msgLbl.AutomaticSize = Enum.AutomaticSize.Y
		msgLbl.LayoutOrder = 3
		msgLbl.ZIndex = 5
		msgLbl.LineHeight = 1.35

		local footer = Instance.new("Frame")
		footer.Size = UDim2.new(1, 0, 0, 34)
		footer.BackgroundTransparency = 1
		footer.LayoutOrder = 4
		footer.Parent = card

		local idLbl = label(entry.Key, 12, C.subtext, Enum.Font.Code, footer)
		idLbl.Size = UDim2.new(1, -120, 1, 0)
		idLbl.ZIndex = 5

		local deleteBtn = button("Delete", 13, footer)
		deleteBtn.Size = UDim2.new(0, 100, 0, 34)
		deleteBtn.Position = UDim2.new(1, -100, 0, 0)
		deleteBtn.TextColor3 = C.danger
		deleteBtn.ZIndex = 5
		corner(10, deleteBtn)
		stroke(C.danger, 1, deleteBtn)

		local confirmArmed = false
		local confirmToken = 0

		deleteBtn.MouseEnter:Connect(function()
			tw(deleteBtn, { BackgroundColor3 = Color3.fromRGB(58, 26, 38) }, 0.12)
		end)

		deleteBtn.MouseLeave:Connect(function()
			tw(deleteBtn, { BackgroundColor3 = C.cardBg }, 0.12)
		end)

		deleteBtn.MouseButton1Click:Connect(function()
			if isLoading then return end

			if not confirmArmed then
				confirmArmed = true
				confirmToken += 1
				local currentToken = confirmToken
				deleteBtn.Text = "Confirm"
				deleteBtn.TextColor3 = C.text
				deleteBtn.BackgroundColor3 = C.danger

				task.delay(2.5, function()
					if currentToken == confirmToken and deleteBtn.Parent then
						confirmArmed = false
						deleteBtn.Text = "Delete"
						deleteBtn.TextColor3 = C.danger
						deleteBtn.BackgroundColor3 = C.cardBg
					end
				end)
				return
			end

			deleteBtn.Text = "Deleting..."
			deleteBtn.Active = false

			local ok, success, message = pcall(function()
				local deleted, response = deleteFunc:InvokeServer(entry.Key)
				return deleted, response
			end)

			if ok and success then
				tw(card, { GroupTransparency = 1 }, 0.18)
				task.delay(0.18, function()
					removeSuggestionByKey(entry.Key)
					renderCards()
				end)
			else
				deleteBtn.Text = "Delete"
				deleteBtn.TextColor3 = C.danger
				deleteBtn.BackgroundColor3 = C.cardBg
				deleteBtn.Active = true
				statusLbl.Text = "Delete failed: " .. tostring(message or success or "Unknown error")
			end
		end)

		card.MouseEnter:Connect(function()
			tw(card, { BackgroundColor3 = C.cardHover }, 0.12)
		end)

		card.MouseLeave:Connect(function()
			tw(card, { BackgroundColor3 = C.cardBg }, 0.12)
		end)

		table.insert(cardFrames, card)

		task.delay(i * 0.03, function()
			if card.Parent then
				tw(card, { GroupTransparency = 0 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			end
		end)
	end
end

local function stopRefreshAnimation()
	if refreshConn then
		refreshConn:Disconnect()
		refreshConn = nil
	end
	tw(refreshBtn, { Rotation = 0 }, 0.15)
end

local function fetchSuggestions()
	if isLoading then return end

	isLoading = true
	statusLbl.Text = "Syncing inbox..."
	clearCards()

	local rotation = 0
	refreshConn = RunService.RenderStepped:Connect(function(dt)
		rotation = (rotation + dt * 320) % 360
		refreshBtn.Rotation = rotation
	end)

	task.spawn(function()
		local ok, result = pcall(function()
			return fetchFunc:InvokeServer()
		end)

		stopRefreshAnimation()

		if ok and type(result) == "table" then
			suggestions = result.Items or result
			summary = result.Summary or {
				Total = #suggestions,
				ByCategory = {},
				LastUpdated = os.time(),
			}
			renderCards()
		else
			statusLbl.Text = "Failed to sync inbox. Throttled?"
			warn("[DevViewer] Fetch error: " .. tostring(result))
		end

		isLoading = false
	end)
end

local function openPanel()
	isPanelOpen = true
	panel.Visible = true
	backdrop.Visible = true
	panel.Position = UDim2.fromScale(0.5, 0.54)
	panel.Size = UDim2.new(0, 820, 0, 600)
	panel.GroupTransparency = 1

	tw(panel, {
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 860, 0, 640),
		GroupTransparency = 0,
	}, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tw(backdrop, { BackgroundTransparency = 0.28 }, 0.2)

	fetchSuggestions()
end

local function closePanel()
	isPanelOpen = false
	stopRefreshAnimation()

	tw(panel, {
		Position = UDim2.fromScale(0.5, 0.53),
		GroupTransparency = 1,
	}, 0.2)
	tw(backdrop, { BackgroundTransparency = 1 }, 0.2)

	task.delay(0.2, function()
		panel.Visible = false
		backdrop.Visible = false
	end)
end

closeBtn.MouseButton1Click:Connect(closePanel)
refreshBtn.MouseButton1Click:Connect(fetchSuggestions)
backdrop.MouseButton1Click:Connect(closePanel)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	searchQuery = searchBox.Text
	renderCards()
end)

player.Chatted:Connect(function(message)
	local lowered = string.lower(message)
	if lowered == "/inbox" or lowered == "!inbox" then
		if isPanelOpen then closePanel() else openPanel() end
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end

	if input.KeyCode == Enum.KeyCode.F4 then
		if isPanelOpen then closePanel() else openPanel() end
	end
end)

print("[DevViewer] Inbox UI ready. Use /inbox, !inbox, or F4.")