local env = (getgenv and getgenv()) or _G
if type(env.BlairMatchNotice) == "table" and env.BlairMatchNotice._alive then
  env.BlairMatchNotice.Show()
  return env.BlairMatchNotice
end

local Notice = { _alive = true }

local cloneref = cloneref or function(...) return ... end
local function svc(name) return cloneref(game:GetService(name)) end

local Tween      = svc("TweenService")
local CoreGui    = svc("CoreGui")
local RunService = svc("RunService")
local Workspace  = svc("Workspace")

local LOGO   = "rbxassetid://92308401887821"
local accent = Color3.fromRGB(170, 140, 220)

local COL = {
  bg        = Color3.fromRGB(10, 10, 13),
  card      = Color3.fromRGB(22, 22, 27),
  cardHover = Color3.fromRGB(30, 30, 36),
  line      = Color3.fromRGB(42, 42, 52),
  text      = Color3.fromRGB(235, 235, 245),
  body      = Color3.fromRGB(185, 181, 193),
  muted     = Color3.fromRGB(140, 138, 158),
  yellow    = Color3.fromRGB(235, 180, 70),
  amberBg   = Color3.fromRGB(36, 30, 16),
}

local UI_REG  = Font.fromEnum(Enum.Font.Gotham)
local UI_BOLD = Font.fromEnum(Enum.Font.GothamBold)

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

local function new(class, props, parent)
  local object = Instance.new(class)
  for key, value in pairs(props) do object[key] = value end
  if object:IsA("TextLabel") or object:IsA("TextButton") then
    object.FontFace = (props.Font == Enum.Font.GothamBold) and UI_BOLD or UI_REG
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

local W, H = 360, 258
local gui, root, rootScale = nil, nil, nil
local visible, closing = false, false

local function build()
  gui = new("ScreenGui", {
    Name = "BlairMatchNotice",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 1002,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
  })
  protect(gui)
  gui.Parent = guiParent()

  root = new("CanvasGroup", {
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    GroupTransparency = 1,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, 8, 0, 16),
    Size = UDim2.fromOffset(W, H),
  }, gui)
  corner(root, 8)
  stroke(root, COL.line, 1, 0)
  rootScale = new("UIScale", { Scale = 0.94 }, root)

  new("ImageLabel", {
    BackgroundTransparency = 1,
    Image = LOGO,
    Position = UDim2.fromOffset(14, 14),
    Size = UDim2.fromOffset(22, 22),
  }, root)

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "In-Match Execution Required",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(46, 13),
    Size = UDim2.new(1, -130, 0, 16),
  }, root)

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "Script setup  •  Blair investigation tools",
    TextColor3 = COL.muted,
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(46, 31),
    Size = UDim2.new(1, -130, 0, 12),
  }, root)

  local pill = new("Frame", {
    BackgroundColor3 = COL.amberBg,
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 15),
    Size = UDim2.fromOffset(58, 18),
  }, root)
  corner(pill, 5)
  stroke(pill, COL.yellow, 1, 0.6)
  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "NOTICE",
    TextColor3 = COL.yellow,
    Font = Enum.Font.GothamBold,
    TextSize = 8,
    Size = UDim2.fromScale(1, 1),
  }, pill)

  new("Frame", {
    BackgroundColor3 = COL.line,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(14, 54),
    Size = UDim2.new(1, -28, 0, 1),
  }, root)

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "This script reads live match state. Run it after you join an investigation and the map has finished loading — not while you are in the lobby.",
    TextColor3 = COL.text,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Position = UDim2.fromOffset(14, 64),
    Size = UDim2.new(1, -28, 0, 44),
  }, root)

  local bullets = {
    "Evidence sources — zones, prints and ghost instances — only exist inside an active match.",
    "In the lobby there is no map data, so detectors stay idle and every reading returns empty.",
    "Join a round, wait for the map to load, then execute the script again.",
  }
  for i, text in ipairs(bullets) do
    new("TextLabel", {
      BackgroundTransparency = 1,
      RichText = true,
      Text = "<font color='#AA8CDC'>◆</font>  " .. text,
      TextColor3 = COL.body,
      TextSize = 10,
      TextWrapped = true,
      TextXAlignment = Enum.TextXAlignment.Left,
      TextYAlignment = Enum.TextYAlignment.Top,
      Position = UDim2.fromOffset(14, 114 + (i - 1) * 32),
      Size = UDim2.new(1, -28, 0, 28),
    }, root)
  end

  new("Frame", {
    BackgroundColor3 = COL.line,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(14, 212),
    Size = UDim2.new(1, -28, 0, 1),
  }, root)

  new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "State resets automatically between rounds — no mid-match re-execution needed.",
    TextColor3 = COL.muted,
    TextSize = 9,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Position = UDim2.fromOffset(14, 220),
    Size = UDim2.new(1, -124, 0, 24),
  }, root)

  local closeBtn = new("TextButton", {
    BackgroundColor3 = COL.card,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "Close",
    TextColor3 = COL.text,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -14, 1, -14),
    Size = UDim2.fromOffset(84, 26),
  }, root)
  corner(closeBtn, 6)
  local btnStroke = stroke(closeBtn, COL.line, 1, 0)

  closeBtn.MouseEnter:Connect(function()
    tween(closeBtn, 0.14, { BackgroundColor3 = COL.cardHover })
    tween(btnStroke, 0.14, { Color = accent, Transparency = 0.2 })
  end)
  closeBtn.MouseLeave:Connect(function()
    tween(closeBtn, 0.14, { BackgroundColor3 = COL.card })
    tween(btnStroke, 0.14, { Color = COL.line, Transparency = 0 })
  end)
  closeBtn.Activated:Connect(function()
    tween(closeBtn, 0.1, { BackgroundColor3 = accent })
    Notice.Close()
  end)
end

function Notice.Show()
  if visible then
    if rootScale then
      rootScale.Scale = 1.03
      tween(rootScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
    end
    return
  end
  if not gui or not gui.Parent then build() end
  visible = true
  closing = false
  root.GroupTransparency = 1
  root.Position = UDim2.new(1, 8, 0, 16)
  rootScale.Scale = 0.94
  tween(root, 0.28, { GroupTransparency = 0 }, Enum.EasingStyle.Quint)
  tween(root, 0.32, { Position = UDim2.new(1, -16, 0, 16) }, Enum.EasingStyle.Quint)
  tween(rootScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
end

function Notice.Close()
  if not visible or closing then return end
  closing = true
  tween(root, 0.22, { GroupTransparency = 1 }, Enum.EasingStyle.Quint)
  tween(root, 0.22, { Position = UDim2.new(1, 8, 0, 16) }, Enum.EasingStyle.Quart)
  tween(rootScale, 0.22, { Scale = 0.96 }, Enum.EasingStyle.Quart)
  task.delay(0.24, function()
    visible = false
    closing = false
    if gui then
      pcall(function() gui:Destroy() end)
      gui, root, rootScale = nil, nil, nil
    end
  end)
end

function Notice.InMatch()
  local m = Workspace:FindFirstChild("Map")
  return (m and m:FindFirstChild("Zones")) ~= nil
end

function Notice.Destroy()
  Notice.Close()
  Notice._alive = false
  if env.BlairMatchNotice == Notice then env.BlairMatchNotice = nil end
end

env.BlairMatchNotice = Notice

Notice.Show()
return Notice
