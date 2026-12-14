local genv = (getgenv and getgenv()) or _G
local Zap = genv.ZapBypass
if not Zap then
	Zap = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/scripts/games/Anime-Fighinting-Simulator/modules/Zap.lua"))()
end

local Players = game:GetService("Players")
local DATA_KEY = Players.LocalPlayer.UserId .. "_PlayerData"
local REPORT = {}
local function log(s)
	REPORT[#REPORT + 1] = s
	print(s)
end

local function ser(v, d, seen)
	d = d or 0
	seen = seen or {}
	local t = type(v)
	if t == "table" then
		if seen[v] then return "<cycle>" end
		if d > 4 then return "{...}" end
		seen[v] = true
		local parts, n = {}, 0
		for k, val in pairs(v) do
			n += 1
			if n > 30 then parts[#parts + 1] = "...mais" break end
			local ks = (type(k) == "string") and string.format("%q", k) or ("[" .. tostring(k) .. "]")
			parts[#parts + 1] = ks .. "=" .. ser(val, d + 1, seen)
		end
		seen[v] = nil
		return "{" .. table.concat(parts, ",") .. "}"
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "Instance" then
		return "<Inst:" .. v:GetFullName() .. ">"
	else
		return tostring(v)
	end
end

local function keysOf(t, limit)
	local ks, n = {}, 0
	for k in pairs(t) do
		n += 1
		if n > (limit or 30) then ks[#ks + 1] = "..." break end
		ks[#ks + 1] = (type(k) == "string") and k or ("[" .. tostring(k) .. "]")
	end
	return table.concat(ks, ",")
end

local function gcTables()
	local out = {}
	if type(getgc) ~= "function" then return out end
	local ok, objs = pcall(getgc, true)
	if not ok or type(objs) ~= "table" then return out end
	for _, o in ipairs(objs) do
		if type(o) == "table" then out[#out + 1] = o end
	end
	return out
end

local API = {}

function API.Scan()
	log("=== SCAN: tabelas candidatas no GC ===")
	local count = 0
	for i, t in ipairs(gcTables()) do
		local hasTracking = rawget(t, "Tracking") ~= nil
		local hasObjectives = rawget(t, "Objectives") ~= nil
		local hasPD = rawget(t, DATA_KEY) ~= nil
		local hasMain = false
		local n = 0
		for k in pairs(t) do
			n += 1
			if n > 40 then break end
			if type(k) == "string" and k:sub(1, 5) == "Main." then hasMain = true break end
		end
		if hasTracking or hasObjectives or hasPD or hasMain then
			count += 1
			if count > 60 then log("...cortei em 60") break end
			local tag = {}
			if hasPD then tag[#tag + 1] = "PLAYERDATA" end
			if hasTracking then tag[#tag + 1] = "TRACKING" end
			if hasObjectives then tag[#tag + 1] = "OBJECTIVES" end
			if hasMain then tag[#tag + 1] = "MAINKEYS" end
			log(string.format("gc#%d [%s] keys={%s}", i, table.concat(tag, ","), keysOf(t, 20)))
			if hasObjectives then
				log("   Objectives=" .. ser(rawget(t, "Objectives"), 3))
			end
			if hasTracking then
				log("   Tracking keys={" .. keysOf(rawget(t, "Tracking"), 20) .. "}")
			end
		end
	end
	log("=== fim scan (" .. count .. " candidatas) ===")
end

function API.FindQuest(path)
	path = path or "Main.Boom.42"
	log("=== FINDQUEST: " .. path .. " ===")
	local hits = 0
	local budget = 0
	for i, root in ipairs(gcTables()) do
		if hits >= 8 or budget > 30000 then break end
		local seen = {}
		local function dfs(t, trail, depth)
			if hits >= 8 or budget > 30000 or depth > 5 or seen[t] then return end
			seen[t] = true
			budget += 1
			for k, v in pairs(t) do
				if k == path then
					hits += 1
					log("HIT gc#" .. i .. " trail=" .. trail .. "[" .. string.format("%q", k) .. "]")
					log("   entry=" .. ser(v, 4))
					if type(v) == "table" and type(v.Objectives) == "table" then
						log("   Objectives=" .. ser(v.Objectives, 4))
					end
				elseif type(v) == "table" then
					dfs(v, trail .. "." .. tostring(k), depth + 1)
				end
			end
		end
		dfs(root, "gc#" .. i, 0)
	end
	if hits == 0 then log("NENHUM hit no GC pra " .. path) end
	log("=== fim findquest ===")
end

local function instToTable(inst, depth)
	depth = depth or 0
	if depth > 8 then return "<deep>" end
	if inst:IsA("ValueBase") then
		local ok, v = pcall(function() return inst.Value end)
		return ok and v or nil
	end
	local t = {}
	local n = 0
	for _, c in ipairs(inst:GetChildren()) do
		n += 1
		if n > 200 then t["..."] = "mais" break end
		t[c.Name] = instToTable(c, depth + 1)
	end
	return t
end

local LastSyncTable = nil
local syncHook = nil
function API.Sync()
	if syncHook then syncHook() syncHook = nil end
	log("=== SYNC: aguardando clientSync (até 10s) ===")
	local got = false
	syncHook = Zap.clientSync.setCallback(function(inst)
		if got then return end
		if typeof(inst) ~= "Instance" then
			log("clientSync payload type=" .. typeof(inst))
			return
		end
		got = true
		local ok, t = pcall(instToTable, inst, 0)
		if not ok or type(t) ~= "table" then
			log("instToTable falhou: " .. tostring(t))
			return
		end
		LastSyncTable = t
		log("clientSync inst=" .. inst:GetFullName())
		log("top keys={" .. keysOf(t, 40) .. "}")
		local pd = t[DATA_KEY] or (type(t.data) == "table" and t.data[DATA_KEY])
		if pd then
			log("PLAYERDATA keys={" .. keysOf(pd, 40) .. "}")
			for _, key in ipairs({ "Tracking", "Quests", "QuestProgress" }) do
				if type(pd[key]) == "table" then
					log("pd." .. key .. " keys={" .. keysOf(pd[key], 30) .. "}")
				end
			end
		end
		local function search(t, trail, depth)
			if depth > 6 then return end
			for k, v in pairs(t) do
				if type(k) == "string" and k:sub(1, 5) == "Main." then
					log("SYNC quest key " .. trail .. "." .. k .. " = " .. ser(v, 3))
				elseif k == "Objectives" then
					log("SYNC Objectives em " .. trail .. " = " .. ser(v, 3))
				elseif type(v) == "table" then
					search(v, trail .. "." .. tostring(k), depth + 1)
				end
			end
		end
		search(t, "sync", 0)
	end)
	task.delay(10, function()
		if not got then log("SYNC: nenhum clientSync em 10s") end
		if syncHook then syncHook() syncHook = nil end
	end)
end

function API.ShowSync()
	if LastSyncTable then
		log("=== ShowSync ===")
		log(ser(LastSyncTable, 3))
	else
		log("sem sync capturado; roda API.Sync() primeiro")
	end
end

function API.Follow(path)
	path = path or "Main.Boom.42"
	log("=== FOLLOW: " .. path .. " ===")
	local ok, a, b = pcall(Zap.followQuest.call, path)
	log("followQuest pcall=" .. tostring(ok) .. " ret=" .. tostring(a) .. " , " .. tostring(b))
	task.wait(1.5)
	API.FindQuest(path)
	API.Scan()
	log("=== fim follow ===")
end

function API.Report()
	local txt = table.concat(REPORT, "\n")
	if setclipboard then
		setclipboard(txt)
		print("[IQDump] relatório copiado pro clipboard (" .. #txt .. " chars). cola aqui.")
	else
		print("[IQDump] sem setclipboard; copia o console.")
	end
	return txt
end

function API.All(path)
	REPORT = {}
	API.Scan()
	API.FindQuest(path)
	API.Sync()
	task.delay(11, function()
		API.Report()
	end)
end

genv.IQDump = API
print("[IQDump] pronto. roda: IQDump.All(\"Main.Boom.42\")  |  ou IQDump.Follow(\"Main.Boom.42\")  |  IQDump.Report()")
return API
