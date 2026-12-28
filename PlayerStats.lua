-- Forsaken Stats Viewer
-- Standalone client-side stats browser for Forsaken (works on PC and mobile).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
local Assets = ReplicatedStorage:FindFirstChild("Assets")

if _G.__ForsakenStatsCleanup then
	pcall(_G.__ForsakenStatsCleanup)
	_G.__ForsakenStatsCleanup = nil
end
local previousInstance = _G.ForsakenStatsViewer
if previousInstance and previousInstance.destroy then
	pcall(previousInstance.destroy)
end

local connections = {}
local running = true

local function track(connection)
	if connection then
		connections[#connections + 1] = connection
	end
	return connection
end

local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local function resolveGameIcon()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" and tonumber(info.IconImageAssetId) and tonumber(info.IconImageAssetId) > 0 then
		return "rbxassetid://" .. tostring(info.IconImageAssetId)
	end
	return "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=150&h=150"
end

local GAME_ICON = resolveGameIcon()

-- theme
local C = {
	bg = Color3.fromRGB(13, 11, 17),
	bg2 = Color3.fromRGB(18, 15, 24),
	panel = Color3.fromRGB(24, 20, 32),
	card = Color3.fromRGB(31, 26, 41),
	cardHi = Color3.fromRGB(42, 35, 55),
	chip = Color3.fromRGB(46, 38, 60),
	border = Color3.fromRGB(58, 48, 74),
	accent = Color3.fromRGB(229, 57, 53),
	accent2 = Color3.fromRGB(255, 122, 77),
	accentDim = Color3.fromRGB(92, 34, 40),
	text = Color3.fromRGB(243, 238, 248),
	sub = Color3.fromRGB(164, 152, 180),
	dim = Color3.fromRGB(112, 102, 128),
	green = Color3.fromRGB(88, 196, 124),
	greenDim = Color3.fromRGB(24, 52, 38),
	red = Color3.fromRGB(240, 98, 98),
	gold = Color3.fromRGB(255, 199, 88),
	blue = Color3.fromRGB(104, 170, 252),
	purple = Color3.fromRGB(184, 140, 255),
}

local FONT_B = Enum.Font.GothamBold
local FONT_M = Enum.Font.GothamMedium
local FONT_R = Enum.Font.Gotham
local FONT_BLACK = Enum.Font.GothamBlack

-- ui primitives
local function make(className, props, extra)
	local obj = Instance.new(className)
	if props then
		for key, value in pairs(props) do
			obj[key] = value
		end
	end
	if extra then
		for key, value in pairs(extra) do
			obj[key] = value
		end
	end
	return obj
end

local function corner(parent, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius) }, { Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
	return make("UIStroke", {
		Color = color or C.border,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, { Parent = parent })
end

local function pad(parent, top, right, bottom, left)
	return make("UIPadding", {
		PaddingTop = UDim.new(0, top or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		PaddingLeft = UDim.new(0, left or 0),
	}, { Parent = parent })
end

local function gradient(parent, colorFrom, colorTo, rotation, transparency)
	local gradient = make("UIGradient", { Color = ColorSequence.new(colorFrom, colorTo) }, { Parent = parent })
	if rotation then
		gradient.Rotation = rotation
	end
	if transparency then
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, transparency[1]),
			NumberSequenceKeypoint.new(1, transparency[2]),
		})
	end
	return gradient
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency ~= nil and props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	return make("TextLabel", props)
end

local function hoverColor(gui, normalColor, hoverColor)
	if IS_TOUCH then
		return
	end
	track(gui.MouseEnter:Connect(function()
		TweenService:Create(gui, TweenInfo.new(0.12), { BackgroundColor3 = hoverColor }):Play()
	end))
	track(gui.MouseLeave:Connect(function()
		TweenService:Create(gui, TweenInfo.new(0.12), { BackgroundColor3 = normalColor }):Play()
	end))
end

-- formatting
local function formatNumber(value)
	value = tonumber(value) or 0
	local negative = value < 0
	local text = tostring(math.floor(math.abs(value) + 0.5))
	text = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	text = text:gsub("^,", "")
	return (negative and "-" or "") .. text
end

local function formatFloat(value, digits)
	value = tonumber(value) or 0
	return string.format("%." .. (digits or 2) .. "f", value)
end

local function formatStat(value)
	value = tonumber(value) or 0
	if value == math.floor(value) then
		return formatNumber(value)
	end
	return formatFloat(value, 1)
end

local function formatDuration(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	local days = seconds // 86400
	local hours = (seconds % 86400) // 3600
	local minutes = (seconds % 3600) // 60
	local secs = seconds % 60
	if days > 0 then
		return string.format("%dd %dh %dm %ds", days, hours, minutes, secs)
	elseif hours > 0 then
		return string.format("%dh %dm %ds", hours, minutes, secs)
	elseif minutes > 0 then
		return string.format("%dm %ds", minutes, secs)
	end
	return string.format("%ds", secs)
end

local function formatDate(epoch)
	epoch = tonumber(epoch)
	if not epoch or epoch <= 0 then
		return "Unknown"
	end
	local ok, result = pcall(os.date, "%Y-%m-%d %H:%M:%S", epoch)
	if ok then
		return result
	end
	return "Unknown"
end

local function nowString()
	local ok, result = pcall(os.date, "%Y-%m-%d %H:%M:%S")
	return ok and result or "Unknown"
end

local function padRight(text, width)
	text = tostring(text)
	if #text >= width then
		return text
	end
	return text .. string.rep(" ", width - #text)
end

local function hashString(text)
	local hash = 5381
	for i = 1, #text do
		hash = (hash * 33 + string.byte(text, i)) % 2147483647
	end
	return hash
end

local function splitList(raw)
	local result = {}
	for part in string.gmatch(tostring(raw or ""), "[^|]+") do
		part = part:match("^%s*(.-)%s*$")
		if part ~= "" and part ~= "nil" then
			result[#result + 1] = part
		end
	end
	return result
end

-- data lookups
local assetConfigCache = {}
local skinListCache = {}
local skinOwnedCache = {}

local function getConfig(container)
	if not container then
		return nil
	end
	local cached = assetConfigCache[container]
	if cached ~= nil then
		return cached or nil
	end
	local config
	local module = container:FindFirstChild("Config")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" then
			config = result
		end
	end
	assetConfigCache[container] = config or false
	return config
end

local function getCharacterConfig(kind, id)
	if not Assets then
		return nil
	end
	local root = Assets:FindFirstChild(kind .. "s")
	local folder = root and root:FindFirstChild(id)
	return getConfig(folder)
end

local function getSkinConfig(kind, charId, skinId)
	local skins = Assets and Assets:FindFirstChild("Skins")
	local kindFolder = skins and skins:FindFirstChild(kind .. "s")
	local charFolder = kindFolder and kindFolder:FindFirstChild(charId)
	local skinFolder = charFolder and charFolder:FindFirstChild(skinId)
	return getConfig(skinFolder)
end

local function getSkinList(kind, charId)
	local key = kind .. "|" .. charId
	if skinListCache[key] then
		return skinListCache[key]
	end
	local list = {}
	local skins = Assets and Assets:FindFirstChild("Skins")
	local kindFolder = skins and skins:FindFirstChild(kind .. "s")
	local charFolder = kindFolder and kindFolder:FindFirstChild(charId)
	if charFolder then
		for _, child in ipairs(charFolder:GetChildren()) do
			if child:FindFirstChild("Config") then
				local config = getConfig(child)
				if config then
					list[#list + 1] = {
						id = child.Name,
						name = tostring(config.DisplayName or child.Name),
						rarity = type(config.Rarity) == "string" and config.Rarity or nil,
						render = config.RenderImage,
					}
				end
			end
		end
		table.sort(list, function(a, b)
			return a.name:lower() < b.name:lower()
		end)
	end
	skinListCache[key] = list
	return list
end

-- mirrors Util:CalculateLevelFromEXP
local function calculateLevel(xp)
	xp = math.max(0, math.floor(tonumber(xp) or 0))
	local level = math.floor((math.sqrt(xp * 20 + 11225) - 95) / 10)
	if level < 1 then
		level = 1
	end
	if level == 1 then
		return 1, xp, 100
	end
	return level, xp - (level * 5 * level + level * 95 - 110), level * 10 + 100
end

local achievementCategories = {}
local achievementTitles = {}

do
	local ok, schematics = pcall(function()
		return require(ReplicatedStorage.Modules.Schematics.Achievements)
	end)
	if ok and type(schematics) == "table" then
		local categories = {}
		for categoryName, category in pairs(schematics) do
			if type(category) == "table" and type(category.Achievements) == "table" then
				local items = {}
				for name, def in pairs(category.Achievements) do
					if type(def) == "table" then
						items[#items + 1] = {
							name = name,
							title = tostring(def.Title or name),
							desc = tostring(def.Description or ""),
							req = def.Requirement,
							order = tonumber(def.LayoutOrder) or 0,
						}
					end
				end
				table.sort(items, function(a, b)
					if a.order ~= b.order then
						return a.order < b.order
					end
					return a.title < b.title
				end)
				categories[#categories + 1] = {
					name = categoryName,
					title = tostring(category.Title or categoryName),
					order = tonumber(category.LayoutOrder) or 0,
					items = items,
				}
			end
		end
		table.sort(categories, function(a, b)
			if a.order ~= b.order then
				return a.order < b.order
			end
			return a.name < b.name
		end)
		achievementCategories = categories
		for _, category in ipairs(categories) do
			for _, item in ipairs(category.items) do
				achievementTitles[item.name] = item.title
			end
		end
	end
end

local CHEAT = {
	sampleStep = 0.3,
	speedLimit = 95,
	speedSamples = 4,
	jumpLimit = 140,
	teleportDistance = 180,
	teleportCount = 3,
	teleportWindow = 16,
	hoverGap = 16,
	hoverTime = 3.2,
	riseSpeed = 18,
	riseTime = 2.2,
	clipHits = 4,
	clipWindow = 12,
	evidenceTtl = 300,
	rayCooldown = 0.4,
}

local cheatStates = {}

local function createCheatState()
	return {
		character = nil,
		root = nil,
		humanoid = nil,
		lastPosition = nil,
		lastTime = 0,
		lastGrounded = 0,
		lastRay = 0,
		lastClipRay = 0,
		gap = 0,
		speedStreak = 0,
		speedPeak = 0,
		hoverTime = 0,
		riseTime = 0,
		jumpPeak = 0,
		clipTimes = {},
		teleports = {},
		events = {},
		statsFlags = {},
	}
end

local function pushEvidence(state, kind, weight, text)
	local now = os.clock()
	for _, event in ipairs(state.events) do
		if event.kind == kind and now - event.time < 25 then
			event.text = text
			event.weight = math.max(event.weight, weight)
			event.time = now
			return
		end
	end
	state.events[#state.events + 1] = { kind = kind, weight = weight, text = text, time = now }
	if #state.events > 12 then
		table.remove(state.events, 1)
	end
end

local function buildRayParams(character)
	local filter = { character }
	if workspace.CurrentCamera then
		filter[#filter + 1] = workspace.CurrentCamera
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other.Character and other.Character ~= character then
			filter[#filter + 1] = other.Character
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = filter
	params.RespectCanCollide = true
	return params
end

local function sampleCharacter(player, now)
	local state = cheatStates[player.UserId]
	if not state then
		state = createCheatState()
		cheatStates[player.UserId] = state
	end

	local character = player.Character
	if character ~= state.character then
		state.character = character
		state.root = nil
		state.humanoid = nil
		state.lastPosition = nil
		state.lastTime = now
		state.lastGrounded = 0
		state.lastRay = 0
		state.lastClipRay = 0
		state.gap = 0
		state.speedStreak = 0
		state.speedPeak = 0
		state.hoverTime = 0
		state.riseTime = 0
		state.jumpPeak = 0
		state.clipTimes = {}
		state.teleports = {}
		state.statsFlags = {}
		if character then
			state.root = character:FindFirstChild("HumanoidRootPart")
			state.humanoid = character:FindFirstChildOfClass("Humanoid")
		end
	end

	local root = state.root
	local humanoid = state.humanoid
	if not root or not humanoid or not root.Parent or humanoid.Health <= 0 then
		state.lastPosition = nil
		state.lastTime = now
		return
	end

	local position = root.Position
	local previous = state.lastPosition
	local previousTime = state.lastTime
	state.lastPosition = position
	state.lastTime = now
	if not previous then
		return
	end

	local dt = now - previousTime
	if dt < 0.08 or dt > 1.2 then
		state.speedStreak = 0
		state.speedPeak = 0
		return
	end

	local delta = position - previous
	local flatDistance = Vector3.new(delta.X, 0, delta.Z).Magnitude
	local flatSpeed = flatDistance / dt
	local verticalSpeed = root.AssemblyLinearVelocity.Y
	local onGround = humanoid.FloorMaterial ~= Enum.Material.Air
	if onGround then
		state.lastGrounded = now
	end
	if humanoid.SeatPart ~= nil then
		state.speedStreak = 0
		state.hoverTime = 0
		state.riseTime = 0
		return
	end

	local rayParams
	local function getRayParams()
		if not rayParams then
			rayParams = buildRayParams(character)
		end
		return rayParams
	end

	if flatDistance < 110 and flatSpeed >= CHEAT.speedLimit then
		state.speedStreak += 1
		state.speedPeak = math.max(state.speedPeak, flatSpeed)
		if state.speedStreak >= CHEAT.speedSamples then
			pushEvidence(state, "speed", 3, string.format(
				"Horizontal speed reached %d studs/s for %.1fs",
				math.floor(state.speedPeak),
				state.speedStreak * CHEAT.sampleStep
			))
		end
	else
		state.speedStreak = 0
		state.speedPeak = 0
	end

	if flatDistance >= CHEAT.teleportDistance and dt <= 0.9 then
		local teleports = state.teleports
		teleports[#teleports + 1] = now
		while #teleports > 0 and now - teleports[1] > CHEAT.teleportWindow do
			table.remove(teleports, 1)
		end
		if #teleports >= CHEAT.teleportCount then
			pushEvidence(state, "teleport", 3, string.format(
				"%d long-range teleports within %ds",
				#teleports,
				CHEAT.teleportWindow
			))
		end
	end

	if not onGround and verticalSpeed >= CHEAT.jumpLimit and (now - state.lastGrounded <= 1.2 or verticalSpeed >= 200) then
		state.jumpPeak = math.max(state.jumpPeak, verticalSpeed)
		pushEvidence(state, "jump", 2, string.format(
			"Super jump detected (%d studs/s vertical)",
			math.floor(state.jumpPeak)
		))
	elseif onGround or verticalSpeed < 30 then
		state.jumpPeak = 0
	end

	if not onGround then
		if now - state.lastRay >= CHEAT.rayCooldown then
			local downHit = workspace:Raycast(position, Vector3.new(0, -320, 0), getRayParams())
			state.gap = downHit and (position.Y - downHit.Position.Y - humanoid.HipHeight) or 160
			state.lastRay = now
		end
		if state.gap > CHEAT.hoverGap then
			if math.abs(verticalSpeed) < 10 then
				state.hoverTime += dt
				if state.hoverTime >= CHEAT.hoverTime then
					pushEvidence(state, "fly", 3, string.format("Hovering in mid-air for %.1fs", state.hoverTime))
				end
			else
				state.hoverTime = math.max(0, state.hoverTime - dt * 0.5)
			end
			if verticalSpeed > CHEAT.riseSpeed then
				state.riseTime += dt
				if state.riseTime >= CHEAT.riseTime then
					pushEvidence(state, "fly", 3, string.format("Ascending in mid-air for %.1fs", state.riseTime))
				end
			else
				state.riseTime = math.max(0, state.riseTime - dt)
			end
		else
			state.hoverTime = 0
			state.riseTime = 0
		end
	else
		state.hoverTime = 0
		state.riseTime = 0
		state.gap = 0
	end

	if flatDistance > 6 and flatDistance < 60 and math.abs(delta.Y) < 18 and now - state.lastClipRay >= 0.25 then
		state.lastClipRay = now
		local hit = workspace:Raycast(previous, Vector3.new(delta.X, 0, delta.Z), getRayParams())
		if hit and hit.Distance < flatDistance * 0.55 then
			local clips = state.clipTimes
			clips[#clips + 1] = now
			while #clips > 0 and now - clips[1] > CHEAT.clipWindow do
				table.remove(clips, 1)
			end
			if #clips >= CHEAT.clipHits then
				pushEvidence(state, "noclip", 3, string.format("Passed through solid objects %dx in %ds", #clips, CHEAT.clipWindow))
			end
		end
	end
end

local function getCheatReport(player, data)
	local state = cheatStates[player.UserId]
	if not state then
		state = createCheatState()
		cheatStates[player.UserId] = state
	end

	local now = os.clock()
	local reasons = {}
	local score = 0
	local kept = {}
	for _, event in ipairs(state.events) do
		if now - event.time <= CHEAT.evidenceTtl then
			kept[#kept + 1] = event
			score += event.weight
			reasons[#reasons + 1] = event.text
		end
	end
	state.events = kept

	if data then
		local flags = {}
		local wins = (data.survivorWins or 0) + (data.killerWins or 0)
		if data.timePlayed and data.timePlayed > 0 and wins >= 20 and data.timePlayed < wins * 15 then
			flags[#flags + 1] = string.format("%d wins with only %s of playtime", wins, formatDuration(data.timePlayed))
		end
		if (data.survivorWins or 0) < 0 or (data.survivorLosses or 0) < 0 or (data.killerWins or 0) < 0
			or (data.killerLosses or 0) < 0 or (data.kills or 0) < 0 then
			flags[#flags + 1] = "Negative match statistics"
		end
		if data.kills and data.killerMatches and data.kills > data.killerMatches * 6 + 15 then
			flags[#flags + 1] = string.format("%d kills in %d killer matches", data.kills, data.killerMatches)
		end
		local flagged = {}
		for _, text in ipairs(flags) do
			flagged[#flagged + 1] = { text = text, time = now }
		end
		state.statsFlags = flagged
	end

	for _, flag in ipairs(state.statsFlags) do
		if now - flag.time <= CHEAT.evidenceTtl then
			local duplicate = false
			for _, reason in ipairs(reasons) do
				if reason == flag.text then
					duplicate = true
					break
				end
			end
			if not duplicate then
				reasons[#reasons + 1] = flag.text
			end
			score += 2
		end
	end

	local verdict, label, colorKey
	if score == 0 then
		verdict, label, colorKey = "clean", "No cheat signs", "green"
	elseif score <= 2 then
		verdict, label, colorKey = "suspicious", "Suspicious activity", "gold"
	else
		verdict, label, colorKey = "cheating", "Cheat signs detected", "red"
	end

	return {
		verdict = verdict,
		label = label,
		colorKey = colorKey,
		score = score,
		reasons = reasons,
	}
end

track(Players.PlayerRemoving:Connect(function(player)
	cheatStates[player.UserId] = nil
end))

--@ data collection
local function resolveRequirement(requirement, player, current)
	if type(requirement) == "number" then
		return requirement
	elseif type(requirement) == "function" then
		local ok, result = pcall(requirement, player, current)
		if ok and type(result) == "number" then
			return result
		end
	end
	return nil
end

local function readNumber(container, name, default)
	if not container then
		return default
	end
	local value = container:FindFirstChild(name)
	if value and value:IsA("ValueBase") and type(value.Value) == "number" then
		return value.Value
	end
	return default
end

local function collect(player)
	player = player or LocalPlayer
	local data = {
		player = player,
		name = player.Name,
		displayName = player.DisplayName,
		userId = player.UserId,
		isLocal = player == LocalPlayer,
		loaded = false,
		timePlayed = 0,
		malice = 0,
		expBoost = 0,
		goldenCandy = 0,
		survivorWins = 0,
		survivorLosses = 0,
		objectivesCompleted = 0,
		killerWins = 0,
		killerLosses = 0,
		kills = 0,
		money = 0,
		netWorth = 0,
		rbxSpent = 0,
		rawSpent = nil,
		spent = 0,
		equippedSurvivor = "",
		equippedKiller = "",
		survivors = {},
		killers = {},
		extraStats = {},
		achievements = {},
		achievementsDone = 0,
		achievementsTotal = 0,
		hitsoundId = "",
		killsoundId = "",
		hitsoundsEnabled = false,
		hitmarkersEnabled = false,
		accumulatedHitmarkers = false,
		privacy = {},
		hiddenFlags = {},
		showcase = { "None", "None", "None" },
		background = "",
		lastSeen = "",
		firstSessionTime = nil,
		onboardingProgress = nil,
		contractStreak = 0,
		completedContractsCount = 0,
		activeContract = "",
		lastContractRoll = 0,
		quests = {},
		events = {},
		favorites = { skins = {}, survivors = {}, killers = {} },
		stickerPack = "",
		equippedEmotes = {},
		emoteStickers = {},
	}

	local playerData = player:FindFirstChild("PlayerData")
	local leaderstats = player:FindFirstChild("leaderstats")
	data.malice = readNumber(leaderstats, "KillerChance", 0)
	data.money = readNumber(leaderstats, "Money", 0)

	for _, flag in ipairs({ "HidePlaytime", "HideKillerWins", "HideSurvivorWins", "HideSurvivorLevel", "HideKillerLevel" }) do
		if player:GetAttribute(flag) == true then
			data.hiddenFlags[#data.hiddenFlags + 1] = flag
		end
	end

	local function finishEmpty()
		data.survivorMatches = 0
		data.killerMatches = 0
		data.totalMatches = 0
		data.totalWins = 0
		data.survivorWinRate = 0
		data.killerWinRate = 0
		data.overallWinRate = 0
		data.avgKills = 0
		data.kd = 0
		data.totalSurvivorLevels = 0
		data.totalKillerLevels = 0
		data.cheat = getCheatReport(player)
		return data
	end

	if not playerData then
		return finishEmpty()
	end
	data.loaded = true

	local stats = playerData:FindFirstChild("Stats")
	local general = stats and stats:FindFirstChild("General")
	local survivorStats = stats and stats:FindFirstChild("SurvivorStats")
	local killerStats = stats and stats:FindFirstChild("KillerStats")
	local currency = stats and stats:FindFirstChild("Currency")

	data.timePlayed = readNumber(general, "TimePlayed", 0)
	data.malice = readNumber(general, "KillerChance", data.malice)
	data.expBoost = readNumber(general, "EXPBoostTime", 0)
	data.goldenCandy = readNumber(general, "GoldenCandyRounds", 0)

	data.survivorWins = readNumber(survivorStats, "SurvivorWins", 0)
	data.survivorLosses = readNumber(survivorStats, "SurvivorLosses", 0)
	data.objectivesCompleted = readNumber(survivorStats, "ObjectivesCompleted", 0)

	data.killerWins = readNumber(killerStats, "KillerWins", 0)
	data.killerLosses = readNumber(killerStats, "KillerLosses", 0)
	data.kills = readNumber(killerStats, "Kills", 0)

	data.money = readNumber(currency, "Money", data.money)
	data.netWorth = readNumber(currency, "NetWorth", 0)
	data.rbxSpent = readNumber(currency, "RbxSpent", 0)
	local spentValue = currency and currency:FindFirstChild("Spent")
	if spentValue and spentValue:IsA("ValueBase") and type(spentValue.Value) == "number" then
		data.rawSpent = spentValue.Value
	end
	data.spent = data.rawSpent or math.max(0, data.netWorth - data.money)

	local knownStats = {
		General = { TimePlayed = true, KillerChance = true, EXPBoostTime = true, GoldenCandyRounds = true },
		SurvivorStats = { SurvivorWins = true, SurvivorLosses = true, ObjectivesCompleted = true },
		KillerStats = { KillerWins = true, KillerLosses = true, Kills = true },
		Currency = { Money = true, NetWorth = true, RbxSpent = true, Spent = true },
	}
	if stats then
		for _, folder in ipairs(stats:GetChildren()) do
			if folder:IsA("Folder") then
				local knownForFolder = knownStats[folder.Name]
				local folderTitle = tostring(folder:GetAttribute("DisplayTitle") or folder.Name)
				for _, value in ipairs(folder:GetChildren()) do
					if value:IsA("NumberValue") and not (knownForFolder and knownForFolder[value.Name]) then
						data.extraStats[#data.extraStats + 1] = {
							folder = folderTitle,
							label = tostring(value:GetAttribute("DisplayTitle") or value.Name),
							value = value.Value,
							post = tostring(value:GetAttribute("PostDisplayTitle") or ""),
						}
					end
				end
			end
		end
	end

	data.survivorMatches = data.survivorWins + data.survivorLosses
	data.killerMatches = data.killerWins + data.killerLosses
	data.totalMatches = data.survivorMatches + data.killerMatches
	data.totalWins = data.survivorWins + data.killerWins
	data.survivorWinRate = data.survivorMatches > 0 and (data.survivorWins / data.survivorMatches * 100) or 0
	data.killerWinRate = data.killerMatches > 0 and (data.killerWins / data.killerMatches * 100) or 0
	data.overallWinRate = data.totalMatches > 0 and (data.totalWins / data.totalMatches * 100) or 0
	data.avgKills = data.killerMatches > 0 and (data.kills / data.killerMatches) or 0
	data.kd = data.kills / math.max(1, data.killerLosses)

	local equipped = playerData:FindFirstChild("Equipped")
	local equippedSkins = equipped and equipped:FindFirstChild("Skins")
	local survivorValue = equipped and equipped:FindFirstChild("Survivor")
	local killerValue = equipped and equipped:FindFirstChild("Killer")
	data.equippedSurvivor = survivorValue and tostring(survivorValue.Value) or ""
	data.equippedKiller = killerValue and tostring(killerValue.Value) or ""
	local stickerValue = equipped and equipped:FindFirstChild("StickerPack")
	if stickerValue then
		data.stickerPack = tostring(stickerValue.Value)
	end
	if equipped then
		local emotes = equipped:FindFirstChild("Emotes")
		if emotes then
			data.equippedEmotes = splitList(emotes.Value)
		end
		local emoteStickers = equipped:FindFirstChild("EmoteStickers")
		if emoteStickers then
			data.emoteStickers = splitList(emoteStickers.Value)
		end
	end

	local purchased = playerData:FindFirstChild("Purchased")
	local purchasedSkins = purchased and purchased:FindFirstChild("Skins")
	local skinNames = {}
	if purchasedSkins then
		for _, child in ipairs(purchasedSkins:GetChildren()) do
			skinNames[#skinNames + 1] = child.Name
		end
	end
	table.sort(skinNames)
	local skinHash = hashString(#skinNames .. ":" .. table.concat(skinNames, ","))

	local achievementsRoot = playerData:FindFirstChild("Achievements")

	local function buildCharacters(kind)
		local result = {}
		local root = purchased and purchased:FindFirstChild(kind .. "s")
		if not root then
			return result
		end
		for _, value in ipairs(root:GetChildren()) do
			if value:IsA("ValueBase") then
				local id = value.Name
				local config = getCharacterConfig(kind, id) or {}
				local xp = math.max(0, tonumber(value.Value) or 0)
				local level, currentXp, neededXp = calculateLevel(xp)
				local skinValue = equippedSkins and equippedSkins:FindFirstChild(id)
				local equippedId = skinValue and tostring(skinValue.Value) or ""

				local cacheKey = table.concat({
					tostring(player.UserId), kind, id, tostring(skinHash), equippedId,
				}, "|")
				local skinInfo = skinOwnedCache[cacheKey]
				if not skinInfo then
					local catalog = getSkinList(kind, id)
					local owned = {}
					for _, skin in ipairs(catalog) do
						if purchasedSkins and purchasedSkins:FindFirstChild(skin.id, true) then
							owned[#owned + 1] = { id = skin.id, name = skin.name, equipped = skin.id == equippedId }
						end
					end
					local equippedName = "Default"
					if equippedId ~= "" then
						equippedName = equippedId
						local found = false
						for _, skin in ipairs(owned) do
							if skin.id == equippedId then
								equippedName = skin.name
								found = true
								break
							end
						end
						if not found then
							local skinConfig = getSkinConfig(kind, id, equippedId)
							if skinConfig and skinConfig.DisplayName then
								equippedName = tostring(skinConfig.DisplayName)
							end
						end
					end
					table.sort(owned, function(a, b)
						if a.equipped ~= b.equipped then
							return a.equipped
						end
						return a.name:lower() < b.name:lower()
					end)
					skinInfo = {
						owned = owned,
						equippedId = equippedId,
						equippedName = equippedName,
						total = #catalog,
					}
					skinOwnedCache[cacheKey] = skinInfo
				end

				local milestoneValue = nil
				local milestoneFolder = achievementsRoot and achievementsRoot:FindFirstChild(kind .. "sMilestones")
				local milestone = milestoneFolder and milestoneFolder:FindFirstChild(id .. "Milestone")
				if milestone and milestone:IsA("ValueBase") then
					milestoneValue = tonumber(milestone.Value) or 0
				end

				result[#result + 1] = {
					id = id,
					kind = kind,
					displayName = tostring(config.DisplayName or id),
					class = type(config.Class) == "string" and config.Class or nil,
					xp = xp,
					level = level,
					curXp = currentXp,
					needXp = neededXp,
					nextTotal = xp + math.max(0, neededXp - currentXp),
					equippedId = skinInfo.equippedId,
					equippedName = skinInfo.equippedName,
					ownedSkins = skinInfo.owned,
					totalSkins = skinInfo.total,
					milestone = milestoneValue,
					render = type(config.RenderImage) == "string" and config.RenderImage or nil,
				}
			end
		end
		table.sort(result, function(a, b)
			if a.xp ~= b.xp then
				return a.xp > b.xp
			end
			return a.displayName:lower() < b.displayName:lower()
		end)
		return result
	end

	data.survivors = buildCharacters("Survivor")
	data.killers = buildCharacters("Killer")

	local totalSurvivorLevels, totalKillerLevels = 0, 0
	for _, character in ipairs(data.survivors) do
		totalSurvivorLevels += character.level
		if character.id == data.equippedSurvivor then
			data.equippedSurvivorInfo = character
		end
	end
	for _, character in ipairs(data.killers) do
		totalKillerLevels += character.level
		if character.id == data.equippedKiller then
			data.equippedKillerInfo = character
		end
	end
	data.totalSurvivorLevels = totalSurvivorLevels
	data.totalKillerLevels = totalKillerLevels

	local achievementDone, achievementTotal = 0, 0
	for _, category in ipairs(achievementCategories) do
		local categoryFolder = achievementsRoot and achievementsRoot:FindFirstChild(category.name)
		local categoryState = { name = category.name, title = category.title, items = {}, done = 0 }
		for _, def in ipairs(category.items) do
			local instance = categoryFolder and categoryFolder:FindFirstChild(def.name)
			local completed, progress = false, nil
			if instance and instance:IsA("BoolValue") then
				completed = instance.Value == true
			elseif instance and instance:IsA("IntValue") then
				local current = tonumber(instance.Value) or 0
				local target = resolveRequirement(def.req, player, current)
				if target then
					completed = current >= target
					progress = formatNumber(current) .. " / " .. formatNumber(target)
				else
					completed = current > 0
				end
			end
			if completed then
				categoryState.done += 1
				achievementDone += 1
			end
			achievementTotal += 1
			categoryState.items[#categoryState.items + 1] = {
				name = def.name,
				title = def.title,
				desc = def.desc,
				completed = completed,
				progress = progress,
			}
		end
		data.achievements[#data.achievements + 1] = categoryState
	end
	data.achievementsDone = achievementDone
	data.achievementsTotal = achievementTotal

	local settings = playerData:FindFirstChild("Settings")
	local customization = settings and settings:FindFirstChild("Customization")
	if customization then
		local hitsound = customization:FindFirstChild("HitsoundID")
		if hitsound then
			data.hitsoundId = tostring(hitsound.Value)
		end
		local killsound = customization:FindFirstChild("KillsoundID")
		if killsound then
			data.killsoundId = tostring(killsound.Value)
		end
		local hitsoundsEnabled = customization:FindFirstChild("HitsoundsEnabled")
		if hitsoundsEnabled then
			data.hitsoundsEnabled = hitsoundsEnabled.Value == true
		end
		local hitmarkersEnabled = customization:FindFirstChild("HitmarkersEnabled")
		if hitmarkersEnabled then
			data.hitmarkersEnabled = hitmarkersEnabled.Value == true
		end
		local accumulated = customization:FindFirstChild("AccumulatedHitmarkers")
		if accumulated then
			data.accumulatedHitmarkers = accumulated.Value == true
		end
	end
	local privacy = settings and settings:FindFirstChild("Privacy")
	if privacy then
		for _, value in ipairs(privacy:GetChildren()) do
			if value:IsA("BoolValue") then
				data.privacy[#data.privacy + 1] = { name = value.Name, value = value.Value }
			end
		end
	end

	local profile = playerData:FindFirstChild("Profile")
	for index = 1, 3 do
		local entry = profile and profile:FindFirstChild("Showcase" .. index)
		if entry then
			data.showcase[index] = tostring(entry.Value)
		end
	end
	local background = profile and profile:FindFirstChild("Background")
	if background then
		data.background = tostring(background.Value)
	end

	local misc = playerData:FindFirstChild("Misc")
	local lastSeen = misc and misc:FindFirstChild("LastSeenLog")
	if lastSeen then
		data.lastSeen = tostring(lastSeen.Value)
	end

	local onboarding = playerData:FindFirstChild("Onboarding")
	if onboarding then
		local firstSession = onboarding:FindFirstChild("FirstSessionTime")
		if firstSession and type(firstSession.Value) == "number" then
			data.firstSessionTime = firstSession.Value
		end
		local progress = onboarding:FindFirstChild("Progress")
		if progress and type(progress.Value) == "number" then
			data.onboardingProgress = progress.Value
		end
	end

	local contracts = playerData:FindFirstChild("Contracts")
	if contracts then
		data.contractStreak = readNumber(contracts, "Streak", 0)
		data.lastContractRoll = readNumber(contracts, "LastContractRoll", 0)
		local active = contracts:FindFirstChild("ActiveContract")
		if active then
			data.activeContract = tostring(active.Value)
		end
		local completed = contracts:FindFirstChild("CompletedContracts")
		if completed then
			data.completedContractsCount = #completed:GetChildren()
		end
	end

	local questsFolder = playerData:FindFirstChild("Quests")
	local questState = questsFolder and questsFolder:FindFirstChild("State")
	if questState and questState:IsA("StringValue") and questState.Value ~= "" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(questState.Value)
		end)
		if ok and type(decoded) == "table" and type(decoded.Quests) == "table" then
			for _, quest in ipairs(decoded.Quests) do
				if type(quest) == "table" then
					local objectives = {}
					if type(quest.Objectives) == "table" then
						for _, objective in ipairs(quest.Objectives) do
							if type(objective) == "table" then
								objectives[#objectives + 1] = {
									desc = tostring(objective.Description or ""),
									current = tonumber(objective.Current) or 0,
									target = tonumber(objective.Target) or 0,
									completed = objective.Completed == true,
								}
							end
						end
					end
					data.quests[#data.quests + 1] = {
						name = tostring(quest.DisplayName or quest.Name or "Quest"),
						category = tostring(quest.Category or ""),
						completed = quest.Completed == true,
						objectives = objectives,
					}
				end
			end
		end
	end

	local eventFolder = playerData:FindFirstChild("EventCurrency")
	if eventFolder then
		local mainNames = { Toys = true, Tickets = true, Gingerbread = true, Temperature = true }
		local hiddenNames = {
			ConvertTickets = true, ConvertCanes = true, JoinConverted = true, CaneRefund = true,
			CaneRefundSeen = true, CaneRefundCheck = true, CaneRefundHeld = true, GiftDoorDay = true,
			GiftDoorPicks = true, SnowmanClaimedAt = true, WeekSeen = true,
		}
		for _, folder in ipairs(eventFolder:GetChildren()) do
			local eventInfo = { name = folder.Name, values = {}, purchases = nil }
			for _, child in ipairs(folder:GetChildren()) do
				if child:IsA("NumberValue") and not hiddenNames[child.Name] then
					local value = tonumber(child.Value) or 0
					if mainNames[child.Name] or value ~= 0 then
						eventInfo.values[#eventInfo.values + 1] = { name = child.Name, value = value }
					end
				elseif child:IsA("StringValue") and child.Name == "Purchases" then
					local ok, decoded = pcall(function()
						return HttpService:JSONDecode(child.Value)
					end)
					if ok and type(decoded) == "table" then
						eventInfo.purchases = #decoded
					end
				end
			end
			table.sort(eventInfo.values, function(a, b)
				if mainNames[a.name] ~= mainNames[b.name] then
					return mainNames[a.name] == true
				end
				return a.name < b.name
			end)
			data.events[#data.events + 1] = eventInfo
		end
	end

	local favorites = playerData:FindFirstChild("Favorites")
	if favorites then
		for _, folder in ipairs(favorites:GetChildren()) do
			local key = folder.Name:lower()
			if data.favorites[key] then
				for _, child in ipairs(folder:GetChildren()) do
					if #child:GetChildren() == 0 then
						data.favorites[key][#data.favorites[key] + 1] = child.Name
					else
						for _, nested in ipairs(child:GetChildren()) do
							data.favorites[key][#data.favorites[key] + 1] = child.Name .. " / " .. nested.Name
						end
					end
				end
			end
		end
	end

	data.cheat = getCheatReport(player, data)
	return data
end

local function signatureOf(data)
	local parts = {
		data.loaded and 1 or 0,
		data.malice,
		data.goldenCandy,
		data.survivorWins,
		data.survivorLosses,
		data.objectivesCompleted,
		data.killerWins,
		data.killerLosses,
		data.kills,
		data.money,
		data.netWorth,
		data.rbxSpent,
		tostring(data.rawSpent),
		data.equippedSurvivor,
		data.equippedKiller,
		data.stickerPack,
		data.hitsoundId,
		data.killsoundId,
		tostring(data.hitsoundsEnabled),
		tostring(data.hitmarkersEnabled),
		data.lastSeen,
		tostring(data.firstSessionTime),
		data.contractStreak,
		data.completedContractsCount,
		data.activeContract,
		data.achievementsDone,
		data.achievementsTotal,
		#data.quests,
		#data.events,
		#data.extraStats,
		#data.hiddenFlags,
		data.cheat.verdict,
		data.cheat.score,
		#data.cheat.reasons,
	}
	for _, character in ipairs(data.survivors) do
		parts[#parts + 1] = table.concat({
			character.id, character.xp, character.equippedId, #character.ownedSkins, tostring(character.milestone),
		}, ":")
	end
	for _, character in ipairs(data.killers) do
		parts[#parts + 1] = table.concat({
			character.id, character.xp, character.equippedId, #character.ownedSkins, tostring(character.milestone),
		}, ":")
	end
	for _, entry in ipairs(data.privacy) do
		parts[#parts + 1] = entry.name .. "=" .. tostring(entry.value)
	end
	for index = 1, 3 do
		parts[#parts + 1] = data.showcase[index]
	end
	parts[#parts + 1] = data.background
	for _, category in ipairs(data.achievements) do
		parts[#parts + 1] = category.done
	end
	for _, reason in ipairs(data.cheat.reasons) do
		parts[#parts + 1] = reason
	end
	return table.concat(parts, "|")
end

local STAT_TITLES = {
	TimePlayed = "Time Played",
	KillerWins = "Killer Wins",
	SurvivorWins = "Survivor Wins",
	Kills = "Kills",
	ObjectivesCompleted = "Objectives Completed",
}

local function showcaseLabel(value)
	value = tostring(value or "")
	if value == "" or value == "None" then
		return "Empty"
	end
	local kind, name = string.match(value, "^(%a+):(.+)$")
	if kind == "Stat" then
		return "Stat: " .. (STAT_TITLES[name] or name)
	elseif kind == "Achievement" then
		return "Achievement: " .. (achievementTitles[name] or name)
	end
	return value
end

local function equippedBrief(entry, equippedId)
	if entry then
		return entry.displayName .. " (Lv. " .. entry.level .. ")"
	elseif equippedId and equippedId ~= "" then
		return equippedId
	end
	return "None"
end

local function rosterNames(list)
	local names = {}
	for _, c in ipairs(list) do
		names[#names + 1] = c.displayName .. " (Lv. " .. c.level .. ")"
	end
	return #names > 0 and table.concat(names, ", ") or "None"
end

local function buildTextReport(data)
	local lines = {}
	local function add(s)
		lines[#lines + 1] = s or ""
	end
	local function kv(key, value)
		add("  " .. padRight(key, 24) .. ": " .. tostring(value))
	end
	local function addCharacter(c)
		add("")
		add("  -- " .. c.displayName .. " " .. string.rep("-", math.max(4, 62 - #c.displayName)))
		kv("  Level", c.level)
		kv("  XP", formatNumber(c.xp) .. "/" .. formatNumber(c.nextTotal) .. "  (level progress: "
			.. formatNumber(c.curXp) .. "/" .. formatNumber(c.needXp) .. " to Lv. " .. (c.level + 1) .. ")")
		kv("  Equipped Skin", c.equippedName .. (c.equippedId ~= "" and (" [" .. c.equippedId .. "]") or ""))
		if #c.ownedSkins > 0 then
			local names = {}
			for _, skin in ipairs(c.ownedSkins) do
				names[#names + 1] = skin.name .. (skin.equipped and " (equipped)" or "")
			end
			kv("  Skins (" .. #c.ownedSkins .. "/" .. c.totalSkins .. ")", table.concat(names, ", "))
		else
			kv("  Skins (0/" .. c.totalSkins .. ")", "None")
		end
		if c.milestone ~= nil then
			kv("  Milestone Progress", formatNumber(c.milestone) .. " / 100")
		end
	end

	local SEP = string.rep("=", 80)
	local SUB = string.rep("-", 80)

	add(SEP)
	add("  FORSAKEN - PLAYER STATS REPORT")
	add(SEP)
	kv("Player", data.name)
	kv("Display Name", data.displayName)
	kv("User ID", data.userId)
	kv("Profile", "https://www.roblox.com/users/" .. data.userId .. "/profile")
	kv("Data Source", data.isLocal and "Local profile (full)" or "Replicated profile (public data)")
	kv("Exported At", nowString())
	if #data.hiddenFlags > 0 then
		kv("Hidden By Privacy", table.concat(data.hiddenFlags, ", "))
	end
	add("")

	add("  [ CHEAT CHECK ]")
	add("  " .. SUB)
	kv("Verdict", data.cheat.label)
	kv("Risk Score", formatNumber(data.cheat.score))
	if #data.cheat.reasons > 0 then
		for index, reason in ipairs(data.cheat.reasons) do
			kv(index == 1 and "Signs" or "", "- " .. reason)
		end
	else
		kv("Signs", "None")
	end
	kv("Method", "Client-side movement and profile analysis")
	add("")

	add("  [ GENERAL ]")
	add("  " .. SUB)
	kv("Time Played", formatDuration(data.timePlayed) .. "  (raw: " .. formatNumber(data.timePlayed) .. " sec)")
	kv("Malice", formatNumber(data.malice) .. "  (chance to become Killer)")
	kv("EXP Boost Time Left", formatDuration(data.expBoost))
	kv("Golden Candy Rounds", formatNumber(data.goldenCandy))
	kv("Equipped Survivor", equippedBrief(data.equippedSurvivorInfo, data.equippedSurvivor))
	kv("Equipped Killer", equippedBrief(data.equippedKillerInfo, data.equippedKiller))
	kv("First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown")
	kv("Last Seen (log)", data.lastSeen ~= "" and data.lastSeen or "Unknown")
	kv("Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown")
	kv("Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default")
	kv("Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None")
	kv("Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None")
	for _, st in ipairs(data.extraStats) do
		kv(st.folder .. " / " .. st.label, formatNumber(st.value) .. st.post)
	end
	add("")

	add("  [ SURVIVOR STATS ]")
	add("  " .. SUB)
	kv("Survivor Wins", formatNumber(data.survivorWins))
	kv("Survivor Losses", formatNumber(data.survivorLosses))
	kv("Win Rate", formatFloat(data.survivorWinRate, 1) .. "%  (" .. formatNumber(data.survivorMatches) .. " matches)")
	kv("Objectives Completed", formatNumber(data.objectivesCompleted))
	kv("Total Survivor Levels", formatNumber(data.totalSurvivorLevels))
	kv("Purchased Survivors (" .. #data.survivors .. ")", rosterNames(data.survivors))
	for _, c in ipairs(data.survivors) do
		addCharacter(c)
	end
	add("")

	add("  [ KILLER STATS ]")
	add("  " .. SUB)
	kv("Killer Wins", formatNumber(data.killerWins))
	kv("Killer Losses", formatNumber(data.killerLosses))
	kv("Win Rate", formatFloat(data.killerWinRate, 1) .. "%  (" .. formatNumber(data.killerMatches) .. " matches)")
	kv("Total Kills", formatNumber(data.kills))
	kv("Avg Kills / Match", formatFloat(data.avgKills, 2))
	kv("K/D (Kills / Losses)", formatFloat(data.kd, 2))
	kv("Total Killer Levels", formatNumber(data.totalKillerLevels))
	kv("Purchased Killers (" .. #data.killers .. ")", rosterNames(data.killers))
	for _, c in ipairs(data.killers) do
		addCharacter(c)
	end
	add("")

	add("  [ CURRENCY ]")
	add("  " .. SUB)
	kv("Money", "$" .. formatNumber(data.money))
	kv("Spent", "$" .. formatNumber(data.spent) .. (data.rawSpent == nil and "  (estimated: Net Worth - Money)" or ""))
	kv("Net Worth", "$" .. formatNumber(data.netWorth) .. "  (total money earned)")
	kv("Rbx Spent", formatNumber(data.rbxSpent) .. " R$")
	for _, ev in ipairs(data.events) do
		add("")
		add("  Event: " .. ev.name)
		for _, v in ipairs(ev.values) do
			kv("  " .. v.name, formatNumber(v.value))
		end
		if ev.purchases then
			kv("  Purchases", formatNumber(ev.purchases))
		end
	end
	add("")
	add("  Contracts:")
	kv("  Current Streak", formatNumber(data.contractStreak))
	kv("  Completed Contracts", formatNumber(data.completedContractsCount))
	kv("  Active Contract", data.activeContract ~= "" and data.activeContract or "None")
	add("")

	add("  [ MISC ]")
	add("  " .. SUB)
	kv("Hitsound ID", data.hitsoundId ~= "" and data.hitsoundId or "Not set")
	kv("Killsound ID", data.killsoundId ~= "" and data.killsoundId or "Not set")
	kv("Hitsounds Enabled", data.hitsoundsEnabled and "Yes" or "No")
	kv("Hitmarkers Enabled", data.hitmarkersEnabled and "Yes" or "No")
	kv("Accumulated Hitmarkers", data.accumulatedHitmarkers and "Yes" or "No")
	add("")
	add("  Achievements (" .. data.achievementsDone .. " / " .. data.achievementsTotal .. "):")
	for _, cat in ipairs(data.achievements) do
		add("    -- " .. cat.title .. " (" .. cat.done .. "/" .. #cat.items .. ") --")
		for _, item in ipairs(cat.items) do
			local status = item.completed and "[x]" or "[ ]"
			local extra = item.progress and (" (" .. item.progress .. ")") or ""
			add("    " .. status .. " " .. item.title .. " - " .. item.desc .. extra)
		end
	end
	add("")
	add("  Quests (" .. #data.quests .. "):")
	if #data.quests == 0 then
		add("    None")
	else
		for _, q in ipairs(data.quests) do
			add("    - " .. q.name .. (q.category ~= "" and (" [" .. q.category .. "]") or "") .. (q.completed and " (Completed)" or " (Active)"))
			for _, o in ipairs(q.objectives) do
				add("        * " .. o.desc .. ": " .. formatNumber(o.current) .. " / " .. formatNumber(o.target) .. (o.completed and " [done]" or ""))
			end
		end
	end
	add("")
	add("  Profile:")
	kv("  Showcase 1", showcaseLabel(data.showcase[1]))
	kv("  Showcase 2", showcaseLabel(data.showcase[2]))
	kv("  Showcase 3", showcaseLabel(data.showcase[3]))
	kv("  Background", data.background ~= "" and data.background or "Default")
	for _, p in ipairs(data.privacy) do
		kv("  Privacy: " .. p.name, p.value and "ON (hidden)" or "OFF")
	end
	add("")
	add("  Favorites:")
	kv("  Survivors", #data.favorites.survivors > 0 and table.concat(data.favorites.survivors, ", ") or "None")
	kv("  Killers", #data.favorites.killers > 0 and table.concat(data.favorites.killers, ", ") or "None")
	kv("  Skins", #data.favorites.skins > 0 and table.concat(data.favorites.skins, ", ") or "None")
	add("")
	add(SEP)
	add("  Generated by Forsaken Stats Viewer")
	add(SEP)
	return table.concat(lines, "\n")
end

local JSON_ARRAY_MT = {}

local function jsonList(t)
	return setmetatable(t or {}, JSON_ARRAY_MT)
end

local function jsonRound(value, digits)
	local factor = 10 ^ (digits or 2)
	return math.floor((tonumber(value) or 0) * factor + 0.5) / factor
end

local function jsonEncode(value, indent)
	indent = indent or ""
	local valueType = type(value)
	if valueType == "nil" then
		return "null"
	elseif valueType == "boolean" then
		return value and "true" or "false"
	elseif valueType == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return "null"
		end
		return tostring(value)
	elseif valueType == "string" then
		return HttpService:JSONEncode(value)
	elseif valueType ~= "table" then
		return HttpService:JSONEncode(tostring(value))
	end

	local isArray = getmetatable(value) == JSON_ARRAY_MT
	local count = #value
	local keyCount = 0
	for key in pairs(value) do
		keyCount += 1
		if type(key) ~= "number" or key < 1 or key > count or key % 1 ~= 0 then
			isArray = false
		end
	end
	if count > 0 and keyCount == count then
		isArray = true
	end

	if isArray then
		if count == 0 then
			return "[]"
		end
		local parts = {}
		local childIndent = indent .. "  "
		for index = 1, count do
			parts[index] = childIndent .. jsonEncode(value[index], childIndent)
		end
		return "[\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "]"
	end

	if keyCount == 0 then
		return "{}"
	end
	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = tostring(key)
	end
	table.sort(keys)
	local parts = {}
	local childIndent = indent .. "  "
	for _, key in ipairs(keys) do
		parts[#parts + 1] = childIndent .. HttpService:JSONEncode(key) .. ": " .. jsonEncode(value[key], childIndent)
	end
	return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

local function buildJsonReport(data)
	local stats = data.player:FindFirstChild("Stats")
	local extraStats = jsonList()
	for _, st in ipairs(data.extraStats) do
		extraStats[#extraStats + 1] = {
			folder = st.folder,
			label = st.label,
			value = st.value,
			unit = st.post,
		}
	end

	local hiddenFlags = jsonList()
	for _, flag in ipairs(data.hiddenFlags) do
		hiddenFlags[#hiddenFlags + 1] = flag
	end
	local emotes = jsonList()
	for _, value in ipairs(data.equippedEmotes) do
		emotes[#emotes + 1] = value
	end
	local emoteStickers = jsonList()
	for _, value in ipairs(data.emoteStickers) do
		emoteStickers[#emoteStickers + 1] = value
	end

	local function encodeRoster(list)
		local output = jsonList()
		for _, c in ipairs(list) do
			local skins = jsonList()
			for _, skin in ipairs(c.ownedSkins) do
				skins[#skins + 1] = { id = skin.id, name = skin.name, equipped = skin.equipped }
			end
			output[#output + 1] = {
				id = c.id,
				name = c.displayName,
				class = c.class or "",
				level = c.level,
				xp = c.xp,
				nextLevelTotal = c.nextTotal,
				levelProgress = {
					current = c.curXp,
					needed = c.needXp,
					nextLevel = c.level + 1,
				},
				equippedSkin = { id = c.equippedId, name = c.equippedName },
				skinsOwned = skins,
				skinsOwnedCount = #c.ownedSkins,
				skinsTotal = c.totalSkins,
				milestone = c.milestone,
			}
		end
		return output
	end

	local cheatSigns = jsonList()
	for _, reason in ipairs(data.cheat.reasons) do
		cheatSigns[#cheatSigns + 1] = reason
	end

	local events = jsonList()
	for _, ev in ipairs(data.events) do
		local values = jsonList()
		for _, v in ipairs(ev.values) do
			values[#values + 1] = { name = v.name, value = v.value }
		end
		events[#events + 1] = { name = ev.name, values = values, purchases = ev.purchases }
	end

	local achievements = jsonList()
	for _, cat in ipairs(data.achievements) do
		local items = jsonList()
		for _, item in ipairs(cat.items) do
			items[#items + 1] = {
				name = item.name,
				title = item.title,
				description = item.desc,
				completed = item.completed,
				progress = item.progress or "",
			}
		end
		achievements[#achievements + 1] = {
			name = cat.name,
			title = cat.title,
			completed = cat.done,
			total = #cat.items,
			items = items,
		}
	end

	local quests = jsonList()
	for _, q in ipairs(data.quests) do
		local objectives = jsonList()
		for _, o in ipairs(q.objectives) do
			objectives[#objectives + 1] = {
				description = o.desc,
				current = o.current,
				target = o.target,
				completed = o.completed,
			}
		end
		quests[#quests + 1] = {
			name = q.name,
			category = q.category,
			completed = q.completed,
			objectives = objectives,
		}
	end

	local privacy = jsonList()
	for _, p in ipairs(data.privacy) do
		privacy[#privacy + 1] = { name = p.name, hidden = p.value }
	end

	local favorites = {}
	for _, key in ipairs({ "skins", "survivors", "killers" }) do
		local target = jsonList()
		for _, value in ipairs(data.favorites[key]) do
			target[#target + 1] = value
		end
		favorites[key] = target
	end

	local payload = {
		player = {
			name = data.name,
			displayName = data.displayName,
			userId = data.userId,
			profile = "https://www.roblox.com/users/" .. data.userId .. "/profile",
			isLocalPlayer = data.isLocal,
			dataSource = data.isLocal and "local_profile" or "replicated_profile",
		},
		exportedAt = nowString(),
		cheatDetection = {
			verdict = data.cheat.verdict,
			label = data.cheat.label,
			score = data.cheat.score,
			signs = cheatSigns,
			method = "client_side_movement_and_profile_analysis",
		},
		general = {
			timePlayedSeconds = data.timePlayed,
			timePlayed = formatDuration(data.timePlayed),
			malice = data.malice,
			expBoostSeconds = data.expBoost,
			expBoost = formatDuration(data.expBoost),
			goldenCandyRounds = data.goldenCandy,
			equippedSurvivor = data.equippedSurvivor,
			equippedKiller = data.equippedKiller,
			firstSession = data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown",
			lastSeen = data.lastSeen ~= "" and data.lastSeen or "Unknown",
			onboardingProgressPercent = data.onboardingProgress,
			stickerPack = data.stickerPack ~= "" and data.stickerPack or "Default",
			equippedEmotes = emotes,
			emoteStickers = emoteStickers,
			hiddenByPrivacy = hiddenFlags,
			additionalStats = extraStats,
		},
		survivorStats = {
			wins = data.survivorWins,
			losses = data.survivorLosses,
			matches = data.survivorMatches,
			winRatePercent = jsonRound(data.survivorWinRate, 1),
			objectivesCompleted = data.objectivesCompleted,
			totalLevels = data.totalSurvivorLevels,
			purchasedCount = #data.survivors,
			purchased = encodeRoster(data.survivors),
		},
		killerStats = {
			wins = data.killerWins,
			losses = data.killerLosses,
			matches = data.killerMatches,
			winRatePercent = jsonRound(data.killerWinRate, 1),
			totalKills = data.kills,
			averageKillsPerMatch = jsonRound(data.avgKills, 2),
			kdr = jsonRound(data.kd, 2),
			totalLevels = data.totalKillerLevels,
			purchasedCount = #data.killers,
			purchased = encodeRoster(data.killers),
		},
		summary = {
			totalMatches = data.totalMatches,
			totalWins = data.totalWins,
			overallWinRatePercent = jsonRound(data.overallWinRate, 1),
		},
		currency = {
			money = data.money,
			spent = data.spent,
			spentEstimated = data.rawSpent == nil,
			netWorth = data.netWorth,
			rbxSpent = data.rbxSpent,
			events = events,
		},
		contracts = {
			currentStreak = data.contractStreak,
			completed = data.completedContractsCount,
			active = data.activeContract,
			lastRoll = data.lastContractRoll,
		},
		misc = {
			hitsoundId = data.hitsoundId,
			killsoundId = data.killsoundId,
			hitsoundsEnabled = data.hitsoundsEnabled,
			hitmarkersEnabled = data.hitmarkersEnabled,
			accumulatedHitmarkers = data.accumulatedHitmarkers,
			achievementsCompleted = data.achievementsDone,
			achievementsTotal = data.achievementsTotal,
			achievements = achievements,
			quests = quests,
		},
		profile = {
			showcase = jsonList({
				showcaseLabel(data.showcase[1]),
				showcaseLabel(data.showcase[2]),
				showcaseLabel(data.showcase[3]),
			}),
			background = data.background ~= "" and data.background or "Default",
			privacy = privacy,
			favorites = favorites,
		},
	}
	return jsonEncode(payload) .. "\n"
end

local function csvCell(value)
	local text = tostring(value == nil and "" or value)
	if text:find('[,"\r\n]') then
		return '"' .. text:gsub('"', '""') .. '"'
	end
	return text
end

local function buildCsvReport(data)
	local rows = {}
	local function row(...)
		local count = select("#", ...)
		local cells = {}
		for index = 1, count do
			local value = select(index, ...)
			if value ~= nil then
				cells[#cells + 1] = csvCell(value)
			else
				cells[#cells + 1] = ""
			end
		end
		rows[#rows + 1] = table.concat(cells, ",")
	end

	row("Section", "Category", "Name", "Stat", "Value", "Extra")
	row("Player", "", "", "Player", data.name, data.displayName)
	row("Player", "", "", "User ID", data.userId, "https://www.roblox.com/users/" .. data.userId .. "/profile")
	row("Player", "", "", "Data Source", data.isLocal and "Local profile (full)" or "Replicated profile (public data)", "")
	row("Player", "", "", "Exported At", nowString(), "")

	row("Cheat Check", "", "", "Verdict", data.cheat.label, "score " .. formatNumber(data.cheat.score))
	for index, reason in ipairs(data.cheat.reasons) do
		row("Cheat Check", "", "", "Sign " .. index, reason, "")
	end

	row("General", "", "", "Time Played", formatDuration(data.timePlayed), formatNumber(data.timePlayed) .. " sec")
	row("General", "", "", "Malice", formatStat(data.malice), "chance to become Killer")
	row("General", "", "", "EXP Boost Time Left", formatDuration(data.expBoost), formatNumber(data.expBoost) .. " sec")
	row("General", "", "", "Golden Candy Rounds", formatNumber(data.goldenCandy), "")
	row("General", "", "", "Equipped Survivor", equippedBrief(data.equippedSurvivorInfo, data.equippedSurvivor), "")
	row("General", "", "", "Equipped Killer", equippedBrief(data.equippedKillerInfo, data.equippedKiller), "")
	row("General", "", "", "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown", "")
	row("General", "", "", "Last Seen", data.lastSeen ~= "" and data.lastSeen or "Unknown", "")
	row("General", "", "", "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown", "")
	row("General", "", "", "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default", "")
	row("General", "", "", "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None", "")
	row("General", "", "", "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None", "")
	for _, st in ipairs(data.extraStats) do
		row("General", st.folder, "", st.label, formatNumber(st.value) .. st.post, "")
	end

	row("Survivor Stats", "", "", "Survivor Wins", formatNumber(data.survivorWins), "")
	row("Survivor Stats", "", "", "Survivor Losses", formatNumber(data.survivorLosses), "")
	row("Survivor Stats", "", "", "Win Rate", formatFloat(data.survivorWinRate, 1) .. "%", formatNumber(data.survivorMatches) .. " matches")
	row("Survivor Stats", "", "", "Objectives Completed", formatNumber(data.objectivesCompleted), "")
	row("Survivor Stats", "", "", "Total Survivor Levels", formatNumber(data.totalSurvivorLevels), "")
	row("Survivor Stats", "", "", "Purchased Survivors", #data.survivors, rosterNames(data.survivors))

	row("Killer Stats", "", "", "Killer Wins", formatNumber(data.killerWins), "")
	row("Killer Stats", "", "", "Killer Losses", formatNumber(data.killerLosses), "")
	row("Killer Stats", "", "", "Win Rate", formatFloat(data.killerWinRate, 1) .. "%", formatNumber(data.killerMatches) .. " matches")
	row("Killer Stats", "", "", "Total Kills", formatNumber(data.kills), "")
	row("Killer Stats", "", "", "Avg Kills / Match", formatFloat(data.avgKills, 2), "")
	row("Killer Stats", "", "", "K/D", formatFloat(data.kd, 2), "")
	row("Killer Stats", "", "", "Total Killer Levels", formatNumber(data.totalKillerLevels), "")
	row("Killer Stats", "", "", "Purchased Killers", #data.killers, rosterNames(data.killers))

	local function addRosterRows(section, list)
		for _, c in ipairs(list) do
			local skinNames = {}
			for _, skin in ipairs(c.ownedSkins) do
				skinNames[#skinNames + 1] = skin.name .. (skin.equipped and " (equipped)" or "")
			end
			local category = c.displayName
			row(section, category, c.id, "Level", c.level, c.class or "")
			row(section, category, c.id, "XP", formatNumber(c.xp) .. "/" .. formatNumber(c.nextTotal),
				formatNumber(c.curXp) .. "/" .. formatNumber(c.needXp) .. " to Lv. " .. (c.level + 1))
			row(section, category, c.id, "Equipped Skin", c.equippedName, c.equippedId)
			row(section, category, c.id, "Skins Owned", #c.ownedSkins .. "/" .. c.totalSkins,
				#skinNames > 0 and table.concat(skinNames, ", ") or "None")
			if c.milestone ~= nil then
				row(section, category, c.id, "Milestone", formatNumber(c.milestone) .. "/100", "")
			end
		end
	end
	addRosterRows("Survivors", data.survivors)
	addRosterRows("Killers", data.killers)

	row("Currency", "", "", "Money", "$" .. formatNumber(data.money), "")
	row("Currency", "", "", "Spent", "$" .. formatNumber(data.spent), data.rawSpent == nil and "estimated: Net Worth - Money" or "")
	row("Currency", "", "", "Net Worth", "$" .. formatNumber(data.netWorth), "total money earned")
	row("Currency", "", "", "Rbx Spent", formatNumber(data.rbxSpent) .. " R$", "")
	for _, ev in ipairs(data.events) do
		for _, v in ipairs(ev.values) do
			row("Currency", "Event: " .. ev.name, "", v.name, formatNumber(v.value), "")
		end
		if ev.purchases then
			row("Currency", "Event: " .. ev.name, "", "Purchases", formatNumber(ev.purchases), "")
		end
	end
	row("Contracts", "", "", "Current Streak", formatNumber(data.contractStreak), "")
	row("Contracts", "", "", "Completed Contracts", formatNumber(data.completedContractsCount), "")
	row("Contracts", "", "", "Active Contract", data.activeContract ~= "" and data.activeContract or "None", "")

	row("Misc", "", "", "Hitsound ID", data.hitsoundId ~= "" and data.hitsoundId or "Not set", "")
	row("Misc", "", "", "Killsound ID", data.killsoundId ~= "" and data.killsoundId or "Not set", "")
	row("Misc", "", "", "Hitsounds Enabled", data.hitsoundsEnabled and "Yes" or "No", "")
	row("Misc", "", "", "Hitmarkers Enabled", data.hitmarkersEnabled and "Yes" or "No", "")
	row("Misc", "", "", "Accumulated Hitmarkers", data.accumulatedHitmarkers and "Yes" or "No", "")
	row("Misc", "", "", "Achievements", data.achievementsDone .. "/" .. data.achievementsTotal, "")
	for _, cat in ipairs(data.achievements) do
		for _, item in ipairs(cat.items) do
			row("Achievements", cat.title, item.title, item.completed and "Completed" or "Incomplete", item.progress or "", item.desc)
		end
	end
	for _, q in ipairs(data.quests) do
		row("Quests", q.category ~= "" and q.category or "Quest", q.name, q.completed and "Completed" or "Active", "", "")
		for _, o in ipairs(q.objectives) do
			row("Quests", q.name, o.desc, o.completed and "Completed" or "In Progress",
				formatNumber(o.current) .. "/" .. formatNumber(o.target), "")
		end
	end
	row("Profile", "", "", "Showcase 1", showcaseLabel(data.showcase[1]), "")
	row("Profile", "", "", "Showcase 2", showcaseLabel(data.showcase[2]), "")
	row("Profile", "", "", "Showcase 3", showcaseLabel(data.showcase[3]), "")
	row("Profile", "", "", "Background", data.background ~= "" and data.background or "Default", "")
	for _, p in ipairs(data.privacy) do
		row("Privacy", "", "", p.name, p.value and "ON (hidden)" or "OFF", "")
	end
	row("Favorites", "", "", "Survivors", #data.favorites.survivors > 0 and table.concat(data.favorites.survivors, ", ") or "None", "")
	row("Favorites", "", "", "Killers", #data.favorites.killers > 0 and table.concat(data.favorites.killers, ", ") or "None", "")
	row("Favorites", "", "", "Skins", #data.favorites.skins > 0 and table.concat(data.favorites.skins, ", ") or "None", "")
	return table.concat(rows, "\r\n") .. "\r\n"
end

local function mdCell(value)
	local text = tostring(value == nil and "" or value)
	text = text:gsub("\r?\n", " ")
	text = text:gsub("|", "\\|")
	return text
end

local function buildMarkdownReport(data)
	local lines = {}
	local function add(s)
		lines[#lines + 1] = s or ""
	end
	local function tableBlock(headers, rows)
		add("| " .. table.concat(headers, " | ") .. " |")
		local separators = {}
		for index = 1, #headers do
			separators[index] = index == #headers and "---:" or "---"
		end
		add("| " .. table.concat(separators, " | ") .. " |")
		for _, cells in ipairs(rows) do
			local escaped = {}
			for index = 1, #headers do
				escaped[index] = mdCell(cells[index])
			end
			add("| " .. table.concat(escaped, " | ") .. " |")
		end
		add("")
	end

	add("# Forsaken - Player Stats: " .. data.displayName)
	add("")
	add("- **Player:** " .. data.name .. " (`" .. data.userId .. "`)")
	add("- **Profile:** https://www.roblox.com/users/" .. data.userId .. "/profile")
	add("- **Data source:** " .. (data.isLocal and "Local profile (full)" or "Replicated profile (public data)"))
	add("- **Exported at:** " .. nowString())
	if #data.hiddenFlags > 0 then
		add("- **Hidden by privacy:** " .. table.concat(data.hiddenFlags, ", "))
	end
	add("")

	add("## Cheat Check")
	add("")
	add("**Verdict:** " .. data.cheat.label .. "  ")
	add("**Risk score:** " .. formatNumber(data.cheat.score) .. "  ")
	add("**Method:** Client-side movement and profile analysis")
	add("")
	if #data.cheat.reasons > 0 then
		for _, reason in ipairs(data.cheat.reasons) do
			add("- " .. reason)
		end
	else
		add("No speed, flight, teleport, noclip or stat anomalies observed.")
	end
	add("")

	add("## General")
	add("")
	tableBlock({ "Stat", "Value" }, {
		{ "Time Played", formatDuration(data.timePlayed) .. " (" .. formatNumber(data.timePlayed) .. " sec)" },
		{ "Malice", formatStat(data.malice) },
		{ "EXP Boost Time Left", formatDuration(data.expBoost) },
		{ "Golden Candy Rounds", formatNumber(data.goldenCandy) },
		{ "Equipped Survivor", equippedBrief(data.equippedSurvivorInfo, data.equippedSurvivor) },
		{ "Equipped Killer", equippedBrief(data.equippedKillerInfo, data.equippedKiller) },
		{ "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown" },
		{ "Last Seen", data.lastSeen ~= "" and data.lastSeen or "Unknown" },
		{ "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown" },
		{ "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default" },
		{ "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None" },
		{ "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None" },
	})
	if #data.extraStats > 0 then
		local extraRows = {}
		for _, st in ipairs(data.extraStats) do
			extraRows[#extraRows + 1] = { st.folder .. " / " .. st.label, formatNumber(st.value) .. st.post }
		end
		tableBlock({ "Additional Stat", "Value" }, extraRows)
	end

	add("## Survivor Stats")
	add("")
	tableBlock({ "Stat", "Value" }, {
		{ "Survivor Wins", formatNumber(data.survivorWins) },
		{ "Survivor Losses", formatNumber(data.survivorLosses) },
		{ "Win Rate", formatFloat(data.survivorWinRate, 1) .. "% (" .. formatNumber(data.survivorMatches) .. " matches)" },
		{ "Objectives Completed", formatNumber(data.objectivesCompleted) },
		{ "Owned Survivors", #data.survivors },
		{ "Total Survivor Levels", formatNumber(data.totalSurvivorLevels) },
	})
	local function addCharacterTable(list)
		local rows = {}
		for _, c in ipairs(list) do
			local skinNames = {}
			for _, skin in ipairs(c.ownedSkins) do
				skinNames[#skinNames + 1] = skin.name .. (skin.equipped and " (equipped)" or "")
			end
			rows[#rows + 1] = {
				c.displayName,
				c.level,
				formatNumber(c.xp) .. "/" .. formatNumber(c.nextTotal),
				formatNumber(c.curXp) .. "/" .. formatNumber(c.needXp) .. " to Lv. " .. (c.level + 1),
				c.equippedName,
				#c.ownedSkins .. "/" .. c.totalSkins .. (#skinNames > 0 and (": " .. table.concat(skinNames, ", ")) or ""),
				c.milestone ~= nil and (formatNumber(c.milestone) .. "/100") or "-",
			}
		end
		tableBlock({ "Character", "Level", "XP", "Level Progress", "Equipped Skin", "Skins", "Milestone" }, rows)
	end
	add("### Purchased Survivors (" .. #data.survivors .. ")")
	add("")
	if #data.survivors > 0 then
		addCharacterTable(data.survivors)
	else
		add("None")
		add("")
	end

	add("## Killer Stats")
	add("")
	tableBlock({ "Stat", "Value" }, {
		{ "Killer Wins", formatNumber(data.killerWins) },
		{ "Killer Losses", formatNumber(data.killerLosses) },
		{ "Win Rate", formatFloat(data.killerWinRate, 1) .. "% (" .. formatNumber(data.killerMatches) .. " matches)" },
		{ "Total Kills", formatNumber(data.kills) },
		{ "Avg Kills / Match", formatFloat(data.avgKills, 2) },
		{ "K/D (Kills / Losses)", formatFloat(data.kd, 2) },
		{ "Owned Killers", #data.killers },
		{ "Total Killer Levels", formatNumber(data.totalKillerLevels) },
	})
	add("### Purchased Killers (" .. #data.killers .. ")")
	add("")
	if #data.killers > 0 then
		addCharacterTable(data.killers)
	else
		add("None")
		add("")
	end

	add("## Currency")
	add("")
	tableBlock({ "Stat", "Value" }, {
		{ "Money", "$" .. formatNumber(data.money) },
		{ "Spent", "$" .. formatNumber(data.spent) .. (data.rawSpent == nil and " (estimated: Net Worth - Money)" or "") },
		{ "Net Worth", "$" .. formatNumber(data.netWorth) .. " (total money earned)" },
		{ "Rbx Spent", formatNumber(data.rbxSpent) .. " R$" },
	})
	for _, ev in ipairs(data.events) do
		add("### Event: " .. ev.name)
		add("")
		local rows = {}
		for _, v in ipairs(ev.values) do
			rows[#rows + 1] = { v.name, formatNumber(v.value) }
		end
		if ev.purchases then
			rows[#rows + 1] = { "Purchases", formatNumber(ev.purchases) }
		end
		tableBlock({ "Stat", "Value" }, rows)
	end
	add("### Contracts")
	add("")
	tableBlock({ "Stat", "Value" }, {
		{ "Current Streak", formatNumber(data.contractStreak) },
		{ "Completed Contracts", formatNumber(data.completedContractsCount) },
		{ "Active Contract", data.activeContract ~= "" and data.activeContract or "None" },
	})

	add("## Misc")
	add("")
	tableBlock({ "Setting", "Value" }, {
		{ "Hitsound ID", data.hitsoundId ~= "" and data.hitsoundId or "Not set" },
		{ "Killsound ID", data.killsoundId ~= "" and data.killsoundId or "Not set" },
		{ "Hitsounds Enabled", data.hitsoundsEnabled and "Yes" or "No" },
		{ "Hitmarkers Enabled", data.hitmarkersEnabled and "Yes" or "No" },
		{ "Accumulated Hitmarkers", data.accumulatedHitmarkers and "Yes" or "No" },
	})
	add("### Achievements (" .. data.achievementsDone .. "/" .. data.achievementsTotal .. ")")
	add("")
	for _, cat in ipairs(data.achievements) do
		add("#### " .. cat.title .. " (" .. cat.done .. "/" .. #cat.items .. ")")
		add("")
		for _, item in ipairs(cat.items) do
			local mark = item.completed and "x" or " "
			local extra = item.progress and (" (" .. item.progress .. ")") or ""
			add("- [" .. mark .. "] **" .. item.title .. "** - " .. item.desc .. extra)
		end
		add("")
	end
	add("### Quests (" .. #data.quests .. ")")
	add("")
	if #data.quests == 0 then
		add("None")
		add("")
	else
		for _, q in ipairs(data.quests) do
			add("- **" .. q.name .. "**" .. (q.category ~= "" and (" [" .. q.category .. "]") or "") .. (q.completed and " - Completed" or " - Active"))
			for _, o in ipairs(q.objectives) do
				add("  - " .. o.desc .. ": " .. formatNumber(o.current) .. "/" .. formatNumber(o.target) .. (o.completed and " (done)" or ""))
			end
		end
		add("")
	end
	add("### Profile")
	add("")
	tableBlock({ "Setting", "Value" }, {
		{ "Showcase 1", showcaseLabel(data.showcase[1]) },
		{ "Showcase 2", showcaseLabel(data.showcase[2]) },
		{ "Showcase 3", showcaseLabel(data.showcase[3]) },
		{ "Background", data.background ~= "" and data.background or "Default" },
	})
	if #data.privacy > 0 then
		local rows = {}
		for _, p in ipairs(data.privacy) do
			rows[#rows + 1] = { p.name, p.value and "ON (hidden)" or "OFF" }
		end
		tableBlock({ "Privacy", "Value" }, rows)
	end
	add("### Favorites")
	add("")
	add("- **Survivors:** " .. (#data.favorites.survivors > 0 and table.concat(data.favorites.survivors, ", ") or "None"))
	add("- **Killers:** " .. (#data.favorites.killers > 0 and table.concat(data.favorites.killers, ", ") or "None"))
	add("- **Skins:** " .. (#data.favorites.skins > 0 and table.concat(data.favorites.skins, ", ") or "None"))
	add("")
	add("---")
	add("")
	add("*Generated by Forsaken Stats Viewer*")
	return table.concat(lines, "\n") .. "\n"
end

local SAVE_FORMATS = {
	{ id = "txt", label = "TXT", menu = "TXT  ·  plain text", ext = "txt", builder = buildTextReport },
	{ id = "json", label = "JSON", menu = "JSON  ·  structured data", ext = "json", builder = buildJsonReport },
	{ id = "csv", label = "CSV", menu = "CSV  ·  spreadsheet table", ext = "csv", builder = buildCsvReport },
	{ id = "md", label = "MD", menu = "MD  ·  Markdown report", ext = "md", builder = buildMarkdownReport },
}

local function getSaveFormat(id)
	for _, format in ipairs(SAVE_FORMATS) do
		if format.id == id then
			return format
		end
	end
	return SAVE_FORMATS[1]
end

local function buildReport(data, formatId)
	local format = getSaveFormat(formatId or "txt")
	return format.builder(data)
end

--================================= UI STATE =================================
local WIN_W, WIN_H = 940, 610
local W = 664        -- usable width inside the content scroll frame
local COL2 = 326
local COL3 = 213
local ITEM_H, ITEM_GAP = 52, 6

local state = {
    selectedUserId = LocalPlayer.UserId,
    tab = "General",
    search = "",
    visible = true,
    data = nil,
    signature = "",
    format = "txt",
}

local cursorY = 0
local scr = {}
local toastToken = 0

local function getSelectedPlayer()
    local p = Players:GetPlayerByUserId(state.selectedUserId)
    if p and p.Parent then return p end
    state.selectedUserId = LocalPlayer.UserId
    return LocalPlayer
end

--================================= WINDOW ===================================
local guiParent
do
    local ok, hui = pcall(function() return gethui and gethui() end)
    guiParent = (ok and hui) or game:GetService("CoreGui")
end

local screenGui = make("ScreenGui", {
    Name = "ForsakenStatsUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
screenGui.Parent = guiParent
scr.gui = screenGui

local root = make("Frame", {
    Name = "Window",
    Size = UDim2.fromOffset(WIN_W, WIN_H),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
})
root.Parent = screenGui
scr.root = root
corner(root, 16)
stroke(root, C.border, 1.5)

local uiScale = make("UIScale", { Scale = 1 }, { Parent = root })
scr.uiScale = uiScale

local FAB_SIZE = IS_TOUCH and 56 or 48
local fabInset = 0
pcall(function()
    local inset = GuiService:GetGuiInset()
    if inset then
        fabInset = inset.Y or 0
    end
end)
local fab = make("TextButton", {
    Name = "ToggleButton",
    Size = UDim2.fromOffset(FAB_SIZE, FAB_SIZE),
    Position = UDim2.fromOffset(14, fabInset + (IS_TOUCH and 10 or 8)),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "",
    Active = true,
    ClipsDescendants = false,
    ZIndex = 20,
}, { Parent = screenGui })
corner(fab, FAB_SIZE / 2)
stroke(fab, C.accent, 1.5)
local fabIcon = make("ImageLabel", {
    Name = "GameIcon",
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.fromOffset(FAB_SIZE - 8, FAB_SIZE - 8),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    Image = GAME_ICON,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 21,
}, { Parent = fab })
corner(fabIcon, (FAB_SIZE - 8) / 2)
scr.fab = fab
scr.fabIcon = fabIcon

-- subtle top glow
local glow = make("Frame", {
    Size = UDim2.new(1, 0, 0, 70),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 1,
}, { Parent = root })
gradient(glow, Color3.fromRGB(122, 30, 40), C.bg, 90, { 0.1, 1 })

--================================= HEADER ===================================
local HEADER_H = 56
local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, HEADER_H),
    BackgroundTransparency = 1,
    ZIndex = 5,
}, { Parent = root })
scr.header = header

local logo = make("Frame", {
    Name = "Logo",
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.fromOffset(16, 13),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 6,
}, { Parent = header })
corner(logo, 8)
stroke(logo, C.border, 1)
make("ImageLabel", {
    Name = "GameIcon",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = GAME_ICON,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 7,
}, { Parent = logo })

label({
    Position = UDim2.fromOffset(56, 10),
    Size = UDim2.fromOffset(220, 22),
    Text = "FORSAKEN",
    Font = Enum.Font.GothamBlack,
    TextSize = 19,
    TextColor3 = C.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 6,
    Parent = header,
})
label({
    Position = UDim2.fromOffset(57, 31),
    Size = UDim2.fromOffset(260, 14),
    Text = "PLAYER STATS VIEWER",
    Font = FONT_M,
    TextSize = 10,
    TextColor3 = C.sub,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 6,
    Parent = header,
})

local function headerButton(text, width, style, order)
    local bgNormal, bgHover, textColor
    if style == "accent" then
        bgNormal, bgHover, textColor = C.accent, Color3.fromRGB(245, 82, 74), C.text
    elseif style == "danger" then
        bgNormal, bgHover, textColor = Color3.fromRGB(58, 26, 34), Color3.fromRGB(92, 36, 48), C.text
    else
        bgNormal, bgHover, textColor = C.card, C.cardHi, C.text
    end
    local btn = make("TextButton", {
        Name = text,
        Size = UDim2.fromOffset(width, 32),
        Position = UDim2.new(1, -(16 + order * 0), 0, 12),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = bgNormal,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = textColor,
        ZIndex = 6,
    }, { Parent = header })
    corner(btn, 8)
    if style ~= "accent" then stroke(btn, C.border, 1) end
    hoverColor(btn, bgNormal, bgHover)
    return btn
end

local btnClose = headerButton("X", 32, "danger", 0)
btnClose.Name = "CloseButton"
btnClose.Position = UDim2.new(1, -16, 0, 12)
local btnRefresh = headerButton("REFRESH", 78, "normal", 0)
btnRefresh.Name = "RefreshButton"
btnRefresh.Position = UDim2.new(1, -56, 0, 12)
local btnCopy = headerButton("COPY", 62, "normal", 0)
btnCopy.Name = "CopyButton"
btnCopy.Position = UDim2.new(1, -142, 0, 12)
local btnSave = headerButton("SAVE TXT", 90, "accent", 0)
btnSave.Name = "SaveButton"
btnSave.Position = UDim2.new(1, -212, 0, 12)
local btnFormat = headerButton("FORMAT: TXT", 104, "normal", 0)
btnFormat.Name = "FormatButton"
btnFormat.Position = UDim2.new(1, -310, 0, 12)
scr.btnSave, scr.btnCopy, scr.btnRefresh, scr.btnClose, scr.btnFormat = btnSave, btnCopy, btnRefresh, btnClose, btnFormat

local formatMenu = make("Frame", {
    Name = "FormatMenu",
    Position = UDim2.new(1, -310, 0, 50),
    AnchorPoint = Vector2.new(1, 0),
    Size = UDim2.fromOffset(196, 12 + #SAVE_FORMATS * 34),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 70,
}, { Parent = root })
corner(formatMenu, 12)
stroke(formatMenu, C.accent, 1.2)
local formatButtons = {}
for index, format in ipairs(SAVE_FORMATS) do
    local item = make("TextButton", {
        Name = "Format_" .. format.id,
        Position = UDim2.fromOffset(6, 6 + (index - 1) * 34),
        Size = UDim2.fromOffset(184, 30),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = format.menu,
        Font = FONT_M,
        TextSize = 12,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 71,
    }, { Parent = formatMenu })
    corner(item, 8)
    pad(item, 0, 4, 0, 12)
    formatButtons[format.id] = item
    track(item.MouseButton1Click:Connect(function()
        state.format = format.id
        formatMenu.Visible = false
        updateFormatControls()
        scr.showToast("Save format set to " .. format.label, C.green, 2)
    end))
end
scr.formatMenu = formatMenu

function updateFormatControls()
    local active = getSaveFormat(state.format)
    btnFormat.Text = "FORMAT: " .. active.label
    btnSave.Text = "SAVE " .. active.label
    for id, item in pairs(formatButtons) do
        local selected = id == active.id
        item.BackgroundColor3 = selected and C.accentDim or C.card
        item.TextColor3 = selected and C.text or C.sub
    end
end
updateFormatControls()

-- window dragging
do
    local dragging, dragStart, startPos = false, nil, nil
    track(header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = root.Position
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if conn then conn:Disconnect() end
                end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local scale = math.max(0.1, uiScale.Scale)
            local delta = (input.Position - dragStart) / scale
            root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

--================================= BODY =====================================
local body = make("Frame", {
    Name = "Body",
    Position = UDim2.new(0, 0, 0, HEADER_H),
    Size = UDim2.new(1, 0, 1, -HEADER_H),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, { Parent = root })

-- --------------------------------- Sidebar --------------------------------
local SIDEBAR_W = 232
local sidebar = make("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, SIDEBAR_W, 1, 0),
    BackgroundColor3 = C.bg2,
    BorderSizePixel = 0,
    ZIndex = 2,
}, { Parent = body })
make("Frame", {
    Size = UDim2.new(0, 1, 1, 0),
    Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = C.border,
    BorderSizePixel = 0,
    ZIndex = 3,
}, { Parent = sidebar })

local searchBox = make("TextBox", {
    Name = "Search",
    Position = UDim2.fromOffset(14, 12),
    Size = UDim2.fromOffset(204, 32),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    PlaceholderText = "Search player...",
    PlaceholderColor3 = C.dim,
    Text = "",
    Font = FONT_M,
    TextSize = 12,
    TextColor3 = C.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
}, { Parent = sidebar })
corner(searchBox, 8)
stroke(searchBox, C.border, 1)
pad(searchBox, 0, 10, 0, 12)
scr.searchBox = searchBox

local playerList = make("ScrollingFrame", {
    Name = "PlayerList",
    Position = UDim2.fromOffset(10, 54),
    Size = UDim2.new(0, 212, 1, -62),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.None,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollingEnabled = true,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = C.border,
    ElasticBehavior = Enum.ElasticBehavior.Never,
    ZIndex = 4,
}, { Parent = sidebar })
scr.playerList = playerList

local content = make("Frame", {
    Name = "Content",
    Position = UDim2.new(0, SIDEBAR_W, 0, 0),
    Size = UDim2.new(1, -SIDEBAR_W, 1, 0),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, { Parent = body })
scr.content = content

-- --------------------------------- Player header ---------------------------
local playerCard = make("Frame", {
    Name = "PlayerHeader",
    Position = UDim2.fromOffset(16, 12),
    Size = UDim2.fromOffset(676, 88),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ZIndex = 3,
}, { Parent = content })
corner(playerCard, 12)
stroke(playerCard, C.border, 1)

local avatarRing = make("Frame", {
    Size = UDim2.fromOffset(68, 68),
    Position = UDim2.fromOffset(12, 10),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 4,
}, { Parent = playerCard })
corner(avatarRing, 34)
gradient(avatarRing, C.accent, Color3.fromRGB(110, 40, 150), 45)
local avatarImg = make("ImageLabel", {
    Size = UDim2.fromOffset(62, 62),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    Image = "",
    ZIndex = 5,
}, { Parent = avatarRing })
corner(avatarImg, 31)
scr.avatarImg = avatarImg

local nameLbl = label({
    Position = UDim2.fromOffset(92, 10),
    Size = UDim2.fromOffset(220, 24),
    Text = "",
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    TextColor3 = C.text,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4,
    Parent = playerCard,
})
local userLbl = label({
    Position = UDim2.fromOffset(92, 36),
    Size = UDim2.fromOffset(220, 16),
    Text = "",
    Font = FONT_M,
    TextSize = 11,
    TextColor3 = C.sub,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4,
    Parent = playerCard,
})
local sourceLbl = label({
    Position = UDim2.fromOffset(92, 57),
    Size = UDim2.fromOffset(220, 14),
    Text = "",
    Font = FONT_R,
    TextSize = 10,
    TextColor3 = C.dim,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4,
    Parent = playerCard,
})
scr.nameLbl, scr.userLbl, scr.sourceLbl = nameLbl, userLbl, sourceLbl

local function miniBlock(parent, x, w, caption)
    local f = make("Frame", {
        Position = UDim2.fromOffset(x, 14),
        Size = UDim2.fromOffset(w, 60),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, { Parent = parent })
    corner(f, 10)
    stroke(f, C.border, 1)
    label({
        Position = UDim2.fromOffset(0, 9),
        Size = UDim2.new(1, 0, 0, 12),
        Text = caption,
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        ZIndex = 5,
        Parent = f,
    })
    local value = label({
        Position = UDim2.fromOffset(4, 26),
        Size = UDim2.new(1, -8, 0, 22),
        Text = "-",
        Font = FONT_B,
        TextSize = 14,
        TextColor3 = C.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
        Parent = f,
    })
    return value
end

scr.statPlaytime = miniBlock(playerCard, 314, 166, "PLAYTIME")
scr.statWins = miniBlock(playerCard, 488, 84, "WINS")
scr.statKills = miniBlock(playerCard, 580, 84, "KILLS")

-- --------------------------------- Tabs ------------------------------------
local TABS = {
    { id = "General", label = "General" },
    { id = "Survivors", label = "Survivors" },
    { id = "Killers", label = "Killers" },
    { id = "Currency", label = "Currency" },
    { id = "Misc", label = "Misc" },
}
scr.tabButtons = {}
for i, tabDef in ipairs(TABS) do
    local btn = make("TextButton", {
        Name = "Tab_" .. tabDef.id,
        Position = UDim2.fromOffset(16 + (i - 1) * 136, 108),
        Size = UDim2.fromOffset(128, 34),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = tabDef.label,
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = C.sub,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, { Parent = content })
    corner(btn, 9)
    local st = stroke(btn, C.border, 1)
    scr.tabButtons[tabDef.id] = { btn = btn, stroke = st, id = tabDef.id }
    track(btn.MouseButton1Click:Connect(function()
        if state.tab ~= tabDef.id then
            state.tab = tabDef.id
            formatMenu.Visible = false
            refreshUI(true)
        end
    end))
end

-- --------------------------------- Scroll ----------------------------------
local scroll = make("ScrollingFrame", {
    Name = "ContentScroll",
    Position = UDim2.fromOffset(16, 150),
    Size = UDim2.new(1, -32, 1, -160),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.None,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ScrollingEnabled = true,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = C.border,
    ElasticBehavior = Enum.ElasticBehavior.Never,
    ZIndex = 3,
}, { Parent = content })
scr.scroll = scroll

-- --------------------------------- Toast -----------------------------------
local toast = make("Frame", {
    Name = "Toast",
    Position = UDim2.new(0.5, 0, 1, -18),
    AnchorPoint = Vector2.new(0.5, 1),
    Size = UDim2.fromOffset(360, 38),
    BackgroundColor3 = C.cardHi,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 60,
}, { Parent = root })
corner(toast, 10)
local toastStroke = stroke(toast, C.accent, 1.5)
local toastLbl = label({
    Size = UDim2.new(1, -24, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    Text = "",
    Font = FONT_M,
    TextSize = 12,
    TextColor3 = C.text,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 61,
    Parent = toast,
})
scr.toast = toast
local function showToast(text, color, duration)
    toastToken += 1
    local myToken = toastToken
    local textW = TextService:GetTextSize(text, 12, FONT_M, Vector2.new(600, 100)).X
    toast.Size = UDim2.fromOffset(math.clamp(math.ceil(textW) + 40, 180, 640), 38)
    toastLbl.Text = text
    toastStroke.Color = color or C.accent
    toast.Visible = true
    task.delay(duration or 3, function()
        if toastToken == myToken and toast and toast.Parent then
            toast.Visible = false
        end
    end)
end
scr.showToast = showToast

--================================= RENDER HELPERS ===========================
local function escRich(s)
    s = tostring(s)
    s = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
    return s
end

local function clearContent()
    for _, c in ipairs(scroll:GetChildren()) do
        if c:IsA("GuiObject") then c:Destroy() end
    end
    cursorY = 0
end

local function finishContent()
    scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(cursorY + 14, 10))
end

local function addSection(title, subtitle)
    cursorY += 6
    label({
        Position = UDim2.fromOffset(2, cursorY),
        Size = UDim2.fromOffset(W - 210, 20),
        Text = string.upper(title),
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = C.accent2,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = scroll,
    })
    if subtitle then
        label({
            Position = UDim2.fromOffset(W - 240, cursorY + 2),
            Size = UDim2.fromOffset(236, 16),
            Text = subtitle,
            Font = FONT_M,
            TextSize = 11,
            TextColor3 = C.sub,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = scroll,
        })
    end
    make("Frame", {
        Position = UDim2.fromOffset(0, cursorY + 24),
        Size = UDim2.fromOffset(W, 1),
        BackgroundColor3 = C.border,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    cursorY += 32
end

local function addNote(text)
    label({
        Position = UDim2.fromOffset(2, cursorY),
        Size = UDim2.fromOffset(W - 4, 30),
        Text = text,
        Font = FONT_R,
        TextSize = 11,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        Parent = scroll,
    })
    cursorY += 36
end

local function addEmptyCard(text)
    local card = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, 52),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(card, 10)
    stroke(card, C.border, 1)
    label({
        Size = UDim2.fromScale(1, 1),
        Text = text,
        Font = FONT_M,
        TextSize = 12,
        TextColor3 = C.dim,
        Parent = card,
    })
    cursorY += 62
end

local function addStatCards(items, cols)
    cols = cols or 2
    local cardH, gap = 72, 12
    local colW = cols == 3 and COL3 or COL2
    local rows = math.ceil(#items / cols)
    for i, item in ipairs(items) do
        local col = (i - 1) % cols
        local row = (i - 1) // cols
        local x = col * (colW + gap)
        local y = cursorY + row * (cardH + gap)
        local card = make("Frame", {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(colW, cardH),
            BackgroundColor3 = C.card,
            BorderSizePixel = 0,
            Parent = scroll,
        })
        corner(card, 10)
        stroke(card, C.border, 1)
        if item.accent then
            local bar = make("Frame", {
                Position = UDim2.fromOffset(0, 12),
                Size = UDim2.fromOffset(3, cardH - 24),
                BackgroundColor3 = item.accent,
                BorderSizePixel = 0,
                Parent = card,
            })
            corner(bar, 2)
        end
        label({
            Position = UDim2.fromOffset(12, 9),
            Size = UDim2.fromOffset(colW - 24, 12),
            Text = string.upper(item.label or ""),
            Font = FONT_B,
            TextSize = 9,
            TextColor3 = C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        label({
            Position = UDim2.fromOffset(12, 22),
            Size = UDim2.fromOffset(colW - 24, 24),
            Text = tostring(item.value),
            Font = FONT_B,
            TextSize = item.small and 13 or 17,
            TextColor3 = item.color or C.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        if item.sub then
            label({
                Position = UDim2.fromOffset(12, 47),
                Size = UDim2.fromOffset(colW - 24, 13),
                Text = item.sub,
                Font = FONT_R,
                TextSize = 10,
                TextColor3 = C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = card,
            })
        end
        if item.progress ~= nil then
            local barW = colW - 24
            local barBg = make("Frame", {
                Position = UDim2.fromOffset(12, 62),
                Size = UDim2.fromOffset(barW, 4),
                BackgroundColor3 = C.chip,
                BorderSizePixel = 0,
                Parent = card,
            })
            corner(barBg, 2)
            local fillW = math.floor(barW * math.clamp(item.progress, 0, 1))
            if fillW > 0 then
                local fill = make("Frame", {
                    Size = UDim2.fromOffset(math.max(2, fillW), 4),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    Parent = barBg,
                })
                corner(fill, 2)
                gradient(fill, item.progressColor or C.accent2, item.progressColor2 or C.accent, 0)
            end
        end
    end
    cursorY += rows * cardH + math.max(0, rows - 1) * gap + 12
end

local function addInfoCard(rows)
    local padX = 14
    local rowH = 26
    local h = 12 + #rows * rowH + 4
    local card = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, h),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(card, 10)
    stroke(card, C.border, 1)
    for i, row in ipairs(rows) do
        local y = 8 + (i - 1) * rowH
        label({
            Position = UDim2.fromOffset(padX, y),
            Size = UDim2.new(0.5, -padX, 0, rowH),
            Text = tostring(row[1]),
            Font = FONT_M,
            TextSize = 12,
            TextColor3 = C.sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        label({
            Position = UDim2.new(0.5, 0, 0, y),
            Size = UDim2.new(0.5, -padX, 0, rowH),
            Text = tostring(row[2]),
            Font = FONT_B,
            TextSize = 12,
            TextColor3 = row[3] or C.text,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        if i < #rows then
            local line = make("Frame", {
                Position = UDim2.fromOffset(padX, y + rowH - 1),
                Size = UDim2.fromOffset(W - padX * 2, 1),
                BackgroundColor3 = C.border,
                BackgroundTransparency = 0.55,
                BorderSizePixel = 0,
                Parent = card,
            })
            line.Name = "Sep"
        end
    end
    cursorY += h + 12
end

local function measureText(text, size, font)
    local ok, v = pcall(function()
        return TextService:GetTextSize(text, size, font or FONT_M, Vector2.new(2000, 100))
    end)
    if ok and v then return v.X end
    return #text * size * 0.58
end

-- items: array of { text = string, highlight = bool }
local function addChipsBlock(items, emptyText)
    if #items == 0 then
        addEmptyCard(emptyText or "None")
        return
    end
    local startY = cursorY
    local chipH, gapX, gapY = 24, 6, 6
    local x, y = 0, 0
    for _, item in ipairs(items) do
        local text = item.text
        local w = math.ceil(measureText(text, 11, FONT_M)) + 18
        if x > 0 and x + w > W - 4 then
            x = 0
            y += chipH + gapY
        end
        local chip = make("Frame", {
            Position = UDim2.fromOffset(x, startY + y),
            Size = UDim2.fromOffset(w, chipH),
            BackgroundColor3 = item.highlight and C.accentDim or C.chip,
            BorderSizePixel = 0,
            Parent = scroll,
        })
        corner(chip, 7)
        if item.highlight then
            stroke(chip, C.accent, 1.2)
        end
        label({
            Size = UDim2.fromScale(1, 1),
            Text = text,
            Font = FONT_M,
            TextSize = 11,
            TextColor3 = item.highlight and C.text or C.text,
            Parent = chip,
        })
        x += w + gapX
    end
    cursorY = startY + y + chipH + 12
end

local function formatStat(n)
    n = tonumber(n) or 0
    if n == math.floor(n) then return formatNumber(n) end
    return formatFloat(n, 1)
end

local function toImageUri(v)
    if type(v) == "number" then
        return "rbxassetid://" .. tostring(math.floor(v))
    elseif type(v) == "string" and v ~= "" then
        if v:match("^%d+$") then return "rbxassetid://" .. v end
        if v:match("^rbxassetid://") or v:match("^rbxthumb://") or v:match("^https?://") or v:match("^rbxasset://") then
            return v
        end
    end
    return nil
end

local CHIP_H, CHIP_GAP_X, CHIP_GAP_Y = 24, 6, 6

-- Lays out chips in wrapping rows; returns positions, totalHeight
local function layoutChips(items, maxWidth)
    local pos, x, y = {}, 0, 0
    for _, item in ipairs(items) do
        local w = math.ceil(measureText(item.text, 11, FONT_M)) + 20
        if w > maxWidth then w = maxWidth end
        if x > 0 and x + w > maxWidth then
            x = 0
            y += CHIP_H + CHIP_GAP_Y
        end
        pos[#pos + 1] = { x = x, y = y, w = w, item = item }
        x += w + CHIP_GAP_X
    end
    if #items == 0 then return pos, 0 end
    return pos, y + CHIP_H
end

local function drawChip(parent, item, x, y, w, h)
    local chip = make("Frame", {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = item.highlight and C.accentDim or C.chip,
        BorderSizePixel = 0,
        Parent = parent,
    })
    corner(chip, 7)
    if item.highlight then
        stroke(chip, C.accent, 1.2)
    end
    label({
        Size = UDim2.fromScale(1, 1),
        Text = item.text,
        Font = FONT_M,
        TextSize = 11,
        TextColor3 = item.highlight and Color3.fromRGB(255, 226, 214) or C.text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = chip,
    })
    return chip
end

local function renderCharacterCard(c, kind)
    local isSurvivor = kind == "Survivor"
    local accent = isSurvivor and C.green or C.accent
    local cardW = W
    local padX = 14
    local availW = cardW - padX * 2

    local skinChips = {}
    local hasEquippedChip = false
    for _, s in ipairs(c.ownedSkins) do
        skinChips[#skinChips + 1] = { text = s.name .. (s.equipped and "  ★ Equipped" or ""), highlight = s.equipped }
        if s.equipped then hasEquippedChip = true end
    end
    if c.equippedId ~= "" and not hasEquippedChip then
        table.insert(skinChips, 1, { text = c.equippedName .. "  ★ Equipped", highlight = true })
    end
    local positions, chipsH = layoutChips(skinChips, availW - 4)

    local chipsStartY = 150
    local skinsAreaH = chipsH > 0 and chipsH or 18
    local cardH = chipsStartY + skinsAreaH + 14

    local card = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(cardW, cardH),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(card, 12)
    stroke(card, C.border, 1)
    -- left accent strip
    local strip = make("Frame", {
        Position = UDim2.fromOffset(0, 12),
        Size = UDim2.fromOffset(3, 44),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(strip, 2)

    -- avatar
    local avBg = make("Frame", {
        Position = UDim2.fromOffset(padX, 10),
        Size = UDim2.fromOffset(44, 44),
        BackgroundColor3 = C.chip,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(avBg, 22)
    stroke(avBg, accent, 1.2, 0.35)
    local initial = (c.displayName ~= "" and c.displayName:sub(1, 1) or "?"):upper()
    label({
        Size = UDim2.fromScale(1, 1),
        Text = initial,
        Font = Enum.Font.GothamBlack,
        TextSize = 18,
        TextColor3 = C.text,
        Parent = avBg,
    })
    local avUri = toImageUri(c.render)
    if avUri then
        local img = make("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = avUri,
            ScaleType = Enum.ScaleType.Crop,
            Parent = avBg,
        })
        corner(img, 22)
    end

    -- name + subtitle
    label({
        Position = UDim2.fromOffset(padX + 54, 9),
        Size = UDim2.fromOffset(availW - 54 - 96, 20),
        Text = c.displayName,
        Font = FONT_B,
        TextSize = 16,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    local subText = "Level " .. c.level .. "  ·  " .. kind
    if c.milestone ~= nil then
        subText ..= "  ·  Milestone " .. formatNumber(c.milestone) .. "/100"
    elseif c.class then
        subText ..= "  ·  " .. c.class
    end
    label({
        Position = UDim2.fromOffset(padX + 54, 30),
        Size = UDim2.fromOffset(availW - 54 - 96, 15),
        Text = subText,
        Font = FONT_M,
        TextSize = 11,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    -- level badge
    local badge = make("Frame", {
        Position = UDim2.new(1, -(padX), 0, 13),
        AnchorPoint = Vector2.new(1, 0),
        Size = UDim2.fromOffset(84, 28),
        BackgroundColor3 = isSurvivor and Color3.fromRGB(24, 52, 38) or Color3.fromRGB(64, 26, 34),
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(badge, 8)
    stroke(badge, accent, 1, 0.4)
    label({
        Size = UDim2.fromScale(1, 1),
        Text = "LV  " .. c.level,
        Font = Enum.Font.GothamBlack,
        TextSize = 13,
        TextColor3 = accent,
        Parent = badge,
    })

    -- XP progress bar
    local barY = 66
    local barBg = make("Frame", {
        Position = UDim2.fromOffset(padX, barY),
        Size = UDim2.fromOffset(availW, 6),
        BackgroundColor3 = C.chip,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(barBg, 3)
    local ratio = c.needXp > 0 and math.clamp(c.curXp / c.needXp, 0, 1) or 0
    local fillW = math.floor(availW * ratio)
    if fillW > 0 then
        local fill = make("Frame", {
            Size = UDim2.fromOffset(math.max(3, fillW), 6),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = barBg,
        })
        corner(fill, 3)
        gradient(fill, accent, C.accent2, 0)
    end
    label({
        Position = UDim2.fromOffset(padX, barY + 10),
        Size = UDim2.fromOffset(availW * 0.55, 14),
        Text = formatNumber(c.curXp) .. "/" .. formatNumber(c.needXp) .. " XP to Level " .. (c.level + 1),
        Font = FONT_M,
        TextSize = 11,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    label({
        Position = UDim2.new(1, -padX, 0, barY + 10),
        Size = UDim2.fromOffset(availW * 0.45, 14),
        AnchorPoint = Vector2.new(1, 0),
        Text = formatNumber(c.xp) .. "/" .. formatNumber(c.nextTotal) .. " total XP",
        Font = FONT_M,
        TextSize = 11,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })

    -- divider
    make("Frame", {
        Position = UDim2.fromOffset(padX, 98),
        Size = UDim2.fromOffset(availW, 1),
        BackgroundColor3 = C.border,
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
        Parent = card,
    })

    -- equipped skin line
    label({
        Position = UDim2.fromOffset(padX, 105),
        Size = UDim2.fromOffset(120, 16),
        Text = "EQUIPPED SKIN",
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = card,
    })
    local equippedText = c.equippedName .. (c.equippedId ~= "" and ("  [" .. c.equippedId .. "]") or "  [default]")
    label({
        Position = UDim2.new(1, -padX, 0, 104),
        Size = UDim2.fromOffset(availW - 110, 18),
        AnchorPoint = Vector2.new(1, 0),
        Text = equippedText,
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = c.equippedId ~= "" and C.accent2 or C.text,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })

    -- all skins caption
    label({
        Position = UDim2.fromOffset(padX, 129),
        Size = UDim2.fromOffset(availW, 14),
        Text = "SKINS  ·  " .. #c.ownedSkins .. " OWNED  /  " .. c.totalSkins .. " IN CATALOG",
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })

    if #positions > 0 then
        for _, p in ipairs(positions) do
            drawChip(card, p.item, padX + p.x, chipsStartY + p.y, p.w, CHIP_H)
        end
    else
        label({
            Position = UDim2.fromOffset(padX, chipsStartY),
            Size = UDim2.fromOffset(availW, 16),
            Text = "No skins owned for this character yet",
            Font = FONT_R,
            TextSize = 11,
            TextColor3 = C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
    end

    cursorY += cardH + 10
end

local function addCheatSection(data)
    local cheat = data.cheat
    local color = C.green
    local summary = "Movement and profile statistics look normal"
    if cheat.verdict == "suspicious" then
        color = C.gold
        summary = "Minor anomalies found - could be lag or a character ability"
    elseif cheat.verdict == "cheating" then
        color = C.red
        summary = "Multiple anomalies consistent with exploiting"
    end
    local reasons = cheat.reasons or {}
    local lineCount = math.max(1, #reasons)
    local cardH = 68 + lineCount * 20
    local card = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, cardH),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(card, 10)
    stroke(card, color, 1.2)
    local bar = make("Frame", {
        Position = UDim2.fromOffset(0, 12),
        Size = UDim2.fromOffset(3, cardH - 24),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(bar, 2)
    label({
        Position = UDim2.fromOffset(14, 9),
        Size = UDim2.fromOffset(300, 12),
        Text = "VERDICT",
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = card,
    })
    label({
        Position = UDim2.fromOffset(14, 22),
        Size = UDim2.fromOffset(440, 24),
        Text = cheat.label,
        Font = FONT_B,
        TextSize = 17,
        TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    label({
        Position = UDim2.new(1, -14, 0, 12),
        Size = UDim2.fromOffset(150, 24),
        AnchorPoint = Vector2.new(1, 0),
        Text = "Risk score " .. formatNumber(cheat.score),
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = card,
    })
    label({
        Position = UDim2.fromOffset(14, 45),
        Size = UDim2.fromOffset(W - 28, 14),
        Text = summary,
        Font = FONT_R,
        TextSize = 10,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    if #reasons == 0 then
        label({
            Position = UDim2.fromOffset(14, 66),
            Size = UDim2.fromOffset(W - 28, 16),
            Text = "No speed, flight, teleport, noclip or stat anomalies observed",
            Font = FONT_R,
            TextSize = 11,
            TextColor3 = C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
    else
        for index, reason in ipairs(reasons) do
            label({
                Position = UDim2.fromOffset(14, 64 + (index - 1) * 20),
                Size = UDim2.fromOffset(W - 28, 16),
                Text = "•  " .. tostring(reason),
                Font = FONT_M,
                TextSize = 11,
                TextColor3 = color,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = card,
            })
        end
    end
    cursorY += cardH + 8
end

local function renderGeneral(data)
    if not data.loaded then
        addEmptyCard("Profile data is not available for this player")
    end
    if #data.hiddenFlags > 0 then
        addNote("Some values are hidden by this player's privacy settings (" .. table.concat(data.hiddenFlags, ", ") .. ").")
    end

    addSection("Cheat Detection", "Client-side movement and profile analysis")
    addCheatSection(data)

    addSection("Overview", data.isLocal and "Your profile" or "Replicated profile")
    addStatCards({
        {
            label = "Time Played",
            value = formatDuration(data.timePlayed),
            sub = formatNumber(data.timePlayed) .. " seconds (raw)",
            accent = C.blue,
            color = C.blue,
            small = #formatDuration(data.timePlayed) > 18,
        },
        {
            label = "Malice (KillerChance)",
            value = formatStat(data.malice),
            sub = "Chance weight to become the Killer",
            accent = C.accent,
            color = C.accent2,
        },
        {
            label = "Equipped Survivor",
            value = equippedBrief(data.equippedSurvivorInfo, data.equippedSurvivor),
            sub = data.equippedSurvivorInfo and ("XP " .. formatNumber(data.equippedSurvivorInfo.xp)) or "Not selected",
            accent = C.green,
            color = C.green,
            small = true,
        },
        {
            label = "Equipped Killer",
            value = equippedBrief(data.equippedKillerInfo, data.equippedKiller),
            sub = data.equippedKillerInfo and ("XP " .. formatNumber(data.equippedKillerInfo.xp)) or "Not selected",
            accent = C.accent,
            color = C.accent2,
            small = true,
        },
    }, 2)

    addSection("Progression", "Derived from wins & losses")
    addStatCards({
        {
            label = "Total Matches",
            value = formatNumber(data.totalMatches),
            sub = formatNumber(data.survivorMatches) .. " survivor  ·  " .. formatNumber(data.killerMatches) .. " killer",
            accent = C.purple,
        },
        {
            label = "Overall Win Rate",
            value = formatFloat(data.overallWinRate, 1) .. "%",
            sub = formatNumber(data.totalWins) .. " total wins",
            accent = C.gold,
            color = C.gold,
            progress = data.overallWinRate / 100,
            progressColor = C.gold,
            progressColor2 = C.accent2,
        },
        {
            label = "Survivor Win Rate",
            value = formatFloat(data.survivorWinRate, 1) .. "%",
            sub = formatNumber(data.survivorWins) .. "W / " .. formatNumber(data.survivorLosses) .. "L",
            accent = C.green,
            color = C.green,
            progress = data.survivorWinRate / 100,
            progressColor = C.green,
            progressColor2 = C.blue,
        },
        {
            label = "Killer Win Rate",
            value = formatFloat(data.killerWinRate, 1) .. "%",
            sub = formatNumber(data.killerWins) .. "W / " .. formatNumber(data.killerLosses) .. "L",
            accent = C.accent,
            color = C.accent2,
            progress = data.killerWinRate / 100,
            progressColor = C.accent2,
            progressColor2 = C.accent,
        },
    }, 2)

    addSection("Session & Profile")
    local rows = {
        { "EXP Boost Time Left", formatDuration(data.expBoost) .. "  (" .. formatNumber(data.expBoost) .. "s)" },
        { "Golden Candy Rounds", formatNumber(data.goldenCandy) },
        { "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown" },
        { "Last Seen (log)", data.lastSeen ~= "" and data.lastSeen or "Unknown" },
        { "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown" },
        { "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default" },
        { "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None" },
        { "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None" },
        { "Achievements", formatNumber(data.achievementsDone) .. " / " .. formatNumber(data.achievementsTotal) },
        { "Owned Survivors", #data.survivors .. "  ·  " .. formatNumber(data.totalSurvivorLevels) .. " total levels" },
        { "Owned Killers", #data.killers .. "  ·  " .. formatNumber(data.totalKillerLevels) .. " total levels" },
    }
    addInfoCard(rows)

    if #data.extraStats > 0 then
        addSection("Additional Stats", "Auto-detected from PlayerData")
        local cards = {}
        for _, st in ipairs(data.extraStats) do
            cards[#cards + 1] = {
                label = st.folder .. " · " .. st.label,
                value = formatNumber(st.value) .. st.post,
                accent = C.blue,
            }
        end
        addStatCards(cards, 2)
    end
end

local function renderSurvivors(data)
    addSection("Survivor Stats", formatNumber(data.survivorMatches) .. " matches")
    addStatCards({
        {
            label = "Survivor Wins",
            value = formatNumber(data.survivorWins),
            sub = "Escaped alive",
            accent = C.green,
            color = C.green,
        },
        {
            label = "Survivor Losses",
            value = formatNumber(data.survivorLosses),
            sub = "Died in a round",
            accent = C.red,
            color = C.red,
        },
        {
            label = "Survivor Win Rate",
            value = formatFloat(data.survivorWinRate, 1) .. "%",
            sub = formatNumber(data.survivorWins) .. "W / " .. formatNumber(data.survivorLosses) .. "L",
            accent = C.blue,
            color = C.blue,
            progress = data.survivorWinRate / 100,
            progressColor = C.blue,
            progressColor2 = C.green,
        },
        {
            label = "Objectives Completed",
            value = formatNumber(data.objectivesCompleted),
            sub = "Gens, heals, rescues and more",
            accent = C.gold,
            color = C.gold,
        },
        {
            label = "Owned Survivors",
            value = formatNumber(#data.survivors),
            sub = "Purchased roster",
            accent = C.purple,
            color = C.purple,
        },
        {
            label = "Total Survivor Levels",
            value = formatNumber(data.totalSurvivorLevels),
            sub = #data.survivors > 0 and (formatFloat(data.totalSurvivorLevels / #data.survivors, 1) .. " average level") or "No survivors",
            accent = C.green,
            color = C.green,
        },
    }, 2)

    addSection("Survivor Roster", #data.survivors .. " owned  ·  sorted by XP")
    if #data.survivors == 0 then
        addEmptyCard("No survivors owned yet")
    else
        for _, c in ipairs(data.survivors) do
            renderCharacterCard(c, "Survivor")
        end
    end
end

local function renderKillers(data)
    addSection("Killer Stats", formatNumber(data.killerMatches) .. " matches")
    addStatCards({
        {
            label = "Killer Wins",
            value = formatNumber(data.killerWins),
            sub = "Killed all survivors",
            accent = C.accent,
            color = C.accent2,
        },
        {
            label = "Killer Losses",
            value = formatNumber(data.killerLosses),
            sub = "Survivors escaped",
            accent = C.red,
            color = C.red,
        },
        {
            label = "Killer Win Rate",
            value = formatFloat(data.killerWinRate, 1) .. "%",
            sub = formatNumber(data.killerWins) .. "W / " .. formatNumber(data.killerLosses) .. "L",
            accent = C.blue,
            color = C.blue,
            progress = data.killerWinRate / 100,
            progressColor = C.blue,
            progressColor2 = C.accent,
        },
        {
            label = "Total Kills",
            value = formatNumber(data.kills),
            sub = "Survivors eliminated",
            accent = C.gold,
            color = C.gold,
        },
        {
            label = "Avg Kills / Match",
            value = formatFloat(data.avgKills, 2),
            sub = "Per killer round played",
            accent = C.purple,
            color = C.purple,
        },
        {
            label = "K/D (Kills / Losses)",
            value = formatFloat(data.kd, 2),
            sub = formatNumber(data.kills) .. " kills / " .. formatNumber(math.max(1, data.killerLosses)) .. " losses",
            accent = C.green,
            color = C.green,
        },
        {
            label = "Owned Killers",
            value = formatNumber(#data.killers),
            sub = "Purchased roster",
            accent = C.accent,
            color = C.accent2,
        },
        {
            label = "Total Killer Levels",
            value = formatNumber(data.totalKillerLevels),
            sub = #data.killers > 0 and (formatFloat(data.totalKillerLevels / #data.killers, 1) .. " average level") or "No killers",
            accent = C.orange or C.accent2,
            color = C.accent2,
        },
    }, 2)

    addSection("Killer Roster", #data.killers .. " owned  ·  sorted by XP")
    if #data.killers == 0 then
        addEmptyCard("No killers owned yet")
    else
        for _, c in ipairs(data.killers) do
            renderCharacterCard(c, "Killer")
        end
    end
end

local function renderCurrency(data)
    addSection("Currency", "Money, spending & net worth")
    addStatCards({
        {
            label = "Money",
            value = "$" .. formatNumber(data.money),
            sub = "Current balance",
            accent = C.gold,
            color = C.gold,
        },
        {
            label = data.rawSpent ~= nil and "Spent" or "Spent (estimated)",
            value = "$" .. formatNumber(data.spent),
            sub = data.rawSpent ~= nil and "Total money spent" or "Net Worth minus current Money",
            accent = C.accent,
            color = C.accent2,
        },
        {
            label = "Net Worth",
            value = "$" .. formatNumber(data.netWorth),
            sub = "Total money earned over the lifetime",
            accent = C.green,
            color = C.green,
        },
        {
            label = "Rbx Spent",
            value = formatNumber(data.rbxSpent) .. " R$",
            sub = "Robux spent in the game",
            accent = C.blue,
            color = C.blue,
        },
    }, 2)

    if data.rawSpent == nil then
        addNote("Spent is not stored as a separate value in PlayerData, so it is estimated as Net Worth - Money (Net Worth grows with every money gain).")
    end

    addSection("Contracts")
    addInfoCard({
        { "Current Streak", formatNumber(data.contractStreak) },
        { "Completed Contracts", formatNumber(data.completedContractsCount) },
        { "Active Contract", data.activeContract ~= "" and data.activeContract or "None" },
        { "Last Contract Roll", data.lastContractRoll > 0 and formatDate(data.lastContractRoll) or "Never" },
    })

    if #data.events > 0 then
        addSection("Event Currency", #data.events .. " event(s)")
        for _, ev in ipairs(data.events) do
            local rows = {}
            for _, v in ipairs(ev.values) do
                rows[#rows + 1] = { v.name, formatNumber(v.value) }
            end
            if ev.purchases then
                rows[#rows + 1] = { "Purchases", formatNumber(ev.purchases) }
            end
            if #rows > 0 then
                local card = make("Frame", {
                    Position = UDim2.fromOffset(0, cursorY),
                    Size = UDim2.fromOffset(W, 46 + #rows * 26 + 8),
                    BackgroundColor3 = C.card,
                    BorderSizePixel = 0,
                    Parent = scroll,
                })
                corner(card, 10)
                stroke(card, C.border, 1)
                local titleBar = make("Frame", {
                    Position = UDim2.fromOffset(14, 10),
                    Size = UDim2.fromOffset(3, 14),
                    BackgroundColor3 = C.purple,
                    BorderSizePixel = 0,
                    Parent = card,
                })
                corner(titleBar, 2)
                label({
                    Position = UDim2.fromOffset(24, 8),
                    Size = UDim2.fromOffset(W - 40, 18),
                    Text = ev.name,
                    Font = FONT_B,
                    TextSize = 13,
                    TextColor3 = C.purple,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = card,
                })
                for i, r in ipairs(rows) do
                    local y = 34 + (i - 1) * 26
                    label({
                        Position = UDim2.fromOffset(14, y),
                        Size = UDim2.new(0.5, -14, 0, 24),
                        Text = tostring(r[1]),
                        Font = FONT_M,
                        TextSize = 12,
                        TextColor3 = C.sub,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Parent = card,
                    })
                    label({
                        Position = UDim2.new(0.5, 0, 0, y),
                        Size = UDim2.new(0.5, -14, 0, 24),
                        Text = tostring(r[2]),
                        Font = FONT_B,
                        TextSize = 12,
                        TextColor3 = C.text,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Parent = card,
                    })
                end
                cursorY += 46 + #rows * 26 + 8 + 10
            end
        end
    end
end

local function progressFrame(parent, x, y, width, height, ratio, c1, c2)
    local bg = make("Frame", {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = C.chip,
        BorderSizePixel = 0,
        Parent = parent,
    })
    corner(bg, math.floor(height / 2))
    local fillW = math.floor(width * math.clamp(ratio or 0, 0, 1))
    if fillW > 0 then
        local fill = make("Frame", {
            Size = UDim2.fromOffset(math.max(2, fillW), height),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = bg,
        })
        corner(fill, math.floor(height / 2))
        gradient(fill, c1 or C.accent2, c2 or C.accent, 0)
    end
    return bg
end

local function renderAchievements(data)
    addSection("Achievements", formatNumber(data.achievementsDone) .. " / " .. formatNumber(data.achievementsTotal) .. " unlocked")
    local total = data.achievementsTotal
    local done = data.achievementsDone
    local ratio = total > 0 and done / total or 0

    local head = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, 76),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(head, 12)
    stroke(head, C.border, 1)
    label({
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.fromOffset(W - 150, 14),
        Text = "TOTAL COMPLETION",
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = head,
    })
    label({
        Position = UDim2.fromOffset(14, 24),
        Size = UDim2.fromOffset(W - 180, 26),
        Text = formatNumber(done) .. " / " .. formatNumber(total) .. " achievements",
        Font = FONT_B,
        TextSize = 17,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = head,
    })
    label({
        Position = UDim2.new(1, -14, 0, 26),
        Size = UDim2.fromOffset(150, 24),
        AnchorPoint = Vector2.new(1, 0),
        Text = formatFloat(ratio * 100, 1) .. "%",
        Font = Enum.Font.GothamBlack,
        TextSize = 18,
        TextColor3 = C.gold,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = head,
    })
    progressFrame(head, 14, 56, W - 28, 6, ratio, C.gold, C.accent2)
    cursorY += 86

    for _, cat in ipairs(data.achievements) do
        local count = #cat.items
        if count > 0 then
            local catRatio = cat.done / count
            label({
                Position = UDim2.fromOffset(2, cursorY),
                Size = UDim2.fromOffset(W - 100, 16),
                Text = string.upper(cat.title),
                Font = FONT_B,
                TextSize = 11,
                TextColor3 = cat.done == count and C.green or C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = scroll,
            })
            label({
                Position = UDim2.new(1, -2, 0, cursorY),
                Size = UDim2.fromOffset(90, 16),
                Text = cat.done .. " / " .. count,
                Font = FONT_B,
                TextSize = 11,
                TextColor3 = cat.done == count and C.green or C.dim,
                TextXAlignment = Enum.TextXAlignment.Right,
                Parent = scroll,
            })
            cursorY += 20
            progressFrame(scroll, 0, cursorY, W, 3, catRatio, C.green, C.accent2)
            cursorY += 9

            local rowH = 42
            local cardH = 6 + count * rowH + 4
            local card = make("Frame", {
                Position = UDim2.fromOffset(0, cursorY),
                Size = UDim2.fromOffset(W, cardH),
                BackgroundColor3 = C.card,
                BorderSizePixel = 0,
                Parent = scroll,
            })
            corner(card, 10)
            stroke(card, C.border, 1)
            for i, it in ipairs(cat.items) do
                local y = 5 + (i - 1) * rowH
                local markColor = it.completed and C.green or C.dim
                label({
                    Position = UDim2.fromOffset(8, y),
                    Size = UDim2.fromOffset(24, rowH),
                    Text = it.completed and "✓" or "○",
                    Font = it.completed and FONT_B or FONT_R,
                    TextSize = it.completed and 15 or 14,
                    TextColor3 = markColor,
                    Parent = card,
                })
                label({
                    Position = UDim2.fromOffset(36, y + 4),
                    Size = UDim2.fromOffset(W - 36 - 18 - 120, 16),
                    Text = it.title,
                    Font = FONT_B,
                    TextSize = 12,
                    TextColor3 = it.completed and C.text or C.sub,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Parent = card,
                })
                if it.progress or it.completed then
                    label({
                        Position = UDim2.new(1, -12, 0, y + 5),
                        Size = UDim2.fromOffset(118, 14),
                        AnchorPoint = Vector2.new(1, 0),
                        Text = it.progress or "Unlocked",
                        Font = FONT_M,
                        TextSize = 10,
                        TextColor3 = it.completed and C.green or C.sub,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Parent = card,
                    })
                end
                if it.desc ~= "" then
                    label({
                        Position = UDim2.fromOffset(36, y + 20),
                        Size = UDim2.fromOffset(W - 36 - 18, 15),
                        Text = it.desc,
                        Font = FONT_R,
                        TextSize = 10,
                        TextColor3 = C.dim,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Parent = card,
                    })
                end
                if i < count then
                    make("Frame", {
                        Position = UDim2.fromOffset(12, y + rowH - 1),
                        Size = UDim2.fromOffset(W - 24, 1),
                        BackgroundColor3 = C.border,
                        BackgroundTransparency = 0.6,
                        BorderSizePixel = 0,
                        Parent = card,
                    })
                end
            end
            cursorY += cardH + 12
        end
    end
end

local function renderQuests(data)
    addSection("Quests", #data.quests .. " active / tracked")
    if #data.quests == 0 then
        addEmptyCard("No quest data available")
        return
    end
    for _, q in ipairs(data.quests) do
        local objs = q.objectives or {}
        local cardH = 46 + #objs * 32 + 8
        local card = make("Frame", {
            Position = UDim2.fromOffset(0, cursorY),
            Size = UDim2.fromOffset(W, cardH),
            BackgroundColor3 = C.card,
            BorderSizePixel = 0,
            Parent = scroll,
        })
        corner(card, 10)
        stroke(card, C.border, 1)
        label({
            Position = UDim2.fromOffset(14, 10),
            Size = UDim2.fromOffset(W - 160, 20),
            Text = q.name .. (q.category ~= "" and ("  ·  " .. q.category) or ""),
            Font = FONT_B,
            TextSize = 13,
            TextColor3 = C.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        local badge = make("Frame", {
            Position = UDim2.new(1, -12, 0, 9),
            Size = UDim2.fromOffset(88, 20),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = q.completed and Color3.fromRGB(24, 52, 38) or C.chip,
            BorderSizePixel = 0,
            Parent = card,
        })
        corner(badge, 6)
        label({
            Size = UDim2.fromScale(1, 1),
            Text = q.completed and "COMPLETED" or "IN PROGRESS",
            Font = FONT_B,
            TextSize = 9,
            TextColor3 = q.completed and C.green or C.sub,
            Parent = badge,
        })
        for i, o in ipairs(objs) do
            local y = 38 + (i - 1) * 32
            label({
                Position = UDim2.fromOffset(14, y),
                Size = UDim2.fromOffset(W - 120, 15),
                Text = o.desc ~= "" and o.desc or ("Objective " .. i),
                Font = FONT_M,
                TextSize = 11,
                TextColor3 = C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = card,
            })
            label({
                Position = UDim2.new(1, -14, 0, y),
                Size = UDim2.fromOffset(100, 15),
                AnchorPoint = Vector2.new(1, 0),
                Text = formatNumber(o.current) .. " / " .. formatNumber(o.target),
                Font = FONT_B,
                TextSize = 11,
                TextColor3 = o.completed and C.green or C.text,
                TextXAlignment = Enum.TextXAlignment.Right,
                Parent = card,
            })
            local ratio = o.target > 0 and (o.current / o.target) or (o.completed and 1 or 0)
            progressFrame(card, 14, y + 19, W - 28, 4, ratio, C.accent2, C.accent)
        end
        cursorY += cardH + 10
    end
end

local function renderMisc(data)
    addSection("Audio & HUD", "Customization settings")
    addInfoCard({
        { "Hitsound ID", data.hitsoundId ~= "" and data.hitsoundId or "Not set", data.hitsoundId ~= "" and C.accent2 or C.dim },
        { "Killsound ID", data.killsoundId ~= "" and data.killsoundId or "Not set", data.killsoundId ~= "" and C.accent2 or C.dim },
        { "Hitsounds Enabled", data.hitsoundsEnabled and "Yes" or "No", data.hitsoundsEnabled and C.green or C.sub },
        { "Hitmarkers Enabled", data.hitmarkersEnabled and "Yes" or "No", data.hitmarkersEnabled and C.green or C.sub },
        { "Accumulated Hitmarkers", data.accumulatedHitmarkers and "Yes" or "No", data.accumulatedHitmarkers and C.green or C.sub },
    })

    addSection("Profile")
    addInfoCard({
        { "Showcase 1", showcaseLabel(data.showcase[1]) },
        { "Showcase 2", showcaseLabel(data.showcase[2]) },
        { "Showcase 3", showcaseLabel(data.showcase[3]) },
        { "Background", data.background ~= "" and data.background or "Default" },
    })

    renderAchievements(data)
    renderQuests(data)

    addSection("Privacy Settings", "What other players can see")
    if #data.privacy == 0 then
        addEmptyCard("No privacy settings found")
    else
        local rows = {}
        for _, p in ipairs(data.privacy) do
            rows[#rows + 1] = { p.name, p.value and "ON  ·  hidden" or "OFF", p.value and C.accent2 or C.sub }
        end
        addInfoCard(rows)
    end

    addSection("Favorites")
    local favItems = {}
    for _, name in ipairs(data.favorites.survivors) do
        favItems[#favItems + 1] = { text = "Survivor: " .. name }
    end
    for _, name in ipairs(data.favorites.killers) do
        favItems[#favItems + 1] = { text = "Killer: " .. name }
    end
    for _, name in ipairs(data.favorites.skins) do
        favItems[#favItems + 1] = { text = "Skin: " .. name }
    end
    local startY = cursorY
    if #favItems == 0 then
        addEmptyCard("No favorites yet")
    else
        local x, y = 0, 0
        local placed = {}
        for _, it in ipairs(favItems) do
            local w = math.ceil(measureText(it.text, 11, FONT_M)) + 20
            if w > W - 4 then w = W - 4 end
            if x > 0 and x + w > W - 4 then
                x = 0
                y += CHIP_H + CHIP_GAP_Y
            end
            placed[#placed + 1] = { x = x, y = y, w = w, item = it }
            x += w + CHIP_GAP_X
        end
        for _, p in ipairs(placed) do
            drawChip(scroll, p.item, p.x, startY + p.y, p.w, CHIP_H)
        end
        cursorY = startY + y + CHIP_H + 12
    end
end

--================================= HEADER / TABS ============================
local function updateHeader(data)
    scr.nameLbl.Text = (data.displayName ~= "" and data.displayName) or data.name
    scr.userLbl.Text = "@" .. data.name .. "  ·  User ID " .. data.userId
    if data.loaded then
        scr.sourceLbl.Text = data.isLocal and "Local profile  ·  full data"
            or "Replicated profile  ·  public data"
    else
        scr.sourceLbl.Text = "Profile data is not replicated"
    end
    scr.avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. data.userId .. "&w=150&h=150"
    scr.statPlaytime.Text = formatDuration(data.timePlayed)
    scr.statWins.Text = formatNumber(data.totalWins)
    scr.statKills.Text = formatNumber(data.kills)
end

local function updateTabs()
    for id, t in pairs(scr.tabButtons) do
        local active = id == state.tab
        t.btn.BackgroundColor3 = active and C.accent or C.card
        t.btn.TextColor3 = active and C.text or C.sub
        t.stroke.Color = active and C.accent2 or C.border
        t.stroke.Transparency = active and 0 or 0.25
    end
end

--================================= PLAYER LIST ==============================
local function playerLevelBrief(p)
    local pd = p:FindFirstChild("PlayerData")
    if not pd then return "Profile not replicated" end
    local equipped = pd:FindFirstChild("Equipped")
    local survivor = equipped and equipped:FindFirstChild("Survivor")
    local equippedId = survivor and tostring(survivor.Value) or ""
    local purchased = pd:FindFirstChild("Purchased")
    local roster = purchased and purchased:FindFirstChild("Survivors")
    local xp = 0
    if equippedId ~= "" and roster then
        local v = roster:FindFirstChild(equippedId)
        if v and type(v.Value) == "number" then xp = v.Value end
    end
    local lvl = calculateLevel(xp)
    return "Survivor Lv. " .. lvl .. (equippedId ~= "" and ("  ·  " .. equippedId) or "")
end

function renderPlayerList()
    for _, c in ipairs(playerList:GetChildren()) do
        c:Destroy()
    end
    local list = Players:GetPlayers()
    table.sort(list, function(a, b)
        if a == LocalPlayer then return true end
        if b == LocalPlayer then return false end
        return a.Name:lower() < b.Name:lower()
    end)
    local q = state.search:lower():match("^%s*(.-)%s*$")
    local y = 0
    for _, p in ipairs(list) do
        local matches = q == ""
            or p.Name:lower():find(q, 1, true) ~= nil
            or p.DisplayName:lower():find(q, 1, true) ~= nil
        if matches then
            local selected = p.UserId == state.selectedUserId
            local item = make("TextButton", {
                Name = "Player_" .. p.UserId,
                Position = UDim2.fromOffset(0, y),
                Size = UDim2.fromOffset(204, 52),
                BackgroundColor3 = selected and C.accentDim or C.card,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Text = "",
                Parent = playerList,
            })
            corner(item, 10)
            local st = stroke(item, selected and C.accent or C.border, selected and 1.5 or 1, selected and 0 or 0.25)
            local bgNormal = selected and C.accentDim or C.card
            local bgHover = selected and Color3.fromRGB(112, 40, 48) or C.cardHi
            hoverColor(item, bgNormal, bgHover)

            local av = make("ImageLabel", {
                Position = UDim2.fromOffset(9, 9),
                Size = UDim2.fromOffset(34, 34),
                BackgroundColor3 = C.chip,
                BorderSizePixel = 0,
                Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48",
                Parent = item,
            })
            corner(av, 17)

            label({
                Position = UDim2.fromOffset(50, 8),
                Size = UDim2.fromOffset(146, 18),
                Text = p.DisplayName,
                Font = FONT_B,
                TextSize = 12,
                TextColor3 = C.text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = item,
            })
            label({
                Position = UDim2.fromOffset(50, 26),
                Size = UDim2.fromOffset(146, 14),
                Text = "@" .. p.Name,
                Font = FONT_R,
                TextSize = 10,
                TextColor3 = C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = item,
            })
            if p == LocalPlayer then
                local tag = make("Frame", {
                    Position = UDim2.new(1, -6, 0, 4),
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.fromOffset(30, 14),
                    BackgroundColor3 = C.accent,
                    BorderSizePixel = 0,
                    Parent = item,
                })
                corner(tag, 5)
                label({
                    Size = UDim2.fromScale(1, 1),
                    Text = "YOU",
                    Font = FONT_B,
                    TextSize = 8,
                    TextColor3 = C.text,
                    Parent = tag,
                })
            end

            track(item.MouseButton1Click:Connect(function()
                if state.selectedUserId ~= p.UserId then
                    state.selectedUserId = p.UserId
                    renderPlayerList()
                    refreshUI(true)
                end
            end))
            if selected and st then st.Transparency = 0 end
            y += 58
        end
    end
    if y == 0 then
        label({
            Position = UDim2.fromOffset(4, 6),
            Size = UDim2.fromOffset(196, 20),
            Text = q ~= "" and "No players match search" or "No players in server",
            Font = FONT_R,
            TextSize = 11,
            TextColor3 = C.dim,
            Parent = playerList,
        })
        y = 26
    end
    playerList.CanvasSize = UDim2.new(0, 0, 0, y + 4)
end

local function playersSignature()
    local ids = {}
    for _, p in ipairs(Players:GetPlayers()) do
        ids[#ids + 1] = tostring(p.UserId) .. ":" .. p.Name .. ":" .. p.DisplayName
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

local lastRenderError = nil
local lastTimeRefresh = 0
local lastShownPlaytime = -1

function refreshUI(resetScroll)
    local player = getSelectedPlayer()
    local ok, data = pcall(collect, player)
    if not ok then
        local errText = tostring(data)
        if lastRenderError ~= errText then
            lastRenderError = errText
            scr.showToast("Failed to read profile: " .. errText, C.red, 4)
        end
        return
    end
    lastRenderError = nil
    state.data = data
    state.signature = signatureOf(data)
    lastTimeRefresh = os.clock()
    lastShownPlaytime = data.timePlayed
    updateHeader(data)
    updateTabs()
    clearContent()
    local renderOk, renderErr = pcall(function()
        if state.tab == "Survivors" then
            renderSurvivors(data)
        elseif state.tab == "Killers" then
            renderKillers(data)
        elseif state.tab == "Currency" then
            renderCurrency(data)
        elseif state.tab == "Misc" then
            renderMisc(data)
        else
            renderGeneral(data)
        end
    end)
    if not renderOk then
        scr.showToast("Render error: " .. tostring(renderErr), C.red, 5)
    end
    finishContent()
    if resetScroll then
        scroll.CanvasPosition = Vector2.new(0, 0)
    end
end

local function performSave()
    local data = state.data or collect(getSelectedPlayer())
    local format = getSaveFormat(state.format)
    local buildOk, report = pcall(buildReport, data, format.id)
    if not buildOk then
        scr.showToast("Failed to build " .. format.label .. " report: " .. tostring(report), C.red, 4)
        return false
    end
    local safeName = tostring(data.name or "player"):gsub("[^%w_%-%.]", "_")
    local stamp = nowString():gsub("[^%d]", "")
    local fileName = string.format("ForsakenStats_%s_%s.%s", safeName, stamp, format.ext)
    local folder = "ForsakenStats"
    local savedPath = nil

    if type(writefile) == "function" then
        if type(isfolder) == "function" and type(makefolder) == "function" then
            pcall(function()
                if not isfolder(folder) then
                    makefolder(folder)
                end
            end)
        end
        local ok1 = pcall(writefile, folder .. "/" .. fileName, report)
        if ok1 then
            savedPath = folder .. "/" .. fileName
        else
            local ok2 = pcall(writefile, fileName, report)
            if ok2 then
                savedPath = fileName
            end
        end
    end

    if savedPath then
        scr.showToast("Saved " .. format.label .. ": " .. savedPath, C.green, 4)
        return true
    end

    if type(setclipboard) == "function" then
        local ok = pcall(setclipboard, report)
        if ok then
            scr.showToast("writefile unavailable · " .. format.label .. " report copied to clipboard", C.gold, 4)
            return false
        end
    end
    scr.showToast("Could not save file: writefile / clipboard unavailable", C.red, 4)
    return false
end

local function performCopy()
    local data = state.data or collect(getSelectedPlayer())
    local format = getSaveFormat(state.format)
    local buildOk, report = pcall(buildReport, data, format.id)
    if not buildOk then
        scr.showToast("Failed to build " .. format.label .. " report", C.red, 3)
        return
    end
    if type(setclipboard) == "function" then
        local ok = pcall(setclipboard, report)
        if ok then
            scr.showToast(format.label .. " report copied to clipboard (" .. formatNumber(#report) .. " chars)", C.green, 3)
            return
        end
    end
    scr.showToast("Clipboard is not available in this executor", C.red, 3)
end

local function setWindowVisible(visible)
    state.visible = visible
    root.Visible = visible
    formatMenu.Visible = false
    if visible then
        renderPlayerList()
        refreshUI(false)
    end
end

local function toggleWindow()
    setWindowVisible(not state.visible)
end

local function getViewportSize()
    local camera = workspace.CurrentCamera
    if camera then
        return camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

local function clampFabPosition(x, y)
    local viewport = getViewportSize()
    local margin = 4
    local maxX = math.max(margin, viewport.X - FAB_SIZE - margin)
    local maxY = math.max(margin, viewport.Y - FAB_SIZE - margin)
    return math.clamp(x, margin, maxX), math.clamp(y, margin, maxY)
end

local function placeFab(x, y)
    local px, py = clampFabPosition(x, y)
    fab.Position = UDim2.fromOffset(px, py)
end

local function updateUiScale()
    local viewport = getViewportSize()
    local margin = IS_TOUCH and 8 or 16
    local usableW = math.max(240, viewport.X - margin * 2)
    local usableH = math.max(160, viewport.Y - margin * 2)
    local scale = math.min(1, usableW / WIN_W, usableH / WIN_H)
    scale = math.max(0.34, scale)
    uiScale.Scale = scale
    placeFab(fab.Position.X.Offset, fab.Position.Y.Offset)
end

local function setupFabInteraction()
    local drag = {
        active = false,
        moved = false,
        startPos = Vector3.zero,
        origin = Vector2.zero,
    }
    track(fab.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            drag.active = true
            drag.moved = false
            drag.startPos = input.Position
            drag.origin = Vector2.new(fab.Position.X.Offset, fab.Position.Y.Offset)
            local inputConn
            inputConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                    if inputConn then
                        inputConn:Disconnect()
                    end
                    if drag.active then
                        drag.active = false
                        if not drag.moved and input.UserInputState == Enum.UserInputState.End then
                            toggleWindow()
                        end
                    end
                elseif input.UserInputState == Enum.UserInputState.Change and drag.active then
                    local delta = input.Position - drag.startPos
                    if not drag.moved and (math.abs(delta.X) > 6 or math.abs(delta.Y) > 6) then
                        drag.moved = true
                    end
                    if drag.moved then
                        placeFab(drag.origin.X + delta.X, drag.origin.Y + delta.Y)
                    end
                end
            end)
        end
    end))
end

track(scr.btnSave.MouseButton1Click:Connect(function()
    formatMenu.Visible = false
    performSave()
end))
track(scr.btnCopy.MouseButton1Click:Connect(function()
    formatMenu.Visible = false
    performCopy()
end))
track(scr.btnRefresh.MouseButton1Click:Connect(function()
    formatMenu.Visible = false
    renderPlayerList()
    refreshUI(true)
    scr.showToast("Stats refreshed", C.green, 2)
end))
track(scr.btnClose.MouseButton1Click:Connect(function()
    setWindowVisible(false)
end))
track(scr.btnFormat.MouseButton1Click:Connect(function()
    formatMenu.Visible = not formatMenu.Visible
end))

track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    state.search = searchBox.Text
    renderPlayerList()
end))

local viewportConnection
local function bindViewport()
    if viewportConnection then
        viewportConnection:Disconnect()
        viewportConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera then
        viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateUiScale)
    end
end
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    bindViewport()
    updateUiScale()
end))
bindViewport()

setupFabInteraction()
updateUiScale()

local cleanup = function()
    running = false
    if viewportConnection then
        pcall(function()
            viewportConnection:Disconnect()
        end)
        viewportConnection = nil
    end
    for _, conn in ipairs(connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end
    connections = {}
    if screenGui then
        pcall(function()
            screenGui:Destroy()
        end)
    end
    if _G.ForsakenStatsViewer and _G.ForsakenStatsViewer.destroy == cleanup then
        _G.ForsakenStatsViewer = nil
    end
end
_G.__ForsakenStatsCleanup = cleanup
_G.ForsakenStatsViewer = { destroy = cleanup }

task.spawn(function()
    while running do
        local now = os.clock()
        for _, player in ipairs(Players:GetPlayers()) do
            if player.Character then
                pcall(sampleCharacter, player, now)
            end
        end
        task.wait(CHEAT.sampleStep)
    end
end)

task.spawn(function()
    local listSig = playersSignature()
    renderPlayerList()
    refreshUI(true)
    local pollInterval = IS_TOUCH and 1.5 or 1
    while running do
        task.wait(pollInterval)
        if not running then
            break
        end
        local newSig = playersSignature()
        if newSig ~= listSig then
            listSig = newSig
            local selected = Players:GetPlayerByUserId(state.selectedUserId)
            if not selected or not selected.Parent then
                state.selectedUserId = LocalPlayer.UserId
            end
            renderPlayerList()
        end
        if state.visible then
            local player = getSelectedPlayer()
            local ok, data = pcall(collect, player)
            if ok then
                local sigNow = signatureOf(data)
                if sigNow ~= state.signature then
                    refreshUI(false)
                else
                    scr.statPlaytime.Text = formatDuration(data.timePlayed)
                    if state.tab == "General" and data.timePlayed ~= lastShownPlaytime
                        and (os.clock() - lastTimeRefresh) >= 15 then
                        refreshUI(false)
                    end
                end
            end
        end
    end
end)

return "Forsaken Stats Viewer loaded."
