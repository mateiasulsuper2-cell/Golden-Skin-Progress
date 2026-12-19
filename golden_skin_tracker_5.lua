-- Golden Skin Quest Live Progress Tracker (Dandy's World - Christmas Holiday Quests)
-- Purely read-only UI tracker modeled after the in-game Holiday Quests UI.
-- Works in both Lobby and In-Run places. Press RightShift or F8 (or click the floating pill) to toggle.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer

-- Clean up any previous standalone run
local GEN_ENV = (type(getgenv) == "function" and getgenv()) or _G
if type(GEN_ENV.__GoldenSkinTrackerCleanup) == "function" then
	pcall(GEN_ENV.__GoldenSkinTrackerCleanup)
end

local alive = true
local connections = {}
local activeTweens = {}
local activeSounds = {}
local screenGui = nil

local function trackConn(conn)
	if conn then
		table.insert(connections, conn)
	end
	return conn
end

local function cleanup()
	if not alive then
		return
	end
	alive = false
	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(connections)
	for _, tw in ipairs(activeTweens) do
		pcall(function()
			tw:Cancel()
		end)
	end
	table.clear(activeTweens)
	for _, snd in ipairs(activeSounds) do
		pcall(function()
			snd:Stop()
			snd:Destroy()
		end)
	end
	table.clear(activeSounds)
	if screenGui then
		pcall(function()
			screenGui:Destroy()
		end)
		screenGui = nil
	end
end

GEN_ENV.__GoldenSkinTrackerCleanup = cleanup
if type(STATE) == "table" and type(STATE.onCleanup) == "function" then
	STATE.onCleanup(cleanup)
end

-- Exact game assets & typography
local ASSETS = {
	-- Backgrounds & paper
	GREEN_TL = "rbxassetid://119368990679485",
	GREEN_TR = "rbxassetid://101907817466996",
	GREEN_BL = "rbxassetid://126578103282248",
	GREEN_BR = "rbxassetid://102997015323235",

	FOLDER_TL = "rbxassetid://130770513759822",
	FOLDER_TR = "rbxassetid://132012599672113",
	FOLDER_BL = "rbxassetid://109834476686844",
	FOLDER_BR = "rbxassetid://126671854145655",

	PAPER_FRAME = "rbxassetid://126699731597718",

	-- Header & navigation
	TAPE_HEADER = "rbxassetid://127677919410010",
	QUEST_TAB_ICON = "rbxassetid://71440014738827",
	EXIT_PIN = "rbxassetid://91201472243551",
	BACK_PIN = "rbxassetid://112820137280688",

	-- Cards, polaroids, buttons, stamps
	CARD_FRAME = "rbxassetid://138472209116935",
	POLAROID_FRAME = "rbxassetid://82031571931612",
	POLAROID_WATERMARK = "rbxassetid://73510695482067",
	CLIP_BACK = "rbxassetid://77919030251863",
	CLIP_FRONT = "rbxassetid://105382997806397",
	CLAIMED_STAMP = "rbxassetid://132101784934017",

	PILL_BUTTON = "rbxassetid://81389468978105",
	PILL_GLOW = "rbxassetid://123756306570922",
	QUEST_BAR = "rbxassetid://122013012723366",

	-- Vertical capsule
	VERT_EMPTY = "rbxassetid://99578607298503",
	VERT_FILL = "rbxassetid://108282981175183",
	VERT_HIGHLIGHT = "rbxassetid://78740928106643",
	VERT_SHINE = "rbxassetid://90678102860173",

	-- Horizontal capsule
	HORIZ_EMPTY = "rbxassetid://104187261921115",
	HORIZ_FILL = "rbxassetid://74206504712640",

	-- Intro reveal sound
	INTRO_SOUND = "rbxassetid://17208361335",

	-- Plays whenever any quest counter goes up
	PROGRESS_SOUND = "rbxassetid://12221831",

	-- Plays with the load notifications
	NOTIFY_SOUND = "rbxassetid://12221990",
}

local COLORS = {
	GREEN_BOARD = Color3.fromRGB(31, 181, 86),
	BUTTON_CREAM = Color3.fromRGB(252, 255, 202),
	QUEST_INCOMPLETE = Color3.fromRGB(184, 172, 135),
	QUEST_COMPLETE = Color3.fromRGB(145, 184, 95),
	INK_BROWN = Color3.fromRGB(61, 43, 15),
	GOLD_GLOW = Color3.fromRGB(255, 200, 0),
	WHITE = Color3.fromRGB(255, 255, 255),
	BLACK = Color3.fromRGB(0, 0, 0),
}

local function makeFont(family, weight)
	local ok, f = pcall(function()
		return Font.new(family, weight or Enum.FontWeight.Regular, Enum.FontStyle.Normal)
	end)
	if ok and f then
		return f
	end
	return Font.fromEnum(Enum.Font.GothamBold)
end

local FONTS = {
	SPECIAL_ELITE = makeFont("rbxasset://fonts/families/SpecialElite.json", Enum.FontWeight.Regular),
	SPECIAL_ELITE_BOLD = makeFont("rbxasset://fonts/families/SpecialElite.json", Enum.FontWeight.Bold),
	FREDOKA = makeFont("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular),
	TITILLIUM_HEAVY = makeFont("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Heavy),
	BUTTON_BOLD = makeFont("rbxassetid://16658246179", Enum.FontWeight.Bold),
	NOTE_BOLD = makeFont("rbxassetid://11322590111", Enum.FontWeight.Bold),
}

local GOLDEN_STICKER_SHEET = {
	frameSize = 256,
	columns = 2,
	frameRate = 5,
	sequence = { 1, 2, 3, 4, 3, 2 },
}

-- Golden Skin quest definitions (synced with Christmas26.Missions)
local MISSION_ORDER = { "Rudie", "Ginger", "Coal", "Bobette" }

local MISSIONS = {
	Rudie = {
		Order = 1,
		RewardSkin = "GoldenAntlers",
		Thumb = "rbxassetid://91885693403881",
		Glow = "rbxassetid://104511664862009",
		StickerArt = "rbxassetid://90297978382048",
		StickerSheet = GOLDEN_STICKER_SHEET,
		TitleArt = "rbxassetid://115285218375152",
		Quests = {
			{
				Key = "Encounter",
				Order = 1,
				Required = 10,
				Description = "Encounter Twisted Rudie <font color='#83ff00'>10</font> times as Rudie.",
			},
			{
				Key = "Floor",
				Order = 2,
				Required = 15,
				Description = "Complete <font color='#83ff00'>15</font> Floors as Rudie.",
			},
			{
				Key = "Ability",
				Order = 3,
				Required = 30,
				Description = "Use this Toon's Ability <font color='#83ff00'>30</font> times while being chased (by a Twisted).",
			},
		},
	},
	Ginger = {
		Order = 2,
		RewardSkin = "GoldenCookie",
		Thumb = "rbxassetid://124778399952648",
		Glow = "rbxassetid://88889448003584",
		StickerArt = "rbxassetid://131438647528646",
		StickerSheet = GOLDEN_STICKER_SHEET,
		TitleArt = "rbxassetid://136403562750744",
		Quests = {
			{
				Key = "Encounter",
				Order = 1,
				Required = 10,
				Description = "Encounter Twisted Ginger <font color='#83ff00'>10</font> times as Ginger.",
			},
			{
				Key = "Floor",
				Order = 2,
				Required = 15,
				Description = "Complete <font color='#83ff00'>15</font> Floors as Ginger.",
			},
			{
				Key = "Ability",
				Order = 3,
				Required = 20,
				Description = "Heal any non-Main Toon on 1 Heart <font color='#83ff00'>20</font> times as Ginger.",
			},
		},
	},
	Coal = {
		Order = 3,
		RewardSkin = "GoldenDust",
		Thumb = "rbxassetid://73773748665942",
		Glow = "rbxassetid://120709767971119",
		StickerArt = "rbxassetid://99549359246591",
		StickerSheet = GOLDEN_STICKER_SHEET,
		TitleArt = "rbxassetid://117585919151937",
		Quests = {
			{
				Key = "Encounter",
				Order = 1,
				Required = 10,
				Description = "Encounter Twisted Coal <font color='#83ff00'>10</font> times as Coal.",
			},
			{
				Key = "Floor",
				Order = 2,
				Required = 15,
				Description = "Complete <font color='#83ff00'>15</font> Floors as Coal.",
			},
			{
				Key = "Pickup",
				Order = 3,
				Required = 200,
				Description = "Pick up <font color='#83ff00'>200 items</font> as Coal.",
			},
		},
	},
	Bobette = {
		Order = 4,
		RewardSkin = "GoldenBauble",
		Thumb = "rbxassetid://132797563012180",
		Glow = "rbxassetid://85986138335794",
		StickerArt = "rbxassetid://107653188015852",
		StickerSheet = GOLDEN_STICKER_SHEET,
		TitleArt = "rbxassetid://79648000541022",
		Quests = {
			{
				Key = "Encounter",
				Order = 1,
				Required = 10,
				Description = "Encounter Twisted Bobette <font color='#83ff00'>10</font> times as Bobette.",
			},
			{
				Key = "Floor",
				Order = 2,
				Required = 15,
				Description = "Complete <font color='#83ff00'>15</font> Floors as Bobette.",
			},
			{
				Key = "Iced",
				Order = 3,
				Required = 15,
				Description = "Experience the iced-over event <font color='#83ff00'>15</font> times as Bobette.",
			},
		},
	},
}

-- Merge live Christmas26.Missions definitions if present (keeps future updates automatic)
local function syncMissionDefinitions()
	local sharedData = ReplicatedStorage:FindFirstChild("SharedData")
	local c26Mod = sharedData and sharedData:FindFirstChild("Christmas26")
	if not c26Mod then
		return
	end
	local ok, c26 = pcall(require, c26Mod)
	if not ok or type(c26) ~= "table" or type(c26.Missions) ~= "table" then
		return
	end
	for toonName, mData in pairs(c26.Missions) do
		local entry = MISSIONS[toonName]
		if entry and type(mData) == "table" then
			entry.Order = mData.Order or entry.Order
			entry.RewardSkin = mData.RewardSkin or entry.RewardSkin
			if type(mData.Quests) == "table" then
				local newQuests = {}
				for qKey, qInfo in pairs(mData.Quests) do
					if type(qInfo) == "table" then
						table.insert(newQuests, {
							Key = qKey,
							Order = qInfo.Order or 99,
							Required = qInfo.Required or 1,
							Description = qInfo.Description or qKey,
						})
					end
				end
				table.sort(newQuests, function(a, b)
					if a.Order ~= b.Order then
						return a.Order < b.Order
					end
					return a.Key < b.Key
				end)
				if #newQuests > 0 then
					entry.Quests = newQuests
				end
			end
		end
	end
	table.sort(MISSION_ORDER, function(a, b)
		return (MISSIONS[a].Order or 99) < (MISSIONS[b].Order or 99)
	end)
end

pcall(syncMissionDefinitions)

-- Utility helpers
local function playTween(obj, info, props)
	local tw = TweenService:Create(obj, info, props)
	table.insert(activeTweens, tw)
	tw:Play()
	return tw
end

local function makeStroke(parent, thickness, transparency, color)
	local st = Instance.new("UIStroke")
	st.Color = color or COLORS.BLACK
	st.Thickness = thickness or 2
	st.Transparency = transparency or 0
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = parent
	return st
end

local function makeCorner(parent, scale, offset)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale or 0, offset or 0)
	c.Parent = parent
	return c
end

local function makeAspect(parent, ratio)
	local a = Instance.new("UIAspectRatioConstraint")
	a.AspectRatio = ratio
	a.Parent = parent
	return a
end

-- Exact vertical & horizontal capsule builder matching EventCalendar.progressFrame
local function createVerticalCapsule(parent, pos, size, zIndex)
	local root = Instance.new("Frame")
	root.Name = "ProgressFrame"
	root.BackgroundTransparency = 1
	root.Position = pos
	root.Size = size
	root.ZIndex = zIndex or 4
	root.Parent = parent

	local empty = Instance.new("ImageLabel")
	empty.Name = "empty"
	empty.BackgroundTransparency = 1
	empty.Size = UDim2.fromScale(1, 1)
	empty.Image = ASSETS.VERT_EMPTY
	empty.ScaleType = Enum.ScaleType.Fit
	empty.ZIndex = 1
	empty.Parent = root

	local emptyGrad = Instance.new("UIGradient")
	emptyGrad.Rotation = 90
	emptyGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.001, 0),
		NumberSequenceKeypoint.new(0.502, 0),
		NumberSequenceKeypoint.new(0.999, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emptyGrad.Offset = Vector2.new(0, 0.769)
	emptyGrad.Parent = empty

	local fill = Instance.new("ImageLabel")
	fill.Name = "fill"
	fill.BackgroundTransparency = 1
	fill.Size = UDim2.fromScale(1, 1)
	fill.Image = ASSETS.VERT_FILL
	fill.ScaleType = Enum.ScaleType.Fit
	fill.ZIndex = 2
	fill.Parent = root

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Rotation = 90
	fillGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.001, 0),
		NumberSequenceKeypoint.new(0.502, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	fillGrad.Offset = Vector2.new(0, 0.769)
	fillGrad.Parent = fill

	local shine = Instance.new("ImageLabel")
	shine.Name = "shine"
	shine.BackgroundTransparency = 1
	shine.Size = UDim2.fromScale(1, 1)
	shine.Image = ASSETS.VERT_SHINE
	shine.ScaleType = Enum.ScaleType.Fit
	shine.ZIndex = 3
	shine.Parent = root

	local highlight = Instance.new("ImageLabel")
	highlight.Name = "highlight"
	highlight.BackgroundTransparency = 1
	highlight.Size = UDim2.fromScale(1, 1)
	highlight.Image = ASSETS.VERT_HIGHLIGHT
	highlight.ImageTransparency = 0.21
	highlight.ScaleType = Enum.ScaleType.Fit
	highlight.ZIndex = 4
	highlight.Parent = root

	local label = Instance.new("TextLabel")
	label.Name = "PercentLabel"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, 0.425)
	label.Size = UDim2.fromScale(1, 0.215)
	label.FontFace = FONTS.TITILLIUM_HEAVY
	label.Text = "0%"
	label.TextColor3 = COLORS.WHITE
	label.TextScaled = true
	label.ZIndex = 5
	label.Parent = root
	makeStroke(label, 2.2, 0)

	local currentPct = -1
	local tweenInfo = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local function setProgress(pct, animate)
		pct = math.clamp(pct or 0, 0, 100)
		local displayPct = math.floor(pct + 0.0001)
		label.Text = tostring(displayPct) .. "%"
		if currentPct == pct then
			return
		end
		currentPct = pct
		local yOff = 0.769 + (0.330 - 0.769) * (pct / 100)
		local target = Vector2.new(0, yOff)
		if animate then
			playTween(fillGrad, tweenInfo, { Offset = target })
			playTween(emptyGrad, tweenInfo, { Offset = target })
		else
			fillGrad.Offset = target
			emptyGrad.Offset = target
		end
	end

	return root, setProgress
end

local function createHorizontalCapsule(parent, pos, size)
	local root = Instance.new("Frame")
	root.Name = "ProgressFrame"
	root.BackgroundTransparency = 1
	root.Position = pos
	root.Size = size
	root.ZIndex = 2
	root.Parent = parent

	local empty = Instance.new("ImageLabel")
	empty.Name = "empty"
	empty.BackgroundTransparency = 1
	empty.Size = UDim2.fromScale(1, 1)
	empty.Image = ASSETS.HORIZ_EMPTY
	empty.ScaleType = Enum.ScaleType.Fit
	empty.ZIndex = 1
	empty.Parent = root

	local emptyGrad = Instance.new("UIGradient")
	emptyGrad.Rotation = 0
	emptyGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.001, 0),
		NumberSequenceKeypoint.new(0.502, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	emptyGrad.Offset = Vector2.new(0.1143, 0)
	emptyGrad.Parent = empty

	local fill = Instance.new("ImageLabel")
	fill.Name = "fill"
	fill.BackgroundTransparency = 1
	fill.Size = UDim2.fromScale(1, 1)
	fill.Image = ASSETS.HORIZ_FILL
	fill.ScaleType = Enum.ScaleType.Fit
	fill.ZIndex = 2
	fill.Parent = root

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Rotation = 0
	fillGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.001, 0),
		NumberSequenceKeypoint.new(0.999, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fillGrad.Offset = Vector2.new(-0.885, 0)
	fillGrad.Parent = fill

	local label = Instance.new("TextLabel")
	label.Name = "CountLabel"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.15, 0.2)
	label.Size = UDim2.fromScale(0.68, 0.48)
	label.FontFace = FONTS.TITILLIUM_HEAVY
	label.Text = "0 / 10"
	label.TextColor3 = COLORS.WHITE
	label.TextScaled = true
	label.ZIndex = 4
	label.Parent = root
	makeStroke(label, 2, 0)

	local lastFrac = -1
	local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local function setProgress(cur, req, animate)
		local clamped = math.clamp(cur, 0, req)
		local frac = req > 0 and math.clamp(clamped / req, 0, 1) or 0
		label.Text = string.format("%d / %d", clamped, req)
		if lastFrac == frac then
			return
		end
		lastFrac = frac
		local fillX = -0.885 + (-0.135 - -0.885) * frac
		local emptyX = 0.1143 + (0.865 - 0.1143) * frac
		if animate then
			playTween(fillGrad, tweenInfo, { Offset = Vector2.new(fillX, 0) })
			playTween(emptyGrad, tweenInfo, { Offset = Vector2.new(emptyX, 0) })
		else
			fillGrad.Offset = Vector2.new(fillX, 0)
			emptyGrad.Offset = Vector2.new(emptyX, 0)
		end
	end

	return root, setProgress
end

local function attachSpriteSheet(imgLabels, sheet)
	if type(sheet) ~= "table" then
		return
	end
	local size = sheet.frameSize or 256
	local cols = sheet.columns or 2
	local seq = sheet.sequence or { 1, 2, 3, 4 }
	local delaySec = 1 / (sheet.frameRate or 5)

	local function applyFrame(frameIdx)
		local zero = frameIdx - 1
		local col = zero % cols
		local row = math.floor(zero / cols)
		local rectSize = Vector2.new(size, size)
		local rectOff = Vector2.new(col * size, row * size)
		for _, lbl in ipairs(imgLabels) do
			lbl.ImageRectSize = rectSize
			lbl.ImageRectOffset = rectOff
		end
	end

	applyFrame(seq[1] or 1)
	task.spawn(function()
		local step = 1
		while alive and imgLabels[1] and imgLabels[1].Parent do
			applyFrame(seq[step] or 1)
			step = (step % #seq) + 1
			task.wait(delaySec)
		end
	end)
end

local function createPolaroid(parent, pos, size, rot, thumbImg, glowImg, hasClip, clipOffset, spriteSheet)
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = pos
	frame.Size = size
	frame.Rotation = rot or 0
	frame.ZIndex = 2
	frame.Parent = parent

	local polScale = Instance.new("UIScale")
	polScale.Scale = 1
	polScale.Parent = frame

	local bg = Instance.new("ImageLabel")
	bg.BackgroundTransparency = 1
	bg.Position = UDim2.fromScale(-0.0435, -0.0995)
	bg.Size = UDim2.fromScale(1.0186, 1.0754)
	bg.Image = ASSETS.POLAROID_FRAME
	bg.ScaleType = Enum.ScaleType.Fit
	bg.ZIndex = 1
	bg.Parent = frame

	local watermark = Instance.new("ImageLabel")
	watermark.BackgroundTransparency = 1
	watermark.AnchorPoint = Vector2.new(0.5, 0.5)
	watermark.Position = UDim2.fromScale(0.479, 0.487)
	watermark.Size = UDim2.fromScale(0.681, 0.705)
	watermark.Image = ASSETS.POLAROID_WATERMARK
	watermark.ImageTransparency = 0.85
	watermark.ScaleType = Enum.ScaleType.Fit
	watermark.ZIndex = 2
	watermark.Parent = frame
	makeAspect(watermark, 1)

	local thumbWrap = Instance.new("Frame")
	thumbWrap.BackgroundTransparency = 1
	thumbWrap.AnchorPoint = Vector2.new(0.5, 0.5)
	thumbWrap.Position = UDim2.fromScale(0.474, 0.448)
	thumbWrap.Size = UDim2.fromScale(0.949, 0.831)
	thumbWrap.ZIndex = 3
	thumbWrap.Parent = frame

	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency = 1
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1, 1)
	glow.Image = glowImg or thumbImg
	glow.ImageColor3 = COLORS.GOLD_GLOW
	glow.ImageTransparency = 1
	glow.ScaleType = Enum.ScaleType.Fit
	glow.ZIndex = 4
	glow.Parent = thumbWrap

	local shadow = Instance.new("ImageLabel")
	shadow.BackgroundTransparency = 1
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.fromScale(0.475, 0.525)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Image = thumbImg
	shadow.ImageColor3 = COLORS.BLACK
	shadow.ImageTransparency = 0.5
	shadow.ScaleType = Enum.ScaleType.Fit
	shadow.ZIndex = 4
	shadow.Parent = thumbWrap

	local thumb = Instance.new("ImageLabel")
	thumb.BackgroundTransparency = 1
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.fromScale(0.5, 0.5)
	thumb.Size = UDim2.fromScale(1, 1)
	thumb.Image = thumbImg
	thumb.ScaleType = Enum.ScaleType.Fit
	thumb.ZIndex = 5
	thumb.Parent = thumbWrap

	if spriteSheet then
		attachSpriteSheet({ thumb, shadow, glow }, spriteSheet)
	end

	local claimed = Instance.new("ImageLabel")
	claimed.Name = "Claimed"
	claimed.BackgroundTransparency = 1
	claimed.AnchorPoint = Vector2.new(0.5, 0.5)
	claimed.Position = UDim2.fromScale(0.23, 0.14)
	claimed.Size = UDim2.fromScale(0.355, 0.435)
	claimed.Image = ASSETS.CLAIMED_STAMP
	claimed.ScaleType = Enum.ScaleType.Fit
	claimed.Visible = false
	claimed.ZIndex = 7
	claimed.Parent = frame

	if hasClip then
		local cx = (clipOffset and clipOffset.X) or -0.0435
		local cy = (clipOffset and clipOffset.Y) or -0.0995

		local clipBack = Instance.new("ImageLabel")
		clipBack.BackgroundTransparency = 1
		clipBack.Position = UDim2.fromScale(cx, cy)
		clipBack.Size = UDim2.fromScale(1.0186, 1.0754)
		clipBack.Image = ASSETS.CLIP_BACK
		clipBack.ScaleType = Enum.ScaleType.Fit
		clipBack.ZIndex = 0
		clipBack.Parent = frame

		local clipFront = Instance.new("ImageLabel")
		clipFront.BackgroundTransparency = 1
		clipFront.Position = UDim2.fromScale(cx, cy)
		clipFront.Size = UDim2.fromScale(1.0186, 1.0754)
		clipFront.Image = ASSETS.CLIP_FRONT
		clipFront.ScaleType = Enum.ScaleType.Fit
		clipFront.ZIndex = 8
		clipFront.Parent = frame
	end

	trackConn(frame.MouseEnter:Connect(function()
		playTween(glow, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
		playTween(polScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.05 })
	end))
	trackConn(frame.MouseLeave:Connect(function()
		playTween(glow, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
		playTween(polScale, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
	end))

	return frame, claimed
end

local function createPillButton(parent, pos, size, text)
	local btn = Instance.new("TextButton")
	btn.BackgroundTransparency = 1
	btn.AutoButtonColor = false
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Position = pos
	btn.Size = size
	btn.Text = ""
	btn.ZIndex = 5
	btn.Parent = parent

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = 1
	uiScale.Parent = btn

	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency = 1
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.05, 1.3)
	glow.Image = ASSETS.PILL_GLOW
	glow.ScaleType = Enum.ScaleType.Slice
	glow.Visible = false
	glow.ZIndex = 1
	glow.Parent = btn

	local bg = Instance.new("ImageLabel")
	bg.BackgroundTransparency = 1
	bg.AnchorPoint = Vector2.new(0.5, 0.5)
	bg.Position = UDim2.fromScale(0.5, 0.5)
	bg.Size = UDim2.fromScale(1, 1)
	bg.Image = ASSETS.PILL_BUTTON
	bg.ImageColor3 = COLORS.BUTTON_CREAM
	bg.ScaleType = Enum.ScaleType.Fit
	bg.ZIndex = 2
	bg.Parent = btn

	local inactive = Instance.new("ImageLabel")
	inactive.BackgroundTransparency = 1
	inactive.AnchorPoint = Vector2.new(0.5, 0.5)
	inactive.Position = UDim2.fromScale(0.5, 0.5)
	inactive.Size = UDim2.fromScale(1, 1)
	inactive.Image = ASSETS.PILL_BUTTON
	inactive.ImageColor3 = COLORS.BLACK
	inactive.ImageTransparency = 0.36
	inactive.ScaleType = Enum.ScaleType.Fit
	inactive.Visible = false
	inactive.ZIndex = 4
	inactive.Parent = btn

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.511)
	title.Size = UDim2.fromScale(0.9, 0.54)
	title.FontFace = FONTS.BUTTON_BOLD
	title.Text = text
	title.TextColor3 = COLORS.WHITE
	title.TextScaled = true
	title.ZIndex = 3
	title.Parent = btn
	makeStroke(title, 2, 0)

	local isActive = true
	trackConn(btn.MouseEnter:Connect(function()
		if isActive then
			playTween(uiScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 })
		end
	end))
	trackConn(btn.MouseLeave:Connect(function()
		playTween(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
	end))
	trackConn(btn.MouseButton1Down:Connect(function()
		if isActive then
			playTween(uiScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.96 })
		end
	end))
	trackConn(btn.MouseButton1Up:Connect(function()
		if isActive then
			playTween(uiScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 })
		end
	end))

	local function setState(active, shouldGlow, newText)
		isActive = active
		inactive.Visible = not active
		glow.Visible = shouldGlow == true
		if not active then
			uiScale.Scale = 1
		end
		if newText then
			title.Text = newText
		end
	end

	return btn, setState
end

local function createTiledBoard(parent, tl, tr, bl, br, tintColor, zIndex)
	local board = Instance.new("Frame")
	board.BackgroundTransparency = 1
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Position = UDim2.fromScale(0.5, 0.5)
	board.Size = UDim2.fromScale(1, 1)
	board.ZIndex = zIndex or 1
	board.Parent = parent

	local tiles = {
		{ Name = "TL", Pos = UDim2.fromScale(0, 0), Img = tl, Darken = false },
		{ Name = "TR", Pos = UDim2.fromScale(0.5, 0), Img = tr, Darken = false },
		{ Name = "BL", Pos = UDim2.fromScale(0, 0.5), Img = bl, Darken = true },
		{ Name = "BR", Pos = UDim2.fromScale(0.5, 0.5), Img = br, Darken = true },
	}
	for _, t in ipairs(tiles) do
		local img = Instance.new("ImageLabel")
		img.Name = t.Name
		img.BackgroundTransparency = 1
		img.Position = t.Pos
		img.Size = UDim2.fromScale(0.5, 0.5)
		img.Image = t.Img
		if tintColor then
			img.ImageColor3 = tintColor
		end
		img.ZIndex = zIndex or 1
		img.Parent = board
		if t.Darken then
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 145, 145)),
			})
			g.Parent = img
		end
	end

	return board
end

-- Build ScreenGui
local guiParent = nil
if type(gethui) == "function" then
	local ok, h = pcall(gethui)
	if ok and h then
		guiParent = h
	end
end
if not guiParent then
	local ok = pcall(function()
		return CoreGui.Name
	end)
	guiParent = ok and CoreGui or LocalPlayer:WaitForChild("PlayerGui")
end

screenGui = Instance.new("ScreenGui")
screenGui.Name = "GoldenSkinTrackerGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 50
screenGui.Parent = guiParent

-- Main draggable window container (starts hidden until intro completes)
local mainWindow = Instance.new("Frame")
mainWindow.Name = "MainWindow"
mainWindow.BackgroundTransparency = 1
mainWindow.AnchorPoint = Vector2.new(0.5, 0.5)
mainWindow.Position = UDim2.fromScale(0.5, 0.5)
mainWindow.Size = UDim2.fromScale(0.62, 0.62)
mainWindow.Visible = false
mainWindow.Parent = screenGui
makeAspect(mainWindow, 1.6676)

local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.86
mainScale.Parent = mainWindow

-- Red Pushpin X Close button (shared top-right)
local exitBtn = Instance.new("TextButton")
exitBtn.Name = "ExitButton"
exitBtn.BackgroundTransparency = 1
exitBtn.AutoButtonColor = false
exitBtn.AnchorPoint = Vector2.new(0.2, 0.8)
exitBtn.Position = UDim2.fromScale(0.955, 0.085)
exitBtn.Size = UDim2.fromScale(0.085, 0.145)
exitBtn.Text = ""
exitBtn.ZIndex = 20
exitBtn.Parent = mainWindow
makeAspect(exitBtn, 1)

local exitScale = Instance.new("UIScale")
exitScale.Scale = 1
exitScale.Parent = exitBtn

local exitImg = Instance.new("ImageLabel")
exitImg.BackgroundTransparency = 1
exitImg.Size = UDim2.fromScale(1, 1)
exitImg.Image = ASSETS.EXIT_PIN
exitImg.ScaleType = Enum.ScaleType.Fit
exitImg.ZIndex = 20
exitImg.Parent = exitBtn

trackConn(exitBtn.MouseEnter:Connect(function()
	playTween(exitScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.14 })
end))
trackConn(exitBtn.MouseLeave:Connect(function()
	playTween(exitScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
end))

-- Compact floating toggle pill (visible when window is minimized)
local togglePill = Instance.new("TextButton")
togglePill.Name = "TogglePill"
togglePill.AutoButtonColor = false
togglePill.AnchorPoint = Vector2.new(0.5, 0)
togglePill.Position = UDim2.fromScale(0.5, 0.015)
togglePill.Size = UDim2.fromOffset(210, 36)
togglePill.BackgroundColor3 = COLORS.GREEN_BOARD
togglePill.Text = ""
togglePill.Visible = false
togglePill.ZIndex = 30
togglePill.Parent = screenGui
makeCorner(togglePill, 0.45, 0)
makeStroke(togglePill, 2.5, 0)

local pillScale = Instance.new("UIScale")
pillScale.Scale = 1
pillScale.Parent = togglePill

local pillGrad = Instance.new("UIGradient")
pillGrad.Rotation = 90
pillGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(48, 205, 102)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(22, 128, 60)),
})
pillGrad.Parent = togglePill

local pillIcon = Instance.new("ImageLabel")
pillIcon.BackgroundTransparency = 1
pillIcon.Position = UDim2.fromOffset(8, 5)
pillIcon.Size = UDim2.fromOffset(26, 26)
pillIcon.Image = ASSETS.QUEST_TAB_ICON
pillIcon.ScaleType = Enum.ScaleType.Fit
pillIcon.ZIndex = 31
pillIcon.Parent = togglePill

local pillLabel = Instance.new("TextLabel")
pillLabel.BackgroundTransparency = 1
pillLabel.Position = UDim2.fromOffset(38, 0)
pillLabel.Size = UDim2.new(1, -46, 1, 0)
pillLabel.FontFace = FONTS.BUTTON_BOLD
pillLabel.Text = "GOLDEN SKIN PROGRESS"
pillLabel.TextColor3 = COLORS.WHITE
pillLabel.TextScaled = true
pillLabel.ZIndex = 31
pillLabel.Parent = togglePill
makeStroke(pillLabel, 1.8, 0)

trackConn(togglePill.MouseEnter:Connect(function()
	playTween(pillScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.07 })
end))
trackConn(togglePill.MouseLeave:Connect(function()
	playTween(pillScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
end))

-- Live toast notification container (bottom-center)
local toastHolder = Instance.new("Frame")
toastHolder.Name = "ToastHolder"
toastHolder.BackgroundTransparency = 1
toastHolder.AnchorPoint = Vector2.new(0.5, 1)
toastHolder.Position = UDim2.fromScale(0.5, 0.96)
toastHolder.Size = UDim2.fromOffset(360, 120)
toastHolder.ZIndex = 40
toastHolder.Parent = screenGui

local toastLayout = Instance.new("UIListLayout")
toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.Padding = UDim.new(0, 6)
toastLayout.Parent = toastHolder

local function showToast(msg)
	if not alive or not toastHolder then
		return
	end
	local card = Instance.new("Frame")
	card.BackgroundColor3 = COLORS.QUEST_COMPLETE
	card.BackgroundTransparency = 0.05
	card.Size = UDim2.fromOffset(340, 34)
	card.ZIndex = 41
	card.Parent = toastHolder
	makeCorner(card, 0.3, 0)
	makeStroke(card, 2, 0)

	local toastScale = Instance.new("UIScale")
	toastScale.Scale = 0.75
	toastScale.Parent = card
	playTween(toastScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.fromOffset(8, 0)
	lbl.FontFace = FONTS.FREDOKA
	lbl.RichText = true
	lbl.Text = msg
	lbl.TextColor3 = COLORS.WHITE
	lbl.TextScaled = true
	lbl.ZIndex = 42
	lbl.Parent = card
	makeStroke(lbl, 1.5, 0)

	task.delay(3.2, function()
		if not card.Parent then
			return
		end
		playTween(toastScale, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 })
		playTween(card, TweenInfo.new(0.32), { BackgroundTransparency = 1 })
		playTween(lbl, TweenInfo.new(0.32), { TextTransparency = 1 })
		task.delay(0.35, function()
			if card.Parent then
				card:Destroy()
			end
		end)
	end)
end

-- Buttery-smooth interpolated drag helper
local function makeSmoothDraggable(dragTarget, moveTarget)
	local dragging = false
	local dragStart = nil
	local startPos = nil
	local targetPos = moveTarget.Position

	trackConn(dragTarget.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetPos
		end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetPos = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	trackConn(RunService.RenderStepped:Connect(function(dt)
		if not alive or not moveTarget.Parent then
			return
		end
		local alpha = 1 - math.exp(-20 * math.min(dt, 0.05))
		local cur = moveTarget.Position
		local dx = targetPos.X.Offset - cur.X.Offset
		local dy = targetPos.Y.Offset - cur.Y.Offset
		local dsx = targetPos.X.Scale - cur.X.Scale
		local dsy = targetPos.Y.Scale - cur.Y.Scale
		if math.abs(dx) > 0.05 or math.abs(dy) > 0.05 or math.abs(dsx) > 0.0001 or math.abs(dsy) > 0.0001 then
			moveTarget.Position = cur:Lerp(targetPos, alpha)
		elseif cur ~= targetPos then
			moveTarget.Position = targetPos
		end
	end))
end

makeSmoothDraggable(mainWindow, mainWindow)
makeSmoothDraggable(togglePill, togglePill)

-- =====================================================================
-- HOME VIEW (Overview Grid - Screenshot 1)
-- =====================================================================
local homePage = Instance.new("Frame")
homePage.Name = "HomePage"
homePage.BackgroundTransparency = 1
homePage.AnchorPoint = Vector2.new(0.5, 0.5)
homePage.Position = UDim2.fromScale(0.5, 0.5)
homePage.Size = UDim2.fromScale(1, 1)
homePage.Visible = true
homePage.Parent = mainWindow

local homeScale = Instance.new("UIScale")
homeScale.Scale = 1
homeScale.Parent = homePage

createTiledBoard(homePage, ASSETS.GREEN_TL, ASSETS.GREEN_TR, ASSETS.GREEN_BL, ASSETS.GREEN_BR, COLORS.GREEN_BOARD, 1)

-- Top-left Tape + Icon header ("Quests")
local headerIcon = Instance.new("ImageLabel")
headerIcon.BackgroundTransparency = 1
headerIcon.AnchorPoint = Vector2.new(0.5, 0.5)
headerIcon.Position = UDim2.fromScale(0.065, 0.055)
headerIcon.Size = UDim2.fromScale(0.14, 0.16)
headerIcon.Image = ASSETS.QUEST_TAB_ICON
headerIcon.ScaleType = Enum.ScaleType.Fit
headerIcon.ZIndex = 12
headerIcon.Parent = homePage

local headerTape = Instance.new("ImageLabel")
headerTape.BackgroundTransparency = 1
headerTape.AnchorPoint = Vector2.new(0.5, 0.5)
headerTape.Position = UDim2.fromScale(0.175, 0.075)
headerTape.Size = UDim2.fromScale(0.24, 0.115)
headerTape.Image = ASSETS.TAPE_HEADER
headerTape.ScaleType = Enum.ScaleType.Fit
headerTape.ZIndex = 11
headerTape.Parent = homePage

local headerText = Instance.new("TextLabel")
headerText.BackgroundTransparency = 1
headerText.Position = UDim2.fromScale(0.08, 0.23)
headerText.Size = UDim2.fromScale(0.84, 0.54)
headerText.FontFace = FONTS.NOTE_BOLD
headerText.Text = "Quests"
headerText.TextColor3 = COLORS.WHITE
headerText.TextScaled = true
headerText.ZIndex = 12
headerText.Parent = headerTape
makeStroke(headerText, 2, 0)

-- Grid for the 4 Golden Skin Cards (fits all 4 cleanly without clipping Row 1)
local homeGridScroll = Instance.new("ScrollingFrame")
homeGridScroll.Name = "CardsScroll"
homeGridScroll.BackgroundTransparency = 1
homeGridScroll.BorderSizePixel = 0
homeGridScroll.AnchorPoint = Vector2.new(0.5, 0.5)
homeGridScroll.Position = UDim2.fromScale(0.5, 0.55)
homeGridScroll.Size = UDim2.fromScale(0.92, 0.80)
homeGridScroll.ScrollBarThickness = 4
homeGridScroll.ScrollBarImageColor3 = Color3.fromRGB(220, 255, 220)
homeGridScroll.CanvasSize = UDim2.fromScale(0, 0)
homeGridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
homeGridScroll.ZIndex = 3
homeGridScroll.Parent = homePage

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.fromScale(0.32, 0.475)
gridLayout.CellPadding = UDim2.fromScale(0.014, 0.03)
gridLayout.FillDirection = Enum.FillDirection.Horizontal
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = homeGridScroll

-- =====================================================================
-- DETAIL VIEW (Quest Page - Screenshots 2, 3, 4)
-- =====================================================================
local detailPage = Instance.new("Frame")
detailPage.Name = "DetailPage"
detailPage.BackgroundTransparency = 1
detailPage.AnchorPoint = Vector2.new(0.5, 0.5)
detailPage.Position = UDim2.fromScale(0.5, 0.5)
detailPage.Size = UDim2.fromScale(1, 1)
detailPage.Visible = false
detailPage.Parent = mainWindow

local detailScale = Instance.new("UIScale")
detailScale.Scale = 1
detailScale.Parent = detailPage

-- Outer green board peeking behind folder (like in Screenshot 3/4)
createTiledBoard(detailPage, ASSETS.GREEN_TL, ASSETS.GREEN_TR, ASSETS.GREEN_BL, ASSETS.GREEN_BR, COLORS.GREEN_BOARD, 0)
-- Manila Folder background
createTiledBoard(detailPage, ASSETS.FOLDER_TL, ASSETS.FOLDER_TR, ASSETS.FOLDER_BL, ASSETS.FOLDER_BR, nil, 1)

-- Lined Notebook Paper on the right
local paperFrame = Instance.new("ImageLabel")
paperFrame.Name = "PaperFrame"
paperFrame.BackgroundTransparency = 1
paperFrame.AnchorPoint = Vector2.new(0.5, 0.5)
paperFrame.Position = UDim2.fromScale(0.637, 0.581)
paperFrame.Size = UDim2.fromScale(0.728, 0.733)
paperFrame.Image = ASSETS.PAPER_FRAME
paperFrame.ScaleType = Enum.ScaleType.Fit
paperFrame.ZIndex = 2
paperFrame.Parent = detailPage

-- Folder Tab Labels ("NAME <Toon>" & "No <N>")
local folderToonName = Instance.new("TextLabel")
folderToonName.BackgroundTransparency = 1
folderToonName.Position = UDim2.fromScale(0.671, 0.09)
folderToonName.Size = UDim2.fromScale(0.161, 0.058)
folderToonName.FontFace = FONTS.SPECIAL_ELITE
folderToonName.Text = "Ginger"
folderToonName.TextColor3 = COLORS.INK_BROWN
folderToonName.TextXAlignment = Enum.TextXAlignment.Left
folderToonName.TextScaled = true
folderToonName.ZIndex = 5
folderToonName.Parent = detailPage

local folderMissionNum = Instance.new("TextLabel")
folderMissionNum.BackgroundTransparency = 1
folderMissionNum.Position = UDim2.fromScale(0.919, 0.09)
folderMissionNum.Size = UDim2.fromScale(0.035, 0.058)
folderMissionNum.FontFace = FONTS.SPECIAL_ELITE
folderMissionNum.Text = "2"
folderMissionNum.TextColor3 = COLORS.INK_BROWN
folderMissionNum.TextXAlignment = Enum.TextXAlignment.Left
folderMissionNum.TextScaled = true
folderMissionNum.ZIndex = 5
folderMissionNum.Parent = detailPage

-- Blue Pushpin Back Button
local backBtn = Instance.new("TextButton")
backBtn.Name = "BackButton"
backBtn.BackgroundTransparency = 1
backBtn.AutoButtonColor = false
backBtn.AnchorPoint = Vector2.new(0.2, 0.8)
backBtn.Position = UDim2.fromScale(0.293, 0.309)
backBtn.Size = UDim2.fromScale(0.11, 0.15)
backBtn.Text = ""
backBtn.ZIndex = 12
backBtn.Parent = detailPage
makeAspect(backBtn, 1)

local backScale = Instance.new("UIScale")
backScale.Scale = 1
backScale.Parent = backBtn

local backImg = Instance.new("ImageLabel")
backImg.BackgroundTransparency = 1
backImg.AnchorPoint = Vector2.new(0.5, 0.5)
backImg.Position = UDim2.fromScale(0.5, 0.5)
backImg.Size = UDim2.fromScale(1, 1)
backImg.Image = ASSETS.BACK_PIN
backImg.ScaleType = Enum.ScaleType.Fit
backImg.ZIndex = 12
backImg.Parent = backBtn

trackConn(backBtn.MouseEnter:Connect(function()
	playTween(backScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.14 })
end))
trackConn(backBtn.MouseLeave:Connect(function()
	playTween(backScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
end))

-- Container for each toon's detail page
local detailContainers = {}
local homeCardHandles = {}
local detailHandles = {}
local currentDetailToon = nil
local isTransitioning = false
local introFinished = false

local function showHome()
	if isTransitioning then
		return
	end
	currentDetailToon = nil
	detailPage.Visible = false
	homePage.Visible = true
	homeScale.Scale = 0.92
	homePage.Position = UDim2.fromScale(0.47, 0.5)
	playTween(homeScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	playTween(homePage, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) })
end

local function showToon(toonName)
	if isTransitioning then
		return
	end
	currentDetailToon = toonName
	homePage.Visible = false
	detailPage.Visible = true
	for name, container in pairs(detailContainers) do
		container.Visible = (name == toonName)
	end
	detailScale.Scale = 0.92
	detailPage.Position = UDim2.fromScale(0.53, 0.5)
	playTween(detailScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	playTween(detailPage, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) })
end

trackConn(backBtn.MouseButton1Click:Connect(showHome))

local function setWindowOpen(isOpen)
	if not introFinished then
		return
	end
	if isOpen then
		togglePill.Visible = false
		mainWindow.Visible = true
		mainScale.Scale = 0.84
		playTween(mainScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	else
		isTransitioning = true
		playTween(mainScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.84 })
		task.delay(0.2, function()
			isTransitioning = false
			if not alive then
				return
			end
			mainWindow.Visible = false
			togglePill.Visible = true
			pillScale.Scale = 0.7
			playTween(pillScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end)
	end
end

trackConn(exitBtn.MouseButton1Click:Connect(function()
	setWindowOpen(false)
end))

trackConn(togglePill.MouseButton1Click:Connect(function()
	setWindowOpen(true)
end))

trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not introFinished then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.F8 then
		setWindowOpen(not mainWindow.Visible)
	end
end))

-- Build Home Cards & Detail Pages
for _, toonName in ipairs(MISSION_ORDER) do
	local m = MISSIONS[toonName]

	-- 1) Home Grid Card
	local card = Instance.new("Frame")
	card.Name = toonName
	card.BackgroundTransparency = 1
	card.LayoutOrder = m.Order
	card.ZIndex = 3
	card.Parent = homeGridScroll

	local cardMargin = Instance.new("Frame")
	cardMargin.BackgroundTransparency = 1
	cardMargin.AnchorPoint = Vector2.new(0.5, 0.5)
	cardMargin.Position = UDim2.fromScale(0.5, 0.5)
	cardMargin.Size = UDim2.fromScale(1, 1)
	cardMargin.ZIndex = 3
	cardMargin.Parent = card

	local cardScale = Instance.new("UIScale")
	cardScale.Scale = 1
	cardScale.Parent = cardMargin

	local cardBg = Instance.new("ImageLabel")
	cardBg.BackgroundTransparency = 1
	cardBg.AnchorPoint = Vector2.new(0.5, 0.5)
	cardBg.Position = UDim2.fromScale(0.5, 0.5)
	cardBg.Size = UDim2.fromScale(1, 1)
	cardBg.Image = ASSETS.CARD_FRAME
	cardBg.ZIndex = 1
	cardBg.Parent = cardMargin

	-- Character preview on left side of card
	local previewWrap = Instance.new("Frame")
	previewWrap.BackgroundTransparency = 1
	previewWrap.AnchorPoint = Vector2.new(0.5, 0.5)
	previewWrap.Position = UDim2.fromScale(0.363, 0.443)
	previewWrap.Size = UDim2.fromScale(0.809, 0.885)
	previewWrap.ZIndex = 2
	previewWrap.Parent = cardMargin

	local thumbBox = Instance.new("Frame")
	thumbBox.BackgroundTransparency = 1
	thumbBox.AnchorPoint = Vector2.new(0.5, 0.5)
	thumbBox.Position = UDim2.fromScale(0.474, 0.448)
	thumbBox.Size = UDim2.fromScale(0.949, 0.831)
	thumbBox.ZIndex = 2
	thumbBox.Parent = previewWrap

	local cardGlow = Instance.new("ImageLabel")
	cardGlow.BackgroundTransparency = 1
	cardGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	cardGlow.Position = UDim2.fromScale(0.5, 0.5)
	cardGlow.Size = UDim2.fromScale(1, 1)
	cardGlow.Image = m.Glow
	cardGlow.ImageColor3 = COLORS.GOLD_GLOW
	cardGlow.ImageTransparency = 1
	cardGlow.ScaleType = Enum.ScaleType.Fit
	cardGlow.ZIndex = 3
	cardGlow.Parent = thumbBox

	local cardShadow = Instance.new("ImageLabel")
	cardShadow.BackgroundTransparency = 1
	cardShadow.AnchorPoint = Vector2.new(0.5, 0.5)
	cardShadow.Position = UDim2.fromScale(0.475, 0.525)
	cardShadow.Size = UDim2.fromScale(1, 1)
	cardShadow.Image = m.Thumb
	cardShadow.ImageColor3 = COLORS.BLACK
	cardShadow.ImageTransparency = 0.5
	cardShadow.ScaleType = Enum.ScaleType.Fit
	cardShadow.ZIndex = 3
	cardShadow.Parent = thumbBox

	local cardThumb = Instance.new("ImageLabel")
	cardThumb.BackgroundTransparency = 1
	cardThumb.AnchorPoint = Vector2.new(0.5, 0.5)
	cardThumb.Position = UDim2.fromScale(0.5, 0.5)
	cardThumb.Size = UDim2.fromScale(1, 1)
	cardThumb.Image = m.Thumb
	cardThumb.ScaleType = Enum.ScaleType.Fit
	cardThumb.ZIndex = 4
	cardThumb.Parent = thumbBox

	local cardClaimed = Instance.new("ImageLabel")
	cardClaimed.BackgroundTransparency = 1
	cardClaimed.AnchorPoint = Vector2.new(0.5, 0.5)
	cardClaimed.Position = UDim2.fromScale(0.23, 0.14)
	cardClaimed.Size = UDim2.fromScale(0.355, 0.435)
	cardClaimed.Image = ASSETS.CLAIMED_STAMP
	cardClaimed.ScaleType = Enum.ScaleType.Fit
	cardClaimed.Visible = false
	cardClaimed.ZIndex = 6
	cardClaimed.Parent = previewWrap

	local _, setCardCapsule = createVerticalCapsule(
		cardMargin,
		UDim2.fromScale(0.479, 0.028),
		UDim2.fromScale(0.447, 0.756),
		4
	)

	local viewBtn, setViewBtnState = createPillButton(
		cardMargin,
		UDim2.fromScale(0.5, 0.83),
		UDim2.fromScale(0.901, 0.135),
		"VIEW QUEST"
	)

	local hitOverlay = Instance.new("TextButton")
	hitOverlay.BackgroundTransparency = 1
	hitOverlay.Text = ""
	hitOverlay.Size = UDim2.fromScale(1, 1)
	hitOverlay.ZIndex = 8
	hitOverlay.Parent = card

	trackConn(hitOverlay.MouseEnter:Connect(function()
		playTween(cardScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 0.95 })
		playTween(cardGlow, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
	end))
	trackConn(hitOverlay.MouseLeave:Connect(function()
		playTween(cardScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		playTween(cardGlow, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
	end))
	trackConn(hitOverlay.MouseButton1Click:Connect(function()
		folderToonName.Text = toonName
		folderMissionNum.Text = tostring(m.Order)
		showToon(toonName)
	end))
	trackConn(viewBtn.MouseButton1Click:Connect(function()
		folderToonName.Text = toonName
		folderMissionNum.Text = tostring(m.Order)
		showToon(toonName)
	end))

	homeCardHandles[toonName] = {
		setCapsule = setCardCapsule,
		claimed = cardClaimed,
		setViewBtn = setViewBtnState,
	}

	-- 2) Detail Page Container
	local page = Instance.new("Frame")
	page.Name = toonName
	page.BackgroundTransparency = 1
	page.Size = UDim2.fromScale(1, 1)
	page.Visible = false
	page.ZIndex = 3
	page.Parent = detailPage
	detailContainers[toonName] = page

	-- Main Polaroid + Vertical Capsule + Two Mini Polaroids
	local _, detailClaimed = createPolaroid(
		page,
		UDim2.fromScale(0.105, 0.365),
		UDim2.fromScale(0.275, 0.46),
		0,
		m.Thumb,
		m.Glow,
		true
	)

	local _, setDetailCapsule = createVerticalCapsule(
		page,
		UDim2.fromScale(0.162, 0.13),
		UDim2.fromScale(0.147, 0.45),
		5
	)

	createPolaroid(
		page,
		UDim2.fromScale(0.068, 0.684),
		UDim2.fromScale(0.187, 0.256),
		-10,
		m.StickerArt,
		m.StickerArt,
		true,
		Vector2.new(-0.299, 0.174),
		m.StickerSheet
	)

	createPolaroid(
		page,
		UDim2.fromScale(0.212, 0.725),
		UDim2.fromScale(0.175, 0.24),
		-1,
		m.TitleArt,
		m.TitleArt,
		true,
		Vector2.new(-0.196, -0.079)
	)

	-- Bottom-left status button
	local _, setStatusBtn = createPillButton(
		page,
		UDim2.fromScale(0.139, 0.885),
		UDim2.fromScale(0.221, 0.082),
		"IN PROGRESS"
	)

	-- Notebook Title & Mission Subtitle
	local titleLbl = Instance.new("TextLabel")
	titleLbl.BackgroundTransparency = 1
	titleLbl.Position = UDim2.fromScale(0.355, 0.268)
	titleLbl.Size = UDim2.fromScale(0.57, 0.047)
	titleLbl.FontFace = FONTS.SPECIAL_ELITE_BOLD
	titleLbl.Text = string.format("Holiday Quests #%d", m.Order)
	titleLbl.TextColor3 = COLORS.BLACK
	titleLbl.TextScaled = true
	titleLbl.ZIndex = 4
	titleLbl.Parent = page

	local descLbl = Instance.new("TextLabel")
	descLbl.BackgroundTransparency = 1
	descLbl.Position = UDim2.fromScale(0.355, 0.322)
	descLbl.Size = UDim2.fromScale(0.57, 0.068)
	descLbl.FontFace = FONTS.SPECIAL_ELITE
	descLbl.RichText = true
	descLbl.TextWrapped = true
	descLbl.Text = string.format(
		"<b>MISSION:</b> Fill the capsule by completing quests <u>as %s</u> to unlock the Golden %s skin!",
		toonName,
		toonName
	)
	descLbl.TextColor3 = COLORS.BLACK
	descLbl.TextScaled = true
	descLbl.ZIndex = 4
	descLbl.Parent = page

	-- 3 Quest Rows on the lined paper
	local questsScroll = Instance.new("ScrollingFrame")
	questsScroll.BackgroundTransparency = 1
	questsScroll.BorderSizePixel = 0
	questsScroll.AnchorPoint = Vector2.new(0.5, 0.5)
	questsScroll.Position = UDim2.fromScale(0.645, 0.667)
	questsScroll.Size = UDim2.fromScale(0.619, 0.487)
	questsScroll.ScrollBarThickness = 0
	questsScroll.CanvasSize = UDim2.fromScale(0, 0)
	questsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	questsScroll.ZIndex = 4
	questsScroll.Parent = page

	local qListLayout = Instance.new("UIListLayout")
	qListLayout.FillDirection = Enum.FillDirection.Vertical
	qListLayout.Padding = UDim.new(0.03, 0)
	qListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	qListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	qListLayout.Parent = questsScroll

	local questRows = {}
	for idx, qInfo in ipairs(m.Quests) do
		local qRow = Instance.new("Frame")
		qRow.Name = qInfo.Key
		qRow.BackgroundTransparency = 1
		qRow.Size = UDim2.fromScale(0.96, 0.28)
		qRow.LayoutOrder = idx
		qRow.ZIndex = 4
		qRow.Parent = questsScroll

		local qBg = Instance.new("ImageLabel")
		qBg.BackgroundTransparency = 1
		qBg.AnchorPoint = Vector2.new(0.5, 0.5)
		qBg.Position = UDim2.fromScale(0.5, 0.5)
		qBg.Size = UDim2.fromScale(1, 1)
		qBg.Image = ASSETS.QUEST_BAR
		qBg.ImageColor3 = COLORS.QUEST_INCOMPLETE
		qBg.ScaleType = Enum.ScaleType.Fit
		qBg.ZIndex = 1
		qBg.Parent = qRow

		local checkbox = Instance.new("Frame")
		checkbox.BackgroundColor3 = COLORS.WHITE
		checkbox.BackgroundTransparency = 0.5
		checkbox.Position = UDim2.fromScale(0.046, 0.193)
		checkbox.Size = UDim2.fromScale(0.078, 0.612)
		checkbox.ZIndex = 3
		checkbox.Parent = qRow
		makeAspect(checkbox, 1)
		makeStroke(checkbox, 2, 0)

		local checkStamp = Instance.new("ImageLabel")
		checkStamp.BackgroundTransparency = 1
		checkStamp.AnchorPoint = Vector2.new(0.5, 0.5)
		checkStamp.Position = UDim2.fromScale(0.089, 0.471)
		checkStamp.Size = UDim2.fromScale(0.131, 1.019)
		checkStamp.Image = ASSETS.CLAIMED_STAMP
		checkStamp.ScaleType = Enum.ScaleType.Fit
		checkStamp.Visible = false
		checkStamp.ZIndex = 5
		checkStamp.Parent = qRow

		local qDesc = Instance.new("TextLabel")
		qDesc.BackgroundTransparency = 1
		qDesc.Position = UDim2.fromScale(0.154, 0.18)
		qDesc.Size = UDim2.fromScale(0.414, 0.64)
		qDesc.FontFace = FONTS.FREDOKA
		qDesc.RichText = true
		qDesc.TextWrapped = true
		qDesc.TextXAlignment = Enum.TextXAlignment.Left
		qDesc.Text = qInfo.Description
		qDesc.TextColor3 = COLORS.WHITE
		qDesc.TextScaled = true
		qDesc.ZIndex = 4
		qDesc.Parent = qRow
		makeStroke(qDesc, 1.8, 0.45)

		local _, setBar = createHorizontalCapsule(
			qRow,
			UDim2.fromScale(0.578, 0.109),
			UDim2.fromScale(0.404, 0.775)
		)

		questRows[qInfo.Key] = {
			bg = qBg,
			stamp = checkStamp,
			setBar = setBar,
			required = qInfo.Required,
			lastComplete = false,
		}
	end

	detailHandles[toonName] = {
		claimed = detailClaimed,
		setCapsule = setDetailCapsule,
		setStatusBtn = setStatusBtn,
		questRows = questRows,
	}
end

-- =====================================================================
-- LIVE DATA READING & SYNC ENGINE
-- =====================================================================
local MyDataController = nil
local HolidayEventConfig = nil

-- MyDataController lives under Modules or Modules.ClientUI (same lookup the game's
-- SharedUtils.ResolveMyDataController uses). The old path (Modules.MyDataController only)
-- never resolved, so refreshAll() bailed out every tick and the UI stayed at its 0/10 defaults.
local function findMyDataControllerModule()
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	if not mods then
		return nil
	end
	local direct = mods:FindFirstChild("MyDataController")
	if direct and direct:IsA("ModuleScript") then
		return direct
	end
	local clientUI = mods:FindFirstChild("ClientUI")
	local nested = clientUI and clientUI:FindFirstChild("MyDataController")
	if nested and nested:IsA("ModuleScript") then
		return nested
	end
	return nil
end

local function getControllers()
	if not MyDataController then
		local mdcMod = findMyDataControllerModule()
		if mdcMod then
			local ok, mod = pcall(require, mdcMod)
			if ok and type(mod) == "table" then
				MyDataController = mod
			end
		end
	end
	if not HolidayEventConfig then
		local sd = ReplicatedStorage:FindFirstChild("SharedData")
		local hecMod = sd and sd:FindFirstChild("HolidayEventConfig")
		if hecMod then
			local ok, mod = pcall(require, hecMod)
			if ok and type(mod) == "table" then
				HolidayEventConfig = mod
			end
		end
	end
	return MyDataController, HolidayEventConfig
end

local function getQuestBasePath()
	local _, hec = getControllers()
	if hec and type(hec.GetQuestDataPath) == "function" then
		local ok, path = pcall(hec.GetQuestDataPath)
		if ok and type(path) == "string" and path ~= "" then
			return path
		end
	end
	return "HolidayQuests.Christmas"
end

local lastValues = {}
local hasInitialSync = false

local function readOwnedSkins(mdc)
	local owned = {}
	local ok, skins = pcall(function()
		return mdc:getDataFromPath("Skins")
	end)
	if ok and type(skins) == "table" then
		for _, entry in pairs(skins) do
			if type(entry) == "table" and entry[1] then
				owned[tostring(entry[1])] = true
			elseif type(entry) == "string" then
				owned[entry] = true
			end
		end
	end
	return owned
end

local lastProgressSound = 0
local function playProgressSound()
	if not alive then
		return
	end
	local now = os.clock()
	if now - lastProgressSound < 0.12 then
		return
	end
	lastProgressSound = now
	pcall(function()
		local snd = Instance.new("Sound")
		snd.Name = "GoldenSkinProgressSfx"
		snd.SoundId = ASSETS.PROGRESS_SOUND
		snd.Volume = 0.8
		snd.Parent = SoundService
		table.insert(activeSounds, snd)
		snd.Ended:Connect(function()
			pcall(function()
				snd:Destroy()
			end)
		end)
		snd:Play()
		task.delay(6, function()
			if snd.Parent then
				pcall(function()
					snd:Destroy()
				end)
			end
		end)
	end)
end

local function refreshAll(animate)
	if not alive then
		return
	end
	local mdc = select(1, getControllers())
	if not mdc then
		return
	end

	local basePath = getQuestBasePath()
	local okQ, questRoot = pcall(function()
		return mdc:getDataFromPath(basePath)
	end)
	if not okQ or type(questRoot) ~= "table" then
		local okRep, rep = pcall(function()
			return mdc:getMyReplica()
		end)
		if not okRep or not rep then
			return
		end
		questRoot = {}
	end

	local questsTable = type(questRoot.Quests) == "table" and questRoot.Quests or {}
	local notifiedTable = type(questRoot.QuestProgressNotified) == "table" and questRoot.QuestProgressNotified or {}
	local ownedSkins = readOwnedSkins(mdc)

	local anyProgress = false
	for _, toonName in ipairs(MISSION_ORDER) do
		local m = MISSIONS[toonName]
		local toonProgress = type(questsTable[toonName]) == "table" and questsTable[toonName] or {}
		local statusNum = tonumber(notifiedTable[toonName])
		local ownsSkin = ownedSkins[m.RewardSkin] == true
		local isClaimed = (statusNum == 2) or ownsSkin
		local isCompletedFlag = (statusNum == 1) or (statusNum == 2)

		local fracSum = 0
		local qCount = #m.Quests

		local dHandle = detailHandles[toonName]
		local hHandle = homeCardHandles[toonName]

		for _, qInfo in ipairs(m.Quests) do
			local rawVal = tonumber(toonProgress[qInfo.Key]) or 0
			if isCompletedFlag and rawVal < qInfo.Required then
				rawVal = qInfo.Required
			end
			local clampedVal = math.clamp(rawVal, 0, qInfo.Required)
			local frac = qInfo.Required > 0 and (clampedVal / qInfo.Required) or 0
			fracSum = fracSum + frac

			local cacheKey = toonName .. "." .. qInfo.Key
			local prev = lastValues[cacheKey]
			if hasInitialSync and prev ~= nil and rawVal > prev then
				local diff = rawVal - prev
				anyProgress = true
				if clampedVal >= qInfo.Required and prev < qInfo.Required then
					showToast(string.format("<b>%s</b> quest complete! (<font color='#83ff00'>%d/%d</font>)", toonName, clampedVal, qInfo.Required))
				else
					showToast(string.format("<b>%s</b>: +%d (<font color='#83ff00'>%d/%d</font>)", toonName, diff, clampedVal, qInfo.Required))
				end
			end
			lastValues[cacheKey] = rawVal

			local row = dHandle.questRows[qInfo.Key]
			if row then
				row.setBar(clampedVal, qInfo.Required, animate)
				local done = clampedVal >= qInfo.Required
				if done ~= row.lastComplete then
					row.lastComplete = done
					row.stamp.Visible = done
					row.bg.ImageColor3 = done and COLORS.QUEST_COMPLETE or COLORS.QUEST_INCOMPLETE
					if done and animate then
						row.stamp.ImageTransparency = 1
						local stScale = row.stamp:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", row.stamp)
						stScale.Scale = 1.4
						playTween(row.stamp, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
						playTween(stScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
					end
				end
			end
		end

		local totalPct = qCount > 0 and ((fracSum / qCount) * 100) or 0
		hHandle.setCapsule(totalPct, animate)
		dHandle.setCapsule(totalPct, animate)

		hHandle.claimed.Visible = isClaimed
		dHandle.claimed.Visible = isClaimed

		if isClaimed then
			hHandle.setViewBtn(true, false, "CLAIMED!")
			dHandle.setStatusBtn(false, false, "CLAIMED!")
		elseif totalPct >= 99.99 then
			hHandle.setViewBtn(true, true, "VIEW QUEST")
			dHandle.setStatusBtn(true, true, "READY IN LOBBY")
		else
			hHandle.setViewBtn(true, false, "VIEW QUEST")
			dHandle.setStatusBtn(false, false, "IN PROGRESS")
		end
	end

	if anyProgress then
		playProgressSound()
	end

	hasInitialSync = true
end

local dirty = false
local hookAttached = false

-- Hook Replica listeners + executor-thread sync loop
task.spawn(function()
	local lastPoll = 0
	while alive do
		if not hookAttached then
			local mdc = select(1, getControllers())
			if mdc and type(mdc.onReplicaReady) == "function" then
				pcall(function()
					mdc:onReplicaReady(function(replica)
						if not alive then
							return
						end
						hookAttached = true
						dirty = true

						local basePath = getQuestBasePath()
						pcall(function()
							trackConn(replica:ListenToRaw(function(_, pathArg)
								if not alive then
									return
								end
								if type(pathArg) == "table" then
									local first = tostring(pathArg[1] or "")
									if first == "HolidayQuests" or first == "Skins" then
										dirty = true
									end
								else
									dirty = true
								end
							end))
						end)
						pcall(function()
							trackConn(replica:ListenToArrayInsert("Skins", function()
								if alive then
									dirty = true
								end
							end))
						end)
						pcall(function()
							trackConn(replica:ListenToChange(basePath, function()
								if alive then
									dirty = true
								end
							end))
						end)
					end)
				end)
			end
		end

		local now = os.clock()
		if dirty or (now - lastPoll >= 0.5) then
			local animate = hasInitialSync
			dirty = false
			lastPoll = now
			local okRefresh, errRefresh = pcall(refreshAll, animate)
			if not okRefresh then
				warn("[GoldenSkinTracker] refresh failed: " .. tostring(errRefresh))
			end
		end
		task.wait(0.15)
	end
end)

-- =====================================================================
-- LOAD NOTIFICATIONS (Roblox default notifications + sound, 3s after hub loads)
-- =====================================================================
local function playNotifySound()
	pcall(function()
		local snd = Instance.new("Sound")
		snd.Name = "GoldenSkinNotifySfx"
		snd.SoundId = ASSETS.NOTIFY_SOUND
		snd.Volume = 0.9
		snd.Parent = SoundService
		table.insert(activeSounds, snd)
		snd.Ended:Connect(function()
			pcall(function()
				snd:Destroy()
			end)
		end)
		snd:Play()
		task.delay(8, function()
			if snd.Parent then
				pcall(function()
					snd:Destroy()
				end)
			end
		end)
	end)
end

local LOAD_NOTIFICATIONS = {
	{ Title = "Golden Skin Tracker", Text = "Made by Streety", Duration = 7 },
	{ Title = "Live Progress", Text = "Tracking all 4 golden skin quests in real time.", Duration = 6 },
	{ Title = "Controls", Text = "Press RightShift or F8 to open / close.", Duration = 6 },
}

local function sendLoadNotifications()
	playNotifySound()
	for _, n in ipairs(LOAD_NOTIFICATIONS) do
		if not alive then
			return
		end
		-- SetCore can fail while CoreGui is still registering; retry briefly.
		for _ = 1, 6 do
			local ok = pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = n.Title,
					Text = n.Text,
					Icon = ASSETS.QUEST_TAB_ICON,
					Duration = n.Duration,
				})
			end)
			if ok then
				break
			end
			task.wait(0.5)
		end
		task.wait(0.55)
	end
end

-- =====================================================================
-- GOLDEN BAUBLE INTRO REVEAL -> SOUND (17208361335) -> SHOW HUB
-- =====================================================================
local SPARKLE_COLORS = {
	Color3.fromRGB(255, 232, 120),
	Color3.fromRGB(255, 200, 0),
	Color3.fromRGB(255, 248, 205),
	Color3.fromRGB(255, 170, 40),
}

local function sparkleBurst(parent, center, count, minDist, maxDist, zIndex)
	for _ = 1, count do
		local ang = math.random() * math.pi * 2
		local dist = math.random(minDist, maxDist)
		local sz = math.random(5, 11)
		local sp = Instance.new("Frame")
		sp.BorderSizePixel = 0
		sp.BackgroundColor3 = SPARKLE_COLORS[math.random(1, #SPARKLE_COLORS)]
		sp.AnchorPoint = Vector2.new(0.5, 0.5)
		sp.Position = center
		sp.Size = UDim2.fromOffset(sz, sz)
		sp.Rotation = 45
		sp.ZIndex = zIndex
		sp.Parent = parent
		makeCorner(sp, 0.2, 0)
		local life = 0.55 + math.random() * 0.4
		playTween(sp, TweenInfo.new(life, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(
				center.X.Scale,
				center.X.Offset + math.cos(ang) * dist,
				center.Y.Scale,
				center.Y.Offset + math.sin(ang) * dist
			),
			Size = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Rotation = 45 + math.random(-120, 120),
		})
		task.delay(life + 0.05, function()
			if sp.Parent then
				sp:Destroy()
			end
		end)
	end
end

local function flashRing(parent, zIndex)
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(60, 60)
	ring.ZIndex = zIndex
	ring.Parent = parent
	makeCorner(ring, 0.5, 0)
	local st = makeStroke(ring, 5, 0, Color3.fromRGB(255, 214, 70))
	playTween(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(1100, 1100),
	})
	playTween(st, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
		Thickness = 1,
	})
	task.delay(0.8, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

local function playIntroSound()
	pcall(function()
		local snd = Instance.new("Sound")
		snd.Name = "GoldenSkinIntroSfx"
		snd.SoundId = ASSETS.INTRO_SOUND
		snd.Volume = 0.85
		snd.Parent = SoundService
		table.insert(activeSounds, snd)
		snd:Play()
		snd.Ended:Connect(function()
			pcall(function()
				snd:Destroy()
			end)
		end)
		task.delay(6, function()
			if snd.Parent then
				pcall(function()
					snd:Destroy()
				end)
			end
		end)
	end)
end

task.spawn(function()
	pcall(refreshAll, false)

	local BANNER_W, BANNER_H = 470, 84

	-- Soft dimmed backdrop (does not block input)
	local backdrop = Instance.new("Frame")
	backdrop.Name = "IntroBackdrop"
	backdrop.BorderSizePixel = 0
	backdrop.BackgroundColor3 = Color3.fromRGB(6, 24, 12)
	backdrop.BackgroundTransparency = 1
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.ZIndex = 55
	backdrop.Active = false
	backdrop.Parent = screenGui

	local backdropGrad = Instance.new("UIGradient")
	backdropGrad.Rotation = 90
	backdropGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 52, 28)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(2, 12, 6)),
	})
	backdropGrad.Parent = backdrop

	local introRoot = Instance.new("Frame")
	introRoot.Name = "IntroOverlay"
	introRoot.BackgroundTransparency = 1
	introRoot.AnchorPoint = Vector2.new(0.5, 0.5)
	introRoot.Position = UDim2.fromScale(0.5, 0.5)
	introRoot.Size = UDim2.fromOffset(490, 130)
	introRoot.ZIndex = 60
	introRoot.Parent = screenGui

	local introScale = Instance.new("UIScale")
	introScale.Scale = 1
	introScale.Parent = introRoot

	-- Expanding green & gold banner behind the bauble
	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.5)
	banner.Size = UDim2.fromOffset(0, BANNER_H)
	banner.BackgroundColor3 = Color3.fromRGB(21, 96, 48)
	banner.BackgroundTransparency = 0.05
	banner.ClipsDescendants = true
	banner.ZIndex = 61
	banner.Parent = introRoot
	makeCorner(banner, 0.35, 0)

	local bannerStroke = makeStroke(banner, 3, 1, Color3.fromRGB(255, 214, 70))

	local bannerGrad = Instance.new("UIGradient")
	bannerGrad.Rotation = 90
	bannerGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 175, 86)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 86, 40)),
	})
	bannerGrad.Parent = banner

	-- Diagonal shine that sweeps across the banner
	local shine = Instance.new("Frame")
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = COLORS.WHITE
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(-0.25, 0.5)
	shine.Size = UDim2.fromScale(0.2, 1.6)
	shine.Rotation = 18
	shine.ZIndex = 64
	shine.Parent = banner
	local shineGrad = Instance.new("UIGradient")
	shineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	shineGrad.Parent = shine

	-- Title + subtitle clipped inside the banner
	local titleClip = Instance.new("Frame")
	titleClip.BackgroundTransparency = 1
	titleClip.Position = UDim2.fromOffset(98, 0)
	titleClip.Size = UDim2.new(1, -118, 1, 0)
	titleClip.ClipsDescendants = true
	titleClip.ZIndex = 62
	titleClip.Parent = banner

	local titleLbl = Instance.new("TextLabel")
	titleLbl.BackgroundTransparency = 1
	titleLbl.Position = UDim2.new(0, -60, 0.07, 0)
	titleLbl.Size = UDim2.fromScale(1, 0.56)
	titleLbl.FontFace = FONTS.FREDOKA
	titleLbl.Text = "Golden Skin Progress"
	titleLbl.TextColor3 = Color3.fromRGB(255, 232, 120)
	titleLbl.TextTransparency = 1
	titleLbl.TextScaled = true
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 63
	titleLbl.Parent = titleClip
	local titleStroke = makeStroke(titleLbl, 2.5, 1, COLORS.BLACK)

	local titleGrad = Instance.new("UIGradient")
	titleGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 175)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 206, 55)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 248, 200)),
	})
	titleGrad.Offset = Vector2.new(-1, 0)
	titleGrad.Parent = titleLbl

	local subLbl = Instance.new("TextLabel")
	subLbl.BackgroundTransparency = 1
	subLbl.Position = UDim2.new(0, 0, 0.66, 0)
	subLbl.Size = UDim2.fromScale(1, 0.22)
	subLbl.FontFace = FONTS.TITILLIUM_HEAVY
	subLbl.Text = "LIVE QUEST TRACKER  •  MADE BY STREETY"
	subLbl.TextColor3 = Color3.fromRGB(220, 255, 220)
	subLbl.TextTransparency = 1
	subLbl.TextScaled = true
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.ZIndex = 63
	subLbl.Parent = titleClip
	local subStroke = makeStroke(subLbl, 1.4, 1, COLORS.BLACK)

	-- Golden Bauble Logo + Soft Aura
	local baubleHolder = Instance.new("Frame")
	baubleHolder.BackgroundTransparency = 1
	baubleHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	baubleHolder.Position = UDim2.new(0.5, 0, 0.5, -110)
	baubleHolder.Size = UDim2.fromOffset(108, 108)
	baubleHolder.ZIndex = 65
	baubleHolder.Parent = introRoot

	local baubleScale = Instance.new("UIScale")
	baubleScale.Scale = 0.01
	baubleScale.Parent = baubleHolder

	local aura = Instance.new("ImageLabel")
	aura.BackgroundTransparency = 1
	aura.AnchorPoint = Vector2.new(0.5, 0.5)
	aura.Position = UDim2.fromScale(0.5, 0.5)
	aura.Size = UDim2.fromScale(1.45, 1.45)
	aura.Image = ASSETS.QUEST_TAB_ICON
	aura.ImageColor3 = COLORS.GOLD_GLOW
	aura.ImageTransparency = 1
	aura.ScaleType = Enum.ScaleType.Fit
	aura.ZIndex = 64
	aura.Parent = baubleHolder

	local baubleImg = Instance.new("ImageLabel")
	baubleImg.BackgroundTransparency = 1
	baubleImg.AnchorPoint = Vector2.new(0.5, 0.5)
	baubleImg.Position = UDim2.fromScale(0.5, 0.5)
	baubleImg.Size = UDim2.fromScale(1, 1)
	baubleImg.Image = ASSETS.QUEST_TAB_ICON
	baubleImg.ImageTransparency = 1
	baubleImg.ScaleType = Enum.ScaleType.Fit
	baubleImg.ZIndex = 66
	baubleImg.Parent = baubleHolder

	local function alive_wait(t)
		task.wait(t)
		return alive
	end

	-- Phase 1: backdrop fades in, bauble drops from above with a swinging settle + sparkle pop
	baubleHolder.Rotation = -30
	playTween(backdrop, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.38 })
	playTween(baubleImg, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
	playTween(baubleScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 })
	playTween(baubleHolder, TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
	})
	playTween(baubleHolder, TweenInfo.new(0.95, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
	if not alive_wait(0.5) then
		return
	end
	playTween(aura, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0.68 })
	sparkleBurst(introRoot, UDim2.fromScale(0.5, 0.5), 18, 70, 190, 67)
	if not alive_wait(0.3) then
		return
	end

	-- Phase 2: bauble glides left, banner unfurls with a shine sweep, title + subtitle slide in
	playTween(baubleScale, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.96 })
	playTween(baubleHolder, TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 50, 0.5, 0),
		Rotation = -6,
	})
	playTween(bannerStroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0 })
	playTween(banner, TweenInfo.new(0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(BANNER_W, BANNER_H),
	})
	if not alive_wait(0.2) then
		return
	end

	playTween(titleLbl, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0.07, 0),
		TextTransparency = 0,
	})
	playTween(titleStroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0 })
	playTween(titleGrad, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) })
	playTween(baubleHolder, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })
	playTween(shine, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		Position = UDim2.fromScale(1.25, 0.5),
	})
	if not alive_wait(0.22) then
		return
	end
	playTween(subLbl, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 })
	playTween(subStroke, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.2 })
	sparkleBurst(introRoot, UDim2.new(0.5, 150, 0.5, 0), 14, 40, 130, 67)
	if not alive_wait(1.0) then
		return
	end

	-- Phase 3: banner retracts into the bauble, bauble blooms and fades, backdrop clears, hub pops in
	playTween(titleLbl, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
	playTween(titleStroke, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
	playTween(subLbl, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 })
	playTween(subStroke, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
	playTween(banner, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(BANNER_H, BANNER_H),
		BackgroundTransparency = 1,
	})
	playTween(bannerStroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
	playTween(baubleHolder, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.5, 0.5),
	})
	if not alive_wait(0.34) then
		return
	end

	playIntroSound()
	playTween(baubleScale, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 2.1 })
	playTween(baubleImg, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
	playTween(aura, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 })
	playTween(backdrop, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
	flashRing(screenGui, 59)
	sparkleBurst(introRoot, UDim2.fromScale(0.5, 0.5), 22, 90, 260, 67)

	introFinished = true
	setWindowOpen(true)
	if not alive_wait(0.4) then
		return
	end

	introRoot:Destroy()
	backdrop:Destroy()

	-- Notifications + sound, 3 seconds after the hub has loaded
	task.delay(3, function()
		if alive then
			sendLoadNotifications()
		end
	end)
end)
