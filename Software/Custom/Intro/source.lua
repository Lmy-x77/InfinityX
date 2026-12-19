local Services = setmetatable({}, {
  __index = function(self, name)
    local ok, service = pcall(function()
      local result = game:GetService(name)
      if typeof(cloneref) == "function" then
        result = cloneref(result)
      end
      return result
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
  Eyebrow = "WELCOME TO",
  Subtitle = "VERSION 4.2A  •  STABLE RELEASE",
  Description = "Your experience is ready. Explore the hub and enjoy your session.",
  Footer = "INDEPENDENT SOFTWARE  /  ROBLOX",
  Logo = "rbxassetid://92308401887821",
  ParticleCount = 60,
  RepelRadius = 145,
  RepelStrength = 720,
  IntroLineDuration = 0.55,
  IntroExpandDuration = 0.72,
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
  return create("UICorner", {
    CornerRadius = UDim.new(0, radius),
    Parent = parent,
  })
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
  local tween = TweenService:Create(object, TweenInfo.new(
    duration,
    style or Enum.EasingStyle.Quart,
    direction or Enum.EasingDirection.Out
  ), properties)
  tween:Play()
  return tween
end

local function textLabel(props)
  props.BackgroundTransparency = 1
  props.BorderSizePixel = 0
  return create("TextLabel", props)
end

local function getParent()
  local ok, result = pcall(function()
    if typeof(gethui) == "function" then
      return gethui()
    end
  end)

  if ok and result then
    return result
  end

  return player:WaitForChild("PlayerGui")
end

local parentGui = getParent()
for _, name in ipairs({ "InfinityXWelcome", "InfinityXWelcomeBlur", "InfinityXWelcomeCC" }) do
  local old = parentGui:FindFirstChild(name) or Lighting:FindFirstChild(name)
  if old then
    old:Destroy()
  end
end

local blur = create("BlurEffect", {
  Name = "InfinityXWelcomeBlur",
  Size = 0,
  Parent = Lighting,
})

local colorCorrection = create("ColorCorrectionEffect", {
  Name = "InfinityXWelcomeCC",
  Saturation = -0.04,
  Contrast = 0.03,
  TintColor = Color3.fromRGB(244, 240, 255),
  Parent = Lighting,
})

animate(blur, 0.75, { Size = 18 }, Enum.EasingStyle.Quint)

local gui = create("ScreenGui", {
  Name = "InfinityXWelcome",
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

-- Tracks active touch points so the ambient particles react on mobile too.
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

  for _, position in pairs(activeTouches) do
    hasTouch = true
    table.insert(pointers, position)
  end

  if not hasTouch and not UserInputService.TouchEnabled then
    local mousePosition = UserInputService:GetMouseLocation()
    table.insert(pointers, Vector2.new(mousePosition.X, mousePosition.Y))
  end

  return pointers
end

local active = true
local closing = false
local interactiveItems = {}

local function getViewport()
  return camera and camera.ViewportSize or Vector2.new(800, 600)
end

local function makeParticle()
  local viewport = getViewport()
  local streak = math.random() < 0.2
  local width = streak and math.random(22, 54) or math.random(3, 5)
  local height = streak and 1.5 or width
  local baseX = math.random(4, 96) / 100 * viewport.X
  local baseY = math.random(6, 94) / 100 * viewport.Y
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
  animate(particle, 0.65, {
    BackgroundTransparency = 1 - visibleAlpha,
  }, Enum.EasingStyle.Sine)

  task.spawn(function()
    task.wait(math.random() * 1.5)
    while active and particle.Parent do
      local currentViewport = getViewport()
      item.baseX = math.random(5, 95) / 100 * currentViewport.X
      item.baseY = math.random(8, 92) / 100 * currentViewport.Y
      task.wait(math.random(35, 65) / 10)
    end
  end)

  return particle
end

for _ = 1, CONFIG.ParticleCount do
  makeParticle()
end

local function spawnShootingStar()
  if not active or not background.Parent then
    return
  end

  local viewport = getViewport()
  local startX = math.random(10, 88) / 100 * viewport.X
  local startY = math.random(-30, 25) / 100 * viewport.Y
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

  table.insert(interactiveItems, {
    x = startX,
    y = startY,
    vx = vx,
    vy = vy,
    isStar = true,
    gui = starHolder,
    tail = tail,
    head = head,
  })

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

local physicsConnection
physicsConnection = RunService.RenderStepped:Connect(function(dt)
  if not gui.Parent then
    physicsConnection:Disconnect()
    return
  end

  local clampedDt = math.min(dt, 0.05)
  local pointers = getPointerPositions()
  local now = os.clock()

  for index = #interactiveItems, 1, -1 do
    local item = interactiveItems[index]

    if not item.gui or not item.gui.Parent then
      table.remove(interactiveItems, index)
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

      for _, pointer in ipairs(pointers) do
        local dx = item.x - pointer.X
        local dy = item.y - pointer.Y
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance > 0.001 and distance < CONFIG.RepelRadius then
          local factor = 1 - distance / CONFIG.RepelRadius
          local push = factor * factor * CONFIG.RepelStrength
          item.vx += (dx / distance) * push * clampedDt * 14
          item.vy += (dy / distance) * push * clampedDt * 14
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
  Name = "WelcomeContent",
  AnchorPoint = Vector2.new(0.5, 0.5),
  Position = UDim2.fromScale(0.5, 0.5),
  Size = UDim2.fromOffset(0, 3),
  BackgroundColor3 = C.Background,
  BackgroundTransparency = 0.22,
  ClipsDescendants = true,
  BorderSizePixel = 0,
  ZIndex = 5,
  Parent = background,
})
corner(frame, 18)
local frameStroke = stroke(frame, C.Accent, 1.2, 0.2)

local contentScale = create("UIScale", {
  Scale = 1,
  Parent = frame,
})

local function updateScale()
  local viewport = getViewport()
  local fitX = (viewport.X * 0.9) / 560
  local fitY = (viewport.Y * 0.72) / 320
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
  Size = UDim2.fromOffset(560, 320),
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
  Position = UDim2.fromOffset(2, 8),
  Size = UDim2.new(1, 0, 0, 15),
  Font = Enum.Font.GothamMedium,
  Text = CONFIG.Footer,
  TextSize = 10,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 7,
  Parent = inner,
})

local logoCenter = UDim2.fromOffset(70, 137)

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
local logoScale = create("UIScale", {
  Scale = 0.72,
  Parent = logoImage,
})

local verticalLine = create("Frame", {
  Position = UDim2.fromOffset(151, 76),
  Size = UDim2.fromOffset(1, 122),
  BackgroundColor3 = C.Line,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 8,
  Parent = inner,
})

local eyebrow = textLabel({
  Position = UDim2.fromOffset(176, 74),
  Size = UDim2.new(1, -176, 0, 18),
  Font = Enum.Font.GothamMedium,
  Text = CONFIG.Eyebrow,
  TextSize = 11,
  TextColor3 = C.Accent,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local word = textLabel({
  Position = UDim2.fromOffset(172, 94),
  Size = UDim2.new(1, -172, 0, 54),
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
  Color = ColorSequence.new(
    Color3.fromRGB(252, 250, 255),
    Color3.fromRGB(190, 176, 224)
  ),
  Parent = word,
})

local subtitle = textLabel({
  Position = UDim2.fromOffset(175, 145),
  Size = UDim2.new(1, -175, 0, 20),
  Font = Enum.Font.Gotham,
  Text = CONFIG.Subtitle,
  TextSize = 10,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local description = textLabel({
  Position = UDim2.fromOffset(175, 174),
  Size = UDim2.new(1, -184, 0, 38),
  Font = Enum.Font.Gotham,
  Text = CONFIG.Description,
  TextSize = 11,
  TextColor3 = C.Muted,
  TextTransparency = 1,
  TextWrapped = true,
  TextXAlignment = Enum.TextXAlignment.Left,
  TextYAlignment = Enum.TextYAlignment.Top,
  ZIndex = 8,
  Parent = inner,
})

local divider = create("Frame", {
  Position = UDim2.fromOffset(0, 222),
  Size = UDim2.new(1, 0, 0, 1),
  BackgroundColor3 = C.Line,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  ZIndex = 7,
  Parent = inner,
})

local footerHint = textLabel({
  Position = UDim2.fromOffset(0, 246),
  Size = UDim2.new(1, -180, 0, 18),
  Font = Enum.Font.Gotham,
  Text = "A BETTER EXPERIENCE STARTS HERE",
  TextSize = 9,
  TextColor3 = Color3.fromRGB(128, 123, 151),
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Left,
  ZIndex = 8,
  Parent = inner,
})

local continueButton = create("TextButton", {
  Name = "GetStartedButton",
  AnchorPoint = Vector2.new(1, 0),
  Position = UDim2.new(1, 0, 0, 240),
  Size = UDim2.fromOffset(164, 42),
  BackgroundColor3 = C.AccentSoft,
  BackgroundTransparency = 1,
  BorderSizePixel = 0,
  AutoButtonColor = false,
  Text = "GET STARTED",
  TextColor3 = C.White,
  TextTransparency = 1,
  TextSize = 10,
  Font = Enum.Font.GothamBold,
  ZIndex = 9,
  Parent = inner,
})
corner(continueButton, 9)
local buttonStroke = stroke(continueButton, C.Accent, 1, 1)

create("UIGradient", {
  Rotation = 0,
  Color = ColorSequence.new(
    Color3.fromRGB(170, 139, 235),
    Color3.fromRGB(112, 84, 177)
  ),
  Parent = continueButton,
})

local buttonScale = create("UIScale", {
  Scale = 0.94,
  Parent = continueButton,
})

local buttonArrow = textLabel({
  AnchorPoint = Vector2.new(1, 0.5),
  Position = UDim2.new(1, -13, 0.5, 0),
  Size = UDim2.fromOffset(15, 18),
  Font = Enum.Font.GothamBold,
  Text = "›",
  TextSize = 19,
  TextColor3 = C.White,
  TextTransparency = 1,
  TextXAlignment = Enum.TextXAlignment.Center,
  ZIndex = 10,
  Parent = continueButton,
})

local function disconnect(connection)
  if connection then
    connection:Disconnect()
  end
end

local inputConn

local function dismiss()
  if closing then
    return
  end

  closing = true
  active = false
  disconnect(inputConn)
  continueButton.Active = false
  continueButton.AutoButtonColor = false

  disconnect(physicsConnection)
  disconnect(touchBeganConn)
  disconnect(touchMovedConn)
  disconnect(touchEndedConn)
  disconnect(scaleConnection)

  animate(frame, 0.42, {
    Position = UDim2.new(0.5, 0, 0.48, 0),
    BackgroundTransparency = 1,
  }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  animate(frameStroke, 0.35, { Transparency = 1 })
  animate(sphereStroke, 0.35, { Transparency = 1 })
  animate(pulseStroke, 0.35, { Transparency = 1 })
  animate(orbitStroke, 0.35, { Transparency = 1 })
  animate(buttonStroke, 0.3, { Transparency = 1 })
  animate(logoImage, 0.35, { ImageTransparency = 1 })
  animate(blur, 0.5, { Size = 0 }, Enum.EasingStyle.Quad)
  animate(colorCorrection, 0.5, {
    Saturation = 0,
    Contrast = 0,
    TintColor = Color3.new(1, 1, 1),
  }, Enum.EasingStyle.Quad)
  animate(background, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)

  for _, object in ipairs({
    topLabel,
    eyebrow,
    word,
    subtitle,
    description,
    footerHint,
    continueButton,
    buttonArrow,
  }) do
    local property = object:IsA("TextButton") and "TextTransparency" or "TextTransparency"
    animate(object, 0.32, { [property] = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  end

  animate(continueButton, 0.32, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  animate(divider, 0.32, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  animate(verticalLine, 0.32, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  animate(logoSphere, 0.32, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

  for _, bar in ipairs(bgLines) do
    animate(bar, 0.32, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
  end

  for _, item in ipairs(interactiveItems) do
    if item.gui and item.gui.Parent then
      if item.isStar then
        animate(item.tail, 0.25, { BackgroundTransparency = 1 })
        animate(item.head, 0.25, { BackgroundTransparency = 1 })
      else
        animate(item.gui, 0.25, { BackgroundTransparency = 1 })
      end
    end
  end

  task.wait(0.55)

  if blur.Parent then
    blur:Destroy()
  end
  if colorCorrection.Parent then
    colorCorrection:Destroy()
  end
  if gui.Parent then
    gui:Destroy()
  end
end

continueButton.Activated:Connect(dismiss)
continueButton.MouseEnter:Connect(function()
  if not closing then
    animate(buttonScale, 0.18, { Scale = 1.03 }, Enum.EasingStyle.Quad)
    animate(continueButton, 0.18, { BackgroundColor3 = C.Accent }, Enum.EasingStyle.Quad)
    animate(buttonArrow, 0.18, { Position = UDim2.new(1, -10, 0.5, 0) }, Enum.EasingStyle.Quad)
  end
end)
continueButton.MouseLeave:Connect(function()
  if not closing then
    animate(buttonScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Quad)
    animate(continueButton, 0.18, { BackgroundColor3 = C.AccentSoft }, Enum.EasingStyle.Quad)
    animate(buttonArrow, 0.18, { Position = UDim2.new(1, -13, 0.5, 0) }, Enum.EasingStyle.Quad)
  end
end)

inputConn = UserInputService.InputBegan:Connect(function(input, processed)
  if processed or closing then
    return
  end

  if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.Space then
    dismiss()
  end
end)


-- Intro animation: the panel opens, then the welcome content fades in.
animate(background, 0.5, { BackgroundTransparency = 0.08 }, Enum.EasingStyle.Quad)

for _, bar in ipairs(bgLines) do
  animate(bar, 0.75, {
    Size = UDim2.new(0.58, 0, 0, 1),
  }, Enum.EasingStyle.Quint)
end

local lineTween = animate(frame, CONFIG.IntroLineDuration, {
  Size = UDim2.fromOffset(560, 3),
}, Enum.EasingStyle.Quint)
lineTween.Completed:Wait()

if closing then
  return
end

local expandTween = animate(frame, CONFIG.IntroExpandDuration, {
  Size = UDim2.fromOffset(560, 320),
  BackgroundTransparency = 0.18,
}, Enum.EasingStyle.Quint)
animate(frameStroke, CONFIG.IntroExpandDuration, {
  Color = C.Line,
  Transparency = 0.35,
}, Enum.EasingStyle.Quint)
expandTween.Completed:Wait()
frame.ClipsDescendants = false

if closing then
  return
end

animate(topLabel, 0.45, { TextTransparency = 0 })
animate(logoSphere, 0.7, { BackgroundTransparency = 0.84 }, Enum.EasingStyle.Sine)
animate(sphereStroke, 0.75, { Transparency = 0.25 }, Enum.EasingStyle.Quart)
animate(orbitStroke, 0.8, { Transparency = 0.35 }, Enum.EasingStyle.Quart)
animate(logoImage, 0.7, { ImageTransparency = 0 }, Enum.EasingStyle.Quart)
animate(logoScale, 0.75, { Scale = 1 }, Enum.EasingStyle.Back)
animate(verticalLine, 0.55, { BackgroundTransparency = 0.35 })

-- Gentle logo pulse.
task.spawn(function()
  while active and logoPulseRing.Parent do
    logoPulseRing.Size = UDim2.fromOffset(96, 96)
    pulseStroke.Transparency = 0.35

    local wave = animate(logoPulseRing, 1.45, {
      Size = UDim2.fromOffset(146, 146),
    }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    animate(pulseStroke, 1.45, {
      Transparency = 1,
    }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    wave.Completed:Wait()
    task.wait(0.2)
  end
end)

local orbitConnection
orbitConnection = RunService.RenderStepped:Connect(function(dt)
  if not active or not logoOrbit.Parent then
    disconnect(orbitConnection)
    return
  end

  logoOrbit.Rotation = (logoOrbit.Rotation + dt * 42) % 360
end)

-- If the user closes the intro before this point, do not continue animating it.
task.wait(0.14)
if closing then
  return
end

animate(eyebrow, 0.5, { TextTransparency = 0 })
animate(word, 0.65, {
  TextTransparency = 0,
  Position = UDim2.fromOffset(172, 94),
}, Enum.EasingStyle.Quart)
animate(subtitle, 0.65, { TextTransparency = 0 })

task.wait(0.32)
if closing then
  return
end

animate(divider, 0.5, { BackgroundTransparency = 0.55 })
animate(description, 0.5, { TextTransparency = 0 })
animate(footerHint, 0.45, { TextTransparency = 0 })
animate(continueButton, 0.45, {
  BackgroundTransparency = 0,
  TextTransparency = 0,
}, Enum.EasingStyle.Back)
animate(buttonStroke, 0.45, { Transparency = 0.25 })
animate(buttonArrow, 0.45, { TextTransparency = 0 })
animate(buttonScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
