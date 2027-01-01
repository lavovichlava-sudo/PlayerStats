local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local BadgeService = game:GetService("BadgeService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Assets = ReplicatedStorage:FindFirstChild("Assets")
local WELCOME_BADGE_ID = 411480180016665
local ICON_CLOCK = "rbxassetid://7733734848"
local ICON_TROPHY = "rbxassetid://90586245810129"
local ICON_SWORDS = "rbxassetid://114185827711872"
local ICON_SKULL = "rbxassetid://100126962898062"
local ICON_USER = "rbxassetid://7733960981"
local ICON_SHIELD = "rbxassetid://7734056608"
local ICON_BRAIN = "rbxassetid://7733911828"
local ICON_EYE = "rbxassetid://7733774602"
local ICON_LIST = "rbxassetid://7733964808"
local ICON_STAR = "rbxassetid://7734068321"
local ICON_PACKAGE = "rbxassetid://7733954760"
local ICON_GAMEPAD = "rbxassetid://7733799901"
local ICON_SPARKLES = "rbxassetid://7734068495"
local ICON_HEART = "rbxassetid://7733911757"
local ICON_COINS = "rbxassetid://7733951764"
local ICON_ALERT = "rbxassetid://7733658504"
local ICON_SEARCH = "rbxassetid://7734052925"
local ICON_SETTINGS = "rbxassetid://7734053495"

if _G.__ForsakenStatsCleanup then
	pcall(_G.__ForsakenStatsCleanup)
	_G.__ForsakenStatsCleanup = nil
end
local previousInstance = _G.ForsakenStatsViewer
if previousInstance and previousInstance.destroy then
	pcall(previousInstance.destroy)
end
pcall(function()
	local host = gethui and gethui() or game:GetService("CoreGui")
	for _, c in ipairs(host:GetChildren()) do
		if c.Name == "ForsakenStatsUI" then
			c:Destroy()
		end
	end
end)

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

local C = {
	bg = Color3.fromRGB(8, 8, 8),
	bg2 = Color3.fromRGB(12, 12, 12),
	panel = Color3.fromRGB(16, 16, 16),
	card = Color3.fromRGB(22, 22, 22),
	cardHi = Color3.fromRGB(36, 36, 36),
	chip = Color3.fromRGB(34, 34, 34),
	border = Color3.fromRGB(60, 60, 60),
	accent = Color3.fromRGB(246, 246, 246),
	accent2 = Color3.fromRGB(204, 204, 204),
	accentDim = Color3.fromRGB(50, 50, 50),
	text = Color3.fromRGB(250, 250, 250),
	sub = Color3.fromRGB(172, 172, 172),
	dim = Color3.fromRGB(118, 118, 118),
	green = Color3.fromRGB(232, 232, 232),
	greenDim = Color3.fromRGB(44, 44, 44),
	red = Color3.fromRGB(255, 255, 255),
	gold = Color3.fromRGB(208, 208, 208),
	blue = Color3.fromRGB(226, 226, 226),
	purple = Color3.fromRGB(170, 120, 255),
}

local FONT_B = Enum.Font.GothamBold
local FONT_M = Enum.Font.GothamMedium
local FONT_R = Enum.Font.Gotham
local FONT_BLACK = Enum.Font.GothamBlack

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

local function iconImage(parent, image, x, y, size, color, z)
	local img = make("ImageLabel", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = image,
		ImageColor3 = color or C.text,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = z or 5,
		Parent = parent,
	})
	return img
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

local function calculateLevel(xp)
	xp = math.max(0, math.floor(tonumber(xp) or 0))
	local level = math.floor((math.sqrt(xp * 20 + 11225) - 95) / 10)
	if level < 1 then
		level = 1
	end
	if level == 1 then
		return 1, math.min(xp, 99), 100
	end
	local need = level * 10 + 100
	local current = xp - (level * 5 * level + level * 95 - 110)
	if current < 0 then
		current = 0
	end
	while current >= need do
		current = current - (need)
		level = level + (1)
		need = level * 10 + 100
	end
	return level, current, need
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
	sampleStep = 0.1,
	staminaWindow = 1.2,
	generatorFastTime = 2.5,
	generatorIntervalMin = 1.2,
	generatorIntervalMax = 4.0,
	generatorIntervalDiff = 0.7,
	generatorWarmup = 4,
	parryWindow = 20,
	parryCount = 3,
	chargeWindow = 12,
	chargeCount = 4,
	voidRushMinTime = 2.2,
	aimLockWindow = 12,
	aimLockCount = 3,
	aimLockAngle = 6,
	-- movement (all players, observable)
	speedWindow = 2.0,
	speedSurvivorLimit = 34, -- sprint is ~26; allow margin for abilities/lag
	speedKillerLimit = 36,   -- killers vary; Noli rush handled separately
	speedExtremeLimit = 70,  -- almost always exploit/teleport-like
	speedFlagTime = 0.9,
	teleportStuds = 55,
	teleportMinDt = 0.03,
	teleportMaxDt = 0.45,
	flyAirTime = 1.6,
	flyMinRise = 10,
	flyMaxGroundDist = 8,
	spinTurnRate = 900, -- deg/sec sustained
	spinWindow = 1.2,
	evidenceTtl = 600,
	cheaterFolder = "ForsakenStats",
	cheaterFile = "ForsakenStats/cheaters.json",
}

local rememberedCheaters = {}

local function loadCheaterMemory()
	rememberedCheaters = {}
	if type(readfile) ~= "function" or type(isfile) ~= "function" then
		return
	end
	local okExists, exists = pcall(isfile, CHEAT.cheaterFile)
	if not okExists or not exists then
		return
	end
	local okRead, raw = pcall(readfile, CHEAT.cheaterFile)
	if not okRead or type(raw) ~= "string" or raw == "" then
		return
	end
	local okDecode, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not okDecode or type(decoded) ~= "table" then
		return
	end
	for key, entry in pairs(decoded) do
		if type(entry) == "table" then
			local reasons = {}
			if type(entry.reasons) == "table" then
				for _, reason in ipairs(entry.reasons) do
					if type(reason) == "string" and reason ~= "" then
						reasons[#reasons + 1] = reason
					end
				end
			elseif type(entry.reason) == "string" and entry.reason ~= "" then
				-- legacy format; keep as stored record but do NOT auto-show as active reasons
				reasons = { entry.reason }
			end
			rememberedCheaters[tostring(key)] = {
				userId = tonumber(entry.userId) or tonumber(key),
				name = tostring(entry.name or key),
				flagged = entry.flagged ~= false,
				reasons = reasons,
				time = tonumber(entry.time) or 0,
			}
		end
	end
end

local function saveCheaterMemory()
	if type(writefile) ~= "function" then
		return
	end
	if type(isfolder) == "function" and type(makefolder) == "function" then
		pcall(function()
			if not isfolder(CHEAT.cheaterFolder) then
				makefolder(CHEAT.cheaterFolder)
			end
		end)
	end
	local okEncode, encoded = pcall(function()
		return HttpService:JSONEncode(rememberedCheaters)
	end)
	if okEncode and type(encoded) == "string" then
		pcall(writefile, CHEAT.cheaterFile, encoded)
	end
end

local function isRememberedCheater(userId)
	local entry = rememberedCheaters[tostring(userId)]
	return entry ~= nil and entry.flagged == true
end

loadCheaterMemory()

local cheatStates = {}
local generatorState = {}
local generatorProps = nil
local generatorInstances = {}
local lastInstanceScan = 0
local generatorMonitorStart = os.clock()
local networkTable = nil
local networkHooks = {}
local lastHookAttempt = 0
local lastRoundActive = false
local localAimHits = {}
local remoteAimHits = {}
local abilityWindows = {} -- [userId] = {massinfection=expireTime, entanglement=expireTime, voidrush=expireTime}

local detectorStatus = {
	staminaModule = "not checked",
	networkHooks = "not checked",
	binderProps = "not checked",
	generatorScan = "not checked",
	lastHookAttempt = 0,
	activeHooks = 0,
	lastGeneratorScan = 0,
	generatorCount = 0,
	sampledPlayers = 0,
	roundActive = false,
	notes = {},
}

local function setDetectorStatus(key, value)
	detectorStatus[key] = value
end

local function detectorStatusLines()
	local lines = {}
	local hookCount = 0
	for _ in pairs(networkHooks) do hookCount = hookCount + (1) end
	detectorStatus.activeHooks = hookCount
	lines[#lines + 1] = "Stamina(local): " .. tostring(detectorStatus.staminaModule)
	lines[#lines + 1] = "Network hooks: " .. tostring(detectorStatus.networkHooks) .. " (" .. tostring(hookCount) .. " active)"
	lines[#lines + 1] = "Generator binder: " .. tostring(detectorStatus.binderProps)
	lines[#lines + 1] = "Generators tracked: " .. tostring(detectorStatus.generatorCount or 0)
	lines[#lines + 1] = "Round active: " .. tostring(detectorStatus.roundActive)
	lines[#lines + 1] = "Players sampled: " .. tostring(detectorStatus.sampledPlayers or 0)
	return lines
end

local staminaMonitor = {
	module = nil,
	missing = false,
	lastStep = nil,
	emptyTime = 0,
	sprintTime = 0,
	sprintStartStamina = 0,
	flaggedEmpty = false,
	flaggedInfinite = false,
	flaggedMax = false,
}

local aimMonitor = {
	lastLook = nil,
	snapTimes = {},
}

local function createCheatState()
	return {
		character = nil,
		root = nil,
		humanoid = nil,
		lastPosition = nil,
		lastTime = 0,
		lastLook = nil,
		lookSnaps = {},
		events = {},
		genCompletions = {},
		parryTimes = {},
		chargeTimes = {},
		voidRush = nil,
		abilitySamples = {},
		lastHealth = nil,
		lastMaxHealth = nil,
		-- movement (all players)
		speedBurstTime = 0,
		speedMaxSeen = 0,
		lastSpeedFlag = 0,
		airTime = 0,
		lastAirFlag = 0,
		lastTeleportFlag = 0,
		spinAccum = 0,
		spinWindowStart = 0,
		lastSpinFlag = 0,
		lastGroundY = nil,
		lastGrounded = false,
		suspicion = 0,
		sessionInitialized = false,
		wasPresent = false,
	}
end

local function getCheatState(player)
	local key = player.UserId
	local state = cheatStates[key]
	if not state then
		state = createCheatState()
		cheatStates[key] = state
	end
	return state
end

local function ensureSessionState(player)
	local state = getCheatState(player)
	if state.sessionInitialized then
		return state
	end
	-- New encounter in this script runtime: clear active reasons/evidence but keep cheater memory tag.
	state.sessionInitialized = true
	state.wasPresent = true
	state.events = {}
	state.genCompletions = {}
	state.parryTimes = {}
	state.chargeTimes = {}
	state.lookSnaps = {}
	state.abilitySamples = {}
	state.voidRush = nil
	state.lastPosition = nil
	state.lastLook = nil
	state.lastHealth = nil
	state.lastMaxHealth = nil
	return state
end

local function clearPlayerSessionEvidence(player)
	local state = getCheatState(player)
	state.sessionInitialized = false
	state.wasPresent = false
	state.events = {}
	state.genCompletions = {}
	state.parryTimes = {}
	state.chargeTimes = {}
	state.lookSnaps = {}
	state.abilitySamples = {}
	state.voidRush = nil
	state.character = nil
	state.root = nil
	state.humanoid = nil
	state.lastPosition = nil
	state.lastLook = nil
	state.lastHealth = nil
	state.lastMaxHealth = nil
	state.speedBurstTime = 0
	state.speedMaxSeen = 0
	state.lastSpeedFlag = 0
	state.airTime = 0
	state.lastAirFlag = 0
	state.lastTeleportFlag = 0
	state.spinAccum = 0
	state.spinWindowStart = 0
	state.lastSpinFlag = 0
	state.lastGroundY = nil
	state.lastGrounded = false
	state.suspicion = 0
	abilityWindows[player.UserId] = nil
	remoteAimHits[player.UserId] = nil
end

local function pushEvidence(state, kind, weight, text)
	local now = os.clock()
	for _, event in ipairs(state.events) do
		if event.kind == kind and now - event.time < 15 then
			event.text = text
			event.weight = math.max(event.weight, weight)
			event.time = now
			return
		end
	end
	state.events[#state.events + 1] = { kind = kind, weight = weight, text = text, time = now }
	if #state.events > 30 then
		table.remove(state.events, 1)
	end
end

local function angleBetween(a, b)
	local ma, mb = a.Magnitude, b.Magnitude
	if ma < 0.001 or mb < 0.001 then
		return 0
	end
	local dot = math.clamp(a:Dot(b) / (ma * mb), -1, 1)
	return math.deg(math.acos(dot))
end

local function toVector3(value)
	if typeof(value) == "Vector3" then
		return value
	elseif type(value) == "table" and tonumber(value.X) and tonumber(value.Y) and tonumber(value.Z) then
		return Vector3.new(tonumber(value.X), tonumber(value.Y), tonumber(value.Z))
	end
	return nil
end

local function findCharacterNear(position, maxDistance)
	local bestPlayer, bestDistance = nil, maxDistance or 8
	for _, p in ipairs(Players:GetPlayers()) do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				bestDistance = distance
				bestPlayer = p
			end
		end
	end
	return bestPlayer
end

local function getRole(player)
	local character = player and player.Character
	local parent = character and character.Parent
	return parent and parent.Name or nil
end

local function isRoundActive()
	local character = LocalPlayer.Character
	if character and character.Parent then
		local parentName = character.Parent.Name
		if parentName == "Survivors" or parentName == "Killers" then
			return true
		end
	end
	local matchState = LocalPlayer:GetAttribute("MatchState")
	if type(matchState) == "string" then
		local lowered = matchState:lower()
		if lowered == "playing" or lowered == "game" or lowered == "round" or lowered == "ingame" then
			return true
		end
	end
	return false
end

local function getKillerPlayer()
	local playersFolder = workspace:FindFirstChild("Players")
	local killerFolder = playersFolder and playersFolder:FindFirstChild("Killers")
	if not killerFolder then
		return nil
	end
	for _, model in ipairs(killerFolder:GetChildren()) do
		local p = Players:GetPlayerFromCharacter(model)
		if p then
			return p, model
		end
	end
	return nil
end

local function markAbilityWindow(player, key, duration)
	if not player then return end
	local t = abilityWindows[player.UserId]
	if not t then
		t = {}
		abilityWindows[player.UserId] = t
	end
	t[key] = os.clock() + (duration or 2.5)
end

local function abilityWindowActive(player, key)
	local t = player and abilityWindows[player.UserId]
	return t and t[key] and os.clock() <= t[key]
end

local function resetRoundTrackers()
	staminaMonitor.lastStep = nil
	staminaMonitor.emptyTime = 0
	staminaMonitor.sprintTime = 0
	staminaMonitor.sprintStartStamina = 0
	staminaMonitor.flaggedEmpty = false
	staminaMonitor.flaggedInfinite = false
	staminaMonitor.flaggedMax = false
	aimMonitor.lastLook = nil
	aimMonitor.snapTimes = {}
	localAimHits = {}
	remoteAimHits = {}
	for _, state in pairs(cheatStates) do
		state.genCompletions = {}
		state.lookSnaps = {}
		state.parryTimes = {}
		state.chargeTimes = {}
		state.voidRush = nil
		state.abilitySamples = {}
		state.lastHealth = nil
		state.lastMaxHealth = nil
		state.speedBurstTime = 0
		state.speedMaxSeen = 0
		state.airTime = 0
		state.spinAccum = 0
		state.spinWindowStart = 0
		state.lastPosition = nil
		state.lastTime = os.clock()
	end
	for _, gen in pairs(generatorState) do
		gen.workStart = nil
		gen.occupantSeen = {}
		gen.sawZeroCounter = false
		gen.jumpFromZero = false
	end
end

local function stepStaminaMonitor()
	if not running then
		return
	end
	local active = isRoundActive()
	detectorStatus.roundActive = active
	if active ~= lastRoundActive then
		lastRoundActive = active
		if active then
			resetRoundTrackers()
		else
			staminaMonitor.emptyTime = 0
			staminaMonitor.sprintTime = 0
			aimMonitor.snapTimes = {}
		end
	end
	if not active then
		return
	end
	if staminaMonitor.missing then
		detectorStatus.staminaModule = "missing (executor/module unavailable)"
		return
	end
	if not staminaMonitor.module then
		local ok, module = pcall(function()
			return require(ReplicatedStorage.Systems.Character.Game.Sprinting)
		end)
		if ok and type(module) == "table" then
			staminaMonitor.module = module
			detectorStatus.staminaModule = "active (local)"
		else
			staminaMonitor.missing = true
			detectorStatus.staminaModule = "missing: " .. tostring(module)
			return
		end
	end
	detectorStatus.staminaModule = "active (local)"
	local sprinting = staminaMonitor.module
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		staminaMonitor.emptyTime = 0
		staminaMonitor.sprintTime = 0
		return
	end
	local stamina = tonumber(sprinting.Stamina)
	if not stamina then
		return
	end
	local state = getCheatState(LocalPlayer)
	ensureSessionState(LocalPlayer)
	local minStamina = tonumber(sprinting.MinStamina) or 0
	local maxStamina = tonumber(sprinting.MaxStamina) or 100
	local cap = tonumber(sprinting.StaminaCap) or maxStamina
	if cap < maxStamina then
		maxStamina = cap
	end
	local canPast = false
	if type(sprinting.CanSprintPastEmpty) == "function" then
		local okPast, result = pcall(sprinting.CanSprintPastEmpty, sprinting)
		canPast = okPast and result == true
	end
	local frozen = false
	if type(sprinting.IsStaminaFrozen) == "function" then
		local okFrozen, result = pcall(sprinting.IsStaminaFrozen, sprinting)
		frozen = okFrozen and result == true
	end
	local lossDisabled = sprinting.StaminaLossDisabled == true
	local abilityOverride = character:GetAttribute("AbilityStaminaOverride") ~= nil
	local protected = canPast or frozen or lossDisabled or abilityOverride
	local now = os.clock()
	local velocity = root.AssemblyLinearVelocity
	local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local moving = humanoid.MoveDirection.Magnitude > 0.05 or flatSpeed > 4
	local dt = math.clamp(now - (staminaMonitor.lastStep or now), 0, 0.25)
	staminaMonitor.lastStep = now

	if stamina > maxStamina + 2 and not staminaMonitor.flaggedMax then
		staminaMonitor.flaggedMax = true
		pushEvidence(state, "stamina", 4, string.format("Stamina value %.0f exceeds maximum %.0f (stamina hack)", stamina, maxStamina))
	end

	if not protected and stamina <= minStamina + 0.01 and flatSpeed > 18 and moving then
		staminaMonitor.emptyTime = staminaMonitor.emptyTime + (dt)
		if staminaMonitor.emptyTime >= 0.45 and not staminaMonitor.flaggedEmpty then
			staminaMonitor.flaggedEmpty = true
			pushEvidence(state, "stamina", 4, string.format("Sprinting at 0 stamina for %.1fs (stamina hack)", staminaMonitor.emptyTime))
		end
	else
		staminaMonitor.emptyTime = math.max(0, staminaMonitor.emptyTime - dt * 2)
		if staminaMonitor.emptyTime <= 0 then
			staminaMonitor.flaggedEmpty = false
		end
	end

	local isSprinting = sprinting.IsSprinting == true
	local canDrain = isSprinting and moving and not protected and flatSpeed > 6
	local staminaLoss = tonumber(sprinting.StaminaLoss) or 10
	if staminaLoss <= 0 then staminaLoss = 10 end
	local expectedDrain = maxStamina / staminaLoss
	local drainWindow = math.max(4, expectedDrain + 1.5)
	if canDrain then
		if staminaMonitor.sprintTime <= 0 then
			staminaMonitor.sprintStartStamina = stamina
		end
		staminaMonitor.sprintTime = staminaMonitor.sprintTime + (dt)
		local drop = staminaMonitor.sprintStartStamina - stamina
		if drop > 1.2 then
			staminaMonitor.sprintTime = 0
			staminaMonitor.sprintStartStamina = stamina
		elseif staminaMonitor.sprintTime >= drainWindow and not staminaMonitor.flaggedInfinite then
			staminaMonitor.flaggedInfinite = true
			pushEvidence(state, "stamina", 4, string.format("Sprinting for %.1fs with no stamina drain (infinite stamina, expected empty in ~%.1fs)", staminaMonitor.sprintTime, expectedDrain))
		end
	else
		staminaMonitor.sprintTime = 0
		staminaMonitor.sprintStartStamina = stamina
	end
end

local function refreshGeneratorProps()
	if type(debug) ~= "table" or type(debug.getupvalue) ~= "function" then
		detectorStatus.binderProps = "debug.getupvalue unavailable"
		return nil
	end
	local okRequire, binder = pcall(function()
		return require(ReplicatedStorage.Systems.Player.BinderController)
	end)
	if not okRequire or type(binder) ~= "table" then
		detectorStatus.binderProps = "BinderController unavailable"
		return nil
	end
	local okUpvalue, bag = pcall(debug.getupvalue, binder.RegisterProperties, 1)
	if not okUpvalue or type(bag) ~= "table" then
		detectorStatus.binderProps = "upvalue read failed"
		return nil
	end
	generatorProps = bag
	detectorStatus.binderProps = "active"
	return bag
end

local function scanGeneratorInstances(now)
	if now - lastInstanceScan < 1 then
		return
	end
	lastInstanceScan = now
	generatorInstances = {}
	local map = workspace:FindFirstChild("Map")
	local ingame = map and map:FindFirstChild("Ingame")
	local function consider(container)
		if not container then return end
		for _, descendant in ipairs(container:GetDescendants()) do
			local id = descendant:GetAttribute("__BinderId")
			if type(id) == "number" then
				local powerGain = tonumber(descendant:GetAttribute("PowerGain")) or 0
				-- keep all binder instances as fallback; prefer PowerGain>0
				local prev = generatorInstances[id]
				if not prev or powerGain > (prev.powerGain or 0) then
					generatorInstances[id] = { instance = descendant, powerGain = powerGain }
				end
			end
		end
	end
	consider(ingame)
	if next(generatorInstances) == nil then
		consider(workspace)
	end
end

local function extractOccupantIds(occupants)
	local list = {}
	if type(occupants) ~= "table" then
		return list
	end
	for key, value in pairs(occupants) do
		local uid = nil
		if type(value) == "number" then
			uid = value
		elseif type(key) == "number" and type(value) == "boolean" then
			uid = key
		elseif type(key) == "number" and type(value) == "table" then
			uid = key
		end
		if uid and uid > 0 then
			list[#list + 1] = uid
		end
	end
	return list
end

local function registerGeneratorCompletion(player, token, now, duration)
	ensureSessionState(player)
	local state = getCheatState(player)
	local quick = duration <= CHEAT.generatorFastTime
	if quick then
		pushEvidence(state, "generator", 4, string.format("Generator #%s completed in %.2fs (impossible generator speed)", tostring(token), duration))
	end
	local history = state.genCompletions
	history[#history + 1] = { time = now, duration = duration, quick = quick, token = token }
	while #history > 8 do
		table.remove(history, 1)
	end
	local count = #history
	if count >= 3 then
		local first, second, third = history[count - 2], history[count - 1], history[count]
		if first.quick and second.quick and third.quick then
			local intervalA = second.time - first.time
			local intervalB = third.time - second.time
			if intervalA >= CHEAT.generatorIntervalMin and intervalA <= CHEAT.generatorIntervalMax
				and intervalB >= CHEAT.generatorIntervalMin and intervalB <= CHEAT.generatorIntervalMax
				and math.abs(intervalA - intervalB) <= CHEAT.generatorIntervalDiff then
				pushEvidence(state, "generator-pattern", 5, string.format("3 generators completed in a row with matching fast intervals (%.2fs / %.2fs)", intervalA, intervalB))
			elseif math.abs(first.duration - second.duration) <= 0.35 and math.abs(second.duration - third.duration) <= 0.35 then
				pushEvidence(state, "generator-pattern", 5, string.format("3 generators completed in a row with matching fast times (%.2fs / %.2fs / %.2fs)", first.duration, second.duration, third.duration))
			end
		end
	end
end

local function attributeGeneratorPlayers(gen, token, now)
	local attributed, seen = {}, {}
	for uid, lastSeen in pairs(gen.occupantSeen) do
		if now - lastSeen <= 2.5 and not seen[uid] then
			local p = Players:GetPlayerByUserId(uid)
			if p then
				seen[uid] = true
				attributed[#attributed + 1] = p
			end
		end
	end
	return attributed
end

local function processGeneratorSnapshot(token, gen, snapshot, now)
	local counter = tonumber(snapshot.Counter) or 0
	local maxCounter = tonumber(snapshot.MaxCounter) or 0
	local done = snapshot.Completed == true
	local uids = extractOccupantIds(snapshot.Occupants)

	if maxCounter <= 0 then
		-- still track progress changes as a signal if counter jumps hard
		if not gen.seen then
			gen.seen = true
			gen.done = done
			gen.counter = counter
			gen.sawZeroCounter = counter <= 0
			gen.workStart = nil
			gen.jumpFromZero = false
			gen.occupantSeen = {}
		end
		for _, uid in ipairs(uids) do gen.occupantSeen[uid] = now end
		if not done and counter > 0 and gen.workStart == nil then
			gen.workStart = now
			if (gen.counter or 0) <= 0 and counter > 0 then gen.jumpFromZero = true end
		end
		if done and not gen.done then
			local elapsed = gen.workStart and (now - gen.workStart) or 0
			if gen.jumpFromZero and elapsed <= CHEAT.generatorFastTime and (now - generatorMonitorStart) >= CHEAT.generatorWarmup then
				local attributed = attributeGeneratorPlayers(gen, token, now)
				for _, p in ipairs(attributed) do
					registerGeneratorCompletion(p, token, now, elapsed)
				end
			end
		end
		gen.done = done
		gen.counter = counter
		if done or counter <= 0 then gen.workStart = nil end
		return
	end

	if not gen.seen then
		gen.seen = true
		gen.done = done
		gen.counter = counter
		gen.sawZeroCounter = counter <= 0
		gen.workStart = (not done and counter > 0) and now or nil
		gen.jumpFromZero = false
		gen.occupantSeen = {}
		for _, uid in ipairs(uids) do
			gen.occupantSeen[uid] = now
		end
		return
	end

	if not done then
		if gen.done then
			gen.done = false
			gen.workStart = nil
			gen.occupantSeen = {}
			gen.sawZeroCounter = false
			gen.jumpFromZero = false
		end
		for _, uid in ipairs(uids) do
			gen.occupantSeen[uid] = now
		end
		if counter <= 0 then
			gen.sawZeroCounter = true
		end
		if counter > 0 and gen.workStart == nil then
			gen.workStart = now
			if (gen.counter or 0) <= 0 and counter >= maxCounter then
				gen.jumpFromZero = true
			end
		end
		-- impossible progress jump: 0 -> near max in one sample
		if (gen.counter or 0) <= 0 and counter >= (maxCounter * 0.95) and maxCounter > 0 then
			gen.jumpFromZero = true
			if gen.workStart == nil then gen.workStart = now end
		end
		if gen.counter > 0 and counter <= 0 and #uids == 0 then
			gen.workStart = nil
			gen.occupantSeen = {}
		end
	else
		if not gen.done then
			local elapsed = gen.workStart and (now - gen.workStart) or 0
			local instant = gen.workStart == nil
			if gen.jumpFromZero then
				elapsed = 0
				instant = true
			end
			local eligible = gen.sawZeroCounter and (now - generatorMonitorStart) >= CHEAT.generatorWarmup
			if eligible and (instant or elapsed <= CHEAT.generatorFastTime) then
				local attributed = attributeGeneratorPlayers(gen, token, now)
				for _, p in ipairs(attributed) do
					registerGeneratorCompletion(p, token, now, elapsed)
				end
			end
		end
		gen.done = true
		gen.workStart = nil
		gen.occupantSeen = {}
		gen.sawZeroCounter = false
		gen.jumpFromZero = false
	end
	gen.counter = counter
end

local function stepGenerators(now)
	local props = generatorProps
	if props == nil or now - lastInstanceScan >= 2 then
		props = refreshGeneratorProps() or props
	end
	if type(props) ~= "table" then
		return
	end
	scanGeneratorInstances(now)
	local gCount = 0
	for _ in pairs(generatorInstances) do gCount = gCount + (1) end
	detectorStatus.generatorCount = gCount
	detectorStatus.lastGeneratorScan = now
	for _, bag in pairs(props) do
		if type(bag) == "table" then
			for token, obj in pairs(bag) do
				if type(token) == "number" and type(obj) == "table" and type(obj.GetAll) == "function" then
					local okSnapshot, snapshot = pcall(obj.GetAll, obj)
					if okSnapshot and type(snapshot) == "table"
						and type(snapshot.Counter) == "number"
						and type(snapshot.MaxCounter) == "number"
						and type(snapshot.Occupants) == "table" then
						local gen = generatorState[token]
						if not gen then
							gen = {
								seen = false,
								done = false,
								counter = 0,
								workStart = nil,
								occupantSeen = {},
								sawZeroCounter = false,
								jumpFromZero = false,
							}
							generatorState[token] = gen
						end
						processGeneratorSnapshot(token, gen, snapshot, now)
					end
				end
			end
		end
	end
end

local function getNetworkTable()
	if networkTable then
		return networkTable
	end
	local okRequire, net = pcall(function()
		return require(ReplicatedStorage.Modules.Network.Network)
	end)
	if not okRequire or type(net) ~= "table" then
		detectorStatus.networkHooks = "Network module unavailable"
		return nil
	end
	if type(debug) ~= "table" or type(debug.getupvalue) ~= "function" then
		detectorStatus.networkHooks = "debug.getupvalue unavailable"
		return nil
	end
	local okUpvalue, tbl = pcall(debug.getupvalue, net.SetConnection, 1)
	if not okUpvalue or type(tbl) ~= "table" then
		detectorStatus.networkHooks = "upvalue read failed"
		return nil
	end
	networkTable = tbl
	detectorStatus.networkHooks = "ready (hooking)"
	return tbl
end

local function installNetworkHook(name, handler)
	local tbl = getNetworkTable()
	if not tbl then
		return
	end
	local entry = tbl[name]
	if type(entry) ~= "table" then
		return
	end
	local existing = networkHooks[name]
	if existing and entry.Callback == existing.wrapper then
		return
	end
	local original = entry.Callback
	if type(original) ~= "function" then
		return
	end
	local wrapper
	wrapper = function(...)
		pcall(handler, ...)
		return original(...)
	end
	entry.Callback = wrapper
	networkHooks[name] = { wrapper = wrapper, original = original, entry = entry }
end

local function onLocalHit(total, vector, flagA, flagB)
	if not running or not isRoundActive() then
		return
	end
	local now = os.clock()
	local localCharacter = LocalPlayer.Character
	local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
	local localHumanoid = localCharacter and localCharacter:FindFirstChildOfClass("Humanoid")
	if not localRoot or not localHumanoid or localHumanoid.Health <= 0 then
		return
	end
	local hitPosition = toVector3(vector)
	if not hitPosition then
		return
	end
	local victim = findCharacterNear(hitPosition, 7)
	if not victim or victim == LocalPlayer then
		return
	end
	local victimRoot = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not victimRoot or not camera then
		return
	end
	local distance = (victimRoot.Position - localRoot.Position).Magnitude
	if distance <= 4 then
		return
	end
	local cameraOffset = angleBetween(camera.CFrame.LookVector, victimRoot.Position - camera.CFrame.Position)
	if cameraOffset <= 62 then
		return
	end
	local list = localAimHits
	list[#list + 1] = { time = now, text = string.format("Hit %s while camera was %.0f deg away (silent aim)", victim.Name, cameraOffset) }
	while #list > 0 and now - list[1].time > 20 do
		table.remove(list, 1)
	end
	if #list >= 2 then
		pushEvidence(getCheatState(LocalPlayer), "aim-silent", 4, list[#list].text)
		localAimHits = {}
	end
end

local function onStatusDamage(amount, vector)
	if not running or not isRoundActive() then
		return
	end
	local now = os.clock()
	local hitPosition = toVector3(vector)
	if not hitPosition then
		return
	end
	local victim = findCharacterNear(hitPosition, 7)
	if not victim then
		return
	end
	local victimRoot = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
	if not victimRoot then
		return
	end
	local playersFolder = workspace:FindFirstChild("Players")
	local killerFolder = playersFolder and playersFolder:FindFirstChild("Killers")
	if not killerFolder then
		return
	end
	local nearbyCount = 0
	local candidate, candidateDistance = nil, math.huge
	for _, model in ipairs(killerFolder:GetChildren()) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local distance = (root.Position - victimRoot.Position).Magnitude
			if distance <= 40 then
				nearbyCount = nearbyCount + (1)
			end
			local killer = Players:GetPlayerFromCharacter(model)
			if killer and killer ~= victim and distance <= 32 and distance < candidateDistance then
				candidateDistance = distance
				candidate = { player = killer, root = root }
			end
		end
	end
	if nearbyCount ~= 1 or not candidate or candidate.player == LocalPlayer then
		return
	end
	local look = candidate.root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local toVictim = Vector3.new(victimRoot.Position.X - candidate.root.Position.X, 0, victimRoot.Position.Z - candidate.root.Position.Z)
	if flatLook.Magnitude < 0.01 or toVictim.Magnitude < 1.5 then
		return
	end
	local offset = angleBetween(flatLook, toVictim)
	if offset < 110 then
		return
	end
	local killerId = candidate.player.UserId
	local list = remoteAimHits[killerId]
	if not list then
		list = {}
		remoteAimHits[killerId] = list
	end
	list[#list + 1] = { time = now, text = string.format("Hit %s while facing %.0f deg away (aimlock/silent aim)", victim.Name, offset) }
	while #list > 0 and now - list[1] > 10 do
		table.remove(list, 1)
	end
	if #list >= 3 then
		ensureSessionState(candidate.player)
		pushEvidence(getCheatState(candidate.player), "aim-remote", 4, list[#list].text)
		remoteAimHits[killerId] = {}
	end
end

local function onGuestParry(playerName)
	local player = Players:FindFirstChild(playerName)
	if not player then return end
	local now = os.clock()
	ensureSessionState(player)
	local st = getCheatState(player)
	local list = st.parryTimes
	list[#list + 1] = now
	while #list > 0 and now - list[1] > CHEAT.parryWindow do table.remove(list, 1) end
	if #list >= CHEAT.parryCount then
		pushEvidence(st, "auto-block", 4, string.format("Auto block / perfect parry abuse: %d successful Guest 1337 parries in %ds", #list, CHEAT.parryWindow))
	end
end

local function onGuestChargeHit(playerName)
	local player = Players:FindFirstChild(playerName)
	if not player then return end
	local now = os.clock()
	ensureSessionState(player)
	local st = getCheatState(player)
	local list = st.chargeTimes
	list[#list + 1] = now
	while #list > 0 and now - list[1] > CHEAT.chargeWindow do table.remove(list, 1) end
	if #list >= CHEAT.chargeCount then
		pushEvidence(st, "charge-abuse", 3, string.format("Guest 1337 charge hits triggered %d times in %ds (abnormal)", #list, CHEAT.chargeWindow))
	end
end

local function onEntangled(...)
	-- entanglement landed/triggered; mark current killer window for aim analysis
	local killer = getKillerPlayer()
	if killer then
		markAbilityWindow(killer, "entanglement", 2.5)
		ensureSessionState(killer)
	end
end

local function onCreateProjectile(...)
	local killer = getKillerPlayer()
	if killer then
		-- mass infection is a projectile ability (1x1x1x1); mark a short window
		markAbilityWindow(killer, "massinfection", 2.0)
		ensureSessionState(killer)
	end
end

local function onUseActorAbility(...)
	local killer = getKillerPlayer()
	if killer then
		-- generic ability use marker
		markAbilityWindow(killer, "ability", 1.5)
	end
end

local function scanAndHookNamedRemotes()
	local tbl = getNetworkTable()
	if not tbl then return end
	for name, entry in pairs(tbl) do
		if type(name) == "string" and type(entry) == "table" and type(entry.Callback) == "function" then
			local parryName = string.match(name, "^(.*)1337ParryIcon$")
			if parryName and parryName ~= "" and not networkHooks[name] then
				installNetworkHook(name, function()
					onGuestParry(parryName)
				end)
			end
			local chargeName = string.match(name, "^(.*)On1337ChargeHit$")
			if chargeName and chargeName ~= "" and not networkHooks[name] then
				installNetworkHook(name, function()
					onGuestChargeHit(chargeName)
				end)
			end
		end
	end
end

local function getPlayingAnimationNames(humanoid)
	local names = {}
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then return names end
	local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
	if not ok or type(tracks) ~= "table" then return names end
	for _, track in ipairs(tracks) do
		local anim = track.Animation
		local n = (anim and anim.Name) or track.Name or ""
		if n ~= "" then
			names[#names + 1] = string.lower(n)
		end
	end
	return names
end

local function hasAnimName(names, needle)
	needle = string.lower(needle)
	for _, n in ipairs(names) do
		if string.find(n, needle, 1, true) then
			return true
		end
	end
	return false
end

local function nearestSurvivorTo(position, ignorePlayer)
	local best, bestDist = nil, math.huge
	local playersFolder = workspace:FindFirstChild("Players")
	local survFolder = playersFolder and playersFolder:FindFirstChild("Survivors")
	if not survFolder then return nil, nil end
	for _, model in ipairs(survFolder:GetChildren()) do
		local p = Players:GetPlayerFromCharacter(model)
		if p and p ~= ignorePlayer then
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local d = (root.Position - position).Magnitude
				if d < bestDist then
					bestDist = d
					best = { player = p, root = root, hum = hum, model = model }
				end
			end
		end
	end
	return best, bestDist
end

local function getModelName(player)
	local char = player and player.Character
	return char and char.Name or ""
end

local function scanSuspiciousCharacterObjects(character)
	local bad = {}
	if not character then return bad end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("LocalScript") or d:IsA("Script") or d:IsA("ModuleScript") then
			local n = string.lower(d.Name)
			local suspicious = string.find(n, "hack", 1, true) or string.find(n, "exploit", 1, true) or string.find(n, "cheat", 1, true)
				or string.find(n, "fly", 1, true) or string.find(n, "noclip", 1, true) or string.find(n, "aimbot", 1, true)
				or string.find(n, "esp", 1, true) or string.find(n, "infinite", 1, true) or string.find(n, "speedhack", 1, true)
				or string.find(n, "bypass", 1, true) or string.find(n, "dex", 1, true) or string.find(n, "backdoor", 1, true)
			if suspicious then
				bad[#bad + 1] = d.ClassName .. ":" .. d.Name
			end
		elseif d:IsA("Tool") then
			local n = string.lower(d.Name)
			if string.find(n, "btools", 1, true) or string.find(n, "exploit", 1, true) or string.find(n, "hack", 1, true) then
				bad[#bad + 1] = "Tool:" .. d.Name
			end
		end
		if #bad >= 6 then break end
	end
	return bad
end

local function sampleCharacter(player, now)
	ensureSessionState(player)
	local state = getCheatState(player)
	local character = player.Character
	if character ~= state.character then
		state.character = character
		state.root = nil
		state.humanoid = nil
		state.lastPosition = nil
		state.lastTime = now
		state.lastLook = nil
		state.lookSnaps = {}
		state.abilitySamples = {}
		state.lastHealth = nil
		state.lastMaxHealth = nil
		state.voidRush = nil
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
		state.lastLook = nil
		state.abilitySamples = {}
		state.voidRush = nil
		return
	end

	local role = getRole(player)
	local pos = root.Position
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local vel = root.AssemblyLinearVelocity
	local flatSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local prevPos = state.lastPosition
	local prevTime = state.lastTime
	local dt = now - prevTime
	state.lastPosition = pos
	state.lastTime = now

	-- movement cheat checks (ALL players, observable from character/root)
	local roundActive = isRoundActive()
	-- suspicious exploit-like objects in character (useful when visible)
	if roundActive and (now - (state.lastObjScan or 0)) > 3 then
		state.lastObjScan = now
		local bad = scanSuspiciousCharacterObjects(character)
		if #bad > 0 then
			pushEvidence(state, "suspicious-objects", 4, "Suspicious objects in character: " .. table.concat(bad, ", "))
		end
	end
	if roundActive and prevPos and dt >= 0.03 and dt <= 0.5 then
		local delta = pos - prevPos
		local horizontal = Vector3.new(delta.X, 0, delta.Z).Magnitude
		local vertical = delta.Y
		local speed = horizontal / dt
		local vy = vel.Y
		local animNames = getPlayingAnimationNames(humanoid)

		-- teleport / blink
		if dt <= CHEAT.teleportMaxDt and horizontal >= CHEAT.teleportStuds and speed >= 90 then
			-- ignore likely round transitions / legit rush abilities
			local absurd = horizontal >= 120 or speed >= 180
			local repeated = (now - (state.lastTeleportFlag or 0)) < 8
			local rushLike = speedBoostAbility or hasVoidRushState or (role == "Killers" and string.find(modelLower, "noli", 1, true) ~= nil and speed >= 60)
			if (not rushLike) and (absurd or repeated or horizontal >= CHEAT.teleportStuds) then
				if (now - (state.lastTeleportFlag or 0)) > 2 then
					state.lastTeleportFlag = now
					local sev = (horizontal >= 120 or speed >= 220) and 5 or 4
					pushEvidence(state, "teleport", sev, string.format("Teleport/blink: moved %.0f studs in %.2fs (%.0f studs/s)%s", horizontal, dt, speed, absurd and " [extreme]" or ""))
				end
			end
		end

		-- speed hack (sustained) with legit-ability allowances
		local role = getRole(player)
		local modelLower = string.lower(getModelName(player))
		local ws = humanoid.WalkSpeed
		if type(ws) ~= "number" then ws = 16 end
		local humState = humanoid:GetState()
		local stunnedOrPhysics = humState == Enum.HumanoidStateType.Physics or humState == Enum.HumanoidStateType.PlatformStanding
		local isNoliRush = false
		local speedBoostAbility = false
		local hasVoidRushState = character:GetAttribute("VoidRushState") ~= nil
		for _, an in ipairs(animNames) do
			local a = string.lower(an)
			if string.find(a, "voidrush", 1, true) or string.find(a, "void rush", 1, true) then
				isNoliRush = true
				speedBoostAbility = true
			end
			-- common Forsaken speed/charge/dash/leap abilities (legit)
			if string.find(a, "charge", 1, true) or string.find(a, "dash", 1, true) or string.find(a, "leap", 1, true)
				or string.find(a, "lunge", 1, true) or string.find(a, "rush", 1, true) or string.find(a, "sprint", 1, true)
				or string.find(a, "hustle", 1, true) or string.find(a, "devour", 1, true) or string.find(a, "enrage", 1, true) then
				speedBoostAbility = true
			end
		end
		if hasVoidRushState then
			speedBoostAbility = true
			if role == "Killers" and string.find(modelLower, "noli", 1, true) ~= nil then
				isNoliRush = true
			end
		end
		if role == "Killers" and string.find(modelLower, "noli", 1, true) ~= nil and flatSpeed >= 35 then
			isNoliRush = true
			speedBoostAbility = true
		end
		-- WalkSpeed is the best baseline (includes many legit boosts). Add margin for sprint/lag.
		local baseLimit = math.max(ws * 1.8 + 8, (role == "Killers") and 34 or 32)
		if speedBoostAbility then baseLimit = math.max(baseLimit, ws * 2.2 + 15, 60) end
		if isNoliRush then baseLimit = math.max(baseLimit, 120) end
		local speedLimit = baseLimit
		-- extreme = much faster than both walk speed and normal cap
		local extreme = (speed >= CHEAT.speedExtremeLimit and speed > ws * 2.5 and not isNoliRush and not speedBoostAbility)
		local over = (not stunnedOrPhysics) and (not isNoliRush) and speed >= speedLimit and speed > (ws * 1.6 + 10)
		if over or extreme then
			state.speedBurstTime = (state.speedBurstTime or 0) + dt
			if speed > (state.speedMaxSeen or 0) then state.speedMaxSeen = speed end
		else
			state.speedBurstTime = math.max(0, (state.speedBurstTime or 0) - dt * 0.5)
			if state.speedBurstTime <= 0 then state.speedMaxSeen = 0 end
		end
		if (state.speedBurstTime or 0) >= CHEAT.speedFlagTime and (now - (state.lastSpeedFlag or 0)) > 3 then
			state.lastSpeedFlag = now
			local peak = math.max(speed, state.speedMaxSeen or speed)
			local sev = (peak >= CHEAT.speedExtremeLimit and peak > ws * 2.5) and 5 or 4
			local roleText = role or "Unknown role"
			pushEvidence(state, "speed", sev, string.format("Speed hack (%s): %.0f studs/s sustained for %.1fs (WalkSpeed %.1f, limit ~%.0f)%s", roleText, peak, state.speedBurstTime, ws, speedLimit, speedBoostAbility and " [ability boost excluded where known]" or ""))
			state.speedBurstTime = 0
		end
		if extreme and (now - (state.lastSpeedFlag or 0)) > 3 then
			state.lastSpeedFlag = now
			pushEvidence(state, "speed-extreme", 5, string.format("Extreme movement speed: %.0f studs/s (WalkSpeed %.1f, role: %s)", speed, ws, tostring(role or "Unknown")))
		end

		-- ground check (used by stamina proxy + fly)
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }
		local ray = workspace:Raycast(root.Position, Vector3.new(0, -60, 0), rayParams)
		local groundDist = ray and (root.Position.Y - ray.Position.Y) or 999
		local grounded = groundDist <= CHEAT.flyMaxGroundDist or humanoid.FloorMaterial ~= Enum.Material.Air

		-- stamina proxy for OTHER players (heuristic, backup) + rough stamina estimate
		-- Survivor: ~10s from 100 stamina; Killer: ~11s from 110 stamina.
		if player ~= LocalPlayer and grounded and not stunnedOrPhysics then
			local sprintLike = speed >= math.max(ws * 1.25, 20) and speed >= 20 and humanoid.MoveDirection.Magnitude > 0.1
			local maxSt = (role == "Killers") and 110 or 100
			local drainRate = (role == "Killers") and (110 / 11) or (100 / 10) -- ~10 per sec
			local regenRate = (role == "Killers") and 21 or 20
			if state.estStamina == nil then state.estStamina = maxSt end
			if sprintLike and not speedBoostAbility then
				state.sprintProxyTime = (state.sprintProxyTime or 0) + dt
				state.sprintProxyMax = math.max(state.sprintProxyMax or 0, speed)
				state.estStamina = math.max(0, (state.estStamina or maxSt) - drainRate * dt)
			else
				-- decay slowly when not sprinting (real stamina regens / stopped)
				state.sprintProxyTime = math.max(0, (state.sprintProxyTime or 0) - dt * 0.8)
				if state.sprintProxyTime <= 0 then state.sprintProxyMax = 0 end
				state.estStamina = math.min(maxSt, (state.estStamina or 0) + regenRate * dt * 0.35)
			end
			local expected = (role == "Killers") and 11.0 or 10.0
			local hard = expected + 2.5
			if (state.sprintProxyTime or 0) >= hard and (now - (state.lastSprintProxyFlag or 0)) > 8 then
				state.lastSprintProxyFlag = now
				local roleText = role or "Unknown role"
				pushEvidence(state, "stamina-proxy", 2, string.format("Possible infinite stamina (%s, proxy): sprint-like %.1fs (expected ~%.0fs, est.stamina ~%.0f/%.0f, peak %.0f)", roleText, state.sprintProxyTime, expected, state.estStamina or 0, maxSt, state.sprintProxyMax or speed))
				state.sprintProxyTime = expected * 0.6 -- keep tracking but avoid spam
			end
		end

		-- slow/stun bypass (WalkSpeed crushed but actual speed high)
		local abilitySpeedBypass = speedBoostAbility or isNoliRush or hasVoidRushState
		if grounded and not stunnedOrPhysics and ws <= 8 and speed >= 20 and humanoid.MoveDirection.Magnitude > 0.1 and not abilitySpeedBypass then
			if (now - (state.lastSlowBypassFlag or 0)) > 6 then
				state.lastSlowBypassFlag = now
				pushEvidence(state, "slow-bypass", 3, string.format("Slow/stun bypass: moving %.0f studs/s while WalkSpeed is %.1f (role: %s)", speed, ws, tostring(role or "Unknown")))
			end
		end

		-- fly / hover
		if grounded then
			state.airTime = 0
			state.lastGroundY = root.Position.Y
			state.lastGrounded = true
		else
			state.airTime = (state.airTime or 0) + dt
			state.lastGrounded = false
			local rising = vertical > 1.5 or vy > 8
			local hovering = math.abs(vy) < 3 and math.abs(vertical) < 1.0
			if state.airTime >= CHEAT.flyAirTime and (rising or hovering) and groundDist > 10 then
				if (now - (state.lastAirFlag or 0)) > 4 then
					state.lastAirFlag = now
					local mode = rising and "flying/rising in air" or "hovering in air"
					pushEvidence(state, "fly", 5, string.format("Fly/noclip movement: %s for %.1fs (%.1f studs above ground, vy=%.1f)", mode, state.airTime, groundDist, vy))
				end
			end
		end

		-- spinbot / insane turn rate
		local prevLook = state.lastLook
		if prevLook and flatLook.Magnitude > 0.01 and prevLook.Magnitude > 0.01 then
			local turn = angleBetween(flatLook, prevLook)
			local turnRate = turn / dt
			local winStart = state.spinWindowStart or now
			if now - winStart > CHEAT.spinWindow then
				state.spinWindowStart = now
				state.spinAccum = 0
			end
			if turnRate >= CHEAT.spinTurnRate then
				state.spinAccum = (state.spinAccum or 0) + dt
			else
				state.spinAccum = math.max(0, (state.spinAccum or 0) - dt * 0.5)
			end
			if (state.spinAccum or 0) >= 0.35 and (now - (state.lastSpinFlag or 0)) > 5 then
				state.lastSpinFlag = now
				pushEvidence(state, "spinbot", 4, string.format("Spinbot/aim jitter: turn rate ~%.0f deg/s sustained (%.2fs)", turnRate, state.spinAccum))
				state.spinAccum = 0
			end
		end
	end

	-- (HP check removed by request)

	-- replicated humanoid property anomalies (sometimes visible)
	do
		local ws = humanoid.WalkSpeed
		local jp = humanoid.JumpPower
		local roleNow = getRole(player)
		-- Forsaken defaults are usually around 12/normal jump; sprint handled by module, not WalkSpeed.
		-- flag only very extreme replicated values to avoid false positives from ability modifiers.
		local noliRush = (roleNow == "Killers") and (string.find(string.lower(getModelName(player)), "noli", 1, true) ~= nil)
		if type(ws) == "number" and ws >= 100 and not noliRush and (now - (state.lastWsFlag or 0)) > 8 then
			state.lastWsFlag = now
			pushEvidence(state, "walkspeed", 2, string.format("Abnormal replicated WalkSpeed: %.1f (role: %s) [replicated property, weak signal]", ws, tostring(roleNow or "Unknown")))
		end
		if type(jp) == "number" and jp >= 150 and (now - (state.lastWsFlag or 0)) > 8 then
			state.lastWsFlag = now
			pushEvidence(state, "jumppower", 3, string.format("Abnormal replicated JumpPower: %.1f (role: %s) [replicated property]", jp, tostring(roleNow or "Unknown")))
		end
	end

	-- facing snap / aimlock for non-local players (observable)
	if roundActive and player ~= LocalPlayer and prevPos and dt >= 0.03 and dt <= 0.5 then
		local prevLook = state.lastLook
		state.lastLook = flatLook
		if prevLook and flatLook.Magnitude > 0.01 and prevLook.Magnitude > 0.01 then
			local turn = angleBetween(flatLook, prevLook)
			if turn >= 35 and flatSpeed < 45 then
				local target = nil
				for _, other in ipairs(Players:GetPlayers()) do
					if other ~= player then
						local oc = other.Character
						local oroot = oc and oc:FindFirstChild("HumanoidRootPart")
						local oh = oc and oc:FindFirstChildOfClass("Humanoid")
						if oroot and oh and oh.Health > 0 and oc.Parent and (oc.Parent.Name == "Survivors" or oc.Parent.Name == "Killers") then
							local toTarget = Vector3.new(oroot.Position.X - pos.X, 0, oroot.Position.Z - pos.Z)
							if toTarget.Magnitude >= 8 and toTarget.Magnitude <= 220 then
								local before = angleBetween(prevLook, toTarget)
								local after = angleBetween(flatLook, toTarget)
								if after <= CHEAT.aimLockAngle and before >= turn + 10 then
									target = other.Name
									break
								end
							end
						end
					end
				end
				if target then
					local snaps = state.lookSnaps
					snaps[#snaps + 1] = now
					while #snaps > 0 and now - snaps[1] > CHEAT.aimLockWindow do table.remove(snaps, 1) end
					if #snaps >= CHEAT.aimLockCount then
						pushEvidence(state, "aim-snap", 4, string.format("Aimlock pattern: character snapped onto %s %dx without natural turn", target, #snaps))
						state.lookSnaps = {}
					end
				end
			end
		end
	else
		if flatLook.Magnitude > 0.01 then
			state.lastLook = flatLook
		end
	end

	if not roundActive then
		state.voidRush = nil
		state.abilitySamples = {}
		return
	end

	local animNames = getPlayingAnimationNames(humanoid)
	local isKiller = role == "Killers"
	local isSurvivor = role == "Survivors"
	local modelName = string.lower(getModelName(player))

	-- 1x1x1x1 aimbot check on MassInfection / Entanglement
	if isKiller then
		local usingMassAnim = hasAnimName(animNames, "massinfection")
		local usingEntAnim = hasAnimName(animNames, "entanglement") or hasAnimName(animNames, "entagle")
		local usingVoidRushAnim = hasAnimName(animNames, "voidrush") or hasAnimName(animNames, "void rush")

		-- cooldown bypass / abnormal ability spam (animation start count)
		local usingSlashAnim = hasAnimName(animNames, "slash") or hasAnimName(animNames, "swing") or hasAnimName(animNames, "m1")
		local usingDashAnim = hasAnimName(animNames, "dash") or hasAnimName(animNames, "charge")
		for _, key in ipairs({"massinfection", "entanglement", "voidrush", "slash", "dash"}) do
			local active = (key == "massinfection" and usingMassAnim)
				or (key == "entanglement" and usingEntAnim)
				or (key == "voidrush" and usingVoidRushAnim)
				or (key == "slash" and usingSlashAnim)
				or (key == "dash" and usingDashAnim)
			local gate = state.abilitySamples[key .. "_gate"]
			if active and not gate then
				state.abilitySamples[key .. "_gate"] = true
				local times = state.abilitySamples[key .. "_times"] or {}
				state.abilitySamples[key .. "_times"] = times
				times[#times + 1] = now
				local window = (key == "voidrush" and 18) or ((key == "slash" or key == "dash") and 10) or 12
				local limit = (key == "slash" and 8) or (key == "dash" and 6) or 4
				while #times > 0 and now - times[1] > window do table.remove(times, 1) end
				if #times >= limit then
					local labelName = (key == "massinfection" and "Mass Infection")
						or (key == "entanglement" and "Entanglement")
						or (key == "voidrush" and "Void Rush")
						or (key == "slash" and "Slash/M1")
						or "Dash/Charge"
					local sev = (key == "slash" or key == "dash") and 3 or 4
					pushEvidence(state, "cooldown-bypass", sev, string.format("%s used %d times in %ds (cooldown/animation spam)", labelName, #times, window))
					state.abilitySamples[key .. "_times"] = {}
				end
			elseif not active and gate then
				state.abilitySamples[key .. "_gate"] = false
			end
		end

		local is1x = string.find(modelName, "1x1x1x1", 1, true) ~= nil or string.find(modelName, "1x4", 1, true) ~= nil
		local entWindow = abilityWindowActive(player, "entanglement") or usingEntAnim
		local massWindow = abilityWindowActive(player, "massinfection") or usingMassAnim
		-- Only evaluate 1x1x1x1-specific aimlock proof when 1x or when explicit windows are active
		local usingMass = massWindow and (is1x or usingMassAnim or abilityWindowActive(player, "massinfection"))
		local usingEnt = entWindow and (is1x or usingEntAnim or abilityWindowActive(player, "entanglement"))

		if usingMass or usingEnt then
			local key = usingMass and "massinfection" or "entanglement"
			local sample = state.abilitySamples[key]
			if not sample then
				sample = { start = now, last = now, ticks = 0, lockTicks = 0, stillTicks = 0, target = nil, movingTargetTicks = 0 }
				state.abilitySamples[key] = sample
			end
			sample.last = now
			sample.ticks = sample.ticks + (1)
			if flatSpeed <= 3 then
				sample.stillTicks = sample.stillTicks + (1)
			end
			local surv, survDist = nearestSurvivorTo(pos, player)
			if surv and survDist <= 140 then
				sample.target = surv.player.Name
				local toTarget = Vector3.new(surv.root.Position.X - pos.X, 0, surv.root.Position.Z - pos.Z)
				local aimErr = angleBetween(flatLook, toTarget)
				local survVel = surv.root.AssemblyLinearVelocity
				local survMove = Vector3.new(survVel.X, 0, survVel.Z).Magnitude
				if aimErr <= 6 and survDist >= 8 then
					sample.lockTicks = sample.lockTicks + (1)
					if survMove > 4 then
						sample.movingTargetTicks = (sample.movingTargetTicks or 0) + 1
					end
				end
			end
			local duration = now - sample.start
			if duration >= 0.8 and sample.ticks >= 6 then
				local lockRatio = sample.lockTicks / math.max(1, sample.ticks)
				local stillRatio = sample.stillTicks / math.max(1, sample.ticks)
				local movingTarget = (sample.movingTargetTicks or 0) >= 3
				if stillRatio >= 0.7 and lockRatio >= 0.8 and movingTarget then
					local abilityName = usingMass and "Mass Infection" or "Entanglement"
					pushEvidence(state, "aimbot-1x4", 5, string.format("Aimbot lock during %s (1x1x1x1): stood still and tracked %s perfectly for %.1fs", abilityName, sample.target or "survivor", duration))
					state.abilitySamples[key] = nil
				elseif duration > 2.2 then
					state.abilitySamples[key] = nil
				end
			end
		else
			state.abilitySamples.massinfection = nil
			state.abilitySamples.entanglement = nil
		end
	end

	-- Guest 1337 block abuse / fake block spam
	if isSurvivor then
		local usingBlock = hasAnimName(animNames, "block")
		local gate = state.abilitySamples.block_gate
		if usingBlock and not gate then
			state.abilitySamples.block_gate = true
			local times = state.abilitySamples.block_times or {}
			state.abilitySamples.block_times = times
			times[#times + 1] = now
			while #times > 0 and now - times[1] > 15 do table.remove(times, 1) end
			if #times >= 5 then
				pushEvidence(state, "fake-block", 4, string.format("Guest 1337 fake/auto block spam: block used %d times in 15s", #times))
				state.abilitySamples.block_times = {}
			end
		elseif not usingBlock and gate then
			state.abilitySamples.block_gate = false
		end
	end

	-- Noli Void Rush control bypass
	if isKiller then
		local rushingAnim = hasAnimName(animNames, "voidrush") or hasAnimName(animNames, "void rush")
		local isNoli = string.find(modelName, "noli", 1, true) ~= nil
		local rushSpeed = isNoli and flatSpeed >= 28
		local rushing = rushingAnim or (rushSpeed and (state.voidRush ~= nil or (humanoid.MoveDirection.Magnitude > 0.1 and flatSpeed >= 35)))
		if rushing then
			local vr = state.voidRush
			if not vr then
				vr = { start = now, last = now, lastLook = flatLook, maxTurnRate = 0, highControlTime = 0, samples = 0 }
				state.voidRush = vr
			end
			local dt2 = math.max(0.03, now - vr.last)
			local turn = 0
			if vr.lastLook and vr.lastLook.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
				turn = angleBetween(vr.lastLook, flatLook)
			end
			vr.lastLook = flatLook
			vr.last = now
			vr.samples = vr.samples + (1)
			local turnRate = turn / dt2
			if turnRate > vr.maxTurnRate then vr.maxTurnRate = turnRate end
			local rushTime = now - vr.start
			local controlPercent = math.clamp((turnRate / 180) * 100, 0, 100)
			-- legit Void Rush loses control as it goes; cheater keeps high control late into rush
			if rushTime >= 1.5 and flatSpeed >= 24 and turnRate >= 140 then
				vr.highControlTime = vr.highControlTime + (dt2)
			else
				vr.highControlTime = math.max(0, vr.highControlTime - dt2 * 0.5)
			end
			if rushTime >= CHEAT.voidRushMinTime and vr.highControlTime >= 0.8 and vr.maxTurnRate >= 160 then
				pushEvidence(state, "noli-voidrush", 5, string.format("Noli Void Rush control bypass: control stayed high (~%.0f%%) after %.1fs rush (should drop to 0)", math.clamp((vr.maxTurnRate / 180) * 100, 0, 100), rushTime))
				vr.highControlTime = 0
			end
		else
			state.voidRush = nil
		end
	end
end

local function stepAimLock()
	if not running or IS_TOUCH then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		aimMonitor.lastLook = nil
		return
	end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not isRoundActive() or camera.CameraSubject ~= humanoid then
		aimMonitor.lastLook = nil
		aimMonitor.snapTimes = {}
		return
	end
	local look = camera.CFrame.LookVector
	local previousLook = aimMonitor.lastLook
	aimMonitor.lastLook = look
	if not previousLook then
		return
	end
	local change = angleBetween(previousLook, look)
	if change < 8 then
		return
	end
	local lastInput = UserInputService:GetLastInputType()
	if lastInput == Enum.UserInputType.Gamepad1 or lastInput == Enum.UserInputType.Gamepad2
		or lastInput == Enum.UserInputType.Gamepad3 or lastInput == Enum.UserInputType.Gamepad4 then
		return
	end
	local okDelta, mouseDelta = pcall(function() return UserInputService:GetMouseDelta() end)
	if not okDelta or typeof(mouseDelta) ~= "Vector2" or mouseDelta.Magnitude > 4 then
		return
	end
	local cameraPosition = camera.CFrame.Position
	local lockedName = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local otherCharacter = p.Character
			local root = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
			local otherHumanoid = otherCharacter and otherCharacter:FindFirstChildOfClass("Humanoid")
			if root and otherHumanoid and otherHumanoid.Health > 0 and otherCharacter.Parent then
				local parentName = otherCharacter.Parent.Name
				if parentName == "Survivors" or parentName == "Killers" then
					local toTarget = (root.Position + Vector3.new(0, 1, 0)) - cameraPosition
					if toTarget.Magnitude < 320 then
						local errorNow = angleBetween(look, toTarget)
						local errorBefore = angleBetween(previousLook, toTarget)
						if errorNow <= 4 and errorBefore >= change + 3 then
							lockedName = p.Name
							break
						end
					end
				end
			end
		end
	end
	if not lockedName then
		return
	end
	local now = os.clock()
	local snaps = aimMonitor.snapTimes
	snaps[#snaps + 1] = now
	while #snaps > 0 and now - snaps[1] > CHEAT.aimLockWindow do table.remove(snaps, 1) end
	if #snaps >= CHEAT.aimLockCount then
		ensureSessionState(LocalPlayer)
		pushEvidence(getCheatState(LocalPlayer), "aim-lock-local", 4, string.format("Local aimlock: camera snapped onto %s without mouse movement %dx", lockedName, #snaps))
		aimMonitor.snapTimes = {}
	end
end

local function cheatTick()
	if not running then
		return
	end
	local now = os.clock()
	if now - lastHookAttempt >= 1 then
		lastHookAttempt = now
		detectorStatus.lastHookAttempt = now
		installNetworkHook("Hit", onLocalHit)
		installNetworkHook("StatusDamage", onStatusDamage)
		installNetworkHook("Entangled", onEntangled)
		installNetworkHook("CreateProjectile", onCreateProjectile)
		installNetworkHook("ProjectileEvent", function(...) end) -- keep wrapped if present for future extension
		installNetworkHook("UseActorAbility", onUseActorAbility)
		scanAndHookNamedRemotes()
		local hookCount = 0
		for _ in pairs(networkHooks) do hookCount = hookCount + (1) end
		if networkTable then
			detectorStatus.networkHooks = "active"
		elseif detectorStatus.networkHooks == "not checked" then
			detectorStatus.networkHooks = "unavailable (movement/anim checks still active)"
		end
		detectorStatus.activeHooks = hookCount
	end
	stepGenerators(now)
end

local function getCheatReport(player, data)
	ensureSessionState(player)
	local state = getCheatState(player)
	local now = os.clock()
	local reasons = {}
	local evidence = {}
	local score = 0
	local byKind = {}
	local function consider(weight, text, kind, t)
		if kind then
			byKind[kind] = (byKind[kind] or 0) + 1
		end
		for _, existing in ipairs(reasons) do
			if existing == text then
				return
			end
		end
		reasons[#reasons + 1] = text
		score = score + (weight)
		evidence[#evidence + 1] = { text = text, weight = weight, kind = kind or "unknown", age = t and math.max(0, math.floor(now - t)) or 0 }
	end
	local kept = {}
	for _, event in ipairs(state.events) do
		if now - event.time <= CHEAT.evidenceTtl then
			kept[#kept + 1] = event
			consider(event.weight, event.text, event.kind, event.time)
		end
	end
	state.events = kept
	table.sort(evidence, function(a,b) if a.weight == b.weight then return a.age < b.age end return a.weight > b.weight end)

	local remembered = isRememberedCheater(player.UserId)

	local verdict, label, colorKey
	if score == 0 then
		if remembered then
			-- Tag stays, but reasons are cleared on rejoin/new encounter.
			verdict, label, colorKey = "cheating", "Cheater (flagged earlier, watching for new evidence)", "red"
		else
			verdict, label, colorKey = "clean", "No cheat signs", "green"
		end
	elseif score <= 2 then
		if remembered then
			verdict, label, colorKey = "cheating", "Cheater (new evidence added)", "red"
		else
			verdict, label, colorKey = "suspicious", "Suspicious activity", "gold"
		end
	else
		verdict, label, colorKey = "cheating", "Cheat proof detected", "red"
	end

	-- Persist/update memory. Keep cheater tag, but store only latest/current reasons.
	if verdict == "cheating" then
		local proof = {}
		for _, reason in ipairs(reasons) do
			proof[#proof + 1] = reason
		end
		local prev = rememberedCheaters[tostring(player.UserId)]
		local shouldSave = false
		if not prev or prev.flagged ~= true then
			shouldSave = true
		else
			local oldSerialized = table.concat(prev.reasons or {}, "|")
			local newSerialized = table.concat(proof, "|")
			if newSerialized ~= oldSerialized or prev.name ~= player.Name then
				shouldSave = true
			end
		end
		if shouldSave then
			rememberedCheaters[tostring(player.UserId)] = {
				userId = player.UserId,
				name = player.Name,
				flagged = true,
				reasons = proof, -- latest reasons for this encounter/session
				time = os.time(),
			}
			saveCheaterMemory()
		end
		remembered = true
	end

	return {
		verdict = verdict,
		label = label,
		colorKey = colorKey,
		score = score,
		reasons = reasons,
		remembered = remembered,
		evidence = evidence,
		kindCounts = byKind,
		status = detectorStatusLines(),
		checkedAt = os.time(),
	}
end

local function isPlayerFlagged(player)
	if isRememberedCheater(player.UserId) then
		return true
	end
	local state = cheatStates[player.UserId]
	if not state then
		return false
	end
	local now = os.clock()
	local score = 0
	for _, event in ipairs(state.events) do
		if now - event.time <= CHEAT.evidenceTtl then
			score = score + (event.weight)
		end
	end
	return score >= 3
end

-- Initialize existing players for this runtime session.
for _, p in ipairs(Players:GetPlayers()) do
	ensureSessionState(p)
end

track(Players.PlayerAdded:Connect(function(player)
	-- New encounter (join/rejoin): clear reasons but keep remembered cheater tag.
	clearPlayerSessionEvidence(player)
	ensureSessionState(player)
end))

track(Players.PlayerRemoving:Connect(function(player)
	-- Leaving: clear active reasons so next meet starts clean, keep remembered tag in memory.
	clearPlayerSessionEvidence(player)
end))

track(RunService.Heartbeat:Connect(function()
	pcall(stepStaminaMonitor)
	pcall(cheatTick)
end))

track(RunService.RenderStepped:Connect(function()
	pcall(stepAimLock)
end))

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
		welcomeBadge = false,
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
		ownedEmotes = {},
		ownedPacks = {},
		ownedGamepasses = {},
	}

	local playerData = player:FindFirstChild("PlayerData")
	local leaderstats = player:FindFirstChild("leaderstats")
	data.malice = readNumber(leaderstats, "KillerChance", 0)
	data.money = readNumber(leaderstats, "Money", 0)

	local welcomeCache = _G.__ForsakenWelcomeCache
	if type(welcomeCache) ~= "table" then
		welcomeCache = {}
		_G.__ForsakenWelcomeCache = welcomeCache
	end
	local cachedWelcome = welcomeCache[player.UserId]
	if cachedWelcome ~= nil then
		data.welcomeBadge = cachedWelcome == true
	else
		local okWelcome, hasWelcome = pcall(function()
			return BadgeService:UserHasBadgeAsync(player.UserId, WELCOME_BADGE_ID)
		end)
		if okWelcome then
			data.welcomeBadge = hasWelcome == true
			welcomeCache[player.UserId] = data.welcomeBadge
		end
	end
	if firstEntry then
	end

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
	local function collectPurchasedNames(folder)
		local out = {}
		if not folder then return out end
		for _, child in ipairs(folder:GetChildren()) do
			out[#out + 1] = child.Name
		end
		table.sort(out)
		return out
	end
	data.ownedEmotes = collectPurchasedNames(purchased and purchased:FindFirstChild("Emotes"))
	data.ownedPacks = collectPurchasedNames(purchased and purchased:FindFirstChild("Packs"))
	data.ownedGamepasses = collectPurchasedNames(purchased and purchased:FindFirstChild("Gamepasses"))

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

				local render = type(config.RenderImage) == "string" and config.RenderImage or nil
				if skinInfo.equippedId ~= "" then
					local skinConfig = getSkinConfig(kind, id, skinInfo.equippedId)
					if skinConfig and type(skinConfig.RenderImage) == "string" and skinConfig.RenderImage ~= "" then
						render = skinConfig.RenderImage
					end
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
					render = render,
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
		totalSurvivorLevels = totalSurvivorLevels + (character.level)
		if character.id == data.equippedSurvivor then
			data.equippedSurvivorInfo = character
		end
	end
	for _, character in ipairs(data.killers) do
		totalKillerLevels = totalKillerLevels + (character.level)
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
				categoryState.done = categoryState.done + (1)
				achievementDone = achievementDone + (1)
			end
			achievementTotal = achievementTotal + (1)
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
		tostring(data.welcomeBadge),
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
		data.cheat.label,
		data.cheat.score,
		tostring(data.cheat.remembered),
		#data.cheat.reasons,
	}
	for _, character in ipairs(data.survivors) do
		parts[#parts + 1] = table.concat({
			character.id, character.xp, character.equippedId, #character.ownedSkins, tostring(character.render),
		}, ":")
	end
	for _, character in ipairs(data.killers) do
		parts[#parts + 1] = table.concat({
			character.id, character.xp, character.equippedId, #character.ownedSkins, tostring(character.render),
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
	kv("Method", "Client-side Forsaken proof checks (stamina, generators, Guest 1337, 1x1x1x1, Noli)")
	add("")

	add("  [ GENERAL ]")
	add("  " .. SUB)
	kv("Time Played", formatDuration(data.timePlayed) .. "  (raw: " .. formatNumber(data.timePlayed) .. " sec)")
	kv("Malice", formatNumber(data.malice) .. "  (chance to become Killer)")
	kv("EXP Boost Time Left", formatDuration(data.expBoost))
	kv("Golden Candy Rounds", formatNumber(data.goldenCandy))
	kv("Equipped Survivor", equippedBrief(data.equippedSurvivorInfo, data.equippedSurvivor))
	kv("Equipped Killer", equippedBrief(data.equippedKillerInfo, data.equippedKiller))
	kv("Welcome To Hell", data.welcomeBadge and "Unlocked" or (data.loaded and "Not unlocked" or "Not unlocked / Unknown"))
	kv("First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Not unlocked / Unknown")
	kv("Last Seen (log)", data.lastSeen ~= "" and data.lastSeen or "Not unlocked / Unknown")
	kv("Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Not unlocked / Unknown")
	kv("Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default")
	kv("Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None")
	kv("Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None")
	kv("Owned Emotes (" .. #data.ownedEmotes .. ")", #data.ownedEmotes > 0 and table.concat(data.ownedEmotes, ", ") or "None")
	kv("Owned Packs (" .. #data.ownedPacks .. ")", #data.ownedPacks > 0 and table.concat(data.ownedPacks, ", ") or "None")
	kv("Owned Gamepasses (" .. #data.ownedGamepasses .. ")", #data.ownedGamepasses > 0 and table.concat(data.ownedGamepasses, ", ") or "None")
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
		keyCount = keyCount + (1)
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
			evidence = data.cheat.evidence or {},
			detectorStatus = data.cheat.status or {},
			method = "client_side_forsaken_movement_anim_network_analysis",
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
			welcomeToHellAchievement = data.welcomeBadge,
			firstSession = data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown",
			lastSeen = data.lastSeen ~= "" and data.lastSeen or "Unknown",
			onboardingProgressPercent = data.onboardingProgress,
			stickerPack = data.stickerPack ~= "" and data.stickerPack or "Default",
			equippedEmotes = emotes,
			emoteStickers = emoteStickers,
			ownedEmotes = (function() local t=jsonList() for _,v in ipairs(data.ownedEmotes) do t[#t+1]=v end return t end)(),
			ownedPacks = (function() local t=jsonList() for _,v in ipairs(data.ownedPacks) do t[#t+1]=v end return t end)(),
			ownedGamepasses = (function() local t=jsonList() for _,v in ipairs(data.ownedGamepasses) do t[#t+1]=v end return t end)(),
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
	row("General", "", "", "Welcome To Hell", data.welcomeBadge and "Unlocked" or (data.loaded and "Not unlocked" or "Not unlocked / Unknown"), "")
	row("General", "", "", "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown", "")
	row("General", "", "", "Last Seen", data.lastSeen ~= "" and data.lastSeen or "Unknown", "")
	row("General", "", "", "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown", "")
	row("General", "", "", "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default", "")
	row("General", "", "", "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None", "")
	row("General", "", "", "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None", "")
	row("General", "", "", "Owned Emotes (" .. #data.ownedEmotes .. ")", #data.ownedEmotes > 0 and table.concat(data.ownedEmotes, ", ") or "None", "")
	row("General", "", "", "Owned Packs (" .. #data.ownedPacks .. ")", #data.ownedPacks > 0 and table.concat(data.ownedPacks, ", ") or "None", "")
	row("General", "", "", "Owned Gamepasses (" .. #data.ownedGamepasses .. ")", #data.ownedGamepasses > 0 and table.concat(data.ownedGamepasses, ", ") or "None", "")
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
	add("**Proof count:** " .. formatNumber(#(data.cheat.reasons or {})) .. "  ")
	add("**Method:** Client-side Forsaken checks (movement for all players + stamina local + generators/network/abilities when available)")
	add("")
	if #(data.cheat.reasons or {}) > 0 then
		for _, reason in ipairs(data.cheat.reasons) do
			add("- " .. reason)
		end
	else
		if data.cheat.remembered then
			add("Cheater tag is saved. Old reasons were cleared (left/rejoined or new session). Watching for new proof...")
		else
			add("No cheat signs observed. Watching: speed/teleport/fly/spin/slow-bypass, stamina (local+proxy), generators, Guest 1337, 1x1x1x1, Noli, aim/animation/cooldown anomalies, suspicious character objects.")
		end
	end
	if data.cheat.status and #data.cheat.status > 0 then
		add("")
		add("**Detector status:**")
		for _, s in ipairs(data.cheat.status) do
			add("- " .. tostring(s))
		end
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
		{ "Welcome To Hell", data.welcomeBadge and "Unlocked" or "Not unlocked / Unknown" },
		{ "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown" },
		{ "Last Seen", data.lastSeen ~= "" and data.lastSeen or "Unknown" },
		{ "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown" },
		{ "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default" },
		{ "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None" },
		{ "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None" },
		{ "Owned Emotes (" .. #data.ownedEmotes .. ")", #data.ownedEmotes > 0 and table.concat(data.ownedEmotes, ", ") or "None" },
		{ "Owned Packs (" .. #data.ownedPacks .. ")", #data.ownedPacks > 0 and table.concat(data.ownedPacks, ", ") or "None" },
		{ "Owned Gamepasses (" .. #data.ownedGamepasses .. ")", #data.ownedGamepasses > 0 and table.concat(data.ownedGamepasses, ", ") or "None" },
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
			}
		end
		tableBlock({ "Character", "Level", "XP", "Level Progress", "Equipped Skin", "Skins" }, rows)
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
	{ id = "txt", label = "TXT", menu = "TXT  -  plain text", ext = "txt", builder = buildTextReport },
	{ id = "json", label = "JSON", menu = "JSON  -  structured data", ext = "json", builder = buildJsonReport },
	{ id = "csv", label = "CSV", menu = "CSV  -  spreadsheet table", ext = "csv", builder = buildCsvReport },
	{ id = "md", label = "MD", menu = "MD  -  Markdown report", ext = "md", builder = buildMarkdownReport },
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
    showcase = false,
    strongestUserId = nil,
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

local function computeStrengthScore(data)
    if not data then return 0 end
    local score = 0
    score = score + ((tonumber(data.killerWins) or 0) * 35)
    score = score + ((tonumber(data.survivorWins) or 0) * 20)
    score = score + ((tonumber(data.kills) or 0) * 8)
    score = score + ((tonumber(data.totalKillerLevels) or 0) * 4)
    score = score + ((tonumber(data.totalSurvivorLevels) or 0) * 2)
    score = score + ((tonumber(data.objectivesCompleted) or 0) * 1)
    score = score + (math.floor((tonumber(data.timePlayed) or 0) / 3600) * 6)
    score = score + ((tonumber(data.achievementsDone) or 0) * 2)
    return score
end

local function updateStrongestPlayer()
    local bestId, bestScore = nil, -1
    for _, p in ipairs(Players:GetPlayers()) do
        local ok, data = pcall(collect, p)
        if ok and data then
            local score = computeStrengthScore(data)
            if score > bestScore then
                bestScore = score
                bestId = p.UserId
            end
        end
    end
    state.strongestUserId = bestId
    state.strongestScore = bestScore
    return bestId
end

local guiParent
do
	local okHui, hui = pcall(function() return gethui and gethui() end)
	if okHui and typeof(hui) == "Instance" then
		guiParent = hui
	else
		local okPg, pg = pcall(function() return LocalPlayer:FindFirstChildOfClass("PlayerGui") end)
		guiParent = (okPg and pg) or game:GetService("CoreGui")
	end
end

local LOADING_IMAGE_B64 = [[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]]

local function decodeBase64(data)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local map = {}
    for i = 1, #alphabet do
        map[string.byte(alphabet, i)] = i - 1
    end
    data = string.gsub(data, "%s+", "")
    local out = {}
    local bits = 0
    local acc = 0
    for i = 1, #data do
        local b = string.byte(data, i)
        local v = map[b]
        if v ~= nil then
            acc = acc * 64 + v
            bits = bits + 6
            if bits >= 8 then
                bits = bits - 8
                local byte = math.floor(acc / (2 ^ bits)) % 256
                out[#out + 1] = string.char(byte)
                acc = acc % (2 ^ bits)
            end
        elseif b == 61 then
            break
        end
    end
    return table.concat(out)
end

local function resolveLoadingAsset()
    local userThumb = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=420&h=420"
    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
        return userThumb
    end
    local folder = "ForsakenStats"
    local path = folder .. "/loading_avatar.jpg"
    local ok = pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folder) then
            makefolder(folder)
        end
        local bytes = decodeBase64(LOADING_IMAGE_B64)
        writefile(path, bytes)
    end)
    if ok then
        local okAsset, asset = pcall(getcustomasset, path)
        if okAsset and type(asset) == "string" and asset ~= "" then
            return asset
        end
    end
    return userThumb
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

local loadingOverlay = make("Frame", {
    Name = "LoadingOverlay",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
    ZIndex = 200,
}, { Parent = screenGui })
local loadingCard = make("Frame", {
    Name = "Card",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(320, 360),
    BackgroundColor3 = Color3.fromRGB(10, 10, 10),
    BorderSizePixel = 0,
    ZIndex = 201,
}, { Parent = loadingOverlay })
corner(loadingCard, 18)
stroke(loadingCard, Color3.fromRGB(90, 90, 90), 1)
local loadingImage = make("ImageLabel", {
    Name = "Avatar",
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 24),
    Size = UDim2.fromOffset(180, 180),
    BackgroundColor3 = Color3.fromRGB(18, 18, 18),
    BorderSizePixel = 0,
    Image = resolveLoadingAsset(),
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 202,
}, { Parent = loadingCard })
corner(loadingImage, 90)
stroke(loadingImage, Color3.fromRGB(180, 180, 180), 2)
label({
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 224),
    Size = UDim2.fromOffset(260, 28),
    Text = "FORSAKEN STATS",
    Font = Enum.Font.GothamBold,
    TextSize = 24,
    TextColor3 = Color3.fromRGB(245, 245, 245),
    ZIndex = 202,
    Parent = loadingCard,
})
local loadingStatus = label({
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 258),
    Size = UDim2.fromOffset(260, 18),
    Text = "Loading profile data...",
    Font = FONT_M,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(170, 170, 170),
    ZIndex = 202,
    Parent = loadingCard,
})
local loadingBarBg = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 304),
    Size = UDim2.fromOffset(220, 4),
    BackgroundColor3 = Color3.fromRGB(35, 35, 35),
    BorderSizePixel = 0,
    ZIndex = 202,
}, { Parent = loadingCard })
corner(loadingBarBg, 2)
local loadingBarFill = make("Frame", {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(240, 240, 240),
    BorderSizePixel = 0,
    ZIndex = 203,
}, { Parent = loadingBarBg })
corner(loadingBarFill, 2)
task.spawn(function()
    local steps = {0.15, 0.35, 0.6, 0.82, 1}
    for _, v in ipairs(steps) do
        TweenService:Create(loadingBarFill, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(v, 0, 1, 0)}):Play()
        task.wait(0.12)
    end
    loadingStatus.Text = "Ready"
    task.wait(0.2)
    local fade = TweenService:Create(loadingOverlay, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
    fade:Play()
    TweenService:Create(loadingCard, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
    TweenService:Create(loadingImage, TweenInfo.new(0.35), {ImageTransparency = 1}):Play()
    TweenService:Create(loadingStatus, TweenInfo.new(0.35), {TextTransparency = 1}):Play()
    task.wait(0.38)
    loadingOverlay.Visible = false
end)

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

local glow = make("Frame", {
    Size = UDim2.new(1, 0, 0, 70),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 1,
}, { Parent = root })
gradient(glow, Color3.fromRGB(52, 52, 52), C.bg, 90, { 0.1, 1 })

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
        bgNormal, bgHover, textColor = C.accent, C.accent2, C.bg
    elseif style == "danger" then
        bgNormal, bgHover, textColor = Color3.fromRGB(46, 46, 46), Color3.fromRGB(72, 72, 72), C.text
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

local body = make("Frame", {
    Name = "Body",
    Position = UDim2.new(0, 0, 0, HEADER_H),
    Size = UDim2.new(1, 0, 1, -HEADER_H),
    BackgroundTransparency = 1,
    ZIndex = 2,
}, { Parent = root })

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

local showcaseBtn = make("TextButton", {
    Name = "ShowcaseToggle",
    Position = UDim2.fromOffset(14, 50),
    Size = UDim2.fromOffset(204, 26),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "SHOWCASE VIEW",
    Font = FONT_B,
    TextSize = 10,
    TextColor3 = C.sub,
    ZIndex = 4,
}, { Parent = sidebar })
corner(showcaseBtn, 7)
stroke(showcaseBtn, C.border, 1)
scr.showcaseBtn = showcaseBtn

local playerList = make("ScrollingFrame", {
    Name = "PlayerList",
    Position = UDim2.fromOffset(10, 84),
    Size = UDim2.new(0, 212, 1, -92),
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
gradient(avatarRing, C.accent, Color3.fromRGB(120, 120, 120), 45)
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

local function miniBlock(parent, x, w, caption, imageId)
    local f = make("Frame", {
        Position = UDim2.fromOffset(x, 14),
        Size = UDim2.fromOffset(w, 60),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        ZIndex = 4,
    }, { Parent = parent })
    corner(f, 10)
    stroke(f, C.border, 1)
    if imageId then
        local ic = make("ImageLabel", {
            Position = UDim2.fromOffset(8, 8),
            Size = UDim2.fromOffset(12, 12),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = imageId,
            ImageColor3 = C.sub,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 5,
            Parent = f,
        })
    end
    label({
        Position = UDim2.fromOffset(imageId and 24 or 0, 9),
        Size = UDim2.new(1, imageId and -28 or 0, 0, 12),
        Text = caption,
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = imageId and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
        ZIndex = 5,
        Parent = f,
    })
    local value = label({
        Position = UDim2.fromOffset(6, 26),
        Size = UDim2.new(1, -12, 0, 22),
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

scr.statPlaytime = miniBlock(playerCard, 314, 166, "PLAYTIME", ICON_CLOCK)
scr.statWins = miniBlock(playerCard, 488, 84, "WINS", ICON_TROPHY)
scr.statKills = miniBlock(playerCard, 580, 84, "KILLS", ICON_SWORDS)
for _, info in ipairs({
    {caption = "PLAYTIME", img = ICON_CLOCK},
    {caption = "WINS", img = ICON_TROPHY},
    {caption = "KILLS", img = ICON_SWORDS},
}) do
    for _, d in ipairs(playerCard:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text == info.caption and d.Parent and d.Parent:IsA("Frame") then
            local has = false
            for _, c in ipairs(d.Parent:GetChildren()) do
                if c:IsA("ImageLabel") and c.Image == info.img then has = true break end
            end
            if not has then
                local ic = Instance.new("ImageLabel")
                ic.Position = UDim2.fromOffset(8, 8)
                ic.Size = UDim2.fromOffset(12, 12)
                ic.BackgroundTransparency = 1
                ic.BorderSizePixel = 0
                ic.Image = info.img
                ic.ImageColor3 = C.sub
                ic.ScaleType = Enum.ScaleType.Fit
                ic.ZIndex = 5
                ic.Parent = d.Parent
            end
            break
        end
    end
end

local TABS = {
    { id = "General", label = "General", icon = ICON_EYE },
    { id = "Survivors", label = "Survivors", icon = ICON_USER },
    { id = "Killers", label = "Killers", icon = ICON_SKULL },
    { id = "Currency", label = "Currency", icon = ICON_COINS },
    { id = "Misc", label = "Misc", icon = ICON_SETTINGS },
    { id = "Credits", label = "Credits", icon = ICON_SPARKLES },
}
scr.tabButtons = {}
local tabGap = 6
local tabW = math.floor((676 - (#TABS - 1) * tabGap) / #TABS)
for i, tabDef in ipairs(TABS) do
    local btn = make("TextButton", {
        Name = "Tab_" .. tabDef.id,
        Position = UDim2.fromOffset(16 + (i - 1) * (tabW + tabGap), 108),
        Size = UDim2.fromOffset(tabW, 34),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "      " .. tabDef.label,
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = C.sub,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, { Parent = content })
    corner(btn, 9)
    local st = stroke(btn, C.border, 1)
    if tabDef.icon then
        make("ImageLabel", {
            Name = "Icon",
            Position = UDim2.fromOffset(10, 9),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Image = tabDef.icon,
            ImageColor3 = C.sub,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = 5,
            Parent = btn,
        })
    end
    scr.tabButtons[tabDef.id] = { btn = btn, stroke = st, id = tabDef.id, icon = tabDef.icon }
    track(btn.MouseButton1Click:Connect(function()
        if state.tab ~= tabDef.id then
            state.tab = tabDef.id
            formatMenu.Visible = false
            refreshUI(true)
        end
    end))
end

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
    toastToken = toastToken + (1)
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
    cursorY = cursorY + (6)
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
    cursorY = cursorY + (32)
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
    cursorY = cursorY + (36)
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
    cursorY = cursorY + (62)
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
    cursorY = cursorY + (rows * cardH + math.max(0, rows - 1) * gap + 12)
end

local function addInfoCard(rows)
    local padX = 14
    local baseRowH = 26
    local valueW = math.floor(W * 0.5 - padX)
    local function rowHeight(row)
        local val = tostring(row[2] or "")
        local key = tostring(row[1] or "")
        local long = #val > 48 or (string.find(val, ",", 1, true) and #val > 36) or string.find(key, "Owned ", 1, true) or string.find(key, "Equipped Emotes", 1, true) or string.find(key, "Emote Stickers", 1, true)
        if not long then return baseRowH, false end
        local ok, sz = pcall(function()
            return TextService:GetTextSize(val, 12, FONT_B, Vector2.new(valueW, 1000))
        end)
        local h = (ok and sz and math.ceil(sz.Y) or math.ceil(#val / 28) * 14) + 10
        return math.max(baseRowH, h), true
    end
    local h = 12
    for _, row in ipairs(rows) do
        local rh = rowHeight(row)
        h = h + (rh)
    end
    h = h + (4)
    local card = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, h),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(card, 10)
    stroke(card, C.border, 1)
    local y = 8
    for i, row in ipairs(rows) do
        local rh, wrapped = rowHeight(row)
        label({
            Position = UDim2.fromOffset(padX, y),
            Size = UDim2.new(0.5, -padX, 0, rh),
            Text = tostring(row[1]),
            Font = FONT_M,
            TextSize = 12,
            TextColor3 = C.sub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = wrapped and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
            TextTruncate = wrapped and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        label({
            Position = UDim2.new(0.5, 0, 0, y),
            Size = UDim2.new(0.5, -padX, 0, rh),
            Text = tostring(row[2]),
            Font = FONT_B,
            TextSize = 12,
            TextColor3 = row[3] or C.text,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextYAlignment = wrapped and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
            TextWrapped = wrapped,
            TextTruncate = wrapped and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
            Parent = card,
        })
        if i < #rows then
            make("Frame", {
                Position = UDim2.fromOffset(padX, y + rh - 1),
                Size = UDim2.fromOffset(W - padX * 2, 1),
                BackgroundColor3 = C.border,
                BackgroundTransparency = 0.55,
                BorderSizePixel = 0,
                Parent = card,
            })
        end
        y = y + (rh)
    end
    cursorY = cursorY + (h + 12)
end

local function measureText(text, size, font)
    local ok, v = pcall(function()
        return TextService:GetTextSize(text, size, font or FONT_M, Vector2.new(2000, 100))
    end)
    if ok and v then return v.X end
    return #text * size * 0.58
end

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
            y = y + (chipH + gapY)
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
        x = x + (w + gapX)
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

local function layoutChips(items, maxWidth)
    local pos, x, y = {}, 0, 0
    for _, item in ipairs(items) do
        local w = math.ceil(measureText(item.text, 11, FONT_M)) + 20
        if w > maxWidth then w = maxWidth end
        if x > 0 and x + w > maxWidth then
            x = 0
            y = y + (CHIP_H + CHIP_GAP_Y)
        end
        pos[#pos + 1] = { x = x, y = y, w = w, item = item }
        x = x + (w + CHIP_GAP_X)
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
        TextColor3 = C.text,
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
        skinChips[#skinChips + 1] = { text = s.name .. (s.equipped and "  * Equipped" or ""), highlight = s.equipped }
        if s.equipped then hasEquippedChip = true end
    end
    if c.equippedId ~= "" and not hasEquippedChip then
        table.insert(skinChips, 1, { text = c.equippedName .. "  * Equipped", highlight = true })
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
    local strip = make("Frame", {
        Position = UDim2.fromOffset(0, 12),
        Size = UDim2.fromOffset(3, 44),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(strip, 2)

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
    local subText = "Level " .. c.level .. "  -  " .. kind
    if c.class then
        subText = subText .. ("  -  " .. c.class)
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
    local badge = make("Frame", {
        Position = UDim2.new(1, -(padX), 0, 13),
        AnchorPoint = Vector2.new(1, 0),
        Size = UDim2.fromOffset(84, 28),
        BackgroundColor3 = isSurvivor and C.greenDim or C.chip,
        BorderSizePixel = 0,
        Parent = card,
    })
    corner(badge, 8)
    stroke(badge, accent, 1, 0.4)
    label({
        Size = UDim2.fromScale(1, 1),
        Text = "Level " .. c.level,
        Font = Enum.Font.GothamBlack,
        TextSize = 13,
        TextColor3 = accent,
        Parent = badge,
    })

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
        Text = formatNumber(c.curXp) .. "/" .. formatNumber(c.needXp) .. " XP",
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
        Text = "Next: Level " .. (c.level + 1),
        Font = FONT_M,
        TextSize = 11,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })

    make("Frame", {
        Position = UDim2.fromOffset(padX, 98),
        Size = UDim2.fromOffset(availW, 1),
        BackgroundColor3 = C.border,
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
        Parent = card,
    })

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

    label({
        Position = UDim2.fromOffset(padX, 129),
        Size = UDim2.fromOffset(availW, 14),
        Text = "SKINS  -  " .. #c.ownedSkins .. " OWNED  /  " .. c.totalSkins .. " IN CATALOG",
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

    cursorY = cursorY + (cardH + 10)
end

local function addCheatSection(data)
    local cheat = data.cheat
    local color = C.green
    local summary = "No proof-based cheat signs detected right now"
    if cheat.verdict == "suspicious" then
        color = C.gold
        summary = "Suspicious signals found - still watching for stronger proof"
    elseif cheat.verdict == "cheating" then
        color = C.red
        if cheat.remembered and #((cheat.reasons) or {}) == 0 then
            summary = "Cheater tag saved. Reasons cleared after leave/rejoin - watching for new proof"
        elseif cheat.remembered then
            summary = "Saved cheater tag + new/current proof in this session"
        else
            summary = "Confirmed cheat evidence detected"
        end
    end
    local reasons = cheat.reasons or {}
    local status = cheat.status or {}
    local emptyRemembered = cheat.remembered and #reasons == 0
    local reasonBlockH = (#reasons == 0) and (emptyRemembered and 34 or 18) or (#reasons * 20)
    local statusBlockH = (#status > 0) and (18 + #status * 14) or 0
    local cardH = 72 + reasonBlockH + statusBlockH + 10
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
        Text = "CHEAT DETECTOR (Forsaken)",
        Font = FONT_B,
        TextSize = 9,
        TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = card,
    })
    label({
        Position = UDim2.fromOffset(14, 22),
        Size = UDim2.fromOffset(430, 24),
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
        Size = UDim2.fromOffset(180, 40),
        AnchorPoint = Vector2.new(1, 0),
        Text = "Risk score " .. formatNumber(cheat.score) .. "\nProofs " .. formatNumber(#reasons),
        Font = FONT_B,
        TextSize = 12,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = card,
    })
    label({
        Position = UDim2.fromOffset(14, 45),
        Size = UDim2.fromOffset(W - 170, 14),
        Text = summary,
        Font = FONT_R,
        TextSize = 10,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = card,
    })
    local y = 66
    if #reasons == 0 then
        local emptyText = "No cheat signs observed. Watching: speed/teleport/fly/spin/slow-bypass, stamina (local+proxy), generators, Guest 1337, 1x1x1x1, Noli, aim/anim/cooldown anomalies."
        if emptyRemembered then
            emptyText = "Cheater tag saved, but old reasons were cleared (left/rejoined/new session). New proof will appear here automatically."
        end
        label({
            Position = UDim2.fromOffset(14, y),
            Size = UDim2.fromOffset(W - 28, emptyRemembered and 34 or 18),
            Text = emptyText,
            Font = FONT_R,
            TextSize = 11,
            TextColor3 = C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Parent = card,
        })
        y = y + (emptyRemembered and 34 or 18)
    else
        for index, reason in ipairs(reasons) do
            label({
                Position = UDim2.fromOffset(14, y + (index - 1) * 20),
                Size = UDim2.fromOffset(W - 28, 16),
                Text = "-  " .. tostring(reason),
                Font = FONT_M,
                TextSize = 11,
                TextColor3 = color,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = card,
            })
        end
        y = y + (#reasons * 20)
    end
    if #status > 0 then
        label({
            Position = UDim2.fromOffset(14, y + 4),
            Size = UDim2.fromOffset(W - 28, 12),
            Text = "Detector status (all players where observable)",
            Font = FONT_B,
            TextSize = 9,
            TextColor3 = C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
        for i, line in ipairs(status) do
            label({
                Position = UDim2.fromOffset(14, y + 18 + (i - 1) * 14),
                Size = UDim2.fromOffset(W - 28, 12),
                Text = "- " .. tostring(line),
                Font = FONT_R,
                TextSize = 9,
                TextColor3 = C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = card,
            })
        end
    end
    cursorY = cursorY + (cardH + 8)
end

local function renderGeneral(data)
    if not data.loaded then
        addEmptyCard("Profile data is not available for this player")
    end
    if #data.hiddenFlags > 0 then
        addNote("Some values are hidden by this player's privacy settings (" .. table.concat(data.hiddenFlags, ", ") .. ").")
    end

    addSection("Cheat Detection", "Forsaken proof-based checks")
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
            sub = formatNumber(data.survivorMatches) .. " survivor  -  " .. formatNumber(data.killerMatches) .. " killer",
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
        { "Welcome To Hell", data.welcomeBadge and "Unlocked" or "Not unlocked / Unknown", data.welcomeBadge and C.green or C.sub },
        { "First Session", data.firstSessionTime and formatDate(data.firstSessionTime) or "Unknown" },
        { "Last Seen (log)", data.lastSeen ~= "" and data.lastSeen or "Unknown" },
        { "Onboarding Progress", data.onboardingProgress ~= nil and (tostring(data.onboardingProgress) .. "%") or "Unknown" },
        { "Sticker Pack", data.stickerPack ~= "" and data.stickerPack or "Default" },
        { "Equipped Emotes", #data.equippedEmotes > 0 and table.concat(data.equippedEmotes, ", ") or "None" },
        { "Emote Stickers", #data.emoteStickers > 0 and table.concat(data.emoteStickers, ", ") or "None" },
        { "Owned Emotes (" .. #data.ownedEmotes .. ")", #data.ownedEmotes > 0 and table.concat(data.ownedEmotes, ", ") or "None" },
        { "Owned Packs (" .. #data.ownedPacks .. ")", #data.ownedPacks > 0 and table.concat(data.ownedPacks, ", ") or "None" },
        { "Owned Gamepasses (" .. #data.ownedGamepasses .. ")", #data.ownedGamepasses > 0 and table.concat(data.ownedGamepasses, ", ") or "None" },
        { "Achievements", formatNumber(data.achievementsDone) .. " / " .. formatNumber(data.achievementsTotal) },
        { "Owned Survivors", #data.survivors .. "  -  " .. formatNumber(data.totalSurvivorLevels) .. " total levels" },
        { "Owned Killers", #data.killers .. "  -  " .. formatNumber(data.totalKillerLevels) .. " total levels" },
    }
    addInfoCard(rows)

    if #data.ownedEmotes > 0 then
        addSection("Owned Emotes", #data.ownedEmotes .. " owned", ICON_PACKAGE)
        local chips = {}
        for _, name in ipairs(data.ownedEmotes) do
            chips[#chips + 1] = { text = name }
        end
        addChipsBlock(chips, "No emotes found")
    end
    if #data.ownedPacks > 0 or #data.ownedGamepasses > 0 then
        addSection("Owned Packs / Gamepasses", (#data.ownedPacks + #data.ownedGamepasses) .. " items", ICON_GAMEPAD)
        local chips = {}
        for _, name in ipairs(data.ownedPacks) do chips[#chips + 1] = { text = "Pack: " .. name, highlight = true } end
        for _, name in ipairs(data.ownedGamepasses) do chips[#chips + 1] = { text = "GP: " .. name } end
        addChipsBlock(chips, "None")
    end

    if #data.extraStats > 0 then
        addSection("Additional Stats", "Auto-detected from PlayerData")
        local cards = {}
        for _, st in ipairs(data.extraStats) do
            cards[#cards + 1] = {
                label = st.folder .. " - " .. st.label,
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

    addSection("Survivor Roster", #data.survivors .. " owned  -  sorted by XP")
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

    addSection("Killer Roster", #data.killers .. " owned  -  sorted by XP")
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
                cursorY = cursorY + (46 + #rows * 26 + 8 + 10)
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
    cursorY = cursorY + (86)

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
            cursorY = cursorY + (20)
            progressFrame(scroll, 0, cursorY, W, 3, catRatio, C.green, C.accent2)
            cursorY = cursorY + (9)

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
                    Text = it.completed and "+" or "o",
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
            cursorY = cursorY + (cardH + 12)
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
            Text = q.name .. (q.category ~= "" and ("  -  " .. q.category) or ""),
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
            BackgroundColor3 = q.completed and Color3.fromRGB(52, 52, 52) or C.chip,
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
        cursorY = cursorY + (cardH + 10)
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
            rows[#rows + 1] = { p.name, p.value and "ON  -  hidden" or "OFF", p.value and C.accent2 or C.sub }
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
                y = y + (CHIP_H + CHIP_GAP_Y)
            end
            placed[#placed + 1] = { x = x, y = y, w = w, item = it }
            x = x + (w + CHIP_GAP_X)
        end
        for _, p in ipairs(placed) do
            drawChip(scroll, p.item, p.x, startY + p.y, p.w, CHIP_H)
        end
        cursorY = startY + y + CHIP_H + 12
    end

end

local function renderCredits()
    addSection("Credits")
    local creditCard = make("Frame", {
        Position = UDim2.fromOffset(0, cursorY),
        Size = UDim2.fromOffset(W, 84),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        Parent = scroll,
    })
    corner(creditCard, 10)
    stroke(creditCard, C.border, 1)
    label({
        Position = UDim2.fromOffset(14, 12),
        Size = UDim2.fromOffset(W - 28, 16),
        Text = "Made by : ELLACENT (welix_)",
        Font = FONT_M,
        TextSize = 13,
        TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = creditCard,
    })
    local copyNameBtn = make("TextButton", {
        Position = UDim2.fromOffset(150, 34),
        Size = UDim2.fromOffset(72, 22),
        BackgroundColor3 = C.chip,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "welix_",
        Font = FONT_B,
        TextSize = 11,
        TextColor3 = C.text,
        Parent = creditCard,
    })
    corner(copyNameBtn, 6)
    stroke(copyNameBtn, C.border, 1)
    hoverColor(copyNameBtn, C.chip, C.cardHi)
    track(copyNameBtn.MouseButton1Click:Connect(function()
        if type(setclipboard) == "function" then
            local ok = pcall(setclipboard, "welix_")
            if ok then
                scr.showToast("Copied username: welix_", C.green, 2)
                return
            end
        end
        scr.showToast("Clipboard is not available", C.red, 2)
    end))
    label({
        Position = UDim2.fromOffset(14, 60),
        Size = UDim2.fromOffset(W - 28, 16),
        Text = "DeepSeek V4.1",
        Font = FONT_M,
        TextSize = 13,
        TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = creditCard,
    })
    cursorY = cursorY + (96)
end

local function updateHeader(data)
    local masked = state.showcase
    if masked then
        local list = Players:GetPlayers()
        table.sort(list, function(a, b)
            if a == LocalPlayer then return true end
            if b == LocalPlayer then return false end
            return a.Name:lower() < b.Name:lower()
        end)
        local slot = 0
        for i, p in ipairs(list) do
            if p.UserId == data.userId then
                slot = i
                break
            end
        end
        scr.nameLbl.Text = slot > 0 and ("Player " .. tostring(slot)) or "Hidden Player"
        scr.userLbl.Text = "Nickname hidden for showcase"
    else
        scr.nameLbl.Text = (data.displayName ~= "" and data.displayName) or data.name
        scr.userLbl.Text = "@" .. data.name .. "  -  User ID " .. data.userId
    end
    if data.loaded then
        scr.sourceLbl.Text = data.isLocal and "Local profile  -  full data"
            or "Replicated profile  -  public data"
    else
        scr.sourceLbl.Text = "Profile data is not replicated"
    end
    scr.avatarImg.Image = masked and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. data.userId .. "&w=150&h=150")
    scr.statPlaytime.Text = formatDuration(data.timePlayed)
    scr.statWins.Text = formatNumber(data.totalWins)
    scr.statKills.Text = formatNumber(data.kills)
end

local function updateTabs()
    for id, t in pairs(scr.tabButtons) do
        local active = id == state.tab
        t.btn.BackgroundColor3 = active and C.accent or C.card
        t.btn.TextColor3 = active and C.bg or C.sub
        t.stroke.Color = active and C.accent2 or C.border
        t.stroke.Transparency = active and 0 or 0.25
        local icon = t.btn:FindFirstChild("Icon")
        if icon and icon:IsA("ImageLabel") then
            icon.ImageColor3 = active and C.bg or C.sub
        end
    end
end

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
    return "Survivor Lv. " .. lvl .. (equippedId ~= "" and ("  -  " .. equippedId) or "")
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
    local shown = 0
    for _, p in ipairs(list) do
        local matches = q == ""
            or p.Name:lower():find(q, 1, true) ~= nil
            or p.DisplayName:lower():find(q, 1, true) ~= nil
        if matches then
            shown = shown + (1)
            local selected = p.UserId == state.selectedUserId
            local flagged = isPlayerFlagged(p)
            local strongest = state.strongestUserId == p.UserId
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
            local borderColor = strongest and C.purple or (selected and C.accent or C.border)
            local borderThickness = (strongest or selected) and 1.8 or 1
            local st = stroke(item, borderColor, borderThickness, (selected or strongest) and 0 or 0.25)
            local bgNormal = selected and C.accentDim or C.card
            local bgHover = selected and Color3.fromRGB(66, 66, 66) or C.cardHi
            hoverColor(item, bgNormal, bgHover)

            local av = make("ImageLabel", {
                Position = UDim2.fromOffset(9, 9),
                Size = UDim2.fromOffset(34, 34),
                BackgroundColor3 = C.chip,
                BorderSizePixel = 0,
                Image = state.showcase and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=48&h=48"),
                Parent = item,
            })
            corner(av, 17)
            if state.showcase then
                label({
                    Size = UDim2.fromScale(1, 1),
                    Text = tostring(shown),
                    Font = FONT_B,
                    TextSize = 13,
                    TextColor3 = C.text,
                    Parent = av,
                })
            end

            local displayName = state.showcase and ("Player " .. tostring(shown)) or p.DisplayName
            local secondary = state.showcase and "Hidden for showcase" or ("@" .. p.Name)
            label({
                Position = UDim2.fromOffset(50, 8),
                Size = UDim2.fromOffset(118, 18),
                Text = displayName,
                Font = FONT_B,
                TextSize = 12,
                TextColor3 = C.text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = item,
            })
            label({
                Position = UDim2.fromOffset(50, 26),
                Size = UDim2.fromOffset(118, 14),
                Text = secondary,
                Font = FONT_R,
                TextSize = 10,
                TextColor3 = C.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = item,
            })

            local copyBtn = make("TextButton", {
                Position = UDim2.new(1, -6, 1, -6),
                AnchorPoint = Vector2.new(1, 1),
                Size = UDim2.fromOffset(40, 16),
                BackgroundColor3 = C.chip,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Text = "COPY",
                Font = FONT_B,
                TextSize = 8,
                TextColor3 = C.text,
                ZIndex = 6,
                Parent = item,
            })
            corner(copyBtn, 5)
            stroke(copyBtn, C.border, 1)
            hoverColor(copyBtn, C.chip, C.cardHi)
            track(copyBtn.MouseButton1Click:Connect(function()
                if type(setclipboard) == "function" then
                    local ok = pcall(setclipboard, p.Name)
                    if ok then
                        scr.showToast("Copied nickname: @" .. p.Name, C.green, 2)
                        return
                    end
                end
                scr.showToast("Clipboard is not available", C.red, 2)
            end))

            if strongest then
                local topTag = make("Frame", {
                    Position = UDim2.new(1, -6, 0, 4),
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.fromOffset(30, 14),
                    BackgroundColor3 = C.purple,
                    BorderSizePixel = 0,
                    Parent = item,
                })
                corner(topTag, 5)
                label({
                    Size = UDim2.fromScale(1, 1),
                    Text = "TOP",
                    Font = FONT_B,
                    TextSize = 8,
                    TextColor3 = Color3.fromRGB(20, 10, 30),
                    Parent = topTag,
                })
            end
            if flagged or (p == LocalPlayer and not flagged) then
                local tagText = flagged and "CHEATER" or "YOU"
                local tagW = flagged and 52 or 30
                local yOff = strongest and 20 or 4
                local tag = make("Frame", {
                    Position = UDim2.new(1, -6, 0, yOff),
                    AnchorPoint = Vector2.new(1, 0),
                    Size = UDim2.fromOffset(tagW, 14),
                    BackgroundColor3 = flagged and C.text or C.accent,
                    BorderSizePixel = 0,
                    Parent = item,
                })
                corner(tag, 5)
                label({
                    Size = UDim2.fromScale(1, 1),
                    Text = tagText,
                    Font = FONT_B,
                    TextSize = 8,
                    TextColor3 = C.bg,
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
            y = y + (58)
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
    pcall(updateStrongestPlayer)
    renderPlayerList()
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
        elseif state.tab == "Credits" then
            renderCredits()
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
            scr.showToast("writefile unavailable - " .. format.label .. " report copied to clipboard", C.gold, 4)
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

track(showcaseBtn.MouseButton1Click:Connect(function()
    state.showcase = not state.showcase
    showcaseBtn.Text = state.showcase and "SHOWCASE: ON" or "SHOWCASE VIEW"
    showcaseBtn.TextColor3 = state.showcase and C.text or C.sub
    showcaseBtn.BackgroundColor3 = state.showcase and C.accentDim or C.card
    searchBox.PlaceholderText = state.showcase and "Search hidden players..." or "Search player..."
    renderPlayerList()
    refreshUI(false)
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
_G.ForsakenStatsDebug = {
	getCheatReport = getCheatReport,
	detectorStatus = function()
		return {
			lines = detectorStatusLines(),
			raw = detectorStatus,
			hooks = (function()
				local t = {}
				for k,_ in pairs(networkHooks) do t[#t+1] = k end
				table.sort(t)
				return t
			end)(),
		}
	end,
	getState = function(nameOrId)
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name == nameOrId or tostring(p.UserId) == tostring(nameOrId) then
				local st = cheatStates[p.UserId]
				return {
					player = p.Name,
					events = st and st.events or nil,
					remembered = isRememberedCheater(p.UserId),
				}
			end
		end
		return nil
	end,
}

task.spawn(function()
    while running do
        local now = os.clock()
        local sampled = 0
        for _, player in ipairs(Players:GetPlayers()) do
            if player.Character then
                local okSample = pcall(sampleCharacter, player, now)
                if okSample then sampled = sampled + (1) end
            end
        end
        detectorStatus.sampledPlayers = sampled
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
