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
  bg        = Color3.fromRGB(9, 9, 11),
  card      = Color3.fromRGB(20, 20, 24),
  cardHover = Color3.fromRGB(30, 30, 36),
  line      = Color3.fromRGB(45, 45, 55),
  text      = Color3.fromRGB(235, 235, 255),
  body      = Color3.fromRGB(185, 181, 200),
  muted     = Color3.fromRGB(145, 142, 165),
  dark      = Color3.fromRGB(5, 5, 8),
  yellow    = Color3.fromRGB(235, 180, 70),
  amberBg   = Color3.fromRGB(36, 30, 16),
}

local UI_REG  = Font.fromEnum(Enum.Font.Code)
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
    object.AutoLocalize = false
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

local W, H = 380, 316
local gui, root, rootScale = nil, nil, nil
local sections = {}
local visible, closing = false, false

local function build()
  table.clear(sections)
  local function reg(obj) sections[#sections + 1] = { obj, obj.Position }; return obj end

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
  corner(root, 10)
  stroke(root, COL.line, 1, 0)
  rootScale = new("UIScale", { Scale = 0.94 }, root)

  --// Linha de destaque no topo
  local topLine = new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), ZIndex = 5 }, root)
  new("UIGradient", {
    Transparency = NumberSequence.new({
      NumberSequenceKeypoint.new(0, 1),
      NumberSequenceKeypoint.new(0.5, 0),
      NumberSequenceKeypoint.new(1, 1),
    }),
  }, topLine)

  --// Header: logo em chip + título + pílula
  local header = reg(new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 56) }, root))

  local chip = new("Frame", {
    BackgroundColor3 = accent, BackgroundTransparency = 0.85, BorderSizePixel = 0,
    Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(30, 30),
  }, header)
  corner(chip, 8)
  stroke(chip, accent, 1, 0.6)
  new("ImageLabel", {
    BackgroundTransparency = 1, Image = LOGO, AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20),
  }, chip)

  new("TextLabel", {
    BackgroundTransparency = 1, Text = "In-Match Execution Required", TextColor3 = COL.text,
    Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(56, 12), Size = UDim2.new(1, -150, 0, 18),
  }, header)
  new("TextLabel", {
    BackgroundTransparency = 1, Text = "Script setup  •  Blair investigation tools", TextColor3 = COL.muted,
    TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(56, 31), Size = UDim2.new(1, -150, 0, 14),
  }, header)

  local pill = new("Frame", {
    BackgroundColor3 = COL.amberBg, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -16, 0, 17), Size = UDim2.fromOffset(70, 22),
  }, header)
  corner(pill, 6)
  stroke(pill, COL.yellow, 1, 0.6)
  local dot = new("Frame", { BackgroundColor3 = COL.yellow, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(6, 6) }, pill)
  corner(dot, 3)
  Tween:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.7 }):Play()
  new("TextLabel", {
    BackgroundTransparency = 1, Text = "NOTICE", TextColor3 = COL.yellow, Font = Enum.Font.GothamBold,
    TextSize = 10, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -22, 1, 0),
  }, pill)

  new("Frame", { BackgroundColor3 = COL.line, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 56), Size = UDim2.new(1, -32, 0, 1) }, root)

  --// Descrição
  reg(new("TextLabel", {
    BackgroundTransparency = 1,
    Text = "This script reads live match state. Run it after you join an investigation, not while you are in the lobby.",
    TextColor3 = COL.text, TextSize = 12, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 46),
  }, root))

  --// Passos numerados em cards
  local steps = {
    "Join an investigation and wait for the map to finish loading.",
    "Evidence sources (zones, prints, ghost) only exist inside a match.",
    "Execute the script again. State resets between rounds.",
  }
  for i, text in ipairs(steps) do
    local card = reg(new("Frame", {
      BackgroundColor3 = COL.card, BorderSizePixel = 0,
      Position = UDim2.fromOffset(16, 120 + (i - 1) * 46), Size = UDim2.new(1, -32, 0, 40),
    }, root))
    corner(card, 8)
    stroke(card, COL.line, 1, 0)

    local badge = new("Frame", {
      BackgroundColor3 = accent, BackgroundTransparency = 0.85, BorderSizePixel = 0,
      AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(22, 22),
    }, card)
    corner(badge, 6)
    new("TextLabel", {
      BackgroundTransparency = 1, Text = tostring(i), TextColor3 = accent, Font = Enum.Font.GothamBold,
      TextSize = 12, Size = UDim2.fromScale(1, 1),
    }, badge)

    new("TextLabel", {
      BackgroundTransparency = 1, Text = text, TextColor3 = COL.body, TextSize = 11, TextWrapped = true,
      TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
      Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -48, 1, 0),
    }, card)
  end

  --// Rodapé
  new("Frame", { BackgroundColor3 = COL.line, BackgroundTransparency = 0.5, BorderSizePixel = 0, Position = UDim2.fromOffset(16, 264), Size = UDim2.new(1, -32, 0, 1) }, root)
  reg(new("TextLabel", {
    BackgroundTransparency = 1, Text = "No re-execution needed mid-match.", TextColor3 = COL.muted, TextSize = 10,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    Position = UDim2.fromOffset(16, 274), Size = UDim2.new(1, -140, 0, 28),
  }, root))

  --// Botão Close
  local closeBtn = new("TextButton", {
    BackgroundColor3 = accent, BorderSizePixel = 0, AutoButtonColor = false,
    Text = "Close", TextColor3 = COL.dark, Font = Enum.Font.GothamBold, TextSize = 12,
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -14), Size = UDim2.fromOffset(96, 28),
  }, root)
  corner(closeBtn, 7)
  local btnStroke = stroke(closeBtn, accent, 1, 0.5)
  local btnScale = new("UIScale", {}, closeBtn)
  local hoverColor = accent:Lerp(Color3.new(1, 1, 1), 0.18)

  local function release()
    tween(btnScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
  end
  closeBtn.MouseEnter:Connect(function()
    tween(closeBtn, 0.15, { BackgroundColor3 = hoverColor })
    tween(btnStroke, 0.15, { Transparency = 0 })
  end)
  closeBtn.MouseLeave:Connect(function()
    tween(closeBtn, 0.15, { BackgroundColor3 = accent })
    tween(btnStroke, 0.15, { Transparency = 0.5 })
    release()
  end)
  closeBtn.MouseButton1Down:Connect(function()
    tween(btnScale, 0.08, { Scale = 0.95 }, Enum.EasingStyle.Quad)
  end)
  closeBtn.MouseButton1Up:Connect(release)
  closeBtn.Activated:Connect(function()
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
  for i, s in ipairs(sections) do
    s[1].Position = s[2] + UDim2.fromOffset(0, 10)
    task.delay(0.05 * i, function()
      if visible and s[1].Parent then
        tween(s[1], 0.45, { Position = s[2] }, Enum.EasingStyle.Quint)
      end
    end)
  end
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
