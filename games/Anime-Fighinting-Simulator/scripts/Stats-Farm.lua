local StatFarm = {}
local Players = cloneref(game:GetService("Players"));
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"));
local RunService = cloneref(game:GetService("RunService"));
local SelectedStat = nil

local StartHoldPosition, StopHoldPosition, UpdateFarmMode, ResetFarm, StopFarm, MaybeSwitchToSword, LoadTrainingAreas, UpdateBestArea, Convert, SyncFarmStat, OnStatGained, StartFarm, FormatNumber

local genv = (getgenv and getgenv()) or _G
local Zap = genv.ZapBypass
if not Zap then
	Zap = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/scripts/games/Anime-Fighinting-Simulator/modules/Zap.lua"))()
end
assert(type(Zap) == "table" and Zap.equipStat and Zap.clientSync, "Zap bypass failed to load")

local statFlags = {
	Chakra = 1,
	Durability = 2,
	Strength = 4,
	Sword = 8,
	Agility = 16,
	Speed = 32
}

local ACTIVE_TRAIN_INTERVAL = 0.05

local function TrainPassiveStat(Stat)
	if Stat ~= "Agility" and Stat ~= "Speed" then
		warn("Invalid passive stat:", Stat)
		return false
	end

	local success, err = pcall(function()
		Zap.trainPassiveStat.fire(Stat)
		Zap.sendEvents()
	end)

	if not success then
		warn("TrainPassiveStat Error:", err)
		return false
	end

	return true
end

local function SetEquipStatus(stat, state)
	if not statFlags[stat] then
		warn("Unknown stat:", stat)
		return false
	end

	local success, err = pcall(function()
		Zap.equipStat.fire({ statType = stat, state = state })
		Zap.sendEvents()
	end)

	if not success then
		warn("SetEquipStatus Error:", err)
		return false
	end

	return true
end

local DATA_KEY = Players.LocalPlayer.UserId .. "_PlayerData"
local SNAPSHOT_FLAG = "__InfinityXSnapshot"
local StatTotals = {}
local LastSyncInstance = nil

local function isPacket(t)
	if type(t) ~= "table" then return false end
	if rawget(t, SNAPSHOT_FLAG) then return false end
	local ok, data = pcall(function() return t.data end)
	if not ok or type(data) ~= "table" then return false end
	local ok2, playerData = pcall(function() return data[DATA_KEY] end)
	return ok2 and type(playerData) == "table"
end

local function ingestPacket(packet)
	if type(packet) ~= "table" then return end
	local ok, playerData = pcall(function() return packet.data[DATA_KEY] end)
	if not ok or type(playerData) ~= "table" then return end
	local stats = playerData.Stats
	if type(stats) ~= "table" then return end
	pcall(function()
		for name, info in pairs(stats) do
			local v
			if type(info) == "table" then
				v = tonumber(info.Stat)
			else
				v = tonumber(info)
			end
			if v and v >= 0 then
				local current = StatTotals[name]
				if not current or v > current then
					StatTotals[name] = v
				end
			end
		end
	end)
end

local function refreshFromGC()
	if type(getgc) ~= "function" then return end
	local ok, objects = pcall(getgc, true)
	if not ok or type(objects) ~= "table" then return end
	for _, obj in ipairs(objects) do
		if type(obj) == "table" and isPacket(obj) then
			ingestPacket(obj)
		end
	end
end

local function refreshFromReplicated()
	local lp = Players.LocalPlayer
	for name in pairs(statFlags) do
		local v = tonumber(lp:GetAttribute(name))
		if v and v >= 0 then
			local current = StatTotals[name]
			if not current or v > current then
				StatTotals[name] = v
			end
		end
	end
	for _, folderName in ipairs({ "Stats", "leaderstats" }) do
		local folder = lp:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				if statFlags[child.Name] and child:IsA("ValueBase") then
					local ok, raw = pcall(function() return child.Value end)
					if ok then
						local v
						if type(raw) == "string" then
							v = Convert(raw)
						else
							v = tonumber(raw)
						end
						if v and v >= 0 then
							local current = StatTotals[child.Name]
							if not current or v > current then
								StatTotals[child.Name] = v
							end
						end
					end
				end
			end
		end
	end
end

local function instanceToTable(inst)
	if inst:IsA("ValueBase") then
		local ok, value = pcall(function() return inst.Value end)
		if ok then return value end
		return nil
	end
	local t = {}
	for _, child in ipairs(inst:GetChildren()) do
		t[child.Name] = instanceToTable(child)
	end
	return t
end

local function packetFromInstance(inst)
	if typeof(inst) ~= "Instance" then return nil end
	if inst:IsA("ModuleScript") then return nil end
	local ok, t = pcall(instanceToTable, inst)
	if not ok or type(t) ~= "table" then return nil end
	local ok2, playerData = pcall(function() return t[DATA_KEY] end)
	if ok2 and type(playerData) == "table" then
		t[SNAPSHOT_FLAG] = true
		return { data = t }
	end
	if type(t.data) == "table" then
		local ok3, pd = pcall(function() return t.data[DATA_KEY] end)
		if ok3 and type(pd) == "table" then
			t[SNAPSHOT_FLAG] = true
			return t
		end
	end
	return nil
end

local ClientEvents = {}
ClientEvents.clientSync = {
	setCallback = function(callback)
		local alive = true
		local legacy = nil

		local function deliver()
			if not alive then return end
			callback({ { data = { [DATA_KEY] = { Stats = StatTotals } } } })
		end

		local disconnectZap = Zap.clientSync.setCallback(function(inst)
			if not alive then return end
			if typeof(inst) == "Instance" then
				LastSyncInstance = inst
				local packet = packetFromInstance(inst)
				if packet then ingestPacket(packet) end
			end
			refreshFromGC()
			deliver()
		end)

		for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
			if (obj:IsA("RemoteEvent") or obj:IsA("BindableEvent")) and obj.Name:lower() == "clientsync" then
				local signal = obj:IsA("RemoteEvent") and obj.OnClientEvent or obj.Event
				legacy = signal:Connect(function(...)
					if not alive then return end
					local args = table.pack(...)
					if isPacket(args[1]) then
						ingestPacket(args[1])
						deliver()
					end
				end)
				break
			end
		end

		task.spawn(function()
			while alive do
				refreshFromGC()
				refreshFromReplicated()
				if LastSyncInstance then
					local packet = packetFromInstance(LastSyncInstance)
					if packet then ingestPacket(packet) end
				end
				deliver()
				task.wait(0.5)
			end
		end)

		return function()
			alive = false
			if disconnectZap then disconnectZap() end
			if legacy then legacy:Disconnect() end
		end
	end
}


local Config = {}
local Farm = {
	AutoFarmStat = false,
	DataLoaded = false,

	CurrentStat = 0,
	LastStat = -1,

	CurrentArea = "None",
	NextArea = "None",
	CurrentDistance = 0,
	TrainingAreas = {},
	LastArea = nil,

	EquipStat = nil,
	EquippedStat = nil,
	AreaStat = nil,
	SyncStat = nil,
	IsPassiveStat = false,
	ShowAreas = true,
	SwordSwitched = false,

	FarmStart = nil,
	Thread = nil,
	TrainThread = nil,
	Connection = nil,
	HoldConnection = nil,
}
Config.Suffixes = {k = 1e3,
	m = 1e6, b = 1e9, t = 1e12,
	qd = 1e15, qn = 1e18, sx = 1e21,
	sp = 1e24, oc = 1e27, nd = 1e30,
	dc = 1e33, ud = 1e36, dd = 1e39
}

StartHoldPosition = function()
	StopHoldPosition()
	Farm.HoldConnection = RunService.Heartbeat:Connect(function()
		if not Farm.AutoFarmStat or not Farm.LastArea then
			return
		end

		local Character = Players.LocalPlayer.Character
		local Root = Character and Character:FindFirstChild("HumanoidRootPart")

		if not Root then
			return
		end

		Character:PivotTo(Farm.LastArea.Position)

		Root.AssemblyLinearVelocity = Vector3.zero
		Root.AssemblyAngularVelocity = Vector3.zero
	end)
end
StopHoldPosition = function()
	if Farm.HoldConnection then
		Farm.HoldConnection:Disconnect()
		Farm.HoldConnection = nil
	end
end
UpdateFarmMode = function()
	Farm.EquipStat = SelectedStat
	Farm.AreaStat = SelectedStat
	Farm.SyncStat = SelectedStat

	Farm.IsPassiveStat = false
	Farm.ShowAreas = true

	if SelectedStat == "Durability + Sword" then
		Farm.EquipStat = "Durability"
		Farm.AreaStat = "Durability"
		Farm.SyncStat = "Durability"

	elseif SelectedStat == "Sword" then
		Farm.ShowAreas = false

	elseif SelectedStat == "Agility" or SelectedStat == "Speed" then
		Farm.IsPassiveStat = true
		Farm.ShowAreas = true
		Farm.SyncStat = SelectedStat
		Farm.EquipStat = nil
	end
end
ResetFarm = function()
	Farm.DataLoaded = false

	Farm.CurrentStat = 0
	Farm.LastStat = -1

	Farm.CurrentArea = "None"
	Farm.NextArea = "None"
	Farm.CurrentDistance = 0

	Farm.LastArea = nil
	Farm.FarmStart = nil

	Farm.EquipStat = nil
	Farm.EquippedStat = nil
	Farm.AreaStat = nil
	Farm.SyncStat = nil

	Farm.IsPassiveStat = false
	Farm.ShowAreas = true
	Farm.SwordSwitched = false

	table.clear(Farm.TrainingAreas)
end
StopFarm = function()
	Farm.AutoFarmStat = false

	StopHoldPosition()

	if Farm.Connection then
		local connection = Farm.Connection
		Farm.Connection = nil

		pcall(function()
			if type(connection) == "function" then
				connection()
			elseif typeof(connection) == "RBXScriptConnection" then
				connection:Disconnect()
			elseif type(connection) == "table" and type(connection.Disconnect) == "function" then
				connection:Disconnect()
			end
		end)
	end

	if Farm.Thread then
		pcall(task.cancel, Farm.Thread)
		Farm.Thread = nil
	end

	if Farm.TrainThread then
		pcall(task.cancel, Farm.TrainThread)
		Farm.TrainThread = nil
	end

	if Farm.EquippedStat then
		SetEquipStatus(Farm.EquippedStat, false)
		Farm.EquippedStat = nil
	end

	ResetFarm()
end

MaybeSwitchToSword = function()
	if SelectedStat ~= "Durability + Sword" or Farm.SwordSwitched then return end
	if Farm.CurrentStat < 100 then return end
	Farm.SwordSwitched = true

	if Farm.EquippedStat then
		SetEquipStatus(Farm.EquippedStat, false)
		Farm.EquippedStat = nil
	end

	SetEquipStatus("Durability", false)
	SetEquipStatus("Sword", true)
	Farm.EquippedStat = "Sword"
	Farm.EquipStat = "Sword"
end

LoadTrainingAreas = function()
	table.clear(Farm.TrainingAreas)

	if not Farm.ShowAreas then
		return
	end

	for _, Part in ipairs(workspace.Zones.Training:GetChildren()) do
		if Part:IsA("BasePart") and Part.Name:find(Farm.AreaStat) then
			table.insert(Farm.TrainingAreas, {
				Part = Part,
				Position = Part.CFrame + Vector3.new(0, 5, 0),
				Value = Convert(Part.Name:gsub("_" .. Farm.AreaStat, ""))
			})
		end
	end

	table.sort(Farm.TrainingAreas, function(a, b)
		return a.Value < b.Value
	end)
end
UpdateBestArea = function()
	if not Farm.ShowAreas then
		Farm.LastArea = nil
		StopHoldPosition()
		return
	end

	local Areas = Farm.TrainingAreas
	local Best, BestIndex

	for i = #Areas, 1, -1 do
		if Farm.CurrentStat >= Areas[i].Value then
			Best, BestIndex = Areas[i], i
			break
		end
	end

	if not Best or Farm.CurrentStat < 100 then
		Farm.LastArea = nil
		StopHoldPosition()
		Farm.CurrentArea = "Training..."
		Farm.NextArea = Areas[1] and Areas[1].Part.Name or "100 Required"
		Farm.CurrentDistance = 0
		return
	end

	if not Farm.LastArea or Farm.LastArea.Part ~= Best.Part then
		Farm.LastArea = Best
		StopHoldPosition()
		Farm.CurrentArea = Best.Part.Name
	end

	Farm.NextArea = Areas[BestIndex + 1] and Areas[BestIndex + 1].Part.Name or "MAX"
end

Convert = function(Value)
	Value = tostring(Value):lower()

	local Number = tonumber(Value:match("[%d%.]+")) or 0
	local Suffix = Value:match("%a+")

	if Config.Suffixes[Suffix] then
		Number *= Config.Suffixes[Suffix]
	end

	return Number
end

SyncFarmStat = function()
	if not Farm.AutoFarmStat or not Farm.SyncStat then return end
	local total = StatTotals[Farm.SyncStat]
	if total == nil then return end

	Farm.DataLoaded = true

	if total ~= Farm.LastStat then
		Farm.LastStat = total
		Farm.CurrentStat = total
		UpdateBestArea()
	end

	MaybeSwitchToSword()
end

OnStatGained = function(data)
	if type(data) ~= "table" then return end
	local name = data.statType
	local amount = tonumber(data.amount) or 0
	if not name or amount <= 0 then return end

	if StatTotals[name] ~= nil then
		StatTotals[name] += amount
	end

	if Farm.AutoFarmStat and name == Farm.SyncStat then
		SyncFarmStat()
	end
end

Zap.statGained.setCallback(OnStatGained)
Zap.championStatGained.setCallback(OnStatGained)

StartFarm = function()
	if Farm.AutoFarmStat then
		StopFarm()
	end
	Farm.AutoFarmStat = true

	ResetFarm()
	UpdateFarmMode()

	Farm.FarmStart = tick()
	LoadTrainingAreas()

	refreshFromGC()
	refreshFromReplicated()
	if LastSyncInstance then
		local packet = packetFromInstance(LastSyncInstance)
		if packet then ingestPacket(packet) end
	end
	SyncFarmStat()

	local FirstSync = false
	Farm.Connection = ClientEvents.clientSync.setCallback(function(Data)
		SyncFarmStat()

		if not FirstSync then
			FirstSync = true

			if Farm.Thread then task.cancel(Farm.Thread) Farm.Thread = nil end

			Farm.Thread = task.spawn(function()
				while Farm.AutoFarmStat do
					local Character = Players.LocalPlayer.Character
					local Root = Character and Character:FindFirstChild("HumanoidRootPart")

					if Character and Root then
						if Farm.IsPassiveStat then
							TrainPassiveStat(SelectedStat)
						end
						if Farm.LastArea then
							Farm.CurrentDistance = math.floor((Root.Position - Farm.LastArea.Part.Position).Magnitude)
							if not Farm.HoldConnection then
								Character:PivotTo(Farm.LastArea.Position)
								StartHoldPosition()
							end
						end
					end
					task.wait()
				end
				StopHoldPosition()
			end)
		end
	end)

	if Farm.IsPassiveStat then
		TrainPassiveStat(SelectedStat)
	elseif Farm.EquipStat then
		SetEquipStatus(Farm.EquipStat, true)
		Farm.EquippedStat = Farm.EquipStat
	end

	if not Farm.IsPassiveStat then
		Farm.TrainThread = task.spawn(function()
			while Farm.AutoFarmStat do
				if Farm.EquipStat and (not Farm.ShowAreas or not Farm.LastArea) then
					pcall(Zap.trainActiveStat.call)
					task.wait(ACTIVE_TRAIN_INTERVAL)
				else
					task.wait(0.1)
				end
			end
		end)
	end
end
FormatNumber = function(Number)
	Number = tonumber(Number) or 0

	local Units = { {"DD",1e39},
		{"UD",1e36}, {"DC",1e33},{"ND",1e30},
		{"OC",1e27}, {"SP",1e24}, {"SX",1e21},
		{"QN",1e18}, {"QD",1e15}, {"T",1e12},
		{"B",1e9}, {"M",1e6}, {"K",1e3}
	}

	for _,v in ipairs(Units) do
		if Number >= v[2] then
			return string.format("%.2f%s", Number / v[2], v[1])
		end
	end

	return tostring(math.floor(Number))
end

-- Public module API
function StatFarm.SetStat(stat)
	local valid = {
		Strength = true, Durability = true, Chakra = true,
		Sword = true, Agility = true, Speed = true,
		["Durability + Sword"] = true
	}
	if not valid[stat] then
		warn("StatFarm: invalid stat:", stat)
		return false
	end
	SelectedStat = stat
	return true
end

function StatFarm.Start(stat)
	if stat ~= nil and not StatFarm.SetStat(stat) then
		return false
	end
	if not SelectedStat then
		warn("StatFarm: select a stat before starting")
		return false
	end
	StartFarm()
	return true
end

function StatFarm.Stop()
	StopFarm()
end

function StatFarm.GetState()
	return Farm
end

function StatFarm.GetSelectedStat()
	return SelectedStat
end

function StatFarm.FormatNumber(value)
	return FormatNumber(value)
end

return StatFarm
