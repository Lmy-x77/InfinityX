local CONFIG = {
	TICK = 0.1,
	ATTACK_INTERVAL = 0.15,
	ACTIVE_TRAIN_INTERVAL = 0.05,
	STAT_POLL = 1,
	SELECT_INTERVAL = 0.5,
	REDEEM_RETRY = 2,
	START_RETRY = 5,
	FOLLOW_RETRY = 5,
	SUMMON_RETRY = 8,
	PROBE_TIMEOUT = 1,
	SPAWNER_RESCAN = 5,
	KILL_RADIUS = 60,
	SPAWNER_OFFSET = Vector3.new(0, 6, 0),
	HIT_FLAG = 0,
	AREA_OFFSET = Vector3.new(0, 5, 0),
	MIN_AREA_STAT = 100,
	MOB_ALIASES = {
		Saiyan = { "Sayadin" },
	},
	SPECIAL_KINDS = { "Stand", "Nen", "Fruit", "Kagune", "Authority", "CursedTechnique", "Reiatsu", "Haki", "Quirk", "Grimoire", "BreathingStyle" },
	DEBUG = true,
}

local Combat = {
	UseM1 = true,
	UseSkills = false,
	SpecialKind = "Stand",
	SpecialSlot = 0,
	Skills = {},
	SkillInterval = 1.5,
	SkillHold = 0.1,
	UsePowers = false,
	PowerKeys = {},
	PowerInterval = 2,
	TeleportMode = "Instant",
	TweenSpeed = 80,
	Position = "Behind",
	Offset = 4,
}

local function svc(name)
	local ok, s = pcall(function() return cloneref(game:GetService(name)) end)
	if ok then return s end
	return game:GetService(name)
end

local Players = svc("Players")
local RunService = svc("RunService")
local Workspace = svc("Workspace")

local genv = (getgenv and getgenv()) or _G
if genv.__InfinityQuestCleanup then
	pcall(genv.__InfinityQuestCleanup)
	genv.__InfinityQuestCleanup = nil
end
genv.__InfinityQuestGen = (genv.__InfinityQuestGen or 0) + 1
local Gen = genv.__InfinityQuestGen

local MEM = genv.__InfinityQuestMemory
if type(MEM) ~= "table" then
	MEM = {}
	genv.__InfinityQuestMemory = MEM
end

local Zap = genv.ZapBypass
if not Zap then
	Zap = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/scripts/games/Anime-Fighinting-Simulator/modules/Zap.lua"))()
end
assert(type(Zap) == "table" and Zap.startQuest and Zap.redeemQuest, "Zap bypass failed to load")

local Suffixes = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qd = 1e15, qn = 1e18, sx = 1e21, sp = 1e24, oc = 1e27, nd = 1e30, dc = 1e33, ud = 1e36, dd = 1e39 }

local ConvertFn = type(Convert) == "function" and Convert or function(Value)
	Value = tostring(Value):lower()
	local Number = tonumber(Value:match("[%d%.]+")) or 0
	local Suffix = Value:match("%a+")
	if Suffix and Suffixes[Suffix] then
		Number *= Suffixes[Suffix]
	end
	return Number
end

local function readNumber(value)
	if type(value) == "number" then
		return value
	end

	if type(value) ~= "string" then
		return nil
	end

	local clean = value:gsub(",", ""):match("^%s*(.-)%s*$")
	local number = tonumber(clean)

	if number then
		return number
	end

	if clean:match("^%d+%.?%d*%a+$") then
		return ConvertFn(clean)
	end

	return nil
end

local ALIASES = {}
for k, list in pairs(CONFIG.MOB_ALIASES) do
	local t = {}
	for _, v in ipairs(list) do t[#t + 1] = tostring(v):lower() end
	ALIASES[tostring(k):lower()] = t
end

local function nameMatch(a, b)
	a = tostring(a):lower()
	b = tostring(b):lower()
	if a == b or a:find(b, 1, true) or b:find(a, 1, true) then return true end
	local list = ALIASES[b]
	if list then
		for _, alt in ipairs(list) do
			if a == alt or a:find(alt, 1, true) or alt:find(a, 1, true) then return true end
		end
	end
	return false
end

local statFlags = { Chakra = 1, Durability = 2, Strength = 4, Sword = 8, Agility = 16, Speed = 32 }

local function defaultEquip(stat, state)
	if not statFlags[stat] then return false end
	local ok = pcall(function()
		Zap.equipStat.fire({ statType = stat, state = state })
		Zap.sendEvents()
	end)
	return ok
end

local function defaultPassive(stat)
	if stat ~= "Agility" and stat ~= "Speed" then return false end
	local ok = pcall(function()
		Zap.trainPassiveStat.fire(stat)
		Zap.sendEvents()
	end)
	return ok
end

local EquipFn = type(SetEquipStatus) == "function" and SetEquipStatus or defaultEquip
local PassiveFn = type(TrainPassiveStat) == "function" and TrainPassiveStat or defaultPassive

local DATA_KEY = Players.LocalPlayer.UserId .. "_PlayerData"
local Totals = {}
local Running = false
local LineName = nil
local Line = nil
local Path = nil
local Quest = nil
local CurIdx = 0
local Progress = {}
local ServerProgress = {}
local Baseline = {}
local TrackingMeta = setmetatable({}, { __mode = "k" })
local BestPath = nil
local BestEntry = nil
local State = "idle"
local Message = nil
local StartedAt = 0
local Equipped = nil
local SummonTried = false
local LastSummon = 0
local StartOk = false
local LastStart = 0
local LastRedeem = 0
local LastFollow = 0
local LastProgressAt = 0
local LastAttack = 0
local LastSkill = 0
local SkillIndex = 0
local LastSpecialKey = nil
local LastSpecialAt = 0
local PowerIndex = 0
local LastPower = 0
local PowerCooldowns = {}
local KeybindCache = { At = 0, Map = {} }
local LockedModel = nil
local LockedId = nil
local LockedMob = nil
local SpawnerCache = {}
local DeadSeen = {}
local pendingRedeem = {}
local Entities = {}
local ChampionIds = {}
local Thread = nil
local HoldConn = nil
local HoldFn = nil
local HoldKey = nil

local function alive()
	return Running and Gen == genv.__InfinityQuestGen
end

local function dbg(...)
	if CONFIG.DEBUG then print("[Quest]", ...) end
end

local function memFor(name)
	local m = MEM[name]
	if not m then
		m = { Completed = {}, Quests = {} }
		MEM[name] = m
	end
	return m
end

local function memQuest(name, path)
	local m = memFor(name)
	local q = m.Quests[path]
	if not q then
		q = {}
		m.Quests[path] = q
	end
	return q
end

local function remember(path, i, v)
	if LineName and path then
		memQuest(LineName, path)[i] = v
	end
end

local function markCompleted(path)
	if not path then return end
	if Line then Line.Completed[path] = true end
	if LineName then memFor(LineName).Completed[path] = true end
end

local function eachPlayerData(fn)
	if type(getgc) ~= "function" then return end
	local ok, objects = pcall(getgc, true)
	if not ok or type(objects) ~= "table" then return end
	for _, obj in ipairs(objects) do
		if type(obj) == "table" then
			local ok2, data = pcall(function() return obj.data end)
			if ok2 and type(data) == "table" then
				local ok3, pd = pcall(function() return data[DATA_KEY] end)
				if ok3 and type(pd) == "table" then
					pcall(fn, pd)
				end
			end
		end
	end
end

local function ingestStats(pd)
	local stats = pd.Stats
	if type(stats) ~= "table" then return end

	for name, info in pairs(stats) do
		local raw = type(info) == "table" and info.Stat or info
		local value = readNumber(raw)

		if value and value >= 0 then
			local old = Totals[name]

			if not old or value > old then
				Totals[name] = value
			end
		end
	end
end

local function refreshTotals()
	eachPlayerData(ingestStats)
end

local function indexOfSuffix(suffix)
	if not Line then return nil end
	for i, s in ipairs(Line.Order) do
		if s == suffix then return i end
	end
	return nil
end

local function suffixOf(path)
	return path:sub(#Line.Prefix + 2)
end

local function considerTable(t, now)
	if type(t) ~= "table" or not Line then return end
	local prefix = Line.Prefix .. "."
	local keys = {}
	local maxIdx = 0
	local hasPath = false
	local allDone = true
	local ok = pcall(function()
		for k, v in pairs(t) do
			if type(k) == "string" and k:sub(1, #prefix) == prefix and type(v) == "table" then
				keys[#keys + 1] = k
				local i = indexOfSuffix(k:sub(#prefix + 1))
				if i and i > maxIdx then maxIdx = i end
				if k == Path then hasPath = true end
				if not Line.Completed[k] then allDone = false end
			end
		end
	end)
	if not ok then
		TrackingMeta[t] = nil
		return
	end
	if #keys == 0 then return end
	if allDone and not hasPath then
		TrackingMeta[t] = nil
		return
	end
	local meta = TrackingMeta[t]
	if meta and CurIdx > 0 and maxIdx < CurIdx and not hasPath then return end
	table.sort(keys)
	local parts = {}
	for _, k in ipairs(keys) do
		local entry = t[k]
		local objs = type(entry) == "table" and entry.Objectives or nil
		local seg = k .. "="
		if type(objs) == "table" then
			local idxs = {}
			for i in pairs(objs) do idxs[#idxs + 1] = i end
			table.sort(idxs, function(a, b) return tostring(a) < tostring(b) end)
			for _, i in ipairs(idxs) do
				local o = objs[i]
				seg ..= tostring(i) .. ":" .. tostring(type(o) == "table" and o.Progress or "?") .. ","
			end
		else
			seg ..= "nil"
		end
		parts[#parts + 1] = seg
	end
	local sig = table.concat(parts, "|")
	if not meta then
		TrackingMeta[t] = { sig = sig, changedAt = now, live = false }
	elseif meta.sig ~= sig then
		meta.sig = sig
		meta.changedAt = now
		meta.live = true
	end
end

local function tableHasCurrent(t)
	if not Path then return false end
	local ok, v = pcall(function() return t[Path] end)
	return ok and v ~= nil
end

local function pruneMeta()
	local count = 0
	local oldest, oldestAt
	for t, meta in pairs(TrackingMeta) do
		count += 1
		if not meta.live and not tableHasCurrent(t) and (not oldestAt or meta.changedAt < oldestAt) then
			oldest, oldestAt = t, meta.changedAt
		end
	end
	while count > 60 and oldest do
		TrackingMeta[oldest] = nil
		count -= 1
		oldest, oldestAt = nil, nil
		for t, meta in pairs(TrackingMeta) do
			if not meta.live and not tableHasCurrent(t) and (not oldestAt or meta.changedAt < oldestAt) then
				oldest, oldestAt = t, meta.changedAt
			end
		end
	end
	local now = os.clock()
	for key, at in pairs(DeadSeen) do
		if now - at > 5 then DeadSeen[key] = nil end
	end
end

local function poll()
	if not Line then return end
	if type(getgc) ~= "function" then return end
	local ok, objects = pcall(getgc, true)
	if not ok or type(objects) ~= "table" then return end
	local now = os.clock()
	local prefix = Line.Prefix .. "."
	for _, obj in ipairs(objects) do
		if type(obj) == "table" then
			local tr = rawget(obj, "Tracking")
			if type(tr) == "table" then considerTable(tr, now) end
			local data = rawget(obj, "data")
			if type(data) ~= "table" then data = rawget(obj, "Data") end
			if type(data) == "table" then
				local pd = rawget(data, DATA_KEY)
				if type(pd) == "table" then
					pcall(ingestStats, pd)
					considerTable(pd, now)
					local tr2 = rawget(pd, "Tracking")
					if type(tr2) == "table" then considerTable(tr2, now) end
					for _, v in pairs(pd) do
						if type(v) == "table" then
							local tr3 = rawget(v, "Tracking")
							if type(tr3) == "table" then considerTable(tr3, now) end
						end
					end
				end
			end
			local n = 0
			local hit = false
			for k, v in pairs(obj) do
				n += 1
				if n > 12 then break end
				if type(k) == "string" and k:sub(1, #prefix) == prefix and type(v) == "table" then
					hit = true
					break
				end
			end
			if hit then considerTable(obj, now) end
		end
	end
	pruneMeta()
end

local function selectTracking()
	if not Line then return nil end
	local prefix = Line.Prefix .. "."
	local bestPath, bestEntry, bestIdx, bestLive, bestAt
	for t, meta in pairs(TrackingMeta) do
		local ok = pcall(function()
			for k, v in pairs(t) do
				if type(k) == "string" and k:sub(1, #prefix) == prefix and type(v) == "table" and not Line.Completed[k] then
					local i = indexOfSuffix(k:sub(#prefix + 1))
					if i then
						local live = meta.live and 1 or 0
						local at = meta.changedAt or 0
						if not bestIdx or i > bestIdx or (i == bestIdx and (live > bestLive or (live == bestLive and at > bestAt))) then
							bestPath, bestEntry, bestIdx, bestLive, bestAt = k, v, i, live, at
						end
					end
				end
			end
		end)
		if not ok then TrackingMeta[t] = nil end
	end
	return bestPath, bestEntry
end

local function serverObjectiveStat(objective)
	if type(objective) ~= "table" then
		return nil
	end

	local fields = {
		"Stat",
		"stat",
		"StatType",
		"statType",
		"StatName",
		"statName",
		"Name",
		"name",
		"Type",
		"type",
		"ObjectiveName",
		"objectiveName",
	}

	local stats = {
		"Durability",
		"Chakra",
		"Strength",
		"Sword",
		"Agility",
		"Speed",
	}

	for _, field in ipairs(fields) do
		local value = objective[field]

		if type(value) == "string" then
			local normalized = value:lower():gsub("[%s_%-]", "")

			for _, stat in ipairs(stats) do
				local expected = stat:lower()

				if normalized == expected
					or normalized:find(expected, 1, true) then
					return stat
				end
			end
		end
	end

	return nil
end

local function findServerObjective(objectives, index, questObjective)
	if questObjective.T == "Train" then
		local hasStatInformation = false

		for _, candidate in pairs(objectives) do
			local stat = serverObjectiveStat(candidate)

			if stat then
				hasStatInformation = true

				if stat == questObjective.Stat then
					return candidate
				end
			end
		end

        if hasStatInformation then
			return nil
		end
	end

	return objectives[index] or objectives[tostring(index)]
end

local function applyServerProgress()
	if not Quest or not Path or not Line then return end

	local merged = {}
	local any = false

	for tracking in pairs(TrackingMeta) do
		local ok = pcall(function()
			local entry = tracking[Path]

			if type(entry) ~= "table" then
				return
			end

			local objectives = entry.Objectives

			if type(objectives) ~= "table" then
				return
			end

			for i, questObjective in ipairs(Quest.Obj) do
				local objective = findServerObjective(
					objectives,
					i,
					questObjective
				)

				if type(objective) == "table" then
					local progress = readNumber(objective.Progress)

					if progress and progress >= 0 then
						any = true

						if not merged[i] or progress > merged[i] then
							merged[i] = progress
						end
					end
				end
			end
		end)

		if not ok then
			TrackingMeta[tracking] = nil
		end
	end

	if not any then return end

	for i, obj in ipairs(Quest.Obj) do
		local progress = merged[i]

		if progress ~= nil then
			progress = math.min(progress, obj.N)

			local current = Progress[i] or 0

			if progress > current then
				Progress[i] = progress
				remember(Path, i, progress)
				LastProgressAt = os.clock()
			end

			ServerProgress[i] = math.max(
				ServerProgress[i] or 0,
				progress
			)

			if obj.T == "Train" and Totals[obj.Stat] ~= nil then
				Baseline[i] = Totals[obj.Stat] - (Progress[i] or 0)
			end
		end
	end
end

local function stopHold()
	if HoldConn then
		HoldConn:Disconnect()
		HoldConn = nil
	end
	HoldKey = nil
	HoldFn = nil
end

local function holdTo(key, fn)
	HoldFn = fn
	if HoldKey == key and HoldConn then return end
	if HoldConn then HoldConn:Disconnect() end
	HoldKey = key
	HoldConn = RunService.Heartbeat:Connect(function(dt)
		if not alive() or not HoldFn then return end
		local ok, cf = pcall(HoldFn)
		if not ok or not cf then return end
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if Combat.TeleportMode == "Tween" then
			local cur = root.CFrame
			local dist = (cur.Position - cf.Position).Magnitude
			if dist > 0.5 then
				local step = math.min(1, (Combat.TweenSpeed * dt) / dist)
				root.CFrame = cur:Lerp(cf, step)
			else
				root.CFrame = cf
			end
		else
			char:PivotTo(cf)
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)
end

local function unequip()
	if Equipped then
		EquipFn(Equipped, false)
		Equipped = nil
	end
end

local function setQuest(i)
	local suffix = Line.Order[i]
	Path = Line.Prefix .. "." .. suffix
	CurIdx = i
	Quest = Line.Quests[suffix]
	if not Quest then
		Message = "missing quest data for " .. Path
		Quest = { Name = Path, Obj = {} }
	end
	refreshTotals()
	Progress = {}
	ServerProgress = {}
	Baseline = {}

    local saved = LineName and MEM[LineName] and MEM[LineName].Quests[Path]
    for j, obj in ipairs(Quest.Obj) do
        if obj.T == "Train" then
            local total = Totals[obj.Stat]
            if total ~= nil then
                Baseline[j] = total
            end
        else
            local value = saved and saved[j]
            if type(value) == "number" then
                Progress[j] = math.min(value, obj.N)
            end
        end
    end
	SummonTried = false
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	SpawnerCache = {}
	LastSpecialKey = nil
	StartOk = true
	LastStart = 0
	LastRedeem = 0
	LastFollow = 0
	LastProgressAt = os.clock()
	pendingRedeem = {}
	unequip()
	stopHold()
	applyServerProgress()
	State = "active"
	dbg("quest set", Path, Quest.Name)
end

local function markUpTo(idx)
	for i = 1, idx - 1 do
		markCompleted(Line.Prefix .. "." .. Line.Order[i])
	end
end

local function adoptPath(path)
	local i = indexOfSuffix(suffixOf(path))
	if not i then return false end
	markUpTo(i)
	if Path ~= path then
		setQuest(i)
	else
		StartOk = true
	end
	pcall(Zap.followQuest.call, path)
	return true
end

local function refreshSelection()
	if not Line then return false end
	BestPath, BestEntry = selectTracking()
	if not BestPath then return false end
	if Path ~= BestPath then
		adoptPath(BestPath)
		BestPath, BestEntry = selectTracking()
	end
	return true
end

local function updateLocalProgress()
	if not Quest then return end
	for i, obj in ipairs(Quest.Obj) do
		if obj.T == "Train" then
			local total = Totals[obj.Stat]
			if total then
				if Baseline[i] == nil then Baseline[i] = total end
				local est = math.min(total - Baseline[i], obj.N)
				if est > (Progress[i] or 0) then
					Progress[i] = est
					remember(Path, i, est)
					LastProgressAt = os.clock()
				end
			end
		end
	end
end

local function allDone()
	if not Quest or #Quest.Obj == 0 then return false end
	for i, obj in ipairs(Quest.Obj) do
		if (Progress[i] or 0) < obj.N then return false end
	end
	return true
end

local function currentObjective()
	if not Quest then return nil end
	for i, obj in ipairs(Quest.Obj) do
		if (Progress[i] or 0) < obj.N then return i, obj end
	end
	return nil
end

local function bestArea(stat)
	local zones = Workspace:FindFirstChild("Zones")
	local folder = zones and zones:FindFirstChild("Training")
	if not folder then return nil end
	local total = Totals[stat] or 0
	if total < CONFIG.MIN_AREA_STAT then return nil end
	local best
	for _, part in ipairs(folder:GetChildren()) do
		if part:IsA("BasePart") and part.Name:find(stat) then
			local v = ConvertFn(part.Name:gsub("_" .. stat, ""))
			if total >= v and (not best or v > best.Value) then
				best = { Part = part, Value = v }
			end
		end
	end
	return best
end

local function findChampionId()
	if #ChampionIds > 0 then return ChampionIds[1] end
	local found
	eachPlayerData(function(pd)
		if found then return end
		for _, value in pairs(pd) do
			if type(value) == "table" then
				for _, entry in pairs(value) do
					if type(entry) == "table" and type(entry.id) == "string" and type(entry.kind) == "string" then
						found = entry.id
						return
					end
				end
			end
		end
	end)
	return found
end

local function addProgress(i, amount)
	if not Quest or not Quest.Obj[i] then return end
	local obj = Quest.Obj[i]
	local before = Progress[i] or 0
	if before >= obj.N then return end
	Progress[i] = math.min(before + amount, obj.N)
	remember(Path, i, Progress[i])
	LastProgressAt = os.clock()
end

local function lockedDeath()
	local mob = LockedMob
	local model = LockedModel
	local id = LockedId
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	if model then DeadSeen[model] = os.clock() end
	if id then DeadSeen[id] = os.clock() end
	if not alive() or not Quest or not mob then return end
	for i, obj in ipairs(Quest.Obj) do
		if obj.T == "Mob" and nameMatch(mob, obj.Mob) then
			addProgress(i, 1)
			dbg("locked kill", mob, Progress[i], obj.N)
			break
		end
	end
end

local function nearKill(typeName, pos, key)
	if not alive() or not Quest then return end
	if key and DeadSeen[key] then return end
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not pos then return end
	if (root.Position - pos).Magnitude > CONFIG.KILL_RADIUS then return end
	for i, obj in ipairs(Quest.Obj) do
		if obj.T == "Mob" and nameMatch(typeName, obj.Mob) and (Progress[i] or 0) < obj.N then
			if key then DeadSeen[key] = os.clock() end
			addProgress(i, 1)
			dbg("near kill", typeName, Progress[i], obj.N)
			break
		end
	end
end

local function entityPos(e)
	if e.Model and e.Model.Parent then
		local ok, piv = pcall(function() return e.Model:GetPivot() end)
		if ok then return piv.Position end
	end
	return e.Pos
end

Zap.spawnEntities.setCallback(function(ids, types, models, positions, rotations, healths, maxHealths)
	for i, id in ipairs(ids) do
		local p = positions and positions[i]
		Entities[id] = {
			Id = id,
			Type = (types and types[i]) or "",
			Model = models and models[i],
			Pos = p and Vector3.new(p.X, p.Y, p.Z) or nil,
			Rot = (rotations and rotations[i]) or 0,
			Hp = (healths and healths[i]) or 0,
		}
	end
end)

Zap.despawnEntities.setCallback(function(ids)
	for _, id in ipairs(ids) do
		local e = Entities[id]
		if LockedId == id then
			lockedDeath()
		elseif e then
			nearKill(e.Type, entityPos(e), id)
		end
		Entities[id] = nil
	end
end)

Zap.replicateEntities.setCallback(function(pack)
	if type(pack) ~= "table" then return end
	for i, id in ipairs(pack.ids or {}) do
		local e = Entities[id]
		if e then
			local p = pack.positions and pack.positions[i]
			if p then e.Pos = Vector3.new(p.X, p.Y, p.Z) end
			local r = pack.rotations and pack.rotations[i]
			if r then e.Rot = r end
		end
	end
end)

Zap.replicateEntityHealths.setCallback(function(ids, vals)
	for i, id in ipairs(ids) do
		local e = Entities[id]
		local hp = vals and vals[i]
		if e and hp then
			e.Hp = hp
			if hp <= 0 then
				if LockedId == id then
					lockedDeath()
				else
					nearKill(e.Type, entityPos(e), id)
				end
			end
		end
	end
end)

Zap.syncPowerCooldown.setCallback(function(info)
	if type(info) == "table" and info.powerId then
		PowerCooldowns[info.powerId] = os.clock() + (tonumber(info.remaining) or 0)
	end
end)

task.spawn(function()
	local folder = Workspace:WaitForChild("ClientEntities", 30)
	if not folder then return end
	folder.ChildRemoved:Connect(function(m)
		if LockedModel == m then
			lockedDeath()
		end
	end)
end)

Zap.approveChampionRoll.setCallback(function(list)
	if type(list) ~= "table" then return end
	for _, c in ipairs(list) do
		if type(c) == "table" and type(c.id) == "string" then
			ChampionIds[#ChampionIds + 1] = c.id
		end
	end
end)

Zap.notifyQuestCompleted.setCallback(function(path)
	if type(path) == "string" then
		pendingRedeem[path] = true
		dbg("notifyQuestCompleted", path)
	end
end)

local function finishCurrent()
	markCompleted(Path)
	pendingRedeem = {}
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	SpawnerCache = {}
	LastSpecialKey = nil
	CurIdx = 0
	unequip()
	stopHold()
	Path = nil
	Quest = nil
	Progress = {}
	ServerProgress = {}
	Baseline = {}
	BestPath = nil
	BestEntry = nil
	local done = true
	for _, s in ipairs(Line.Order) do
		if not Line.Completed[Line.Prefix .. "." .. s] then
			done = false
			break
		end
	end
	if done then
		State = "done"
		Message = "line complete"
	else
		State = "starting"
		StartOk = false
		LastStart = 0
	end
end

Zap.autoQuestEvent.setCallback(function(ev)
	if type(ev) ~= "table" then return end
	if ev.message then Message = ev.message end
	dbg("autoQuestEvent", ev.kind, ev.questPath, ev.nextQuestPath)
	if not Line then return end
	local prefix = Line.Prefix .. "."
	if ev.kind == "Completed" and ev.questPath then
		pendingRedeem[ev.questPath] = true
	elseif ev.kind == "LineComplete" then
		if alive() and ev.questPath and ev.questPath:sub(1, #prefix) == prefix then
			markCompleted(Path)
			State = "done"
		end
	elseif ev.kind == "Restarted" then
		Progress = {}
		ServerProgress = {}
		Baseline = {}
		if ev.questPath then
			Line.Completed[ev.questPath] = nil
			if LineName and MEM[LineName] then
				MEM[LineName].Quests[ev.questPath] = nil
				MEM[LineName].Completed[ev.questPath] = nil
			end
			for t in pairs(TrackingMeta) do
				local ok = pcall(function() return t[ev.questPath] ~= nil end)
				if ok then TrackingMeta[t] = nil end
			end
		end
	elseif ev.kind == "NextStarted" then
		local path = ev.nextQuestPath or ev.questPath
		if type(path) == "string" and path:sub(1, #prefix) == prefix then
			if ev.questPath and ev.questPath:sub(1, #prefix) == prefix then
				markCompleted(ev.questPath)
			end
			adoptPath(path)
			refreshSelection()
			applyServerProgress()
		end
	end
end)

local function tryRedeem()
	if not Path then return false end
	State = "redeeming"
	local results = table.pack(pcall(Zap.redeemQuest.call, Path))
	local success = results[1] == true and results[2] == true
	local msg = results[1] == true and results[3] or results[2]
	dbg("redeem", Path, success, msg)
	if success then
		pendingRedeem[Path] = nil
		finishCurrent()
		task.wait(0.25)
		poll()
		return true
	end
	local m = tostring(msg or ""):lower()
	if msg then Message = msg end
	if m:find("already") and m:find("redeem") then
		finishCurrent()
		task.wait(0.25)
		poll()
		return true
	end
	if Quest then
		for i = #Quest.Obj, 1, -1 do
			local obj = Quest.Obj[i]
			if (Progress[i] or 0) >= obj.N then
				if obj.T == "Train" and Totals[obj.Stat] then
					Progress[i] = obj.N - 1
					Baseline[i] = Totals[obj.Stat] - (obj.N - 1)
				else
					Progress[i] = obj.N - 1
				end
				remember(Path, i, Progress[i])
				break
			end
		end
	end
	State = "active"
	return false
end

local function discover()
	poll()
	if refreshSelection() then
		applyServerProgress()
		return true
	end
	local oldTimeout = Zap.CONFIG.CALL_TIMEOUT
	Zap.CONFIG.CALL_TIMEOUT = CONFIG.PROBE_TIMEOUT
	local prevPath = nil
	for i, suffix in ipairs(Line.Order) do
		if not alive() then break end
		local path = Line.Prefix .. "." .. suffix
		if Line.Completed[path] then continue end
		local results = table.pack(pcall(Zap.startQuest.call, path))
		local ok = results[1] == true and results[2] == true
		local msg = results[1] == true and results[3] or results[2]
		local m = tostring(msg or ""):lower()
		dbg("probe", path, ok, msg)
		if m:find("redeem") or m:find("completed") or m:find("finished") then
			markCompleted(path)
		elseif m:find("requirement") or m:find("locked") or m:find("previous") then
			Zap.CONFIG.CALL_TIMEOUT = oldTimeout
			if prevPath then
				adoptPath(prevPath)
				StartOk = false
				if msg then Message = msg end
				return true
			end
		elseif ok or m:find("already") or m:find("active") or m:find("progress") or m:find("started") then
			Zap.CONFIG.CALL_TIMEOUT = oldTimeout
			adoptPath(path)
			StartOk = true
			return true
		else
			Zap.CONFIG.CALL_TIMEOUT = oldTimeout
			adoptPath(path)
			StartOk = false
			if msg then Message = msg end
			return true
		end
		prevPath = path
	end
	Zap.CONFIG.CALL_TIMEOUT = oldTimeout
	State = "done"
	Message = "line complete"
	return false
end

local function driveTrain(obj)
	local stat = obj.Stat
	if stat == "Speed" or stat == "Agility" then
		if Equipped then unequip() end
		PassiveFn(stat)
		local area = bestArea(stat)
		if area then
			holdTo(area.Part, function() return area.Part.CFrame + CONFIG.AREA_OFFSET end)
		else
			stopHold()
		end
		task.wait(CONFIG.TICK)
		return
	end
	if Equipped ~= stat then
		unequip()
		EquipFn(stat, true)
		Equipped = stat
	end
	if stat == "Sword" then
		stopHold()
		pcall(Zap.trainActiveStat.call)
		task.wait(CONFIG.ACTIVE_TRAIN_INTERVAL)
		return
	end
	local area = bestArea(stat)
	if area then
		holdTo(area.Part, function() return area.Part.CFrame + CONFIG.AREA_OFFSET end)
		task.wait(CONFIG.TICK)
	else
		stopHold()
		pcall(Zap.trainActiveStat.call)
		task.wait(CONFIG.ACTIVE_TRAIN_INTERVAL)
	end
end

local function findSpawner(mobName)
	local cached = SpawnerCache[mobName]
	if cached and os.clock() - cached.At < CONFIG.SPAWNER_RESCAN then
		return cached.Pos
	end
	local folder = Workspace:FindFirstChild("MobSpawners")
	if not folder then return nil end
	local inst = folder:FindFirstChild(mobName, true)
	if not inst then
		local alts = ALIASES[tostring(mobName):lower()]
		if alts then
			for _, alt in ipairs(alts) do
				inst = folder:FindFirstChild(alt, true)
				if inst then break end
			end
		end
	end
	if not inst then
		for _, d in ipairs(folder:GetDescendants()) do
			if nameMatch(d.Name, mobName) then
				inst = d
				break
			end
		end
	end
	if not inst then return nil end
	local pos
	if inst:IsA("BasePart") then
		pos = inst.Position
	elseif inst:IsA("Model") then
		local ok, piv = pcall(function() return inst:GetPivot() end)
		if ok then pos = piv.Position end
	end
	if pos then
		SpawnerCache[mobName] = { Pos = pos, At = os.clock() }
		dbg("spawner", inst:GetFullName())
	end
	return pos
end

local function findClientModel(mobName)
	local folder = Workspace:FindFirstChild("ClientEntities")
	if not folder then return nil end
	local exact = folder:FindFirstChild(mobName)
	if exact and exact:IsA("Model") then return exact end
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and nameMatch(m.Name, mobName) then return m end
	end
	return nil
end

local function resolveId(model, mobName)
	if LockedId then
		local e = Entities[LockedId]
		if e and e.Model == model then return LockedId end
		LockedId = nil
	end
	for id, e in pairs(Entities) do
		if e.Model == model then
			LockedId = id
			return id
		end
	end
	local ok, piv = pcall(function() return model:GetPivot() end)
	if ok then
		local best, bestDist
		for id, e in pairs(Entities) do
			if e.Hp > 0 and nameMatch(e.Type, mobName) then
				local ep = entityPos(e)
				if ep then
					local d = (ep - piv.Position).Magnitude
					if d < 15 and (not bestDist or d < bestDist) then
						best, bestDist = id, d
					end
				end
			end
		end
		if best then
			LockedId = best
			return best
		end
	end
	return nil
end

local function huntCFrame(pos, look)
	local off
	if Combat.Position == "Above" then
		off = Vector3.new(0, Combat.Offset, 0)
	elseif Combat.Position == "Below" then
		off = Vector3.new(0, -Combat.Offset, 0)
	else
		if not look or look.Magnitude < 0.01 then look = Vector3.new(0, 0, 1) end
		off = -look.Unit * Combat.Offset
	end
	local at = pos + off
	return CFrame.lookAt(at, pos)
end

local function ensureSpecial()
	if not Combat.UseSkills or #Combat.Skills == 0 then return end
	local kind = Combat.SpecialKind
	if not kind or kind == "" then return end
	local slot = Combat.SpecialSlot or 0
	local key = kind .. ":" .. tostring(slot)
	local now = os.clock()
	if LastSpecialKey == key and now - LastSpecialAt < 10 then return end
	LastSpecialKey = key
	LastSpecialAt = now
	pcall(function()
		Zap.selectSpecialSlot.fire({ kind = kind, slotIndex = slot })
		Zap.sendEvents()
	end)
	dbg("special selected", kind, slot)
end

local KEY_FIELDS = { "Key", "Keybind", "Bind", "Hotkey", "KeybindKey", "BoundKey" }

local function keyName(v)
	if typeof(v) == "EnumItem" then return v.Name end
	if type(v) == "string" then return v end
	return nil
end

local function refreshKeybinds()
	local now = os.clock()
	if now - KeybindCache.At < 5 then return KeybindCache.Map end
	local map = {}
	eachPlayerData(function(pd)
		local function consider(container)
			if type(container) ~= "table" then return end
			for id, entry in pairs(container) do
				if type(id) == "string" then
					if type(entry) == "table" then
						for _, f in ipairs(KEY_FIELDS) do
							local k = keyName(entry[f])
							if k then map[k:upper()] = id end
						end
					elseif type(entry) == "string" then
						map[entry:upper()] = id
					end
				elseif type(id) == "string" and #id == 1 and type(entry) == "string" then
					map[id:upper()] = entry
				end
			end
		end
		consider(pd.Powers)
		consider(pd.PowerKeybinds)
		consider(pd.Keybinds)
		for k, v in pairs(pd) do
			if type(k) == "string" and (k:lower():find("power") or k:lower():find("keybind")) then
				consider(v)
			end
		end
	end)
	KeybindCache.At = now
	KeybindCache.Map = map
	if CONFIG.DEBUG then
		for k, id in pairs(map) do dbg("keybind", k, id) end
	end
	return map
end

local function drivePowers()
	if not Combat.UsePowers or #Combat.PowerKeys == 0 then return end
	local now = os.clock()
	if now - LastPower < Combat.PowerInterval then return end
	local map = refreshKeybinds()
	for _ = 1, #Combat.PowerKeys do
		PowerIndex = (PowerIndex % #Combat.PowerKeys) + 1
		local key = Combat.PowerKeys[PowerIndex]
		local id = map[tostring(key):upper()]
		if id and (PowerCooldowns[id] or 0) <= now then
			LastPower = now
			pcall(function()
				Zap.createServerPower.fire(id)
				Zap.sendEvents()
			end)
			task.delay(Combat.SkillHold, function()
				pcall(function()
					Zap.setServerPowerReleased.fire(id)
					Zap.sendEvents()
				end)
			end)
			dbg("power cast", key, id)
			return
		end
	end
end

local function driveMob(obj)
	if LockedModel and not LockedModel.Parent then
		lockedDeath()
	end
	if not LockedModel then
		local spPos = findSpawner(obj.Mob)
		if not spPos then
			stopHold()
			Message = "no spawner for " .. obj.Mob
			task.wait(0.5)
			return
		end
		holdTo("spawner:" .. obj.Mob, function()
			return CFrame.new(spPos + CONFIG.SPAWNER_OFFSET)
		end)
		local model = findClientModel(obj.Mob)
		if model then
			LockedModel = model
			LockedId = nil
			LockedMob = obj.Mob
			dbg("locked", model:GetFullName())
		else
			Message = "waiting for " .. obj.Mob .. " spawn"
			task.wait(CONFIG.TICK)
			return
		end
	end
	local model = LockedModel
	holdTo(model, function()
		if not model.Parent then return nil end
		local ok, piv = pcall(function() return model:GetPivot() end)
		if not ok then return nil end
		return huntCFrame(piv.Position, piv.LookVector)
	end)
	if Combat.UseM1 and Equipped ~= "Strength" then
		unequip()
		EquipFn("Strength", true)
		Equipped = "Strength"
	end
	local now = os.clock()
	local id = resolveId(model, obj.Mob)
	if id and Combat.UseM1 and now - LastAttack >= CONFIG.ATTACK_INTERVAL then
		LastAttack = now
		pcall(function()
			Zap.attemptHitMobs.fire({ id }, { CONFIG.HIT_FLAG })
			Zap.sendEvents()
		end)
	end
	ensureSpecial()
	if Combat.UseSkills and #Combat.Skills > 0 and now - LastSkill >= Combat.SkillInterval then
		LastSkill = now
		SkillIndex = (SkillIndex % #Combat.Skills) + 1
		local key = Combat.Skills[SkillIndex]
		task.spawn(function()
			pcall(function()
				Zap.requestSpecialPressed.fire(key)
				Zap.sendEvents()
			end)
			task.wait(Combat.SkillHold)
			pcall(function()
				Zap.requestSpecialReleased.fire(key)
				Zap.sendEvents()
			end)
		end)
	end
	drivePowers()
	task.wait(CONFIG.TICK)
end

local function driveSummon(i)
	local now = os.clock()
	if SummonTried and now - LastSummon < CONFIG.SUMMON_RETRY then
		task.wait(0.3)
		return
	end
	LastSummon = now
	local id = findChampionId()
	if not id then
		pcall(function()
			Zap.requestChampionRoll.fire()
			Zap.sendEvents()
		end)
		local deadline = os.clock() + 5
		while os.clock() < deadline and #ChampionIds == 0 do task.wait(0.2) end
		id = ChampionIds[1] or findChampionId()
	end
	if id then
		pcall(function()
			Zap.toggleSummonChampion.fire(id)
			Zap.sendEvents()
		end)
		addProgress(i, 1)
		SummonTried = true
	else
		Message = "no champion available"
	end
	task.wait(0.3)
end

local function driver()
	while alive() do
		if State == "done" then
			task.wait(1)
			continue
		end
		if not Line then break end
		if not Path then
			if not discover() then continue end
		end
		applyServerProgress()
		local now = os.clock()
		if not StartOk and now - LastStart >= CONFIG.START_RETRY then
			LastStart = now
			local results = table.pack(pcall(Zap.startQuest.call, Path))
			local ok = results[1] == true and results[2] == true
			local msg = results[1] == true and results[3] or results[2]
			local m = tostring(msg or ""):lower()
			dbg("start", Path, ok, msg)
			if ok or m:find("active") or m:find("progress") or (m:find("already") and not m:find("redeem") and not m:find("completed")) then
				StartOk = true
				pcall(Zap.followQuest.call, Path)
				LastProgressAt = os.clock()
			elseif m:find("redeem") or m:find("completed") or m:find("finished") then
				finishCurrent()
				continue
			elseif msg then
				Message = msg
			end
		end
		if now - LastFollow >= CONFIG.FOLLOW_RETRY then
			LastFollow = now
			if BestPath ~= Path then
				pcall(Zap.followQuest.call, Path)
			end
		end
		updateLocalProgress()
		if pendingRedeem[Path] or allDone() then
			if now - LastRedeem >= CONFIG.REDEEM_RETRY then
				LastRedeem = now
				if tryRedeem() then
					task.wait(0.2)
					continue
				end
			end
		end
		local i, obj = currentObjective()
		if not obj then
			task.wait(0.2)
			continue
		end
		if obj.T == "Train" then
			driveTrain(obj)
		elseif obj.T == "Mob" then
			driveMob(obj)
		elseif obj.T == "Summon" then
			driveSummon(i)
		else
			task.wait(CONFIG.TICK)
		end
	end
	stopHold()
	unequip()
end

task.spawn(function()
	while Gen == genv.__InfinityQuestGen do
		if Running and Line then
			poll()
			refreshSelection()
			applyServerProgress()
			updateLocalProgress()
		end
		task.wait(CONFIG.STAT_POLL)
	end
end)

local M = {}
M.Lines = {}
M.CONFIG = CONFIG
M.Combat = Combat
M.Totals = Totals

function M.RegisterLine(name, data)
	assert(type(name) == "string" and type(data) == "table", "invalid line")
	assert(type(data.Prefix) == "string" and type(data.Order) == "table" and type(data.Quests) == "table", "invalid line data")
	data.Completed = data.Completed or {}
	local m = MEM[name]
	if m and m.Completed then
		for p in pairs(m.Completed) do data.Completed[p] = true end
	end
	M.Lines[name] = data
end

function M.GetLines()
	local names = {}
	for name in pairs(M.Lines) do names[#names + 1] = name end
	table.sort(names)
	return names
end

function M.Start(name)
	M.Stop()
	local line = M.Lines[name]
	assert(line, "unknown quest line: " .. tostring(name))
	if type(StopFarm) == "function" then pcall(StopFarm) end
	LineName = name
	Line = line
	Running = true
	StartedAt = tick()
	Message = nil
	Path = nil
	Quest = nil
	CurIdx = 0
	Progress = {}
	ServerProgress = {}
	Baseline = {}
	TrackingMeta = setmetatable({}, { __mode = "k" })
	BestPath = nil
	BestEntry = nil
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	SpawnerCache = {}
	DeadSeen = {}
	LastSpecialKey = nil
	PowerIndex = 0
	LastPower = 0
	KeybindCache.At = 0
	State = "starting"
	StartOk = false
	poll()
	Thread = task.spawn(driver)
end

function M.Stop()
	Running = false
	if Thread then
		pcall(task.cancel, Thread)
		Thread = nil
	end
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	SpawnerCache = {}
	LastSpecialKey = nil
	stopHold()
	unequip()
	State = "idle"
	Path = nil
	Quest = nil
	CurIdx = 0
	Line = nil
	LineName = nil
	BestPath = nil
	BestEntry = nil
end

function M.GetStatus()
	local objectives = {}
	if Quest then
		for i, obj in ipairs(Quest.Obj) do
			local label
			if obj.T == "Train" then
				label = obj.Stat
			elseif obj.T == "Mob" then
				label = "Kill " .. obj.Mob
			else
				label = "Summon Champion"
			end
			objectives[#objectives + 1] = { Label = label, Done = Progress[i] or 0, Need = obj.N }
		end
	end
	local redeemed, total = 0, 0
	if Line then
		total = #Line.Order
		for _, suffix in ipairs(Line.Order) do
			if Line.Completed[Line.Prefix .. "." .. suffix] then redeemed += 1 end
		end
	end
	return {
		Running = Running,
		Line = LineName,
		Path = Path,
		Name = Quest and Quest.Name or nil,
		State = State,
		Objectives = objectives,
		Redeemed = redeemed,
		Total = total,
		Runtime = Running and (tick() - StartedAt) or 0,
		Message = Message,
		Tracked = BestPath ~= nil and BestPath == Path,
	}
end

genv.__InfinityQuestCleanup = function()
	Running = false
	if Thread then
		pcall(task.cancel, Thread)
		Thread = nil
	end
	LockedModel = nil
	LockedId = nil
	LockedMob = nil
	LastSpecialKey = nil
	stopHold()
	unequip()
end

local function T(stat, n) return { T = "Train", Stat = stat, N = n } end
local function MB(mob, n) return { T = "Mob", Mob = mob, N = n } end
local function SM(n) return { T = "Summon", N = n } end

local INTER = { [9] = "9.1", [15] = "15.1", [20] = "20.1", [27] = "27.1", [33] = "33.1", [38] = "38.1", [43] = "43.1", [48] = "48.1" }
local Order = {}
for i = 1, 60 do
	Order[#Order + 1] = tostring(i)
	if INTER[i] then Order[#Order + 1] = INTER[i] end
end

M.RegisterLine("Boom", {
	Prefix = "Main.Boom",
	Order = Order,
	Quests = {
		["1"] = { Name = "First Steps", Obj = { T("Strength", 5) } },
		["2"] = { Name = "Building Strength", Obj = { T("Strength", 10) } },
		["3"] = { Name = "Inner Power", Obj = { T("Chakra", 20) } },
		["4"] = { Name = "The Blade", Obj = { T("Sword", 20) } },
		["5"] = { Name = "Iron Body", Obj = { T("Durability", 20) } },
		["6"] = { Name = "A New Ally", Obj = { SM(1) } },
		["7"] = { Name = "Flow Like Water", Obj = { T("Speed", 20), T("Agility", 20) } },
		["8"] = { Name = "Rising Force", Obj = { T("Strength", 100) } },
		["9"] = { Name = "Energy Unleashed", Obj = { T("Chakra", 100) } },
		["9.1"] = { Name = "Street Scuffle", Obj = { MB("Thug", 3) } },
		["10"] = { Name = "Steel Resolve", Obj = { T("Durability", 100) } },
		["11"] = { Name = "Sharpened Edge", Obj = { T("Sword", 100) } },
		["12"] = { Name = "Quickstep", Obj = { T("Speed", 500) } },
		["13"] = { Name = "Taking Flight", Obj = { T("Agility", 250), T("Chakra", 500) } },
		["14"] = { Name = "Invisible Armor", Obj = { T("Durability", 500) } },
		["15"] = { Name = "Titan Slayer", Obj = { T("Sword", 500) } },
		["15.1"] = { Name = "Kumo", Obj = { MB("Kumo", 1) } },
		["16"] = { Name = "Crushing Power", Obj = { T("Strength", 1000) } },
		["17"] = { Name = "Gathering Energy", Obj = { T("Chakra", 5000) } },
		["18"] = { Name = "Onigiri", Obj = { T("Sword", 5000) } },
		["19"] = { Name = "Hardened Core", Obj = { T("Durability", 5000) } },
		["20"] = { Name = "Focused Energy", Obj = { T("Chakra", 10000) } },
		["20.1"] = { Name = "Ghouls in Trouble", Obj = { MB("Commissioner", 5) } },
		["21"] = { Name = "Sixth Sense", Obj = { T("Durability", 5000), T("Speed", 5000) } },
		["22"] = { Name = "Soul of the Blade", Obj = { T("Strength", 10000), T("Sword", 10000) } },
		["23"] = { Name = "Reinforced Spirit", Obj = { T("Durability", 50000) } },
		["24"] = { Name = "Surging Chakra", Obj = { T("Chakra", 50000) } },
		["25"] = { Name = "Flying Slash", Obj = { T("Sword", 50000) } },
		["26"] = { Name = "Rising Might", Obj = { T("Strength", 50000) } },
		["27"] = { Name = "Blazing Momentum", Obj = { T("Speed", 50000), T("Agility", 50000) } },
		["27.1"] = { Name = "Shinobi Takedown", Obj = { MB("SandNinja", 5) } },
		["28"] = { Name = "Overwhelming Force", Obj = { T("Strength", 100000) } },
		["29"] = { Name = "Hero's Trial", Obj = { T("Sword", 100000) } },
		["30"] = { Name = "Invisible Armor", Obj = { T("Durability", 100000) } },
		["31"] = { Name = "Rapid Slash", Obj = { T("Sword", 500000), T("Speed", 500000) } },
		["32"] = { Name = "Charged Focus", Obj = { T("Chakra", 500000) } },
		["33"] = { Name = "Normal Punch", Obj = { T("Strength", 500000), T("Durability", 500000) } },
		["33.1"] = { Name = "Pirate Plunder", Obj = { MB("Pirate", 5) } },
		["34"] = { Name = "Worldbreaker Energy", Obj = { T("Chakra", 1000000) } },
		["35"] = { Name = "Cataclysm", Obj = { T("Durability", 1000000), T("Strength", 1000000) } },
		["36"] = { Name = "Executioner Blade", Obj = { T("Sword", 1000000), T("Chakra", 1000000) } },
		["37"] = { Name = "Rising Slash", Obj = { T("Durability", 5000000), T("Chakra", 5000000), T("Strength", 5000000) } },
		["38"] = { Name = "Gate Unlocked", Obj = { T("Durability", 10000000), T("Strength", 10000000) } },
		["38.1"] = { Name = "Alien Rampage", Obj = { MB("Saiyan", 5) } },
		["39"] = { Name = "Unshaken Power", Obj = { T("Durability", 100000000), T("Strength", 100000000) } },
		["40"] = { Name = "Dragon's Breath", Obj = { T("Chakra", 100000000) } },
		["41"] = { Name = "Awakened Warrior", Obj = { T("Chakra", 1e9), T("Strength", 1e9), T("Durability", 1e9) } },
		["42"] = { Name = "Susanoo", Obj = { T("Durability", 1e11), T("Chakra", 1e11), T("Strength", 1e11) } },
		["43"] = { Name = "Fallen Down", Obj = { T("Durability", 1e12), T("Chakra", 1e12), T("Strength", 1e12) } },
		["43.1"] = { Name = "Curse Showdown", Obj = { MB("Sorcerer", 5) } },
		["44"] = { Name = "Divergent Descent", Obj = { T("Chakra", 1e14), T("Strength", 1e14) } },
		["45"] = { Name = "Vessel", Obj = { T("Durability", 1e14) } },
		["46"] = { Name = "Black Flash", Obj = { T("Chakra", 1e15), T("Strength", 1e15) } },
		["47"] = { Name = "Heavenly Restriction", Obj = { T("Durability", 1e15) } },
		["48"] = { Name = "Strongest Warrior", Obj = { T("Chakra", 1e17) } },
		["48.1"] = { Name = "Goblins", Obj = { MB("Goblin", 15) } },
		["49"] = { Name = "Dragon Fist", Obj = { T("Strength", 1e17), T("Durability", 1e17) } },
		["50"] = { Name = "God's Wrath", Obj = { T("Strength", 1e18), T("Durability", 1e18), T("Chakra", 1e18) } },
		["51"] = { Name = "100%", Obj = { T("Strength", 1e20), T("Chakra", 1e20), T("Durability", 1e20) } },
		["52"] = { Name = "Marines", Obj = { MB("Marine", 15) } },
		["53"] = { Name = "Zoltraak", Obj = { T("Strength", 5e20), T("Chakra", 5e20), T("Durability", 5e20) } },
		["54"] = { Name = "Hollow Slayer", Obj = { MB("Hollow", 12) } },
		["55"] = { Name = "Spiritual Pressure", Obj = { T("Strength", 1e21), T("Chakra", 1e21), T("Sword", 1e21) } },
		["56"] = { Name = "Menos Grande", Obj = { MB("Menos", 10) } },
		["57"] = { Name = "Hollow Mode", Obj = { T("Strength", 3e21), T("Durability", 3e21), T("Sword", 3e21) } },
		["58"] = { Name = "Enemy of the Hidden Leaf", Obj = { MB("WhitePlant", 12) } },
		["59"] = { Name = "Final Gate Kick", Obj = { T("Durability", 5e22), T("Strength", 5e22) } },
		["60"] = { Name = "Planetary Sphere", Obj = { T("Chakra", 5e22) } },
	},
})

genv.InfinityQuest = M
return M
