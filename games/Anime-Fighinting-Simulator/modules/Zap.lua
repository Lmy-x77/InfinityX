local CONFIG = {
	REMOTE_FOLDER = "ZAP",
	RELIABLE = "ZAP_SCOPE_RELIABLE",
	UNRELIABLE_0 = "ZAP_SCOPE_UNRELIABLE_0",
	UNRELIABLE_1 = "ZAP_SCOPE_UNRELIABLE_1",
	CALL_TIMEOUT = 10,
	CALL_POLL = 0.03,
	QUEUE_LIMIT = 64,
	DEBUG = false,
}

local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"));
local RunService = cloneref(game:GetService("RunService"));

local folder = ReplicatedStorage:WaitForChild(CONFIG.REMOTE_FOLDER, 30)
assert(folder, "ZAP folder not found")
local reliable = folder:WaitForChild(CONFIG.RELIABLE, 30)
local unreliable0 = folder:WaitForChild(CONFIG.UNRELIABLE_0, 30)
local unreliable1 = folder:WaitForChild(CONFIG.UNRELIABLE_1, 30)
assert(reliable and unreliable0 and unreliable1, "ZAP remotes not found")

local outBuff = buffer.create(64)
local outSize = 64
local outUsed = 0
local outInst = {}

local function alloc(n)
	if outUsed + n > outSize then
		while outUsed + n > outSize do outSize = outSize * 2 end
		local nb = buffer.create(outSize)
		buffer.copy(nb, 0, outBuff, 0, outUsed)
		outBuff = nb
	end
	local p = outUsed
	outUsed = outUsed + n
	return p
end

local function wU8(v) buffer.writeu8(outBuff, alloc(1), v) end
local function wU16(v) buffer.writeu16(outBuff, alloc(2), v) end
local function wU32(v) buffer.writeu32(outBuff, alloc(4), v) end
local function wF32(v) buffer.writef32(outBuff, alloc(4), v) end
local function wF64(v) buffer.writef64(outBuff, alloc(8), v) end
local function wStr(s)
	local n = #s
	wU16(n)
	buffer.writestring(outBuff, alloc(n), s, n)
end
local function wInst(i) outInst[#outInst + 1] = i end
local function wArrStr(a) wU16(#a) for i = 1, #a do wStr(a[i]) end end
local function wArrU8(a) wU16(#a) for i = 1, #a do wU8(a[i]) end end
local function wArrItems(a) wU16(#a) for i = 1, #a do wStr(a[i].name) wU32(a[i].amount) end end
local function wVec(v) wF32(v.X) wF32(v.Y) wF32(v.Z) end

local function sendEvents()
	if outUsed == 0 then return end
	local b = buffer.create(outUsed)
	buffer.copy(b, 0, outBuff, 0, outUsed)
	reliable:FireServer(b, outInst)
	outBuff = buffer.create(64)
	outSize = 64
	outUsed = 0
	outInst = {}
end
RunService.Heartbeat:Connect(sendEvents)

local STAT = { Chakra = 1, Durability = 2, Strength = 4, Sword = 8, Agility = 16, Speed = 32 }
local KEY = { Z = 1, X = 2, C = 4, V = 8 }
local DUNGEON = { Easy = 1, Medium = 2, Hard = 4, Nightmare = 8, Hell = 16 }
local TOWER = { Tower = 1, Clover = 2, Tournament = 4, Halloween = 8 }

local function statFlag(name)
	local f = STAT[name]
	if not f then error("Invalid enumerator") end
	return f
end
local function statName(f)
	for name, bit in pairs(STAT) do
		if bit32.btest(f, bit) then return name end
	end
	return nil
end
local function enumFlag(t, name)
	local f = t[name]
	if not f then error("Invalid enumerator") end
	return f
end
local function b(f, mask) return bit32.btest(f, mask) end

local function newReader(buff, inst)
	local r = { buff = buff, inst = inst or {}, pos = 0, ipos = 0, len = buffer.len(buff) }
	function r:u8() local p = self.pos self.pos = p + 1 return buffer.readu8(self.buff, p) end
	function r:u16() local p = self.pos self.pos = p + 2 return buffer.readu16(self.buff, p) end
	function r:u32() local p = self.pos self.pos = p + 4 return buffer.readu32(self.buff, p) end
	function r:f32() local p = self.pos self.pos = p + 4 return buffer.readf32(self.buff, p) end
	function r:f64() local p = self.pos self.pos = p + 8 return buffer.readf64(self.buff, p) end
	function r:str() local n = self:u16() local p = self.pos self.pos = p + n return buffer.readstring(self.buff, p, n) end
	function r:rawStr(n) local p = self.pos self.pos = p + n return buffer.readstring(self.buff, p, n) end
	function r:inst() self.ipos = self.ipos + 1 return self.inst[self.ipos] end
	function r:vec() local x = self:f32() local y = self:f32() local z = self:f32() return Vector3.new(x, y, z) end
	function r:vecNew() local x = self:f32() local y = self:f32() local z = self:f32() return vector.create(x, y, z) end
	return r
end

local ROTATIONS = {
	CFrame.Angles(0, 0, 0),
	CFrame.Angles(1.5707963267948966, 0, 0),
	CFrame.Angles(0, 3.141592653589793, 3.141592653589793),
	CFrame.Angles(-1.5707963267948966, 0, 0),
	CFrame.Angles(0, 3.141592653589793, 1.5707963267948966),
	CFrame.Angles(0, 1.5707963267948966, 1.5707963267948966),
	CFrame.Angles(0, 0, 1.5707963267948966),
	CFrame.Angles(0, -1.5707963267948966, 1.5707963267948966),
	CFrame.Angles(-1.5707963267948966, -1.5707963267948966, 0),
	CFrame.Angles(0, -1.5707963267948966, 0),
	CFrame.Angles(1.5707963267948966, -1.5707963267948966, 0),
	CFrame.Angles(0, 1.5707963267948966, 3.141592653589793),
	CFrame.Angles(0, -1.5707963267948966, 3.141592653589793),
	CFrame.Angles(0, 3.141592653589793, 0),
	CFrame.Angles(-1.5707963267948966, -3.141592653589793, 0),
	CFrame.Angles(0, 0, 3.141592653589793),
	CFrame.Angles(1.5707963267948966, 3.141592653589793, 0),
	CFrame.Angles(0, 0, -1.5707963267948966),
	CFrame.Angles(0, -1.5707963267948966, -1.5707963267948966),
	CFrame.Angles(0, -3.141592653589793, -1.5707963267948966),
	CFrame.Angles(0, 1.5707963267948966, -1.5707963267948966),
	CFrame.Angles(1.5707963267948966, 1.5707963267948966, 0),
	CFrame.Angles(0, 1.5707963267948966, 0),
	CFrame.Angles(-1.5707963267948966, 1.5707963267948966, 0),
}

local function decOptInst(r)
	local f = r:u8()
	if b(f, 1) then return r:inst() end
	return nil
end

local function decRewards(r)
	local n = r:u16()
	local arr = table.create(n)
	for i = 1, n do
		local f = r:u8()
		local e = {}
		if b(f, 1) then e.rewardInfo = r:inst() else e.rewardInfo = nil end
		e.rewardType = r:str()
		arr[i] = e
	end
	return arr
end

local function decHealths(r)
	local n = r:u16()
	local ids = table.create(n)
	for i = 1, n do ids[i] = r:u8() end
	local m = r:u16()
	local vals = table.create(m)
	for i = 1, m do vals[i] = r:f64() end
	return ids, vals
end

local function readChampion(r)
	local f = r:u8()
	local e = {}
	e.id = r:str()
	e.kind = r:str()
	e.shiny = b(f, 1)
	if b(f, 2) then
		local tr = {}
		tr.name = r:str()
		tr.rarity = r:str()
		e.trait = tr
	else
		e.trait = nil
	end
	return e
end

local function readTradeOffer(r)
	local f = r:u8()
	local e = {}
	e.id = r:str()
	e.kind = r:str()
	e.locked = b(f, 1)
	e.shiny = b(f, 2)
	e.limitBreak = b(f, 4)
	e.summoned = b(f, 8)
	if b(f, 16) then
		local tr = {}
		tr.name = r:str()
		tr.rarity = r:str()
		e.trait = tr
	else
		e.trait = nil
	end
	return e
end

local function readParticipant(r, readyMask, f)
	local p = {}
	p.userId = r:f64()
	p.name = r:str()
	p.displayName = r:str()
	p.ready = b(f, readyMask)
	local n = r:u16()
	p.offer = table.create(n)
	for i = 1, n do p.offer[i] = readTradeOffer(r) end
	local m = r:u16()
	p.items = table.create(m)
	for i = 1, m do
		local it = {}
		it.name = r:str()
		it.amount = r:u32()
		p.items[i] = it
	end
	return p
end

local SERVER_DECODERS = {
	[0] = decOptInst,
	[1] = decOptInst,
	[2] = function(r) local f = r:u8() local amount = r:f64() return { amount = amount, statType = statName(f) } end,
	[3] = function(r) local f = r:u8() local amount = r:f64() return { amount = amount, statType = statName(f) } end,
	[4] = function(r) local f = r:u8() return statName(f) end,
	[5] = function(r)
		local f1 = r:u16()
		local f2 = r:u16()
		local f3 = r:u8()
		local t = {}
		t.message = r:str()
		if b(f1, 1) then t.notificationType = r:str() end
		if b(f1, 2) then t.amountRequired = r:f64() end
		if b(f1, 4) then t.currencyType = r:str() end
		if b(f1, 8) then
			t.effects = {}
			if b(f1, 16) then
				local ts = {}
				if b(f1, 32) then ts.shakePreset = r:str() end
				if b(f1, 64) then ts.colorPreset = r:str() end
				if b(f1, 128) then
					local c = {}
					if b(f1, 256) then c.r = r:f64() end
					if b(f1, 512) then c.g = r:f64() end
					if b(f1, 1024) then c.b = r:f64() end
					if b(f1, 2048) then
						local fr = {}
						if b(f1, 4096) then fr.r = r:f64() end
						if b(f1, 8192) then fr.g = r:f64() end
						if b(f1, 16384) then fr.b = r:f64() end
						c.from = fr
					end
					if b(f1, 32768) then
						local to = {}
						if b(f2, 1) then to.r = r:f64() end
						if b(f2, 2) then to.g = r:f64() end
						if b(f2, 4) then to.b = r:f64() end
						c.to = to
					end
					if b(f2, 8) then
						local st = {}
						if b(f2, 16) then st.r = r:f64() end
						if b(f2, 32) then st.g = r:f64() end
						if b(f2, 64) then st.b = r:f64() end
						c.stroke = st
					end
					ts.color = c
				end
				if b(f2, 128) then ts.intensity = r:f64() end
				if b(f2, 256) then ts.duration = r:f64() end
				if b(f2, 512) then ts.interval = r:f64() end
				if b(f2, 1024) then ts.strokeThickness = r:f64() end
				if b(f2, 2048) then ts.textSizeMultiplier = r:f64() end
				if b(f2, 4096) then ts.textScaleBoost = r:f64() end
				if b(f2, 8192) then ts.typeSpeed = r:f64() end
				if b(f2, 16384) then
					local sp = {}
					if b(f2, 32768) then sp.dampingRatio = r:f64() end
					if b(f3, 1) then sp.frequency = r:f64() end
					ts.spring = sp
				end
				t.effects.textShake = ts
			end
		end
		return t
	end,
	[6] = function(r) return r:f64() end,
	[7] = decOptInst,
	[8] = decOptInst,
	[9] = function(r)
		local f = r:u8()
		local t = { isActive = b(f, 1) }
		if b(f, 2) then t.fruitModel = r:inst() else t.fruitModel = nil end
		return t
	end,
	[10] = function(r)
		local f = r:u8()
		local pool = {}
		local rarities = { "Epic", "Legendary", "Mythic", "Secret" }
		for _, rarity in ipairs(rarities) do
			local n = r:u16()
			local arr = table.create(n)
			for i = 1, n do arr[i] = r:str() end
			pool[rarity] = arr
		end
		local t = { pool = pool }
		if b(f, 1) then t.nextRefreshAt = r:f64() else t.nextRefreshAt = nil end
		return t
	end,
	[11] = decOptInst,
	[12] = decOptInst,
	[13] = decRewards,
	[14] = decRewards,
	[15] = function(r)
		local t = {}
		t.sessionSeconds = r:f64()
		local n = r:u16()
		t.claimed = table.create(n)
		for i = 1, n do t.claimed[i] = r:u8() end
		return t
	end,
	[16] = function(r) return r:f64() end,
	[17] = function(r) return r:f64() end,
	[18] = function(r)
		local f = r:u8()
		local t = {}
		if b(f, 1) then t.arguments = r:inst() else t.arguments = nil end
		t.identifier = r:str()
		return t
	end,
	[19] = function(r) local f = r:u8() if b(f, 1) then return r:str() end return nil end,
	[20] = function(r)
		local f = r:u8()
		local t = {}
		if b(f, 1) then t.entityId = r:u8() else t.entityId = nil end
		t.identifier = r:str()
		if b(f, 2) then t.owner = r:inst() else t.owner = nil end
		t.powerId = r:str()
		return t
	end,
	[21] = function(r)
		local duration = r:f64()
		local powerId = r:str()
		local remaining = r:f64()
		return { duration = duration, powerId = powerId, remaining = remaining }
	end,
	[22] = function(r) return r:str() end,
	[23] = function(r)
		local f = r:u8()
		local t = {}
		if b(f, 1) then t.arguments = r:inst() else t.arguments = nil end
		t.identifier = r:str()
		t.state = r:str()
		return t
	end,
	[24] = function(r)
		local dir = r:vec()
		local hold = r:f64()
		local pos = r:vec()
		local id = r:str()
		return { aimInfo = { direction = dir, holdDuration = hold, position = pos }, identifier = id }
	end,
	[25] = function(r)
		local f = r:u8()
		local s = r:str()
		local inst
		if b(f, 1) then inst = r:inst() end
		return s, inst
	end,
	[26] = function(r)
		local id = r:str()
		local index = r:u8()
		local slotType = r:str()
		return { identifier = id, index = index, slotType = slotType }
	end,
	[27] = function(r)
		local n = r:u16()
		local arr = table.create(n)
		for i = 1, n do arr[i] = readChampion(r) end
		return arr
	end,
	[28] = function(r)
		local f = r:u8()
		local t = {}
		t.playerName = r:str()
		t.championName = r:str()
		t.rarity = r:str()
		t.colorHex = r:str()
		t.isGlobal = b(f, 1)
		t.shiny = b(f, 2)
		return t
	end,
	[29] = function(r) return r:str() end,
	[30] = function(r)
		local f = r:u8()
		local t = {}
		t.zoneName = r:str()
		t.statType = statName(f)
		t.multiplier = r:f64()
		t.image = r:str()
		return t
	end,
	[31] = function(r) return r:str() end,
	[32] = function(r)
		local f = r:u8()
		local t = {}
		t.specialId = r:str()
		t.kind = r:str()
		t.slotIndex = r:u8()
		t.isLucky = b(f, 1)
		return t
	end,
	[33] = function(r)
		local f = r:u16()
		local t = {}
		t.bossName = r:str()
		if b(f, 1) then t.identifier = r:str() else t.identifier = nil end
		if b(f, 2) then t.isDungeon = b(f, 4) else t.isDungeon = nil end
		if b(f, 8) then t.rewards = r:inst() else t.rewards = nil end
		t.timeElapsed = r:f64()
		t.victory = b(f, 16)
		if b(f, 32) then t.showRejoin = b(f, 64) else t.showRejoin = nil end
		if b(f, 128) then t.resultText = r:str() else t.resultText = nil end
		if b(f, 256) then t.stats = r:inst() else t.stats = nil end
		return t
	end,
	[34] = function(r)
		local f = r:u8()
		local t = {}
		t.cutsceneId = r:str()
		if b(f, 1) then t.context = r:inst() else t.context = nil end
		return t
	end,
	[35] = function(r) return r:str() end,
	[36] = function(r)
		local f = r:u8()
		local t = {}
		t.encounterId = r:str()
		if b(f, 1) then t.entityId = r:u8() else t.entityId = nil end
		t.success = b(f, 2)
		return t
	end,
	[37] = function(r)
		local f = r:u8()
		local t = {}
		t.encounterId = r:str()
		if b(f, 1) then t.reason = "PlayerDefeated"
		elseif b(f, 2) then t.reason = "TitanLow"
		elseif b(f, 4) then t.reason = "TitanDefeated"
		elseif b(f, 8) then t.reason = "Timeout"
		elseif b(f, 16) then t.reason = "SetupFailed" end
		return t
	end,
	[38] = function(r) return r:str() end,
	[39] = function(r)
		local id = r:u8()
		local pos = r:vec()
		local axis = r:vec()
		local cf
		local mag = axis.Magnitude
		if mag == 0 then cf = CFrame.new(pos) else cf = CFrame.fromAxisAngle(axis, mag) + pos end
		local vel = r:vec()
		return { id = id, cframe = cf, velocity = vel }
	end,
	[40] = function(r) local a = r:str() local c = r:str() local d = r:f64() return a, c, d end,
	[41] = decOptInst,
	[42] = function(r) local a = r:str() local c = r:str() local d = r:str() local e = r:f64() return a, c, d, e end,
	[43] = function(r) return r:str() end,
	[44] = function(r)
		local f = r:u16()
		local t = {}
		t.sessionId = r:str()
		t.revision = r:u32()
		if b(f, 1) then t.state = "Active"
		elseif b(f, 2) then t.state = "Countdown"
		elseif b(f, 4) then t.state = "Committing"
		elseif b(f, 8) then t.state = "Committed"
		elseif b(f, 16) then t.state = "Completed"
		elseif b(f, 32) then t.state = "Cancelled" end
		if b(f, 64) then t.countdownEndsAt = r:f64() else t.countdownEndsAt = nil end
		if b(f, 128) then t.chatChannelName = r:str() else t.chatChannelName = nil end
		t.canCancel = b(f, 256)
		t.localParticipant = readParticipant(r, 512, f)
		t.partner = readParticipant(r, 1024, f)
		return t
	end,
	[45] = function(r)
		local f = r:u8()
		local s1 = r:str()
		local flag = b(f, 1)
		local s2 = r:str()
		return s1, flag, s2
	end,
	[46] = function(r)
		local n1 = r:u16()
		local ids = table.create(n1)
		for i = 1, n1 do ids[i] = r:u8() end
		local n2 = r:u16()
		local types = table.create(n2)
		for i = 1, n2 do types[i] = r:str() end
		local n3 = r:u16()
		local models = table.create(n3)
		for i = 1, n3 do models[i] = r:inst() end
		local n4 = r:u16()
		local positions = table.create(n4)
		for i = 1, n4 do positions[i] = r:vecNew() end
		local n5 = r:u16()
		local rotations = table.create(n5)
		for i = 1, n5 do rotations[i] = r:u8() end
		local n6 = r:u16()
		local healths = table.create(n6)
		for i = 1, n6 do healths[i] = r:f64() end
		local n7 = r:u16()
		local maxHealths = table.create(n7)
		for i = 1, n7 do maxHealths[i] = r:f64() end
		return ids, types, models, positions, rotations, healths, maxHealths
	end,
	[47] = function(r)
		local n1 = r:u16()
		local a = table.create(n1)
		for i = 1, n1 do a[i] = r:u8() end
		local n2 = r:u16()
		local c = table.create(n2)
		for i = 1, n2 do c[i] = r:u8() end
		return a, c
	end,
	[48] = function(r)
		local n = r:u16()
		local ids = table.create(n)
		for i = 1, n do ids[i] = r:u8() end
		local m = r:u16()
		local attrs = table.create(m)
		for i = 1, m do
			local f = r:u8()
			local map = {}
			if not b(f, 1) then
				local count = r:u16()
				for _ = 1, count + 1 do
					local ef = r:u8()
					local key = r:str()
					if b(ef, 1) then map[key] = r:inst() else map[key] = nil end
				end
			end
			attrs[i] = map
		end
		return ids, attrs
	end,
	[49] = decHealths,
	[50] = decHealths,
	[51] = function(r) local a = r:u8() local c = r:f64() return a, c end,
	[52] = function(r) return r:str() end,
	[53] = function(r)
		local f = r:u8()
		local t = {}
		if b(f, 1) then t.kind = "Completed"
		elseif b(f, 2) then t.kind = "NextStarted"
		elseif b(f, 4) then t.kind = "Restarted"
		elseif b(f, 8) then t.kind = "Paused"
		elseif b(f, 16) then t.kind = "LineComplete" end
		t.questPath = r:str()
		if b(f, 32) then t.nextQuestPath = r:str() else t.nextQuestPath = nil end
		if b(f, 64) then t.message = r:str() else t.message = nil end
		if b(f, 128) then
			local n = r:u16()
			t.rewards = table.create(n)
			for i = 1, n do
				local rf = r:u8()
				local e = {}
				if b(rf, 1) then e.rewardInfo = r:inst() else e.rewardInfo = nil end
				e.rewardType = r:str()
				t.rewards[i] = e
			end
		else
			t.rewards = nil
		end
		return t
	end,
	[54] = function() end,
	[55] = function(r) local a = r:str() local c = r:str() return { identifier = a, entityType = c } end,
	[56] = function(r) local f = r:u8() local s = r:str() return s, b(f, 1) end,
	[57] = function() end,
	[58] = decOptInst,
	[59] = decOptInst,
	[60] = decOptInst,
	[61] = decOptInst,
	[62] = function(r)
		local f = r:u8()
		local t = {}
		local n = r:u8() + 1
		t.id = r:rawStr(n)
		if b(f, 1) then t.currencyType = "Chikara" elseif b(f, 2) then t.currencyType = "Yen" elseif b(f, 4) then t.currencyType = "Crystals" end
		t.amount = r:u32()
		local pos = r:vec()
		local axis = r:vec()
		local mag = axis.Magnitude
		if mag == 0 then t.cframe = CFrame.new(pos) else t.cframe = CFrame.fromAxisAngle(axis, mag) + pos end
		return t
	end,
	[63] = function(r) local n = r:u8() + 1 return r:rawStr(n) end,
	[64] = function(r)
		local f = r:u8()
		local t = {}
		t.text = r:str()
		if b(f, 1) then t.shouterId = r:u32() else t.shouterId = nil end
		t.duration = r:u32()
		return t
	end,
	[65] = decOptInst,
	[66] = function() end,
	[67] = function() end,
	[68] = function() end,
	[69] = function() end,
	[70] = function() end,
	[71] = decOptInst,
	[72] = function(r) return r:u8() end,
	[73] = decOptInst,
}

local function respBool(r) local f = r:u8() return b(f, 1) end
local function respBoolStr(r)
	local f = r:u8()
	local s
	if b(f, 2) then s = r:str() end
	return b(f, 1), s
end
local function respBoolStrF64(r)
	local f = r:u8()
	local s, v
	if b(f, 2) then s = r:str() end
	if b(f, 4) then v = r:f64() end
	return b(f, 1), s, v
end
local function respBoolStrF64Str(r)
	local f = r:u8()
	local s, v, s2
	if b(f, 2) then s = r:str() end
	if b(f, 4) then v = r:f64() end
	if b(f, 8) then s2 = r:str() end
	return b(f, 1), s, v, s2
end
local function respBoolStrPlaytime(r)
	local f = r:u8()
	local s, pt
	if b(f, 2) then s = r:str() end
	if b(f, 4) then
		pt = {}
		pt.sessionSeconds = r:f64()
		local n = r:u16()
		pt.claimed = table.create(n)
		for i = 1, n do pt.claimed[i] = r:u8() end
	end
	return b(f, 1), s, pt
end
local function respBoolStrInst(r)
	local f = r:u8()
	local s, inst
	if b(f, 2) then s = r:str() end
	if b(f, 4) then inst = r:inst() end
	return b(f, 1), s, inst
end
local function respBoolInst(r)
	local f = r:u8()
	local inst
	if b(f, 2) then inst = r:inst() end
	return b(f, 1), inst
end
local function respInst(r)
	local f = r:u8()
	if b(f, 1) then return r:inst() end
	return nil
end
local function respStr(r)
	local f = r:u8()
	if b(f, 1) then return r:str() end
	return nil
end
local function respBoolStrAlways(r)
	local f = r:u8()
	local s = r:str()
	return b(f, 1), s
end
local function respBoolStrTrait(r)
	local f = r:u8()
	local s, tr
	if b(f, 2) then s = r:str() end
	if b(f, 4) then
		tr = {}
		tr.name = r:str()
		tr.rarity = r:str()
	end
	return b(f, 1), s, tr
end
local function respChampions(r)
	local f = r:u8()
	if b(f, 1) then
		local n = r:u16()
		local arr = table.create(n)
		for i = 1, n do arr[i] = readChampion(r) end
		return arr
	end
	return nil
end
local function respBoolStrU32U32(r)
	local f = r:u8()
	local s, a, c
	if b(f, 2) then s = r:str() end
	if b(f, 4) then a = r:u32() end
	if b(f, 8) then c = r:u32() end
	return b(f, 1), s, a, c
end
local function respZones(r)
	local n = r:u16()
	local zones = table.create(n)
	for i = 1, n do
		local z = {}
		local f = r:u8()
		z.name = r:str()
		z.displayName = r:str()
		if b(f, 1) then z.image = r:str() else z.image = nil end
		z.position = r:vec()
		z.size = r:vec()
		local rn = r:u16()
		z.requirements = table.create(rn)
		for j = 1, rn do
			local rf = r:u8()
			local req = {}
			req.statType = statName(rf)
			req.value = r:f64()
			z.requirements[j] = req
		end
		local wn = r:u16()
		z.rewards = table.create(wn)
		for j = 1, wn do
			local wf = r:u8()
			local rew = {}
			rew.amount = r:f64()
			rew.rewardType = r:str()
			rew.statType = statName(wf)
			z.rewards[j] = rew
		end
		zones[i] = z
	end
	return zones
end

local RESPONSE_DECODERS = {
	[74] = respBool,
	[75] = respBoolStr,
	[76] = respBoolStr,
	[77] = respBoolStrF64,
	[78] = respBoolStr,
	[79] = respBoolStrF64Str,
	[80] = respBoolStr,
	[81] = respBoolStr,
	[82] = respBoolStrPlaytime,
	[83] = respBoolStrPlaytime,
	[84] = respBoolStr,
	[85] = respBoolStr,
	[86] = respBoolStr,
	[87] = respBoolStr,
	[88] = respBoolStr,
	[89] = respBoolStr,
	[90] = respBoolStr,
	[91] = respBoolStr,
	[92] = respBoolStr,
	[93] = respBoolStr,
	[94] = respBoolStr,
	[95] = respBoolStr,
	[96] = respBoolStr,
	[97] = respBoolStr,
	[98] = respBoolStrInst,
	[99] = respBoolStr,
	[100] = respBoolInst,
	[101] = respInst,
	[102] = respBoolStrF64Str,
	[103] = respInst,
	[104] = respBoolStr,
	[105] = respBoolStr,
	[106] = respBoolStr,
	[107] = respBoolStr,
	[108] = respBoolStr,
	[109] = respBoolStr,
	[110] = respBoolStrInst,
	[111] = respBoolStr,
	[112] = respBoolStr,
	[113] = respBoolStr,
	[114] = respBool,
	[115] = respBoolStr,
	[116] = respBoolStr,
	[117] = respBoolStr,
	[118] = respZones,
	[119] = respBoolStr,
	[120] = respBool,
	[121] = respBoolStrAlways,
	[122] = respBoolStrAlways,
	[123] = respBoolStrAlways,
	[124] = respBoolStrAlways,
	[125] = respBoolStrAlways,
	[126] = respBoolStrAlways,
	[127] = respBool,
	[128] = respBoolStrTrait,
	[129] = respChampions,
	[130] = respStr,
	[131] = respBoolStr,
	[132] = respBoolStr,
	[133] = respBoolStr,
	[134] = respBoolStr,
	[135] = respBoolStr,
	[136] = respBoolStr,
	[137] = respBoolStr,
	[138] = respBoolStr,
	[139] = respBoolStr,
	[140] = respBoolStr,
	[141] = respInst,
	[142] = respInst,
	[143] = respBoolStrInst,
	[144] = respBoolStrInst,
	[145] = respBoolStrU32U32,
}

local listeners = {}
local queues = {}
for i = 0, 73 do queues[i] = {} end
queues[146] = {}
queues[147] = {}

local pending = {}
for i = 74, 145 do pending[i] = {} end

local function dispatch(id, packed)
	local fn = listeners[id]
	if fn then
		task.spawn(fn, table.unpack(packed, 1, packed.n))
	else
		local q = queues[id]
		q[#q + 1] = packed
		if #q > CONFIG.QUEUE_LIMIT then table.remove(q, 1) end
	end
	if CONFIG.DEBUG then
		print("[ZAP]", id, table.unpack(packed, 1, packed.n))
	end
end

reliable.OnClientEvent:Connect(function(buff, inst)
	local ok, err = pcall(function()
		local r = newReader(buff, inst)
		while r.pos < r.len do
			local id = r:u8()
			if id <= 73 then
				local dec = SERVER_DECODERS[id]
				if not dec then break end
				dispatch(id, table.pack(dec(r)))
			elseif id <= 145 then
				local cid = r:u8()
				local dec = RESPONSE_DECODERS[id]
				if not dec then break end
				local slot = pending[id][cid]
				if slot then
					slot.args = table.pack(dec(r))
					slot.done = true
				else
					dec(r)
				end
			else
				break
			end
		end
	end)
	if not ok and CONFIG.DEBUG then warn("[ZAP] decode error: " .. tostring(err)) end
end)

unreliable0.OnClientEvent:Connect(function(buff, inst)
	local ok, err = pcall(function()
		local r = newReader(buff, inst)
		local n1 = r:u8()
		local ids = table.create(n1)
		for i = 1, n1 do ids[i] = r:u8() end
		local n2 = r:u8()
		local positions = table.create(n2)
		for i = 1, n2 do positions[i] = r:vecNew() end
		local n3 = r:u8()
		local rotations = table.create(n3)
		for i = 1, n3 do rotations[i] = r:u8() end
		dispatch(146, table.pack({ ids = ids, positions = positions, rotations = rotations }))
	end)
	if not ok and CONFIG.DEBUG then warn("[ZAP] u0 error: " .. tostring(err)) end
end)

unreliable1.OnClientEvent:Connect(function(buff, inst)
	local ok, err = pcall(function()
		local r = newReader(buff, inst)
		local a = r:u8()
		local c = r:f64()
		dispatch(147, table.pack(a, c))
	end)
	if not ok and CONFIG.DEBUG then warn("[ZAP] u1 error: " .. tostring(err)) end
end)

local callCounter = 0
local function nextCallId(resp)
	for _ = 1, 256 do
		callCounter = (callCounter + 1) % 256
		if not pending[resp][callCounter] then return callCounter end
	end
	return nil
end

local function doCall(req, resp, encode, ...)
	local cid = nextCallId(resp)
	if not cid then return nil, "busy" end
	local slot = { done = false }
	pending[resp][cid] = slot
	wU8(req)
	wU8(cid)
	if encode then encode(...) end
	sendEvents()
	local deadline = os.clock() + CONFIG.CALL_TIMEOUT
	while not slot.done do
		if os.clock() >= deadline then
			pending[resp][cid] = nil
			return nil, "timeout"
		end
		task.wait(CONFIG.CALL_POLL)
	end
	pending[resp][cid] = nil
	local a = slot.args
	return table.unpack(a, 1, a.n)
end

local function makeListener(id)
	return { setCallback = function(fn)
		listeners[id] = fn
		local q = queues[id]
		for i = 1, #q do
			local a = q[i]
			task.spawn(fn, table.unpack(a, 1, a.n))
		end
		queues[id] = {}
		return function() listeners[id] = nil end
	end }
end

local function fireEmpty(id) return { fire = function() wU8(id) end } end
local function fireU8(id) return { fire = function(v) wU8(id) wU8(v) end } end
local function fireU32(id) return { fire = function(v) wU8(id) wU32(v) end } end
local function fireStr(id) return { fire = function(s) wU8(id) wStr(s) end } end
local function fireBool(id) return { fire = function(v) wU8(id) wU8(v and 1 or 0) end } end
local function fireStrBool(id) return { fire = function(s, v) wU8(id) wStr(s) wU8(v and 1 or 0) end } end
local function fireStrStr(id) return { fire = function(a, c) wU8(id) wStr(a) wStr(c) end } end
local function fireArrStr(id) return { fire = function(a) wU8(id) wArrStr(a) end } end
local function fireInst(id, class)
	return { fire = function(inst)
		wU8(id)
		assert(inst:IsA(class), "received instance is not of the " .. class .. " class!")
		wInst(inst)
	end }
end

local function callEmpty(req, resp) return { call = function() return doCall(req, resp) end } end
local function callStr(req, resp) return { call = function(s) return doCall(req, resp, wStr, s) end } end
local function callU8(req, resp) return { call = function(v) return doCall(req, resp, wU8, v) end } end
local function callU32(req, resp) return { call = function(v) return doCall(req, resp, wU32, v) end } end
local function callF64(req, resp) return { call = function(v) return doCall(req, resp, wF64, v) end } end
local function callStrStr(req, resp)
	return { call = function(a, c) return doCall(req, resp, function(x, y) wStr(x) wStr(y) end, a, c) end }
end
local function callStrU8(req, resp)
	return { call = function(a, c) return doCall(req, resp, function(x, y) wStr(x) wU8(y) end, a, c) end }
end

local Zap = {}

Zap.clientSync = makeListener(0)
Zap.leaderboardSync = makeListener(1)
Zap.statGained = makeListener(2)
Zap.championStatGained = makeListener(3)
Zap.playTrainingSound = makeListener(4)
Zap.notify = makeListener(5)
Zap.marketplacePurchaseSuccess = makeListener(6)
Zap.clanSync = makeListener(7)
Zap.clanInvitesSync = makeListener(8)
Zap.fruitTrackerSync = makeListener(9)
Zap.rotatingShopSync = makeListener(10)
Zap.panelCommandsSync = makeListener(11)
Zap.panelSettingsSync = makeListener(12)
Zap.bossRewardsObtained = makeListener(13)
Zap.rewardsObtained = makeListener(14)
Zap.playtimeRewardsSync = makeListener(15)
Zap.playerDamaged = makeListener(16)
Zap.damageDealt = makeListener(17)
Zap.activateClientSpecial = makeListener(18)
Zap.replicateEquippedSpecial = makeListener(19)
Zap.createClientPower = makeListener(20)
Zap.syncPowerCooldown = makeListener(21)
Zap.destroyClientPower = makeListener(22)
Zap.updateClientPower = makeListener(23)
Zap.setClientAimInfo = makeListener(24)
Zap.playEffect = makeListener(25)
Zap.setSlot = makeListener(26)
Zap.approveChampionRoll = makeListener(27)
Zap.championRollAnnouncement = makeListener(28)
Zap.approvePowerDrop = makeListener(29)
Zap.zoneUnlocked = makeListener(30)
Zap.approveSpecialRoll = makeListener(31)
Zap.approveSpecialSpinRoll = makeListener(32)
Zap.bossResult = makeListener(33)
Zap.startCutscene = makeListener(34)
Zap.endCutscene = makeListener(35)
Zap.onboardingFightReady = makeListener(36)
Zap.onboardingFightFinished = makeListener(37)
Zap.onboardingFightCleaned = makeListener(38)
Zap.forcePivot = makeListener(39)
Zap.sendPartyInvite = makeListener(40)
Zap.replicateParties = makeListener(41)
Zap.sendTradeInvite = makeListener(42)
Zap.removeTradeInvite = makeListener(43)
Zap.syncTradeState = makeListener(44)
Zap.finishTrade = makeListener(45)
Zap.spawnEntities = makeListener(46)
Zap.despawnEntities = makeListener(47)
Zap.replicateEntityAttributes = makeListener(48)
Zap.replicateEntityHealths = makeListener(49)
Zap.replicateEntityMaxHealths = makeListener(50)
Zap.stopEntityAnimation = makeListener(51)
Zap.notifyQuestCompleted = makeListener(52)
Zap.autoQuestEvent = makeListener(53)
Zap.promptRSVPToEvent = makeListener(54)
Zap.promptArenaEventDecision = makeListener(55)
Zap.syncDebugVisualizerServer = makeListener(56)
Zap.unequipAllSlots = makeListener(57)
Zap.replicateQueues = makeListener(58)
Zap.replicateDungeonState = makeListener(59)
Zap.replicateTournamentState = makeListener(60)
Zap.replicateTowerState = makeListener(61)
Zap.replicateRainDrop = makeListener(62)
Zap.rainDropPickedUp = makeListener(63)
Zap.replicateAnnouncement = makeListener(64)
Zap.replicatePoll = makeListener(65)
Zap.promptTrainingZonePrompt = makeListener(66)
Zap.promptTripleTDecision = makeListener(67)
Zap.promptDemonLordDecision = makeListener(68)
Zap.promptBloodMoonBossDecision = makeListener(69)
Zap.promptTournament = makeListener(70)
Zap.showWheelSpin = makeListener(71)
Zap.showDailyWheelSpin = makeListener(72)
Zap.replicateChampionCount = makeListener(73)
Zap.replicateEntities = makeListener(146)
Zap.playEntityAnimation = makeListener(147)

Zap.equipStat = { fire = function(t)
	wU8(0)
	local f = statFlag(t.statType)
	if t.state then f = bit32.bor(f, 64) end
	wU8(f)
end }
Zap.trainPassiveStat = { fire = function(name)
	wU8(1)
	if name == "Agility" then wU8(1) elseif name == "Speed" then wU8(0) else error("Invalid enumerator") end
end }
Zap.updateSetting = { fire = function(t)
	wU8(4)
	local fp = alloc(1)
	local f = 0
	wStr(t.key)
	if t.boolValue ~= nil then
		f = bit32.bor(f, 1)
		if t.boolValue then f = bit32.bor(f, 2) end
	end
	if t.numberValue ~= nil then
		f = bit32.bor(f, 4)
		wF64(t.numberValue)
	end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.updatePanelSetting = { fire = function(t)
	wU8(5)
	local fp = alloc(1)
	local f = 0
	wStr(t.key)
	if t.boolValue ~= nil then
		f = bit32.bor(f, 1)
		if t.boolValue then f = bit32.bor(f, 2) end
	end
	if t.numberValue ~= nil then
		f = bit32.bor(f, 4)
		wF64(t.numberValue)
	end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.updateServerPower = { fire = function(t)
	wU8(16)
	local fp = alloc(1)
	local f = 0
	if t.arguments ~= nil then f = bit32.bor(f, 1) wInst(t.arguments) end
	wStr(t.identifier)
	wStr(t.state)
	buffer.writeu8(outBuff, fp, f)
end }
Zap.updateAutoSell = { fire = function(t)
	wU8(6)
	local fp = alloc(1)
	local f = 0
	wStr(t.rarity)
	if t.option ~= nil then f = bit32.bor(f, 1) wStr(t.option) end
	if t.value then f = bit32.bor(f, 2) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.updateMobileState = fireBool(20)
Zap.unsummonMount = fireEmpty(58)
Zap.toggleTrainingSkin = fireStr(71)
Zap.toggleSummonMount = fireEmpty(57)
Zap.toggleSummonChampion = fireStr(29)
Zap.toggleServerBoostPause = fireBool(38)
Zap.toggleLockChampions = fireArrStr(28)
Zap.toggleEquipSkin = fireStr(23)
Zap.toggleEquipAura = fireStr(22)
Zap.toggleBoostPause = fireStrBool(74)
Zap.syncDebugVisualizerClient = fireStrBool(83)
Zap.skipOnboarding = { fire = function(inst)
	wU8(44)
	local fp = alloc(1)
	local f = 0
	if inst ~= nil then f = bit32.bor(f, 1) wInst(inst) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.setTradeReady = { fire = function(session, ready, revision)
	wU8(67)
	local fp = alloc(1)
	local f = 0
	wStr(session)
	if ready then f = bit32.bor(f, 1) end
	wU32(revision)
	buffer.writeu8(outBuff, fp, f)
end }
Zap.setTradeOffer = { fire = function(session, champions, items, revision)
	wU8(66)
	wStr(session)
	wArrStr(champions)
	wArrItems(items)
	wU32(revision)
end }
Zap.setTournamentAFK = fireBool(91)
Zap.setServerPowerReleased = fireStr(18)
Zap.setServerAimInfo = { fire = function(t)
	wU8(17)
	wVec(t.aimInfo.direction)
	wF64(t.aimInfo.holdDuration)
	wVec(t.aimInfo.position)
	wStr(t.identifier)
end }
Zap.setPendingStoreChampion = { fire = function(t)
	wU8(39)
	wStr(t.championKind)
	wStr(t.goodsKey)
end }
Zap.setPendingServerBoostTarget = fireBool(37)
Zap.setGiftingPlayer = fireStr(36)
Zap.sellChampions = fireArrStr(27)
Zap.sellChampion = fireStr(26)
Zap.selectSpecialSlot = { fire = function(t)
	wU8(35)
	wStr(t.kind)
	wU8(t.slotIndex)
end }
Zap.runPanelCommand = { fire = function(t)
	wU8(2)
	local fp = alloc(1)
	local f = 0
	wStr(t.commandId)
	wF64(t.targetUserId)
	if t.boolValue ~= nil then
		f = bit32.bor(f, 1)
		if t.boolValue then f = bit32.bor(f, 2) end
	end
	if t.message ~= nil then f = bit32.bor(f, 4) wStr(t.message) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.respondToTradeInvite = fireStrBool(65)
Zap.respondToPartyInvite = fireStrBool(60)
Zap.resetLoadouts = fireBool(105)
Zap.requestUpgradeSpecial = { fire = function(t)
	wU8(8)
	local fp = alloc(1)
	local f = 0
	wStr(t.kind)
	if t.specialId ~= nil then f = bit32.bor(f, 1) wStr(t.specialId) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.requestTripleTTeleport = fireEmpty(97)
Zap.requestStarterPackPurchase = { fire = function(s)
	wU8(41)
	local fp = alloc(1)
	local f = 0
	if s ~= nil then f = bit32.bor(f, 1) wStr(s) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.requestSpecialSpin = { fire = function(t)
	wU8(32)
	local fp = alloc(1)
	local f = 0
	wStr(t.kind)
	wU8(t.slotIndex)
	if t.isLucky then f = bit32.bor(f, 1) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.requestSpecialRoll = fireEmpty(31)
Zap.requestSpecialReleased = { fire = function(key) wU8(12) wU8(enumFlag(KEY, key)) end }
Zap.requestSpecialPressed = { fire = function(key) wU8(11) wU8(enumFlag(KEY, key)) end }
Zap.requestOnboardingFight = fireEmpty(48)
Zap.requestDemonLordTeleport = fireEmpty(98)
Zap.requestDailyWheelSpin = fireEmpty(101)
Zap.requestChampionRoll = fireEmpty(30)
Zap.requestCatchUpTrainingPurchase = fireStr(107)
Zap.requestBloodMoonBossTeleport = fireEmpty(99)
Zap.readAlertDot = { fire = function(t)
	wU8(3)
	local fp = alloc(1)
	local f = 0
	if t.amount ~= nil then f = bit32.bor(f, 1) wF64(t.amount) end
	wStr(t.bucket)
	wStr(t.key)
	buffer.writeu8(outBuff, fp, f)
end }
Zap.pickupRainDrop = { fire = function(s)
	wU8(94)
	local n = #s
	wU8(n - 1)
	buffer.writestring(outBuff, alloc(n), s, n)
end }
Zap.purchaseStoreCrate = { fire = function(t)
	wU8(40)
	wStr(t.crateKey)
	wU8(t.amount)
end }
Zap.purchaseRegularSpin = { fire = function(t) wU8(33) wStr(t.kind) wStr(t.currency) end }
Zap.purchaseAndSpinRegular = { fire = function(t) wU8(34) wStr(t.kind) wStr(t.currency) end }
Zap.onboardingFunnelStep = fireStr(52)
Zap.nameLoadout = { fire = function(index, name) wU8(104) wU8(index) wStr(name) end }
Zap.lockChampion = fireStr(24)
Zap.leaveParty = fireEmpty(61)
Zap.leaveInstancedContent = fireEmpty(88)
Zap.kickFromParty = fireInst(63, "Player")
Zap.joinQueue = fireStr(85)
Zap.inviteToTrade = fireInst(64, "Player")
Zap.inviteToParty = fireInst(59, "Player")
Zap.interfaceInteraction = fireStr(42)
Zap.equipTitle = fireStr(53)
Zap.equipSword = fireStr(21)
Zap.equipSpecial = fireU8(9)
Zap.equipProfileBanner = fireStr(55)
Zap.equipMount = fireStr(56)
Zap.equipMobileSpecial = { fire = function(s)
	wU8(10)
	local fp = alloc(1)
	local f = 0
	if s ~= nil then f = bit32.bor(f, 1) wStr(s) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.equipLoadout = fireU8(103)
Zap.equipDisplayTitle = fireStr(54)
Zap.equipAccessoryDirect = fireStr(14)
Zap.equipAccessory = fireU8(13)
Zap.dismissOfflineTraining = fireEmpty(106)
Zap.disbandParty = fireEmpty(62)
Zap.cutsceneStarted = fireStr(46)
Zap.cutsceneFinished = fireStr(47)
Zap.createServerPower = fireStr(15)
Zap.contentReadyUp = fireEmpty(93)
Zap.completeMainOnboarding = fireEmpty(43)
Zap.clearPowerKeybinds = fireStr(19)
Zap.cleanupOnboardingFight = fireStr(50)
Zap.claimChampionIndexReward = fireStr(25)
Zap.claimBadge = fireU32(95)
Zap.cancelTrade = fireStr(68)
Zap.cancelQueue = fireEmpty(84)
Zap.cancelOnboardingFight = fireStr(51)
Zap.bossEncounterChoice = { fire = function(t) wU8(45) wStr(t.identifier) wStr(t.choice) end }
Zap.beginOnboardingFight = fireStr(49)
Zap.attemptUseLimitBreakVial = fireStrStr(80)
Zap.attemptSummonArena = fireStr(81)
Zap.attemptRetryInstancedContent = fireEmpty(87)
Zap.attemptQueueTower = fireStr(89)
Zap.attemptQueueDungeon = { fire = function(dungeon, diff)
	wU8(86)
	local fp = alloc(1)
	wStr(dungeon)
	buffer.writeu8(outBuff, fp, enumFlag(DUNGEON, diff))
end }
Zap.attemptOpenChest = { fire = function(id, flag)
	wU8(70)
	local fp = alloc(1)
	local f = 0
	wStr(id)
	if flag ~= nil then
		f = bit32.bor(f, 1)
		if flag then f = bit32.bor(f, 2) end
	end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.attemptJoinTournament = fireEmpty(100)
Zap.attemptHitMobs = { fire = function(a, c) wU8(69) wArrU8(a) wArrU8(c) end }
Zap.attemptFuseChampions = { fire = function(target, list) wU8(79) wStr(target) wArrStr(list) end }
Zap.attemptEquipPlayerAura = fireStr(82)
Zap.attemptEquipPermanentSpecial = fireStr(78)
Zap.attemptCraftSpecial = fireStr(77)
Zap.attemptCraftItem = fireStr(76)
Zap.attemptConsumeFruit = fireStr(72)
Zap.attemptConsumeCurrencyItem = fireStr(75)
Zap.attemptConsumeBoost = { fire = function(s, n, flag)
	wU8(73)
	local fp = alloc(1)
	local f = 0
	wStr(s)
	wU8(n)
	if flag then f = bit32.bor(f, 1) end
	buffer.writeu8(outBuff, fp, f)
end }
Zap.activateServerSpecial = fireEmpty(7)
Zap.writeLoadout = fireU8(102)
Zap.voteTournament = fireStr(90)
Zap.voteOnPoll = fireU8(96)
Zap.voteModifier = fireStr(92)
Zap.activityPing = { fire = function() unreliable0:FireServer(buffer.create(0)) end }

Zap.upgradeStat = { call = function(stat)
	return doCall(154, 120, function(s) wU8(statFlag(s)) end, stat)
end }
Zap.validateTradeOfferSelection = { call = function(session, champions, items)
	return doCall(118, 84, function(s, c, it) wStr(s) wArrStr(c) wArrItems(it) end, session, champions, items)
end }
Zap.updateClanInfo = { call = function(t)
	return doCall(147, 113, function(x)
		local fp = alloc(1)
		local f = 0
		if x.bannerImage ~= nil then f = bit32.bor(f, 1) wStr(x.bannerImage) end
		if x.description ~= nil then f = bit32.bor(f, 2) wStr(x.description) end
		if x.emblemImage ~= nil then f = bit32.bor(f, 4) wStr(x.emblemImage) end
		if x.isPublic ~= nil then
			f = bit32.bor(f, 8)
			if x.isPublic then f = bit32.bor(f, 16) end
		end
		if x.name ~= nil then f = bit32.bor(f, 32) wStr(x.name) end
		buffer.writeu8(outBuff, fp, f)
	end, t)
end }
Zap.unlockAdventureSlot = callU8(173, 139)
Zap.unfollowQuest = callStr(127, 93)
Zap.trainActiveStat = callEmpty(148, 114)
Zap.togglePowerSkillsetPower = callStrStr(158, 124)
Zap.switchPowerKey = callStrStr(157, 123)
Zap.startQuest = callStr(126, 92)
Zap.setTrackedBattlepass = callStr(124, 90)
Zap.setClanMemberRole = { call = function(userId, role)
	return doCall(146, 112, function(u, r)
		local fp = alloc(1)
		wF64(u)
		if r == "Captain" then buffer.writeu8(outBuff, fp, 1)
		elseif r == "Member" then buffer.writeu8(outBuff, fp, 0)
		else error("Invalid enumerator") end
	end, userId, role)
end }
Zap.sendClanInvite = callF64(145, 111)
Zap.selectStarterChampion = callStr(161, 127)
Zap.searchClanById = callStr(144, 110)
Zap.rerollChampionTrait = callStr(162, 128)
Zap.requestZoneTeleport = callStr(149, 115)
Zap.requestTrainingZones = callEmpty(152, 118)
Zap.requestTrainingZoneTeleport = { call = function(zone, stat)
	return doCall(151, 117, function(z, s)
		local fp = alloc(1)
		wStr(z)
		buffer.writeu8(outBuff, fp, statFlag(s))
	end, zone, stat)
end }
Zap.requestSlotPurchase = callStr(165, 131)
Zap.requestRushAdventure = callU8(174, 140)
Zap.requestPlayerProfile = callF64(176, 142)
Zap.requestLoginBonusRecovery = callEmpty(115, 81)
Zap.requestEventTypes = callEmpty(175, 141)
Zap.requestDimensionTeleport = callStr(150, 116)
Zap.requestDataVersionSnapshot = { call = function(version, s)
	return doCall(178, 144, function(v, s2)
		local fp = alloc(1)
		local f = 0
		wF64(v)
		if s2 ~= nil then f = bit32.bor(f, 1) wStr(s2) end
		buffer.writeu8(outBuff, fp, f)
	end, version, s)
end }
Zap.requestDataVersionList = callF64(177, 143)
Zap.requestClassUnlock = callEmpty(112, 78)
Zap.requestClanJoin = callStr(143, 109)
Zap.requestClanCapacityUpgrade = callStr(142, 108)
Zap.requestBattlepassTierSkip = callStrU8(125, 91)
Zap.rejectClanJoinRequest = callF64(141, 107)
Zap.rejectClanInvite = callStr(140, 106)
Zap.redeemStoreCode = callStr(111, 77)
Zap.redeemQuest = callStr(119, 85)
Zap.redeemGamepassItem = callStr(168, 134)
Zap.redeemCode = callStr(110, 76)
Zap.purchaseTowerShopItem = { call = function(item, currency)
	return doCall(169, 135, function(i, c)
		local fp = alloc(1)
		wStr(i)
		buffer.writeu8(outBuff, fp, enumFlag(TOWER, c))
	end, item, currency)
end }
Zap.purchaseSkillTreeNode = callStr(153, 119)
Zap.purchaseBattlepassPremium = callStr(123, 89)
Zap.prepareGiftPurchase = callStr(166, 132)
Zap.prepareGamepassItemPurchase = callU32(167, 133)
Zap.openRollItem = callStr(164, 130)
Zap.openBanner = callStrU8(163, 129)
Zap.leaveClan = callEmpty(139, 105)
Zap.kickClanMember = callF64(138, 104)
Zap.followQuest = callStr(109, 75)
Zap.fetchTopClans = callEmpty(137, 103)
Zap.fetchExploreClans = callEmpty(135, 101)
Zap.fetchClanGlobalRank = callStr(136, 102)
Zap.fetchClanDetail = callEmpty(134, 100)
Zap.editClan = { call = function(t)
	return doCall(133, 99, function(x)
		local fp = alloc(1)
		local f = 0
		if x.bannerImage ~= nil then f = bit32.bor(f, 1) wStr(x.bannerImage) end
		if x.description ~= nil then f = bit32.bor(f, 2) wStr(x.description) end
		if x.emblemImage ~= nil then f = bit32.bor(f, 4) wStr(x.emblemImage) end
		if x.isPublic ~= nil then
			f = bit32.bor(f, 8)
			if x.isPublic then f = bit32.bor(f, 16) end
		end
		if x.name ~= nil then f = bit32.bor(f, 32) wStr(x.name) end
		buffer.writeu8(outBuff, fp, f)
	end, t)
end }
Zap.createClan = { call = function(t)
	return doCall(132, 98, function(x)
		local fp = alloc(1)
		local f = 0
		if x.description ~= nil then f = bit32.bor(f, 1) wStr(x.description) end
		if x.emblemImage ~= nil then f = bit32.bor(f, 2) wStr(x.emblemImage) end
		if x.isPublic ~= nil then
			f = bit32.bor(f, 4)
			if x.isPublic then f = bit32.bor(f, 8) end
		end
		wStr(x.name)
		buffer.writeu8(outBuff, fp, f)
	end, t)
end }
Zap.convertChikara = callU32(179, 145)
Zap.clearPowerSkillset = callStr(159, 125)
Zap.claimPlaytimeReward = callU8(116, 82)
Zap.claimLoginBonus = callEmpty(113, 79)
Zap.claimDailyReward = callEmpty(114, 80)
Zap.claimClanQuestReward = callStr(131, 97)
Zap.claimBattlepassReward = { call = function(pass, tier, reward)
	return doCall(120, 86, function(p, t, r) wStr(p) wU8(t) wStr(r) end, pass, tier, reward)
end }
Zap.claimBattlepassBonusReward = { call = function(pass, tier, amount)
	return doCall(121, 87, function(p, t, a) wStr(p) wU8(t) wU32(a) end, pass, tier, amount)
end }
Zap.claimAllPlaytimeRewards = callEmpty(117, 83)
Zap.claimAllBattlepassRewards = callStr(122, 88)
Zap.claimAdventure = callU8(171, 137)
Zap.cancelQuest = callStr(108, 74)
Zap.cancelAdventure = callU8(172, 138)
Zap.beginAdventure = { call = function(t)
	return doCall(170, 136, function(x) wU8(x.slotIndex) wStr(x.championId) wStr(x.dimensionId) wU8(x.durationHours) end, t)
end }
Zap.assignSpecialSlot = callStrU8(155, 121)
Zap.assignAutoCastSlot = callStrU8(160, 126)
Zap.assignAccessorySlot = callStrU8(156, 122)
Zap.approveClanJoinRequest = callF64(130, 96)
Zap.activatePremiumClan = callEmpty(128, 94)
Zap.acceptClanInvite = callStr(129, 95)

Zap.sendEvents = sendEvents
Zap.CONFIG = CONFIG
Zap.rotationCFrames = ROTATIONS
Zap.remotes = { reliable = reliable, unreliable0 = unreliable0, unreliable1 = unreliable1 }

local g = getgenv and getgenv() or _G
g.ZapBypass = Zap

return Zap
