local Services = setmetatable({}, {
  __index = function(self, name)
    local ok, service = pcall(function()
      return cloneref(game:GetService(name))
    end)
    if ok then
      rawset(self, name, service)
      return service
    end
  end,
})
local Players = Services.Players
local TweenService = Services.TweenService
local Lighting = Services.Lighting
local RunService = Services.RunService
local UserInputService = Services.UserInputService
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CONFIG = {
  Word = "INFINITYX",
  Subtitle = "VERSION 4.2A",
  Logo = "rbxassetid://92308401887821",
  Messages = { "Preparing environment", "Loading components", "Almost ready" },
  LineDuration = 0.55,
  ExpandDuration = 0.72,
  ProgressDuration = 3.2,
  HoldDuration = 0.35,
  ParticleCount = 60,
  RepelRadius = 145,
  RepelStrength = 720,
}

local C = {
  Background = Color3.fromRGB(14, 13, 24),
  Surface = Color3.fromRGB(28, 25, 42),
  Accent = Color3.fromRGB(183, 155, 255),
  AccentSoft = Color3.fromRGB(139, 111, 204),
  Text = Color3.fromRGB(242, 240, 249),
  Muted = Color3.fromRGB(166, 162, 187),
  Line = Color3.fromRGB(112, 94, 148),
  White = Color3.new(1, 1, 1),
}

local function create(class, props, children)
  local object = Instance.new(class)
  local parent = props.Parent
  props.Parent = nil
  for key, value in pairs(props) do
    object[key] = value
  end
  if children then
    for _, child in ipairs(children) do
      child.Parent = object
    end
  end
  object.Parent = parent
  return object
end

local function corner(parent, radius)
  return create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
  return create("UIStroke", {
    Color = color,
    Thickness = thickness,
    Transparency = transparency,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    Parent = parent,
  })
end

local function animate(object, duration, properties, style, direction)
  local animation = TweenService:Create(object, TweenInfo.new(
    duration,
    style or Enum.EasingStyle.Quart,
    direction or Enum.EasingDirection.Out
  ), properties)
  animation:Play()
  return animation
end

local function textLabel(props)
  props.BackgroundTransparency = 1
  props.BorderSizePixel = 0
  return create("TextLabel", props)
end

local function getParent()
  local ok, result = pcall(function()
    return gethui and gethui()
  end)
  if ok and result then
    return result
  end
  return player:WaitForChild("PlayerGui")
end

local parentGui = getParent()
for _, name in ipairs({ "InfinityXIntro", "InfinityXIntroBlur", "InfinityXIntroCC" }) do
  local old = parentGui:FindFirstChild(name) or Lighting:FindFirstChild(name)
  if old then
    old:Destroy()
  end
end

local blur = create("BlurEffect", { Name = "InfinityXIntroBlur", Size = 0, Parent = Lighting })
local colorCorrection = create("ColorCorrectionEffect", {
  Name = "InfinityXIntroCC",
  Saturation = -0.04,
  Contrast = 0.03,
  TintColor = Color3.fromRGB(244, 240, 255),
  Parent = Lighting,
})
animate(blur, 0.75, { Size = 18 }, Enum.EasingStyle.Quint)

local gui = create("ScreenGui", {
  Name = "InfinityXIntro",
  IgnoreGuiInset = true,
  ResetOnSpawn = false,
  DisplayOrder = 1000,
  ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
  Parent = parentGui,
})

local background = create("Frame", {
  Name = "Background",
  Size = UDim2.fromScale(1, 1),
  BackgroundColor3 = C.Background,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 1,
  Parent = gui,
})

local gridLayer = create("Frame", {
  Name = "ModernGrid",
  Size = UDim2.fromScale(1, 1),
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 2,
  Parent = background,
})
create("UIGradient", {
  Rotation = 90,
  Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.94),
    NumberSequenceKeypoint.new(0.5, 0.78),
    NumberSequenceKeypoint.new(1, 0.94),
  }),
  Parent = gridLayer,
})

for x = 0.1, 0.9, 0.1 do
  create("Frame", {
    Position = UDim2.fromScale(x, 0),
    Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = C.Accent,
    BackgroundTransparency = 0.91,
    BorderSizePixel = 0,
    Parent = gridLayer,
  })
end
for y = 0.12, 0.88, 0.12 do
  create("Frame", {
    Position = UDim2.fromScale(0, y),
    Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = C.Accent,
    BackgroundTransparency = 0.93,
    BorderSizePixel = 0,
    Parent = gridLayer,
  })
end

local bgLines = {}
for _, yScale in ipairs({ 0.24, 0.76 }) do
  local bar = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, yScale),
    Size = UDim2.new(0, 0, 0, 1),
    BackgroundColor3 = C.Accent,
    BackgroundTransparency = 0.84,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = background,
  })
  create("UIGradient", {
    Transparency = NumberSequence.new({
      NumberSequenceKeypoint.new(0, 1),
      NumberSequenceKeypoint.new(0.5, 0.25),
      NumberSequenceKeypoint.new(1, 1),
    }),
    Parent = bar,
  })
  table.insert(bgLines, bar)
end

-- Rastreamento de ponteiros (mouse + toques no mobile)
local activeTouches = {}
local touchBeganConn = UserInputService.TouchStarted:Connect(function(input)
  activeTouches[input] = Vector2.new(input.Position.X, input.Position.Y)
end)
local touchMovedConn = UserInputService.TouchMoved:Connect(function(input)
  activeTouches[input] = Vector2.new(input.Position.X, input.Position.Y)
end)
local touchEndedConn = UserInputService.TouchEnded:Connect(function(input)
  activeTouches[input] = nil
end)

local function getPointerPositions()
  local pointers = {}
  local hasTouch = false
  for _, pos in pairs(activeTouches) do
    hasTouch = true
    table.insert(pointers, pos)
  end
  if not hasTouch then
    local mouseLoc = UserInputService:GetMouseLocation()
    table.insert(pointers, Vector2.new(mouseLoc.X, mouseLoc.Y))
  end
  return pointers
end

local active = true
local interactiveItems = {}

local function getViewport()
  return camera and camera.ViewportSize or Vector2.new(800, 600)
end

-- Partículas flutuantes visíveis e interativas com mouse/toque
local function makeParticle()
  local vp = getViewport()
  local streak = math.random() < 0.2
  local width = streak and math.random(22, 54) or math.random(3, 5)
  local height = streak and 1.5 or width
  local baseX = math.random(4, 96) / 100 * vp.X
  local baseY = math.random(6, 94) / 100 * vp.Y
  local visibleAlpha = streak and 0.45 or 0.28

  local particle = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(baseX, baseY),
    Size = UDim2.fromOffset(width, height),
    Rotation = streak and math.random(-20, 20) or 0,
    BackgroundColor3 = math.random() < 0.72 and C.Accent or C.Text,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = background,
  })
  if not streak then
    corner(particle, width)
  else
    create("UIGradient", {
      Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.2),
        NumberSequenceKeypoint.new(1, 1),
      }),
      Parent = particle,
    })
  end

  local item = {
    x = baseX,
    y = baseY,
    baseX = baseX,
    baseY = baseY,
    vx = 0,
    vy = 0,
    driftAngle = math.random() * math.pi * 2,
    driftSpeed = math.random(8, 16),
    gui = particle,
  }
  table.insert(interactiveItems, item)

  animate(particle, 0.65, { BackgroundTransparency = 1 - visibleAlpha }, Enum.EasingStyle.Sine)

  task.spawn(function()
    task.wait(math.random() * 1.5)
    while active and particle.Parent do
      local v = getViewport()
      item.baseX = math.random(5, 95) / 100 * v.X
      item.baseY = math.random(8, 92) / 100 * v.Y
      task.wait(math.random(35, 65) / 10)
    end
  end)

  return particle
end

for _ = 1, CONFIG.ParticleCount do
  makeParticle()
end

-- Estrelas caindo interativas
local function spawnShootingStar()
  if not active or not background.Parent then
    return
  end
  local vp = getViewport()
  local startX = math.random(10, 88) / 100 * vp.X
  local startY = math.random(-30, 25) / 100 * vp.Y
  local angle = math.rad(math.random(30, 52))
  local speed = math.random(540, 780)
  local vx = math.cos(angle) * speed
  local vy = math.sin(angle) * speed

  local starHolder = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(startX, startY),
    Size = UDim2.fromOffset(96, 14),
    Rotation = math.deg(angle),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = background,
  })

  local tail = create("Frame", {
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.fromScale(0, 0.5),
    Size = UDim2.new(0.85, 0, 0, 2),
    BackgroundColor3 = C.Accent,
    BackgroundTransparency = 0.2,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = starHolder,
  })
  corner(tail, 2)
  create("UIGradient", {
    Transparency = NumberSequence.new({
      NumberSequenceKeypoint.new(0, 1),
      NumberSequenceKeypoint.new(0.75, 0.25),
      NumberSequenceKeypoint.new(1, 0),
    }),
    Parent = tail,
  })

  local head = create("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.88, 0, 0.5, 0),
    Size = UDim2.fromOffset(5, 5),
    BackgroundColor3 = C.White,
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
    ZIndex = 5,
    Parent = starHolder,
  })
  corner(head, 999)

  local starItem = {
    x = startX,
    y = startY,
    vx = vx,
    vy = vy,
    isStar = true,
    gui = starHolder,
    tail = tail,
    head = head,
  }
  table.insert(interactiveItems, starItem)

  task.delay(1.3, function()
    if starHolder.Parent then
      animate(tail, 0.25, { BackgroundTransparency = 1 })
      animate(head, 0.25, { BackgroundTransparency = 1 })
      task.wait(0.28)
      if starHolder.Parent then
        starHolder:Destroy()
      end
    end
  end)
end

task.spawn(function()
  task.wait(0.3)
  while active and gui.Parent do
    spawnShootingStar()
    task.wait(math.random(50, 105) / 100)
  end
end)

-- Física de repulsão (mouse e toque)
local physicsConnection
physicsConnection = RunService.RenderStepped:Connect(function(dt)
  if not gui.Parent then
    physicsConnection:Disconnect()
    return
  end
  local clampedDt = math.min(dt, 0.05)
  local pointers = getPointerPositions()
  local now = os.clock()

  for i = #interactiveItems, 1, -1 do
    local item = interactiveItems[i]
    if not item.gui or not item.gui.Parent then
      table.remove(interactiveItems, i)
    else
      if item.isStar then
        item.x += item.vx * clampedDt
        item.y += item.vy * clampedDt
      else
        item.driftAngle += clampedDt * 0.85
        local targetX = item.baseX + math.cos(item.driftAngle + now * 0.45) * item.driftSpeed
        local targetY = item.baseY + math.sin(item.driftAngle * 0.85 + now * 0.45) * item.driftSpeed
        item.vx += (targetX - item.x) * 2.5 * clampedDt
        item.vy += (targetY - item.y) * 2.5 * clampedDt
      end

      for _, p in ipairs(pointers) do
        local dx = item.x - p.X
        local dy = item.y - p.Y
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist > 0.001 and dist < CONFIG.RepelRadius then
          local factor = (1 - dist / CONFIG.RepelRadius)
          local push = factor * factor * CONFIG.RepelStrength
          local nx = dx / dist
          local ny = dy / dist
          item.vx += nx * push * clampedDt * 14
          item.vy += ny * push * clampedDt * 14
        end
      end

      item.x += item.vx * clampedDt
      item.y += item.vy * clampedDt
      local damping = item.isStar and math.exp(-2.4 * clampedDt) or math.exp(-4.6 * clampedDt)
      item.vx *= damping
      item.vy *= damping

      item.gui.Position = UDim2.fromOffset(item.x, item.y)
    end
  end
end)

local frame = create("Frame", {
  Name = "IntroContent",
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = UDim2.fromScale(0.5, 0.5),
  Size = UDim2.fromOffset(0, 3),
  BackgroundColor3 = C.Background,
  BackgroundTransparency = 0.25,
  ClipsDescendants = true,
  BorderSizePixel = 0,
  ZIndex = 5,
  Parent = background,
})
corner(frame, 18)
local frameStroke = stroke(frame, C.Accent, 1.2, 0.2)

local contentScale = create("UIScale", { Scale = 1, Parent = frame })
local function updateScale()
  local viewport = getViewport()
  local fitX = (viewport.X * 0.9) / 560
  local fitY = (viewport.Y * 0.72) / 280
  local minScale = viewport.X < 640 and 0.46 or 0.62
  contentScale.Scale = math.clamp(math.min(fitX, fitY, 1.05), minScale, 1.05)
end
updateScale()

local scaleConnection
if camera then
  scaleConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local inner = create("Frame", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = UDim2.fromScale(0.5, 0.5),
  Size = UDim2.fromOffset(560, 280),
  BackgroundTransparency = 1,
  ZIndex = 6,
  Parent = frame,
})
create("UIPadding", {
  PaddingLeft = UDim.new(0, 18),
  PaddingRight = UDim.new(0, 18),
  PaddingTop = UDim.new(0, 10),
  PaddingBottom = UDim.new(0, 10),
  Parent = inner,
})

local topLabel = textLabel({
  Position = UDim2.fromOffset(2, 6),
  Size = UDim2.new(1, 0, 0, 15),
  Font = Enum.Font.GothamMedium,
  Text = "INDEPENDENT SOFTWARE  /  ROBLOX",
  TextSize = 10,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 7,
  Parent = inner,
})

local logoCenter = UDim2.fromOffset(56, 98)

local logoSphere = create("Frame", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = logoCenter,
  Size = UDim2.fromOffset(96, 96),
  BackgroundColor3 = C.AccentSoft,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 7,
  Parent = inner,
})
corner(logoSphere, 999)
local sphereStroke = stroke(logoSphere, C.Accent, 1.35, 1)

local logoPulseRing = create("Frame", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = logoCenter,
  Size = UDim2.fromOffset(96, 96),
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 7,
  Parent = inner,
})
corner(logoPulseRing, 999)
local pulseStroke = stroke(logoPulseRing, C.Accent, 1.4, 1)

local logoOrbit = create("Frame", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = logoCenter,
  Size = UDim2.fromOffset(106, 106),
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 8,
  Parent = inner,
})
corner(logoOrbit, 999)
local orbitStroke = stroke(logoOrbit, C.Accent, 1.15, 1)
create("UIGradient", {
  Rotation = 0,
  Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.1),
    NumberSequenceKeypoint.new(0.45, 0.85),
    NumberSequenceKeypoint.new(1, 0.1),
  }),
  Parent = orbitStroke,
})

local logoImage = create("ImageLabel", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = logoCenter,
  Size = UDim2.fromOffset(72, 72),
  BackgroundTransparency = 1,
  Image = CONFIG.Logo,
  ImageTransparency = 1,
  ImageColor3 = C.White,
  ScaleType = Enum.ScaleType.Fit,
  ZIndex = 9,
  Parent = inner,
})
local logoScale = create("UIScale", { Scale = 0.72, Parent = logoImage })

local verticalLine = create("Frame", {
  Position = UDim2.fromOffset(137, 51),
  Size = UDim2.fromOffset(1, 94),
  BackgroundColor3 = C.Line,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 8,
  Parent = inner,
})

local eyebrow = textLabel({
  Position = UDim2.fromOffset(162, 44),
  Size = UDim2.new(1, -162, 0, 18),
  Font = Enum.Font.GothamMedium,
  Text = "INFINITYX  /  CLIENT",
  TextSize = 11,
  TextColor3 = C.Accent,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local word = textLabel({
  Position = UDim2.fromOffset(158, 62),
  Size = UDim2.new(1, -158, 0, 54),
  Font = Enum.Font.GothamBold,
  Text = CONFIG.Word,
  TextSize = 43,
  TextColor3 = C.Text,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})
create("UIGradient", {
  Rotation = 0,
  Color = ColorSequence.new(Color3.fromRGB(252, 250, 255), Color3.fromRGB(190, 176, 224)),
  Parent = word,
})

local subtitle = textLabel({
  Position = UDim2.fromOffset(161, 112),
  Size = UDim2.new(1, -161, 0, 20),
  Font = Enum.Font.Gotham,
  Text = CONFIG.Subtitle .. "   •   STABLE RELEASE",
  TextSize = 11,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local divider = create("Frame", {
  Position = UDim2.fromOffset(0, 181),
  Size = UDim2.new(1, 0, 0, 1),
  BackgroundColor3 = C.Line,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 7,
  Parent = inner,
})

local status = textLabel({
  Position = UDim2.fromOffset(0, 199),
  Size = UDim2.new(1, -100, 0, 18),
  Font = Enum.Font.Gotham,
  Text = CONFIG.Messages[1],
  TextSize = 11,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local percent = textLabel({
  AnchorPoint = Vector2.new(1, 0),
  Position = UDim2.new(1, 0, 0, 199),
  Size = UDim2.fromOffset(70, 18),
  Font = Enum.Font.GothamMedium,
  Text = "0%",
  TextSize = 11,
  TextColor3 = C.Text,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Right,
  ZIndex = 8,
  Parent = inner,
})

local track = create("Frame", {
  Position = UDim2.fromOffset(0, 226),
  Size = UDim2.new(1, 0, 0, 4),
  BackgroundColor3 = Color3.fromRGB(37, 35, 47),
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 8,
  Parent = inner,
})
corner(track, 2)

local fill = create("Frame", {
  AnchorPoint = Vector2.new(0, 0.5),
  Position = UDim2.new(0, 0, 0.5, 0),
  Size = UDim2.new(0, 0, 1, 0),
  BackgroundColor3 = C.Accent,
  BorderSizePixel = 0,
  ZIndex = 9,
  Parent = track,
})
corner(fill, 2)
create("UIGradient", {
  Color = ColorSequence.new(Color3.fromRGB(210, 194, 255), C.AccentSoft),
  Parent = fill,
})

local tipDot = create("Frame", {
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = UDim2.new(0, 0, 0.5, 0),
  Size = UDim2.fromOffset(10, 10),
  BackgroundColor3 = C.White,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 10,
  Parent = track,
})
corner(tipDot, 999)
local tipStroke = stroke(tipDot, C.Accent, 2, 1)

local footer = textLabel({
  Position = UDim2.fromOffset(0, 248),
  Size = UDim2.new(1, 0, 0, 16),
  Font = Enum.Font.Gotham,
  Text = "INITIALIZING  •  PLEASE WAIT",
  TextSize = 9,
  TextColor3 = Color3.fromRGB(128, 123, 151),
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

animate(background, 0.5, { BackgroundTransparency = 0.88 }, Enum.EasingStyle.Quad)
for _, bar in ipairs(bgLines) do
  animate(bar, 0.75, { Size = UDim2.new(0.58, 0, 0, 1) }, Enum.EasingStyle.Quint)
end

local lineTween = animate(frame, CONFIG.LineDuration, {
  Size = UDim2.fromOffset(560, 3),
}, Enum.EasingStyle.Quint)
lineTween.Completed:Wait()

local expandTween = animate(frame, CONFIG.ExpandDuration, {
  Size = UDim2.fromOffset(560, 280),
  BackgroundTransparency = 0.22,
}, Enum.EasingStyle.Quint)
animate(frameStroke, CONFIG.ExpandDuration, {
  Color = C.Line,
  Transparency = 0.35,
}, Enum.EasingStyle.Quint)
expandTween.Completed:Wait()
frame.ClipsDescendants = false

animate(topLabel, 0.45, { TextTransparency = 0 })
animate(logoSphere, 0.7, { BackgroundTransparency = 0.84 }, Enum.EasingStyle.Sine)
animate(sphereStroke, 0.75, { Transparency = 0.25 }, Enum.EasingStyle.Quart)
animate(orbitStroke, 0.8, { Transparency = 0.35 }, Enum.EasingStyle.Quart)
animate(logoImage, 0.7, { ImageTransparency = 0 }, Enum.EasingStyle.Quart)
animate(logoScale, 0.75, { Scale = 1 }, Enum.EasingStyle.Back)
animate(verticalLine, 0.55, { BackgroundTransparency = 0.35 })

task.spawn(function()
  while active and logoPulseRing.Parent do
    logoPulseRing.Size = UDim2.fromOffset(96, 96)
    pulseStroke.Transparency = 0.35
    local wave = animate(logoPulseRing, 1.45, {
      Size = UDim2.fromOffset(146, 146),
    }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    animate(pulseStroke, 1.45, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    wave.Completed:Wait()
    task.wait(0.2)
  end
end)

local orbitConnection
orbitConnection = RunService.RenderStepped:Connect(function(dt)
  if not active or not logoOrbit.Parent then
    if orbitConnection then
      orbitConnection:Disconnect()
    end
    return
  end
  logoOrbit.Rotation = (logoOrbit.Rotation + dt * 42) % 360
end)

task.wait(0.14)
animate(eyebrow, 0.5, { TextTransparency = 0 })
animate(word, 0.65, { TextTransparency = 0, Position = UDim2.fromOffset(158, 62) }, Enum.EasingStyle.Quart)
animate(subtitle, 0.65, { TextTransparency = 0 })

task.wait(0.32)
animate(divider, 0.5, { BackgroundTransparency = 0.55 })
animate(status, 0.35, { TextTransparency = 0 })
animate(percent, 0.35, { TextTransparency = 0 })
animate(track, 0.4, { BackgroundTransparency = 0 })
animate(tipDot, 0.35, { BackgroundTransparency = 0 })
animate(tipStroke, 0.35, { Transparency = 0.1 })
animate(footer, 0.4, { TextTransparency = 0 })

-- Parâmetros aleatórios suaves (sem teleporte entre trechos)
local phase1 = math.random() * math.pi * 2
local phase2 = math.random() * math.pi * 2
local waveAmp = math.random(32, 48) / 1000
local freq1 = math.random(13, 18)
local freq2 = math.random(7, 11)

-- Integra uma taxa suave que oscila de forma irregular no começo/meio
-- e se aproxima de 1.0 sem oscilações perto do final (t -> 1)
local smoothAlpha = 0
local lastClock = os.clock()

local function getSmoothStepRate(t)
  -- Vai a 0 suavemente entre t = 0.78 e t = 0.96 para eliminar degraus no final
  local fadeOut = 1 - math.clamp((t - 0.78) / 0.18, 0, 1)
  local smoothFade = fadeOut * fadeOut * (3 - 2 * fadeOut)
  local wave = math.sin(t * freq1 + phase1) * 0.65 + math.sin(t * freq2 + phase2) * 0.35
  return math.max(0.28, 1 + wave * waveAmp * 18 * smoothFade)
end

local progressStart = lastClock
local messageIndex = 1
local lastMessage = 0
local progressConnection
progressConnection = RunService.RenderStepped:Connect(function()
  if not gui.Parent then
    progressConnection:Disconnect()
    return
  end
  local now = os.clock()
  local dt = math.min(now - lastClock, 0.05)
  lastClock = now

  local elapsed = now - progressStart
  local rawAlpha = math.clamp(elapsed / CONFIG.ProgressDuration, 0, 1)
  local remainingTime = math.max(CONFIG.ProgressDuration - elapsed, 0.0001)

  if rawAlpha >= 1 then
    smoothAlpha = 1
  else
    local rate = getSmoothStepRate(rawAlpha)
    local stepDelta = (dt / CONFIG.ProgressDuration) * rate
    smoothAlpha = math.min(1, smoothAlpha + stepDelta)
    -- Garante que nunca atrase além do tempo restante para chegar a 1.0 suavemente
    local minNeeded = (1 - smoothAlpha) * (dt / remainingTime)
    if stepDelta < minNeeded then
      smoothAlpha = math.min(1, smoothAlpha + minNeeded)
    end
  end

  fill.Position = UDim2.new(0, 0, 0.5, 0)
  fill.Size = UDim2.new(smoothAlpha, 0, 1, 0)
  tipDot.Position = UDim2.new(smoothAlpha, 0, 0.5, 0)
  tipDot.Size = UDim2.fromOffset(10, 10)

  percent.Text = tostring(math.floor(smoothAlpha * 100 + 0.5)) .. "%"
  local nextIndex = math.min(#CONFIG.Messages, math.floor(smoothAlpha * #CONFIG.Messages) + 1)
  if nextIndex ~= messageIndex and now - lastMessage > 0.25 then
    messageIndex = nextIndex
    lastMessage = now
    animate(status, 0.12, { TextTransparency = 1 })
    task.delay(0.13, function()
      if status.Parent then
        status.Text = CONFIG.Messages[messageIndex]
        animate(status, 0.2, { TextTransparency = 0 })
      end
    end)
  end
end)

task.wait(CONFIG.ProgressDuration + CONFIG.HoldDuration)
if progressConnection then
  progressConnection:Disconnect()
end
if orbitConnection then
  orbitConnection:Disconnect()
end

active = false

animate(frame, 0.45, { Position = UDim2.new(0.5, 0, 0.48, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
animate(frameStroke, 0.35, { Transparency = 1 })
animate(sphereStroke, 0.35, { Transparency = 1 })
animate(pulseStroke, 0.35, { Transparency = 1 })
animate(orbitStroke, 0.35, { Transparency = 1 })
animate(tipStroke, 0.3, { Transparency = 1 })
animate(tipDot, 0.3, { BackgroundTransparency = 1 })
for _, object in ipairs({ topLabel, eyebrow, word, subtitle, status, percent, footer }) do
  animate(object, 0.35, { TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
for _, object in ipairs({ frame, logoSphere, logoPulseRing, logoOrbit, verticalLine, divider, track, fill }) do
  if object:IsA("Frame") then
    animate(object, 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  end
end
for _, bar in ipairs(bgLines) do
  animate(bar, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
for _, line in ipairs(gridLayer:GetChildren()) do
  if line:IsA("Frame") then
    animate(line, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  end
end
for _, item in ipairs(interactiveItems) do
  if item.gui and item.gui.Parent then
    if item.isStar then
      animate(item.tail, 0.3, { BackgroundTransparency = 1 })
      animate(item.head, 0.3, { BackgroundTransparency = 1 })
    else
      animate(item.gui, 0.3, { BackgroundTransparency = 1 })
    end
  end
end
animate(logoImage, 0.35, { ImageTransparency = 1 })
animate(blur, 0.55, { Size = 0 }, Enum.EasingStyle.Quad)
animate(colorCorrection, 0.55, { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }, Enum.EasingStyle.Quad)
animate(background, 0.55, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)

task.wait(0.6)
if physicsConnection then
  physicsConnection:Disconnect()
end
if touchBeganConn then
  touchBeganConn:Disconnect()
end
if touchMovedConn then
  touchMovedConn:Disconnect()
end
if touchEndedConn then
  touchEndedConn:Disconnect()
end
if scaleConnection then
  scaleConnection:Disconnect()
end
if blur.Parent then
  blur:Destroy()
end
if colorCorrection.Parent then
  colorCorrection:Destroy()
end
if gui.Parent then
  gui:Destroy()
end
