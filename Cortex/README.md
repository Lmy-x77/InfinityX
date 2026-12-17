# ◈ Cortex ESP Library

> **Cortex** is a modular ESP library for Roblox, designed to configure visual elements independently, reuse presets, and update properties without recreating each target.

<p align="center">
  <b>Highlight · Drawing · 2D Box · Corner Box · 3D Box · Tracer · Skeleton · Title · Distance · Player ESP · Object ESP</b>
</p>

---

## ◆ Table of Contents

- [Overview](#-overview)
- [Loading the Library](#-loading-the-library)
- [Quick Start](#-quick-start)
- [Creating an ESP](#-creating-an-esp)
- [Adding Targets](#-adding-targets)
- [Complete Configuration](#-complete-configuration)
- [Box Types](#-box-types)
- [Titles and Information](#-titles-and-information)
- [Highlight](#-highlight)
- [Tracer](#-tracer)
- [Skeleton](#-skeleton)
- [Player ESP](#-player-esp)
- [Live Updates](#-live-updates)
- [Target Management](#-target-management)
- [Destroying an ESP](#-destroying-an-esp)
- [Complete Examples](#-complete-examples)
- [Notes and Limitations](#-notes-and-limitations)

---

## ◈ Overview

Cortex lets you create separate ESP instances. Each instance has its own settings and target list.

### Features

| Feature | Description |
|---|---|
| **Highlight** | Native fill and outline highlighting |
| **Drawing** | On-screen elements rendered through the environment's `Drawing` API |
| **2D Box** | A rectangle around the target |
| **Corner Box** | A minimalist box made from segments at its four corners |
| **3D Box** | Projection of the 12 edges of a three-dimensional box |
| **Tracer** | A line connecting a screen origin to the target |
| **Skeleton** | Lines connecting parts of compatible R6/R15 rigs |
| **Title** | A name or custom text rendered with Drawing or BillboardGui |
| **Distance** | Distance displayed alongside the title |
| **Player ESP** | Automatic registration of player characters |
| **Object ESP** | Support for Models, BaseParts, and other Instances containing BaseParts |
| **Live options** | Update settings and colors while the library is running |
| **Cleanup** | Remove drawings, Highlights, BillboardGuis, and connections when an instance is destroyed |

---

## ◈ Loading the Library

Host the library file somewhere that provides its raw Lua source, then load it like this:

```lua
local Cortex = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/library/Cortex/source.lua"))()
```

The returned value is the library table. Use it to create one or more ESP instances with `Cortex:Create()`.

> **Important:** `loadstring` and `Drawing` are not standard APIs available in every Roblox context. Functionality depends on the execution environment being used.

---

## ◈ Quick Start

```lua
local Cortex = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/library/Cortex/source.lua"))()

local BossESP = Cortex:Create("BossESP", {
  Color = Color3.fromRGB(190, 75, 90),
  BoxType = "Corners",
  Highlight = true,

  Tracer = false,
  Skeleton = false,

  Title = true,
  TitleMode = "Drawing",
  ShowDistance = true
})

local Target = workspace:FindFirstChild("TrollPrism")

if Target then
  BossESP:Add(Target, {
    TitleText = "Troll Prism | Boss"
  })
end
```

The `BossESP` instance stores the target's configuration and visual state. You can add more targets to the same instance or create additional instances with different styles.

---

## ◈ Creating an ESP

### API

```lua
local EspObject = Cortex:Create(Name, Options)
```

| Parameter | Type | Description |
|---|---|---|
| `Name` | `string` | Identifier for the ESP instance |
| `Options` | `table` | Initial settings; any omitted option uses its default value |

The following alias is also available:

```lua
local EspObject = Cortex.new(Name, Options)
```

---

## ◈ Adding Targets

### `Add(Target, Options?)`

Adds an Instance to the ESP instance.

```lua
EspObject:Add(Target)
```

You can apply target-specific settings when adding it:

```lua
EspObject:Add(Target, {
  Color = Color3.fromRGB(255, 80, 80),
  TitleText = "Elite Enemy",
  BoxType = "3D"
})
```

If the target is already registered, `Add` returns its existing state. If options are provided, they are updated.

### `AddMany(Targets)`

Adds multiple targets at once and returns the number added.

```lua
local Folder = workspace:FindFirstChild("Enemies")

if Folder then
  EspObject:AddMany(Folder:GetChildren())
end
```

### Supported Target Types

The library collects BaseParts from:

- An individual `BasePart`;
- A `Model`;
- Other `Instance` objects that contain descendant `BasePart` objects.

Targets without BaseParts are not added.

---

## ◈ Complete Configuration

All options below can be passed to `Cortex:Create()` or updated with `SetOptions()`.

### General

| Option | Type | Default | Description |
|---|---|---:|---|
| `Enabled` | `boolean` | `true` | Enables or disables the instance |
| `Players` | `boolean` | `false` | Automatically registers players |
| `IncludeLocalPlayer` | `boolean` | `false` | Includes the local character when `Players = true` |
| `Color` | `Color3` | RGB(170, 110, 255) | Main color for Box, Tracer, Skeleton, and the default Highlight colors |
| `MaxDistance` | `number` | `math.huge` | Maximum distance at which elements are rendered |

### Box

| Option | Type | Default | Description |
|---|---|---:|---|
| `BoxType` | `string` | `"Corners"` | Box style: `"2D"`, `"Corners"`, `"Corner"`, `"3D"`, or `"None"` |
| `BoxThickness` | `number` | `1.5` | Line thickness |
| `BoxTransparency` | `number` | `1` | Line transparency; commonly used range: `0` to `1` |

### Tracer

| Option | Type | Default | Description |
|---|---|---:|---|
| `Tracer` | `boolean` | `false` | Enables the tracer line |
| `TracerOrigin` | `string` | `"Bottom"` | Origin: `"Bottom"`, `"Top"`, or `"Center"` |
| `TracerThickness` | `number` | `1.25` | Line thickness |
| `TracerTransparency` | `number` | `1` | Line transparency |

### Highlight

| Option | Type | Default | Description |
|---|---|---:|---|
| `Highlight` | `boolean` | `false` | Enables the native Highlight |
| `FillColor` | `Color3` or `nil` | `nil` | Fill color; `nil` uses `Color` |
| `OutlineColor` | `Color3` or `nil` | `nil` | Outline color; `nil` uses `Color` |
| `FillTransparency` | `number` | `0.82` | Fill transparency |
| `OutlineTransparency` | `number` | `0` | Outline transparency |
| `DepthMode` | `Enum.HighlightDepthMode` | `AlwaysOnTop` | Determines whether the Highlight is visible through objects |

Example:

```lua
EspObject:SetOptions({
  Highlight = true,
  FillColor = Color3.fromRGB(120, 50, 220),
  OutlineColor = Color3.fromRGB(210, 170, 255),
  FillTransparency = 0.8,
  OutlineTransparency = 0.05,
  DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
})
```

### Title

| Option | Type | Default | Description |
|---|---|---:|---|
| `Title` | `boolean` | `true` | Enables or disables the title |
| `TitleMode` | `string` | `"Drawing"` | Rendering mode: `"Drawing"` or `"Billboard"` |
| `TitleProperty` | `string` | `"DisplayName"` | Property used for player titles: `"DisplayName"` or `"Name"` |
| `TitleText` | `string` or `nil` | `nil` | Fixed/custom text; when set, it replaces the automatically selected name |
| `TitlePrefix` | `string` | `""` | Text added before the name |
| `TitleSuffix` | `string` | `""` | Text added after the name |
| `TitleColor` | `Color3` | RGB(245, 245, 250) | Text color |
| `TitleSize` | `number` | `13` | Text size |
| `TitleOffset` | `number` | `5` | Vertical spacing above the box in Drawing mode |
| `TitleOutline` | `boolean` | `true` | Enables the text outline |

Example:

```lua
EspObject:SetOptions({
  Title = true,
  TitleMode = "Drawing",
  TitleProperty = "Name",
  TitlePrefix = "[NPC] ",
  TitleSuffix = " | Elite",
  TitleColor = Color3.fromRGB(240, 220, 255),
  TitleSize = 14,
  TitleOffset = 7,
  TitleOutline = true
})
```

### Distance

| Option | Type | Default | Description |
|---|---|---:|---|
| `ShowDistance` | `boolean` | `false` | Adds the distance to the title |
| `DistanceUnit` | `string` | `"studs"` | Unit label displayed |
| `MaxDistance` | `number` | `math.huge` | Maximum rendering distance |

Example of the displayed text:

```text
Troll Prism  [125 studs]
```

### Skeleton

| Option | Type | Default | Description |
|---|---|---:|---|
| `Skeleton` | `boolean` | `false` | Enables the Skeleton |
| `SkeletonThickness` | `number` | `1.25` | Line thickness |
| `SkeletonTransparency` | `number` | `1` | Line transparency |

The connection mapping is designed for conventional R6 and R15 rigs.

---

## ◈ Box Types

Set the style using `BoxType`.

```lua
BoxType = "2D"
```

| Value | Appearance |
|---|---|
| `"2D"` | Full rectangle |
| `"Corners"` | Box made from segments at its four corners |
| `"Corner"` | Alias for `"Corners"` |
| `"3D"` | Box with 12 projected edges |
| `"None"` | No box |

The box is calculated from the target's bounds and projected onto the screen. The `Color`, `BoxThickness`, and `BoxTransparency` options control the appearance of its lines.

---

## ◈ Titles and Information

### Drawing

```lua
Title = true,
TitleMode = "Drawing"
```

The text is drawn on the screen and positioned above the target's projected bounds. This is useful when you want a visual element that is independent of BillboardGui.

### Billboard

```lua
Title = true,
TitleMode = "Billboard"
```

Creates a `BillboardGui` attached to the target's root part. The title follows the object in 3D space.

### Custom Text Per Target

```lua
EspObject:Add(Target, {
  TitleText = "Troll Prism | Boss"
})
```

### Automatic Name

For players, the library can use `DisplayName` or `Name`. For regular objects, it uses `Target.Name`.

```lua
TitleProperty = "DisplayName"
```

Prefixes and suffixes can be added to the name:

```lua
TitlePrefix = "[Boss] "
TitleSuffix = " | Dangerous"
```

---

## ◈ Highlight

Highlight uses Roblox's native `Highlight` instance.

```lua
Highlight = true,
FillTransparency = 0.82,
OutlineTransparency = 0,
DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
```

The colors can be configured separately:

```lua
FillColor = Color3.fromRGB(100, 40, 180),
OutlineColor = Color3.fromRGB(200, 150, 255)
```

If `FillColor` or `OutlineColor` is `nil`, the library uses the `Color` option instead.

---

## ◈ Tracer

```lua
Tracer = true,
TracerOrigin = "Bottom",
TracerThickness = 1.25,
TracerTransparency = 1
```

Available origins:

- `"Bottom"` — bottom-center of the screen;
- `"Top"` — top-center of the screen;
- `"Center"` — center of the screen.

The line ends at the center of the target's projected box and uses the main `Color` value.

---

## ◈ Skeleton

```lua
Skeleton = true,
SkeletonThickness = 1.25,
SkeletonTransparency = 1
```

The Skeleton uses standard rig part names:

- **R15:** Head, UpperTorso, LowerTorso, arms, hands, legs, and feet;
- **R6:** Head, Torso, arms, and legs.

Custom rigs may not contain all expected parts. In that case, segments that require missing parts are not drawn.

---

## ◈ Player ESP

Enable automatic player registration:

```lua
local PlayerESP = Cortex:Create("PlayerESP", {
  Players = true,
  IncludeLocalPlayer = false,

  BoxType = "Corners",
  Color = Color3.fromRGB(170, 110, 255),

  Highlight = true,
  Tracer = true,
  Skeleton = true,

  Title = true,
  TitleMode = "Drawing",
  TitleProperty = "DisplayName",
  ShowDistance = true
})
```

The library registers existing players and listens for player join, leave, and respawn events. When `Players` is disabled, the related connections are disconnected and automatically registered characters are removed.

---

## ◈ Live Updates

### `SetColor(Color3)`

Updates the instance's main color.

```lua
EspObject:SetColor(Color3.fromRGB(80, 180, 255))
```

The main color is used by Box, Tracer, Skeleton, and as the fallback for Highlight colors.

### `SetOptions(Options)`

Updates the instance's global options.

```lua
EspObject:SetOptions({
  BoxType = "3D",
  Tracer = true,
  Skeleton = false,
  Highlight = true,
  Color = Color3.fromRGB(80, 180, 255)
})
```

Options are merged with the existing settings: properties that are not mentioned remain unchanged.

### `Update(Target, Options)`

Updates the settings for a specific target. If the target has not been registered yet, `Update` attempts to add it.

```lua
EspObject:Update(Target, {
  Color = Color3.fromRGB(255, 80, 80),
  TitleText = "New Boss",
  BoxType = "Corners"
})
```

It can also receive a table of global options:

```lua
EspObject:Update({
  Tracer = true,
  ShowDistance = true
})
```

---

## ◈ Target Management

### `Remove(Target)`

Removes a target and destroys its associated visual elements.

```lua
EspObject:Remove(Target)
```

Returns `true` if the target was removed, or `false` if it was not registered.

### `Refresh()`

Refreshes the part list and part map for registered targets. It also removes targets that no longer have a Parent.

```lua
EspObject:Refresh()
```

Use this when a Model gains or loses parts while the library is running.

### `GetTargets()`

Returns an array containing the registered Instances.

```lua
local Targets = EspObject:GetTargets()

for _, Target in ipairs(Targets) do
  print(Target:GetFullName())
end
```

### `SetEnabled(Boolean)`

Enables or disables the entire instance.

```lua
EspObject:SetEnabled(false)
EspObject:SetEnabled(true)
```

When disabled, drawings and Highlights are hidden. The instance and its targets remain registered.

---

## ◈ Destroying an ESP

### `Destroy()`

Disconnects RenderStepped, disables automatic player registration, and removes the visual elements from all targets.

```lua
EspObject:Destroy()
```

After destroying an instance, create a new one with `Cortex:Create()` if you need to use it again.

---

## ◈ Complete Examples

### Boss ESP

```lua
local Cortex = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/library/Cortex/source.lua"))()

local BossESP = Cortex:Create("BossESP", {
  Color = Color3.fromRGB(190, 75, 90),
  BoxType = "Corners",
  BoxThickness = 1.5,

  Highlight = true,
  FillColor = Color3.fromRGB(190, 75, 90),
  OutlineColor = Color3.fromRGB(255, 120, 120),
  FillTransparency = 0.85,
  OutlineTransparency = 0,

  Tracer = false,
  Skeleton = false,

  Title = true,
  TitleMode = "Drawing",
  TitleColor = Color3.fromRGB(245, 245, 250),
  TitleSize = 13,
  ShowDistance = true,
  MaxDistance = 1500
})

local Target = workspace:FindFirstChild("TrollPrism")

if Target then
  BossESP:Add(Target, {
    TitleText = "Troll Prism | Boss"
  })
end
```

### ESP for Multiple Objects

```lua
local Cortex = loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/library/Cortex/source.lua"))()

local ObjectESP = Cortex:Create("ObjectESP", {
  BoxType = "2D",
  Color = Color3.fromRGB(80, 180, 255),

  Highlight = false,
  Tracer = true,
  TracerOrigin = "Bottom",

  Title = true,
  TitleMode = "Drawing",
  TitlePrefix = "[Object] ",
  ShowDistance = true
})

local Folder = workspace:FindFirstChild("Objects")

if Folder then
  ObjectESP:AddMany(Folder:GetChildren())
end
```

### Changing the Style at Runtime

```lua
BossESP:SetOptions({
  BoxType = "3D",
  Tracer = true,
  TracerOrigin = "Center",
  Color = Color3.fromRGB(120, 80, 255)
})

BossESP:Update(Target, {
  TitleText = "Updated Boss",
  TitleColor = Color3.fromRGB(255, 220, 100)
})
```

### Cleanup

```lua
BossESP:Remove(Target)
BossESP:Destroy()
```

---

## ◈ Notes and Limitations

- The library is written in Luau and uses common Roblox APIs, as well as the `Drawing` API when available.
- `Drawing` is specific to certain execution environments; it is not part of the standard Roblox Studio API.
- `loadstring` support depends on the environment and its available permissions.
- Box projection uses the target's bounds. Highly irregular Models may produce boxes that are larger than their visible silhouette.
- Skeleton rendering depends on part names compatible with R6/R15 rigs.
- Distance is calculated in studs from the local character; if a RootPart is unavailable, the camera position is used instead.
- `MaxDistance` limits ESP rendering but does not remove the target from the target list.
- A target-specific `TitleText` takes priority over the automatically selected name, prefix, and suffix.
- `SetOptions()` changes the global configuration. Target-specific options stored on each target may override the corresponding global values.
- `Destroy()` is the recommended method for shutting down an instance and releasing its resources.

---

<p align="center">
  <b>◈ Cortex ESP Library</b><br>
  Modular · Configurable · Lightweight
</p>
