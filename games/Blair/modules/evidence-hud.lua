-- EvidenceHud:Start() / :Stop() / :Toggle() / :GetData() / :IsVisible() / :Destroy()
-- singleton: re-executing the loader returns the same live instance.

local env = (getgenv and getgenv()) or _G
if type(env.BlairEvidenceHUD) == "table" and env.BlairEvidenceHUD._alive then
  return env.BlairEvidenceHUD
end

local EvidenceHud = { _alive = true, OnUpdate = nil }

local CONFIG = {
  TICK                   = 0.25,
  TOGGLE_KEY             = Enum.KeyCode.X,
  LOGO                   = "rbxassetid://92308401887821",
  FREEZING_C             = 0,
  LOCK_COLD_C            = 5,
  MEASURE_MAX_HEAT_DELTA = 0.5,
  PRINT_ZONE_MARGIN      = 3,
  SLS_CONFIRM_SECONDS    = 8,
  SLS_POST_HUNT_GRACE    = 5,
  SLS_REQUIRE_GHOST_ROOM = true,
  SLS_ZONE_MARGIN        = 4,
  SLS_BLOCK_IF_GHOST     = true,
  SLS_REQUIRE_MOVEMENT   = true,
  SLS_MOVE_STUDS         = 2,
  SLS_DEBUG              = true,
  MAX_CANDIDATES         = 6,
  UV_REQUIRE_STARTTIME   = true,
  UV_REQUIRE_GHOST_ROOM  = true,
  EMF_CONFIRM_SECONDS    = 0.4,
  EMF_DEBUG              = true,
  ACCENT                 = Color3.fromRGB(170, 140, 220),
  ICON_TIMEOUT           = 8,
  LOADING_MIN_TIME       = 1.2,
}
EvidenceHud.Config = CONFIG

-- services
local cloneref = cloneref or function(...) return ... end
local function svc(name) return cloneref(game:GetService(name)) end

local Players           = svc("Players")
local CollectionService = svc("CollectionService")
local RS                = svc("ReplicatedStorage")
local UIS               = svc("UserInputService")
local RunService        = svc("RunService")
local Tween             = svc("TweenService")
local CoreGui           = svc("CoreGui")
local ContentProvider   = svc("ContentProvider")
local Workspace         = svc("Workspace")
local LP                = Players.LocalPlayer
local accent            = CONFIG.ACCENT

local function guiParent()
  if gethui then
    local ok, result = pcall(gethui)
    if ok and result then return result end
  end
  return CoreGui
end

local function protect(gui)
  if protectgui then
    pcall(protectgui, gui)
  elseif syn and syn.protect_gui then
    pcall(syn.protect_gui, gui)
  end
end

-- theme
local COL = {
  bg     = Color3.fromRGB(10, 10, 13),
  group  = Color3.fromRGB(16, 16, 20),
  card   = Color3.fromRGB(22, 22, 27),
  line   = Color3.fromRGB(42, 42, 52),
  text   = Color3.fromRGB(235, 235, 245),
  muted  = Color3.fromRGB(140, 138, 158),
  dark   = Color3.fromRGB(8, 8, 10),
  green  = Color3.fromRGB(115, 220, 155),
  red    = Color3.fromRGB(235, 90, 90),
  yellow = Color3.fromRGB(235, 180, 70),
}

local UI_FONT = Font.fromEnum(Enum.Font.Code)
local UI_REG  = Font.fromEnum(Enum.Font.Gotham)
local UI_BOLD = Font.fromEnum(Enum.Font.GothamBold)

-- icons
local ICON_FALLBACK = { ["check"] = "✓" }
local ICON_NAMES = { "check" }

local Nebula, iconCache = nil, {}
local function loadIcons(onProgress)
  if Nebula ~= nil then return Nebula or nil end
  local done, result = false, nil
  task.spawn(function()
    local ok, library = pcall(function()
      return loadstring(game:HttpGet("https://raw.nebulasoftworks.xyz/nebula-icon-library-loader"))()
    end)
    result = ok and library or false
    done = true
  end)
  local started = os.clock()
  while not done and os.clock() - started < CONFIG.ICON_TIMEOUT do
    if onProgress then
      onProgress(math.clamp((os.clock() - started) / CONFIG.ICON_TIMEOUT, 0, 1))
    end
    task.wait()
  end
  Nebula = done and result or false
  return Nebula or nil
end

local function iconId(name)
  if iconCache[name] ~= nil then return iconCache[name] or nil end
  local library = loadIcons()
  if not library then
    iconCache[name] = false
    return nil
  end
  local ok, id = pcall(function() return library:GetIcon(name, "Lucide") end)
  iconCache[name] = (ok and id) or false
  return iconCache[name] or nil
end

local function preloadIcons(onProgress)
  local ids = { CONFIG.LOGO }
  for i, name in ipairs(ICON_NAMES) do
    local id = iconId(name)
    if id then ids[#ids + 1] = "rbxassetid://" .. id end
    if onProgress then onProgress(i / #ICON_NAMES) end
  end
  local done = false
  task.spawn(function()
    pcall(function() ContentProvider:PreloadAsync(ids) end)
    done = true
  end)
  local started = os.clock()
  while not done and os.clock() - started < CONFIG.ICON_TIMEOUT do task.wait() end
end

-- ui helpers
local function new(class, props, parent)
  local object = Instance.new(class)
  for key, value in pairs(props) do object[key] = value end
  if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
    if props.Font == Enum.Font.GothamBold then
      object.FontFace = UI_BOLD
    elseif props.Font == Enum.Font.Gotham then
      object.FontFace = UI_REG
    else
      object.FontFace = UI_FONT
    end
  end
  if parent then object.Parent = parent end
  return object
end

local function corner(object, radius)
  return new("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function stroke(object, color, thickness, transparency)
  return new("UIStroke", {
    Color = color,
    Thickness = thickness or 1,
    Transparency = transparency or 0,
  }, object)
end

local function tween(object, duration, properties, style)
  local animation = Tween:Create(object, TweenInfo.new(
    duration,
    style or Enum.EasingStyle.Quart,
    Enum.EasingDirection.Out
  ), properties)
  animation:Play()
  return animation
end

local function makeIcon(parent, name, size, color, position, anchor)
  local id = iconId(name)
  if id then
    return new("ImageLabel", {
      BackgroundTransparency = 1,
      Image = "rbxassetid://" .. id,
      ImageColor3 = color,
      Size = UDim2.fromOffset(size, size),
      Position = position or UDim2.new(),
      AnchorPoint = anchor or Vector2.zero,
    }, parent)
  end
  return new("TextLabel", {
    BackgroundTransparency = 1,
    Text = ICON_FALLBACK[name] or "•",
    TextColor3 = color,
    Font = Enum.Font.GothamBold,
    TextSize = size,
    Size = UDim2.fromOffset(size, size),
    Position = position or UDim2.new(),
    AnchorPoint = anchor or Vector2.zero,
  }, parent)
end

local function makeLogo(parent, size, position, anchor)
  return new("ImageLabel", {
    BackgroundTransparency = 1,
    Image = CONFIG.LOGO,
    Size = UDim2.fromOffset(size, size),
    Position = position or UDim2.new(),
    AnchorPoint = anchor or Vector2.zero,
  }, parent)
end

local function dividerLine(y, parent)
  return new("Frame", {
    BackgroundColor3 = COL.line,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(12, y),
    Size = UDim2.new(1, -24, 0, 1),
  }, parent)
end

local function esc(value)
  return tostring(value):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
end

local function setCell(label, name, value)
  label.Text = string.format(
    "<font color='#8C8A9E'>%s</font>  <font color='#EBEBF5'>%s</font>",
    esc(name), esc(value)
  )
end

local function fmtRoom(n)
  if not n then return "—" end
  return (n:gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2"):gsub("(%d)(%a)", "%1 %2"))
end

local function fmtT(t) return t ~= nil and string.format("%.2f°C", t) or "—" end

-- evidence names
local EVIDENCE = {
  "EMF Level 5", "Freezing Temperatures", "Ultraviolet",
  "Ghost Orb", "Spirit Box", "Ghost Writing", "SLS Anomaly",
}
local SHORT = {
  ["EMF Level 5"] = "EMF Level 5",
  ["Freezing Temperatures"] = "Freezing Temperatures",
  ["Ultraviolet"] = "Ultraviolet",
  ["Ghost Orb"] = "Ghost Orb",
  ["Spirit Box"] = "Spirit Box",
  ["Ghost Writing"] = "Ghost Writing",
  ["SLS Anomaly"] = "SLS Anomaly",
}
local function norm(name)
  if name == "Freezing Temp." then return "Freezing Temperatures" end
  return name
end

-- detection state
local ghostEvidences, confirmed, source = {}, {}, {}
local thermoMeas = {}
local zoneBase = {}
local lockedRoom, lockedTier, lockedSrc, lockedTemp = nil, 0, nil, math.huge
local lastMap, sbAnswer, slsFirstSeen = nil, nil, nil
local slsRig, slsTainted, slsRoomOK = nil, false, false
local slsLastPos, slsMoved, slsSpawnAt = nil, 0, nil
local huntEndedAt = -math.huge
local huntStartedAt = nil
local hookedEMF, emfConns = {}, {}
local emfPlaySince, emfFlagNote = nil, false

local Data = { UpdatedAt = 0 }
EvidenceHud.Data = Data

local UI = {}
local conns = {}
local monitorStarted = false
local running = true
local started, starting = false, false
local windowOpen = false
local setOpen

local function mark(ev, src)
  if not confirmed[ev] then source[ev] = src end
  confirmed[ev] = true
end

local function resetRound()
  confirmed = {}; source = {}; thermoMeas = {}; zoneBase = {}
  lockedRoom = nil; lockedTier = 0; lockedSrc = nil; lockedTemp = math.huge
  sbAnswer = nil; slsFirstSeen = nil; emfPlaySince = nil; emfFlagNote = false
  slsRig = nil; slsTainted = false; slsRoomOK = false
  huntEndedAt = -math.huge; huntStartedAt = nil
  slsLastPos = nil; slsMoved = 0; slsSpawnAt = nil
  for _, c in ipairs(emfConns) do pcall(function() c:Disconnect() end) end
  emfConns = {}; hookedEMF = {}
end

local function loadEvidences()
  local r = RS:FindFirstChild("Remotes")
  local f = r and r:FindFirstChild("GetGhostInformation")
  local fn = f and f:FindFirstChild("GetGhostEvidences")
  if not (fn and fn:IsA("RemoteFunction")) then return false end
  local ok, res = pcall(function() return fn:InvokeServer() end)
  if ok and type(res) == "table" and next(res) then
    local out = {}
    for g, list in pairs(res) do
      local n = {}
      for _, e in ipairs(list) do n[#n + 1] = norm(e) end
      out[g] = n
    end
    ghostEvidences = out
    return true
  end
  return false
end

-- world
local function getMap() return workspace:FindFirstChild("Map") end

local function zoneTemp(z)
  if not z then return nil end
  local v = z:FindFirstChild("Temperature") or z:FindFirstChild("_____Temperature")
  return (v and v:IsA("NumberValue")) and v.Value or nil
end

local function isValidRoom(z)
  if not z:IsA("BasePart") then return false end
  if z.Name == "Outside" or z.Name == "Hitboxes" then return false end
  if z:FindFirstChild("Exclude") then return false end
  return true
end

local function getRoomZones()
  local m = getMap()
  local f = m and m:FindFirstChild("Zones")
  local out = {}
  if f then
    for _, z in ipairs(f:GetChildren()) do
      if isValidRoom(z) then out[#out + 1] = z end
    end
  end
  return out
end

local function gameZoneAt(pos)
  local m = getMap()
  local f = m and m:FindFirstChild("Zones")
  if not f or typeof(pos) ~= "Vector3" then return nil end
  for _, z in ipairs(f:GetChildren()) do
    if z:IsA("BasePart") then
      local r = z.CFrame:PointToObjectSpace(pos)
      local h = z.Size / 2
      if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
        return z
      end
    end
  end
  return nil
end

local function zoneAtFiltered(pos, zones)
  for _, z in ipairs(zones) do
    local r = z.CFrame:PointToObjectSpace(pos)
    local h = z.Size * 0.5
    if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
      return z
    end
  end
  return nil
end

local function printZone(pos, zones)
  local m = CONFIG.PRINT_ZONE_MARGIN
  local mg = Vector3.new(m, m, m)
  if lockedRoom then
    for _, z in ipairs(zones) do
      if z.Name == lockedRoom then
        local r = z.CFrame:PointToObjectSpace(pos)
        local h = z.Size * 0.5 + mg
        if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
          return z
        end
      end
    end
  end
  for _, z in ipairs(zones) do
    local r = z.CFrame:PointToObjectSpace(pos)
    local h = z.Size * 0.5 + mg
    if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
      return z
    end
  end
  return nil
end

local function ghostNodeZone(zones)
  local gn = workspace:FindFirstChild("GhostNode")
  local hrp = gn and gn:FindFirstChild("HumanoidRootPart")
  if not (hrp and hrp:IsA("BasePart")) then return nil end
  local z = zoneAtFiltered(hrp.Position, zones)
  if z then return z end
  z = gameZoneAt(hrp.Position)
  return (z and isValidRoom(z)) and z or nil
end

local function isHunting()
  local d = RS:FindFirstChild("Disruption")
  if d and d:IsA("BoolValue") and d.Value then return true end
  local g = workspace:FindFirstChild("Ghost")
  local h = g and g:FindFirstChild("Hunting")
  return h and h:IsA("BoolValue") and h.Value or false
end

local function getThermoTool()
  local c = LP.Character
  local t = c and c:FindFirstChild("Thermometer")
  if t and t:IsA("Tool") then return t end
  local b = LP:FindFirstChild("Backpack")
  t = b and b:FindFirstChild("Thermometer")
  if t and t:IsA("Tool") then return t end
  local m = getMap()
  local it = m and m:FindFirstChild("Items")
  t = it and it:FindFirstChild("Thermometer")
  return (t and t:IsA("Tool")) and t or nil
end

local function readDisplay(t)
  if not t then return nil end
  local ok, txt = pcall(function() return t.Handle.Display.SurfaceGui.TextLabel.Text end)
  return ok and txt or nil
end

local function parseDisplay(txt)
  if type(txt) ~= "string" then return nil end
  if txt:find("%-%-") then return nil end
  local num = txt:match("(%-?%d+%.?%d*)")
  if not num then return nil end
  local v = tonumber(num)
  if not v then return nil end
  if txt:find("K", 1, true) then return v - 273.15 end
  if txt:find("°F", 1, true) then return (v - 32) * 5 / 9 end
  return v
end

local function thermoSample()
  local t = getThermoTool()
  if not t then return nil end
  local txt = readDisplay(t)
  local val = parseDisplay(txt)
  if val == nil then return nil end
  local zone
  if t:GetAttribute("LaserOn") == true then
    local pt = t:GetAttribute("LaserPoint")
    if typeof(pt) == "Vector3" then zone = gameZoneAt(pt) end
  end
  if not zone then
    local zv = LP:FindFirstChild("Zone")
    zone = zv and zv.Value
  end
  if not (zone and zone:IsA("BasePart")) then return nil end
  return zone, val, txt
end

local function findBook()
  local m = getMap()
  local it = m and m:FindFirstChild("Items")
  local b = it and it:FindFirstChild("Ghost Writing Book")
  if b then return b end
  local c = LP.Character
  b = c and c:FindFirstChild("Ghost Writing Book")
  if b then return b end
  local bp = LP:FindFirstChild("Backpack")
  b = bp and bp:FindFirstChild("Ghost Writing Book")
  if b then return b end
  return workspace:FindFirstChild("Ghost Writing Book", true)
end

local function eachTool(name, fn)
  local seen = {}
  local function scan(c)
    if not c then return end
    for _, t in ipairs(c:GetChildren()) do
      if t:IsA("Tool") and t.Name == name and not seen[t] then
        seen[t] = true
        fn(t)
      end
    end
  end
  scan(LP.Character)
  scan(LP:FindFirstChild("Backpack"))
  local m = getMap()
  scan(m and m:FindFirstChild("Items"))
  for _, p in ipairs(Players:GetPlayers()) do scan(p.Character) end
end

-- detectors
local function checkEMF()
  local playing, flag = false, false
  eachTool("EMF Reader", function(t)
    local s5 = t:FindFirstChild("Sound5", true)
    if s5 and s5:IsA("Sound") and s5.IsPlaying then playing = true end
    local f = t:FindFirstChild("RecentlyLevelFive")
    if f and f:IsA("BoolValue") and f.Value then flag = true end
  end)
  if playing then
    emfPlaySince = emfPlaySince or os.clock()
    if os.clock() - emfPlaySince >= CONFIG.EMF_CONFIRM_SECONDS then
      mark("EMF Level 5", "Sound5")
    end
  else
    emfPlaySince = nil
  end
  emfFlagNote = flag
end

local function checkOrbs()
  local gn = workspace:FindFirstChild("GhostNode")
  local hrp = gn and gn:IsA("Model") and gn:FindFirstChild("HumanoidRootPart")
  if hrp and hrp:IsA("BasePart") and hrp:FindFirstChild("Orb") then
    mark("Ghost Orb", "GhostNode")
    return
  end
  if workspace:FindFirstChild("CameraOrb") then mark("Ghost Orb", "CameraOrb") end
end

local function eachBook(fn)
  local seen = {}
  local function scan(c)
    if not c then return end
    for _, b in ipairs(c:GetChildren()) do
      if b:IsA("Tool") and b.Name == "Ghost Writing Book" and not seen[b] then
        seen[b] = true
        fn(b)
      end
    end
  end
  scan(LP.Character)
  scan(LP:FindFirstChild("Backpack"))
  local m = getMap()
  scan(m and m:FindFirstChild("Items"))
  for _, p in ipairs(Players:GetPlayers()) do scan(p.Character) end
end

local function checkWriting()
  eachBook(function(b)
    if b:GetAttribute("WrittenIn") == true then
      mark("Ghost Writing", "WrittenIn")
    end
  end)
end

local function checkPrints(zones)
  local m = getMap()
  local f = m and m:FindFirstChild("Prints")
  if not f then return { inRoom = 0, tracked = 0, total = 0 } end
  local inRoom, tracked, total = 0, 0, 0
  for _, p in ipairs(f:GetChildren()) do
    if p:IsA("BasePart") and p:GetAttribute("IsUVPart") then
      total += 1
      local st = p:GetAttribute("StartTime")
      local z = printZone(p.Position, zones)
      local ok = (z ~= nil)
      if CONFIG.UV_REQUIRE_STARTTIME then ok = ok and st ~= nil end
      if ok then
        tracked += 1
        local here = z and lockedRoom and z.Name == lockedRoom
        if here then inRoom += 1 end
        if not CONFIG.UV_REQUIRE_GHOST_ROOM or here then
          mark("Ultraviolet", here and "print@room" or "print")
        end
      end
    end
  end
  return { inRoom = inRoom, tracked = tracked, total = total }
end

local function checkSpiritBox()
  for _, t in ipairs(CollectionService:GetTagged("SpiritBox")) do
    if t:IsA("Tool") then
      local a = t:GetAttribute("SBAnswer")
      if typeof(a) == "string" and a ~= "" then
        sbAnswer = a
        mark("Spirit Box", "sb")
        return
      end
      local l = t:GetAttribute("SBAnswerLength")
      if type(l) == "number" and l > 0 then
        mark("Spirit Box", "sb")
        return
      end
    end
  end
end

local function slsZone(pos, rooms)
  local m = CONFIG.SLS_ZONE_MARGIN
  local mg = Vector3.new(m, m, m)
  if lockedRoom then
    for _, z in ipairs(rooms) do
      if z.Name == lockedRoom then
        local r = z.CFrame:PointToObjectSpace(pos)
        local h = z.Size * 0.5 + mg
        if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
          return z
        end
      end
    end
  end
  for _, z in ipairs(rooms) do
    local r = z.CFrame:PointToObjectSpace(pos)
    local h = z.Size * 0.5 + mg
    if math.abs(r.X) <= h.X and math.abs(r.Y) <= h.Y and math.abs(r.Z) <= h.Z then
      return z
    end
  end
  return nil
end

local function checkSLS(rooms)
  local rig = workspace:FindFirstChild("SLS_GHOST")
  if not rig then
    if slsRig and CONFIG.SLS_DEBUG then
      print(string.format("[SLS] despawn after %.1fs moved=%.1f tainted=%s confirmed=%s",
        os.clock() - (slsSpawnAt or os.clock()), slsMoved, tostring(slsTainted),
        tostring(confirmed["SLS Anomaly"] == true)))
    end
    slsRig = nil; slsFirstSeen = nil; slsTainted = false; slsRoomOK = false
    slsLastPos = nil; slsMoved = 0; slsSpawnAt = nil
    return false
  end
  local ok, pos = pcall(function() return rig:GetPivot().Position end)
  if not ok then return false end
  if rig ~= slsRig then
    slsRig = rig; slsFirstSeen = nil; slsTainted = false; slsRoomOK = false
    slsLastPos = pos; slsMoved = 0; slsSpawnAt = os.clock()
    if CONFIG.SLS_DEBUG then
      local attrs = {}
      for k, v in pairs(rig:GetAttributes()) do attrs[#attrs + 1] = k .. "=" .. tostring(v) end
      local z = slsZone(pos, rooms)
      print(string.format("[SLS] spawn zone=%s ghost=%s hunting=%s attrs{%s}",
        z and z.Name or "none", tostring(workspace:FindFirstChild("Ghost") ~= nil),
        tostring(isHunting()), table.concat(attrs, ",")))
    end
  end
  if slsLastPos then slsMoved += (pos - slsLastPos).Magnitude end
  slsLastPos = pos

  if isHunting() then
    slsTainted = true; slsFirstSeen = nil
    return true
  end
  if CONFIG.SLS_BLOCK_IF_GHOST and workspace:FindFirstChild("Ghost") then
    slsTainted = true; slsFirstSeen = nil
    return true
  end
  if slsTainted then return true end
  if os.clock() - huntEndedAt < CONFIG.SLS_POST_HUNT_GRACE then
    slsFirstSeen = nil
    return false
  end
  if not slsFirstSeen then
    if CONFIG.SLS_REQUIRE_GHOST_ROOM and lockedRoom then
      local z = slsZone(pos, rooms)
      slsRoomOK = z ~= nil and z.Name == lockedRoom
      if not slsRoomOK then return false end
    else
      slsRoomOK = true
    end
    slsFirstSeen = os.clock()
  end
  local movedOK = (not CONFIG.SLS_REQUIRE_MOVEMENT) or slsMoved >= CONFIG.SLS_MOVE_STUDS
  if movedOK and os.clock() - slsFirstSeen >= CONFIG.SLS_CONFIRM_SECONDS then
    mark("SLS Anomaly", "sls")
  end
  return false
end

-- latches
local function hookEMFTool(t)
  if hookedEMF[t] then return end
  hookedEMF[t] = true
  local f = t:FindFirstChild("RecentlyLevelFive")
  if f and f:IsA("BoolValue") then
    emfConns[#emfConns + 1] = f:GetPropertyChangedSignal("Value"):Connect(function()
      if CONFIG.EMF_DEBUG and f.Value then
        print("[EMF] RecentlyLevelFive=true (raw class, capped reading — not evidence)")
      end
    end)
  end
  local s5 = t:FindFirstChild("Sound5", true)
  if s5 and s5:IsA("Sound") then
    emfConns[#emfConns + 1] = s5:GetPropertyChangedSignal("IsPlaying"):Connect(function()
      if CONFIG.EMF_DEBUG and s5.IsPlaying then
        local led = t:FindFirstChild("5", true)
        print("[EMF] Sound5 playing t=" .. string.format("%.1f", os.clock())
          .. (led and led:IsA("BasePart") and (" | LED5 " .. tostring(led.Material) .. " " .. tostring(led.Color)) or ""))
      end
    end)
  end
end

local PHOTO_MAP = {
  ["UV Handprint"] = "Ultraviolet", ["UV Fingerprint"] = "Ultraviolet", ["UV Footprint"] = "Ultraviolet",
  ["EMF 5"] = "EMF Level 5", ["Ghost Orb"] = "Ghost Orb",
  ["SLS Anomaly"] = "SLS Anomaly", ["Written In Book"] = "Ghost Writing",
}
local function hookPhotos()
  local s = RS:FindFirstChild("PhotoCameraService")
  local e = s and s:FindFirstChild("Events")
  local function uvPhotoOK(angle)
    if not lockedRoom then return false end
    if typeof(angle) ~= "CFrame" then return false end
    local z = printZone(angle.Position, getRoomZones())
    return z ~= nil and z.Name == lockedRoom
  end
  local newEv = e and e:FindFirstChild("ProvideNewPhoto")
  if newEv and newEv:IsA("RemoteEvent") then
    conns[#conns + 1] = newEv.OnClientEvent:Connect(function(...)
      local a = { ... }
      local sub = a[#a]
      local ev = type(sub) == "string" and PHOTO_MAP[sub] or nil
      if not ev then return end
      if ev == "Ultraviolet" and not uvPhotoOK(a[2]) then return end
      mark(ev, "photo")
    end)
  end
  local late = e and e:FindFirstChild("ProvideLatePhotos")
  if late and late:IsA("RemoteEvent") then
    conns[#conns + 1] = late.OnClientEvent:Connect(function(tbl)
      if type(tbl) ~= "table" then return end
      for _, v in pairs(tbl) do
        if type(v) == "table" then
          local ev = type(v.PhotoSubject) == "string" and PHOTO_MAP[v.PhotoSubject] or nil
          if ev and (ev ~= "Ultraviolet" or uvPhotoOK(v.PhotoAngle)) then
            mark(ev, "photo")
          end
        end
      end
    end)
  end
end

-- candidates
local function candidates()
  local obs, n = {}, 0
  for _, e in ipairs(EVIDENCE) do
    if confirmed[e] then obs[e] = true; n += 1 end
  end
  if n == 0 or not next(ghostEvidences) then return {} end
  local out = {}
  for g, list in pairs(ghostEvidences) do
    local set = {}
    for _, e in ipairs(list) do set[e] = true end
    local ok = true
    for e in pairs(obs) do
      if not set[e] then ok = false; break end
    end
    if ok then out[#out + 1] = g end
  end
  table.sort(out)
  return out
end

-- tick: detection -> Data snapshot -> optional render
local function tick()
  local m = getMap()
  if m ~= lastMap then lastMap = m; resetRound() end
  local hunting = isHunting()
  if hunting then
    huntEndedAt = os.clock()
    huntStartedAt = huntStartedAt or os.clock()
  else
    huntStartedAt = nil
  end
  local rooms = getRoomZones()

  local tool = getThermoTool()
  local equipped = tool ~= nil and tool.Parent == LP.Character
  local sZone, sVal = nil, nil
  local heated = false
  if equipped and not hunting then
    sZone, sVal = thermoSample()
    if sZone and sVal ~= nil then
      if isValidRoom(sZone) then
        local base = zoneTemp(sZone)
        heated = base ~= nil and sVal > base + CONFIG.MEASURE_MAX_HEAT_DELTA
        local useVal = sVal
        if heated and base ~= nil and sVal >= CONFIG.FREEZING_C then useVal = base end
        local prev = thermoMeas[sZone.Name]
        if not prev or useVal < prev.best then
          thermoMeas[sZone.Name] = { best = useVal, raw = sVal, at = os.clock() }
        end
      else
        thermoMeas[sZone.Name] = nil
      end
    end
  end

  zoneBase = {}
  for _, z in ipairs(rooms) do
    local t = zoneTemp(z)
    if t ~= nil then zoneBase[z.Name] = t end
  end

  local frzName, frzTemp = nil, math.huge
  local coldName, coldTemp = nil, math.huge
  for name, rec in pairs(thermoMeas) do
    if rec.best < CONFIG.FREEZING_C and rec.best < frzTemp then frzName, frzTemp = name, rec.best end
    if rec.best < coldTemp then coldName, coldTemp = name, rec.best end
  end
  local cName, cTier, cSrc, cTemp = nil, 0, nil, nil
  if frzName then
    cName, cTier, cSrc, cTemp = frzName, 3, "freezing", frzTemp
  elseif coldName and coldTemp <= CONFIG.LOCK_COLD_C then
    cName, cTier, cSrc, cTemp = coldName, 1, "coldest", coldTemp
  elseif next(thermoMeas) == nil then
    local gnz = ghostNodeZone(rooms)
    if gnz then cName, cTier, cSrc, cTemp = gnz.Name, 0, "GhostNode", zoneTemp(gnz) end
  end

  if cName then
    local take = false
    if not lockedRoom then take = true
    elseif cTier > lockedTier then take = true
    elseif cTier == 1 and lockedTier == 1 and cTemp < lockedTemp then take = true end
    if take then lockedRoom, lockedTier, lockedSrc, lockedTemp = cName, cTier, cSrc, cTemp end
  end

  local roomTemp, roomSrc = nil, nil
  if lockedRoom then
    local rec = thermoMeas[lockedRoom]
    if rec then roomTemp, roomSrc = rec.best, "thermo"
    else roomTemp, roomSrc = zoneBase[lockedRoom], "zone" end
  end
  local freezing = roomTemp ~= nil and roomTemp < CONFIG.FREEZING_C
  if freezing then mark("Freezing Temperatures", roomSrc) end

  local pr = checkPrints(rooms)
  checkOrbs()
  checkSpiritBox()
  checkWriting()
  checkEMF()
  checkSLS(rooms)

  local measuredCount = 0
  for _ in pairs(thermoMeas) do measuredCount += 1 end
  local confirmedCount = 0
  for _, e in ipairs(EVIDENCE) do
    if confirmed[e] then confirmedCount += 1 end
  end
  local cand = candidates()

  local emfToolCount = 0
  eachTool("EMF Reader", function() emfToolCount += 1 end)
  local emfState
  if confirmed["EMF Level 5"] then emfState = "confirmed"
  elseif emfPlaySince then emfState = "sound5"
  elseif emfFlagNote then emfState = "spike"
  else emfState = emfToolCount > 0 and "ready" or "no_reader" end

  local spiritToolCount = 0
  for _, item in ipairs(CollectionService:GetTagged("SpiritBox")) do
    if item:IsA("Tool") then spiritToolCount += 1 end
  end

  local slsState, slsElapsed
  if confirmed["SLS Anomaly"] then slsState = "confirmed"
  elseif slsRig and slsTainted then slsState = "filtered"
  elseif slsFirstSeen then
    slsState = "verify"
    slsElapsed = math.min(os.clock() - slsFirstSeen, CONFIG.SLS_CONFIRM_SECONDS)
  elseif slsRig then slsState = "manifest"
  else slsState = "waiting" end

  local book = findBook()
  local gn = workspace:FindFirstChild("GhostNode")
  local orbRoot = gn and gn:FindFirstChild("HumanoidRootPart")
  local orbFound = (orbRoot and orbRoot:FindFirstChild("Orb") ~= nil)
    or workspace:FindFirstChild("CameraOrb") ~= nil
  local ghostRoom = ghostNodeZone(rooms)
  local sanity = LP:FindFirstChild("Sanity")
  local sanityValue = (sanity and sanity:IsA("NumberValue")) and sanity.Value or nil

  Data = {
    UpdatedAt      = os.clock(),
    Hunting        = hunting,
    HuntElapsed    = huntStartedAt and (os.clock() - huntStartedAt) or nil,
    Confirmed      = confirmed,
    Sources        = source,
    ConfirmedCount = confirmedCount,
    Candidates     = cand,
    GhostRoom      = lockedRoom,
    RoomTemp       = roomTemp,
    RoomTempSource = roomSrc,
    LockSource     = lockedSrc,
    LockTier       = lockedTier,
    ColdestRoom    = coldName,
    ColdestTemp    = coldTemp < math.huge and coldTemp or nil,
    MeasuredRooms  = measuredCount,
    TotalRooms     = #rooms,
    Sanity         = sanityValue,
    GhostPresent   = workspace:FindFirstChild("Ghost") ~= nil,
    GhostNodeRoom  = ghostRoom and ghostRoom.Name or nil,
    Orb            = orbFound,
    Thermo = {
      HasTool  = tool ~= nil,
      Equipped = equipped,
      Zone     = sZone and sZone.Name or nil,
      Value    = sVal,
      Heated   = heated,
      Ignored  = (sZone ~= nil and not isValidRoom(sZone)) or false,
    },
    UV = {
      InRoom  = pr.inRoom,
      Tracked = pr.tracked,
      Total   = pr.total,
      Skipped = pr.total - pr.tracked,
    },
    SpiritBox = { Answer = sbAnswer, Tools = spiritToolCount },
    SLS = { State = slsState, Elapsed = slsElapsed, Moved = slsMoved },
    EMF = {
      State     = emfState,
      PlayTime  = emfPlaySince and (os.clock() - emfPlaySince) or nil,
      Tools     = emfToolCount,
      SpikeFlag = emfFlagNote,
    },
    Book = {
      Found   = book ~= nil,
      Written = book ~= nil and book:GetAttribute("WrittenIn") == true,
    },
  }
  EvidenceHud.Data = Data

  if type(EvidenceHud.OnUpdate) == "function" then
    pcall(EvidenceHud.OnUpdate, Data)
  end

  if not UI.root then return end

  -- header
  if #cand > 0 then
    local shown = {}
    for i = 1, math.min(#cand, 3) do shown[i] = cand[i] end
    local extra = #cand > 3 and ("  +" .. (#cand - 3)) or ""
    UI.candidateHint.Text = string.format("%d candidate%s", #cand, #cand == 1 and "" or "s")
    UI.candidateHint.TextColor3 = accent
    UI.candidateLabel.Text = table.concat(shown, ", ") .. extra
  elseif confirmedCount > 0 then
    UI.candidateHint.Text = "No matching ghost"
    UI.candidateHint.TextColor3 = COL.yellow
    UI.candidateLabel.Text = "Evidence does not match a known profile"
  else
    UI.candidateHint.Text = "Waiting for evidence"
    UI.candidateHint.TextColor3 = COL.muted
    UI.candidateLabel.Text = "No evidence confirmed yet"
  end

  if huntStartedAt then
    local elapsed = math.max(0, math.floor(os.clock() - huntStartedAt))
    UI.statusLabel.Text = string.format("HUNT %02d:%02d", math.floor(elapsed / 60), elapsed % 60)
    UI.statusLabel.TextColor3 = COL.red
  else
    UI.statusLabel.Text = "SAFE"
    UI.statusLabel.TextColor3 = COL.green
  end

  UI.evidenceCount.Text = string.format("%d / %d", confirmedCount, #EVIDENCE)

  -- per-evidence detail
  local emfText
  if emfState == "confirmed" then emfText = "confirmed"
  elseif emfState == "sound5" then emfText = string.format("sound5 %.1fs", os.clock() - emfPlaySince)
  elseif emfState == "spike" then emfText = "spike only"
  else emfText = emfToolCount > 0 and "ready" or "no reader" end

  local spiritText = (sbAnswer and sbAnswer ~= "") and sbAnswer
    or (confirmed["Spirit Box"] and "confirmed" or (spiritToolCount > 0 and "listening" or "no tool"))

  local slsText
  if slsState == "confirmed" then slsText = "confirmed"
  elseif slsState == "filtered" then slsText = "filtered"
  elseif slsState == "verify" then slsText = string.format("verify %.0f/%ds", slsElapsed, CONFIG.SLS_CONFIRM_SECONDS)
  elseif slsState == "manifest" then slsText = "manifest"
  else slsText = "" end

  local bookText = not book and "not found"
    or (book:GetAttribute("WrittenIn") == true and "written" or "waiting")

  local uvText = string.format("%d in room / %d tracked", pr.inRoom, pr.tracked)
  if pr.total - pr.tracked > 0 then uvText ..= string.format(" / %d skip", pr.total - pr.tracked) end

  local details = {
    ["EMF Level 5"] = emfText,
    ["Freezing Temperatures"] = roomTemp ~= nil and fmtT(roomTemp) or "",
    ["Ultraviolet"] = uvText,
    ["Ghost Orb"] = orbFound and "detected" or "",
    ["Spirit Box"] = spiritText,
    ["Ghost Writing"] = bookText,
    ["SLS Anomaly"] = slsText,
  }

  for _, evidenceName in ipairs(EVIDENCE) do
    local row = UI.evidenceRows[evidenceName]
    row.Detail.Text = details[evidenceName] or ""
    local isConfirmed = confirmed[evidenceName] == true
    if row.Confirmed ~= isConfirmed then
      row.Confirmed = isConfirmed
      row.Check.Visible = isConfirmed
      if isConfirmed then
        tween(row.CheckBox, 0.16, { BackgroundColor3 = accent })
        tween(row.CheckStroke, 0.16, { Color = accent, Transparency = 0 })
        tween(row.Title, 0.16, { TextColor3 = COL.text })
      else
        tween(row.CheckBox, 0.16, { BackgroundColor3 = COL.card })
        tween(row.CheckStroke, 0.16, { Color = COL.line, Transparency = 0 })
        tween(row.Title, 0.16, { TextColor3 = COL.muted })
      end
    end
  end

  -- footer
  local sanityText = sanityValue ~= nil and string.format("%.0f%%", sanityValue) or "—"
  local thermoText
  if not tool then thermoText = "no tool"
  elseif not equipped then thermoText = "stowed"
  elseif hunting then thermoText = "interference"
  elseif sZone and sVal ~= nil then
    thermoText = string.format("%s %.1f°", fmtRoom(sZone.Name), sVal)
    if heated then thermoText ..= "*" end
    if not isValidRoom(sZone) then thermoText ..= " (ign)" end
  else
    thermoText = "—"
  end
  local coldText = "—"
  if coldName then coldText = string.format("%s %.1f°", fmtRoom(coldName), coldTemp) end

  setCell(UI.row1[1], "Room", lockedRoom and fmtRoom(lockedRoom) or "—")
  setCell(UI.row1[2], "Temp", fmtT(roomTemp) .. (roomSrc == "zone" and " est" or ""))
  setCell(UI.row1[3], "Sanity", sanityText)
  setCell(UI.row2[1], "Thermo", thermoText)
  setCell(UI.row2[2], "Scanned", string.format("%d/%d", measuredCount, #rooms))
  setCell(UI.row2[3], "Coldest", coldText)
end

-- monitor (headless-capable engine)
local function ensureMonitor()
  if monitorStarted then return end
  monitorStarted = true

  eachTool("EMF Reader", hookEMFTool)

  conns[#conns + 1] = workspace.DescendantAdded:Connect(function(d)
    local n = d.Name
    if n == "Orb" and d:FindFirstAncestor("GhostNode") then
      mark("Ghost Orb", "GhostNode")
    elseif n == "CameraOrb" and d:IsA("BasePart") then
      mark("Ghost Orb", "CameraOrb")
    elseif n == "RecentlyLevelFive" and d:IsA("BoolValue") then
      local t = d:FindFirstAncestorOfClass("Tool")
      if t and t.Name == "EMF Reader" then hookEMFTool(t) end
    elseif n == "EMF Reader" and d:IsA("Tool") then
      task.defer(hookEMFTool, d)
    end
  end)

  hookPhotos()

  local r0 = RS:FindFirstChild("Remotes")
  local conc = r0 and r0:FindFirstChild("OnMatchConcludedForPlayer")
  if conc and conc:IsA("RemoteEvent") then
    conns[#conns + 1] = conc.OnClientEvent:Connect(resetRound)
  end

  task.spawn(function()
    while running and not loadEvidences() do task.wait(2) end
  end)

  task.spawn(function()
    while running do
      local ok, err = pcall(tick)
      if not ok then
        warn("[BlairEvidenceHUD] " .. tostring(err))
        if UI.statusLabel then
          UI.statusLabel.Text = "ERROR"
          UI.statusLabel.TextColor3 = COL.red
        end
      end
      task.wait(CONFIG.TICK)
    end
  end)
end

-- loader
local function runLoader()
  local gui = new("ScreenGui", {
    Name = "BlairEvidenceLoader",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 1001,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
  })
  protect(gui)
  gui.Parent = guiParent()

  local card = new("CanvasGroup", {
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    GroupTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 18),
    Size = UDim2.fromOffset(280, 156),
  }, gui)
  corner(card, 10)
  stroke(card, COL.line, 1, 0)
  local cardScale = new("UIScale", { Scale = 0.9 }, card)

  local ring = new("Frame", {
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(140, 40),
    Size = UDim2.fromOffset(34, 34),
  }, card)
  corner(ring, 10)
  local ringStroke = stroke(ring, accent, 1.5, 0.3)

  local logo = new("Frame", {
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(140, 40),
    Size = UDim2.fromOffset(34, 34),
  }, card)
  corner(logo, 10)
  makeLogo(logo, 30, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

  Tween:Create(ring, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {
    Size = UDim2.fromOffset(64, 64),
  }):Play()
  Tween:Create(ringStroke, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {
    Transparency = 1,
  }):Play()

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "Evidence Hub",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.fromOffset(140, 66),
    Size = UDim2.fromOffset(200, 24),
  }, card)

  local status = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "Starting",
    TextColor3 = COL.muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(20, 104),
    Size = UDim2.fromOffset(190, 16),
  }, card)
  local percent = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "0%",
    TextColor3 = accent,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Right,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.fromOffset(260, 104),
    Size = UDim2.fromOffset(50, 16),
  }, card)

  local track = new("Frame", {
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(20, 128),
    Size = UDim2.fromOffset(240, 6),
    ClipsDescendants = true,
  }, card)
  corner(track, 3)
  local fill = new("Frame", {
    BackgroundColor3 = accent,
    BorderSizePixel = 0,
    Size = UDim2.fromScale(0, 1),
    ClipsDescendants = true,
  }, track)
  corner(fill, 3)
  local shimmer = new("Frame", {
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    Position = UDim2.fromScale(-0.4, 0),
    Size = UDim2.fromScale(0.4, 1),
  }, fill)
  new("UIGradient", {
    Transparency = NumberSequence.new({
      NumberSequenceKeypoint.new(0, 1),
      NumberSequenceKeypoint.new(0.5, 0.4),
      NumberSequenceKeypoint.new(1, 1),
    }),
  }, shimmer)
  Tween:Create(shimmer, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), {
    Position = UDim2.fromScale(1, 0),
  }):Play()

  local shown, target, lastPct, lastText = 0, 0, "", nil
  local startedAt, dead = os.clock(), false
  local renderConnection = RunService.RenderStepped:Connect(function(dt)
    shown += (target - shown) * math.clamp(dt * 7, 0, 1)
    if math.abs(target - shown) < 0.0005 then shown = target end
    fill.Size = UDim2.fromScale(shown, 1)
    local value = math.floor(shown * 100 + 0.5) .. "%"
    if value ~= lastPct then
      lastPct = value
      percent.Text = value
    end
  end)

  local function set(text, progress)
    if progress then target = math.max(target, math.clamp(progress, 0, 1)) end
    if text and text ~= lastText then
      lastText = text
      status.Text = text
      status.Position = UDim2.fromOffset(20, 108)
      status.TextTransparency = 0.6
      tween(status, 0.25, {
        Position = UDim2.fromOffset(20, 104),
        TextTransparency = 0,
      }, Enum.EasingStyle.Quint)
    end
  end

  set("Loading icons", 0.05)
  local nebulaOk = loadIcons(function(progress)
    set(nil, 0.05 + progress * 0.35)
  end)
  set(nebulaOk and "Preparing icons" or "Using fallback icons", 0.45)
  preloadIcons(function(progress)
    set(nil, 0.45 + progress * 0.35)
  end)
  set("Building interface", 0.85)
  RunService.RenderStepped:Wait()
  set("Loading evidence data", 0.94)
  RunService.RenderStepped:Wait()
  set("Ready", 1)

  local startedFinish = os.clock()
  while shown < 0.995 and os.clock() - startedFinish < 2 do task.wait() end
  local remaining = CONFIG.LOADING_MIN_TIME - (os.clock() - startedAt)
  if remaining > 0 then task.wait(remaining) end
  Tween:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
    GroupTransparency = 1,
    Position = UDim2.new(0.5, 0, 0.5, -14),
  }):Play()
  Tween:Create(cardScale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
    Scale = 1.06,
  }):Play()
  task.delay(0.4, function()
    if dead then return end
    dead = true
    renderConnection:Disconnect()
    pcall(function() gui:Destroy() end)
  end)
end

-- ui build
local function buildUI()
  local screen = new("ScreenGui", {
    Name = "BlairEvidenceHUD",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
  })
  protect(screen)
  screen.Parent = guiParent()
  UI.screen = screen

  local camera = Workspace.CurrentCamera
  local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
  local fullW, fullH = 340, 298
  local hasUserPosition = false
  local baseScale = 1

  local root = new("CanvasGroup", {
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Visible = false,
    GroupTransparency = 1,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(fullW, fullH),
  }, screen)
  corner(root, 8)
  stroke(root, COL.line, 1, 0)
  local rootScale = new("UIScale", { Scale = 0.94 }, root)
  UI.root = root

  local mobileToggle
  local mobileToggleScale

  local function clampHudPosition(x, y)
    local displayedW = fullW * baseScale
    local displayedH = fullH * baseScale
    local maxX = math.max(8, viewport.X - displayedW - 8)
    local maxY = math.max(8, viewport.Y - displayedH - 8)
    return math.floor(math.clamp(x, 8, maxX)), math.floor(math.clamp(y, 8, maxY))
  end

  local function updateResponsiveSize()
    camera = Workspace.CurrentCamera
    viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local mobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local oldX, oldY = root.Position.X.Offset, root.Position.Y.Offset
    if mobile then
      fullW = math.floor(math.clamp(viewport.X - 16, 280, 340))
    else
      fullW = math.floor(math.clamp(viewport.X * 0.28, 320, 340))
    end
    fullH = 298
    local fitX = (viewport.X - 16) / fullW
    local fitY = (viewport.Y - 16) / fullH
    baseScale = math.clamp(math.min(1, fitX, fitY), 0.55, 1)
    root.Size = UDim2.fromOffset(fullW, fullH)
    rootScale.Scale = baseScale

    if mobileToggle and mobileToggleScale then
      local orbScale = math.clamp(math.min(viewport.X / 390, viewport.Y / 700),0.82,1)

      mobileToggleScale.Scale = orbScale

      local orbSize = 52 * orbScale
      local maxX = math.max(orbSize / 2 + 8, viewport.X - orbSize / 2 - 8)
      local maxY = math.max(orbSize / 2 + 8, viewport.Y - orbSize / 2 - 8)

      local currentX = mobileToggle.Position.X.Offset
      local currentY = mobileToggle.Position.Y.Offset

      mobileToggle.Position = UDim2.fromOffset(
        math.clamp(currentX, orbSize / 2 + 8, maxX),
        math.clamp(currentY, orbSize / 2 + 8, maxY)
      )
    end
    local x, y
    if hasUserPosition then
      x, y = clampHudPosition(oldX, oldY)
    else
      x = math.floor((viewport.X - fullW * baseScale) / 2)
      y = math.floor((viewport.Y - fullH * baseScale) / 2)
    end
    root.Position = UDim2.fromOffset(x, y)
  end

  updateResponsiveSize()
  if camera then
    conns[#conns + 1] = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveSize)
  end
  conns[#conns + 1] = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    camera = Workspace.CurrentCamera
    if camera then
      conns[#conns + 1] = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveSize)
    end
    updateResponsiveSize()
  end)

  setOpen = function(value)
    value = value == true
    if value == windowOpen then return end
    windowOpen = value
    if value then
      root.Visible = true
      root.GroupTransparency = 1
      rootScale.Scale = baseScale * 0.94
      if mobileToggle then mobileToggle.Visible = true end
      tween(root, 0.28, { GroupTransparency = 0 }, Enum.EasingStyle.Quint)
      tween(rootScale, 0.32, { Scale = baseScale }, Enum.EasingStyle.Back)
    else
      tween(root, 0.22, { GroupTransparency = 1 }, Enum.EasingStyle.Quint)
      tween(rootScale, 0.22, { Scale = baseScale * 0.96 }, Enum.EasingStyle.Quart)
      task.delay(0.24, function()
        if not windowOpen and root.Parent then
          root.Visible = false
          if mobileToggle then mobileToggle.Visible = true end
        end
      end)
    end
  end

  if UIS.TouchEnabled and not UIS.KeyboardEnabled then
    mobileToggle = new("TextButton", {
      Name = "EvidenceHubToggle",
      BackgroundColor3 = COL.card,
      BorderSizePixel = 0,
      AnchorPoint = Vector2.new(0.5, 0.5),
      Position = UDim2.fromOffset(
        viewport.X - 38,
        viewport.Y - 90
      ),
      Size = UDim2.fromOffset(52, 52),
      Text = "",
      AutoButtonColor = false,
      Active = true,
      ZIndex = 30,
    }, screen)

    corner(mobileToggle, 100)
    stroke(mobileToggle, COL.line, 1.2, 0.08)

    mobileToggleScale = new("UIScale", {
      Scale = math.clamp(
        math.min(viewport.X / 390, viewport.Y / 700), 0.82, 1
      ),
    }, mobileToggle)

    makeLogo(
      mobileToggle,
      30,
      UDim2.fromScale(0.5, 0.5),
      Vector2.new(0.5, 0.5)
    ).ZIndex = 31

    local draggingOrb = false
    local movedOrb = false
    local activeOrbInput
    local orbStartPosition
    local orbStartPointer
    local orbDragThreshold = 8

    local function clampOrbPosition(x, y)
      local scale = mobileToggleScale.Scale
      local halfSize = (52 * scale) / 2

      local minX = halfSize + 8
      local minY = halfSize + 8
      local maxX = math.max(minX, viewport.X - halfSize - 8)
      local maxY = math.max(minY, viewport.Y - halfSize - 8)

      return math.clamp(x, minX, maxX), math.clamp(y, minY, maxY)
    end

    local function finishOrbDrag()
      if not draggingOrb then return end

      draggingOrb = false
      activeOrbInput = nil

      if not movedOrb then
        setOpen(not windowOpen)
      end

      orbStartPosition = nil
      orbStartPointer = nil
    end

    conns[#conns + 1] = mobileToggle.InputBegan:Connect(function(input)
      local inputType = input.UserInputType
      if inputType ~= Enum.UserInputType.Touch and inputType ~= Enum.UserInputType.MouseButton1 then
        return
      end

      draggingOrb = true
      movedOrb = false
      activeOrbInput = input

      orbStartPosition = Vector2.new(
        mobileToggle.Position.X.Offset,
        mobileToggle.Position.Y.Offset
      )
      orbStartPointer = Vector2.new(
        input.Position.X,
        input.Position.Y
      )
    end)

    conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
      if not draggingOrb or not activeOrbInput then return end
      local isTouchMove = activeOrbInput.UserInputType == Enum.UserInputType.Touch and input == activeOrbInput
      local isMouseMove = activeOrbInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement

      if not isTouchMove and not isMouseMove then return end
      local pointer = Vector2.new( input.Position.X, input.Position.Y )

      local delta = pointer - orbStartPointer
      if delta.Magnitude > orbDragThreshold then movedOrb = true end

      if movedOrb then
        local x, y = clampOrbPosition(
          orbStartPosition.X + delta.X,
          orbStartPosition.Y + delta.Y
        )
        mobileToggle.Position = UDim2.fromOffset(x, y)
      end
    end)

    conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
      if not draggingOrb or not activeOrbInput then return end
      local isTouchEnd = activeOrbInput.UserInputType == Enum.UserInputType.Touch and input == activeOrbInput
      local isMouseEnd = activeOrbInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1
      if isTouchEnd or isMouseEnd then
        finishOrbDrag()
      end
    end)
  end

  -- header: logo + title with extra spacing from the icon
  makeLogo(root, 24, UDim2.fromOffset(12, 12))

  UI.candidateHint = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "Waiting for evidence",
    TextColor3 = COL.muted,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(44, 10),
    Size = UDim2.new(1, -120, 0, 12),
  }, root)
  UI.candidateLabel = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "No evidence confirmed yet",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(44, 23),
    Size = UDim2.new(1, -120, 0, 16),
  }, root)
  UI.statusLabel = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "SAFE",
    TextColor3 = COL.green,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 17),
    Size = UDim2.fromOffset(70, 14),
  }, root)

  dividerLine(48, root)

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "Evidence",
    TextColor3 = COL.muted,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(12, 54),
    Size = UDim2.fromOffset(80, 12),
  }, root)
  UI.evidenceCount = new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "0 / 7",
    TextColor3 = accent,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Right,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 54),
    Size = UDim2.fromOffset(50, 12),
  }, root)

  local evidenceList = new("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(12, 70),
    Size = UDim2.new(1, -24, 0, 168),
  }, root)
  new("UIListLayout", {
    Padding = UDim.new(0, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
  }, evidenceList)

  UI.evidenceRows = {}
  for index, evidenceName in ipairs(EVIDENCE) do
    local row = new("Frame", {
      BackgroundTransparency = 1,
      Size = UDim2.new(1, 0, 0, 24),
      LayoutOrder = index,
    }, evidenceList)

    local title = new("TextLabel", {
      BackgroundTransparency = 1,
      Text = SHORT[evidenceName],
      TextColor3 = COL.muted,
      Font = Enum.Font.Gotham,
      TextSize = 12,
      TextXAlignment = Enum.TextXAlignment.Left,
      TextTruncate = Enum.TextTruncate.AtEnd,
      Position = UDim2.fromOffset(0, 0),
      Size = UDim2.new(0.5, -4, 1, 0),
    }, row)

    local detail = new("TextLabel", {
      BackgroundTransparency = 1,
      Text = "",
      TextColor3 = COL.muted,
      TextSize = 9,
      TextXAlignment = Enum.TextXAlignment.Right,
      TextTruncate = Enum.TextTruncate.AtEnd,
      AnchorPoint = Vector2.new(1, 0.5),
      Position = UDim2.new(1, -22, 0.5, 0),
      Size = UDim2.new(0.5, -18, 0, 12),
    }, row)

    local checkBox = new("Frame", {
      BackgroundColor3 = COL.card,
      BorderSizePixel = 0,
      AnchorPoint = Vector2.new(1, 0.5),
      Position = UDim2.new(1, 0, 0.5, 0),
      Size = UDim2.fromOffset(14, 14),
    }, row)
    corner(checkBox, 4)
    local checkStroke = stroke(checkBox, COL.line, 1, 0)
    local checkIcon = makeIcon(checkBox, "check", 10, COL.dark,
      UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
    checkIcon.Visible = false

    UI.evidenceRows[evidenceName] = {
      Title = title,
      Detail = detail,
      CheckBox = checkBox,
      CheckStroke = checkStroke,
      Check = checkIcon,
      Confirmed = false,
    }
  end

  dividerLine(244, root)

  local function footRow(y)
    local row = new("Frame", {
      BackgroundTransparency = 1,
      Position = UDim2.fromOffset(12, y),
      Size = UDim2.new(1, -24, 0, 16),
    }, root)
    new("UIListLayout", {
      FillDirection = Enum.FillDirection.Horizontal,
      Padding = UDim.new(0, 8),
      SortOrder = Enum.SortOrder.LayoutOrder,
    }, row)
    local cells = {}
    for i = 1, 3 do
      cells[i] = new("TextLabel", {
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = COL.text,
        TextSize = 10,
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.new(1 / 3, -6, 1, 0),
        LayoutOrder = i,
      }, row)
    end
    return cells
  end

  UI.row1 = footRow(252)
  UI.row2 = footRow(270)

  -- drag
  local dragHandle = new("Frame", {
    Name = "DragHandle",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
    Position = UDim2.fromScale(0, 0),
    Size = UDim2.fromScale(1, 1),
    ZIndex = 20,
  }, root)

  local dragging = false
  local dragInput, dragStart, dragOrigin = nil, nil, nil

  conns[#conns + 1] = dragHandle.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
      and input.UserInputType ~= Enum.UserInputType.Touch then
      return
    end
    dragging = true
    dragInput = input
    dragStart = Vector2.new(input.Position.X, input.Position.Y)
    dragOrigin = Vector2.new(root.Position.X.Offset, root.Position.Y.Offset)
  end)

  conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
    if not dragging or not dragInput then return end
    local isTouchMove = dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput
    local isMouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
      and input.UserInputType == Enum.UserInputType.MouseMovement
    if not isTouchMove and not isMouseMove then return end
    local current = Vector2.new(input.Position.X, input.Position.Y)
    local delta = current - dragStart
    local x, y = clampHudPosition(dragOrigin.X + delta.X, dragOrigin.Y + delta.Y)
    root.Position = UDim2.fromOffset(x, y)
    hasUserPosition = true
  end)

  conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
    if dragging and dragInput then
      local ended = input == dragInput
        or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
          and input.UserInputType == Enum.UserInputType.MouseButton1)
      if ended then
        dragging = false
        dragInput = nil
        dragStart = nil
        dragOrigin = nil
      end
    end
  end)

  conns[#conns + 1] = UIS.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == CONFIG.TOGGLE_KEY then
      setOpen(not windowOpen)
    end
  end)
end

-- api
function EvidenceHud:Start()
  if not self._alive then return end
  if started then
    if setOpen then setOpen(true) end
    return
  end
  if starting then return end
  starting = true
  ensureMonitor()
  task.spawn(function()
    runLoader()
    buildUI()
    started = true
    starting = false
    setOpen(true)
  end)
end

function EvidenceHud:Stop()
  if setOpen then setOpen(false) end
end

function EvidenceHud:Toggle()
  if windowOpen then
    self:Stop()
  else
    self:Start()
  end
end

function EvidenceHud:GetData()
  ensureMonitor()
  return Data
end

function EvidenceHud:IsVisible()
  return windowOpen
end

function EvidenceHud:Destroy()
  running = false
  self._alive = false
  for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
  conns = {}
  for _, c in ipairs(emfConns) do pcall(function() c:Disconnect() end) end
  emfConns = {}
  if UI.screen then pcall(function() UI.screen:Destroy() end) end
  local loader = guiParent():FindFirstChild("BlairEvidenceLoader")
  if loader then pcall(function() loader:Destroy() end) end
  UI = {}
  started, starting, windowOpen = false, false, false
  setOpen = nil
  if env.BlairEvidenceHUD == self then env.BlairEvidenceHUD = nil end
end

env.BlairEvidenceHUD = EvidenceHud
return EvidenceHud
