--[[
	DiserNotify v2.0.0  —  sistema de notificações premium para Roblox (Luau)

	API (100% compatível com a v1.x):
		Notify:Send({ Type, Title, Content, Duration, Position, Theme, Icon, Color,
		              Buttons, Callback, OnClose, Stack, Sound, Volume })
		Notify:Info / :Success / :Warning / :Error (title, content, duration)
		Notify:SetConfig(tbl)  :SetPosition(side)  :SetTheme(name)  :AddTheme(name, tbl)
		Notify:AddType(name, color)  :ClearAll()  :Destroy()
		Notify.Config  (tabela viva)

	Novidades da v2:
		Tipos ......... Info, Success, Warning, Error, Loading, Custom (+ aliases e AddType)
		Opções por notificação:
			Id (atualiza a existente), Value (0..1 barra determinada), Persistent,
			Layout ("Compact" | "Default" | "Large"), Animation / AnimationOut,
			ProgressStyle ("Bar" | "Border" | "Ring" | "None") ou Progress = false,
			IconStyle ("Filled" | "Soft" | "Plain"), IconShape ("Circle" | "Square"),
			IconColor, RichText, Blur (true | número)
		Handle ........ .Dismiss() .Update(tbl) .SetValue(v) .IsAlive()
		Métodos novos . :Loading() :Custom() :Task(opts, fn) :Update(id, tbl) :Dismiss(id)
		               :Get(id) :Count() :SetPreset(name) :SetIcon(type, img)
		               :ListThemes() :ListPresets()
		Animações ..... Slide, Fade, Scale, Pop, Drop, Rise, Focus, None
]]


-- credits: https://diser.me/notify/library/
--[[
MIT License

Copyright (c) 2026 Len

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]


local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local env = (getgenv and getgenv()) or _G

if env.__DiserNotify then
	pcall(function()
		env.__DiserNotify:Destroy()
	end)
end

local Notify = {}
Notify.Version = "2.0.0"
Notify.Icons = {} -- ícones padrão por tipo: Notify:SetIcon("Success", "rbxassetid://...")

--------------------------------------------------------------------------------
-- CONFIGURAÇÃO
--------------------------------------------------------------------------------

local Config = {
	-- posição / layout
	Side = "Left",
	Layout = "Default", -- Compact | Default | Large
	Width = 300,
	MinHeight = 58,
	Spacing = 8,
	OffsetX = 16,
	OffsetY = 16,
	MaxVisible = 6, -- por posição
	NewestOnTop = false,

	-- tempo / comportamento
	Duration = 3,
	PauseOnHover = true,
	Stack = true,
	Queue = false,
	SwipeToDismiss = true,
	RightClickDismiss = true,
	CloseButton = true,
	RichText = false,
	Fan = false,
	FanPeek = 12,
	FanVisible = 3,

	-- animação
	AnimationIn = "Slide", -- Slide | Fade | Scale | Pop | Drop | Rise | Focus | None
	AnimationOut = "Auto", -- "Auto" espelha a de entrada
	AnimationSpeed = 1,
	SlideTime = 0.35,
	EasingStyle = "Auto", -- "Auto" ou nome de Enum.EasingStyle
	StaggerContent = true,
	IconEffects = true,
	HoverEffect = true,

	-- visual
	Theme = "Dark",
	CornerRadius = 10,
	BorderThickness = 2, -- espessura do progresso em "Border" / "Ring"
	IconStyle = "Filled", -- Filled | Soft | Plain
	IconShape = "Circle", -- Circle | Square
	Shadow = true,
	ShadowTransparency = 0.72,
	ShadowSize = 26,
	ShadowOffset = 5,
	BackdropBlur = 0, -- >0 aplica BlurEffect de tela inteira enquanto houver notificação

	-- progresso
	ProgressStyle = "Bar", -- Bar | Border | Ring | None
	ProgressHeight = 3,
	ProgressFill = false, -- false = esvazia, true = enche
	ShowPercent = true,

	-- sons (opcional)
	Sounds = true,
	SoundId = "",
	SoundIds = {}, -- ex.: { Success = "rbxassetid://...", Error = 12345 }
	SoundVolume = 0.5,

	-- fontes
	TitleFont = Enum.Font.GothamSemibold,
	TextFont = Enum.Font.Gotham,

	-- cores (as chaves abaixo também fazem parte dos temas)
	Background = Color3.fromRGB(22, 22, 27),
	BackgroundTransparency = 0,
	StrokeColor = Color3.new(1, 1, 1),
	StrokeTransparency = 0.9,
	GlyphColor = Color3.fromRGB(18, 18, 22),
	TitleColor = Color3.fromRGB(245, 245, 250),
	TextColor = Color3.fromRGB(160, 160, 172),
	Sheen = 0.05, -- brilho do gradiente de vidro (0..1)
	Tint = 0.07, -- intensidade do tom da cor do tipo (0..1)
	Palette = false, -- tabela { Info = Color3, ... } para sobrescrever as cores dos tipos
}

Notify.Config = Config

local Types = {
	Info = Color3.fromRGB(88, 152, 255),
	Success = Color3.fromRGB(74, 200, 130),
	Warning = Color3.fromRGB(240, 176, 64),
	Error = Color3.fromRGB(240, 86, 96),
	Loading = Color3.fromRGB(150, 128, 255),
	Custom = Color3.fromRGB(200, 200, 214),
}

local ALIASES = {
	information = "Info",
	info = "Info",
	warn = "Warning",
	warning = "Warning",
	err = "Error",
	error = "Error",
	ok = "Success",
	success = "Success",
	load = "Loading",
	loading = "Loading",
	custom = "Custom",
}

local THEME_KEYS = {
	"Background",
	"BackgroundTransparency",
	"StrokeColor",
	"StrokeTransparency",
	"GlyphColor",
	"TitleColor",
	"TextColor",
	"Sheen",
	"Tint",
	"Palette",
}

local THEME_KEY_SET = {}
for _, key in ipairs(THEME_KEYS) do
	THEME_KEY_SET[key] = true
end

local Themes = {
	Dark = {
		Background = Color3.fromRGB(22, 22, 27),
		BackgroundTransparency = 0,
		StrokeColor = Color3.new(1, 1, 1),
		StrokeTransparency = 0.9,
		GlyphColor = Color3.fromRGB(18, 18, 22),
		TitleColor = Color3.fromRGB(245, 245, 250),
		TextColor = Color3.fromRGB(160, 160, 172),
		Sheen = 0.05,
		Tint = 0.07,
		Palette = false,
	},
	Light = {
		Background = Color3.fromRGB(250, 250, 252),
		BackgroundTransparency = 0,
		StrokeColor = Color3.new(0, 0, 0),
		StrokeTransparency = 0.88,
		GlyphColor = Color3.new(1, 1, 1),
		TitleColor = Color3.fromRGB(24, 24, 30),
		TextColor = Color3.fromRGB(90, 90, 104),
		Sheen = 0,
		Tint = 0.1,
		Palette = false,
	},
	Glass = {
		Background = Color3.fromRGB(20, 22, 32),
		BackgroundTransparency = 0.3,
		StrokeColor = Color3.new(1, 1, 1),
		StrokeTransparency = 0.78,
		GlyphColor = Color3.fromRGB(16, 18, 24),
		TitleColor = Color3.fromRGB(255, 255, 255),
		TextColor = Color3.fromRGB(190, 195, 210),
		Sheen = 0.14,
		Tint = 0.1,
		Palette = false,
	},
	Midnight = {
		Background = Color3.fromRGB(10, 12, 24),
		BackgroundTransparency = 0,
		StrokeColor = Color3.fromRGB(88, 152, 255),
		StrokeTransparency = 0.75,
		GlyphColor = Color3.fromRGB(14, 16, 28),
		TitleColor = Color3.fromRGB(235, 240, 255),
		TextColor = Color3.fromRGB(130, 140, 170),
		Sheen = 0.05,
		Tint = 0.08,
		Palette = false,
	},
	Neon = {
		Background = Color3.fromRGB(10, 8, 18),
		BackgroundTransparency = 0.05,
		StrokeColor = Color3.fromRGB(255, 90, 210),
		StrokeTransparency = 0.6,
		GlyphColor = Color3.fromRGB(10, 8, 18),
		TitleColor = Color3.fromRGB(255, 245, 255),
		TextColor = Color3.fromRGB(176, 156, 196),
		Sheen = 0.04,
		Tint = 0.14,
		Palette = {
			Info = Color3.fromRGB(0, 200, 255),
			Success = Color3.fromRGB(60, 255, 150),
			Warning = Color3.fromRGB(255, 210, 60),
			Error = Color3.fromRGB(255, 60, 110),
			Loading = Color3.fromRGB(190, 110, 255),
			Custom = Color3.fromRGB(255, 120, 220),
		},
	},
	Mocha = {
		Background = Color3.fromRGB(34, 28, 30),
		BackgroundTransparency = 0,
		StrokeColor = Color3.fromRGB(255, 230, 210),
		StrokeTransparency = 0.9,
		GlyphColor = Color3.fromRGB(34, 28, 30),
		TitleColor = Color3.fromRGB(250, 238, 228),
		TextColor = Color3.fromRGB(176, 160, 150),
		Sheen = 0.06,
		Tint = 0.08,
		Palette = {
			Info = Color3.fromRGB(137, 180, 250),
			Success = Color3.fromRGB(166, 227, 161),
			Warning = Color3.fromRGB(249, 226, 175),
			Error = Color3.fromRGB(243, 139, 168),
			Loading = Color3.fromRGB(203, 166, 247),
			Custom = Color3.fromRGB(245, 194, 231),
		},
	},
}

-- presets = tema + estilo + animação em um só comando
local Presets = {
	Obsidian = {
		Theme = "Dark",
		CornerRadius = 10,
		IconStyle = "Filled",
		IconShape = "Circle",
		ProgressStyle = "Bar",
		Shadow = true,
		ShadowTransparency = 0.72,
		AnimationIn = "Slide",
		AnimationOut = "Auto",
		Layout = "Default",
	},
	Glass = {
		Theme = "Glass",
		CornerRadius = 14,
		IconStyle = "Soft",
		IconShape = "Circle",
		ProgressStyle = "Bar",
		Shadow = true,
		ShadowTransparency = 0.8,
		AnimationIn = "Focus",
		AnimationOut = "Fade",
		Layout = "Default",
	},
	Minimal = {
		Theme = "Light",
		CornerRadius = 8,
		IconStyle = "Plain",
		IconShape = "Circle",
		ProgressStyle = "None",
		Shadow = true,
		ShadowTransparency = 0.88,
		AnimationIn = "Fade",
		AnimationOut = "Auto",
		Layout = "Compact",
	},
	Neon = {
		Theme = "Neon",
		CornerRadius = 12,
		IconStyle = "Soft",
		IconShape = "Circle",
		ProgressStyle = "Border",
		BorderThickness = 2,
		Shadow = true,
		ShadowTransparency = 0.6,
		AnimationIn = "Pop",
		AnimationOut = "Auto",
		Layout = "Default",
	},
	Soft = {
		Theme = "Mocha",
		CornerRadius = 16,
		IconStyle = "Soft",
		IconShape = "Square",
		ProgressStyle = "Ring",
		BorderThickness = 2,
		Shadow = true,
		ShadowTransparency = 0.75,
		AnimationIn = "Rise",
		AnimationOut = "Auto",
		Layout = "Large",
	},
}

local Layouts = {
	Compact = { Scale = 0.86, Icon = 24, Pad = 11, Title = 13, Text = 12, Min = 44, Btn = 24 },
	Default = { Scale = 1, Icon = 32, Pad = 14, Title = 14, Text = 13, Min = false, Btn = 28 },
	Large = { Scale = 1.2, Icon = 40, Pad = 18, Title = 16, Text = 14, Min = 76, Btn = 32 },
}

local POSITIONS = {
	left = { name = "Left", h = "Left", v = "Middle" },
	top = { name = "Top", h = "Center", v = "Top" },
	right = { name = "Right", h = "Right", v = "Middle" },
	bottom = { name = "Bottom", h = "Center", v = "Bottom" },
	bottomright = { name = "Bottom Right", h = "Right", v = "Bottom" },
	bottomleft = { name = "Bottom Left", h = "Left", v = "Bottom" },
	topleft = { name = "Top Left", h = "Left", v = "Top" },
	topright = { name = "Top Right", h = "Right", v = "Top" },
}

--------------------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------------------

local WHITE = Color3.new(1, 1, 1)
local QUAD, QUINT, BACK, SINE = Enum.EasingStyle.Quad, Enum.EasingStyle.Quint, Enum.EasingStyle.Back, Enum.EasingStyle.Sine
local OUT, IN = Enum.EasingDirection.Out, Enum.EasingDirection.In

local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function corner(radius)
	if typeof(radius) == "UDim" then
		return create("UICorner", { CornerRadius = radius })
	end
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function tween(inst, time, props, style, dir, delay)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(time, style or QUINT, dir or OUT, 0, false, delay or 0),
		props
	)
	t:Play()
	return t
end

-- busca insensível a maiúsculas; retorna o valor (e a chave)
local function lookup(tbl, name, default)
	if type(name) ~= "string" then
		return default
	end
	local key = string.lower(name)
	for k, v in pairs(tbl) do
		if string.lower(k) == key then
			return v, k
		end
	end
	return default
end

local function resolveType(t)
	if t == nil then
		return "Info"
	end
	if Types[t] then
		return t
	end
	local alias = ALIASES[string.lower(tostring(t))]
	if alias and Types[alias] then
		return alias
	end
	return "Info"
end

local function resolveEasing(name, fallback)
	if typeof(name) == "EnumItem" then
		return name
	end
	if type(name) == "string" and name ~= "Auto" then
		local ok, e = pcall(function()
			return Enum.EasingStyle[name]
		end)
		if ok and e then
			return e
		end
	end
	return fallback
end

local function getStyle(name)
	local theme = name and lookup(Themes, name)
	local style = {}
	for _, key in ipairs(THEME_KEYS) do
		local value
		if theme then
			value = theme[key]
			if value == nil then
				value = Themes.Dark[key]
			end
		else
			value = Config[key]
		end
		style[key] = value
	end
	return style
end

local function accentFor(kind, style)
	local palette = style.Palette
	if type(palette) == "table" and palette[kind] then
		return palette[kind]
	end
	return Types[kind]
end

local function accentGradient(color)
	return ColorSequence.new(color, color:Lerp(WHITE, 0.35))
end

local function clampValue(v)
	if type(v) ~= "number" then
		return nil
	end
	return math.clamp(v, 0, 1)
end

local function mountGui(gui)
	local candidates = {
		function()
			return gethui and gethui()
		end,
		function()
			return game:GetService("CoreGui")
		end,
		function()
			return Players.LocalPlayer:WaitForChild("PlayerGui")
		end,
	}
	for _, getParent in ipairs(candidates) do
		local ok = pcall(function()
			local parent = getParent()
			if parent then
				gui.Parent = parent
			end
		end)
		if ok and gui.Parent then
			return true
		end
	end
	return false
end

local function measureText(text, size, font, width, rich)
	if text == nil or text == "" then
		return 0
	end
	if rich then
		text = (text:gsub("<[^>]+>", ""))
	end
	local ok, result = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000))
	end)
	if ok and result then
		return result.Y
	end
	local charsPerLine = math.max(1, math.floor(width / (size * 0.5)))
	return math.ceil(#text / charsPerLine) * (size + 2)
end

local function normalizeButtons(list)
	local result = {}
	if type(list) ~= "table" then
		return result
	end
	for _, item in ipairs(list) do
		if #result >= 3 then
			break
		end
		if type(item) == "string" then
			table.insert(result, { Text = item })
		elseif type(item) == "table" then
			table.insert(result, item)
		end
	end
	return result
end

--------------------------------------------------------------------------------
-- ANIMAÇÕES (especificações de entrada/saída)
--------------------------------------------------------------------------------

-- retorna o estado "escondido" de cada animação: deslocamento, escala, fade e easing
local function animSpec(name, pos, W, H)
	local key = type(name) == "string" and string.lower(name) or "slide"
	local spec = { x = 0, y = 0, scale = 1, fade = 0, style = QUINT }
	if key == "none" or key == "instant" then
		spec.instant = true
	elseif key == "fade" then
		spec.fade = 1
		spec.style = QUAD
	elseif key == "scale" then
		spec.scale = 0.8
		spec.fade = 1
	elseif key == "pop" then
		spec.scale = 0.55
		spec.fade = 1
		spec.style = BACK
	elseif key == "drop" then
		spec.y = -28
		spec.scale = 0.96
		spec.fade = 1
	elseif key == "rise" then
		spec.y = 28
		spec.scale = 0.96
		spec.fade = 1
	elseif key == "focus" then
		spec.scale = 1.14
		spec.fade = 1
		spec.style = Enum.EasingStyle.Quart
	else -- slide
		if pos.h == "Left" then
			spec.x = -(W + Config.OffsetX + 40)
		elseif pos.h == "Right" then
			spec.x = W + Config.OffsetX + 40
		else
			spec.y = (pos.v == "Top" and -1 or 1) * (H + Config.Spacing + 30)
		end
		spec.fade = 0.5
	end
	return spec
end

--------------------------------------------------------------------------------
-- ÍCONES
--------------------------------------------------------------------------------

local function part(parent, w, h, x, y, rot, color, from, delay)
	local frame = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(x, y),
		Rotation = rot or 0,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = parent,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	if from then
		local goalSize = UDim2.fromOffset(w, h)
		if from == "pop" then
			frame.Size = UDim2.fromOffset(0, 0)
			TweenService:Create(
				frame,
				TweenInfo.new(0.3, BACK, OUT, 0, false, delay or 0),
				{ Size = goalSize }
			):Play()
		else
			local r = math.rad(rot or 0)
			local sign = from == "top" and 1 or -1
			frame.Size = UDim2.fromOffset(w, 0)
			frame.Position = UDim2.fromOffset(x + math.sin(r) * h / 2 * sign, y - math.cos(r) * h / 2 * sign)
			TweenService:Create(
				frame,
				TweenInfo.new(0.22, QUAD, OUT, 0, false, delay or 0),
				{ Size = goalSize, Position = UDim2.fromOffset(x, y) }
			):Play()
		end
	end
	return frame
end

-- desenhados em uma grade 32x32 (o holder aplica UIScale conforme o layout)
local function buildGlyph(parent, kind, color, animate)
	local a = animate == true
	if kind == "Success" then
		part(parent, 3, 6, 12, 18, -45, color, a and "top", 0.2)
		part(parent, 3, 13, 19, 15.5, 45, color, a and "bottom", 0.36)
	elseif kind == "Error" then
		part(parent, 3, 14, 16, 16, 45, color, a and "top", 0.2)
		part(parent, 3, 14, 16, 16, -45, color, a and "top", 0.34)
	elseif kind == "Warning" then
		part(parent, 3, 11, 16, 12.5, 0, color, a and "top", 0.2)
		part(parent, 3, 3, 16, 22, 0, color, a and "pop", 0.42)
	elseif kind == "Custom" then
		part(parent, 10, 10, 16, 16, 0, color, a and "pop", 0.2)
	else
		part(parent, 3, 10, 16, 19, 0, color, a and "top", 0.2)
		part(parent, 3, 3, 16, 10, 0, color, a and "pop", 0.4)
	end
end

-- arco girando (rotação roda no motor de tweens, sem custo por frame em Lua)
local function buildSpinner(parent, color)
	local ring = create("Frame", {
		Name = "Spinner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = parent,
	}, { corner(UDim.new(1, 0)) })
	local stroke = create("UIStroke", {
		Color = color,
		Thickness = 2.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = ring,
	})
	local gradient = create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0),
			NumberSequenceKeypoint.new(0.41, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = stroke,
	})
	TweenService:Create(
		gradient,
		TweenInfo.new(0.9, Enum.EasingStyle.Linear, IN, -1),
		{ Rotation = 360 }
	):Play()
end

local function ripple(icon, color, delay, size)
	task.delay(delay, function()
		if not icon.Parent then
			return
		end
		local disk = create("Frame", {
			Name = "Ripple",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = icon,
		}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		tween(disk, 0.7, { Size = UDim2.fromOffset(size * 1.65, size * 1.65), BackgroundTransparency = 1 }, QUAD)
		Debris:AddItem(disk, 0.8)
	end)
end

local function shake(icon)
	task.delay(0.35, function()
		for _, dx in ipairs({ -4, 4, -3, 2, 0 }) do
			if not icon.Parent then
				return
			end
			TweenService:Create(
				icon,
				TweenInfo.new(0.06, SINE),
				{ Position = UDim2.new(0.5, dx, 0.5, 0) }
			):Play()
			task.wait(0.06)
		end
	end)
end

local function playIcon(icon, kind, color, size)
	if kind == "Loading" then
		return
	end
	ripple(icon, color, 0.15, size)
	ripple(icon, color, 0.75, size)
	if kind == "Error" then
		shake(icon)
	end
end

--------------------------------------------------------------------------------
-- ANEL DE PROGRESSO (duas metades recortadas + gradiente de borda dura)
--------------------------------------------------------------------------------

local HARD_EDGE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.4999, 0),
	NumberSequenceKeypoint.new(0.5, 1),
	NumberSequenceKeypoint.new(1, 1),
})

-- parent: qualquer frame; thickness: espessura; radius: UDim do canto (scale 1 = círculo)
local function buildRing(parent, thickness, radius, color, z)
	local inner = radius.Scale > 0 and radius or UDim.new(0, math.max(radius.Offset - thickness, 0))
	local strokes, gradients, clips = {}, {}, {}
	local hidden, last = false, 0

	local function half(isRight)
		local clip = create("Frame", {
			Name = isRight and "RightHalf" or "LeftHalf",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.new(isRight and 0.5 or 0, 0, 0, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			Visible = false,
			ZIndex = z,
			Parent = parent,
		})
		local ringFrame = create("Frame", {
			Name = "Ring",
			BackgroundTransparency = 1,
			Position = UDim2.new(isRight and -1 or 0, thickness, 0, thickness),
			Size = UDim2.new(2, -2 * thickness, 1, -2 * thickness),
			ZIndex = z,
			Parent = clip,
		}, { corner(inner) })
		local stroke = create("UIStroke", {
			Color = color,
			Thickness = thickness,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = ringFrame,
		})
		local gradient = create("UIGradient", {
			Transparency = HARD_EDGE,
			Rotation = isRight and 0 or 180,
			Parent = stroke,
		})
		table.insert(strokes, stroke)
		table.insert(gradients, gradient)
		table.insert(clips, clip)
		return clip, gradient
	end

	local rightClip, rightGradient = half(true)
	local leftClip, leftGradient = half(false)

	local ring = {}
	function ring.Set(alpha)
		last = alpha
		local angle = math.clamp(alpha, 0, 1) * 360
		rightGradient.Rotation = math.clamp(angle, 0, 180)
		leftGradient.Rotation = math.clamp(angle, 180, 360)
		rightClip.Visible = not hidden and angle > 0
		leftClip.Visible = not hidden and angle > 180
	end
	function ring.SetColor(c)
		for _, s in ipairs(strokes) do
			s.Color = c
		end
	end
	function ring.SetVisible(v)
		hidden = not v
		ring.Set(last)
	end
	ring.Set(0)
	return ring
end

--------------------------------------------------------------------------------
-- GUI RAIZ E HOLDERS
--------------------------------------------------------------------------------

local gui = create("ScreenGui", {
	Name = "N" .. tostring(math.random(100000, 999999)),
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

pcall(function()
	if syn and syn.protect_gui then
		syn.protect_gui(gui)
	end
end)

mountGui(gui)

local holders = {}

local function resolvePosition(side)
	local key = string.lower((tostring(side):gsub("[%s_%-]", "")))
	return POSITIONS[key]
end

local function layoutHolder(entry, pos)
	local holder, layout = entry.frame, entry.layout
	local ox, oy = Config.OffsetX, Config.OffsetY

	local ax, px
	if pos.h == "Right" then
		ax, px = 1, UDim.new(1, -ox)
	elseif pos.h == "Center" then
		ax, px = 0.5, UDim.new(0.5, 0)
	else
		ax, px = 0, UDim.new(0, ox)
	end

	local ay, py
	if pos.v == "Bottom" then
		ay, py = 1, UDim.new(1, -oy)
	elseif pos.v == "Top" then
		ay, py = 0, UDim.new(0, oy)
	else
		ay, py = 0.5, UDim.new(0.5, 0)
	end

	holder.AnchorPoint = Vector2.new(ax, ay)
	holder.Position = UDim2.new(px.Scale, px.Offset, py.Scale, py.Offset)
	holder.Size = UDim2.fromOffset(math.floor(Config.Width * 1.25), 0)
	layout.HorizontalAlignment = pos.h == "Right" and Enum.HorizontalAlignment.Right
		or pos.h == "Center" and Enum.HorizontalAlignment.Center
		or Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = pos.v == "Bottom" and Enum.VerticalAlignment.Bottom or Enum.VerticalAlignment.Top
end

local function getHolder(pos)
	local entry = holders[pos.name]
	if not entry then
		local frame = create("Frame", {
			Name = "Holder",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = gui,
		}, {
			create("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 0),
			}),
		})
		entry = { frame = frame, layout = frame:FindFirstChildOfClass("UIListLayout") }
		holders[pos.name] = entry
		layoutHolder(entry, pos)
	end
	return entry.frame
end

local function applySide()
	for name, entry in pairs(holders) do
		layoutHolder(entry, resolvePosition(name) or POSITIONS.left)
	end
end

--------------------------------------------------------------------------------
-- ESTADO GLOBAL: ativos, fila, ticker único, blur, fan
--------------------------------------------------------------------------------

local active = {}
local queue = {}
local byId = {}
local counter = 0
local processQueue
local fanHover = {}

local function countAt(name)
	local n = 0
	for _, h in ipairs(active) do
		if h.PosName == name then
			n += 1
		end
	end
	return n
end

-- um único Heartbeat para todas as notificações (só existe enquanto há alguma ativa)
local tickers = {}
local heartbeat

local function addTicker(owner, fn)
	tickers[owner] = fn
	if not heartbeat then
		heartbeat = RunService.Heartbeat:Connect(function(dt)
			for _, f in pairs(tickers) do
				f(dt)
			end
		end)
	end
end

local function removeTicker(owner)
	tickers[owner] = nil
	if heartbeat and next(tickers) == nil then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

-- BlurEffect REAL de tela inteira (a Roblox não permite blur apenas atrás de uma GUI)
local blurEffect
local function updateBlur()
	local target = 0
	for _, h in ipairs(active) do
		if (h.BlurAmount or 0) > target then
			target = h.BlurAmount
		end
	end
	if target > 0 and not blurEffect then
		pcall(function()
			blurEffect = create("BlurEffect", {
				Name = "B" .. tostring(math.random(100000, 999999)),
				Size = 0,
				Parent = Lighting,
			})
		end)
	end
	if blurEffect then
		tween(blurEffect, 0.3, { Size = target }, QUAD)
		if target == 0 then
			local b = blurEffect
			blurEffect = nil
			task.delay(0.35, function()
				b:Destroy()
			end)
		end
	end
end

local function refreshFan(name)
	local list = {}
	for _, item in ipairs(active) do
		if item.PosName == name then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		return a.Order < b.Order
	end)
	local expanded = (fanHover[name] or 0) > 0
	for i, item in ipairs(list) do
		item.SetFan(#list - i, expanded)
	end
end

local function refreshAllFans()
	for name in pairs(holders) do
		refreshFan(name)
	end
end

local function playSound(opts, kind)
	if not Config.Sounds or opts.Sound == false then
		return
	end
	local id = opts.Sound
	if id == nil or id == true then
		id = Config.SoundIds[kind] or Config.SoundId
	end
	if id == nil or id == "" or id == 0 then
		return
	end
	pcall(function()
		if type(id) == "number" then
			id = "rbxassetid://" .. tostring(id)
		end
		local sound = create("Sound", {
			SoundId = tostring(id),
			Volume = tonumber(opts.Volume) or Config.SoundVolume,
			Parent = gui,
		})
		sound:Play()
		Debris:AddItem(sound, 6)
	end)
end

applySide()

--------------------------------------------------------------------------------
-- Notify:Send
--------------------------------------------------------------------------------

function Notify:Send(opts, _fromQueue)
	if type(opts) == "string" then
		opts = { Title = opts }
	end
	opts = opts or {}

	-- Id: atualiza a notificação existente (ativa ou na fila) em vez de criar outra
	if opts.Id ~= nil then
		local existing = byId[opts.Id]
		if existing and existing.IsAlive() then
			existing.Update(opts)
			return existing
		end
		for _, entry in ipairs(queue) do
			if entry.opts.Id == opts.Id and not entry.cancelled then
				entry.proxy.Update(opts)
				return entry.proxy
			end
		end
	end

	local kind = resolveType(opts.Type)
	local style = getStyle(opts.Theme)
	local accent = opts.Color or accentFor(kind, style)
	local lay = lookup(Layouts, opts.Layout or Config.Layout, Layouts.Default)
	local pos = resolvePosition(opts.Position) or resolvePosition(Config.Side) or POSITIONS.left

	local explicitDuration = opts.Duration ~= nil
	local duration = tonumber(opts.Duration) or Config.Duration
	local forcedPersistent = opts.Persistent == true or duration <= 0 or duration == math.huge
	local loadingAuto = kind == "Loading" and not explicitDuration and opts.Persistent ~= false
	local persistent = forcedPersistent or loadingAuto

	local title = tostring(opts.Title or kind)
	local content = opts.Content and tostring(opts.Content) or ""

	local function makeKey(k, t, c, a)
		return table.concat({
			pos.name,
			k,
			t,
			c,
			tostring(opts.Theme or ""),
			tostring(opts.Icon or ""),
			tostring(opts.Layout or ""),
			tostring(a),
		}, "\31")
	end

	local key = makeKey(kind, title, content, accent)

	-- empilhamento inteligente: notificações idênticas viram um contador (x2, x3...)
	local newMergeable = Config.Stack
		and opts.Stack ~= false
		and typeof(opts.Callback) ~= "function"
		and not (type(opts.Buttons) == "table" and #opts.Buttons > 0)
		and opts.Value == nil
		and opts.Id == nil

	if newMergeable then
		for _, item in ipairs(active) do
			if item.Key == key and item.IsAlive() and item.CanMerge() then
				item.Bump()
				return item
			end
		end
	end

	local mustWait = countAt(pos.name) >= Config.MaxVisible or (Config.Queue and not _fromQueue and #queue > 0)

	if mustWait then
		if Config.Queue then
			local entry = { opts = opts, cancelled = false, posName = pos.name }
			local proxy = {}
			entry.proxy = proxy
			proxy.Dismiss = function()
				if proxy.real then
					proxy.real.Dismiss()
				else
					entry.cancelled = true
					local idx = table.find(queue, entry)
					if idx then
						table.remove(queue, idx)
					end
				end
			end
			proxy.IsAlive = function()
				if proxy.real then
					return proxy.real.IsAlive()
				end
				return not entry.cancelled
			end
			proxy.Update = function(a, b)
				local new = (a == proxy) and b or a
				if proxy.real then
					proxy.real.Update(new)
				elseif type(new) == "table" then
					for k, v in pairs(new) do
						entry.opts[k] = v
					end
				end
			end
			proxy.SetValue = function(a, b)
				local v = (a == proxy) and b or a
				proxy.Update({ Value = v })
			end
			proxy.Bump = function() end
			proxy.CanMerge = function()
				return false
			end
			table.insert(queue, entry)
			return proxy
		end
		local guard = 0
		while countAt(pos.name) >= Config.MaxVisible and guard < 50 do
			guard += 1
			local oldest
			for _, h in ipairs(active) do
				if h.PosName == pos.name then
					oldest = h
					break
				end
			end
			if not oldest then
				break
			end
			oldest.Dismiss()
		end
	end

	----------------------------------------------------------------------------
	-- estado da notificação
	----------------------------------------------------------------------------
	local handle = {}
	local closed = false
	local hovering = false
	local hoverSources = {}
	local fanCounted = false
	local dragging = false
	local elapsed = 0
	local lastShown = -1
	local dragConns = {}
	local fanHidden = false
	local fanDepth, fanExpanded = 0, true

	local W = math.floor(Config.Width * lay.Scale)
	local R = Config.CornerRadius
	local T = Config.BorderThickness
	local pad, iconS = lay.Pad, lay.Icon
	local minH = lay.Min or Config.MinHeight
	local closeEnabled = Config.CloseButton == true
	local textX = pad + iconS + 12
	local textWidth = W - textX - pad - (closeEnabled and 16 or 0)
	local iconStyleKey = string.lower(tostring(opts.IconStyle or Config.IconStyle))
	local iconShapeKey = string.lower(tostring(opts.IconShape or Config.IconShape))
	local pStyle = opts.Progress == false and "none" or string.lower(tostring(opts.ProgressStyle or Config.ProgressStyle))
	local richText = opts.RichText
	if richText == nil then
		richText = Config.RichText
	end

	local curKind, curAccent = kind, accent
	local curTitle, curContent = title, content
	local curButtons = normalizeButtons(opts.Buttons)
	local curValue = clampValue(opts.Value)
	local iconPinned = opts.Icon ~= nil and opts.Icon ~= ""
	local curIcon = iconPinned and opts.Icon or Notify.Icons[kind]
	local curIconColor = opts.IconColor
	local count = 1

	local layoutInfo
	local H

	local function computeLayout()
		local ch = measureText(curContent, lay.Text, Config.TextFont, textWidth, richText)
		local titleH = lay.Title + 4
		local info = { ch = ch, titleH = titleH }
		local y = pad
		info.titleY = y
		y += titleH
		if ch > 0 then
			info.contentY = y + 2
			y = info.contentY + ch
		end
		local textBottom = y
		if curValue ~= nil then
			info.valueY = y + 8
			y = info.valueY + 14
		end
		if #curButtons > 0 then
			info.btnY = y + 10
			y = info.btnY + lay.Btn
		end
		local height = math.max(minH, y + pad)
		local extras = curValue ~= nil or #curButtons > 0
		if ch == 0 and not extras then
			info.titleY = math.floor((height - titleH) / 2)
			info.iconY = height / 2
		else
			info.iconY = extras and (pad + textBottom) / 2 or height / 2
		end
		info.H = height
		return info
	end

	layoutInfo = computeLayout()
	H = layoutInfo.H

	local swipeDir
	if pos.h == "Left" then
		swipeDir = Vector2.new(-1, 0)
	elseif pos.h == "Right" then
		swipeDir = Vector2.new(1, 0)
	else
		swipeDir = Vector2.new(0, pos.v == "Top" and -1 or 1)
	end

	counter += 1
	local order = counter
	handle.Order = order
	handle.PosName = pos.name
	handle.Id = opts.Id

	----------------------------------------------------------------------------
	-- estrutura: Wrapper > Slider (anima posição) > Card (escala/tamanho) > Body (CanvasGroup)
	----------------------------------------------------------------------------
	local wrapper = create("Frame", {
		Name = "Wrapper",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(W, 0),
		LayoutOrder = Config.NewestOnTop and -order or order,
		Parent = getHolder(pos),
	})

	tween(wrapper, 0.25, { Size = UDim2.fromOffset(W, H + Config.Spacing) }, QUAD)

	local slider = create("Frame", {
		Name = "Slider",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, -Config.Spacing),
		Parent = wrapper,
	})

	local card = create("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, H / 2),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		Parent = slider,
	})
	local cardScale = create("UIScale", { Scale = 1, Parent = card })

	local shadow
	if Config.Shadow then
		shadow = create("ImageLabel", {
			Name = "Shadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, Config.ShadowOffset),
			Size = UDim2.new(1, Config.ShadowSize, 1, Config.ShadowSize),
			BackgroundTransparency = 1,
			Image = "rbxassetid://1316045217",
			ImageColor3 = Color3.new(0, 0, 0),
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(10, 10, 118, 118),
			ZIndex = 1,
			Parent = card,
		})
	end

	local body = create("CanvasGroup", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		GroupTransparency = 1,
		ZIndex = 2,
		Parent = card,
	}, { corner(R) })

	-- fundo: gradiente sutil (brilho de vidro no topo)
	create("Frame", {
		Name = "Fill",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = style.BackgroundTransparency,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = body,
	}, {
		corner(R),
		create("UIGradient", {
			Color = ColorSequence.new(style.Background:Lerp(WHITE, math.clamp(style.Sheen, 0, 1)), style.Background),
			Rotation = 90,
		}),
	})

	-- tom da cor do tipo (esquerda -> direita)
	local tint = create("Frame", {
		Name = "Tint",
		BackgroundColor3 = curAccent,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = style.Tint > 0,
		ZIndex = 1,
		Parent = body,
	}, {
		create("UIGradient", {
			Transparency = NumberSequence.new(1 - math.clamp(style.Tint, 0, 1), 1),
			Rotation = 0,
		}),
	})

	-- overlay de hover
	local hoverOverlay = create("Frame", {
		Name = "Hover",
		BackgroundColor3 = style.StrokeColor,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = body,
	})

	-- borda de 1px (brilho mais forte no topo, some em direção à base)
	local edge = create("Frame", {
		Name = "Edge",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.new(1, -2, 1, -2),
		ZIndex = 2,
		Parent = body,
	}, { corner(math.max(R - 1, 0)) })
	local edgeStroke = create("UIStroke", {
		Color = style.StrokeColor,
		Thickness = 1,
		Transparency = style.StrokeTransparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = edge,
	})
	create("UIGradient", {
		Transparency = NumberSequence.new(0, 0.75),
		Rotation = 90,
		Parent = edgeStroke,
	})

	----------------------------------------------------------------------------
	-- ícone
	----------------------------------------------------------------------------
	local ringSize = iconS + 10
	local iconHolder = create("Frame", {
		Name = "IconHolder",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(pad - 5, layoutInfo.iconY),
		Size = UDim2.fromOffset(ringSize, ringSize),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = body,
	})

	local iconCorner = iconShapeKey == "square" and UDim.new(0, math.max(6, math.floor(iconS * 0.28))) or UDim.new(1, 0)

	local iconFrame = create("Frame", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(iconS, iconS),
		BackgroundColor3 = curAccent,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = iconHolder,
	}, { corner(iconCorner) })

	local glyphHolder = create("Frame", {
		Name = "Glyph",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = iconFrame,
	}, { create("UIScale", { Scale = iconS / 32 }) })

	local function iconPalette()
		if iconStyleKey == "soft" then
			return curAccent, 0.82, curAccent
		elseif iconStyleKey == "plain" then
			return curAccent, 1, curAccent
		end
		return curAccent, 0, style.GlyphColor
	end

	local function rebuildIcon(animate)
		for _, c in ipairs(glyphHolder:GetChildren()) do
			if not c:IsA("UIScale") then
				c:Destroy()
			end
		end
		for _, c in ipairs(iconFrame:GetChildren()) do
			if c:IsA("ImageLabel") or c.Name == "Ripple" then
				c:Destroy()
			end
		end
		local bg, bgT, glyphColor = iconPalette()
		iconFrame.BackgroundColor3 = bg
		iconFrame.BackgroundTransparency = bgT
		local image = curIcon
		if image ~= nil and image ~= "" then
			if type(image) == "number" then
				image = "rbxassetid://" .. tostring(image)
			end
			create("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(math.floor(iconS * 0.56), math.floor(iconS * 0.56)),
				BackgroundTransparency = 1,
				Image = image,
				ImageColor3 = curIconColor or glyphColor,
				ZIndex = 3,
				Parent = iconFrame,
			})
		elseif curKind == "Loading" then
			buildSpinner(glyphHolder, glyphColor)
		else
			buildGlyph(glyphHolder, curKind, glyphColor, animate)
		end
		if animate and Config.IconEffects then
			playIcon(iconFrame, curKind, curAccent, iconS)
		end
	end

	rebuildIcon(true)

	-- contador de notificações empilhadas
	local badge = create("TextLabel", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.95, 0.05),
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = style.TitleColor,
		BorderSizePixel = 0,
		Font = Enum.Font.GothamBold,
		Text = "x1",
		TextSize = 10,
		TextColor3 = style.GlyphColor,
		Visible = false,
		ZIndex = 6,
		Parent = iconHolder,
	}, {
		create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
	})

	----------------------------------------------------------------------------
	-- textos
	----------------------------------------------------------------------------
	local titleLabel = create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(textX, layoutInfo.titleY),
		Size = UDim2.fromOffset(textWidth, layoutInfo.titleH),
		Font = Config.TitleFont,
		Text = curTitle,
		TextSize = lay.Title,
		TextColor3 = style.TitleColor,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3,
		Parent = body,
	})

	local contentLabel = create("TextLabel", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(textX, layoutInfo.contentY or 0),
		Size = UDim2.fromOffset(textWidth, math.max(layoutInfo.ch, 1)),
		Font = Config.TextFont,
		Text = curContent,
		TextSize = lay.Text,
		TextColor3 = style.TextColor,
		TextWrapped = true,
		RichText = richText == true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Visible = layoutInfo.ch > 0,
		ZIndex = 3,
		Parent = body,
	})

	----------------------------------------------------------------------------
	-- barra de valor (progresso determinado controlado por você)
	----------------------------------------------------------------------------
	local percentW = Config.ShowPercent and 34 or 0
	local valueRow = create("Frame", {
		Name = "Value",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(textX, layoutInfo.valueY or 0),
		Size = UDim2.fromOffset(textWidth, 14),
		Visible = false,
		ZIndex = 3,
		Parent = body,
	})
	local valueTrack = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, -percentW, 0, 5),
		BackgroundColor3 = style.TitleColor,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = valueRow,
	}, { corner(UDim.new(1, 0)) })
	local valueGradient = create("UIGradient", { Color = accentGradient(curAccent) })
	create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = valueTrack,
	}, { corner(UDim.new(1, 0)), valueGradient })
	local valueFill = valueTrack:FindFirstChild("Fill")
	local percentLabel = create("TextLabel", {
		Name = "Percent",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(30, 14),
		BackgroundTransparency = 1,
		Font = Config.TitleFont,
		Text = "0%",
		TextSize = 11,
		TextColor3 = style.TextColor,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = Config.ShowPercent,
		ZIndex = 3,
		Parent = valueRow,
	})

	local function renderValue(animated)
		valueRow.Visible = curValue ~= nil and not fanHidden
		if curValue == nil then
			return
		end
		percentLabel.Text = string.format("%d%%", math.floor(curValue * 100 + 0.5))
		local goal = UDim2.fromScale(curValue, 1)
		if animated then
			tween(valueFill, 0.3, { Size = goal }, QUINT)
		else
			valueFill.Size = goal
		end
	end

	----------------------------------------------------------------------------
	-- indicador de tempo (Bar | Border | Ring | None)
	----------------------------------------------------------------------------
	local progressImpl
	local barTrack, barFill, barIndet, indetTween, barGradient, indetGradient

	if pStyle == "bar" then
		barTrack = create("Frame", {
			Name = "ProgressBar",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, Config.ProgressHeight),
			BackgroundColor3 = style.TitleColor,
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = body,
		})
		barGradient = create("UIGradient", { Color = accentGradient(curAccent) })
		barFill = create("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = barTrack,
		}, { barGradient })
		indetGradient = create("UIGradient", { Color = accentGradient(curAccent) })
		barIndet = create("Frame", {
			Name = "Indeterminate",
			Size = UDim2.fromScale(0.35, 1),
			Position = UDim2.fromScale(-0.35, 0),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 5,
			Parent = barTrack,
		}, { indetGradient })
		indetTween = TweenService:Create(
			barIndet,
			TweenInfo.new(1.2, QUAD, Enum.EasingDirection.InOut, -1),
			{ Position = UDim2.fromScale(1, 0) }
		)
		progressImpl = {
			Set = function(a)
				barFill.Size = UDim2.fromScale(a, 1)
			end,
			SetColor = function(c)
				barGradient.Color = accentGradient(c)
				indetGradient.Color = accentGradient(c)
			end,
		}
	elseif pStyle == "border" then
		local ring = buildRing(body, T, UDim.new(0, R), curAccent, 6)
		progressImpl = { Set = ring.Set, SetColor = ring.SetColor, SetVisible = ring.SetVisible }
	elseif pStyle == "ring" then
		local ring = buildRing(iconHolder, T, UDim.new(1, 0), curAccent, 2)
		progressImpl = { Set = ring.Set, SetColor = ring.SetColor, SetVisible = ring.SetVisible }
	else
		progressImpl = { Set = function() end, SetColor = function() end }
	end

	local function resetProgress()
		elapsed = 0
		lastShown = -1
		progressImpl.Set(Config.ProgressFill and 0 or 1)
	end

	local function refreshProgress()
		local show = not persistent
		if pStyle == "bar" then
			local indeterminate = persistent and curKind == "Loading"
			barTrack.Visible = show or indeterminate
			barFill.Visible = show
			barIndet.Visible = indeterminate
			if indeterminate then
				indetTween:Play()
			else
				indetTween:Pause()
			end
		elseif progressImpl.SetVisible then
			progressImpl.SetVisible(show)
		end
	end

	resetProgress()
	refreshProgress()

	----------------------------------------------------------------------------
	-- botões de ação
	----------------------------------------------------------------------------
	local buttonRow = create("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(textX, layoutInfo.btnY or 0),
		Size = UDim2.fromOffset(textWidth, lay.Btn),
		Visible = #curButtons > 0,
		ZIndex = 9,
		Parent = body,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
	})

	local function setHover(src, on)
		local was = hovering
		hoverSources[src] = on or nil
		hovering = next(hoverSources) ~= nil
		if hovering ~= was then
			handle._onHover(hovering)
		end
	end

	local function buildButtons()
		for _, child in ipairs(buttonRow:GetChildren()) do
			if child:IsA("TextButton") then
				hoverSources[child] = nil
				child:Destroy()
			end
		end
		hovering = next(hoverSources) ~= nil
		for i, def in ipairs(curButtons) do
			local primary = def.Primary == true
			local idle = primary and 0 or 0.9
			local over = primary and 0.15 or 0.8
			local button = create("TextButton", {
				Name = "Button" .. i,
				LayoutOrder = i,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, lay.Btn),
				BackgroundColor3 = primary and curAccent or style.TitleColor,
				BackgroundTransparency = idle,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Font = Config.TitleFont,
				Text = tostring(def.Text or def.Title or "Button"),
				TextSize = lay.Text,
				TextColor3 = primary and style.GlyphColor or style.TitleColor,
				ZIndex = 10,
				Parent = buttonRow,
			}, {
				corner(6),
				create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
			})
			button.MouseEnter:Connect(function()
				setHover(button, true)
				tween(button, 0.12, { BackgroundTransparency = over }, QUAD)
			end)
			button.MouseLeave:Connect(function()
				setHover(button, false)
				tween(button, 0.12, { BackgroundTransparency = idle }, QUAD)
			end)
			button.MouseButton1Click:Connect(function()
				if closed then
					return
				end
				if typeof(def.Callback) == "function" then
					task.spawn(def.Callback, handle)
				end
				if def.Close ~= false then
					handle.Dismiss()
				end
			end)
		end
	end

	buildButtons()

	----------------------------------------------------------------------------
	-- botão de fechar + hit area
	----------------------------------------------------------------------------
	local closeBtn
	local closeShown = false

	local function refreshClose()
		if not closeBtn then
			return
		end
		local show = persistent or hovering or dragging
		if show == closeShown then
			return
		end
		closeShown = show
		tween(closeBtn, 0.18, { TextTransparency = show and 0.15 or 1 }, QUAD)
	end

	if closeEnabled then
		closeBtn = create("TextButton", {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -(pad - 2), 0, layoutInfo.titleY + (layoutInfo.titleH - 18) / 2),
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = "×",
			TextSize = 18,
			TextColor3 = style.TextColor,
			TextTransparency = 1,
			AutoButtonColor = false,
			ZIndex = 10,
			Parent = body,
		})
		closeBtn.MouseEnter:Connect(function()
			setHover(closeBtn, true)
			tween(closeBtn, 0.12, { TextColor3 = style.TitleColor }, QUAD)
		end)
		closeBtn.MouseLeave:Connect(function()
			setHover(closeBtn, false)
			tween(closeBtn, 0.12, { TextColor3 = style.TextColor }, QUAD)
		end)
		closeBtn.MouseButton1Click:Connect(function()
			if not closed then
				handle._dismiss("close")
			end
		end)
	end

	local hit = create("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
		Parent = body,
	})

	----------------------------------------------------------------------------
	-- fan (pilha colapsada) + layout dinâmico
	----------------------------------------------------------------------------
	local function setFanHidden(hidden)
		if fanHidden == hidden then
			return
		end
		fanHidden = hidden
		iconHolder.Visible = not hidden
		titleLabel.Visible = not hidden
		contentLabel.Visible = not hidden and layoutInfo.ch > 0
		buttonRow.Visible = not hidden and #curButtons > 0
		valueRow.Visible = not hidden and curValue ~= nil
		if closeBtn then
			closeBtn.Visible = not hidden
		end
	end

	local function sizeCard()
		local collapsed = Config.Fan == true and not fanExpanded and fanDepth > 0
		local wrapHeight = H + Config.Spacing
		local cw, chh = W, H
		if collapsed then
			wrapHeight = fanDepth <= Config.FanVisible and Config.FanPeek or 0
			cw = math.floor(W * math.max(0.5, 1 - 0.06 * fanDepth))
			chh = math.min(H, 40)
		end
		local info = TweenInfo.new(0.25, QUINT, OUT)
		TweenService:Create(wrapper, info, { Size = UDim2.fromOffset(W, wrapHeight) }):Play()
		TweenService:Create(card, info, {
			Size = UDim2.fromOffset(cw, chh),
			Position = UDim2.new(0.5, 0, 0, chh / 2),
		}):Play()
		setFanHidden(collapsed)
	end

	local function applyLayout()
		layoutInfo = computeLayout()
		H = layoutInfo.H
		iconHolder.Position = UDim2.fromOffset(pad - 5, layoutInfo.iconY)
		titleLabel.Text = curTitle
		titleLabel.Position = UDim2.fromOffset(textX, layoutInfo.titleY)
		titleLabel.Size = UDim2.fromOffset(textWidth, layoutInfo.titleH)
		contentLabel.Text = curContent
		contentLabel.Position = UDim2.fromOffset(textX, layoutInfo.contentY or 0)
		contentLabel.Size = UDim2.fromOffset(textWidth, math.max(layoutInfo.ch, 1))
		contentLabel.Visible = layoutInfo.ch > 0 and not fanHidden
		valueRow.Position = UDim2.fromOffset(textX, layoutInfo.valueY or 0)
		buttonRow.Position = UDim2.fromOffset(textX, layoutInfo.btnY or 0)
		buttonRow.Visible = #curButtons > 0 and not fanHidden
		if closeBtn then
			closeBtn.Position = UDim2.new(1, -(pad - 2), 0, layoutInfo.titleY + (layoutInfo.titleH - 18) / 2)
		end
		renderValue(true)
		sizeCard()
		refreshClose()
	end

	renderValue(false)

	----------------------------------------------------------------------------
	-- saída
	----------------------------------------------------------------------------
	local function playExit(reason)
		local name = reason == "swipe" and "Slide"
			or (Config.AnimationOut ~= "Auto" and Config.AnimationOut)
			or opts.Animation
			or Config.AnimationIn
		local spec = animSpec(name, pos, W, H)
		local speed = math.max(tonumber(Config.AnimationSpeed) or 1, 0.1)
		local t = Config.SlideTime * 0.85 / speed
		if spec.instant or t <= 0 then
			t = 0.05
			spec = animSpec("Fade", pos, W, H)
		end
		local st = resolveEasing(Config.EasingStyle, spec.style)
		tween(slider, t, { Position = UDim2.fromOffset(spec.x, spec.y) }, st, IN)
		tween(cardScale, t, { Scale = spec.scale }, st, IN)
		tween(body, t * 0.9, { GroupTransparency = 1 }, QUAD, IN)
		if shadow then
			tween(shadow, t * 0.8, { ImageTransparency = 1 }, QUAD, IN)
		end
		return t
	end

	local function stopDrag()
		for _, c in ipairs(dragConns) do
			c:Disconnect()
		end
		table.clear(dragConns)
	end

	local function dismiss(reason)
		if closed then
			return
		end
		closed = true
		removeTicker(handle)
		stopDrag()
		local idx = table.find(active, handle)
		if idx then
			table.remove(active, idx)
		end
		if handle.Id ~= nil and byId[handle.Id] == handle then
			byId[handle.Id] = nil
		end
		if fanCounted then
			fanCounted = false
			fanHover[pos.name] = math.max(0, (fanHover[pos.name] or 0) - 1)
		end
		refreshFan(pos.name)
		updateBlur()
		if typeof(opts.OnClose) == "function" then
			task.spawn(opts.OnClose, reason)
		end
		local t = playExit(reason)
		task.delay(t * 0.55, function()
			if wrapper.Parent then
				tween(wrapper, 0.2, { Size = UDim2.fromOffset(W, 0) }, QUAD)
			end
		end)
		Debris:AddItem(wrapper, t + 0.2)
		task.defer(processQueue)
	end

	----------------------------------------------------------------------------
	-- entrada
	----------------------------------------------------------------------------
	local function playEnter()
		local spec = animSpec(opts.Animation or Config.AnimationIn, pos, W, H)
		local speed = math.max(tonumber(Config.AnimationSpeed) or 1, 0.1)
		local t = Config.SlideTime / speed
		local st = resolveEasing(Config.EasingStyle, spec.style)
		if spec.instant or t <= 0 then
			slider.Position = UDim2.new()
			cardScale.Scale = 1
			body.GroupTransparency = 0
			if shadow then
				shadow.ImageTransparency = Config.ShadowTransparency
			end
			return
		end
		slider.Position = UDim2.fromOffset(spec.x, spec.y)
		cardScale.Scale = spec.scale
		body.GroupTransparency = spec.fade
		tween(slider, t, { Position = UDim2.new() }, st, OUT)
		tween(cardScale, t, { Scale = 1 }, st, OUT)
		tween(body, t * 0.8, { GroupTransparency = 0 }, QUAD, OUT)
		if shadow then
			tween(shadow, t, { ImageTransparency = Config.ShadowTransparency }, QUAD, OUT, t * 0.2)
		end
		if Config.StaggerContent then
			titleLabel.TextTransparency = 1
			contentLabel.TextTransparency = 1
			tween(titleLabel, 0.3, { TextTransparency = 0 }, QUAD, OUT, t * 0.25)
			tween(contentLabel, 0.3, { TextTransparency = 0 }, QUAD, OUT, t * 0.4)
		end
	end

	----------------------------------------------------------------------------
	-- API do handle
	----------------------------------------------------------------------------
	handle._dismiss = dismiss
	handle._onHover = function(on)
		if Config.HoverEffect then
			tween(hoverOverlay, 0.15, { BackgroundTransparency = on and 0.94 or 1 }, QUAD)
		end
		if on and not fanCounted then
			fanCounted = true
			fanHover[pos.name] = (fanHover[pos.name] or 0) + 1
			refreshFan(pos.name)
		elseif not on and fanCounted then
			fanCounted = false
			fanHover[pos.name] = math.max(0, (fanHover[pos.name] or 0) - 1)
			task.delay(0.12, function()
				refreshFan(pos.name)
			end)
		end
		refreshClose()
	end

	handle.Dismiss = function()
		dismiss("manual")
	end
	handle.SetFan = function(depth, expanded)
		fanDepth = depth
		fanExpanded = expanded
		if not closed then
			sizeCard()
		end
	end
	handle.IsAlive = function()
		return not closed
	end
	handle.Key = key
	handle.CanMerge = function()
		return not closed
			and opts.Stack ~= false
			and typeof(opts.Callback) ~= "function"
			and #curButtons == 0
			and curValue == nil
	end
	handle.Bump = function()
		if closed then
			return
		end
		count += 1
		badge.Text = "x" .. count
		badge.Visible = true
		badge.TextSize = 14
		tween(badge, 0.25, { TextSize = 10 }, BACK, OUT)
		cardScale.Scale = 1.04
		tween(cardScale, 0.3, { Scale = 1 }, BACK, OUT)
		resetProgress()
	end
	handle.SetValue = function(a, b)
		local v = (a == handle) and b or a
		if v == nil then
			v = false
		end
		handle.Update({ Value = v })
	end
	handle.Update = function(a, b)
		local new = (a == handle) and b or a
		if closed or type(new) ~= "table" then
			return
		end

		local retype = false
		if new.Type ~= nil then
			curKind = resolveType(new.Type)
			if new.Color == nil then
				curAccent = accentFor(curKind, style)
			end
			if curKind ~= "Loading" then
				loadingAuto = false
			end
			if new.Icon == nil and not iconPinned then
				curIcon = Notify.Icons[curKind]
			end
			retype = true
		end
		if new.Color ~= nil then
			curAccent = new.Color
			retype = true
		end
		if new.Icon ~= nil then
			curIcon = new.Icon or nil
			iconPinned = new.Icon ~= false
			retype = true
		end
		if new.IconColor ~= nil then
			curIconColor = new.IconColor
			retype = true
		end
		if new.Title ~= nil and tostring(new.Title) ~= curTitle then
			curTitle = tostring(new.Title)
			titleLabel.TextTransparency = 0.8
			tween(titleLabel, 0.25, { TextTransparency = 0 }, QUAD)
		end
		if new.Content ~= nil and tostring(new.Content) ~= curContent then
			curContent = tostring(new.Content)
			contentLabel.TextTransparency = 0.8
			tween(contentLabel, 0.25, { TextTransparency = 0 }, QUAD)
		end
		if new.Buttons ~= nil then
			curButtons = normalizeButtons(new.Buttons)
		end
		if new.Value ~= nil then
			curValue = clampValue(new.Value)
		end
		if new.Duration ~= nil then
			duration = tonumber(new.Duration) or duration
			forcedPersistent = duration <= 0 or duration == math.huge
			loadingAuto = false
		end
		if new.Persistent ~= nil then
			forcedPersistent = new.Persistent == true
			if new.Persistent == false then
				loadingAuto = false
			end
		end
		persistent = forcedPersistent or loadingAuto

		if retype then
			tint.BackgroundColor3 = curAccent
			progressImpl.SetColor(curAccent)
			valueGradient.Color = accentGradient(curAccent)
			rebuildIcon(true)
		end
		if retype or new.Buttons ~= nil then
			buildButtons()
		end

		resetProgress()
		refreshProgress()
		applyLayout()
		handle.Key = makeKey(curKind, curTitle, curContent, curAccent)
	end

	-- id e blur
	if opts.Id ~= nil then
		byId[opts.Id] = handle
	end
	local blurOpt = opts.Blur
	if blurOpt == true then
		handle.BlurAmount = Config.BackdropBlur > 0 and Config.BackdropBlur or 14
	elseif type(blurOpt) == "number" then
		handle.BlurAmount = blurOpt
	else
		handle.BlurAmount = Config.BackdropBlur
	end

	playSound(opts, kind)

	----------------------------------------------------------------------------
	-- interação: clique, swipe (arrastar), botão direito, hover
	----------------------------------------------------------------------------
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end

	local startPos, dragInput
	local totalMove, pull = 0, 0

	local function finishDrag()
		if not dragging then
			return
		end
		dragging = false
		stopDrag()
		if closed then
			return
		end
		local limit = (swipeDir.X ~= 0 and W or H) * 0.35
		if Config.SwipeToDismiss and pull >= limit then
			dismiss("swipe")
		elseif totalMove < 6 then
			if typeof(opts.Callback) == "function" then
				task.spawn(opts.Callback, handle)
			end
			dismiss("click")
		else
			tween(slider, 0.2, { Position = UDim2.new() }, QUAD)
			tween(body, 0.2, { GroupTransparency = 0 }, QUAD)
			refreshClose()
		end
	end

	hit.InputBegan:Connect(function(input)
		if closed then
			return
		end
		if isPress(input) then
			dragging = true
			dragInput = input
			startPos = input.Position
			totalMove = 0
			pull = 0
			stopDrag()
			-- conexões globais só existem enquanto o dedo/mouse está pressionado
			table.insert(
				dragConns,
				UserInputService.InputChanged:Connect(function(changed)
					if not dragging or closed then
						return
					end
					if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed ~= dragInput then
						return
					end
					local delta = changed.Position - startPos
					totalMove = math.max(totalMove, Vector2.new(delta.X, delta.Y).Magnitude)
					if Config.SwipeToDismiss then
						pull = math.max(0, delta.X * swipeDir.X + delta.Y * swipeDir.Y)
						slider.Position = UDim2.fromOffset(swipeDir.X * pull, swipeDir.Y * pull)
						local limit = (swipeDir.X ~= 0 and W or H) * 0.35
						body.GroupTransparency = math.clamp(pull / (limit * 2), 0, 0.6)
					end
				end)
			)
			table.insert(
				dragConns,
				UserInputService.InputEnded:Connect(function(ended)
					if isPress(ended) then
						finishDrag()
					end
				end)
			)
			refreshClose()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 and Config.RightClickDismiss then
			dismiss("click")
		end
	end)

	hit.MouseEnter:Connect(function()
		setHover(hit, true)
	end)
	hit.MouseLeave:Connect(function()
		setHover(hit, false)
	end)

	----------------------------------------------------------------------------
	-- tick (timer central) e registro
	----------------------------------------------------------------------------
	addTicker(handle, function(dt)
		if closed or persistent or dragging or (hovering and Config.PauseOnHover) then
			return
		end
		elapsed += dt
		local alpha = math.clamp(elapsed / math.max(duration, 0.05), 0, 1)
		if alpha >= 1 then
			dismiss("timeout")
			return
		end
		if math.abs(alpha - lastShown) >= 0.004 then
			lastShown = alpha
			progressImpl.Set(Config.ProgressFill and alpha or (1 - alpha))
		end
	end)

	table.insert(active, handle)
	refreshFan(pos.name)
	updateBlur()
	playEnter()

	return handle
end

processQueue = function()
	local i = 1
	while i <= #queue do
		local entry = queue[i]
		if entry.cancelled then
			table.remove(queue, i)
		elseif countAt(entry.posName) < Config.MaxVisible then
			table.remove(queue, i)
			entry.proxy.real = Notify:Send(entry.opts, true)
		else
			i += 1
		end
	end
end

--------------------------------------------------------------------------------
-- ATALHOS
--------------------------------------------------------------------------------

local function shortcut(kind)
	return function(self, title, content, duration)
		return self:Send({
			Type = kind,
			Title = title,
			Content = content,
			Duration = duration,
		})
	end
end

Notify.Info = shortcut("Info")
Notify.Success = shortcut("Success")
Notify.Warning = shortcut("Warning")
Notify.Error = shortcut("Error")
Notify.Loading = shortcut("Loading") -- persistente até você atualizar/fechar

-- Notify:Custom(title, content, duration, color, icon)  ou  Notify:Custom({ ... })
function Notify:Custom(title, content, duration, color, icon)
	if type(title) == "table" then
		local o = table.clone(title)
		o.Type = "Custom"
		return self:Send(o)
	end
	return self:Send({
		Type = "Custom",
		Title = title,
		Content = content,
		Duration = duration,
		Color = color,
		Icon = icon,
	})
end

-- Notify:Task(opts, fn): mostra Loading, executa fn(handle) e vira Success/Error sozinho.
-- opts.Success / opts.Failure: string (título) ou tabela de campos a aplicar.
function Notify:Task(opts, fn)
	if type(opts) ~= "table" then
		opts = { Title = tostring(opts or "Working...") }
	end
	if type(fn) ~= "function" then
		return nil
	end
	local cfg = table.clone(opts)
	local successSpec, failureSpec = cfg.Success, cfg.Failure
	cfg.Success, cfg.Failure = nil, nil
	cfg.Type = "Loading"
	if cfg.Stack == nil then
		cfg.Stack = false
	end

	local handle = self:Send(cfg)

	local function outcome(spec, kind, title, content, duration)
		local o = { Type = kind, Title = title, Content = content, Duration = duration, Value = false, Buttons = {} }
		if type(spec) == "string" then
			o.Title = spec
		elseif type(spec) == "table" then
			for k, v in pairs(spec) do
				o[k] = v
			end
		end
		return o
	end

	task.spawn(function()
		local ok, result = pcall(fn, handle)
		if not handle.IsAlive() then
			return
		end
		if ok then
			handle.Update(outcome(successSpec, "Success", "Done", type(result) == "string" and result or "", 3))
		else
			handle.Update(outcome(failureSpec, "Error", "Failed", tostring(result), 5))
		end
	end)

	return handle
end

--------------------------------------------------------------------------------
-- CONTROLE POR ID
--------------------------------------------------------------------------------

function Notify:Get(id)
	local h = byId[id]
	if h and h.IsAlive() then
		return h
	end
	return nil
end

function Notify:Update(id, new)
	local h = self:Get(id)
	if h then
		h.Update(new)
	end
	return h
end

function Notify:Dismiss(id)
	local h = self:Get(id)
	if h then
		h.Dismiss()
		return true
	end
	return false
end

function Notify:Count()
	return #active, #queue
end

--------------------------------------------------------------------------------
-- CONFIGURAÇÃO EM TEMPO DE EXECUÇÃO
--------------------------------------------------------------------------------

function Notify:SetConfig(newConfig)
	if type(newConfig) ~= "table" then
		return
	end

	if newConfig.Theme ~= nil then
		Notify:SetTheme(newConfig.Theme)
	end

	local customColors = false
	for key, value in pairs(newConfig) do
		if key ~= "Theme" and Config[key] ~= nil then
			if key == "Side" then
				local pos = resolvePosition(value)
				if pos then
					Config.Side = pos.name
				end
			else
				Config[key] = value
				if THEME_KEY_SET[key] then
					customColors = true
				end
			end
		end
	end

	if customColors then
		Config.Theme = "Custom"
	end

	applySide()
	refreshAllFans()
end

function Notify:SetPosition(side)
	local pos = resolvePosition(side)
	if pos then
		Config.Side = pos.name
		applySide()
	end
end

function Notify:SetTheme(name)
	local theme, realName = lookup(Themes, name)
	if not theme then
		return
	end
	Config.Theme = realName
	for _, key in ipairs(THEME_KEYS) do
		local value = theme[key]
		if value == nil then
			value = Themes.Dark[key]
		end
		Config[key] = value
	end
end

function Notify:AddTheme(name, theme)
	if type(name) ~= "string" or type(theme) ~= "table" then
		return
	end
	local copy = {}
	for _, key in ipairs(THEME_KEYS) do
		copy[key] = theme[key]
	end
	Themes[name] = copy
end

function Notify:SetPreset(name)
	local preset = lookup(Presets, name)
	if not preset then
		return false
	end
	Notify:SetConfig(preset)
	return true
end

function Notify:AddPreset(name, preset)
	if type(name) == "string" and type(preset) == "table" then
		Presets[name] = table.clone(preset)
	end
end

function Notify:AddType(name, color)
	if type(name) == "string" and typeof(color) == "Color3" then
		Types[name] = color
	end
end

function Notify:SetIcon(kind, image)
	local k = resolveType(kind)
	Notify.Icons[k] = image or nil
end

function Notify:ListThemes()
	local list = {}
	for name in pairs(Themes) do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function Notify:ListPresets()
	local list = {}
	for name in pairs(Presets) do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

--------------------------------------------------------------------------------
-- LIMPEZA
--------------------------------------------------------------------------------

function Notify:ClearAll()
	for _, entry in ipairs(queue) do
		entry.cancelled = true
	end
	table.clear(queue)
	for _, item in ipairs(table.clone(active)) do
		item.Dismiss()
	end
end

function Notify:Destroy()
	for _, entry in ipairs(queue) do
		entry.cancelled = true
	end
	table.clear(queue)
	for _, item in ipairs(table.clone(active)) do
		item.Dismiss()
	end
	table.clear(active)
	table.clear(byId)
	table.clear(tickers)
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	if blurEffect then
		blurEffect:Destroy()
		blurEffect = nil
	end
	if gui then
		gui:Destroy()
	end
end

env.__DiserNotify = Notify

return Notify
