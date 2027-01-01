--[[
    Background Music Setup Script
    
    INSTRUCTIONS:
    1. In Roblox Studio, go to the Explorer window.
    2. Expand "StarterPlayer".
    3. Right-click on "StarterPlayerScripts", select "Insert Object", and choose "LocalScript".
    4. Paste this entire code into the new LocalScript.
]]

local SoundService = game:GetService("SoundService")

-- Configuration
-- Replace the number below with your actual Roblox audio asset ID
local MUSIC_ASSET_ID = "rbxassetid://90846038998520" 
local MUSIC_VOLUME = 0.5 -- Sets volume from 0 (muted) to 1 (max)
local FADE_IN_TIME = 2 -- Time in seconds for the music to fade in (set to 0 for instant start)

local function startBackgroundMusic()
	-- Create the Sound object
	local bgMusic = Instance.new("Sound")
	bgMusic.Name = "GameBackgroundMusic"
	bgMusic.SoundId = MUSIC_ASSET_ID
	bgMusic.Looped = true

	-- We start volume at 0 if fading in, otherwise set to target volume
	if FADE_IN_TIME > 0 then
		bgMusic.Volume = 0
	else
		bgMusic.Volume = MUSIC_VOLUME
	end

	-- SoundService is the best place to parent global, non-positional audio
	bgMusic.Parent = SoundService

	-- Wait for the sound to load before playing
	if not bgMusic.IsLoaded then
		bgMusic.Loaded:Wait()
	end

	bgMusic:Play()

	-- Handle the fade-in effect using TweenService
	if FADE_IN_TIME > 0 then
		local TweenService = game:GetService("TweenService")
		local tweenInfo = TweenInfo.new(FADE_IN_TIME, Enum.EasingStyle.Linear)
		local fadeTween = TweenService:Create(bgMusic, tweenInfo, {Volume = MUSIC_VOLUME})
		fadeTween:Play()
	end
end

-- Initialize the music
startBackgroundMusic()