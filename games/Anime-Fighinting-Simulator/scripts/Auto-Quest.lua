local CONFIG = {
	TICK = 0.1,
	ATTACK_INTERVAL = 0.15,
	ACTIVE_TRAIN_INTERVAL = 0.05,
	STAT_POLL = 0.5,
	REDEEM_RETRY = 2,
	START_RETRY = 5,
	SUMMON_RETRY = 8,
	PROBE_TIMEOUT = 1,
	SPAWNER_RESCAN = 5,
	KILL_RADIUS = 60,
	SPAWNER_OFFSET = Vector3.new(0, 6, 0),
	HIT_FLAG = 0,
	AREA_OFFSET = Vector3.new(0, 5, 0),
	MIN_AREA_STAT = 100,
	MOB_ALIASES = { Saiyan = { "Sayadin" } },
	SPECIAL_KINDS = { "Stand", "Nen", "Fruit", "Kagune", "Authority", "CursedTechnique", "Reiatsu", "Haki", "Quirk", "Grimoire", "BreathingStyle" },
	DEBUG = false,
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
if genv.__InfinityQuestCleanup then pcall(genv.__InfinityQuestCleanup) genv.__InfinityQuestCleanup = nil end
genv.__InfinityQuestGen = (genv.__InfinityQuestGen or 0) + 1
local Gen = genv.__InfinityQuestGen

local MEM = genv.__InfinityQuestMemory
if type(MEM) ~= "table" then MEM = {} genv.__InfinityQuestMemory = MEM end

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
	if Suffix and Suffixes[Suffix] then Number *= Suffixes[Suffix] end
	return Number
end

local ALIASES = {}
for k, list in pairs(CONFIG.MOB_ALIASES) do
	local t = {}
	for _, v in ipairs(list) do t[#t + 1] = tostring(v):lower() end
	ALIASES[tostring(k):lower()] = t
end
local function nameMatch(a, b)
	a = tostring(a):lower() b = tostring(b):lower()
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
	return (pcall(function() Zap.equipStat.fire({ statType = stat, state = state }) Zap.sendEvents() end))
end
local function defaultPassive(stat)
	if stat ~= "Agility" and stat ~= "Speed" then return false end
	return (pcall(function() Zap.trainPassiveStat.fire(stat) Zap.sendEvents() end))
end
local EquipFn = type(SetEquipStatus) == "function" and SetEquipStatus or defaultEquip
local PassiveFn = type(TrainPassiveStat) == "function" and TrainPassiveStat or defaultPassive

local DATA_KEY = Players.LocalPlayer.UserId .. "_PlayerData"
local Totals = {}
local Running = false
local LineName, Line, Path, Quest = nil, nil, nil, nil
local CurIdx = 0
local Progress, Done, Kills = {}, {}, {}
local Summoned = false
local State, Message = "idle", nil
local StartedAt = 0
local Equipped = nil
local SummonTried, LastSummon = false, 0
local StartOk, LastStart, LastRedeem = false, 0, 0
local LastAttack, LastSkill, SkillIndex = 0, 0, 0
local LastSpecialKey, LastSpecialAt = nil, 0
local PowerIndex, LastPower = 0, 0
local PowerCooldowns = {}
local KeybindCache = { At = 0, Map = {} }
local LockedModel, LockedId, LockedMob = nil, nil, nil
local SpawnerCache, DeadSeen = {}, {}
local pendingRedeem = {}
local Entities, ChampionIds = {}, {}
local Thread, HoldConn, HoldFn, HoldKey = nil, nil, nil, nil

local function alive() return Running and Gen == genv.__InfinityQuestGen end
local function dbg(...) if CONFIG.DEBUG then print("[Quest]", ...) end end

local function memFor(name)
	local m = MEM[name]
	if not m then m = { Completed = {}, Quests = {} } MEM[name] = m end
	return m
end
local function memQuest(name, path)
	local m = memFor(name)
	local q = m.Quests[path]
	if not q then q = { Kills = {}, Summoned = false } m.Quests[path] = q end
	return q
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
				if ok3 and type(pd) == "table" then pcall(fn, pd) end
			end
		end
	end
end
local function ingestStats(pd)
	local stats = pd.Stats
	if type(stats) ~= "table" then return end
	for name, info in pairs(stats) do
		local v = type(info) == "table" and tonumber(info.Stat) or tonumber(info)
		if v and v >= 0 then Totals[name] = v end
	end
end
local function refreshTotals() eachPlayerData(ingestStats) end

local function indexOfSuffix(suffix)
	if not Line then return nil end
	for i, s in ipairs(Line.Order) do if s == suffix then return i end end
	return nil
end
local function suffixOf(path) return path:sub(#Line.Prefix + 2) end

local function allTracking()
	local list = {}
	if type(getgc) ~= "function" then return list end
	local ok, objs = pcall(getgc, true)
	if not ok or type(objs) ~= "table" then return list end
	for _, o in ipairs(objs) do
		if type(o) == "table" then
			local tr = rawget(o, "Tracking")
			if type(tr) == "table" then list[#list + 1] = tr end
			local ok2, d = pcall(function() return o.data end)
			if ok2 and type(d) == "table" then
				local ok3, pd = pcall(function() return d[DATA_KEY] end)
				if ok3 and type(pd) == "table" then
					local tr2 = rawget(pd, "Tracking")
					if type(tr2) == "table" then list[#list + 1] = tr2 end
				end
			end
		end
	end
	return list
end
local function trackingFor(path)
	for _, tr in ipairs(allTracking()) do
		if type(tr[path]) == "table" then return tr end
	end
	return nil
end
local function ensurePinned()
	if not Path then return end
	if trackingFor(Path) then return end
	local followed = {}
	for _, tr in ipairs(allTracking()) do
		for k in pairs(tr) do
			if type(k) == "string" then followed[k] = true end
		end
	end
	for k in pairs(followed) do pcall(Zap.unfollowQuest.call, k) end
	pcall(Zap.followQuest.call, Path)
end

Zap.statGained.setCallback(function() refreshTotals() end)
Zap.championStatGained.setCallback(function() refreshTotals() end)

local function refreshProgress()
	if not Quest then return end
	local tr = trackingFor(Path)
	local entry = tr and tr[Path]
	local objs = type(entry) == "table" and entry.Objectives or nil
	for i, obj in ipairs(Quest.Obj) do
		if type(objs) == "table" then
			local o = objs[i]
			if o == nil then o = objs[tostring(i)] end
			if type(o) == "table" then
				local p = tonumber(o.Progress)
				if p then Progress[i] = math.min(p, obj.N) end
			else
				Progress[i] = obj.N
			end
		else
			if obj.T == "Mob" then Progress[i] = Kills[i] or 0
			elseif obj.T == "Summon" then Progress[i] = Summoned and 1 or 0
			else Progress[i] = Progress[i] or 0 end
		end
		Done[i] = (Progress[i] or 0) >= obj.N
	end
end
local function allDone()
	if not Quest or #Quest.Obj == 0 then return false end
	for i = 1, #Quest.Obj do if not Done[i] then return false end end
	return true
end
local function currentObjective()
	if not Quest then return nil end
	for i, obj in ipairs(Quest.Obj) do if not Done[i] then return i, obj end end
	return nil
end

local function stopHold()
	if HoldConn then HoldConn:Disconnect() HoldConn = nil end
	HoldKey, HoldFn = nil, nil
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
				root.CFrame = cur:Lerp(cf, math.min(1, (Combat.TweenSpeed * dt) / dist))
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
	if Equipped then EquipFn(Equipped, false) Equipped = nil end
end

local function setQuest(i)
	local suffix = Line.Order[i]
	Path = Line.Prefix .. "." .. suffix
	CurIdx = i
	Quest = Line.Quests[suffix]
	if not Quest then Message = "missing quest data for " .. Path Quest = { Name = Path, Obj = {} } end
	refreshTotals()
	local saved = LineName and MEM[LineName] and MEM[LineName].Quests[Path]
	Kills = saved and saved.Kills or {}
	Summoned = saved and saved.Summoned or false
	Progress, Done = {}, {}
	SummonTried = false
	LockedModel, LockedId, LockedMob = nil, nil, nil
	SpawnerCache = {}
	LastSpecialKey = nil
	StartOk = true
	LastStart, LastRedeem = 0, 0
	pendingRedeem = {}
	unequip()
	stopHold()
	ensurePinned()
	refreshProgress()
	State = "active"
	dbg("quest set", Path, Quest.Name)
end
local function markUpTo(idx)
	for i = 1, idx - 1 do markCompleted(Line.Prefix .. "." .. Line.Order[i]) end
end
local function adoptPath(path)
	local i = indexOfSuffix(suffixOf(path))
	if not i then return false end
	markUpTo(i)
	if Path ~= path then setQuest(i) else StartOk = true end
	return true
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
			if total >= v and (not best or v > best.Value) then best = { Part = part, Value = v } end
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
						found = entry.id return
					end
				end
			end
		end
	end)
	return found
end

local function addKill(i)
	Kills[i] = (Kills[i] or 0) + 1
	if LineName and Path then memQuest(LineName, Path).Kills = Kills end
end
local function lockedDeath()
	local mob, model, id = LockedMob, LockedModel, LockedId
	LockedModel, LockedId, LockedMob = nil, nil, nil
	if model then DeadSeen[model] = os.clock() end
	if id then DeadSeen[id] = os.clock() end
	if not alive() or not Quest or not mob then return end
	for i, obj in ipairs(Quest.Obj) do
		if obj.T == "Mob" and nameMatch(mob, obj.Mob) then addKill(i) dbg("locked kill", mob, Kills[i]) break end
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
		if obj.T == "Mob" and nameMatch(typeName, obj.Mob) and (Kills[i] or 0) < obj.N then
			if key then DeadSeen[key] = os.clock() end
			addKill(i) dbg("near kill", typeName, Kills[i]) break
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

Zap.spawnEntities.setCallback(function(ids, types, models, positions, rotations, healths)
	for i, id in ipairs(ids) do
		local p = positions and positions[i]
		Entities[id] = {
			Id = id, Type = (types and types[i]) or "", Model = models and models[i],
			Pos = p and Vector3.new(p.X, p.Y, p.Z) or nil,
			Rot = (rotations and rotations[i]) or 0, Hp = (healths and healths[i]) or 0,
		}
	end
end)
Zap.despawnEntities.setCallback(function(ids)
	for _, id in ipairs(ids) do
		local e = Entities[id]
		if LockedId == id then lockedDeath()
		elseif e then nearKill(e.Type, entityPos(e), id) end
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
				if LockedId == id then lockedDeath() else nearKill(e.Type, entityPos(e), id) end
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
	folder.ChildRemoved:Connect(function(m) if LockedModel == m then lockedDeath() end end)
end)
Zap.approveChampionRoll.setCallback(function(list)
	if type(list) ~= "table" then return end
	for _, c in ipairs(list) do
		if type(c) == "table" and type(c.id) == "string" then ChampionIds[#ChampionIds + 1] = c.id end
	end
end)
Zap.notifyQuestCompleted.setCallback(function(path)
	if type(path) == "string" then pendingRedeem[path] = true dbg("notifyQuestCompleted", path) end
end)

local function finishCurrent()
	markCompleted(Path)
	pendingRedeem = {}
	LockedModel, LockedId, LockedMob = nil, nil, nil
	SpawnerCache = {}
	LastSpecialKey = nil
	CurIdx = 0
	unequip() stopHold()
	Path, Quest = nil, nil
	Progress, Done, Kills = {}, {}, {}
	Summoned = false
	local done = true
	for _, s in ipairs(Line.Order) do
		if not Line.Completed[Line.Prefix .. "." .. s] then done = false break end
	end
	if done then State = "done" Message = "line complete"
	else State = "starting" StartOk = false LastStart = 0 end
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
			markCompleted(Path) State = "done"
		end
	elseif ev.kind == "Restarted" then
		if ev.questPath then
			Line.Completed[ev.questPath] = nil
			if LineName and MEM[LineName] then
				MEM[LineName].Quests[ev.questPath] = nil
				MEM[LineName].Completed[ev.questPath] = nil
			end
			if ev.questPath == Path then setQuest(CurIdx) end
		end
	elseif ev.kind == "NextStarted" then
		local path = ev.nextQuestPath or ev.questPath
		if type(path) == "string" and path:sub(1, #prefix) == prefix then
			if ev.questPath and ev.questPath:sub(1, #prefix) == prefix then markCompleted(ev.questPath) end
			adoptPath(path)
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
		return true
	end
	local m = tostring(msg or ""):lower()
	if msg then Message = msg end
	if m:find("already") and m:find("redeem") then
		finishCurrent() task.wait(0.25) return true
	end
	State = "active"
	return false
end

local function discover()
	refreshTotals()
	local oldTimeout = Zap.CONFIG.CALL_TIMEOUT
	Zap.CONFIG.CALL_TIMEOUT = CONFIG.PROBE_TIMEOUT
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
		else
			Zap.CONFIG.CALL_TIMEOUT = oldTimeout
			adoptPath(path)
			StartOk = ok == true or m:find("active") ~= nil or m:find("progress") ~= nil or m:find("started") ~= nil
			if msg then Message = msg end
			return true
		end
	end
	Zap.CONFIG.CALL_TIMEOUT = oldTimeout
	State = "done" Message = "line complete"
	return false
end

local function driveTrain(obj)
	local stat = obj.Stat
	if stat == "Speed" or stat == "Agility" then
		if Equipped then unequip() end
		PassiveFn(stat)
		local area = bestArea(stat)
		if area then holdTo(area.Part, function() return area.Part.CFrame + CONFIG.AREA_OFFSET end) else stopHold() end
		task.wait(CONFIG.TICK)
		return
	end
	if Equipped ~= stat then unequip() EquipFn(stat, true) Equipped = stat end
	if stat == "Sword" then
		stopHold() pcall(Zap.trainActiveStat.call) task.wait(CONFIG.ACTIVE_TRAIN_INTERVAL) return
	end
	local area = bestArea(stat)
	if area then
		holdTo(area.Part, function() return area.Part.CFrame + CONFIG.AREA_OFFSET end)
		task.wait(CONFIG.TICK)
	else
		stopHold() pcall(Zap.trainActiveStat.call) task.wait(CONFIG.ACTIVE_TRAIN_INTERVAL)
	end
end

local function findSpawner(mobName)
	local cached = SpawnerCache[mobName]
	if cached and os.clock() - cached.At < CONFIG.SPAWNER_RESCAN then return cached.Pos end
	local folder = Workspace:FindFirstChild("MobSpawners")
	if not folder then return nil end
	local inst = folder:FindFirstChild(mobName, true)
	if not inst then
		local alts = ALIASES[tostring(mobName):lower()]
		if alts then
			for _, alt in ipairs(alts) do inst = folder:FindFirstChild(alt, true) if inst then break end end
		end
	end
	if not inst then
		for _, d in ipairs(folder:GetDescendants()) do
			if nameMatch(d.Name, mobName) then inst = d break end
		end
	end
	if not inst then return nil end
	local pos
	if inst:IsA("BasePart") then pos = inst.Position
	elseif inst:IsA("Model") then
		local ok, piv = pcall(function() return inst:GetPivot() end)
		if ok then pos = piv.Position end
	end
	if pos then SpawnerCache[mobName] = { Pos = pos, At = os.clock() } dbg("spawner", inst:GetFullName()) end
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
		if e.Model == model then LockedId = id return id end
	end
	local ok, piv = pcall(function() return model:GetPivot() end)
	if ok then
		local best, bestDist
		for id, e in pairs(Entities) do
			if e.Hp > 0 and nameMatch(e.Type, mobName) then
				local ep = entityPos(e)
				if ep then
					local d = (ep - piv.Position).Magnitude
					if d < 15 and (not bestDist or d < bestDist) then best, bestDist = id, d end
				end
			end
		end
		if best then LockedId = best return best end
	end
	return nil
end
local function huntCFrame(pos, look)
	local off
	if Combat.Position == "Above" then off = Vector3.new(0, Combat.Offset, 0)
	elseif Combat.Position == "Below" then off = Vector3.new(0, -Combat.Offset, 0)
	else
		if not look or look.Magnitude < 0.01 then look = Vector3.new(0, 0, 1) end
		off = -look.Unit * Combat.Offset
	end
	return CFrame.lookAt(pos + off, pos)
end
local function ensureSpecial()
	if not Combat.UseSkills or #Combat.Skills == 0 then return end
	local kind = Combat.SpecialKind
	if not kind or kind == "" then return end
	local slot = Combat.SpecialSlot or 0
	local key = kind .. ":" .. tostring(slot)
	local now = os.clock()
	if LastSpecialKey == key and now - LastSpecialAt < 10 then return end
	LastSpecialKey, LastSpecialAt = key, now
	pcall(function() Zap.selectSpecialSlot.fire({ kind = kind, slotIndex = slot }) Zap.sendEvents() end)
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
					elseif type(entry) == "string" then map[entry:upper()] = id end
				elseif #id == 1 and type(entry) == "string" then map[id:upper()] = entry end
			end
		end
		consider(pd.Powers) consider(pd.PowerKeybinds) consider(pd.Keybinds)
		for k, v in pairs(pd) do
			if type(k) == "string" and (k:lower():find("power") or k:lower():find("keybind")) then consider(v) end
		end
	end)
	KeybindCache.At, KeybindCache.Map = now, map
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
			pcall(function() Zap.createServerPower.fire(id) Zap.sendEvents() end)
			task.delay(Combat.SkillHold, function() pcall(function() Zap.setServerPowerReleased.fire(id) Zap.sendEvents() end) end)
			return
		end
	end
end
local function driveMob(obj)
	if LockedModel and not LockedModel.Parent then lockedDeath() end
	if not LockedModel then
		local spPos = findSpawner(obj.Mob)
		if not spPos then stopHold() Message = "no spawner for " .. obj.Mob task.wait(0.5) return end
		holdTo("spawner:" .. obj.Mob, function() return CFrame.new(spPos + CONFIG.SPAWNER_OFFSET) end)
		local model = findClientModel(obj.Mob)
		if model then LockedModel, LockedId, LockedMob = model, nil, obj.Mob
		else Message = "waiting for " .. obj.Mob .. " spawn" task.wait(CONFIG.TICK) return end
	end
	local model = LockedModel
	holdTo(model, function()
		if not model.Parent then return nil end
		local ok, piv = pcall(function() return model:GetPivot() end)
		if not ok then return nil end
		return huntCFrame(piv.Position, piv.LookVector)
	end)
	if Combat.UseM1 and Equipped ~= "Strength" then unequip() EquipFn("Strength", true) Equipped = "Strength" end
	local now = os.clock()
	local id = resolveId(model, obj.Mob)
	if id and Combat.UseM1 and now - LastAttack >= CONFIG.ATTACK_INTERVAL then
		LastAttack = now
		pcall(function() Zap.attemptHitMobs.fire({ id }, { CONFIG.HIT_FLAG }) Zap.sendEvents() end)
	end
	ensureSpecial()
	if Combat.UseSkills and #Combat.Skills > 0 and now - LastSkill >= Combat.SkillInterval then
		LastSkill = now
		SkillIndex = (SkillIndex % #Combat.Skills) + 1
		local key = Combat.Skills[SkillIndex]
		task.spawn(function()
			pcall(function() Zap.requestSpecialPressed.fire(key) Zap.sendEvents() end)
			task.wait(Combat.SkillHold)
			pcall(function() Zap.requestSpecialReleased.fire(key) Zap.sendEvents() end)
		end)
	end
	drivePowers()
	task.wait(CONFIG.TICK)
end
local function driveSummon(i)
	local now = os.clock()
	if SummonTried and now - LastSummon < CONFIG.SUMMON_RETRY then task.wait(0.3) return end
	LastSummon = now
	local id = findChampionId()
	if not id then
		pcall(function() Zap.requestChampionRoll.fire() Zap.sendEvents() end)
		local deadline = os.clock() + 5
		while os.clock() < deadline and #ChampionIds == 0 do task.wait(0.2) end
		id = ChampionIds[1] or findChampionId()
	end
	if id then
		pcall(function() Zap.toggleSummonChampion.fire(id) Zap.sendEvents() end)
		Summoned = true
		if LineName and Path then memQuest(LineName, Path).Summoned = true end
		SummonTried = true
	else
		Message = "no champion available"
	end
	task.wait(0.3)
end

local function driver()
	while alive() do
		if State == "done" then task.wait(1) continue end
		if not Line then break end
		if not Path then if not discover() then continue end end
		refreshProgress()
		local now = os.clock()
		if not StartOk and now - LastStart >= CONFIG.START_RETRY then
			LastStart = now
			local results = table.pack(pcall(Zap.startQuest.call, Path))
			local ok = results[1] == true and results[2] == true
			local msg = results[1] == true and results[3] or results[2]
			local m = tostring(msg or ""):lower()
			if ok or m:find("active") or m:find("progress") or m:find("started") then
				StartOk = true
			elseif m:find("redeem") or m:find("completed") or m:find("finished") then
				finishCurrent() continue
			elseif msg then Message = msg end
		end
		if pendingRedeem[Path] or allDone() then
			if now - LastRedeem >= CONFIG.REDEEM_RETRY then
				LastRedeem = now
				if tryRedeem() then task.wait(0.2) continue end
			end
		end
		local i, obj = currentObjective()
		if not obj then task.wait(0.2) continue end
		if obj.T == "Train" then driveTrain(obj)
		elseif obj.T == "Mob" then driveMob(obj)
		elseif obj.T == "Summon" then driveSummon(i)
		else task.wait(CONFIG.TICK) end
	end
	stopHold() unequip()
end

task.spawn(function()
	while Gen == genv.__InfinityQuestGen do
		if Running and Line then
			refreshTotals()
			ensurePinned()
			refreshProgress()
		end
		task.wait(CONFIG.STAT_POLL)
	end
end)

local M = {}
M.Lines, M.CONFIG, M.Combat, M.Totals = {}, CONFIG, Combat, Totals

function M.RegisterLine(name, data)
	assert(type(name) == "string" and type(data) == "table", "invalid line")
	assert(type(data.Prefix) == "string" and type(data.Order) == "table" and type(data.Quests) == "table", "invalid line data")
	data.Completed = data.Completed or {}
	local m = MEM[name]
	if m and m.Completed then for p in pairs(m.Completed) do data.Completed[p] = true end end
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
	LineName, Line = name, line
	Running = true
	StartedAt = tick()
	Message, Path, Quest = nil, nil, nil
	CurIdx = 0
	Progress, Done, Kills = {}, {}, {}
	Summoned = false
	LockedModel, LockedId, LockedMob = nil, nil, nil
	SpawnerCache, DeadSeen = {}, {}
	LastSpecialKey = nil
	PowerIndex, LastPower = 0, 0
	KeybindCache.At = 0
	State, StartOk = "starting", false
	refreshTotals()
	Thread = task.spawn(driver)
end
function M.Stop()
	Running = false
	if Thread then pcall(task.cancel, Thread) Thread = nil end
	LockedModel, LockedId, LockedMob = nil, nil, nil
	SpawnerCache = {}
	LastSpecialKey = nil
	stopHold() unequip()
	State = "idle"
	Path, Quest, CurIdx = nil, nil, 0
	Line, LineName = nil, nil
end
function M.GetStatus()
	local objectives = {}
	if Quest then
		for i, obj in ipairs(Quest.Obj) do
			local label = obj.T == "Train" and obj.Stat or (obj.T == "Mob" and ("Kill " .. obj.Mob) or "Summon Champion")
			objectives[#objectives + 1] = { Label = label, Done = Progress[i] or 0, Need = obj.N, Complete = Done[i] == true }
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
		Running = Running, Line = LineName, Path = Path, Name = Quest and Quest.Name or nil,
		State = State, Objectives = objectives, Redeemed = redeemed, Total = total,
		Runtime = Running and (tick() - StartedAt) or 0, Message = Message, Tracked = true,
	}
end
genv.__InfinityQuestCleanup = function()
	Running = false
	if Thread then pcall(task.cancel, Thread) Thread = nil end
	LockedModel, LockedId, LockedMob = nil, nil, nil
	LastSpecialKey = nil
	stopHold() unequip()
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
