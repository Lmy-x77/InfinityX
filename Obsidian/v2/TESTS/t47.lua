local cloneref = (cloneref or clonereference or function(instance: any)
    return instance
end)
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local SoundService: SoundService = cloneref(game:GetService("SoundService"))
local UserInputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))
local HttpService: HttpService = cloneref(game:GetService("HttpService"))
local TeleportService: TeleportService = cloneref(game:GetService("TeleportService"))

local getgenv = getgenv or function()
    return shared
end
local setclipboard = setclipboard or nil
local protectgui = protectgui or (syn and syn.protect_gui) or function() end
local gethui = gethui or function()
    return CoreGui
end

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

--// Notify (InfinityX) \\--
local LibNotify
do
    local Loaded, Result = pcall(function()
        return loadstring(game:HttpGet("https://raw.githubusercontent.com/Lmy-x77/InfinityX/refs/heads/library/NotifyLib/source.lua"))()
    end)

    if Loaded and typeof(Result) == "table" then
        LibNotify = Result

        pcall(function()
            LibNotify:AddTheme("InfinityX", {
                Background = Color3.fromRGB(16, 15, 22),
                BackgroundTransparency = 0,
                StrokeColor = Color3.fromRGB(170, 140, 220),
                StrokeTransparency = 0.78,
                GlyphColor = Color3.fromRGB(14, 12, 20),
                TitleColor = Color3.fromRGB(240, 235, 255),
                TextColor = Color3.fromRGB(165, 158, 185),
                Sheen = 0.04,
                Tint = 0.1,
                Palette = {
                    Info = Color3.fromRGB(170, 140, 220),
                    Success = Color3.fromRGB(120, 220, 160),
                    Warning = Color3.fromRGB(240, 190, 90),
                    Error = Color3.fromRGB(240, 100, 120),
                    Loading = Color3.fromRGB(190, 160, 255),
                    Custom = Color3.fromRGB(210, 180, 255),
                },
            })
            LibNotify:SetTheme("InfinityX")
            LibNotify:SetConfig({
                CornerRadius = 10,
                IconStyle = "Soft",
                ProgressStyle = "Bar",
                AnimationIn = "Slide",
                Width = 300,
                Duration = 5,
                CloseButton = true,
            })
        end)
    end
end

local Labels = {}
local Buttons = {}
local Toggles = {}
local Options = {}
local Tooltips = {}

local BaseURL = "https://raw.githubusercontent.com/deividcomsono/Obsidian/refs/heads/main/"
local CustomImageManager = {}
local CustomImageManagerAssets = {
    TransparencyTexture = {
        RobloxId = 139785960036434,
        Path = "Obsidian/assets/TransparencyTexture.png",
        URL = BaseURL .. "assets/TransparencyTexture.png",

        Id = nil,
    },

    SaturationMap = {
        RobloxId = 4155801252,
        Path = "Obsidian/assets/SaturationMap.png",
        URL = BaseURL .. "assets/SaturationMap.png",

        Id = nil,
    },
}
do
    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then
            return
        end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                makefolder(TraversedPath .. Segment)
            end

            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    function CustomImageManager.AddAsset(
        AssetName: string,
        RobloxAssetId: number,
        URL: string,
        ForceRedownload: boolean?
    )
        if CustomImageManagerAssets[AssetName] ~= nil then
            error(string.format("Asset %q already exists", AssetName))
        end

        assert(typeof(RobloxAssetId) == "number", "RobloxAssetId must be a number")

        CustomImageManagerAssets[AssetName] = {
            RobloxId = RobloxAssetId,
            Path = string.format("Obsidian/custom_assets/%s", AssetName),
            URL = URL,

            Id = nil,
        }

        CustomImageManager.DownloadAsset(AssetName, ForceRedownload)
    end

    function CustomImageManager.GetAsset(AssetName: string)
        if not CustomImageManagerAssets[AssetName] then
            return nil
        end

        local AssetData = CustomImageManagerAssets[AssetName]
        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", AssetData.RobloxId)

        if getcustomasset then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)

            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function CustomImageManager.DownloadAsset(AssetName: string, ForceRedownload: boolean?)
        if not getcustomasset or not writefile or not isfile then
            return false, "missing functions"
        end

        local AssetData = CustomImageManagerAssets[AssetName]

        RecursiveCreatePath(AssetData.Path, true)

        if ForceRedownload ~= true and isfile(AssetData.Path) then
            return true, nil
        end

        local success, errorMessage = pcall(function()
            writefile(AssetData.Path, game:HttpGet(AssetData.URL))
        end)

        return success, errorMessage
    end

    for AssetName, _ in CustomImageManagerAssets do
        CustomImageManager.DownloadAsset(AssetName)
    end
end

local Library = {
    LocalPlayer = LocalPlayer,
    DevicePlatform = nil,
    IsMobile = false,
    IsRobloxFocused = true,

    ScreenGui = nil,

    SearchText = "",
    Searching = false,
    GlobalSearch = true,
    LastSearchTab = nil,

    ActiveTab = nil,
    Tabs = {},
    TabButtons = {},
    DependencyBoxes = {},

    KeybindFrame = nil,
    KeybindContainer = nil,
    KeybindToggles = {},

    Notifications = {},
    Dialogues = {},
    ActiveDialog = nil,

    Corners = {},

    ToggleKeybind = Enum.KeyCode.RightControl,
    TweenInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    NotifyTweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),

    Toggled = false,
    Unloaded = false,
    StartTime = os.clock(),

    Labels = Labels,
    Buttons = Buttons,
    Toggles = Toggles,
    Options = Options,

    NotifySide = "Right",
    ShowCustomCursor = true,
    ForceCheckbox = false,
    ShowToggleFrameInKeybinds = true,
    NotifyOnError = false,

    CantDragForced = false,

    PendingEntrances = {},
    PendingTabEntrances = {},
    ActiveEntranceTweens = {},
    Introing = false,
    HasShownOnce = false,

    Signals = {},
    UnloadSignals = {},

    OriginalMinSize = Vector2.new(480, 360),
    MinSize = Vector2.new(480, 360),
    DPIScale = 1,
    CornerRadius = 4,

    IsLightTheme = false,
    Scheme = {
      BackgroundColor = Color3.fromRGB(10, 10, 12),
      MainColor = Color3.fromRGB(20, 20, 24),
      AccentColor = Color3.fromRGB(170, 140, 220),
      OutlineColor = Color3.fromRGB(45, 45, 55),
      FontColor = Color3.fromRGB(235, 235, 255),
      Font = Font.fromEnum(Enum.Font.Code),
    
      RedColor = Color3.fromRGB(255, 70, 70),
      DarkColor = Color3.fromRGB(5, 5, 8),
      WhiteColor = Color3.fromRGB(255, 255, 255),
    },

    Registry = {},
    Scales = {},

    ImageManager = CustomImageManager,
}

local UI_CONFIG = {
    WindowPadding = 10,
    GroupboxPadding = 7,
    ElementSpacing = 8,
    CornerRadius = 6,
    HeaderHeight = 35,
    AnimTime = 0.18,

    --// Window Entrance
    IntroWidth = 480,
    IntroHeight = 330,

    MobileIntroWidth = 360,
    MobileIntroHeight = 250,
    MobileWindowScale = 0.90,
    MobileSplashScale = 0.85,

    IntroLineDuration = 0.45,
    IntroRevealDuration = 0.7,
    IntroLogoDuration = 1.0,
    IntroLetterDelay = 0.04,
    IntroLetterDuration = 0.5,
    IntroBarShowDuration = 0.55,
    IntroLoadingDuration = 2.2,
    IntroBarHideDuration = 0.5,
    IntroExpandDuration = 0.85,
    IntroBrandFadeDuration = 0.7,

    IntroLineHold = 0.12,
    IntroLogoFlyDuration = 0.8,
}

local NavigationConfig = {
    SidebarWidth = 56,
    IconSize = 20,
    TabButtonHeight = 40,
    TabSpacing = 10,
    IndicatorWidth = 3,
    HeaderHeight = 49,
    ActiveIconTransparency = 0,
    InactiveIconTransparency = 0.6,
    HoverIconTransparency = 0.25,
    AnimationTime = 0.15,
    SidebarTopPadding = 16,
    SidebarBottomPadding = 16,
    HeaderButtonSize = 28,
}

if RunService:IsStudio() then
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        Library.IsMobile = true
        Library.OriginalMinSize = Vector2.new(480, 240)
    else
        Library.IsMobile = false
        Library.OriginalMinSize = Vector2.new(480, 360)
    end
else
    pcall(function()
        Library.DevicePlatform = UserInputService:GetPlatform()
    end)
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
    Library.OriginalMinSize = Library.IsMobile and Vector2.new(480, 240) or Vector2.new(480, 360)
end

local Templates = {
    --// UI \\-
    Frame = {
        BorderSizePixel = 0,
    },
    ImageLabel = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    },
    ImageButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
    },
    ScrollingFrame = {
        BorderSizePixel = 0,
    },
    TextLabel = {
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
    },
    TextBox = {
        BorderSizePixel = 0,
        FontFace = "Font",
        PlaceholderColor3 = function()
            local H, S, V = Library.Scheme.FontColor:ToHSV()
            return Color3.fromHSV(H, S, V / 2)
        end,
        Text = "",
        TextColor3 = "FontColor",
    },
    UIListLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder,
    },
    UIStroke = {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    },

    --// Library \\--
    Window = {
        Title = "No Title",
        HubTitle = nil,
        ScriptVersion = "",
        Footer = "No Footer",
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.fromOffset(880, 620),
        IconSize = UDim2.fromOffset(30, 30),
        AutoShow = true,
        Center = true,
        Resizable = true,
        SearchbarSize = UDim2.fromScale(1, 1),
        GlobalSearch = false,
        CornerRadius = 10,
        NotifySide = "Right",
        ShowCustomCursor = true,
        Font = Enum.Font.Code,
        ToggleKeybind = Enum.KeyCode.RightControl,
        MobileButtonsSide = "Left",
        UnlockMouseWhileOpen = true,

        InfoTab = false,

        EnableSidebarResize = false,
        EnableCompacting = false,
        DisableCompactingSnap = false,
        SidebarCompacted = false,
        MinContainerWidth = 256,

        --// Snapping \\--
        MinSidebarWidth = 128,
        SidebarCompactWidth = 48,
        SidebarCollapseThreshold = 0.5,

        --// Dragging \\--
        CompactWidthActivation = 128,
    },
    Dialog = {
        Title = "Dialog",
        Description = "Description",
        AutoDismiss = true,
        OutsideClickDismiss = true,
        FooterButtons = {}
    },
    Toggle = {
        Text = "Toggle",
        Default = false,

        Callback = function() end,
        Changed = function() end,

        Risky = false,
        Disabled = false,
        Visible = true,
        Settings = false,
    },
    Input = {
        Text = "Input",
        Default = "",
        Finished = false,
        Numeric = false,
        ClearTextOnFocus = true,
        Placeholder = "",
        AllowEmpty = true,
        EmptyReset = "---",

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Slider = {
        Text = "Slider",
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,

        Prefix = "",
        Suffix = "",

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Dropdown = {
        Values = {},
        DisabledValues = {},
        Multi = false,
        MaxVisibleDropdownItems = 8,

        Callback = function() end,
        Changed = function() end,

        Disabled = false,
        Visible = true,
    },
    Viewport = {
        Object = nil,
        Camera = nil,
        Clone = true,
        AutoFocus = true,
        Interactive = false,
        Height = 200,
        Visible = true,
    },
    Image = {
        Image = "",
        Transparency = 0,
        BackgroundTransparency = 0,
        Color = Color3.new(1, 1, 1),
        RectOffset = Vector2.zero,
        RectSize = Vector2.zero,
        ScaleType = Enum.ScaleType.Fit,
        Height = 200,
        Visible = true,
    },
    Video = {
        Video = "",
        Looped = false,
        Playing = false,
        Volume = 1,
        Height = 200,
        Visible = true,
    },
    UIPassthrough = {
        Instance = nil,
        Height = 24,
        Visible = true,
    },

    --// Addons \\-
    KeyPicker = {
        Text = "KeyPicker",
        Default = "None",
        DefaultModifiers = {},
        Mode = "Toggle",
        Modes = { "Always", "Toggle", "Hold" },
        SyncToggleState = false,

        Callback = function() end,
        ChangedCallback = function() end,
        Changed = function() end,
        Clicked = function() end,
    },
    ColorPicker = {
        Default = Color3.new(1, 1, 1),

        Callback = function() end,
        Changed = function() end,
    },
}

local Places = {
    Bottom = { 0, 1 },
    Right = { 1, 0 },
}
local Sizes = {
    Left = { 0.5, 1 },
    Right = { 0.5, 1 },
}

--// Scheme Functions \\--
local SchemeReplaceAlias = {
    RedColor = "Red",
    WhiteColor = "White",
    DarkColor = "Dark"
}

local SchemeAlias = {
    Red = "RedColor",
    White = "WhiteColor",
    Dark = "DarkColor"
}

local function GetSchemeValue(Index)
    if not Index then
        return nil
    end

    local ReplaceAliasIndex = SchemeReplaceAlias[Index]
    if ReplaceAliasIndex and Library.Scheme[ReplaceAliasIndex] ~= nil then
        Library.Scheme[Index] = Library.Scheme[ReplaceAliasIndex]
        Library.Scheme[ReplaceAliasIndex] = nil

        return Library.Scheme[Index]
    end

    local AliasIndex = SchemeAlias[Index]
    if AliasIndex and Library.Scheme[AliasIndex] ~= nil then
        warn(string.format("Scheme Value %q is deprecated, please use %q instead.", Index, AliasIndex))
        return Library.Scheme[AliasIndex]
    end

    return Library.Scheme[Index]
end

--// Basic Functions \\--
local function WaitForEvent(Event, Timeout, Condition)
    local Bindable = Instance.new("BindableEvent")
    local Connection = Event:Once(function(...)
        if not Condition or typeof(Condition) == "function" and Condition(...) then
            Bindable:Fire(true)
        else
            Bindable:Fire(false)
        end
    end)
    task.delay(Timeout, function()
        Connection:Disconnect()
        Bindable:Fire(false)
    end)

    local Result = Bindable.Event:Wait()
    Bindable:Destroy()

    return Result
end

local function IsMouseInput(Input: InputObject, IncludeM2: boolean?)
    return Input.UserInputType == Enum.UserInputType.MouseButton1
        or (IncludeM2 == true and Input.UserInputType == Enum.UserInputType.MouseButton2)
        or Input.UserInputType == Enum.UserInputType.Touch
end
local function IsClickInput(Input: InputObject, IncludeM2: boolean?)
    return IsMouseInput(Input, IncludeM2)
        and Input.UserInputState == Enum.UserInputState.Begin
        and Library.IsRobloxFocused
end
local function IsHoverInput(Input: InputObject)
    return (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch)
        and Input.UserInputState == Enum.UserInputState.Change
end
local function IsDragInput(Input: InputObject, IncludeM2: boolean?)
    return IsMouseInput(Input, IncludeM2)
        and (Input.UserInputState == Enum.UserInputState.Begin or Input.UserInputState == Enum.UserInputState.Change)
        and Library.IsRobloxFocused
end

local function GetTableSize(Table: { [any]: any })
    local Size = 0

    for _, _ in Table do
        Size += 1
    end

    return Size
end
local function StopTween(Tween: TweenBase)
    if not (Tween and Tween.PlaybackState == Enum.PlaybackState.Playing) then
        return
    end

    Tween:Cancel()
end
local function Trim(Text: string)
    return Text:match("^%s*(.-)%s*$")
end
local function Round(Value, Rounding)
    assert(Rounding >= 0, "Invalid rounding number.")

    if Rounding == 0 then
        return math.floor(Value)
    end

    return tonumber(string.format("%." .. Rounding .. "f", Value))
end

local function GetPlayers(ExcludeLocalPlayer: boolean?)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)
        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(Player1, Player2)
        return Player1.Name:lower() < Player2.Name:lower()
    end)

    return PlayerList
end
local function GetTeams()
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(Team1, Team2)
        return Team1.Name:lower() < Team2.Name:lower()
    end)

    return TeamList
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in Library.DependencyBoxes do
        Depbox:Update(true)
    end

    if Library.Searching then
        Library:UpdateSearch(Library.SearchText)
    end
end

local function CheckDepbox(Box, Search)
    local VisibleElements = 0

    for _, ElementInfo in Box.Elements do
        if ElementInfo.Type == "Divider" then
            ElementInfo.Holder.Visible = false
            continue
        elseif ElementInfo.SubButton then
            --// Check if any of the Buttons Name matches with Search
            local Visible = false

            --// Check if Search matches Element's Name and if Element is Visible
            if ElementInfo.Text:lower():match(Search) and ElementInfo.Visible then
                Visible = true
            else
                ElementInfo.Base.Visible = false
            end
            if ElementInfo.SubButton.Text:lower():match(Search) and ElementInfo.SubButton.Visible then
                Visible = true
            else
                ElementInfo.SubButton.Base.Visible = false
            end
            ElementInfo.Holder.Visible = Visible
            if Visible then
                VisibleElements += 1
            end

            continue
        end

        --// Check if Search matches Element's Name and if Element is Visible
       if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
            ElementInfo.Holder.Visible = true
            VisibleElements += 1
        else
            ElementInfo.Holder.Visible = false
        end
    end

    for _, Depbox in Box.DependencyBoxes do
        if not Depbox.Visible then
            continue
        end

        VisibleElements += CheckDepbox(Depbox, Search)
    end

    Box.Holder.Visible = VisibleElements > 0
    return VisibleElements
end
local function RestoreDepbox(Box)
    for _, ElementInfo in Box.Elements do
        ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

        if ElementInfo.SubButton then
            ElementInfo.Base.Visible = ElementInfo.Visible
            ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
        end
    end

    Box:Resize()
    Box.Holder.Visible = true

    for _, Depbox in Box.DependencyBoxes do
        if not Depbox.Visible then
            continue
        end

        RestoreDepbox(Depbox)
    end
end

local function ApplySearchToTab(Tab, Search)
    if not Tab then
        return
    end

    local HasVisible = false

    --// Loop through Groupboxes to get Elements Info
    for _, Groupbox in Tab.Groupboxes do
        local VisibleElements = 0

        for _, ElementInfo in Groupbox.Elements do
            if ElementInfo.Type == "Divider" then
                ElementInfo.Holder.Visible = false
                continue
            elseif ElementInfo.SubButton then
                --// Check if any of the Buttons Name matches with Search
                local Visible = false

                --// Check if Search matches Element's Name and if Element is Visible
                if ElementInfo.Text:lower():match(Search) and ElementInfo.Visible then
                    Visible = true
                else
                    ElementInfo.Base.Visible = false
                end
                if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                    Visible = true
                else
                    ElementInfo.SubButton.Base.Visible = false
                end
                ElementInfo.Holder.Visible = Visible
                if Visible then
                    VisibleElements += 1
                end

                continue
            end

            --// Check if Search matches Element's Name and if Element is Visible
            if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                ElementInfo.Holder.Visible = true
                VisibleElements += 1
            else
                ElementInfo.Holder.Visible = false
            end
        end

        for _, Tabbox in (Groupbox.NestedTabboxes or {}) do
            local VisibleTabs = 0
            local TabVisibleElements = {}

            for _, SubTab in Tabbox.Tabs do
                TabVisibleElements[SubTab] = 0

                for _, ElementInfo in SubTab.Elements do
                    if ElementInfo.Type == "Divider" then
                        ElementInfo.Holder.Visible = false
                        continue
                    elseif ElementInfo.SubButton then
                        local Visible = false
                        if ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                            Visible = true
                        else
                            ElementInfo.Base.Visible = false
                        end
                        if ElementInfo.SubButton.Text:lower():find(Search, 1, true) and ElementInfo.SubButton.Visible then
                            Visible = true
                        else
                            ElementInfo.SubButton.Base.Visible = false
                        end
                        ElementInfo.Holder.Visible = Visible
                        if Visible then
                            TabVisibleElements[SubTab] += 1
                        end
                        continue
                    end

                    if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                        ElementInfo.Holder.Visible = true
                        TabVisibleElements[SubTab] += 1
                    else
                        ElementInfo.Holder.Visible = false
                    end
                end
            end

            for SubTab, Visible in TabVisibleElements do
                SubTab.ButtonHolder.Visible = Visible > 0
                if Visible > 0 then
                    VisibleTabs += 1
                    VisibleElements += Visible

                    if Tabbox.ActiveTab == SubTab then
                        SubTab:Resize()
                    elseif Tabbox.ActiveTab and TabVisibleElements[Tabbox.ActiveTab] == 0 then
                        SubTab:Show()
                    end
                end
            end

            Tabbox.BoxHolder.Visible = VisibleTabs > 0
        end

        for _, Depbox in Groupbox.DependencyBoxes do
            if not Depbox.Visible then
                continue
            end

            VisibleElements += CheckDepbox(Depbox, Search)
        end

        --// Update Groupbox Size and Visibility if found any element
        if VisibleElements > 0 then
            if Groupbox.Collapsible and Groupbox.Collapsed then
                if Groupbox.PreSearchCollapsed == nil then
                    Groupbox.PreSearchCollapsed = true
                end
                Groupbox:SetCollapsed(false, true)
            end

            Groupbox:Resize()
            HasVisible = true
        end
        Groupbox.BoxHolder.Visible = VisibleElements > 0
    end

    for _, Tabbox in Tab.Tabboxes do
        local VisibleTabs = 0
        local VisibleElements = {}

        for _, SubTab in Tabbox.Tabs do
            VisibleElements[SubTab] = 0

            for _, ElementInfo in SubTab.Elements do
                if ElementInfo.Type == "Divider" then
                    ElementInfo.Holder.Visible = false
                    continue
                elseif ElementInfo.SubButton then
                    --// Check if any of the Buttons Name matches with Search
                    local Visible = false

                    --// Check if Search matches Element's Name and if Element is Visible
                    if ElementInfo.Text:lower():match(Search) and ElementInfo.Visible then
                        Visible = true
                    else
                        ElementInfo.Base.Visible = false
                    end
                    if ElementInfo.SubButton.Text:lower():match(Search) and ElementInfo.SubButton.Visible then
                        Visible = true
                    else
                        ElementInfo.SubButton.Base.Visible = false
                    end
                    ElementInfo.Holder.Visible = Visible
                    if Visible then
                        VisibleElements[SubTab] += 1
                    end

                    continue
                end

                --// Check if Search matches Element's Name and if Element is Visible
                if ElementInfo.Text and ElementInfo.Text:lower():find(Search, 1, true) and ElementInfo.Visible then
                    ElementInfo.Holder.Visible = true
                    VisibleElements[SubTab] += 1
                else
                    ElementInfo.Holder.Visible = false
                end
            end

            for _, Depbox in SubTab.DependencyBoxes do
                if not Depbox.Visible then
                    continue
                end

                VisibleElements[SubTab] += CheckDepbox(Depbox, Search)
            end
        end

        for SubTab, Visible in VisibleElements do
            SubTab.ButtonHolder.Visible = Visible > 0
            if Visible > 0 then
                VisibleTabs += 1
                HasVisible = true

                if Tabbox.ActiveTab == SubTab then
                    SubTab:Resize()
                elseif Tabbox.ActiveTab and VisibleElements[Tabbox.ActiveTab] == 0 then
                    SubTab:Show()
                end
            end
        end

        --// Update Tabbox Visibility if any visible
        Tabbox.BoxHolder.Visible = VisibleTabs > 0
    end

    return HasVisible
end
local function ResetTab(Tab)
    if not Tab then
        return
    end

    for _, Groupbox in Tab.Groupboxes do
        for _, ElementInfo in Groupbox.Elements do
            ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

            if ElementInfo.SubButton then
                ElementInfo.Base.Visible = ElementInfo.Visible
                ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
            end
        end

        for _, Tabbox in (Groupbox.NestedTabboxes or {}) do
            for _, SubTab in Tabbox.Tabs do
                for _, ElementInfo in SubTab.Elements do
                    ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

                    if ElementInfo.SubButton then
                        ElementInfo.Base.Visible = ElementInfo.Visible
                        ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
                    end
                end

                SubTab.ButtonHolder.Visible = true
            end

            if Tabbox.ActiveTab then
                Tabbox.ActiveTab:Resize()
            end
            Tabbox.BoxHolder.Visible = true
        end

        for _, Depbox in Groupbox.DependencyBoxes do
            if not Depbox.Visible then
                continue
            end

            RestoreDepbox(Depbox)
        end

        if Groupbox.PreSearchCollapsed ~= nil then
            Groupbox:SetCollapsed(Groupbox.PreSearchCollapsed, true)
            Groupbox.PreSearchCollapsed = nil
        end

        Groupbox:Resize()
        Groupbox.BoxHolder.Visible = true
    end

    for _, Tabbox in Tab.Tabboxes do
        for _, SubTab in Tabbox.Tabs do
            for _, ElementInfo in SubTab.Elements do
                ElementInfo.Holder.Visible = typeof(ElementInfo.Visible) == "boolean" and ElementInfo.Visible or true

                if ElementInfo.SubButton then
                    ElementInfo.Base.Visible = ElementInfo.Visible
                    ElementInfo.SubButton.Base.Visible = ElementInfo.SubButton.Visible
                end
            end

            for _, Depbox in SubTab.DependencyBoxes do
                if not Depbox.Visible then
                    continue
                end

                RestoreDepbox(Depbox)
            end

            SubTab.ButtonHolder.Visible = true
        end

        if Tabbox.ActiveTab then
            Tabbox.ActiveTab:Resize()
        end
        Tabbox.BoxHolder.Visible = true
    end
end

function Library:UpdateSearch(SearchText)
    Library.SearchText = SearchText

    local TabsToReset = {}

    if Library.GlobalSearch then
        for _, Tab in Library.Tabs do
            if typeof(Tab) == "table" and not Tab.IsKeyTab then
                table.insert(TabsToReset, Tab)
            end
        end
    elseif Library.LastSearchTab and typeof(Library.LastSearchTab) == "table" then
        table.insert(TabsToReset, Library.LastSearchTab)
    end

    for _, Tab in ipairs(TabsToReset) do
        ResetTab(Tab)
    end

    local Search = Trim(SearchText):lower()
    if Search == "" then
        Library.Searching = false
        Library.LastSearchTab = nil
        return
    end
    if not Library.GlobalSearch and Library.ActiveTab and Library.ActiveTab.IsKeyTab then
        Library.Searching = false
        Library.LastSearchTab = nil
        return
    end

    Library.Searching = true

    local TabsToSearch = {}

    if Library.GlobalSearch then
        TabsToSearch = TabsToReset
        if #TabsToSearch == 0 then
            for _, Tab in Library.Tabs do
                if typeof(Tab) == "table" and not Tab.IsKeyTab then
                    table.insert(TabsToSearch, Tab)
                end
            end
        end
    elseif Library.ActiveTab then
        table.insert(TabsToSearch, Library.ActiveTab)
    end

    local FirstVisibleTab = nil
    local ActiveHasVisible = false

    for _, Tab in ipairs(TabsToSearch) do
        local HasVisible = ApplySearchToTab(Tab, Search)
        if HasVisible then
            if not FirstVisibleTab then
                FirstVisibleTab = Tab
            end
            if Tab == Library.ActiveTab then
                ActiveHasVisible = true
            end
        end
    end

    if Library.GlobalSearch then
        if ActiveHasVisible and Library.ActiveTab then
            Library.ActiveTab:RefreshSides()
        elseif FirstVisibleTab then
            local SearchMarker = SearchText
            task.defer(function()
                if Library.SearchText ~= SearchMarker then
                    return
                end

                if Library.ActiveTab ~= FirstVisibleTab then
                    FirstVisibleTab:Show()
                end
            end)
        end
        Library.LastSearchTab = nil
    else
        Library.LastSearchTab = Library.ActiveTab
    end
end

function Library:AddToRegistry(Instance, Properties)
    Library.Registry[Instance] = Properties
end

function Library:RemoveFromRegistry(Instance)
    Library.Registry[Instance] = nil
end

function Library:UpdateColorsUsingRegistry()
    for Instance, Properties in Library.Registry do
        for Property, Index in Properties do
            local SchemeValue = GetSchemeValue(Index)

            if SchemeValue or typeof(Index) == "function" then
                Instance[Property] = SchemeValue or Index()
            end
        end
    end
end

function Library:SetDPIScale(DPIScale: number)
    Library.DPIScale = DPIScale / 100
    Library.MinSize = Library.OriginalMinSize * Library.DPIScale

    for _, UIScale in Library.Scales do
        local ScaleMultiplier = 1

        if UIScale == Library.MainFrameScale and Library.IsMobile then
            ScaleMultiplier = UI_CONFIG.MobileWindowScale
        end

        UIScale.Scale = Library.DPIScale * ScaleMultiplier
    end

    for _, Option in Options do
        if Option.Type == "Dropdown" then
            Option:RecalculateListSize()
        end
    end

    for _, Notification in Library.Notifications do
        Notification:Resize()
    end
end

function Library:GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal)
    local ConnectionType = typeof(Connection)
    if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
        table.insert(Library.Signals, Connection)
    end

    return Connection
end

function IsValidCustomIcon(Icon: string)
    return typeof(Icon) == "string"
        and (Icon:match("rbxasset") or Icon:match("roblox%.com/asset/%?id=") or Icon:match("rbxthumb://type="))
end

type Icon = {
    Url: string,
    Id: number,
    IconName: string,
    ImageRectOffset: Vector2,
    ImageRectSize: Vector2,
}

type IconModule = {
    Icons: { string },
    GetAsset: (Name: string) -> Icon?,
}

local FetchIcons, Icons = pcall(function()
    return (loadstring(
        game:HttpGet("https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua")
    ) :: () -> IconModule)()
end)

function Library:GetIcon(IconName: string)
    if not FetchIcons then
        return
    end

    local Success, Icon = pcall(Icons.GetAsset, IconName)
    if not Success then
        return
    end
    return Icon
end

function Library:GetCustomIcon(IconName: string)
    if not IsValidCustomIcon(IconName) then
        return Library:GetIcon(IconName)
    else
        return {
            Url = IconName,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            Custom = true,
        }
    end
end

function Library:Validate(Table: { [string]: any }, Template: { [string]: any }): { [string]: any }
    if typeof(Table) ~= "table" then
        return Template
    end

    for k, v in Template do
        if typeof(k) == "number" then
            continue
        end

        if typeof(v) == "table" then
            Table[k] = Library:Validate(Table[k], v)
        elseif Table[k] == nil then
            Table[k] = v
        end
    end

    return Table
end

--// Creator Functions \\--
local function FillInstance(Table: { [string]: any }, Instance: GuiObject)
    local ThemeProperties = Library.Registry[Instance] or {}

    for key, value in Table do
        if ThemeProperties[key] then
            ThemeProperties[key] = nil
        
        elseif key ~= "Text" then
            local SchemeValue = GetSchemeValue(value)

            if SchemeValue or typeof(value) == "function" then
                ThemeProperties[key] = value
                value = SchemeValue or value()
            end
        end

        Instance[key] = value
    end

    if GetTableSize(ThemeProperties) > 0 then
        Library.Registry[Instance] = ThemeProperties
    end
end

local function New(ClassName: string, Properties: { [string]: any }): any
    local Instance = Instance.new(ClassName)

    if Templates[ClassName] then
        FillInstance(Templates[ClassName], Instance)
    end
    FillInstance(Properties, Instance)

    if Properties["Parent"] and not Properties["ZIndex"] then
        pcall(function()
            Instance.ZIndex = Properties.Parent.ZIndex
        end)
    end

    return Instance
end

--// Main Instances \\-
local function SafeParentUI(Instance: Instance, Parent: Instance | () -> Instance)
    local success, _error = pcall(function()
        if not Parent then
            Parent = CoreGui
        end

        local DestinationParent
        if typeof(Parent) == "function" then
            DestinationParent = Parent()
        else
            DestinationParent = Parent
        end

        Instance.Parent = DestinationParent
    end)

    if not (success and Instance.Parent) then
        Instance.Parent = Library.LocalPlayer:WaitForChild("PlayerGui", math.huge)
    end
end

local function ParentUI(UI: Instance, SkipHiddenUI: boolean?)
    if SkipHiddenUI then
        SafeParentUI(UI, CoreGui)
        return
    end

    pcall(protectgui, UI)
    SafeParentUI(UI, gethui)
end

local ScreenGui = New("ScreenGui", {
    Name = "Obsidian",
    DisplayOrder = 999,
    ResetOnSpawn = false,
})
ParentUI(ScreenGui)
Library.ScreenGui = ScreenGui
ScreenGui.DescendantRemoving:Connect(function(Instance)
    Library:RemoveFromRegistry(Instance)
end)

local ModalElement = New("TextButton", {
    BackgroundTransparency = 1,
    Modal = false,
    Size = UDim2.fromScale(0, 0),
    AnchorPoint = Vector2.zero,
    Text = "",
    ZIndex = -999,
    Parent = ScreenGui,
})

--// Cursor
local Cursor, CursorCustomImage
do
    Cursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Size = UDim2.fromOffset(9, 1),
        Visible = false,
        ZIndex = 11000,
        Parent = ScreenGui,
    })
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "DarkColor",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 2, 1, 2),
        ZIndex = 10999,
        Parent = Cursor,
    })

    local CursorV = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(1, 9),
        ZIndex = 11000,
        Parent = Cursor,
    })
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "DarkColor",
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 2, 1, 2),
        ZIndex = 10999,
        Parent = CursorV,
    })

    CursorCustomImage = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20),
        ZIndex = 11000,
        Visible = false,
        Parent = Cursor
    })
end

--// Notification
local NotificationAreas = {}
local StackLists = { Top = {}, Center = {}, Bottom = {} }

local NotificationTypes = {
    Success = { Icons = { "circle-check", "check-circle", "check" }, Color = Color3.fromRGB(90, 200, 130) },
    Error   = { Icons = { "circle-x", "x-circle", "x" },             Color = Color3.fromRGB(235, 90, 90) },
    Warning = { Icons = { "triangle-alert", "alert-triangle" },      Color = Color3.fromRGB(235, 180, 70) },
    Info    = { Icons = { "info", "circle-help", "help-circle" },    Color = Color3.fromRGB(90, 160, 235) },
}

local function ResolveNotificationIcon(Names)
    for _, Name in Names do
        local Icon = Library:GetIcon(Name)
        if Icon then
            return Icon
        end
    end
end

local function LayoutNotificationArea(PositionName: string)
    local Area = NotificationAreas[PositionName]
    local IsLeft = Library.NotifySide:lower() == "left"
    local AnchorX = IsLeft and 0 or 1
    local PosX = IsLeft and 6 or -6

    if PositionName == "Top" then
        Area.AnchorPoint = Vector2.new(AnchorX, 0)
        Area.Position = UDim2.new(AnchorX, PosX, 0, 6)
    elseif PositionName == "Bottom" then
        Area.AnchorPoint = Vector2.new(AnchorX, 1)
        Area.Position = UDim2.new(AnchorX, PosX, 1, -6)
    else
        Area.AnchorPoint = Vector2.new(AnchorX, 0.5)
        Area.Position = UDim2.new(AnchorX, PosX, 0.5, 0)
    end
end

for _, PositionName in { "Top", "Center", "Bottom" } do
    local Area = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 300, 1, -24),
        Parent = ScreenGui,
    })
    table.insert(
        Library.Scales,
        New("UIScale", {
            Parent = Area,
        })
    )

    NotificationAreas[PositionName] = Area
    LayoutNotificationArea(PositionName)
end

local function ReflowNotifications(PositionName: string, SkipCard: GuiObject?)
    local List = StackLists[PositionName]

    local function Apply(Card, YScale, YOffset)
        local Target = UDim2.new(0, Card.Position.X.Offset, YScale, YOffset)

        if Card == SkipCard then
            Card.Position = Target
        else
            TweenService:Create(Card, Library.NotifyTweenInfo, { Position = Target }):Play()
        end
    end

    local Cumulative = {}
    local Cursor = 0
    for Index, Card in List do
        Cumulative[Index] = Cursor
        Cursor += Card.AbsoluteSize.Y + 8
    end
    local TotalHeight = math.max(Cursor - 8, 0)

    if PositionName == "Bottom" then
        for Index, Card in List do
            Apply(Card, 1, Cumulative[Index] - TotalHeight - 8)
        end
    elseif PositionName == "Center" then
        for Index, Card in List do
            Apply(Card, 0.5, Cumulative[Index] - TotalHeight / 2)
        end
    else
        for Index, Card in List do
            Apply(Card, 0, Cumulative[Index] + 8)
        end
    end
end

--// Lib Functions \\--
function Library:ResetCursorIcon()
    CursorCustomImage.Visible = false
    CursorCustomImage.Size = UDim2.fromOffset(20, 20)
end

function Library:ChangeCursorIcon(ImageId: string)
    if not ImageId or ImageId == "" then
        Library:ResetCursorIcon()
        return
    end

    local Icon = Library:GetCustomIcon(ImageId)
    assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

    CursorCustomImage.Visible = true
    CursorCustomImage.Image = Icon.Url
    CursorCustomImage.ImageRectOffset = Icon.ImageRectOffset
    CursorCustomImage.ImageRectSize = Icon.ImageRectSize
end

function Library:ChangeCursorIconSize(Size: UDim2)
    assert(typeof(Size) == "UDim2", "UDim2 expected.")
    CursorCustomImage.Size = Size
end

function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * (Library.IsLightTheme and -4 or 2)
    return Color3.fromRGB(
        math.clamp(Color.R * 255 + Add, 0, 255),
        math.clamp(Color.G * 255 + Add, 0, 255),
        math.clamp(Color.B * 255 + Add, 0, 255)
    )
end

function Library:GetLighterColor(Color: Color3): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, math.max(0, S - 0.1), math.min(1, V + 0.1))
end

function Library:GetDarkerColor(Color: Color3): Color3
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, V / 2)
end

function Library:GetKeyString(KeyCode: Enum.KeyCode)
    if KeyCode.EnumType == Enum.KeyCode and KeyCode.Value > 33 and KeyCode.Value < 127 then
        return string.char(KeyCode.Value)
    end

    return KeyCode.Name
end

function Library:GetTextBounds(Text: string, Font: Font, Size: number, Width: number?): (number, number)
    local Params = Instance.new("GetTextBoundsParams")
    Params.Text = Text
    Params.RichText = true
    Params.Font = Font
    Params.Size = Size
    Params.Width = Width or workspace.CurrentCamera.ViewportSize.X - 32

    local Bounds = TextService:GetTextBoundsAsync(Params)
    return Bounds.X, Bounds.Y
end

function Library:MouseIsOverFrame(Frame: GuiObject, Mouse: Vector2): boolean
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    return Mouse.X >= AbsPos.X
        and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y
        and Mouse.Y <= AbsPos.Y + AbsSize.Y
end

function Library:SafeCallback(Func: (...any) -> ...any, ...: any)
    if not (Func and typeof(Func) == "function") then
        return
    end

    local Result = table.pack(xpcall(Func, function(Error)
        task.defer(error, debug.traceback(Error, 2))
        if Library.NotifyOnError then
            Library:Notify(Error)
        end

        return Error
    end, ...))

    if not Result[1] then
        return nil
    end

    return table.unpack(Result, 2, Result.n)
end

--// Só aceita o MESMO dedo que começou o arrasto
local function IsSameDrag(Input: InputObject, DragInput: InputObject?)
    if not DragInput then
        return false
    end

    if DragInput.UserInputType == Enum.UserInputType.Touch then
        return Input == DragInput
    end

    return Input.UserInputType == Enum.UserInputType.MouseMovement
end

--// Limites (posição do canto superior esquerdo) para não sair da tela
local function GetDragBounds(Size: Vector2): (Vector2, Vector2)
    local Margin = 4
    local TopInset = cloneref(game:GetService("GuiService")):GetGuiInset()
    local ScreenPos, ScreenSize = ScreenGui.AbsolutePosition, ScreenGui.AbsoluteSize

    local Min = Vector2.new(ScreenPos.X + Margin, ScreenPos.Y - TopInset.Y + Margin)
    local Max = ScreenPos + ScreenSize - Size - Vector2.new(Margin, Margin)

    return Min, Max
end

--// Retorna a posição corrigida para o elemento ficar dentro da tela
function Library:GetClampedPosition(UI: GuiObject, SnapToEdge: boolean?): UDim2
    local Min, Max = GetDragBounds(UI.AbsoluteSize)
    local Current = UI.AbsolutePosition

    local X = math.max(Min.X, math.min(Current.X, Max.X))
    local Y = math.max(Min.Y, math.min(Current.Y, Max.Y))

    if SnapToEdge then
        X = (X < (Min.X + Max.X) / 2) and Min.X or Max.X
    end

    return UI.Position + UDim2.fromOffset(X - Current.X, Y - Current.Y)
end

function Library:MakeDraggable(UI: GuiObject, DragFrame: GuiObject, IgnoreToggled: boolean?, IsMainWindow: boolean?, Options: any?)
    Options = Options or {}

    local DragInput, StartPos, FramePos, StartAbs, StartSize, Changed
    local Moved = false
    local DragThreshold = 8 --// pixels para diferenciar toque de arrasto

    local function Stop(Released: boolean, Cancelled: boolean?)
        if not DragInput then
            return
        end

        DragInput = nil
        if Changed then
            Changed:Disconnect()
            Changed = nil
        end

        if not Released then
            return
        end

        if Options.OnRelease then
            Library:SafeCallback(Options.OnRelease, Moved)
        end
        if Options.OnClick and not Moved and not Cancelled then
            Library:SafeCallback(Options.OnClick)
        end
    end

    DragFrame.InputBegan:Connect(function(Input: InputObject)
        if not IsClickInput(Input) or IsMainWindow and Library.CantDragForced then
            return
        end

        --// Ignora um segundo dedo enquanto o primeiro ainda arrasta
        if DragInput then
            local State = DragInput.UserInputState
            if State ~= Enum.UserInputState.End and State ~= Enum.UserInputState.Cancel then
                return
            end
            Stop(false)
        end

        DragInput = Input
        StartPos = Input.Position
        FramePos = UI.Position
        StartAbs = UI.AbsolutePosition
        StartSize = UI.AbsoluteSize
        Moved = false

        if Options.OnStart then
            Library:SafeCallback(Options.OnStart)
        end

        Changed = Input.Changed:Connect(function()
            local State = Input.UserInputState
            if State == Enum.UserInputState.End then
                Stop(true)
            elseif State == Enum.UserInputState.Cancel then
                Stop(true, true)
            end
        end)
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input: InputObject)
        if not DragInput then
            return
        end

        if
            (not IgnoreToggled and not Library.Toggled)
            or (IsMainWindow and Library.CantDragForced)
            or not (ScreenGui and ScreenGui.Parent)
        then
            Stop(false)
            return
        end

        if not IsSameDrag(Input, DragInput) then
            return
        end

        local Delta = Input.Position - StartPos
        if not Moved then
            if Vector2.new(Delta.X, Delta.Y).Magnitude < DragThreshold then
                return
            end
            Moved = true
        end

        local DeltaX, DeltaY = Delta.X, Delta.Y
        if not IsMainWindow then
            local Min, Max = GetDragBounds(StartSize)
            DeltaX = math.max(Min.X - StartAbs.X, math.min(DeltaX, Max.X - StartAbs.X))
            DeltaY = math.max(Min.Y - StartAbs.Y, math.min(DeltaY, Max.Y - StartAbs.Y))
        end

        UI.Position = UDim2.new(FramePos.X.Scale, FramePos.X.Offset + DeltaX, FramePos.Y.Scale, FramePos.Y.Offset + DeltaY)
    end))
end

function Library:MakeResizable(UI: GuiObject, DragFrame: GuiObject, Callback: () -> ()?)
    local StartPos
    local FrameSize
    local Dragging = false
    local Changed
    local ActiveInput

    DragFrame.InputBegan:Connect(function(Input: InputObject)
        if not IsClickInput(Input) then
            return
        end

        StartPos = Input.Position
        FrameSize = UI.Size
        Dragging = true
        ActiveInput = Input

        Changed = Input.Changed:Connect(function()
            if Input.UserInputState ~= Enum.UserInputState.End then
                return
            end

            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end
        end)
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input: InputObject)
        if not UI.Visible or not (ScreenGui and ScreenGui.Parent) then
            Dragging = false
            if Changed and Changed.Connected then
                Changed:Disconnect()
                Changed = nil
            end

            return
        end

        if Dragging and IsHoverInput(Input) then
            local Delta = Input.Position - StartPos
            UI.Size = UDim2.new(
                FrameSize.X.Scale,
                math.clamp(FrameSize.X.Offset + Delta.X, Library.MinSize.X, math.huge),
                FrameSize.Y.Scale,
                math.clamp(FrameSize.Y.Offset + Delta.Y, Library.MinSize.Y, math.huge)
            )
            if Callback then
                Library:SafeCallback(Callback)
            end
        end
    end))
end

function Library:MakeCover(Holder: GuiObject, Place: string)
    local Pos = Places[Place] or { 0, 0 }
    local Size = Sizes[Place] or { 1, 0.5 }

    local Cover = New("Frame", {
        AnchorPoint = Vector2.new(Pos[1], Pos[2]),
        BackgroundColor3 = Holder.BackgroundColor3,
        Position = UDim2.fromScale(Pos[1], Pos[2]),
        Size = UDim2.fromScale(Size[1], Size[2]),
        Parent = Holder,
    })

    return Cover
end

function Library:MakeLine(Frame: GuiObject, Info)
    local Line = New("Frame", {
        AnchorPoint = Info.AnchorPoint or Vector2.zero,
        BackgroundColor3 = "OutlineColor",
        Position = Info.Position,
        Size = Info.Size,
        ZIndex = Info.ZIndex or Frame.ZIndex,
        Parent = Frame,
    })

    return Line
end

function Library:AddOutline(Frame: GuiObject)
    local OutlineStroke = New("UIStroke", {
        Color = "OutlineColor",
        Thickness = 1,
        ZIndex = 2,
        Parent = Frame,
    })
    local ShadowStroke = New("UIStroke", {
        Color = "DarkColor",
        Thickness = 1.5,
        ZIndex = 1,
        Parent = Frame,
    })
    return OutlineStroke, ShadowStroke
end

function Library:AddBlank(Frame: GuiObject, Size: UDim2)
    return New("Frame", {
        BackgroundTransparency = 1,
        Size = Size or UDim2.fromScale(0, 0),
        Parent = Frame,
    })
end

--// Entrance Animations \\--
function Library:RunElementEntrance(Holder: GuiObject, MatchColor: Color3, Delay: number)
    -- Efeito decorativo desativado: criar Cover + Shine para cada componente
    -- durante a abertura gera muitas Instances/Tweens e causa picos de frame.
    -- A animação principal da linha/janela continua normalmente.
    return
end

function Library:FlushPendingEntrances(BaseDelay: number?)
    -- As entradas individuais foram desativadas para evitar milhares de
    -- Frames/Tweens simultâneos em interfaces grandes.
    table.clear(Library.PendingEntrances)
end

function Library:RunTabEntrance(TabButtonInstance, Delay)
    if Library.Unloaded or not TabButtonInstance or not TabButtonInstance.Parent then
        return
    end

    Library:RunElementEntrance(
        TabButtonInstance,
        Library:GetBetterColor(Library.Scheme.BackgroundColor, -1),
        Delay
    )

    task.delay(Delay, function()
        if Library.Unloaded or not TabButtonInstance.Parent then
            return
        end

        for _, Child in TabButtonInstance:GetChildren() do
            if Child:IsA("ImageLabel") then
                local OriginalPosition = Child.Position
                Child.Position = OriginalPosition + UDim2.fromOffset(0, 4)

                local Tween = TweenService:Create(
                    Child,
                    TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                    { Position = OriginalPosition }
                )
                table.insert(Library.ActiveEntranceTweens, Tween)
                Tween:Play()
            end
        end
    end)
end

function Library:PlayTabEntrance(TabButtonInstance)
    if Library.Unloaded or not TabButtonInstance then
        return
    end

    if Library.HasShownOnce then
        Library:RunTabEntrance(TabButtonInstance, 0)
    else
        table.insert(Library.PendingTabEntrances, TabButtonInstance)
    end
end

function Library:FlushPendingTabEntrances(BaseDelay: number?)
    local Queue = Library.PendingTabEntrances
    Library.PendingTabEntrances = {}

    for Index, TabButtonInstance in ipairs(Queue) do
        local Delay = (BaseDelay or 0) + math.min((Index - 1) * 0.045, 0.4)
        Library:RunTabEntrance(TabButtonInstance, Delay)
    end

    return math.min((math.max(#Queue, 1) - 1) * 0.045, 0.4) + 0.3
end

function Library:PlayElementEntrance(Groupbox, Holder: GuiObject)
    if Library.Unloaded or not Holder then
        return
    end

    local MatchColor = (Groupbox and Groupbox.Holder and Groupbox.Holder.BackgroundColor3)
        or Library:GetBetterColor(Library.Scheme.BackgroundColor, 2)

    if Library.HasShownOnce then
        Library:RunElementEntrance(Holder, MatchColor, 0)
    else
        table.insert(Library.PendingEntrances, { Holder = Holder, Color = MatchColor })
    end
end

--// Deprecated \\--
function Library:MakeOutline(Frame: GuiObject, Corner: number?, ZIndex: number?)
    warn("Obsidian:MakeOutline is deprecated, please use Obsidian:AddOutline instead.")
    local Holder = New("Frame", {
        BackgroundColor3 = "DarkColor",
        Position = UDim2.fromOffset(-2, -2),
        Size = UDim2.new(1, 4, 1, 4),
        ZIndex = ZIndex,
        Parent = Frame,
    })

    local Outline = New("Frame", {
        BackgroundColor3 = "OutlineColor",
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        ZIndex = ZIndex,
        Parent = Holder,
    })

    if Corner and Corner > 0 then
        New("UICorner", {
            CornerRadius = UDim.new(0, Corner + 1),
            Parent = Holder,
        })
        New("UICorner", {
            CornerRadius = UDim.new(0, Corner),
            Parent = Outline,
        })
    end

    return Holder, Outline
end

function Library:AddDraggableLabel(Text: string)
    local Table = {}

    local Label = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = "BackgroundColor",
        Size = UDim2.fromOffset(0, 0),
        Position = UDim2.fromOffset(6, 6),
        Text = Text,
        TextSize = 15,
        ZIndex = 10,
        Parent = ScreenGui,
    })
    table.insert(
        Library.Corners, 
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius),
            Parent = Label,
        })
    )
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 6),
        Parent = Label,
    })
    table.insert(
        Library.Scales,
        New("UIScale", {
            Parent = Label,
        })
    )
    Library:AddOutline(Label)

    Library:MakeDraggable(Label, Label, true)

    Table.Label = Label

    function Table:SetText(Text: string)
        Label.Text = Text
    end

    function Table:SetVisible(Visible: boolean)
        Label.Visible = Visible
    end

    function Table:Destroy()
        Label:Destroy()
    end

    return Table
end

function Library:AddDraggableButton(Text: string, Func, ExcludeScaling: boolean?)
    local Table = {}

    local Button = New("TextButton", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(6, 6),
        TextSize = 16,
        ZIndex = 10,
        Parent = ScreenGui,
    })
    table.insert(
        Library.Corners, 
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius),
            Parent = Button,
        })
    )
    if not ExcludeScaling then
        table.insert(
            Library.Scales,
            New("UIScale", {
                Parent = Button,
            })
        )
    end
    Library:AddOutline(Button)

    Button.MouseButton1Click:Connect(function()
        Library:SafeCallback(Func, Table)
    end)
    Library:MakeDraggable(Button, Button, true)

    Table.Button = Button

    function Table:SetText(Text: string)
        local X, Y = Library:GetTextBounds(Text, Library.Scheme.Font, 16)

        Button.Text = Text
        Button.Size = UDim2.fromOffset(X * 2, Y * 2)
    end
    Table:SetText(Text)

    return Table
end

function Library:AddDraggableMenu(Name: string)
    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.fromOffset(0, 0),
        ZIndex = 10,
        Parent = ScreenGui,
    })
    table.insert(
        Library.Corners,
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius),
            Parent = Holder,
        })
    )
    table.insert(
        Library.Scales,
        New("UIScale", {
            Parent = Holder,
        })
    )
    Library:AddOutline(Holder)

    Library:MakeLine(Holder, {
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, 0, 0, 1),
    })

    local Label = New("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Text = Name,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })
    New("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        Parent = Label,
    })

    local Container = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 35),
        Size = UDim2.new(1, 0, 1, -35),
        Parent = Holder,
    })
    New("UIListLayout", {
        Padding = UDim.new(0, 7),
        Parent = Container,
    })
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 7),
        PaddingLeft = UDim.new(0, 7),
        PaddingRight = UDim.new(0, 7),
        PaddingTop = UDim.new(0, 7),
        Parent = Container,
    })

    Library:MakeDraggable(Holder, Label, true)
    return Holder, Container
end

--// Watermark - Deprecated \\--
do
    local WatermarkLabel = Library:AddDraggableLabel("")
    WatermarkLabel:SetVisible(false)

    function Library:SetWatermark(Text: string)
        warn("Watermark is deprecated, please use Library:AddDraggableLabel instead.")
        WatermarkLabel:SetText(Text)
    end

    function Library:SetWatermarkVisibility(Visible: boolean)
        warn("Watermark is deprecated, please use Library:AddDraggableLabel instead.")
        WatermarkLabel:SetVisible(Visible)
    end
end

--// Context Menu \\--
local CurrentMenu
function Library:AddContextMenu(
    Holder: GuiObject,
    Size: UDim2 | () -> (),
    Offset: { [number]: number } | () -> {},
    List: number?,
    ActiveCallback: (Active: boolean) -> ()?
)
    local Menu
    if List then
        Menu = New("ScrollingFrame", {
            AutomaticCanvasSize = List == 2 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            AutomaticSize = List == 1 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            BackgroundColor3 = "BackgroundColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            CanvasSize = UDim2.fromOffset(0, 0),
            ScrollBarImageColor3 = "OutlineColor",
            ScrollBarThickness = List == 2 and 2 or 0,
            Size = typeof(Size) == "function" and Size() or Size,
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            Visible = false,
            ZIndex = Holder.ZIndex + 10,
            Parent = ScreenGui,
        })
    else
        Menu = New("Frame", {
            BackgroundColor3 = "BackgroundColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Size = typeof(Size) == "function" and Size() or Size,
            Visible = false,
            ZIndex = Holder.ZIndex + 10,
            Parent = ScreenGui,
        })
    end
    table.insert(
        Library.Scales,
        New("UIScale", {
            Parent = Menu,
        })
    )

    local Table = {
        Active = false,
        Holder = Holder,
        Menu = Menu,
        List = nil,
        Signal = nil,

        Size = Size,
    }

    if List then
        Table.List = New("UIListLayout", {
            Parent = Menu,
        })
    end

    function Table:Open()
        if CurrentMenu == Table then
            return
        elseif CurrentMenu then
            CurrentMenu:Close()
        end

        CurrentMenu = Table
        Table.Active = true

        if typeof(Offset) == "function" then
            Menu.Position = UDim2.fromOffset(
                math.floor(Holder.AbsolutePosition.X + Offset()[1]),
                math.floor(Holder.AbsolutePosition.Y + Offset()[2])
            )
        else
            Menu.Position = UDim2.fromOffset(
                math.floor(Holder.AbsolutePosition.X + Offset[1]),
                math.floor(Holder.AbsolutePosition.Y + Offset[2])
            )
        end
        Menu.Size = typeof(Table.Size) == "function" and Table.Size() or Table.Size
        if typeof(ActiveCallback) == "function" then
            Library:SafeCallback(ActiveCallback, true)
        end

        Menu.Visible = true

        Table.Signal = Holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
            if typeof(Offset) == "function" then
                Menu.Position = UDim2.fromOffset(
                    math.floor(Holder.AbsolutePosition.X + Offset()[1]),
                    math.floor(Holder.AbsolutePosition.Y + Offset()[2])
                )
            else
                Menu.Position = UDim2.fromOffset(
                    math.floor(Holder.AbsolutePosition.X + Offset[1]),
                    math.floor(Holder.AbsolutePosition.Y + Offset[2])
                )
            end
        end)
    end

    function Table:Close()
        if CurrentMenu ~= Table then
            return
        end
        Menu.Visible = false

        if Table.Signal then
            Table.Signal:Disconnect()
            Table.Signal = nil
        end
        Table.Active = false
        CurrentMenu = nil
        if typeof(ActiveCallback) == "function" then
            Library:SafeCallback(ActiveCallback, false)
        end
    end

    function Table:Toggle()
        if Table.Active then
            Table:Close()
        else
            Table:Open()
        end
    end

    function Table:SetSize(Size)
        Table.Size = Size
        Menu.Size = typeof(Size) == "function" and Size() or Size
    end

    return Table
end

Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
    if Library.Unloaded then
        return
    end

    if IsClickInput(Input, true) then
        local Location = Input.Position

        if
            CurrentMenu
            and not (
                Library:MouseIsOverFrame(CurrentMenu.Menu, Location)
                or Library:MouseIsOverFrame(CurrentMenu.Holder, Location)
            )
        then
            CurrentMenu:Close()
        end
    end
end))

--// Tooltip \\--
local TooltipLabel = New("TextLabel", {
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = "BackgroundColor",
    BorderColor3 = "OutlineColor",
    BorderSizePixel = 1,
    TextSize = 14,
    TextWrapped = true,
    Visible = false,
    ZIndex = 20,
    Parent = ScreenGui,
})
New("UIPadding", {
    PaddingBottom = UDim.new(0, 2),
    PaddingLeft = UDim.new(0, 4),
    PaddingRight = UDim.new(0, 4),
    PaddingTop = UDim.new(0, 2),
    Parent = TooltipLabel,
})
table.insert(
    Library.Scales,
    New("UIScale", {
        Parent = TooltipLabel,
    })
)
TooltipLabel:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
    if Library.Unloaded then
        return
    end

    local X, _ = Library:GetTextBounds(
        TooltipLabel.Text,
        TooltipLabel.FontFace,
        TooltipLabel.TextSize,
        (workspace.CurrentCamera.ViewportSize.X - TooltipLabel.AbsolutePosition.X - 8) / Library.DPIScale
    )

    TooltipLabel.Size = UDim2.fromOffset(X + 8)
end)

local CurrentHoverInstance
function Library:AddTooltip(InfoStr: string, DisabledInfoStr: string, HoverInstance: GuiObject)
    local TooltipTable = {
        Disabled = false,
        Hovering = false,
        Signals = {},
    }

    local function DoHover()
        if
            CurrentHoverInstance == HoverInstance
            or Library.ActiveDialog
            or (CurrentMenu and Library:MouseIsOverFrame(CurrentMenu.Menu, Mouse))
            or (TooltipTable.Disabled and typeof(DisabledInfoStr) ~= "string")
            or (not TooltipTable.Disabled and typeof(InfoStr) ~= "string")
        then
            return
        end
        CurrentHoverInstance = HoverInstance

        TooltipLabel.Text = TooltipTable.Disabled and DisabledInfoStr or InfoStr
        TooltipLabel.Visible = true

        while
            Library.Toggled
            and not Library.ActiveDialog
            and Library:MouseIsOverFrame(HoverInstance, Mouse)
            and not (CurrentMenu and Library:MouseIsOverFrame(CurrentMenu.Menu, Mouse))
        do
            TooltipLabel.Position = UDim2.fromOffset(
                Mouse.X + (Library.ShowCustomCursor and 8 or 14),
                Mouse.Y + (Library.ShowCustomCursor and 8 or 12)
            )

            RunService.RenderStepped:Wait()
        end

        TooltipLabel.Visible = false
        CurrentHoverInstance = nil
    end

    local function GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal)
        local ConnectionType = typeof(Connection)
        if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
            table.insert(TooltipTable.Signals, Connection)
        end

        return Connection
    end

    GiveSignal(HoverInstance.MouseEnter:Connect(DoHover))
    GiveSignal(HoverInstance.MouseMoved:Connect(DoHover))
    GiveSignal(HoverInstance.MouseLeave:Connect(function()
        if CurrentHoverInstance ~= HoverInstance then
            return
        end

        TooltipLabel.Visible = false
        CurrentHoverInstance = nil
    end))

    function TooltipTable:Destroy()
        for Index = #TooltipTable.Signals, 1, -1 do
            local Connection = table.remove(TooltipTable.Signals, Index)
            if Connection and Connection.Connected then
                Connection:Disconnect()
            end
        end

        if CurrentHoverInstance == HoverInstance then
            if TooltipLabel then
                TooltipLabel.Visible = false
            end

            CurrentHoverInstance = nil
        end
    end

    table.insert(Tooltips, TooltipLabel)
    return TooltipTable
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

function Library:Unload()
    for Index = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Index)
        if Connection and Connection.Connected then
            Connection:Disconnect()
        end
    end

    for _, Callback in Library.UnloadSignals do
        Library:SafeCallback(Callback)
    end

    for _, Tooltip in Tooltips do
        Library:SafeCallback(Tooltip.Destroy, Tooltip)
    end

    Library.Unloaded = true
    if LibNotify then
        pcall(function()
            LibNotify:Destroy()
        end)
    end
    ScreenGui:Destroy()

    getgenv().Library = nil
end

local CheckIcon = Library:GetIcon("check")
local ArrowIcon = Library:GetIcon("chevron-up")
local ResizeIcon = Library:GetIcon("move-diagonal-2")
local KeyIcon = Library:GetIcon("key")
local MoveIcon = Library:GetIcon("move")
local InfoIcon = Library:GetIcon("circle-question-mark") or Library:GetIcon("circle-help") or Library:GetIcon("help-circle")
local SettingsIcon = Library:GetIcon("settings")

function Library:SetIconModule(module: IconModule)
    FetchIcons = true
    Icons = module

    -- Top ten fixes 🚀
    CheckIcon = Library:GetIcon("check")
    ArrowIcon = Library:GetIcon("chevron-up")
    ResizeIcon = Library:GetIcon("move-diagonal-2")
    KeyIcon = Library:GetIcon("key")
    MoveIcon = Library:GetIcon("move")
    InfoIcon = Library:GetIcon("circle-question-mark") or Library:GetIcon("circle-help") or Library:GetIcon("help-circle")
    SettingsIcon = Library:GetIcon("settings")
end

local BaseAddons = {}
do
    local Funcs = {}

    function Funcs:AddKeyPicker(Idx, Info)
        Info = Library:Validate(Info, Templates.KeyPicker)

        local ParentObj = self
        local ToggleLabel = ParentObj.TextLabel

        local KeyPicker = {
            Text = Info.Text,
            Value = Info.Default, -- Key
            Modifiers = Info.DefaultModifiers, -- Modifiers
            DisplayValue = Info.Default, -- Picker Text

            Toggled = false,
            Mode = Info.Mode,
            SyncToggleState = Info.SyncToggleState,

            Callback = Info.Callback,
            ChangedCallback = Info.ChangedCallback,
            Changed = Info.Changed,
            Clicked = Info.Clicked,

            Type = "KeyPicker",
        }

        if KeyPicker.Mode == "Press" then
            assert(ParentObj.Type == "Label", "KeyPicker with the mode 'Press' can be only applied on Labels.")

            KeyPicker.SyncToggleState = false
            Info.Modes = { "Press" }
            Info.Mode = "Press"
        end

        if KeyPicker.SyncToggleState then
            Info.Modes = { "Toggle", "Hold" }

            if not table.find(Info.Modes, Info.Mode) then
                Info.Mode = "Toggle"
            end
        end

        local Picking = false

        -- Special Keys
        local SpecialKeys = {
            ["MB1"] = Enum.UserInputType.MouseButton1,
            ["MB2"] = Enum.UserInputType.MouseButton2,
            ["MB3"] = Enum.UserInputType.MouseButton3,
        }

        local SpecialKeysInput = {
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3",
        }

        -- Modifiers
        local Modifiers = {
            ["LAlt"] = Enum.KeyCode.LeftAlt,
            ["RAlt"] = Enum.KeyCode.RightAlt,

            ["LCtrl"] = Enum.KeyCode.LeftControl,
            ["RCtrl"] = Enum.KeyCode.RightControl,

            ["LShift"] = Enum.KeyCode.LeftShift,
            ["RShift"] = Enum.KeyCode.RightShift,

            ["Tab"] = Enum.KeyCode.Tab,
            ["CapsLock"] = Enum.KeyCode.CapsLock,
        }

        local ModifiersInput = {
            [Enum.KeyCode.LeftAlt] = "LAlt",
            [Enum.KeyCode.RightAlt] = "RAlt",

            [Enum.KeyCode.LeftControl] = "LCtrl",
            [Enum.KeyCode.RightControl] = "RCtrl",

            [Enum.KeyCode.LeftShift] = "LShift",
            [Enum.KeyCode.RightShift] = "RShift",

            [Enum.KeyCode.Tab] = "Tab",
            [Enum.KeyCode.CapsLock] = "CapsLock",
        }

        local IsModifierInput = function(Input)
            return Input.UserInputType == Enum.UserInputType.Keyboard and ModifiersInput[Input.KeyCode] ~= nil
        end

        local GetActiveModifiers = function()
            local ActiveModifiers = {}

            for Name, Input in Modifiers do
                if table.find(ActiveModifiers, Name) then
                    continue
                end
                if not UserInputService:IsKeyDown(Input) then
                    continue
                end

                table.insert(ActiveModifiers, Name)
            end

            return ActiveModifiers
        end

        local AreModifiersHeld = function(Required)
            if not (typeof(Required) == "table" and GetTableSize(Required) > 0) then
                return true
            end

            local ActiveModifiers = GetActiveModifiers()
            local Holding = true

            for _, Name in Required do
                if table.find(ActiveModifiers, Name) then
                    continue
                end

                Holding = false
                break
            end

            return Holding
        end

        local IsInputDown = function(Input)
            if not Input then
                return false
            end

            if SpecialKeysInput[Input.UserInputType] ~= nil then
                return UserInputService:IsMouseButtonPressed(Input.UserInputType)
                    and not UserInputService:GetFocusedTextBox()
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                return UserInputService:IsKeyDown(Input.KeyCode) and not UserInputService:GetFocusedTextBox()
            else
                return false
            end
        end

        local ConvertToInputModifiers = function(CurrentModifiers)
            local InputModifiers = {}

            for _, name in CurrentModifiers do
                table.insert(InputModifiers, Modifiers[name])
            end

            return InputModifiers
        end

        local VerifyModifiers = function(CurrentModifiers)
            if typeof(CurrentModifiers) ~= "table" then
                return {}
            end

            local ValidModifiers = {}

            for _, name in CurrentModifiers do
                if not Modifiers[name] then
                    continue
                end

                table.insert(ValidModifiers, name)
            end

            return ValidModifiers
        end

        KeyPicker.Modifiers = VerifyModifiers(KeyPicker.Modifiers) -- Verify default modifiers

        local Picker = New("TextButton", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Size = UDim2.fromOffset(18, 18),
            Text = KeyPicker.Value,
            TextSize = 14,
            Parent = ToggleLabel,
        })

        local KeybindsToggle = { Normal = KeyPicker.Mode ~= "Toggle" }
        do
            local Holder = New("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 16),
                Text = "",
                Visible = not Info.NoUI,
                Parent = Library.KeybindContainer,
            })

            local Label = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(0, 1),
                Text = "",
                TextSize = 14,
                TextTransparency = 0.5,
                Parent = Holder,
            })

            local Checkbox = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "MainColor",
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(14, 14),
                SizeConstraint = Enum.SizeConstraint.RelativeYY,
                Parent = Holder,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, Library.CornerRadius / 2),
                    Parent = Checkbox,
                })
            )
            New("UIStroke", {
                Color = "OutlineColor",
                Parent = Checkbox,
            })

            local CheckImage = New("ImageLabel", {
                Image = CheckIcon and CheckIcon.Url or "",
                ImageColor3 = "FontColor",
                ImageRectOffset = CheckIcon and CheckIcon.ImageRectOffset or Vector2.zero,
                ImageRectSize = CheckIcon and CheckIcon.ImageRectSize or Vector2.zero,
                ImageTransparency = 1,
                Position = UDim2.fromOffset(2, 2),
                Size = UDim2.new(1, -4, 1, -4),
                Parent = Checkbox,
            })

            function KeybindsToggle:Display(State)
                Label.TextTransparency = State and 0 or 0.5
                CheckImage.ImageTransparency = State and 0 or 1
            end

            function KeybindsToggle:SetText(Text)
                Label.Text = Text
            end

            function KeybindsToggle:SetVisibility(Visibility)
                Holder.Visible = Visibility
            end

            function KeybindsToggle:SetNormal(Normal)
                KeybindsToggle.Normal = Normal

                Holder.Active = not Normal
                Label.Position = Normal and UDim2.fromOffset(0, 0) or UDim2.fromOffset(22, 0)
                Checkbox.Visible = not Normal
            end

            KeyPicker.DoClick = function(...) end --// make luau lsp shut up
            Holder.MouseButton1Click:Connect(function()
                if KeybindsToggle.Normal then
                    return
                end

                KeyPicker.Toggled = not KeyPicker.Toggled
                KeyPicker:DoClick()
            end)

            KeybindsToggle.Holder = Holder
            KeybindsToggle.Label = Label
            KeybindsToggle.Checkbox = Checkbox
            KeybindsToggle.Loaded = true
            table.insert(Library.KeybindToggles, KeybindsToggle)
        end

        local MenuTable = Library:AddContextMenu(Picker, UDim2.fromOffset(62, 0), function()
            return { Picker.AbsoluteSize.X + 1.5, 0.5 }
        end, 1)
        KeyPicker.Menu = MenuTable

        local ModeButtons = {}
        for _, Mode in Info.Modes do
            local ModeButton = {}

            local Button = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 21),
                Text = Mode,
                TextSize = 14,
                TextTransparency = 0.5,
                Parent = MenuTable.Menu,
            })

            function ModeButton:Select()
                for _, Button in ModeButtons do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Button.BackgroundTransparency = 0
                Button.TextTransparency = 0

                MenuTable:Close()
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Button.BackgroundTransparency = 1
                Button.TextTransparency = 0.5
            end

            Button.MouseButton1Click:Connect(function()
                ModeButton:Select()
            end)

            if KeyPicker.Mode == Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

function KeyPicker:Display(PickerText)
            if Library.Unloaded then
                return
            end

            local DisplayStr = PickerText or KeyPicker.DisplayValue
            local MaxWidth = math.max(24, ToggleLabel.AbsoluteSize.X - 24)
            local X, _ = Library:GetTextBounds(
                DisplayStr,
                Picker.FontFace,
                Picker.TextSize,
                MaxWidth
            )

            Picker.Text = DisplayStr
            Picker.TextTruncate = Enum.TextTruncate.AtEnd
            Picker.Size = UDim2.fromOffset(math.clamp(X + 10, 22, MaxWidth), 18)
        end

        Library:GiveSignal(ToggleLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if not Picking and not Library.Introing then
                KeyPicker:Display()
            end
        end))

        function KeyPicker:Update()
            KeyPicker:Display()

            if Info.NoUI then
                return
            end

            if KeyPicker.Mode == "Toggle" and ParentObj.Type == "Toggle" and ParentObj.Disabled then
                KeybindsToggle:SetVisibility(false)
                return
            end

            local State = KeyPicker:GetState()
            local ShowToggle = Library.ShowToggleFrameInKeybinds and KeyPicker.Mode == "Toggle"

            if KeyPicker.SyncToggleState and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            if KeybindsToggle.Loaded then
                if ShowToggle then
                    KeybindsToggle:SetNormal(false)
                else
                    KeybindsToggle:SetNormal(true)
                end

                KeybindsToggle:SetText(("[%s] %s (%s)"):format(KeyPicker.DisplayValue, KeyPicker.Text, KeyPicker.Mode))
                KeybindsToggle:SetVisibility(true)
                KeybindsToggle:Display(State)
            end
        end

        function KeyPicker:GetState()
            if KeyPicker.Mode == "Always" then
                return true
            elseif KeyPicker.Mode == "Hold" then
                local Key = KeyPicker.Value
                if Key == "None" then
                    return false
                end

                if not AreModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if SpecialKeys[Key] ~= nil then
                    return UserInputService:IsMouseButtonPressed(SpecialKeys[Key])
                        and not UserInputService:GetFocusedTextBox()
                else
                    return UserInputService:IsKeyDown(Enum.KeyCode[Key]) and not UserInputService:GetFocusedTextBox()
                end
            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:OnChanged(Func)
            KeyPicker.Changed = Func
        end

        function KeyPicker:OnClick(Func)
            KeyPicker.Clicked = Func
        end

        function KeyPicker:DoClick()
            if KeyPicker.Mode == "Press" then
                if KeyPicker.Toggled and Info.WaitForCallback == true then
                    return
                end

                KeyPicker.Toggled = true
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)

            if KeyPicker.Mode == "Press" then
                KeyPicker.Toggled = false
            end
        end

        function KeyPicker:SetValue(Data)
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]

            local IsKeyValid, KeyCode = pcall(function()
                if Key == "None" then
                    Key = nil
                    return nil
                end

                if SpecialKeys[Key] == nil then
                    return Enum.KeyCode[Key]
                end

                return SpecialKeys[Key]
            end)

            if Key == nil then
                KeyPicker.Value = "None"
            elseif IsKeyValid then
                KeyPicker.Value = Key
            else
                KeyPicker.Value = "Unknown"
            end

            KeyPicker.Modifiers =
                VerifyModifiers(if typeof(Modifiers) == "table" then Modifiers else KeyPicker.Modifiers)
            KeyPicker.DisplayValue = if GetTableSize(KeyPicker.Modifiers) > 0
                then (table.concat(KeyPicker.Modifiers, " + ") .. " + " .. KeyPicker.Value)
                else KeyPicker.Value

            if ModeButtons[Mode] then
                ModeButtons[Mode]:Select()
            end

            local NewModifiers = ConvertToInputModifiers(KeyPicker.Modifiers)
            Library:SafeCallback(KeyPicker.ChangedCallback, KeyCode, NewModifiers)
            Library:SafeCallback(KeyPicker.Changed, KeyCode, NewModifiers)

            KeyPicker:Update()
        end

        function KeyPicker:SetText(Text)
            KeybindsToggle:SetText(Text)
            KeyPicker:Update()
        end

        Picker.MouseButton1Click:Connect(function()
            if Picking then
                return
            end

            Picking = true

            Picker.Text = "..."
            Picker.Size = UDim2.fromOffset(29, 18)

            -- Wait for an non modifier key --
            local Input
            local ActiveModifiers = {}

            local GetInput = function()
                Input = UserInputService.InputBegan:Wait()
                return UserInputService:GetFocusedTextBox() ~= nil
            end

            repeat
                task.wait()

                -- Wait for any input --
                Picker.Text = "..."
                Picker.Size = UDim2.fromOffset(29, 18)

                if GetInput() then
                    Picking = false
                    KeyPicker:Update()
                    return
                end

                -- Escape --
                if Input.KeyCode == Enum.KeyCode.Escape then
                    break
                end

                -- Handle modifier keys --
                if IsModifierInput(Input) then
                    local StopLoop = false

                    repeat
                        task.wait()
                        if UserInputService:IsKeyDown(Input.KeyCode) then
                            task.wait(0.075)

                            if UserInputService:IsKeyDown(Input.KeyCode) then
                                -- Add modifier to the key list --
                                if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                    ActiveModifiers[#ActiveModifiers + 1] = ModifiersInput[Input.KeyCode]
                                    KeyPicker:Display(table.concat(ActiveModifiers, " + ") .. " + ...")
                                end

                                -- Wait for another input --
                                if GetInput() then
                                    StopLoop = true
                                    break -- Invalid Input
                                end

                                -- Escape --
                                if Input.KeyCode == Enum.KeyCode.Escape then
                                    break
                                end

                                -- Stop loop if its a normal key --
                                if not IsModifierInput(Input) then
                                    break
                                end
                            else
                                if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                    break -- Modifier is meant to be used as a normal key --
                                end
                            end
                        end
                    until false

                    if StopLoop then
                        Picking = false
                        KeyPicker:Update()
                        return
                    end
                end

                break -- Input found, end loop
            until false

            local Key = "Unknown"
            if SpecialKeysInput[Input.UserInputType] ~= nil then
                Key = SpecialKeysInput[Input.UserInputType]
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                Key = Input.KeyCode == Enum.KeyCode.Escape and "None" or Input.KeyCode.Name
            end

            ActiveModifiers = if Input.KeyCode == Enum.KeyCode.Escape or Key == "Unknown" then {} else ActiveModifiers

            KeyPicker.Toggled = false
            KeyPicker:SetValue({ Key, KeyPicker.Mode, ActiveModifiers })

            -- RunService.RenderStepped:Wait()
            repeat
                task.wait()
            until not IsInputDown(Input) or UserInputService:GetFocusedTextBox()
            Picking = false
        end)
        Picker.MouseButton2Click:Connect(MenuTable.Toggle)

        Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
            if Library.Unloaded then
                return
            end

            if
                KeyPicker.Mode == "Always"
                or KeyPicker.Value == "Unknown"
                or KeyPicker.Value == "None"
                or Picking
                or UserInputService:GetFocusedTextBox()
            then
                return
            end

            local Key = KeyPicker.Value
            local HoldingModifiers = AreModifiersHeld(KeyPicker.Modifiers)
            local HoldingKey = false

            if
                Key
                and HoldingModifiers == true
                and (
                    SpecialKeysInput[Input.UserInputType] == Key
                    or (Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Key)
                )
            then
                HoldingKey = true
            end

            if KeyPicker.Mode == "Toggle" then
                if HoldingKey then
                    KeyPicker.Toggled = not KeyPicker.Toggled
                    KeyPicker:DoClick()
                end
            elseif KeyPicker.Mode == "Press" then
                if HoldingKey then
                    KeyPicker:DoClick()
                end
            end

            KeyPicker:Update()
        end))

        Library:GiveSignal(UserInputService.InputEnded:Connect(function()
            if Library.Unloaded then
                return
            end

            if
                KeyPicker.Value == "Unknown"
                or KeyPicker.Value == "None"
                or Picking
                or UserInputService:GetFocusedTextBox()
            then
                return
            end

            KeyPicker:Update()
        end))

        KeyPicker:Update()

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        KeyPicker.Default = KeyPicker.Value
        KeyPicker.DefaultModifiers = table.clone(KeyPicker.Modifiers or {})

        Options[Idx] = KeyPicker

        return self
    end

    local HueSequenceTable = {}
    for Hue = 0, 1, 0.1 do
        table.insert(HueSequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
    end
    function Funcs:AddColorPicker(Idx, Info)
        Info = Library:Validate(Info, Templates.ColorPicker)

        local ParentObj = self
        local ToggleLabel = ParentObj.TextLabel

        local ColorPicker = {
            Value = Info.Default,

            Transparency = Info.Transparency or 0,
            Title = Info.Title,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Type = "ColorPicker",
        }
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = ColorPicker.Value:ToHSV()

        local Holder = New("TextButton", {
            BackgroundColor3 = ColorPicker.Value,
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value),
            BorderSizePixel = 1,
            Size = UDim2.fromOffset(18, 18),
            Text = "",
            Parent = ToggleLabel,
        })

        local HolderTransparency = New("ImageLabel", {
            Image = CustomImageManager.GetAsset("TransparencyTexture"),
            ImageTransparency = (1 - ColorPicker.Transparency),
            ScaleType = Enum.ScaleType.Tile,
            Size = UDim2.fromScale(1, 1),
            TileSize = UDim2.fromOffset(9, 9),
            Parent = Holder,
        })

        --// Color Menu \\--
        local ColorMenu = Library:AddContextMenu(
            Holder,
            UDim2.fromOffset(Info.Transparency and 256 or 234, 0),
            function()
                return { 0.5, Holder.AbsoluteSize.Y + 1.5 }
            end,
            1
        )
        ColorMenu.List.Padding = UDim.new(0, 8)
        ColorPicker.ColorMenu = ColorMenu

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 6),
            PaddingLeft = UDim.new(0, 6),
            PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 6),
            Parent = ColorMenu.Menu,
        })

        if typeof(ColorPicker.Title) == "string" then
            New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 8),
                Text = ColorPicker.Title,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = ColorMenu.Menu,
            })
        end

        local ColorHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 200),
            Parent = ColorMenu.Menu,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 6),
            Parent = ColorHolder,
        })

        --// Sat Map
        local SatVipMap = New("ImageButton", {
            BackgroundColor3 = ColorPicker.Value,
            Image = CustomImageManager.GetAsset("SaturationMap"),
            Size = UDim2.fromOffset(200, 200),
            Parent = ColorHolder,
        })

        local SatVibCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "WhiteColor",
            Size = UDim2.fromOffset(6, 6),
            Parent = SatVipMap,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = SatVibCursor,
        })
        New("UIStroke", {
            Color = "DarkColor",
            Parent = SatVibCursor,
        })

        --// Hue
        local HueSelector = New("TextButton", {
            Size = UDim2.fromOffset(16, 200),
            Text = "",
            Parent = ColorHolder,
        })
        New("UIGradient", {
            Color = ColorSequence.new(HueSequenceTable),
            Rotation = 90,
            Parent = HueSelector,
        })

        local HueCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "WhiteColor",
            BorderColor3 = "DarkColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0.5, ColorPicker.Hue),
            Size = UDim2.new(1, 2, 0, 1),
            Parent = HueSelector,
        })

        --// Alpha
        local TransparencySelector, TransparencyColor, TransparencyCursor
        if Info.Transparency then
            TransparencySelector = New("ImageButton", {
                Image = CustomImageManager.GetAsset("TransparencyTexture"),
                ScaleType = Enum.ScaleType.Tile,
                Size = UDim2.fromOffset(16, 200),
                TileSize = UDim2.fromOffset(8, 8),
                Parent = ColorHolder,
            })

            TransparencyColor = New("Frame", {
                BackgroundColor3 = ColorPicker.Value,
                Size = UDim2.fromScale(1, 1),
                Parent = TransparencySelector,
            })
            New("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = TransparencyColor,
            })

            TransparencyCursor = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = "WhiteColor",
                BorderColor3 = "DarkColor",
                BorderSizePixel = 1,
                Position = UDim2.fromScale(0.5, ColorPicker.Transparency),
                Size = UDim2.new(1, 2, 0, 1),
                Parent = TransparencySelector,
            })
        end

        local InfoHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            Parent = ColorMenu.Menu,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),
            Parent = InfoHolder,
        })

        local HueBox = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = false,
            Size = UDim2.fromScale(1, 1),
            Text = "#??????",
            TextSize = 14,
            Parent = InfoHolder,
        })

        local RgbBox = New("TextBox", {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = false,
            Size = UDim2.fromScale(1, 1),
            Text = "?, ?, ?",
            TextSize = 14,
            Parent = InfoHolder,
        })

        --// Context Menu \\--
        local ContextMenu = Library:AddContextMenu(Holder, UDim2.fromOffset(93, 0), function()
            return { Holder.AbsoluteSize.X + 1.5, 0.5 }
        end, 1)
        ColorPicker.ContextMenu = ContextMenu
        do
            local function CreateButton(Text, Func)
                local Button = New("TextButton", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 21),
                    Text = Text,
                    TextSize = 14,
                    Parent = ContextMenu.Menu,
                })

                Button.MouseButton1Click:Connect(function()
                    Library:SafeCallback(Func)
                    ContextMenu:Close()
                end)
            end

            CreateButton("Copy color", function()
                Library.CopiedColor = { ColorPicker.Value, ColorPicker.Transparency }
            end)

            ColorPicker.SetValueRGB = function(...) end --// make luau lsp shut up
            CreateButton("Paste color", function()
                ColorPicker:SetValueRGB(Library.CopiedColor[1], Library.CopiedColor[2])
            end)

            if setclipboard then
                CreateButton("Copy Hex", function()
                    setclipboard(tostring(ColorPicker.Value:ToHex()))
                end)
                CreateButton("Copy RGB", function()
                    setclipboard(table.concat({
                        math.floor(ColorPicker.Value.R * 255),
                        math.floor(ColorPicker.Value.G * 255),
                        math.floor(ColorPicker.Value.B * 255),
                    }, ", "))
                end)
            end
        end

        --// End \\--

        function ColorPicker:SetHSVFromRGB(Color)
            ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
        end

        function ColorPicker:Display()
            if Library.Unloaded then
                return
            end

            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)

            Holder.BackgroundColor3 = ColorPicker.Value
            Holder.BorderColor3 = Library:GetDarkerColor(ColorPicker.Value)
            HolderTransparency.ImageTransparency = (1 - ColorPicker.Transparency)

            SatVipMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
            if TransparencyColor then
                TransparencyColor.BackgroundColor3 = ColorPicker.Value
            end

            SatVibCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
            HueCursor.Position = UDim2.fromScale(0.5, ColorPicker.Hue)
            if TransparencyCursor then
                TransparencyCursor.Position = UDim2.fromScale(0.5, ColorPicker.Transparency)
            end

            HueBox.Text = "#" .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({
                math.floor(ColorPicker.Value.R * 255),
                math.floor(ColorPicker.Value.G * 255),
                math.floor(ColorPicker.Value.B * 255),
            }, ", ")
        end

        function ColorPicker:Update()
            ColorPicker:Display()

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value)
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
        end

        function ColorPicker:SetValue(HSV, Transparency)
            if typeof(HSV) == "Color3" then
                ColorPicker:SetValueRGB(HSV, Transparency)
                return
            end

            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])
            ColorPicker.Transparency = Info.Transparency and Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Update()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Info.Transparency and Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Update()
        end

        Holder.MouseButton1Click:Connect(ColorMenu.Toggle)
        Holder.MouseButton2Click:Connect(ContextMenu.Toggle)

        SatVipMap.InputBegan:Connect(function(Input: InputObject)
            while IsDragInput(Input) do
                local MinX = SatVipMap.AbsolutePosition.X
                local MaxX = MinX + SatVipMap.AbsoluteSize.X
                local LocationX = math.clamp(Mouse.X, MinX, MaxX)

                local MinY = SatVipMap.AbsolutePosition.Y
                local MaxY = MinY + SatVipMap.AbsoluteSize.Y
                local LocationY = math.clamp(Mouse.Y, MinY, MaxY)

                local OldSat = ColorPicker.Sat
                local OldVib = ColorPicker.Vib
                ColorPicker.Sat = (LocationX - MinX) / (MaxX - MinX)
                ColorPicker.Vib = 1 - ((LocationY - MinY) / (MaxY - MinY))

                if ColorPicker.Sat ~= OldSat or ColorPicker.Vib ~= OldVib then
                    ColorPicker:Update()
                end

                RunService.RenderStepped:Wait()
            end
        end)
        HueSelector.InputBegan:Connect(function(Input: InputObject)
            while IsDragInput(Input) do
                local Min = HueSelector.AbsolutePosition.Y
                local Max = Min + HueSelector.AbsoluteSize.Y
                local Location = math.clamp(Mouse.Y, Min, Max)

                local OldHue = ColorPicker.Hue
                ColorPicker.Hue = (Location - Min) / (Max - Min)

                if ColorPicker.Hue ~= OldHue then
                    ColorPicker:Update()
                end

                RunService.RenderStepped:Wait()
            end
        end)
        if TransparencySelector then
            TransparencySelector.InputBegan:Connect(function(Input: InputObject)
                while IsDragInput(Input) do
                    local Min = TransparencySelector.AbsolutePosition.Y
                    local Max = TransparencySelector.AbsolutePosition.Y + TransparencySelector.AbsoluteSize.Y
                    local Location = math.clamp(Mouse.Y, Min, Max)

                    local OldTransparency = ColorPicker.Transparency
                    ColorPicker.Transparency = (Location - Min) / (Max - Min)

                    if ColorPicker.Transparency ~= OldTransparency then
                        ColorPicker:Update()
                    end

                    RunService.RenderStepped:Wait()
                end
            end)
        end

        HueBox.FocusLost:Connect(function(Enter)
            if not Enter then
                return
            end

            local Success, Color = pcall(Color3.fromHex, HueBox.Text)
            if Success and typeof(Color) == "Color3" then
                ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
            end

            ColorPicker:Update()
        end)
        RgbBox.FocusLost:Connect(function(Enter)
            if not Enter then
                return
            end

            local R, G, B = RgbBox.Text:match("(%d+),%s*(%d+),%s*(%d+)")
            if R and G and B then
                ColorPicker:SetHSVFromRGB(Color3.fromRGB(R, G, B))
            end

            ColorPicker:Update()
        end)

        ColorPicker:Display()

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, ColorPicker)
        end

        ColorPicker.Default = ColorPicker.Value

        Options[Idx] = ColorPicker

        return self
    end

    BaseAddons.__index = Funcs
    BaseAddons.__namecall = function(_, Key, ...)
        return Funcs[Key](...)
    end
end

local BaseGroupbox = {}
do
    local Funcs = {}

    function Funcs:AddDivider(...)
        local Params = select(1, ...)
        local Text
        local MarginTop = 0
        local MarginBottom = 0
        local AccentColor = false

        if typeof(Params) == "table" then
            Text = Params.Text
            MarginTop = Params.MarginTop or Params.Margin or 0
            MarginBottom = Params.MarginBottom or Params.Margin or 0
            AccentColor = Params.AccentColor or false
        elseif typeof(Params) == "string" then
            Text = Params
        end

        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, (Text and 20 or 6) + MarginTop + MarginBottom),            
            Parent = Container,
        })

        local InnerHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingTop = UDim.new(0, MarginTop),
            PaddingBottom = UDim.new(0, MarginBottom),
            Parent = Holder,
        })

        if Text then
            
            local BoldFont = Font.fromEnum(Enum.Font.GothamBold)

            local TextLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = string.upper(Text),
                TextSize = 16,
                FontFace = BoldFont,
                TextTransparency = AccentColor and 0 or 0.35,
                TextXAlignment = Enum.TextXAlignment.Center,
                Parent = InnerHolder,
            })

            
            if Library.Registry[TextLabel] then
                Library.Registry[TextLabel].FontFace = nil
            end

            if AccentColor then
                TextLabel.TextColor3 = Library.Scheme.AccentColor
                Library.Registry[TextLabel].TextColor3 = "AccentColor"
            end

            local X, _ = Library:GetTextBounds(string.upper(Text), BoldFont, TextLabel.TextSize, 1000)
            local SizeX = X // 2 + 12

            local LeftLine = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = AccentColor and Library.Scheme.AccentColor or "MainColor",
                BackgroundTransparency = AccentColor and 0.7 or 0,
                BorderColor3 = AccentColor and Library.Scheme.AccentColor or "OutlineColor",
                BorderSizePixel = AccentColor and 0 or 1,
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(0.5, -SizeX, 0, 2),
                Parent = InnerHolder,
            })
            if AccentColor then
                Library.Registry[LeftLine] = { BackgroundColor3 = "AccentColor", BorderColor3 = "AccentColor" }
            end

            
            local RightLine = New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = AccentColor and Library.Scheme.AccentColor or "MainColor",
                BackgroundTransparency = AccentColor and 0.7 or 0,
                BorderColor3 = AccentColor and Library.Scheme.AccentColor or "OutlineColor",
                BorderSizePixel = AccentColor and 0 or 1,
                Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.new(0.5, -SizeX, 0, 2),
                Parent = InnerHolder,
            })
            if AccentColor then
                Library.Registry[RightLine] = { BackgroundColor3 = "AccentColor", BorderColor3 = "AccentColor" }
            end
        else
            New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                BorderSizePixel = 1,
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.new(1, 0, 0, 2),
                Parent = InnerHolder,
            })
        end

        Groupbox:Resize()

        table.insert(Groupbox.Elements, {
            Holder = Holder,
            Type = "Divider",
        })
    end

    function Funcs:AddLabel(...)
        local Data = {}
        local Addons = {}

        local First = select(1, ...)
        local Second = select(2, ...)

        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = typeof(First) == "table" and First or Second

            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap or false
            Data.Size = Params.Size or 14
            Data.Visible = Params.Visible or true
            Data.Idx = typeof(Second) == "table" and First or nil
        else
            Data.Text = First or ""
            Data.DoesWrap = Second or false
            Data.Size = 14
            Data.Visible = true
            Data.Idx = select(3, ...) or nil
        end

        local Groupbox = self
        local Container = Groupbox.Container

        local Label = {
            Text = Data.Text,
            DoesWrap = Data.DoesWrap,

            Addons = Addons,

            Visible = Data.Visible,
            Type = "Label",
        }

        local TextLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = Label.Text,
            TextSize = Data.Size,
            TextWrapped = Label.DoesWrap,
            TextXAlignment = Groupbox.IsKeyTab and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
            Parent = Container,
        })

        function Label:SetVisible(Visible: boolean)
            Label.Visible = Visible

            TextLabel.Visible = Label.Visible
            Groupbox:Resize()
        end

        function Label:SetText(Text: string)
            Label.Text = Text
            TextLabel.Text = Text

            if Label.DoesWrap then
                local _, Y =
                    Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
                TextLabel.Size = UDim2.new(1, 0, 0, Y + 4)
            end

            Groupbox:Resize()
        end

        if Label.DoesWrap then
            local _, Y =
                Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
            TextLabel.Size = UDim2.new(1, 0, 0, Y + 4)

            local Last = TextLabel.AbsoluteSize
            TextLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if Library.Introing or TextLabel.AbsoluteSize == Last then
                    return
                end

                local _, Y =
                    Library:GetTextBounds(Label.Text, TextLabel.FontFace, TextLabel.TextSize, TextLabel.AbsoluteSize.X)
                TextLabel.Size = UDim2.new(1, 0, 0, Y + 4)

                Last = TextLabel.AbsoluteSize
                Groupbox:Resize()
            end)
        else
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 6),
                Parent = TextLabel,
            })
        end

        Groupbox:Resize()

        Label.TextLabel = TextLabel
        Label.Container = Container
        if not Data.DoesWrap then
            setmetatable(Label, BaseAddons)
        end

        Label.Holder = TextLabel
        table.insert(Groupbox.Elements, Label)

        if Data.Idx then
            Labels[Data.Idx] = Label
        else
            table.insert(Labels, Label)
        end

        Library:PlayElementEntrance(Groupbox, Label.Holder)

        return Label
    end

    function Funcs:AddButton(...)
        local function GetInfo(...)
            local Info = {}

            local First = select(1, ...)
            local Second = select(2, ...)

            if typeof(First) == "table" or typeof(Second) == "table" then
                local Params = typeof(First) == "table" and First or Second

                Info.Text = Params.Text or ""
                Info.Func = Params.Func or Params.Callback or function() end
                Info.DoubleClick = Params.DoubleClick

                Info.Tooltip = Params.Tooltip
                Info.DisabledTooltip = Params.DisabledTooltip

                Info.Risky = Params.Risky or false
                Info.Disabled = Params.Disabled or false
                Info.Visible = Params.Visible or true
                Info.Idx = typeof(Second) == "table" and First or nil
            else
                Info.Text = First or ""
                Info.Func = Second or function() end
                Info.DoubleClick = false

                Info.Tooltip = nil
                Info.DisabledTooltip = nil

                Info.Risky = false
                Info.Disabled = false
                Info.Visible = true
                Info.Idx = select(3, ...) or nil
            end

            return Info
        end
        local Info = GetInfo(...)

        local Groupbox = self
        local Container = Groupbox.Container

        local Button = {
            Text = Info.Text,
            Func = Info.Func,
            DoubleClick = Info.DoubleClick,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Tween = nil,
            Type = "Button",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 21),
            Parent = Container,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 9),
            Parent = Holder,
        })

        local function CreateButton(Button)
            local Base = New("TextButton", {
                Active = not Button.Disabled,
                BackgroundColor3 = Button.Disabled and "BackgroundColor" or "MainColor",
                Size = UDim2.fromScale(1, 1),
                Text = Button.Text,
                TextSize = 14,
                TextTransparency = 0.4,
                Visible = Button.Visible,
                Parent = Holder,
            })

            local Stroke = New("UIStroke", {
                Color = "OutlineColor",
                Transparency = Button.Disabled and 0.5 or 0,
                Parent = Base,
            })

            return Base, Stroke
        end

        local function InitEvents(Button)
            Button.Base.MouseEnter:Connect(function()
                if Button.Disabled then
                    return
                end

                Button.Tween = TweenService:Create(Button.Base, Library.TweenInfo, {
                    TextTransparency = 0,
                    BackgroundColor3 = Library:GetBetterColor(Library.Scheme.MainColor, 6),
                })
                Button.Tween:Play()
                TweenService:Create(Button.Stroke, Library.TweenInfo, {
                    Color = Library.Scheme.AccentColor,
                }):Play()
            end)
            Button.Base.MouseLeave:Connect(function()
                if Button.Disabled then
                    return
                end

                Button.Tween = TweenService:Create(Button.Base, Library.TweenInfo, {
                    TextTransparency = 0.4,
                    BackgroundColor3 = Library.Scheme.MainColor,
                })
                Button.Tween:Play()
                TweenService:Create(Button.Stroke, Library.TweenInfo, {
                    Color = Library.Scheme.OutlineColor,
                }):Play()
            end)

            Button.Base.MouseButton1Down:Connect(function()
                if Button.Disabled then
                    return
                end
                TweenService:Create(Button.Base, TweenInfo.new(0.08), {
                    BackgroundColor3 = Library:GetBetterColor(Library.Scheme.MainColor, -8),
                }):Play()
            end)
            Button.Base.MouseButton1Up:Connect(function()
                if Button.Disabled then
                    return
                end
                TweenService:Create(Button.Base, TweenInfo.new(0.12), {
                    BackgroundColor3 = Library:GetBetterColor(Library.Scheme.MainColor, 6),
                }):Play()
            end)

            Button.Base.MouseButton1Click:Connect(function()
                if Button.Disabled or Button.Locked then
                    return
                end

                if Button.DoubleClick then
                    Button.Locked = true

                    Button.Base.Text = "Are you sure?"
                    Button.Base.TextColor3 = Library.Scheme.AccentColor
                    Library.Registry[Button.Base].TextColor3 = "AccentColor"

                    local Clicked = WaitForEvent(Button.Base.MouseButton1Click, 0.5)

                    Button.Base.Text = Button.Text
                    Button.Base.TextColor3 = Button.Risky and Library.Scheme.RedColor or Library.Scheme.FontColor
                    Library.Registry[Button.Base].TextColor3 = Button.Risky and "RedColor" or "FontColor"

                    if Clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    RunService.RenderStepped:Wait() --// Mouse Button fires without waiting (i hate roblox)
                    Button.Locked = false
                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Base, Button.Stroke = CreateButton(Button)
        InitEvents(Button)

        function Button:AddButton(...)
            local Info = GetInfo(...)

            local SubButton = {
                Text = Info.Text,
                Func = Info.Func,
                DoubleClick = Info.DoubleClick,

                Tooltip = Info.Tooltip,
                DisabledTooltip = Info.DisabledTooltip,
                TooltipTable = nil,

                Risky = Info.Risky,
                Disabled = Info.Disabled,
                Visible = Info.Visible,

                Tween = nil,
                Type = "SubButton",
            }

            Button.SubButton = SubButton
            SubButton.Base, SubButton.Stroke = CreateButton(SubButton)
            InitEvents(SubButton)

            function SubButton:UpdateColors()
                if Library.Unloaded then
                    return
                end

                StopTween(SubButton.Tween)

                SubButton.Base.BackgroundColor3 = SubButton.Disabled and Library.Scheme.BackgroundColor
                    or Library.Scheme.MainColor
                SubButton.Base.TextTransparency = SubButton.Disabled and 0.8 or 0.4
                SubButton.Stroke.Transparency = SubButton.Disabled and 0.5 or 0

                Library.Registry[SubButton.Base].BackgroundColor3 = SubButton.Disabled and "BackgroundColor"
                    or "MainColor"
            end

            function SubButton:SetDisabled(Disabled: boolean)
                SubButton.Disabled = Disabled

                if SubButton.TooltipTable then
                    SubButton.TooltipTable.Disabled = SubButton.Disabled
                end

                SubButton.Base.Active = not SubButton.Disabled
                SubButton:UpdateColors()
            end

            function SubButton:SetVisible(Visible: boolean)
                SubButton.Visible = Visible

                SubButton.Base.Visible = SubButton.Visible
                Groupbox:Resize()
            end

            function SubButton:SetText(Text: string)
                SubButton.Text = Text
                SubButton.Base.Text = Text
            end

            if typeof(SubButton.Tooltip) == "string" or typeof(SubButton.DisabledTooltip) == "string" then
                SubButton.TooltipTable =
                    Library:AddTooltip(SubButton.Tooltip, SubButton.DisabledTooltip, SubButton.Base)
                SubButton.TooltipTable.Disabled = SubButton.Disabled
            end

            if SubButton.Risky then
                SubButton.Base.TextColor3 = Library.Scheme.RedColor
                Library.Registry[SubButton.Base].TextColor3 = "RedColor"
            end

            SubButton:UpdateColors()

            if Info.Idx then
                Buttons[Info.Idx] = SubButton
            else
                table.insert(Buttons, SubButton)
            end

            return SubButton
        end

        function Button:UpdateColors()
            if Library.Unloaded then
                return
            end

            StopTween(Button.Tween)

            Button.Base.BackgroundColor3 = Button.Disabled and Library.Scheme.BackgroundColor
                or Library.Scheme.MainColor
            Button.Base.TextTransparency = Button.Disabled and 0.8 or 0.4
            Button.Stroke.Transparency = Button.Disabled and 0.5 or 0

            Library.Registry[Button.Base].BackgroundColor3 = Button.Disabled and "BackgroundColor" or "MainColor"
        end

        function Button:SetDisabled(Disabled: boolean)
            Button.Disabled = Disabled

            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Button.Disabled
            end

            Button.Base.Active = not Button.Disabled
            Button:UpdateColors()
        end

        function Button:SetVisible(Visible: boolean)
            Button.Visible = Visible

            Holder.Visible = Button.Visible
            Groupbox:Resize()
        end

        function Button:SetText(Text: string)
            Button.Text = Text
            Button.Base.Text = Text
        end

        if typeof(Button.Tooltip) == "string" or typeof(Button.DisabledTooltip) == "string" then
            Button.TooltipTable = Library:AddTooltip(Button.Tooltip, Button.DisabledTooltip, Button.Base)
            Button.TooltipTable.Disabled = Button.Disabled
        end

        if Button.Risky then
            Button.Base.TextColor3 = Library.Scheme.RedColor
            Library.Registry[Button.Base].TextColor3 = "RedColor"
        end

        Button:UpdateColors()
        Groupbox:Resize()

        Button.Holder = Holder
        table.insert(Groupbox.Elements, Button)

        if Info.Idx then
            Buttons[Info.Idx] = Button
        else
            table.insert(Buttons, Button)
        end

        Library:PlayElementEntrance(Groupbox, Button.Holder)

        return Button
    end

    function Funcs:AddCheckbox(Idx, Info)
        Info = Library:Validate(Info, Templates.Toggle)

        local Groupbox = self
        local Container = Groupbox.Container

        --// Se já existe uma Toggle registrada com esse Idx (ex: dialog recriado ao reabrir),
        --// mantém o Value que ela tinha em vez de resetar para o Default.
        local ExistingToggle = Toggles[Idx]
        local InitialValue = Info.Default
        if ExistingToggle ~= nil and ExistingToggle.Value ~= nil then
            InitialValue = ExistingToggle.Value
        end

        local Toggle = {
            Text = Info.Text,
            Value = InitialValue,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,
            Addons = {},

            Type = "Toggle",
        }

        local Button = New("TextButton", {
            Active = not Toggle.Disabled,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = "",
            Visible = Toggle.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(26, 0),
            Size = UDim2.new(1, -26, 1, 0),
            Text = Toggle.Text,
            TextSize = 14,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Button,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 6),
            Parent = Label,
        })

        local SettingsButton
        if typeof(Info.Settings) == "function" then
            SettingsButton = New("ImageButton", {
                BackgroundTransparency = 1,
                Image = SettingsIcon and SettingsIcon.Url or "",
                ImageColor3 = "FontColor",
                ImageRectOffset = SettingsIcon and SettingsIcon.ImageRectOffset or Vector2.zero,
                ImageRectSize = SettingsIcon and SettingsIcon.ImageRectSize or Vector2.zero,
                ImageTransparency = 0.5,
                Size = UDim2.fromOffset(16, 16),
                Parent = Label,
            })

            SettingsButton.MouseEnter:Connect(function()
                if Toggle.Disabled then
                    return
                end
                TweenService:Create(SettingsButton, Library.TweenInfo, { ImageTransparency = 0 }):Play()
            end)
            SettingsButton.MouseLeave:Connect(function()
                if Toggle.Disabled then
                    return
                end
                TweenService:Create(SettingsButton, Library.TweenInfo, { ImageTransparency = 0.5 }):Play()
            end)

            SettingsButton.MouseButton1Click:Connect(function()
                if Toggle.Disabled or not Library.Window then
                    return
                end

                local SettingsIdx = "__ToggleSettings_" .. tostring(Idx)
                if Library.Dialogues[SettingsIdx] then
                    return
                end

                local SettingsDialog = Library.Window:AddDialog(SettingsIdx, {
                    Title = Info.SettingsTitle or Toggle.Text,
                    Description = "Configure " .. Toggle.Text .. " performance and settings",
                    AutoDismiss = true,
                    OutsideClickDismiss = true,
                    FooterButtons = {
                        {
                            Id = "Save",
                            Title = "Save & Close",
                            Variant = "Primary",
                            Callback = function(dialog)
                                print("Saved!")
                            end
                        }
                    }
                })

                Library:SafeCallback(Info.Settings, SettingsDialog)
            end)
        end

        local Checkbox = New("Frame", {
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromScale(1, 1),
            SizeConstraint = Enum.SizeConstraint.RelativeYY,
            Parent = Button,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, Library.CornerRadius / 2),
                Parent = Checkbox,
            })
        )

        local CheckboxStroke = New("UIStroke", {
            Color = "OutlineColor",
            Parent = Checkbox,
        })

        local CheckboxScale = New("UIScale", {
            Parent = Checkbox,
        })

        local CheckImage = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = CheckIcon and CheckIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = CheckIcon and CheckIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = CheckIcon and CheckIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = Toggle.Value and UDim2.new(1, -6, 1, -6) or UDim2.fromScale(0, 0),
            Parent = Checkbox,
        })

        --// Hover / clique (precisa ficar DEPOIS de Checkbox, CheckboxStroke e CheckboxScale)
        Button.MouseEnter:Connect(function()
            if Toggle.Disabled or Toggle.Value then
                return
            end

            TweenService:Create(CheckboxStroke, Library.TweenInfo, {
                Color = Library.Scheme.AccentColor,
            }):Play()
            TweenService:Create(Label, Library.TweenInfo, { TextTransparency = 0.15 }):Play()
        end)
        Button.MouseLeave:Connect(function()
            TweenService:Create(CheckboxScale, Library.TweenInfo, { Scale = 1 }):Play()

            if Toggle.Disabled or Toggle.Value then
                return
            end

            TweenService:Create(CheckboxStroke, Library.TweenInfo, {
                Color = Library.Scheme.OutlineColor,
            }):Play()
            TweenService:Create(Label, Library.TweenInfo, { TextTransparency = 0.4 }):Play()
        end)

        Button.MouseButton1Down:Connect(function()
            if Toggle.Disabled then
                return
            end
            TweenService:Create(CheckboxScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.86 }):Play()
        end)
        Button.MouseButton1Up:Connect(function()
            TweenService:Create(
                CheckboxScale,
                TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }
            ):Play()
        end)

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        function Toggle:Display()
            if Library.Unloaded then
                return
            end

            local Checked = Toggle.Value
            local CheckFull = UDim2.new(1, -6, 1, -6)
            local CheckEmpty = UDim2.fromScale(0, 0)

            CheckboxStroke.Transparency = Toggle.Disabled and 0.5 or 0

            if Toggle.Disabled then
                Label.TextTransparency = 0.8
                CheckImage.ImageTransparency = Checked and 0.8 or 1
                CheckImage.Size = Checked and CheckFull or CheckEmpty

                Checkbox.BackgroundColor3 = Library.Scheme.BackgroundColor
                Library.Registry[Checkbox].BackgroundColor3 = "BackgroundColor"

                return
            end

            Library.Registry[Checkbox].BackgroundColor3 = Checked and "AccentColor" or "MainColor"
            Library.Registry[CheckboxStroke].Color = Checked and "AccentColor" or "OutlineColor"
            Library.Registry[CheckImage].ImageColor3 = Checked and "DarkColor" or "FontColor"
            CheckImage.ImageColor3 = Checked and Library.Scheme.DarkColor or Library.Scheme.FontColor

            TweenService:Create(Checkbox, Library.TweenInfo, {
                BackgroundColor3 = Checked and Library.Scheme.AccentColor or Library.Scheme.MainColor,
            }):Play()
            TweenService:Create(CheckboxStroke, Library.TweenInfo, {
                Color = Checked and Library.Scheme.AccentColor or Library.Scheme.OutlineColor,
            }):Play()
            TweenService:Create(Label, Library.TweenInfo, {
                TextTransparency = Checked and 0 or 0.4,
            }):Play()

            TweenService:Create(
                CheckImage,
                Checked and TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                    or TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {
                    ImageTransparency = Checked and 0 or 1,
                    Size = Checked and CheckFull or CheckEmpty,
                }
            ):Play()
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func
        end

        function Toggle:SetValue(Value)
            if Toggle.Disabled then
                return
            end

            Toggle.Value = Value
            Toggle:Display()

            for _, Addon in Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Toggle.Value
                    Addon:Update()
                end
            end

            Library:UpdateDependencyBoxes()
            Library:SafeCallback(Toggle.Callback, Toggle.Value)
            Library:SafeCallback(Toggle.Changed, Toggle.Value)
        end

        function Toggle:SetDisabled(Disabled: boolean)
            Toggle.Disabled = Disabled

            if Toggle.TooltipTable then
                Toggle.TooltipTable.Disabled = Toggle.Disabled
            end

            for _, Addon in Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon:Update()
                end
            end

            Button.Active = not Toggle.Disabled
            Toggle:Display()
        end

        function Toggle:SetVisible(Visible: boolean)
            Toggle.Visible = Visible

            Button.Visible = Toggle.Visible
            Groupbox:Resize()
        end

        function Toggle:SetText(Text: string)
            Toggle.Text = Text
            Label.Text = Text
        end

        Button.MouseButton1Click:Connect(function()
            if Toggle.Disabled then
                return
            end

            Toggle:SetValue(not Toggle.Value)
        end)

        if typeof(Toggle.Tooltip) == "string" or typeof(Toggle.DisabledTooltip) == "string" then
            Toggle.TooltipTable = Library:AddTooltip(Toggle.Tooltip, Toggle.DisabledTooltip, Button)
            Toggle.TooltipTable.Disabled = Toggle.Disabled
        end

        if Toggle.Risky then
            Label.TextColor3 = Library.Scheme.RedColor
            Library.Registry[Label].TextColor3 = "RedColor"
        end

        Toggle:Display()
        Groupbox:Resize()

        Toggle.TextLabel = Label
        Toggle.Container = Container
        setmetatable(Toggle, BaseAddons)

        Toggle.Holder = Button
        table.insert(Groupbox.Elements, Toggle)

        Toggle.Default = Toggle.Value

        Toggles[Idx] = Toggle

        Library:PlayElementEntrance(Groupbox, Toggle.Holder)

        return Toggle
    end

    function Funcs:AddToggle(Idx, Info)
        if Library.ForceCheckbox then
            return Funcs.AddCheckbox(self, Idx, Info)
        end

        Info = Library:Validate(Info, Templates.Toggle)

        local Groupbox = self
        local Container = Groupbox.Container

        --// Se já existe uma Toggle registrada com esse Idx (ex: dialog recriado ao reabrir),
        --// mantém o Value que ela tinha em vez de resetar para o Default.
        local ExistingToggle = Toggles[Idx]
        local InitialValue = Info.Default
        if ExistingToggle ~= nil and ExistingToggle.Value ~= nil then
            InitialValue = ExistingToggle.Value
        end

        local Toggle = {
            Text = Info.Text,
            Value = InitialValue,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Risky = Info.Risky,
            Disabled = Info.Disabled,
            Visible = Info.Visible,
            Addons = {},

            Type = "Toggle",
        }

        local Button = New("TextButton", {
            Active = not Toggle.Disabled,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Text = "",
            Visible = Toggle.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -40, 1, 0),
            Text = Toggle.Text,
            TextSize = 14,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Button,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 6),
            Parent = Label,
        })

        local SettingsButton
        if typeof(Info.Settings) == "function" then
            SettingsButton = New("ImageButton", {
                BackgroundTransparency = 1,
                Image = SettingsIcon and SettingsIcon.Url or "",
                ImageColor3 = "FontColor",
                ImageRectOffset = SettingsIcon and SettingsIcon.ImageRectOffset or Vector2.zero,
                ImageRectSize = SettingsIcon and SettingsIcon.ImageRectSize or Vector2.zero,
                ImageTransparency = 0.5,
                Size = UDim2.fromOffset(16, 16),
                Parent = Label,
            })

            SettingsButton.MouseEnter:Connect(function()
                if Toggle.Disabled then
                    return
                end
                TweenService:Create(SettingsButton, Library.TweenInfo, { ImageTransparency = 0 }):Play()
            end)
            SettingsButton.MouseLeave:Connect(function()
                if Toggle.Disabled then
                    return
                end
                TweenService:Create(SettingsButton, Library.TweenInfo, { ImageTransparency = 0.5 }):Play()
            end)

            SettingsButton.MouseButton1Click:Connect(function()
                if Toggle.Disabled or not Library.Window then
                    return
                end

                local SettingsIdx = "__ToggleSettings_" .. tostring(Idx)
                if Library.Dialogues[SettingsIdx] then
                    return
                end

                local SettingsDialog = Library.Window:AddDialog(SettingsIdx, {
                    Title = Info.SettingsTitle or Toggle.Text,
                    Description = "Configure " .. Toggle.Text .. " performance and settings",
                    AutoDismiss = true,
                    OutsideClickDismiss = true,
                    FooterButtons = {
                        {
                            Id = "Save",
                            Title = "Save & Close",
                            Variant = "Primary",
                            Callback = function(dialog)
                                print("Saved!")
                            end
                        }
                    }
                })

                Library:SafeCallback(Info.Settings, SettingsDialog)
            end)
        end

        local Switch = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = "MainColor",
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(32, 18),
            Parent = Button,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = Switch,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 2),
            PaddingLeft = UDim.new(0, 2),
            PaddingRight = UDim.new(0, 2),
            PaddingTop = UDim.new(0, 2),
            Parent = Switch,
        })
        local SwitchStroke = New("UIStroke", {
            Color = "OutlineColor",
            Parent = Switch,
        })

        local Ball = New("Frame", {
            BackgroundColor3 = "FontColor",
            Size = UDim2.fromScale(1, 1),
            SizeConstraint = Enum.SizeConstraint.RelativeYY,
            Parent = Switch,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = Ball,
        })

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        function Toggle:Display()
            if Library.Unloaded then
                return
            end

            local Offset = Toggle.Value and 1 or 0

            Switch.BackgroundTransparency = Toggle.Disabled and 0.75 or 0
            SwitchStroke.Transparency = Toggle.Disabled and 0.75 or 0

            TweenService:Create(Switch, Library.TweenInfo, {
                BackgroundColor3 = Toggle.Value and Library.Scheme.AccentColor or Library.Scheme.MainColor,
            }):Play()
            TweenService:Create(SwitchStroke, Library.TweenInfo, {
                Color = Toggle.Value and Library.Scheme.AccentColor or Library.Scheme.OutlineColor,
            }):Play()

            Library.Registry[Switch].BackgroundColor3 = Toggle.Value and "AccentColor" or "MainColor"
            Library.Registry[SwitchStroke].Color = Toggle.Value and "AccentColor" or "OutlineColor"

            if Toggle.Disabled then
                Label.TextTransparency = 0.8
                Ball.AnchorPoint = Vector2.new(Offset, 0)
                Ball.Position = UDim2.fromScale(Offset, 0)

                Ball.BackgroundColor3 = Library:GetDarkerColor(Library.Scheme.FontColor)
                Library.Registry[Ball].BackgroundColor3 = function()
                    return Library:GetDarkerColor(Library.Scheme.FontColor)
                end

                return
            end

            TweenService:Create(Label, Library.TweenInfo, {
                TextTransparency = Toggle.Value and 0 or 0.4,
            }):Play()
            TweenService:Create(Ball, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                AnchorPoint = Vector2.new(Offset, 0),
                Position = UDim2.fromScale(Offset, 0),
            }):Play()

            Ball.BackgroundColor3 = Library.Scheme.FontColor
            Library.Registry[Ball].BackgroundColor3 = "FontColor"
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func
        end

        function Toggle:SetValue(Value)
            if Toggle.Disabled then
                return
            end

            Toggle.Value = Value
            Toggle:Display()

            for _, Addon in Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Toggle.Value
                    Addon:Update()
                end
            end

            Library:UpdateDependencyBoxes()
            Library:SafeCallback(Toggle.Callback, Toggle.Value)
            Library:SafeCallback(Toggle.Changed, Toggle.Value)
        end

        function Toggle:SetDisabled(Disabled: boolean)
            Toggle.Disabled = Disabled

            if Toggle.TooltipTable then
                Toggle.TooltipTable.Disabled = Toggle.Disabled
            end

            for _, Addon in Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon:Update()
                end
            end

            if SettingsButton then
                SettingsButton.Active = not Toggle.Disabled
                SettingsButton.ImageTransparency = Toggle.Disabled and 0.85 or 0.5
            end

            Button.Active = not Toggle.Disabled
            Toggle:Display()
        end

        function Toggle:SetVisible(Visible: boolean)
            Toggle.Visible = Visible

            Button.Visible = Toggle.Visible
            Groupbox:Resize()
        end

        function Toggle:SetText(Text: string)
            Toggle.Text = Text
            Label.Text = Text
        end

        Button.MouseButton1Click:Connect(function()
            if Toggle.Disabled then
                return
            end

            Toggle:SetValue(not Toggle.Value)
        end)

        if typeof(Toggle.Tooltip) == "string" or typeof(Toggle.DisabledTooltip) == "string" then
            Toggle.TooltipTable = Library:AddTooltip(Toggle.Tooltip, Toggle.DisabledTooltip, Button)
            Toggle.TooltipTable.Disabled = Toggle.Disabled
        end

        if Toggle.Risky then
            Label.TextColor3 = Library.Scheme.RedColor
            Library.Registry[Label].TextColor3 = "RedColor"
        end

        Toggle:Display()
        Groupbox:Resize()

        Toggle.TextLabel = Label
        Toggle.Container = Container
        setmetatable(Toggle, BaseAddons)

        Toggle.Holder = Button
        table.insert(Groupbox.Elements, Toggle)

        Toggle.Default = Toggle.Value

        Toggles[Idx] = Toggle

        Library:PlayElementEntrance(Groupbox, Toggle.Holder)

        return Toggle
    end

    function Funcs:AddInput(Idx, Info)
        Info = Library:Validate(Info, Templates.Input)

        local Groupbox = self
        local Container = Groupbox.Container

        local Input = {
            Text = Info.Text,
            Value = Info.Default,

            Finished = Info.Finished,
            Numeric = Info.Numeric,
            ClearTextOnFocus = Info.ClearTextOnFocus,
            Placeholder = Info.Placeholder,
            AllowEmpty = Info.AllowEmpty,
            EmptyReset = Info.EmptyReset,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Input",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 39),
            Visible = Input.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Text = Input.Text,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        local Box = New("TextBox", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            ClearTextOnFocus = not Input.Disabled and Input.ClearTextOnFocus,
            PlaceholderText = Input.Placeholder,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 21),
            Text = Input.Value,
            TextEditable = not Input.Disabled,
            TextScaled = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        function Input:UpdateColors()
            if Library.Unloaded then
                return
            end

            Label.TextTransparency = Input.Disabled and 0.8 or 0
            Box.TextTransparency = Input.Disabled and 0.8 or 0
        end

        function Input:OnChanged(Func)
            Input.Changed = Func
        end

        function Input:SetValue(Text)
            if not Input.AllowEmpty and Trim(Text) == "" then
                Text = Input.EmptyReset
            end

            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Input.Numeric then
                if #tostring(Text) > 0 and not tonumber(Text) then
                    Text = Input.Value
                end
            end

            Input.Value = Text
            Box.Text = Text

            if not Input.Disabled then
                Library:SafeCallback(Input.Callback, Input.Value)
                Library:SafeCallback(Input.Changed, Input.Value)
            end
        end

        function Input:SetDisabled(Disabled: boolean)
            Input.Disabled = Disabled

            if Input.TooltipTable then
                Input.TooltipTable.Disabled = Input.Disabled
            end

            Box.ClearTextOnFocus = not Input.Disabled and Input.ClearTextOnFocus
            Box.TextEditable = not Input.Disabled
            Input:UpdateColors()
        end

        function Input:SetVisible(Visible: boolean)
            Input.Visible = Visible

            Holder.Visible = Input.Visible
            Groupbox:Resize()
        end

        function Input:SetText(Text: string)
            Input.Text = Text
            Label.Text = Text
        end

        if Input.Finished then
            Box.FocusLost:Connect(function(Enter)
                if not Enter then
                    return
                end

                Input:SetValue(Box.Text)
            end)
        else
            Box:GetPropertyChangedSignal("Text"):Connect(function()
                if Box.Text == Input.Value then return end
                
                Input:SetValue(Box.Text)
            end)
        end

        if typeof(Input.Tooltip) == "string" or typeof(Input.DisabledTooltip) == "string" then
            Input.TooltipTable = Library:AddTooltip(Input.Tooltip, Input.DisabledTooltip, Box)
            Input.TooltipTable.Disabled = Input.Disabled
        end

        Groupbox:Resize()

        Input.Holder = Holder
        table.insert(Groupbox.Elements, Input)

        Input.Default = Input.Value

        Options[Idx] = Input

        Library:PlayElementEntrance(Groupbox, Input.Holder)

        return Input
    end

    function Funcs:AddSlider(Idx, Info)
        Info = Library:Validate(Info, Templates.Slider)

        local Groupbox = self
        local Container = Groupbox.Container

        local ExistingSlider = Options[Idx]
        local InitialSliderValue = Info.Default
        if ExistingSlider ~= nil and ExistingSlider.Value ~= nil then
            InitialSliderValue = ExistingSlider.Value
        end

        local Slider = {
            Text = Info.Text,
            Value = InitialSliderValue,

            Min = Info.Min,
            Max = Info.Max,

            Prefix = Info.Prefix,
            Suffix = Info.Suffix,
            Compact = Info.Compact,
            Rounding = Info.Rounding,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Slider",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Compact and 13 or 31),
            Visible = Slider.Visible,
            Parent = Container,
        })

        local SliderLabel
        if not Info.Compact then
            SliderLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 14),
                Text = Slider.Text,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local Bar = New("TextButton", {
            Active = not Slider.Disabled,
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 13),
            Text = "",
            Parent = Holder,
        })

        local DisplayLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            TextSize = 14,
            ZIndex = Bar.ZIndex + 1,
            Parent = Bar,
        })
        New("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
            Color = "DarkColor",
            LineJoinMode = Enum.LineJoinMode.Miter,
            Parent = DisplayLabel,
        })

        local Fill = New("Frame", {
            BackgroundColor3 = "AccentColor",
            Size = UDim2.fromScale(0.5, 1),
            Parent = Bar,
        })

        function Slider:UpdateColors()
            if Library.Unloaded then
                return
            end

            if SliderLabel then
                SliderLabel.TextTransparency = Slider.Disabled and 0.8 or 0
            end
            DisplayLabel.TextTransparency = Slider.Disabled and 0.8 or 0

            Fill.BackgroundColor3 = Slider.Disabled and Library.Scheme.OutlineColor or Library.Scheme.AccentColor
            Library.Registry[Fill].BackgroundColor3 = Slider.Disabled and "OutlineColor" or "AccentColor"
        end

        function Slider:Display()
            if Library.Unloaded then
                return
            end

            local CustomDisplayText = nil
            if Info.FormatDisplayValue then
                CustomDisplayText = Info.FormatDisplayValue(Slider, Slider.Value)
            end

            if CustomDisplayText then
                DisplayLabel.Text = tostring(CustomDisplayText)
            else
                if Info.Compact then
                    DisplayLabel.Text =
                        string.format("%s: %s%s%s", Slider.Text, Slider.Prefix, Slider.Value, Slider.Suffix)
                elseif Info.HideMax then
                    DisplayLabel.Text = string.format("%s%s%s", Slider.Prefix, Slider.Value, Slider.Suffix)
                else
                    DisplayLabel.Text = string.format(
                        "%s%s%s/%s%s%s",
                        Slider.Prefix,
                        Slider.Value,
                        Slider.Suffix,
                        Slider.Prefix,
                        Slider.Max,
                        Slider.Suffix
                    )
                end
            end

            local X = (Slider.Value - Slider.Min) / (Slider.Max - Slider.Min)
            TweenService:Create(Fill, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(X, 1),
            }):Play()
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func
        end

        function Slider:SetMax(Value)
            assert(Value > Slider.Min, "Max value cannot be less than the current min value.")

            Slider:SetValue(math.clamp(Slider.Value, Slider.Min, Value)) --this will make  so it updates. and im calling this so i dont need to add an if :P
            Slider.Max = Value
            Slider:Display()
        end

        function Slider:SetMin(Value)
            assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")

            Slider:SetValue(math.clamp(Slider.Value, Value, Slider.Max)) --same here. adding these comments for the funny
            Slider.Min = Value
            Slider:Display()
        end

        function Slider:SetValue(Str)
            if Slider.Disabled then
                return
            end

            local Num = tonumber(Str)
            if not Num or Num == Slider.Value then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)

            Slider.Value = Num
            Slider:Display()

            Library:SafeCallback(Slider.Callback, Slider.Value)
            Library:SafeCallback(Slider.Changed, Slider.Value)
        end

        function Slider:SetDisabled(Disabled: boolean)
            Slider.Disabled = Disabled

            if Slider.TooltipTable then
                Slider.TooltipTable.Disabled = Slider.Disabled
            end

            Bar.Active = not Slider.Disabled
            Slider:UpdateColors()
        end

        function Slider:SetVisible(Visible: boolean)
            Slider.Visible = Visible

            Holder.Visible = Slider.Visible
            Groupbox:Resize()
        end

        function Slider:SetText(Text: string)
            Slider.Text = Text
            if SliderLabel then
                SliderLabel.Text = Text
                return
            end
            Slider:Display()
        end

        function Slider:SetPrefix(Prefix: string)
            Slider.Prefix = Prefix
            Slider:Display()
        end

        function Slider:SetSuffix(Suffix: string)
            Slider.Suffix = Suffix
            Slider:Display()
        end

        Bar.InputBegan:Connect(function(Input: InputObject)
            if not IsClickInput(Input) or Slider.Disabled then
                return
            end

            if Library.ActiveTab.ScrollFrame then
                Library.ActiveTab.ScrollFrame.ScrollingEnabled = false
            end

            while IsDragInput(Input) do
                local Location = Mouse.X
                local Scale = math.clamp((Location - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X, 0, 1)

                local OldValue = Slider.Value
                Slider.Value = Round(Slider.Min + ((Slider.Max - Slider.Min) * Scale), Slider.Rounding)

                Slider:Display()
                if Slider.Value ~= OldValue then
                    Library:SafeCallback(Slider.Callback, Slider.Value)
                    Library:SafeCallback(Slider.Changed, Slider.Value)
                end

                RunService.RenderStepped:Wait()
            end

            if Library.ActiveTab.ScrollFrame then
                Library.ActiveTab.ScrollFrame.ScrollingEnabled = true
            end
        end)

        if typeof(Slider.Tooltip) == "string" or typeof(Slider.DisabledTooltip) == "string" then
            Slider.TooltipTable = Library:AddTooltip(Slider.Tooltip, Slider.DisabledTooltip, Bar)
            Slider.TooltipTable.Disabled = Slider.Disabled
        end

        Slider:UpdateColors()
        Slider:Display()
        Groupbox:Resize()

        Slider.Holder = Holder
        table.insert(Groupbox.Elements, Slider)

        Slider.Default = Slider.Value

        Options[Idx] = Slider

        Library:PlayElementEntrance(Groupbox, Slider.Holder)

        return Slider
    end

    function Funcs:AddDropdown(Idx, Info)
        Info = Library:Validate(Info, Templates.Dropdown)

        local Groupbox = self
        local Container = Groupbox.Container

        if Info.SpecialType == "Player" then
            Info.Values = GetPlayers(Info.ExcludeLocalPlayer)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams()
            Info.AllowNull = true
        end

        local ExistingDropdown = Options[Idx]

        local Dropdown = {
            Text = typeof(Info.Text) == "string" and Info.Text or nil,
            Value = Info.Multi and {} or nil,
            Values = Info.Values,
            DisabledValues = Info.DisabledValues,
            Multi = Info.Multi,

            SpecialType = Info.SpecialType,
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer,

            Tooltip = Info.Tooltip,
            DisabledTooltip = Info.DisabledTooltip,
            TooltipTable = nil,

            Callback = Info.Callback,
            Changed = Info.Changed,

            Disabled = Info.Disabled,
            Visible = Info.Visible,

            Type = "Dropdown",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Dropdown.Text and 39 or 21),
            Visible = Dropdown.Visible,
            Parent = Container,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            Text = Dropdown.Text,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = not not Info.Text,
            Parent = Holder,
        })

        local Display = New("TextButton", {
            Active = not Dropdown.Disabled,
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 21),
            Text = "---",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, 5),
                Parent = Display,
            })
        )

        New("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 4),
            Parent = Display,
        })

        local ArrowImage = New("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Image = ArrowIcon and ArrowIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = ArrowIcon and ArrowIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = ArrowIcon and ArrowIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 0.5,
            Position = UDim2.fromScale(1, 0.5),
            Size = UDim2.fromOffset(16, 16),
            Parent = Display,
        })

        local SearchBox
        if Info.Searchable then
            SearchBox = New("TextBox", {
                BackgroundTransparency = 1,
                PlaceholderText = "Search...",
                Position = UDim2.fromOffset(-8, 0),
                Size = UDim2.new(1, -12, 1, 0),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = false,
                Parent = Display,
            })

            New("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                Parent = SearchBox,
            })
        end

        local SeamCoverHeight = 6
        local DropdownSeamCover = New("Frame", {
            BackgroundColor3 = Library.Scheme.MainColor,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(0, SeamCoverHeight),
            Visible = false,
            ZIndex = Display.ZIndex + 11,
            Parent = ScreenGui,
        })

        local DropdownDivider = New("Frame", {
            BackgroundColor3 = Library.Scheme.OutlineColor,
            BackgroundTransparency = 0.4,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(0, 1),
            Visible = false,
            ZIndex = Display.ZIndex + 12,
            Parent = ScreenGui,
        })

        local function RepositionDropdownSeam()
            local Pos = Display.AbsolutePosition
            local AbsSize = Display.AbsoluteSize

            DropdownSeamCover.Position = UDim2.fromOffset(
                Pos.X,
                Pos.Y + AbsSize.Y
            )
            DropdownSeamCover.Size = UDim2.fromOffset(
                AbsSize.X,
                SeamCoverHeight
            )
            DropdownDivider.Position = UDim2.fromOffset(
                Pos.X,
                Pos.Y + AbsSize.Y
            )
            DropdownDivider.Size = UDim2.fromOffset(
                AbsSize.X,
                1
            )
        end

        RepositionDropdownSeam()

        Library:GiveSignal(
            Display:GetPropertyChangedSignal("AbsolutePosition"):Connect(
                RepositionDropdownSeam
            )
        )
        Library:GiveSignal(
            Display:GetPropertyChangedSignal("AbsoluteSize"):Connect(
                RepositionDropdownSeam
            )
        )

        local MenuTable
        MenuTable = Library:AddContextMenu(Display, function()
                return UDim2.fromOffset(
                    Display.AbsoluteSize.X / Library.DPIScale,
                    0
                )
            end, function()
                return {
                    0.5,
                    Display.AbsoluteSize.Y
                }
            end, 2, function(Active: boolean)
                Display.TextTransparency = (Active and SearchBox) and 1 or 0

                ArrowImage.ImageTransparency = Active and 0 or 0.5
                ArrowImage.Rotation = Active and 180 or 0

                if SearchBox then
                    SearchBox.Text = ""
                    SearchBox.Visible = Active
                end

                DropdownSeamCover.Visible = Active
                DropdownDivider.Visible = Active

                if Active then
                    local DropdownMenu = MenuTable.Menu
                    local TargetSize = DropdownMenu.Size

                    DropdownMenu.Size = UDim2.new(
                        TargetSize.X.Scale,
                        TargetSize.X.Offset,
                        0,
                        0
                    )
                    TweenService:Create(
                        DropdownMenu,
                        TweenInfo.new(
                            0.18,
                            Enum.EasingStyle.Quint,
                            Enum.EasingDirection.Out
                        ),
                        {
                            Size = TargetSize
                        }
                    ):Play()
                end
            end
        )

        Dropdown.Menu = MenuTable

        do
            local DropdownMenu = MenuTable.Menu

            DropdownMenu.BorderSizePixel = 0
            DropdownMenu.BackgroundColor3 = Library.Scheme.MainColor

            if Library.Registry[DropdownMenu] then
                Library.Registry[DropdownMenu].BackgroundColor3 = "MainColor"
            else
                Library.Registry[DropdownMenu] = {
                    BackgroundColor3 = "MainColor"
                }
            end

            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, 5),
                    Parent = DropdownMenu,
                })
            )

            Library:AddOutline(DropdownMenu)
        end

        do
            local OriginalMenuClose = MenuTable.Close
            local ClosingTween = nil

            function MenuTable:Close()
                if not MenuTable.Active or ClosingTween then
                    return
                end

                local DropdownMenu = MenuTable.Menu
                local CurrentSize = DropdownMenu.Size

                ClosingTween = TweenService:Create(
                    DropdownMenu,
                    TweenInfo.new(
                        0.14,
                        Enum.EasingStyle.Quad,
                        Enum.EasingDirection.In
                    ),
                    {
                        Size = UDim2.new(
                            CurrentSize.X.Scale,
                            CurrentSize.X.Offset,
                            0,
                            0
                        )
                    }
                )

                ClosingTween:Play()

                ClosingTween.Completed:Once(function()
                    ClosingTween = nil

                    DropdownSeamCover.Visible = false
                    DropdownDivider.Visible = false
                    OriginalMenuClose(MenuTable)
                end)
            end
        end

        function Dropdown:RecalculateListSize(Count)
            local Y = math.clamp((Count or GetTableSize(Dropdown.Values)) * 21, 0, Info.MaxVisibleDropdownItems * 21)

            MenuTable:SetSize(function()
                return UDim2.fromOffset(Display.AbsoluteSize.X / Library.DPIScale, Y)
            end)
        end

        function Dropdown:UpdateColors()
            if Library.Unloaded then
                return
            end

            Label.TextTransparency = Dropdown.Disabled and 0.8 or 0
            Display.TextTransparency = Dropdown.Disabled and 0.8 or 0
            ArrowImage.ImageTransparency = Dropdown.Disabled and 0.8 or MenuTable.Active and 0 or 0.5
        end

        function Dropdown:Display()
            if Library.Unloaded then
                return
            end

            local Str = ""

            if Info.Multi then
                for _, Value in Dropdown.Values do
                    if Dropdown.Value[Value] then
                        Str = Str
                            .. (Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(Value)) or tostring(Value))
                            .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
            else
                Str = Dropdown.Value and tostring(Dropdown.Value) or ""
                if Str ~= "" and Info.FormatDisplayValue then
                    Str = tostring(Info.FormatDisplayValue(Str))
                end
            end

            if #Str > 25 then
                Str = Str:sub(1, 22) .. "..."
            end

            Display.Text = (Str == "" and "---" or Str)
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local Table = {}

                for Value, _ in Dropdown.Value do
                    table.insert(Table, Value)
                end

                return Table
            end

            return Dropdown.Value and 1 or 0
        end

        local Buttons = {}
        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues

            for Button, _ in Buttons do
                Button:Destroy()
            end
            table.clear(Buttons)

            local Count = 0
            for _, Value in Values do
                if SearchBox and not tostring(Value):lower():find(SearchBox.Text:lower(), 1, true) then
                    continue
                end

                Count += 1
                local IsDisabled = table.find(DisabledValues, Value)
                local Table = {}

                local Button = New("TextButton", {
                    BackgroundColor3 = "MainColor",
                    BackgroundTransparency = 1,
                    LayoutOrder = IsDisabled and 1 or 0,
                    Size = UDim2.new(1, 0, 0, 21),
                    Text = tostring(Value),
                    TextSize = 14,
                    TextTransparency = 0.5,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = MenuTable.Menu,
                })
                local ButtonPadding = New("UIPadding", {
                    PaddingLeft = UDim.new(0, 7),
                    PaddingRight = UDim.new(0, 7),
                    Parent = Button,
                })

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    Button.BackgroundTransparency = Selected and 0 or 1
                    Button.TextTransparency = IsDisabled and 0.8 or Selected and 0 or 0.5
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function()
                        local Try = not Selected

                        if not (Dropdown:GetActiveValues() == 1 and not Try and not Info.AllowNull) then
                            Selected = Try
                            if Info.Multi then
                                Dropdown.Value[Value] = Selected and true or nil
                            else
                                Dropdown.Value = Selected and Value or nil
                            end

                            for _, OtherButton in Buttons do
                                OtherButton:UpdateButton()
                            end
                        end

                        Table:UpdateButton()
                        Dropdown:Display()

                        Library:UpdateDependencyBoxes()
                        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
                    end)
                end

                Button.MouseEnter:Connect(function()
                    if IsDisabled or Selected then
                        return
                    end
                    TweenService:Create(Button, Library.TweenInfo, { TextTransparency = 0.15 }):Play()
                    TweenService:Create(ButtonPadding, Library.TweenInfo, { PaddingLeft = UDim.new(0, 11) }):Play()
                end)
                Button.MouseLeave:Connect(function()
                    if not IsDisabled and not Selected then
                        TweenService:Create(Button, Library.TweenInfo, { TextTransparency = 0.5 }):Play()
                    end
                    TweenService:Create(ButtonPadding, Library.TweenInfo, { PaddingLeft = UDim.new(0, 7) }):Play()
                end)

                Table:UpdateButton()
                Dropdown:Display()

                Buttons[Button] = Table
            end

            Dropdown:RecalculateListSize(Count)
        end

        function Dropdown:SetValue(Value)
            if Info.Multi then
                local Table = {}

                for Val, Active in Value or {} do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:Display()
            for _, Button in Buttons do
                Button:UpdateButton()
            end

            if not Dropdown.Disabled then
                Library:UpdateDependencyBoxes()
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetValues(Values)
            Dropdown.Values = Values
            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(Values)
            if typeof(Values) == "table" then
                for _, val in Values do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(Values) == "string" then
                table.insert(Dropdown.Values, Values)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(DisabledValues)
            Dropdown.DisabledValues = DisabledValues
            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in DisabledValues do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabled(Disabled: boolean)
            Dropdown.Disabled = Disabled

            if Dropdown.TooltipTable then
                Dropdown.TooltipTable.Disabled = Dropdown.Disabled
            end

            MenuTable:Close()
            Display.Active = not Dropdown.Disabled
            Dropdown:UpdateColors()
        end

        function Dropdown:SetVisible(Visible: boolean)
            Dropdown.Visible = Visible

            Holder.Visible = Dropdown.Visible
            Groupbox:Resize()
        end

        function Dropdown:SetText(Text: string)
            Dropdown.Text = Text
            Holder.Size = UDim2.new(1, 0, 0, Text and 39 or 21)

            Label.Text = Text and Text or ""
            Label.Visible = not not Text
        end

        Display.MouseButton1Click:Connect(function()
            if Dropdown.Disabled then
                return
            end

            MenuTable:Toggle()
        end)

        if SearchBox then
            SearchBox:GetPropertyChangedSignal("Text"):Connect(Dropdown.BuildDropdownList)
        end

        local Defaults = {}
        if typeof(Info.Default) == "string" then
            local Index = table.find(Dropdown.Values, Info.Default)
            if Index then
                table.insert(Defaults, Index)
            end
        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local Index = table.find(Dropdown.Values, Value)
                if Index then
                    table.insert(Defaults, Index)
                end
            end
        elseif Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if not Info.Multi then
                    break
                end
            end
        end

        if ExistingDropdown ~= nil and ExistingDropdown.Value ~= nil then
            if Info.Multi then
                if typeof(ExistingDropdown.Value) == "table" then
                    Dropdown.Value = ExistingDropdown.Value
                end
            elseif table.find(Dropdown.Values, ExistingDropdown.Value) then
                Dropdown.Value = ExistingDropdown.Value
            end
        end

        if typeof(Dropdown.Tooltip) == "string" or typeof(Dropdown.DisabledTooltip) == "string" then
            Dropdown.TooltipTable = Library:AddTooltip(Dropdown.Tooltip, Dropdown.DisabledTooltip, Display)
            Dropdown.TooltipTable.Disabled = Dropdown.Disabled
        end

        Dropdown:UpdateColors()
        Dropdown:Display()
        Dropdown:BuildDropdownList()
        Groupbox:Resize()

        Dropdown.Holder = Holder
        table.insert(Groupbox.Elements, Dropdown)

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        Options[Idx] = Dropdown

        Library:PlayElementEntrance(Groupbox, Dropdown.Holder)

        return Dropdown
    end

    function Funcs:AddViewport(Idx, Info)
        Info = Library:Validate(Info, Templates.Viewport)

        local Groupbox = self
        local Container = Groupbox.Container

        local Dragging, Pinching = false, false
        local LastMousePos, LastPinchDist = nil, 0

        local ViewportObject = Info.Object
        if Info.Clone and typeof(Info.Object) == "Instance" then
            if Info.Object.Archivable then
                ViewportObject = ViewportObject:Clone()
            else
                Info.Object.Archivable = true
                ViewportObject = ViewportObject:Clone()
                Info.Object.Archivable = false
            end
        end

        local Viewport = {
            Object = ViewportObject,
            Camera = if not Info.Camera then Instance.new("Camera") else Info.Camera,
            Interactive = Info.Interactive,
            AutoFocus = Info.AutoFocus,
            Visible = Info.Visible,
            Type = "Viewport",
        }

        assert(
            typeof(Viewport.Object) == "Instance" and (Viewport.Object:IsA("BasePart") or Viewport.Object:IsA("Model")),
            "Instance must be a BasePart or Model."
        )

        assert(
            typeof(Viewport.Camera) == "Instance" and Viewport.Camera:IsA("Camera"),
            "Camera must be a valid Camera instance."
        )

        local function GetModelSize(model)
            if model:IsA("BasePart") then
                return model.Size
            end

            return select(2, model:GetBoundingBox())
        end

        local function FocusCamera()
            local ModelSize = GetModelSize(Viewport.Object)
            local MaxExtent = math.max(ModelSize.X, ModelSize.Y, ModelSize.Z)
            local CameraDistance = MaxExtent * 2
            local ModelPosition = Viewport.Object:GetPivot().Position

            Viewport.Camera.CFrame =
                CFrame.new(ModelPosition + Vector3.new(0, MaxExtent / 2, CameraDistance), ModelPosition)
        end

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Viewport.Visible,
            Parent = Container,
        })

        local Box = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ViewportFrame = New("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
            CurrentCamera = Viewport.Camera,
            Active = Viewport.Interactive,
        })

        ViewportFrame.MouseEnter:Connect(function()
            if not Viewport.Interactive then
                return
            end

            if Groupbox.Tab and Groupbox.Tab.ScrollFrame then
                Groupbox.Tab.ScrollFrame.ScrollingEnabled = false
            end
        end)

        ViewportFrame.MouseLeave:Connect(function()
            if not Viewport.Interactive then
                return
            end

            if Groupbox.Tab and Groupbox.Tab.ScrollFrame then
                Groupbox.Tab.ScrollFrame.ScrollingEnabled = true
            end
        end)

        ViewportFrame.InputBegan:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = true
                LastMousePos = input.Position
            elseif input.UserInputType == Enum.UserInputType.Touch and not Pinching then
                Dragging = true
                LastMousePos = input.Position
            end
        end)

        Library:GiveSignal(UserInputService.InputEnded:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = false
            elseif input.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end))

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Dragging or Pinching then
                return
            end

            if
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            then
                local MouseDelta = input.Position - LastMousePos
                LastMousePos = input.Position

                local Position = Viewport.Object:GetPivot().Position
                local Camera = Viewport.Camera

                local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), -MouseDelta.X * 0.01)
                Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Camera.CFrame

                local RotationX = CFrame.fromAxisAngle(Camera.CFrame.RightVector, -MouseDelta.Y * 0.01)
                local PitchedCFrame = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Camera.CFrame

                if PitchedCFrame.UpVector.Y > 0.1 then
                    Camera.CFrame = PitchedCFrame
                end
            end
        end))

        ViewportFrame.InputChanged:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local ZoomAmount = input.Position.Z * 2
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * ZoomAmount
            end
        end)

        Library:GiveSignal(UserInputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Library:MouseIsOverFrame(ViewportFrame, touchPositions[1]) then
                return
            end

            if state == Enum.UserInputState.Begin then
                Pinching = true
                Dragging = false
                LastPinchDist = (touchPositions[1] - touchPositions[2]).Magnitude
            elseif state == Enum.UserInputState.Change then
                local currentDist = (touchPositions[1] - touchPositions[2]).Magnitude
                local delta = (currentDist - LastPinchDist) * 0.1
                LastPinchDist = currentDist
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * delta
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                Pinching = false
            end
        end))

        Viewport.Object.Parent = ViewportFrame
        if Viewport.AutoFocus then
            FocusCamera()
        end

        function Viewport:SetObject(Object: Instance, Clone: boolean?)
            assert(Object, "Object cannot be nil.")

            if Clone then
                Object = Object:Clone()
            end

            if Viewport.Object then
                Viewport.Object:Destroy()
            end

            Viewport.Object = Object
            Viewport.Object.Parent = ViewportFrame

            Groupbox:Resize()
        end

        function Viewport:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Viewport:Focus()
            if not Viewport.Object then
                return
            end

            FocusCamera()
        end

        function Viewport:SetCamera(Camera: Instance)
            assert(
                Camera and typeof(Camera) == "Instance" and Camera:IsA("Camera"),
                "Camera must be a valid Camera instance."
            )

            Viewport.Camera = Camera
            ViewportFrame.CurrentCamera = Camera
        end

        function Viewport:SetInteractive(Interactive: boolean)
            Viewport.Interactive = Interactive
            ViewportFrame.Active = Interactive
        end

        function Viewport:SetVisible(Visible: boolean)
            Viewport.Visible = Visible

            Holder.Visible = Viewport.Visible
            Groupbox:Resize()
        end

        Groupbox:Resize()

        Viewport.Holder = Holder
        table.insert(Groupbox.Elements, Viewport)

        Options[Idx] = Viewport

        Library:PlayElementEntrance(Groupbox, Viewport.Holder)

        return Viewport
    end

    function Funcs:AddImage(Idx, Info)
        Info = Library:Validate(Info, Templates.Image)

        local Groupbox = self
        local Container = Groupbox.Container

        local Image = {
            Image = Info.Image,
            Color = Info.Color,
            RectOffset = Info.RectOffset,
            RectSize = Info.RectSize,
            Height = Info.Height,
            ScaleType = Info.ScaleType,
            Transparency = Info.Transparency,
            BackgroundTransparency = Info.BackgroundTransparency,

            Visible = Info.Visible,
            Type = "Image",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Image.Visible,
            Parent = Container,
        })

        local Box = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            BackgroundTransparency = Image.BackgroundTransparency,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ImageProperties = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = Image.Image,
            ImageTransparency = Image.Transparency,
            ImageColor3 = Image.Color,
            ImageRectOffset = Image.RectOffset,
            ImageRectSize = Image.RectSize,
            ScaleType = Image.ScaleType,
            Parent = Box,
        }

        local Icon = Library:GetCustomIcon(ImageProperties.Image)
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        ImageProperties.Image = Icon.Url
        ImageProperties.ImageRectOffset = Icon.ImageRectOffset
        ImageProperties.ImageRectSize = Icon.ImageRectSize

        local ImageLabel = New("ImageLabel", ImageProperties)

        function Image:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Image.Height = Height
            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Image:SetImage(NewImage: string)
            assert(typeof(NewImage) == "string", "Image must be a string.")

            local Icon = Library:GetCustomIcon(NewImage)
            assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

            NewImage = Icon.Url
            Image.RectOffset = Icon.ImageRectOffset
            Image.RectSize = Icon.ImageRectSize

            ImageLabel.Image = NewImage
            Image.Image = NewImage
        end

        function Image:SetColor(Color: Color3)
            assert(typeof(Color) == "Color3", "Color must be a Color3 value.")

            ImageLabel.ImageColor3 = Color
            Image.Color = Color
        end

        function Image:SetRectOffset(RectOffset: Vector2)
            assert(typeof(RectOffset) == "Vector2", "RectOffset must be a Vector2 value.")

            ImageLabel.ImageRectOffset = RectOffset
            Image.RectOffset = RectOffset
        end

        function Image:SetRectSize(RectSize: Vector2)
            assert(typeof(RectSize) == "Vector2", "RectSize must be a Vector2 value.")

            ImageLabel.ImageRectSize = RectSize
            Image.RectSize = RectSize
        end

        function Image:SetScaleType(ScaleType: Enum.ScaleType)
            assert(
                typeof(ScaleType) == "EnumItem" and ScaleType:IsA("ScaleType"),
                "ScaleType must be a valid Enum.ScaleType."
            )

            ImageLabel.ScaleType = ScaleType
            Image.ScaleType = ScaleType
        end

        function Image:SetTransparency(Transparency: number)
            assert(typeof(Transparency) == "number", "Transparency must be a number between 0 and 1.")
            assert(Transparency >= 0 and Transparency <= 1, "Transparency must be between 0 and 1.")

            ImageLabel.ImageTransparency = Transparency
            Image.Transparency = Transparency
        end

        function Image:SetVisible(Visible: boolean)
            Image.Visible = Visible

            Holder.Visible = Image.Visible
            Groupbox:Resize()
        end

        Groupbox:Resize()

        Image.Holder = Holder
        table.insert(Groupbox.Elements, Image)

        Options[Idx] = Image

        Library:PlayElementEntrance(Groupbox, Image.Holder)

        return Image
    end

    function Funcs:AddVideo(Idx, Info)
        Info = Library:Validate(Info, Templates.Video)

        local Groupbox = self
        local Container = Groupbox.Container

        local Video = {
            Video = Info.Video,
            Looped = Info.Looped,
            Playing = Info.Playing,
            Volume = Info.Volume,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "Video",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Video.Visible,
            Parent = Container,
        })

        local Box = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "MainColor",
            BorderColor3 = "OutlineColor",
            BorderSizePixel = 1,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local VideoFrameInstance = New("VideoFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Video = Video.Video,
            Looped = Video.Looped,
            Volume = Video.Volume,
            Parent = Box,
        })

        VideoFrameInstance.Playing = Video.Playing

        function Video:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Video.Height = Height
            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Video:SetVideo(NewVideo: string)
            assert(typeof(NewVideo) == "string", "Video must be a string.")

            VideoFrameInstance.Video = NewVideo
            Video.Video = NewVideo
        end

        function Video:SetLooped(Looped: boolean)
            assert(typeof(Looped) == "boolean", "Looped must be a boolean.")

            VideoFrameInstance.Looped = Looped
            Video.Looped = Looped
        end

        function Video:SetVolume(Volume: number)
            assert(typeof(Volume) == "number", "Volume must be a number between 0 and 10.")

            VideoFrameInstance.Volume = Volume
            Video.Volume = Volume
        end

        function Video:SetPlaying(Playing: boolean)
            assert(typeof(Playing) == "boolean", "Playing must be a boolean.")

            VideoFrameInstance.Playing = Playing
            Video.Playing = Playing
        end

        function Video:Play()
            VideoFrameInstance.Playing = true
            Video.Playing = true
        end

        function Video:Pause()
            VideoFrameInstance.Playing = false
            Video.Playing = false
        end

        function Video:SetVisible(Visible: boolean)
            Video.Visible = Visible

            Holder.Visible = Video.Visible
            Groupbox:Resize()
        end

        Groupbox:Resize()

        Video.Holder = Holder
        Video.VideoFrame = VideoFrameInstance
        table.insert(Groupbox.Elements, Video)

        Options[Idx] = Video

        Library:PlayElementEntrance(Groupbox, Video.Holder)

        return Video
    end

    function Funcs:AddUIPassthrough(Idx, Info)
        Info = Library:Validate(Info, Templates.UIPassthrough)

        local Groupbox = self
        local Container = Groupbox.Container

        assert(Info.Instance, "Instance must be provided.")
        assert(
            typeof(Info.Instance) == "Instance" and Info.Instance:IsA("GuiBase2d"),
            "Instance must inherit from GuiBase2d."
        )
        assert(typeof(Info.Height) == "number" and Info.Height > 0, "Height must be a number greater than 0.")

        local Passthrough = {
            Instance = Info.Instance,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "UIPassthrough",
        }

        local Holder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, Info.Height),
            Visible = Passthrough.Visible,
            Parent = Container,
        })

        Passthrough.Instance.Parent = Holder

        Groupbox:Resize()

        function Passthrough:SetHeight(Height: number)
            assert(typeof(Height) == "number" and Height > 0, "Height must be a number greater than 0.")

            Passthrough.Height = Height
            Holder.Size = UDim2.new(1, 0, 0, Height)
            Groupbox:Resize()
        end

        function Passthrough:SetInstance(Instance: Instance)
            assert(Instance, "Instance must be provided.")
            assert(
                typeof(Instance) == "Instance" and Instance:IsA("GuiBase2d"),
                "Instance must inherit from GuiBase2d."
            )

            if Passthrough.Instance then
                Passthrough.Instance.Parent = nil
            end

            Passthrough.Instance = Instance
            Passthrough.Instance.Parent = Holder
        end

        function Passthrough:SetVisible(Visible: boolean)
            Passthrough.Visible = Visible

            Holder.Visible = Passthrough.Visible
            Groupbox:Resize()
        end

        Passthrough.Holder = Holder
        table.insert(Groupbox.Elements, Passthrough)

        Options[Idx] = Passthrough

        Library:PlayElementEntrance(Groupbox, Passthrough.Holder)

        return Passthrough
    end

    function Funcs:AddDependencyBox()
        local Groupbox = self
        local Container = Groupbox.Container

        local DepboxContainer
        local DepboxList

        do
            DepboxContainer = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })

            DepboxList = New("UIListLayout", {
                Padding = UDim.new(0, 8),
                Parent = DepboxContainer,
            })
        end

        local Depbox = {
            Visible = false,
            Dependencies = {},

            Holder = DepboxContainer,
            Container = DepboxContainer,

            Elements = {},
            DependencyBoxes = {},
        }

        function Depbox:Resize()
            DepboxContainer.Size = UDim2.new(1, 0, 0, DepboxList.AbsoluteContentSize.Y / Library.DPIScale)
            Groupbox:Resize()
        end

        function Depbox:Update(CancelSearch)
            for _, Dependency in Depbox.Dependencies do
                local Element = Dependency[1]
                local Value = Dependency[2]

                if Element.Type == "Toggle" and Element.Value ~= Value then
                    DepboxContainer.Visible = false
                    Depbox.Visible = false
                    return
                elseif Element.Type == "Dropdown" then
                    if typeof(Element.Value) == "table" then
                        if not Element.Value[Value] then
                            DepboxContainer.Visible = false
                            Depbox.Visible = false
                            return
                        end
                    else
                        if Element.Value ~= Value then
                            DepboxContainer.Visible = false
                            Depbox.Visible = false
                            return
                        end
                    end
                end
            end

            Depbox.Visible = true
            DepboxContainer.Visible = true
            if not Library.Searching then
                task.defer(function()
                    Depbox:Resize()
                end)
            elseif not CancelSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        DepboxList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if not Depbox.Visible then
                return
            end

            Depbox:Resize()
        end)

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in Dependencies do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            Depbox.Dependencies = Dependencies
            Depbox:Update()
        end

        DepboxContainer:GetPropertyChangedSignal("Visible"):Connect(function()
            Depbox:Resize()
        end)

        setmetatable(Depbox, BaseGroupbox)

        table.insert(Groupbox.DependencyBoxes, Depbox)
        table.insert(Library.DependencyBoxes, Depbox)

        return Depbox
    end

    function Funcs:AddDependencyGroupbox()
        local Groupbox = self
        local Tab = Groupbox.Tab
        local BoxHolder = Groupbox.BoxHolder

        local DepGroupboxContainer
        local DepGroupboxList

        do
            DepGroupboxContainer = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                Size = UDim2.fromScale(1, 0),
                Visible = false,
                Parent = BoxHolder,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, Library.CornerRadius),
                    Parent = DepGroupboxContainer,
                })
            )
            Library:AddOutline(DepGroupboxContainer)

            DepGroupboxList = New("UIListLayout", {
                Padding = UDim.new(0, 8),
                Parent = DepGroupboxContainer,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 7),
                PaddingLeft = UDim.new(0, 7),
                PaddingRight = UDim.new(0, 7),
                PaddingTop = UDim.new(0, 7),
                Parent = DepGroupboxContainer,
            })
        end

        local DepGroupbox = {
            Visible = false,
            Dependencies = {},

            BoxHolder = BoxHolder,
            Holder = DepGroupboxContainer,
            Container = DepGroupboxContainer,

            Tab = Tab,
            Elements = {},
            DependencyBoxes = {},
        }

        function DepGroupbox:Resize()
            DepGroupboxContainer.Size = UDim2.new(1, 0, 0, (DepGroupboxList.AbsoluteContentSize.Y / Library.DPIScale) + 18)
        end

        function DepGroupbox:Update(CancelSearch)
            for _, Dependency in DepGroupbox.Dependencies do
                local Element = Dependency[1]
                local Value = Dependency[2]

                if Element.Type == "Toggle" and Element.Value ~= Value then
                    DepGroupboxContainer.Visible = false
                    DepGroupbox.Visible = false
                    return
                elseif Element.Type == "Dropdown" then
                    if typeof(Element.Value) == "table" then
                        if not Element.Value[Value] then
                            DepGroupboxContainer.Visible = false
                            DepGroupbox.Visible = false
                            return
                        end
                    else
                        if Element.Value ~= Value then
                            DepGroupboxContainer.Visible = false
                            DepGroupbox.Visible = false
                            return
                        end
                    end
                end
            end

            DepGroupbox.Visible = true
            if not Library.Searching then
                DepGroupboxContainer.Visible = true
                DepGroupbox:Resize()
            elseif not CancelSearch then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function DepGroupbox:SetupDependencies(Dependencies)
            for _, Dependency in Dependencies do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            DepGroupbox.Dependencies = Dependencies
            DepGroupbox:Update()
        end

        setmetatable(DepGroupbox, BaseGroupbox)

        table.insert(Tab.DependencyGroupboxes, DepGroupbox)
        table.insert(Library.DependencyBoxes, DepGroupbox)

        return DepGroupbox
    end

    function Funcs:AddTabbox()
        local Groupbox = self
        local Container = Groupbox.Container

        if Groupbox.TitleLine then
            Groupbox.TitleLine:Destroy()
            Groupbox.TitleLine = nil
        end

        -- Outer wrapper in the parent groupbox's list
        local TabboxWrapper = New("Frame", {
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 3)
            end,
            Size = UDim2.fromScale(1, 0),
            Parent = Container,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, Library.CornerRadius),
                Parent = TabboxWrapper,
            })
        )
        Library:AddOutline(TabboxWrapper)

        -- Tab button row inside the styled container
        local TabButtonRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 36),
            Parent = TabboxWrapper,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 0),
            Parent = TabButtonRow,
        })

        local InnerTabbox = {
            ActiveTab = nil,
            Tabs = {},
            Groupbox = Groupbox,
            BoxHolder = TabboxWrapper,
        }

        function InnerTabbox:ForceResize()
            if InnerTabbox.ActiveTab then
                InnerTabbox.ActiveTab:Resize()
            end
            if Groupbox and Groupbox.Resize then
                Groupbox:Resize()
            end
        end

        local TotalButtons = 0
        local InnerTabTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

        function InnerTabbox:AddTab(Name, IconName)
            TotalButtons = TotalButtons + 1

            local BoxIcon = Library:GetCustomIcon(IconName)

            -- Icon button for this tab
            local Button = New("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 34),
                Text = "",
                Parent = TabButtonRow,
            })

            local ButtonIcon
            if BoxIcon then
                ButtonIcon = New("ImageLabel", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Image = BoxIcon.Url,
                    ImageColor3 = BoxIcon.Custom and "WhiteColor" or "AccentColor",
                    ImageRectOffset = BoxIcon.ImageRectOffset,
                    ImageRectSize = BoxIcon.ImageRectSize,
                    ImageTransparency = 0.5,
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(20, 20),
                    Parent = Button,
                })
            end

            -- Accent indicator bar at the bottom
            local Indicator = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 1),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = UDim2.new(0.5, 0, 1, 0),
                Size = UDim2.new(0.6, 0, 0, 2),
                Parent = Button,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(1, 0),
                    Parent = Indicator,
                })
            )

            -- Content container for this tab's elements (inside the styled wrapper)
            local TabContainer = New("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 37),
                Size = UDim2.new(1, 0, 0, 0),
                Visible = false,
                Parent = TabboxWrapper,
            })
            local TabList = New("UIListLayout", {
                Padding = UDim.new(0, 8),
                Parent = TabContainer,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 6),
                PaddingLeft = UDim.new(0, 7),
                PaddingRight = UDim.new(0, 7),
                PaddingTop = UDim.new(0, 5),
                Parent = TabContainer,
            })

            local Tab = {
                ButtonHolder = Button,
                Container = TabContainer,

                Tab = Groupbox.Tab or Groupbox,
                Elements = {},
                DependencyBoxes = {},
            }

            function Tab:Show()
                if InnerTabbox.ActiveTab then
                    InnerTabbox.ActiveTab:Hide()
                end

                if ButtonIcon then
                    TweenService:Create(ButtonIcon, InnerTabTweenInfo, { ImageTransparency = 0 }):Play()
                end
                TweenService:Create(Indicator, InnerTabTweenInfo, { BackgroundTransparency = 0, Size = UDim2.new(0.6, 0, 0, 2) }):Play()
                TabContainer.Visible = true

                InnerTabbox.ActiveTab = Tab
                Tab:Resize()
            end

            function Tab:Hide()
                if ButtonIcon then
                    TweenService:Create(ButtonIcon, InnerTabTweenInfo, { ImageTransparency = 0.5 }):Play()
                end
                TweenService:Create(Indicator, InnerTabTweenInfo, { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 2) }):Play()
                TabContainer.Visible = false

                InnerTabbox.ActiveTab = nil
            end


            function Tab:Resize()
                if InnerTabbox.ActiveTab ~= Tab then
                    return
                end

                task.defer(function()
                    if not TabContainer.Parent or InnerTabbox.ActiveTab ~= Tab then
                        return
                    end

                    local Scale = Library.DPIScale *
                        (Library.IsMobile and UI_CONFIG.MobileWindowScale or 1)

                    Scale = math.max(Scale, 0.01)

                    local ContentHeight = math.ceil(
                        TabList.AbsoluteContentSize.Y / Scale
                    )

                    -- Atualiza o tamanho do conteúdo
                    TabContainer.Size = UDim2.new(
                        1, 0,
                        0, ContentHeight + 12
                    )

                    -- Atualiza o tamanho externo do Tabbox
                    TabboxWrapper.Size = UDim2.new(
                        1, 0,
                        0, 37 + ContentHeight + 12
                    )

                    -- Atualiza o Groupbox pai
                    Groupbox:Resize()

                    -- Atualiza novamente após o Roblox recalcular o layout
                    task.defer(function()
                        if TabContainer.Parent and InnerTabbox.ActiveTab == Tab then
                            Groupbox:Resize()
                        end
                    end)
                end)
            end

            --// Automatic nested TabBox resize
            local ResizeQueued = false

            local function QueueResize()
                if ResizeQueued then
                    return
                end

                ResizeQueued = true

                task.defer(function()
                    ResizeQueued = false

                    if TabContainer.Parent and TabboxWrapper.Parent and InnerTabbox.ActiveTab == Tab then
                        Tab:Resize()
                    end
                end)
            end

            Library:GiveSignal(
                TabList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(QueueResize)
            )

            Library:GiveSignal(TabContainer.ChildAdded:Connect(QueueResize))
            Library:GiveSignal(TabContainer.ChildRemoved:Connect(QueueResize))

            -- Auto-show first tab
            if not InnerTabbox.ActiveTab then
                Tab:Show()
            end

            Button.MouseButton1Click:Connect(Tab.Show)
            Library:AddTooltip(Name, nil, Button)

            setmetatable(Tab, BaseGroupbox)

            InnerTabbox.Tabs[Name] = Tab

            return Tab
        end

        Groupbox.NestedTabboxes = Groupbox.NestedTabboxes or {}
        table.insert(Groupbox.NestedTabboxes, InnerTabbox)

        Library:PlayElementEntrance(Groupbox, TabboxWrapper)

        return InnerTabbox
    end

    BaseGroupbox.__index = Funcs
    BaseGroupbox.__namecall = function(_, Key, ...)
        return Funcs[Key](...)
    end
end

function Library:SetFont(FontFace)
    if typeof(FontFace) == "EnumItem" then
        FontFace = Font.fromEnum(FontFace)
    end

    Library.Scheme.Font = FontFace
    Library:UpdateColorsUsingRegistry()
end

function Library:SetNotifySide(Side: string)
    Library.NotifySide = Side

    for PositionName in NotificationAreas do
        LayoutNotificationArea(PositionName)
        ReflowNotifications(PositionName)
    end
end

function Library:Notify(...)
    if LibNotify then
        local Info = select(1, ...)
        local Raw = typeof(Info) == "table" and Info or {
            Description = tostring(Info),
            Duration = select(2, ...),
            SoundId = select(3, ...),
        }

        local Time = Raw.Duration or Raw.Time or 5
        local Steps = typeof(Raw.Steps) == "number" and Raw.Steps or nil
        local Side = Library.NotifySide:lower() == "left" and "Left" or "Right"
        local Place = Raw.Position
        local Position = Side
        if Place == "Bottom" then
            Position = "Bottom " .. Side
        elseif Place == "Center" then
            Position = Side
        else
            Position = "Top " .. Side
        end

        local Icon = Raw.Icon or Raw.BigIcon
        local Options = {
            Title = Raw.Title ~= nil and tostring(Raw.Title) or tostring(Raw.Description or ""),
            Content = Raw.Title ~= nil and tostring(Raw.Description or "") or "",
            Type = Raw.Type,
            Position = Position,
            Color = Raw.IconColor,
            Icon = IsValidCustomIcon(Icon) and Icon or nil,
            Sound = Raw.SoundId,
            Stack = Steps == nil,
        }

        if Steps then
            Options.Value = 0
            Options.Persistent = true
        elseif Raw.Persist or typeof(Time) == "Instance" then
            Options.Persistent = true
        else
            Options.Duration = Time
        end

        local Handle = LibNotify:Send(Options)
        local Data = { Destroyed = false }

        if typeof(Time) == "Instance" then
            Time.Destroying:Once(function()
                Data:Destroy()
            end)
        end

        function Data:ChangeTitle(Text)
            Handle.Update({ Title = tostring(Text) })
        end

        function Data:ChangeDescription(Text)
            Handle.Update({ Content = tostring(Text) })
        end

        function Data:ChangeStep(NewStep)
            if Steps then
                Handle.Update({ Value = math.clamp((NewStep or 0) / Steps, 0, 1) })
            end
        end

        function Data:Resize() end

        function Data:Destroy()
            if Data.Destroyed then
                return
            end
            Data.Destroyed = true
            Handle.Dismiss()
        end

        return Data
    end

    local Data = {}
    local Info = select(1, ...)

    if typeof(Info) == "table" then
        Data.Title = Info.Title ~= nil and tostring(Info.Title) or nil
        Data.Description = Info.Description ~= nil and tostring(Info.Description) or ""
        Data.Time = Info.Duration or Info.Time or 5
        Data.SoundId = Info.SoundId
        Data.Steps = Info.Steps
        Data.Persist = Info.Persist
        Data.Type = Info.Type
        Data.Icon = Info.Icon or Info.BigIcon
        Data.IconColor = Info.IconColor
        Data.Position = NotificationAreas[Info.Position] and Info.Position or "Top"
    else
        Data.Description = tostring(Info)
        Data.Time = select(2, ...) or 5
        Data.SoundId = select(3, ...)
        Data.Position = "Top"
    end
    Data.Destroyed = false

    local Area = NotificationAreas[Data.Position]
    local List = StackLists[Data.Position]

    --// Cor / ícone \\--
    local TypeInfo = Data.Type and NotificationTypes[Data.Type]
    local AccentColor = Data.IconColor or (TypeInfo and TypeInfo.Color)
    local AccentValue = AccentColor or "AccentColor"
    local IconSource = Data.Icon or (TypeInfo and ResolveNotificationIcon(TypeInfo.Icons))

    local ParsedIcon
    if typeof(IconSource) == "table" then
        ParsedIcon = IconSource
    elseif IconSource then
        ParsedIcon = Library:GetCustomIcon(IconSource)
    end

    local UsesSteps = typeof(Data.Steps) == "number"
    local HasTimer = UsesSteps or (Data.Persist ~= true and typeof(Data.Time) ~= "Instance")

    local DeletedInstance = false
    local DeleteConnection = nil
    if typeof(Data.Time) == "Instance" then
        DeleteConnection = Data.Time.Destroying:Connect(function()
            DeletedInstance = true
            if DeleteConnection then
                DeleteConnection:Disconnect()
                DeleteConnection = nil
            end
        end)
    end

    local IsLeft = Library.NotifySide:lower() == "left"
    local OffscreenX = IsLeft and -40 or 40

    --// Card \\--
    local Card = New("CanvasGroup", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = function()
            return Library:GetBetterColor(Library.Scheme.BackgroundColor, 3)
        end,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        Parent = Area,
    })
    table.insert(
        Library.Corners,
        New("UICorner", {
            CornerRadius = UDim.new(0, Library.CornerRadius + 2),
            Parent = Card,
        })
    )
    Library:AddOutline(Card)

    -- Brilho suave da cor do tipo, vindo da esquerda
    local Glow = New("Frame", {
        BackgroundColor3 = AccentValue,
        Size = UDim2.fromScale(1, 1),
        Parent = Card,
    })
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.84),
            NumberSequenceKeypoint.new(0.65, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = Glow,
    })

    local Content = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        Parent = Card,
    })
    New("UIPadding", {
        PaddingBottom = UDim.new(0, 18),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 12),
        Parent = Content,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 10),
        Parent = Content,
    })

    --// Ícone (chip) \\--
    local IconHolder
    if ParsedIcon then
        IconHolder = New("Frame", {
            BackgroundColor3 = AccentValue,
            BackgroundTransparency = 0.86,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(32, 32),
            Parent = Content,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, Library.CornerRadius),
                Parent = IconHolder,
            })
        )
        New("UIStroke", {
            Color = AccentValue,
            Transparency = 0.7,
            Parent = IconHolder,
        })
        New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = ParsedIcon.Url,
            ImageColor3 = ParsedIcon.Custom and "WhiteColor" or AccentValue,
            ImageRectOffset = ParsedIcon.ImageRectOffset,
            ImageRectSize = ParsedIcon.ImageRectSize,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            Parent = IconHolder,
        })
    end

    --// Texto \\--
    local TextColumn = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, -((IconHolder and 42 or 0) + 28), 0, 0),
        Parent = Content,
    })
    New("UIFlexItem", {
        FlexMode = Enum.UIFlexMode.Grow,
        Parent = TextColumn,
    })
    New("UIListLayout", {
        Padding = UDim.new(0, 3),
        Parent = TextColumn,
    })

    local Title
    if Data.Title then
        Title = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            FontFace = Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold),
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Text = Data.Title,
            TextSize = 14,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = TextColumn,
        })
        if Library.Registry[Title] then
            Library.Registry[Title].FontFace = nil
        end
    end

    local Desc
    if Data.Description ~= "" then
        Desc = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.new(1, 0, 0, 0),
            Text = Data.Description,
            TextSize = Title and 13 or 14,
            TextTransparency = Title and 0.4 or 0.1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = TextColumn,
        })
    end

    --// Botão de fechar \\--
    local CloseIcon = Library:GetIcon("x")
    local CloseButton = New("TextButton", {
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        Size = UDim2.fromOffset(18, 18),
        Text = CloseIcon and "" or "×",
        TextSize = 16,
        TextTransparency = 0.5,
        Parent = Content,
    })
    local CloseImage
    if CloseIcon then
        CloseImage = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = CloseIcon.Url,
            ImageColor3 = "FontColor",
            ImageRectOffset = CloseIcon.ImageRectOffset,
            ImageRectSize = CloseIcon.ImageRectSize,
            ImageTransparency = 0.5,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Parent = CloseButton,
        })
    end
    CloseButton.MouseEnter:Connect(function()
        if CloseImage then
            TweenService:Create(CloseImage, Library.TweenInfo, { ImageTransparency = 0 }):Play()
        else
            TweenService:Create(CloseButton, Library.TweenInfo, { TextTransparency = 0 }):Play()
        end
    end)
    CloseButton.MouseLeave:Connect(function()
        if CloseImage then
            TweenService:Create(CloseImage, Library.TweenInfo, { ImageTransparency = 0.5 }):Play()
        else
            TweenService:Create(CloseButton, Library.TweenInfo, { TextTransparency = 0.5 }):Play()
        end
    end)
    CloseButton.MouseButton1Click:Connect(function()
        Data:Destroy()
    end)

    local TimerTrack = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 0.5,
        Position = UDim2.new(0, 12, 1, -7),
        Size = UDim2.new(1, -24, 0, 3),
        Visible = HasTimer,
        Parent = Card,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = TimerTrack,
    })

    local TimerFill = New("Frame", {
        BackgroundColor3 = AccentValue,
        Size = UsesSteps and UDim2.fromScale(0, 1) or UDim2.fromScale(1, 1),
        Parent = TimerTrack,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = TimerFill,
    })

    if Data.SoundId then
        local SoundId = Data.SoundId
        if typeof(SoundId) == "number" then
            SoundId = string.format("rbxassetid://%d", SoundId)
        end

        New("Sound", {
            SoundId = SoundId,
            Volume = 3,
            PlayOnRemove = true,
            Parent = SoundService,
        }):Destroy()
    end

    --// Empilhamento + entrada \\--
    table.insert(List, Card)
    Library.Notifications[Card] = Data

    ReflowNotifications(Data.Position, Card)
    Card.Position = UDim2.new(0, OffscreenX, Card.Position.Y.Scale, Card.Position.Y.Offset)

    local EnterTween = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TweenService:Create(Card, EnterTween, {
        Position = UDim2.new(0, 0, Card.Position.Y.Scale, Card.Position.Y.Offset),
        GroupTransparency = 0,
    }):Play()

    Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if Library.Unloaded or Data.Destroyed then
            return
        end
        ReflowNotifications(Data.Position)
    end)

    --// API \\--
    function Data:ChangeTitle(Text)
        if Title then
            Data.Title = tostring(Text)
            Title.Text = Data.Title
        end
    end

    function Data:ChangeDescription(Text)
        if Desc then
            Data.Description = tostring(Text)
            Desc.Text = Data.Description
        end
    end

    function Data:ChangeStep(NewStep)
        if UsesSteps then
            NewStep = math.clamp(NewStep or 0, 0, Data.Steps)
            local Alpha = Data.Steps > 0 and (NewStep / Data.Steps) or 1

            TweenService:Create(
                TimerFill,
                TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Size = UDim2.fromScale(Alpha, 1) }
            ):Play()
        end
    end

    function Data:Resize()
        ReflowNotifications(Data.Position)
    end

    function Data:Destroy()
        if Data.Destroyed then
            return
        end
        Data.Destroyed = true

        local Index = table.find(List, Card)
        if Index then
            table.remove(List, Index)
        end
        ReflowNotifications(Data.Position)

        if typeof(Data.Time) == "Instance" then
            pcall(Data.Time.Destroy, Data.Time)
        end
        if DeleteConnection then
            DeleteConnection:Disconnect()
        end

        local ExitTween = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        TweenService:Create(Card, ExitTween, {
            Position = UDim2.new(0, OffscreenX, Card.Position.Y.Scale, Card.Position.Y.Offset),
            GroupTransparency = 1,
        }):Play()

        task.delay(ExitTween.Time, function()
            Library.Notifications[Card] = nil
            Card:Destroy()
        end)
    end

    task.spawn(function()
        if Data.Persist then
            return
        elseif typeof(Data.Time) == "Instance" then
            repeat
                task.wait()
            until DeletedInstance or Data.Destroyed
        else
            if not UsesSteps then
                TweenService:Create(
                    TimerFill,
                    TweenInfo.new(Data.Time, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
                    { Size = UDim2.fromScale(0, 1) }
                ):Play()
            end
            task.wait(Data.Time)
        end

        if not Data.Destroyed then
            Data:Destroy()
        end
    end)

    return Data
end

function Library:CreateWindow(WindowInfo)
    WindowInfo = Library:Validate(WindowInfo, Templates.Window)
    Library.HasShownOnce = false
    Library.PendingEntrances = {}
    local ViewportSize: Vector2 = workspace.CurrentCamera.ViewportSize
    if RunService:IsStudio() and ViewportSize.X <= 5 and ViewportSize.Y <= 5 then
        repeat
            ViewportSize = workspace.CurrentCamera.ViewportSize
            task.wait()
        until ViewportSize.X > 5 and ViewportSize.Y > 5
    end

    local MaxX = ViewportSize.X - 64
    local MaxY = ViewportSize.Y - 64

    Library.OriginalMinSize =
        Vector2.new(math.min(Library.OriginalMinSize.X, MaxX), math.min(Library.OriginalMinSize.Y, MaxY))
    Library.MinSize = Library.OriginalMinSize

    WindowInfo.Size = UDim2.fromOffset(
        math.clamp(WindowInfo.Size.X.Offset, Library.MinSize.X, MaxX),
        math.clamp(WindowInfo.Size.Y.Offset, Library.MinSize.Y, MaxY)
    )
    if typeof(WindowInfo.Font) == "EnumItem" then
        WindowInfo.Font = Font.fromEnum(WindowInfo.Font)
    end
    WindowInfo.CornerRadius = math.min(WindowInfo.CornerRadius, 20)
    
    --// Old Naming \\--
    if WindowInfo.Compact ~= nil then
        WindowInfo.SidebarCompacted = WindowInfo.Compact
    end
    if WindowInfo.SidebarMinWidth ~= nil then
        WindowInfo.MinSidebarWidth = WindowInfo.SidebarMinWidth
    end
    WindowInfo.MinSidebarWidth = math.max(64, WindowInfo.MinSidebarWidth)
    WindowInfo.SidebarCompactWidth = math.max(48, WindowInfo.SidebarCompactWidth)
    WindowInfo.SidebarCollapseThreshold = math.clamp(WindowInfo.SidebarCollapseThreshold, 0.1, 0.9)
    WindowInfo.CompactWidthActivation = math.max(48, WindowInfo.CompactWidthActivation)

    Library.CornerRadius = WindowInfo.CornerRadius
    Library:SetNotifySide(WindowInfo.NotifySide)
    Library.ShowCustomCursor = WindowInfo.ShowCustomCursor
    Library.Scheme.Font = WindowInfo.Font
    Library.ToggleKeybind = WindowInfo.ToggleKeybind
    Library.GlobalSearch = WindowInfo.GlobalSearch

    local FooterHeight = 20
    local FooterReserve = FooterHeight

    local IsDefaultSearchbarSize = false
    local MainFrame
    local DividerLine
    local TitleHolder
    local WindowTitle
    local WindowIcon
    local RightWrapper
    local SearchBox
    local SearchClearButton
    local CurrentTabInfo
    local CurrentTabLabel
    local CurrentTabDescription
    local ResizeButton
    local Tabs
    local Container
    local BackgroundImage
    local BottomBackground
    local BottomBar
    local BottomSeparatorLine
    local FooterLabel

    local InitialLeftWidth = NavigationConfig.SidebarWidth
    local IsCompact = WindowInfo.SidebarCompacted
    local LastExpandedWidth = InitialLeftWidth

    local InfoTabHeight = NavigationConfig.TabButtonHeight + NavigationConfig.SidebarBottomPadding
    local InfoTabOffset = WindowInfo.InfoTab and InfoTabHeight or 0

    local MainFrameScale
    local MainOutline
    local MainShadowOutline

    do
        Library.KeybindFrame, Library.KeybindContainer = Library:AddDraggableMenu("Keybinds")
        Library.KeybindFrame.AnchorPoint = Vector2.new(0, 0.5)
        Library.KeybindFrame.Position = UDim2.new(0, 6, 0.5, 0)
        Library.KeybindFrame.Visible = false

        MainFrame = New("TextButton", {
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, -1)
            end,
            Name = "Main",
            Text = "",
            Position = WindowInfo.Position,
            Size = WindowInfo.Size,
            Visible = false,
            Parent = ScreenGui,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                Parent = MainFrame,
            })
        )

        MainFrameScale = New("UIScale", {
            Parent = MainFrame,
        })

        Library.MainFrameScale = MainFrameScale

        MainFrameScale.Scale = Library.DPIScale *
            (Library.IsMobile and UI_CONFIG.MobileWindowScale or 1)

        table.insert(Library.Scales, MainFrameScale)
        MainOutline, MainShadowOutline = Library:AddOutline(MainFrame)

        local HeaderSeparator = Library:MakeLine(MainFrame, {
            Position = UDim2.fromOffset(0, NavigationConfig.HeaderHeight - 1),
            Size = UDim2.new(1, 0, 0, 1),
        })
        Library.Registry[HeaderSeparator].BackgroundTransparency = nil
        HeaderSeparator.BackgroundTransparency = 0.7

        DividerLine = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.75,
            Position = UDim2.fromOffset(InitialLeftWidth, 0),
            Size = UDim2.new(0, 1, 1, -FooterHeight),
            Parent = MainFrame,
        })

        if WindowInfo.BackgroundImage then
            BackgroundImage = New("ImageLabel", {
                Image = WindowInfo.BackgroundImage,
                Position = UDim2.fromScale(0, 0),
                Size = UDim2.fromScale(1, 1),
                ScaleType = Enum.ScaleType.Stretch,
                ZIndex = 999,
                BackgroundTransparency = 1,
                ImageTransparency = 0.75,
                Parent = MainFrame,
            })

            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                    Parent = BackgroundImage,
                })
            )
        end

        if WindowInfo.Center then
            MainFrame.Position = UDim2.new(0.5, -MainFrame.Size.X.Offset / 2, 0.5, -MainFrame.Size.Y.Offset / 2)
        end

        --// Top Bar \\-
        local TopBar = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 48),
            Parent = MainFrame,
        })
        Library:MakeDraggable(MainFrame, TopBar, false, true)

        --// Title
        --// Brand (logo fica só na sidebar, largura fixa e estreita)
        TitleHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0, InitialLeftWidth, 1, 0),
            Parent = TopBar,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = TitleHolder,
        })

        if WindowInfo.Icon then
            WindowIcon = New("ImageLabel", {
                Image = if tonumber(WindowInfo.Icon)
                    then string.format("rbxassetid://%d", WindowInfo.Icon)
                    else WindowInfo.Icon,
                Size = WindowInfo.IconSize,
                Parent = TitleHolder,
            })
        else
            WindowIcon = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = WindowInfo.IconSize,
                Text = WindowInfo.Title:sub(1, 1),
                TextSize = 16,
                Parent = TitleHolder,
            })
            WindowIcon.TextColor3 = Library.Scheme.AccentColor
            Library.Registry[WindowIcon].TextColor3 = "AccentColor"
        end

        --// Título centralizado no header inteiro (estilo minimalista)
        local HeaderTitleText = WindowInfo.HubTitle or WindowInfo.Title
        WindowTitle = New("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            FontFace = Font.new(
                Font.fromEnum(WindowInfo.HubTitleFont or Enum.Font.Jura).Family,
                Enum.FontWeight.Medium
            ),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(0, 26),
            Text = HeaderTitleText,
            TextSize = WindowInfo.HubTitleSize or 20,
            TextTransparency = 0,
            ZIndex = 1,
            Parent = TopBar,
        })

        --// Top Right Bar
        RightWrapper = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -49, 0.5, 0),
            Size = UDim2.new(1, -InitialLeftWidth - 57 - 1, 1, -16),
            Parent = TopBar,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            Parent = RightWrapper,
        })

        CurrentTabInfo = New("Frame", {
            Size = UDim2.fromScale(WindowInfo.DisableSearch and 1 or 0.5, 1),
            Visible = false,
            BackgroundTransparency = 1,
            Parent = RightWrapper,
        })

        New("UIFlexItem", {
            FlexMode = Enum.UIFlexMode.Grow,
            Parent = CurrentTabInfo,
        })

        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Parent = CurrentTabInfo,
        })

        New("UIPadding", {
            PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 8),
            Parent = CurrentTabInfo,
        })

        CurrentTabLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = CurrentTabInfo,
        })

        CurrentTabDescription = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            TextWrapped = true,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTransparency = 0.5,
            Parent = CurrentTabInfo,
        })

        --// Header Controls: Search / Minimize / Maximize / Close
        local HeaderControls = New("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -14, 0.5, 0),
            Size = UDim2.new(0, 4 * NavigationConfig.HeaderButtonSize + 3 * 6, 0, NavigationConfig.HeaderButtonSize),
            Parent = TopBar,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            Parent = HeaderControls,
        })

        local HeaderIconNames = { "search", "minus", "square", "x" }
        local HeaderIconButtons = {}

        for _, IconName in ipairs(HeaderIconNames) do
            local IconData = Library:GetIcon(IconName)

            local HBtn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(NavigationConfig.HeaderButtonSize, NavigationConfig.HeaderButtonSize),
                Text = "",
                Parent = HeaderControls,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, 5),
                    Parent = HBtn,
                })
            )

            local HIcon = New("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = IconData and IconData.Url or "",
                ImageColor3 = "FontColor",
                ImageRectOffset = IconData and IconData.ImageRectOffset or Vector2.zero,
                ImageRectSize = IconData and IconData.ImageRectSize or Vector2.zero,
                ImageTransparency = 0.35,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(15, 15),
                Parent = HBtn,
            })

            local IsClose = IconName == "x"

            HBtn.MouseEnter:Connect(function()
                TweenService:Create(HBtn, Library.TweenInfo, {
                    BackgroundTransparency = 0.85,
                    BackgroundColor3 = IsClose and Library.Scheme.RedColor or Library.Scheme.MainColor,
                }):Play()
                TweenService:Create(HIcon, Library.TweenInfo, {
                    ImageTransparency = 0,
                    ImageColor3 = IsClose and Library.Scheme.RedColor or Library.Scheme.FontColor,
                }):Play()
            end)
            HBtn.MouseLeave:Connect(function()
                TweenService:Create(HBtn, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(HIcon, Library.TweenInfo, {
                    ImageTransparency = 0.35,
                    ImageColor3 = Library.Scheme.FontColor,
                }):Play()
            end)

            HeaderIconButtons[IconName] = { Button = HBtn, Icon = HIcon }
        end

        --// Search palette \\--
        local PaletteOpen = false
        local PaletteToken = 0
        local PaletteItems = {}
        local PaletteRows = {}
        local PaletteSelected = 0
        local RowHeight, RowGap = 40, 2

        local KindIcons = {
            Tab = "layout-dashboard",
            Section = "box",
            Toggle = "toggle-right",
            Button = "mouse-pointer-click",
            Slider = "sliders-horizontal",
            Dropdown = "chevrons-up-down",
            Input = "text-cursor-input",
            Label = "type",
        }

        local PaletteOverlay = New("TextButton", {
            Active = true,
            BackgroundColor3 = "DarkColor",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            Visible = false,
            ZIndex = 8000,
            Parent = MainFrame,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                Parent = PaletteOverlay,
            })
        )

        local PalettePanel = New("CanvasGroup", {
            Active = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "BackgroundColor",
            GroupTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.86, 0.9),
            Parent = PaletteOverlay,
        })
        New("UISizeConstraint", {
            MaxSize = Vector2.new(440, 340),
            Parent = PalettePanel,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                Parent = PalettePanel,
            })
        )
        Library:AddOutline(PalettePanel)
        local PaletteScale = New("UIScale", {
            Scale = 0.94,
            Parent = PalettePanel,
        })

        New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(18, 14),
            Size = UDim2.new(1, -36, 0, 18),
            Text = "Search",
            TextSize = 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = PalettePanel,
        })

        local InputWrapper = New("Frame", {
            BackgroundColor3 = "MainColor",
            Position = UDim2.fromOffset(18, 44),
            Size = UDim2.new(1, -36, 0, 38),
            Parent = PalettePanel,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, 6),
                Parent = InputWrapper,
            })
        )
        local InputStroke = New("UIStroke", {
            Color = "OutlineColor",
            Parent = InputWrapper,
        })

        local PaletteSearchIcon = Library:GetIcon("search")
        if PaletteSearchIcon then
            New("ImageLabel", {
                AnchorPoint = Vector2.new(0, 0.5),
                Image = PaletteSearchIcon.Url,
                ImageColor3 = "FontColor",
                ImageRectOffset = PaletteSearchIcon.ImageRectOffset,
                ImageRectSize = PaletteSearchIcon.ImageRectSize,
                ImageTransparency = 0.5,
                Position = UDim2.new(0, 12, 0.5, 0),
                Size = UDim2.fromOffset(15, 15),
                Parent = InputWrapper,
            })
        end

        SearchBox = New("TextBox", {
            BackgroundTransparency = 1,
            ClearTextOnFocus = false,
            PlaceholderText = "Type to search...",
            Size = UDim2.fromScale(1, 1),
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = InputWrapper,
        })
        New("UIPadding", {
            PaddingLeft = UDim.new(0, 36),
            PaddingRight = UDim.new(0, 12),
            Parent = SearchBox,
        })

        local ResultsScroll = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromScale(0, 0),
            Position = UDim2.fromOffset(12, 94),
            ScrollBarImageColor3 = "OutlineColor",
            ScrollBarThickness = 2,
            Size = UDim2.new(1, -24, 1, -128),
            Parent = PalettePanel,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, RowGap),
            Parent = ResultsScroll,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 4),
            PaddingTop = UDim.new(0, 4),
            Parent = ResultsScroll,
        })

        local EmptyLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0.5, -8),
            RichText = false,
            Size = UDim2.new(1, -36, 0, 20),
            Text = "Find any tab, section or setting",
            TextSize = 13,
            TextTransparency = 0.45,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = PalettePanel,
        })

        New("TextLabel", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 18, 1, -10),
            Size = UDim2.new(1, -36, 0, 16),
            Text = "↑ ↓  choose      Enter  open      Esc  close",
            TextSize = 12,
            TextTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = not Library.IsMobile,
            Parent = PalettePanel,
        })

        --// Coleta tudo que pode ser pesquisado
        local function CollectItems()
            local Items = {}

            for TabName, Tab in Library.Tabs do
                if typeof(Tab) ~= "table" or Tab.IsKeyTab or not Tab.Groupboxes then
                    continue
                end

                table.insert(Items, { Kind = "Tab", Rank = 0, Title = TabName, Path = "Tab", Tab = Tab })

                local function AddBox(Box, Groupbox, SubTab, Path)
                    for _, Element in Box.Elements or {} do
                        if typeof(Element.Text) == "string" and Element.Text ~= "" and Element.Holder then
                            table.insert(Items, {
                                Kind = Element.Type or "Item",
                                Rank = 2,
                                Title = Element.Text,
                                Path = Path,
                                Tab = Tab,
                                Groupbox = Groupbox,
                                SubTab = SubTab,
                                Element = Element,
                            })
                        end
                    end

                    for _, Dep in Box.DependencyBoxes or {} do
                        AddBox(Dep, Groupbox, SubTab, Path)
                    end
                end

                for GroupName, Groupbox in Tab.Groupboxes do
                    local Path = TabName .. " > " .. GroupName

                    table.insert(Items, {
                        Kind = "Section",
                        Rank = 1,
                        Title = GroupName,
                        Path = TabName,
                        Tab = Tab,
                        Groupbox = Groupbox,
                    })

                    AddBox(Groupbox, Groupbox, nil, Path)

                    for _, Tabbox in Groupbox.NestedTabboxes or {} do
                        for SubName, SubTab in Tabbox.Tabs do
                            AddBox(SubTab, Groupbox, SubTab, Path .. " > " .. SubName)
                        end
                    end
                end
            end

            return Items
        end

        local function SetSelected(Index, ScrollToRow)
            local Old = PaletteRows[PaletteSelected]
            if Old then
                TweenService:Create(Old.Button, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
                TweenService:Create(Old.Bar, Library.TweenInfo, { BackgroundTransparency = 1 }):Play()
            end

            PaletteSelected = Index

            local Row = PaletteRows[Index]
            if not Row then
                return
            end

            TweenService:Create(Row.Button, Library.TweenInfo, { BackgroundTransparency = 0.88 }):Play()
            TweenService:Create(Row.Bar, Library.TweenInfo, { BackgroundTransparency = 0 }):Play()

            if ScrollToRow then
                local Scale = math.max(MainFrameScale.Scale, 0.01)
                local RowTop = 4 + (Index - 1) * (RowHeight + RowGap)
                local RowBottom = RowTop + RowHeight
                local ViewHeight = ResultsScroll.AbsoluteSize.Y / Scale
                local Current = ResultsScroll.CanvasPosition.Y

                if RowTop < Current then
                    ResultsScroll.CanvasPosition = Vector2.new(0, math.max(RowTop - 4, 0))
                elseif RowBottom > Current + ViewHeight then
                    ResultsScroll.CanvasPosition = Vector2.new(0, RowBottom - ViewHeight + 4)
                end
            end
        end

        local GoTo

        local function Render(Query)
            for _, Row in PaletteRows do
                Row.Button:Destroy()
            end
            table.clear(PaletteRows)
            PaletteSelected = 0
            ResultsScroll.CanvasPosition = Vector2.zero

            local Q = Trim(Query):lower()
            local Results = {}

            if Q ~= "" then
                for _, Item in PaletteItems do
                    local PlainTitle = Item.Title:gsub("<[^>]->", "")
                    local Title = PlainTitle:lower()
                    local Pos = Title:find(Q, 1, true)
                    local Score

                    if Pos then
                        Score = (Title == Q and 0) or (Pos == 1 and 1) or 2
                    elseif Item.Kind ~= "Tab" and Item.Path:lower():find(Q, 1, true) then
                        Score = 3
                    end

                    if Score then
                        Item.Score = Score
                        table.insert(Results, Item)
                    end
                end

                table.sort(Results, function(A, B)
                    if A.Score ~= B.Score then
                        return A.Score < B.Score
                    end
                    if A.Rank ~= B.Rank then
                        return A.Rank < B.Rank
                    end
                    return A.Title:gsub("<[^>]->", ""):lower() < B.Title:gsub("<[^>]->", ""):lower()
                end)
            end

            for Index, Item in ipairs(Results) do
                if Index > 40 then
                    break
                end

                local Button = New("TextButton", {
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 1,
                    LayoutOrder = Index,
                    Size = UDim2.new(1, 0, 0, RowHeight),
                    Text = "",
                    Parent = ResultsScroll,
                })
                table.insert(
                    Library.Corners,
                    New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = Button })
                )

                local Bar = New("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = "AccentColor",
                    BackgroundTransparency = 1,
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(3, 18),
                    Parent = Button,
                })
                New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Bar })

                local Icon = KindIcons[Item.Kind] and Library:GetIcon(KindIcons[Item.Kind])
                if Icon then
                    New("ImageLabel", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Image = Icon.Url,
                        ImageColor3 = "AccentColor",
                        ImageRectOffset = Icon.ImageRectOffset,
                        ImageRectSize = Icon.ImageRectSize,
                        ImageTransparency = 0.15,
                        Position = UDim2.new(0, 12, 0.5, 0),
                        Size = UDim2.fromOffset(16, 16),
                        Parent = Button,
                    })
                end

                New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(38, 5),
                    RichText = true,
                    Size = UDim2.new(1, -120, 0, 16),
                    Text = Item.Title,
                    TextSize = 14,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = Button,
                })
                New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(38, 21),
                    RichText = false,
                    Size = UDim2.new(1, -120, 0, 14),
                    Text = Item.Path,
                    TextSize = 12,
                    TextTransparency = 0.5,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = Button,
                })
                New("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(70, 14),
                    Text = Item.Kind,
                    TextSize = 12,
                    TextTransparency = 0.55,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    Parent = Button,
                })

                PaletteRows[Index] = { Button = Button, Bar = Bar, Item = Item }

                Button.MouseEnter:Connect(function()
                    if PaletteSelected ~= Index then
                        SetSelected(Index, false)
                    end
                end)
                Button.MouseButton1Click:Connect(function()
                    GoTo(Item)
                end)
            end

            if Q == "" then
                EmptyLabel.Text = "Find any tab, section or setting"
                EmptyLabel.Visible = true
            elseif #Results == 0 then
                EmptyLabel.Text = "No results for " .. Query
                EmptyLabel.Visible = true
            else
                EmptyLabel.Visible = false
                SetSelected(1, false)
            end
        end

        local function ClosePalette()
            if not PaletteOpen then
                return
            end

            PaletteOpen = false
            PaletteToken += 1
            local Token = PaletteToken

            SearchBox:ReleaseFocus()

            local OutInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            TweenService:Create(PaletteOverlay, OutInfo, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(PalettePanel, OutInfo, {
                GroupTransparency = 1,
                Position = UDim2.new(0.5, 0, 0.5, 10),
            }):Play()
            TweenService:Create(PaletteScale, OutInfo, { Scale = 0.96 }):Play()

            task.delay(0.2, function()
                if Token == PaletteToken and not PaletteOpen then
                    PaletteOverlay.Visible = false
                end
            end)
        end

        local function PlayGlow(Target)
            local Scale = math.max(MainFrameScale.Scale, 0.01)
            local Pos = (Target.AbsolutePosition - MainFrame.AbsolutePosition) / Scale
            local Size = Target.AbsoluteSize / Scale
            local Pad = 5

            local Glow = New("Frame", {
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(Pos.X - Pad, Pos.Y - Pad),
                Size = UDim2.fromOffset(Size.X + Pad * 2, Size.Y + Pad * 2),
                ZIndex = 7000,
                Parent = MainFrame,
            })
            New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = Glow })
            local GlowStroke = New("UIStroke", {
                Color = "AccentColor",
                Thickness = 1.5,
                Transparency = 1,
                Parent = Glow,
            })

            --// Vai e volta, duas vezes = pulso rápido
            local PulseInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, true)
            TweenService:Create(Glow, PulseInfo, { BackgroundTransparency = 0.72 }):Play()
            TweenService:Create(GlowStroke, PulseInfo, { Transparency = 0.05 }):Play()

            task.delay(1.3, function()
                if Glow then
                    Glow:Destroy()
                end
            end)
        end

        GoTo = function(Item)
            ClosePalette()

            task.spawn(function()
                local Tab = Item.Tab
                local Groupbox = Item.Groupbox

                if Library.ActiveTab ~= Tab then
                    Tab:Show()
                end
                if Groupbox and Groupbox.Collapsed then
                    Groupbox:SetCollapsed(false)
                end
                if Item.SubTab and Item.SubTab.Show then
                    Item.SubTab:Show()
                end

                local Target = (Item.Element and Item.Element.Holder) or (Groupbox and Groupbox.Holder)
                if not Target then
                    return
                end

                task.wait(0.35)
                if Library.Unloaded or Library.ActiveTab ~= Tab or not Target.Parent then
                    return
                end

                local Scroll = Tab.ScrollFrame
                if Scroll then
                    local Scale = math.max(MainFrameScale.Scale, 0.01)
                    local Delta = (Target.AbsolutePosition.Y - Scroll.AbsolutePosition.Y) / Scale
                    local Wanted = math.max(
                        Scroll.CanvasPosition.Y + Delta - (Scroll.AbsoluteSize.Y / Scale) * 0.3,
                        0
                    )

                    local ScrollTween = TweenService:Create(
                        Scroll,
                        TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                        { CanvasPosition = Vector2.new(0, Wanted) }
                    )
                    ScrollTween:Play()
                    ScrollTween.Completed:Wait()
                end

                if Library.Unloaded or not Target.Parent or Target.AbsoluteSize.Y <= 0 then
                    return
                end

                PlayGlow(Target)
            end)
        end

        local function OpenPalette()
            if PaletteOpen or Library.Introing or Library.ActiveDialog then
                return
            end

            PaletteOpen = true
            PaletteToken += 1

            PaletteItems = CollectItems()
            SearchBox.Text = ""
            Render("")

            PaletteOverlay.Visible = true
            PaletteOverlay.BackgroundTransparency = 1
            PalettePanel.GroupTransparency = 1
            PalettePanel.Position = UDim2.new(0.5, 0, 0.5, 14)
            PaletteScale.Scale = 0.94

            TweenService:Create(
                PaletteOverlay,
                TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { BackgroundTransparency = 0.45 }
            ):Play()
            TweenService:Create(
                PalettePanel,
                TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }
            ):Play()
            TweenService:Create(
                PaletteScale,
                TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }
            ):Play()

            task.defer(function()
                if PaletteOpen then
                    SearchBox:CaptureFocus()
                end
            end)
        end

        SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            if PaletteOpen then
                Render(SearchBox.Text)
            end
        end)
        SearchBox.Focused:Connect(function()
            TweenService:Create(InputStroke, Library.TweenInfo, { Color = Library.Scheme.AccentColor }):Play()
        end)
        SearchBox.FocusLost:Connect(function(Enter)
            TweenService:Create(InputStroke, Library.TweenInfo, { Color = Library.Scheme.OutlineColor }):Play()

            if Enter and PaletteOpen then
                local Row = PaletteRows[PaletteSelected]
                if Row then
                    GoTo(Row.Item)
                end
            end
        end)

        Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
            if not PaletteOpen or not Library.Toggled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1
                or Input.UserInputType == Enum.UserInputType.Touch then
                local Position = Vector2.new(Input.Position.X, Input.Position.Y)
                local PanelPosition = PalettePanel.AbsolutePosition
                local PanelSize = PalettePanel.AbsoluteSize
                local InsidePanel = Position.X >= PanelPosition.X
                    and Position.X <= PanelPosition.X + PanelSize.X
                    and Position.Y >= PanelPosition.Y
                    and Position.Y <= PanelPosition.Y + PanelSize.Y

                if not InsidePanel then
                    ClosePalette()
                end
                return
            end

            local Key = Input.KeyCode
            if Key == Enum.KeyCode.Escape then
                ClosePalette()
            elseif (Key == Enum.KeyCode.Down or Key == Enum.KeyCode.Up) and #PaletteRows > 0 then
                local Direction = Key == Enum.KeyCode.Down and 1 or -1
                SetSelected(((PaletteSelected - 1 + Direction) % #PaletteRows) + 1, true)
            end
        end))

        HeaderIconButtons["search"].Button.MouseButton1Click:Connect(OpenPalette)

        -- Minimize: esconde a janela mantendo o estado
        HeaderIconButtons["minus"].Button.MouseButton1Click:Connect(function()
            Library:Toggle(false)
        end)

        -- Maximize/Restore: alterna entre tamanho atual e MinSize
        -- Maximize/Restore: tela cheia de verdade
        local IsFullscreen = false
        local PreMaxSize, PreMaxPos = WindowInfo.Size, MainFrame.Position
        HeaderIconButtons["square"].Button.MouseButton1Click:Connect(function()
            if not IsFullscreen then
                PreMaxSize = MainFrame.Size
                PreMaxPos = MainFrame.Position

                local VP = workspace.CurrentCamera.ViewportSize
                TweenService:Create(MainFrame, Library.TweenInfo, {
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.fromOffset(VP.X, VP.Y),
                }):Play()
            else
                TweenService:Create(MainFrame, Library.TweenInfo, {
                    Position = PreMaxPos,
                    Size = PreMaxSize,
                }):Play()
            end
            IsFullscreen = not IsFullscreen
        end)

        -- Close: fecha a janela
        HeaderIconButtons["x"].Button.MouseButton1Click:Connect(function()
            Library:Unload()
        end)

        --// Bottom Bar \\--
        BottomBackground = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 4)
            end,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, FooterHeight),
            ZIndex = 2,
            Parent = MainFrame,
        })

        -- Cantos inferiores arredondados (mesmo valor da Window)
        local FooterCorner = New("UICorner", {
            CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
            Parent = BottomBackground,
        })
        table.insert(Library.Corners, FooterCorner)

        -- Cobre a metade de cima para anular o arredondamento superior
        -- (assim só os dois cantos de baixo ficam redondos)
        local FooterTopFill = New("Frame", {
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 4)
            end,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0.5, 0),
            ZIndex = 3,
            Parent = BottomBackground,
        })

        BottomSeparatorLine = Library:MakeLine(MainFrame, {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, -FooterHeight),
            Size = UDim2.new(1, 0, 0, 1),
        })
        BottomSeparatorLine.ZIndex = 5

        BottomBar = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, FooterHeight),
            ZIndex = 6,
            Parent = MainFrame,
        })

        --// Footer
        FooterLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = WindowInfo.Footer,
            TextSize = 14,
            TextTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = 7,
            Parent = BottomBar,
        })

        --// Resize Button
        if WindowInfo.Resizable then
            ResizeButton = New("TextButton", {
                AnchorPoint = Vector2.new(1, 1),
                BackgroundTransparency = 1,
                Position = UDim2.new(1, -2, 1, -2),
                Size = UDim2.fromOffset(16, 16),
                Text = "",
                ZIndex = 5,
                Parent = BottomBar,
            })

            Library:MakeResizable(MainFrame, ResizeButton, function()
                for _, Tab in Library.Tabs do
                    Tab:Resize(true)
                end
            end)
        end

        New("ImageLabel", {
            BackgroundTransparency = 1,
            Image = ResizeIcon and ResizeIcon.Url or "",
            ImageColor3 = "FontColor",
            ImageRectOffset = ResizeIcon and ResizeIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = ResizeIcon and ResizeIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = 0.5,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = ResizeButton,
        })

        --// Tabs \\--
        Tabs = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, -1)
            end,
            CanvasSize = UDim2.fromScale(0, 0),
            Position = UDim2.fromOffset(0, 49),
            ScrollBarThickness = 0,
            Size = UDim2.new(0, InitialLeftWidth, 1, -(49 + FooterReserve) - InfoTabOffset),
            Parent = MainFrame,
        })
        New("UIListLayout", {
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, NavigationConfig.TabSpacing),
            Parent = Tabs,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, NavigationConfig.SidebarTopPadding),
            PaddingBottom = UDim.new(0, NavigationConfig.SidebarBottomPadding),
            Parent = Tabs,
        })

        --// Container \\--
        Container = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = function()
                return Library:GetBetterColor(Library.Scheme.BackgroundColor, 1)
            end,
            Name = "Container",
            Position = UDim2.new(1, 0, 0, 49),
                        Size = UDim2.new(1, -InitialLeftWidth - 1, 1, -(49 + FooterReserve)),
            Parent = MainFrame,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 0),
            PaddingLeft = UDim.new(0, 6),
            PaddingRight = UDim.new(0, 6),
            PaddingTop = UDim.new(0, 0),
            Parent = Container,
        })
    end

    --// InfinityX Splash Screen \\--
    local SplashFont = Font.new(
        Font.fromEnum(WindowInfo.HubTitleFont or Enum.Font.Jura).Family,
        Enum.FontWeight.Medium
    )

    local SplashLogoSize = 76
    local SplashLogoCenter = UDim2.new(0.5, 0, 0, 46)
    local SplashTitleSize = 26
    local SplashSubtitleShown = UDim2.new(0.5, 0, 0, 146)
    local SplashSubtitleHidden = UDim2.new(0.5, 0, 0, 156)
    local SplashStatusY = 172

    local function SetAccentText(Label)
        Label.TextColor3 = Library.Scheme.AccentColor
        if Library.Registry[Label] then
            Library.Registry[Label].TextColor3 = "AccentColor"
        end
    end

    local SplashOverlay = New("Frame", {
        Active = true, --// bloqueia cliques na UI enquanto a intro roda
        BackgroundColor3 = function()
            return Library:GetBetterColor(Library.Scheme.BackgroundColor, -1)
        end,
        ClipsDescendants = true,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 1000,
        Parent = MainFrame,
    })
    table.insert(
        Library.Corners,
        New("UICorner", {
            CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
            Parent = SplashOverlay,
        })
    )

    local SplashContent = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(300, 210),
        ZIndex = 1001,
        Parent = SplashOverlay,
    })
    New("UIScale", {
        Scale = Library.IsMobile and UI_CONFIG.MobileSplashScale or 1,
        Parent = SplashContent,
    })

    --// Brilho (3 círculos empilhados) atrás da logo
    local SplashGlow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = SplashLogoCenter,
        Size = UDim2.fromOffset(150, 150),
        ZIndex = 1001,
        Parent = SplashContent,
    })
    local SplashGlowScale = New("UIScale", {
        Scale = 0.6,
        Parent = SplashGlow,
    })

    local GlowLayers = {}
    for _, Layer in { { 150, 0.95 }, { 120, 0.92 }, { 92, 0.88 } } do
        local Circle = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(Layer[1], Layer[1]),
            ZIndex = 1001,
            Parent = SplashGlow,
        })
        New("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = Circle,
        })
        table.insert(GlowLayers, { Frame = Circle, Target = Layer[2] })
    end

    --// Anel pulsante
    local SplashRing = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = SplashLogoCenter,
        Size = UDim2.fromOffset(SplashLogoSize, SplashLogoSize),
        ZIndex = 1001,
        Parent = SplashContent,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = SplashRing,
    })
    local SplashRingStroke = New("UIStroke", {
        Color = "AccentColor",
        Thickness = 1.5,
        Transparency = 1,
        Parent = SplashRing,
    })

    --// Logo
    local IsImageLogo = WindowIcon:IsA("ImageLabel")
    local SplashLogo
    local LogoHidden, LogoFade, LogoMotion, LogoExit

    if IsImageLogo then
        LogoHidden = {
            ImageTransparency = 1,
            Rotation = -14,
            Size = UDim2.fromOffset(SplashLogoSize * 0.55, SplashLogoSize * 0.55),
        }
        LogoFade = { ImageTransparency = 0 }
        LogoMotion = {
            Rotation = 0,
            Size = UDim2.fromOffset(SplashLogoSize, SplashLogoSize),
        }
        LogoExit = {
            ImageTransparency = 1,
            Rotation = 8,
            Size = UDim2.fromOffset(SplashLogoSize * 1.4, SplashLogoSize * 1.4),
        }

        SplashLogo = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = WindowIcon.Image,
            ImageColor3 = WindowIcon.ImageColor3,
            ImageRectOffset = WindowIcon.ImageRectOffset,
            ImageRectSize = WindowIcon.ImageRectSize,
            ImageTransparency = 1,
            Position = SplashLogoCenter,
            ScaleType = Enum.ScaleType.Fit,
            Size = LogoHidden.Size,
            ZIndex = 1002,
            Parent = SplashContent,
        })
    else
        LogoHidden = { TextTransparency = 1, Rotation = -14, TextSize = 24 }
        LogoFade = { TextTransparency = 0 }
        LogoMotion = { Rotation = 0, TextSize = 48 }
        LogoExit = { TextTransparency = 1, Rotation = 8, TextSize = 66 }

        SplashLogo = New("TextLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            FontFace = SplashFont,
            Position = SplashLogoCenter,
            Size = UDim2.fromOffset(SplashLogoSize, SplashLogoSize),
            Text = WindowIcon.Text,
            TextSize = 24,
            TextTransparency = 1,
            ZIndex = 1002,
            Parent = SplashContent,
        })
        SetAccentText(SplashLogo)
    end

    --// Título letra por letra
    local TitleText = tostring(WindowInfo.HubTitle or WindowInfo.Title)

    local SplashTitle = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0, 98),
        Size = UDim2.fromOffset(0, 30),
        ZIndex = 1002,
        Parent = SplashContent,
    })
    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = SplashTitle,
    })

    local TitleLetters = {}
    local LetterIndex = 0
    for _, Code in utf8.codes(TitleText) do
        LetterIndex += 1
        local Character = utf8.char(Code)

        local Cell = New("Frame", {
            AutomaticSize = Character == " " and Enum.AutomaticSize.None or Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            LayoutOrder = LetterIndex,
            Size = UDim2.fromOffset(Character == " " and math.floor(SplashTitleSize * 0.35) or 0, 30),
            ZIndex = 1002,
            Parent = SplashTitle,
        })

        if Character ~= " " then
            local Letter = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                FontFace = SplashFont,
                Position = UDim2.fromOffset(0, 12),
                RichText = false,
                Size = UDim2.fromOffset(0, 30),
                Text = Character,
                TextSize = SplashTitleSize,
                TextTransparency = 1,
                ZIndex = 1003,
                Parent = Cell,
            })
            table.insert(TitleLetters, Letter)
        end
    end

    --// Linha de destaque + subtítulo (versão)
    local SplashDivider = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = "AccentColor",
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0, 136),
        Size = UDim2.fromOffset(0, 2),
        ZIndex = 1002,
        Parent = SplashContent,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = SplashDivider,
    })

    local SubtitleText = tostring(WindowInfo.ScriptVersion or "")
    local SplashSubtitle = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        FontFace = SplashFont,
        Position = SplashSubtitleHidden,
        Size = UDim2.new(1, 0, 0, 16),
        Text = SubtitleText,
        TextSize = 13,
        TextTransparency = 1,
        Visible = SubtitleText ~= "",
        ZIndex = 1002,
        Parent = SplashContent,
    })

    --// Status + porcentagem
    local LoadingStatus = New("TextLabel", {
        BackgroundTransparency = 1,
        FontFace = SplashFont,
        Position = UDim2.fromOffset(0, SplashStatusY),
        Size = UDim2.new(0.75, 0, 0, 16),
        Text = "",
        TextSize = 12,
        TextTransparency = 1,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 1002,
        Parent = SplashContent,
    })

    local LoadingPercent = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        FontFace = SplashFont,
        Position = UDim2.new(1, 0, 0, SplashStatusY),
        Size = UDim2.new(0.25, 0, 0, 16),
        Text = "0%",
        TextSize = 12,
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 1002,
        Parent = SplashContent,
    })
    SetAccentText(LoadingPercent)

    --// Barra (abre do centro)
    local LoadingTrack = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = "OutlineColor",
        BackgroundTransparency = 1,
        Position = UDim2.new(0.5, 0, 0, 194),
        Size = UDim2.fromOffset(0, 6),
        Visible = false,
        ZIndex = 1002,
        Parent = SplashContent,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = LoadingTrack,
    })

    local LoadingFill = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        ClipsDescendants = true,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 1003,
        Parent = LoadingTrack,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = LoadingFill,
    })
    New("UIGradient", {
        Color = ColorSequence.new(
            Library.Scheme.AccentColor,
            Library:GetLighterColor(Library.Scheme.AccentColor)
        ),
        Parent = LoadingFill,
    })

    --// Brilho que corre dentro do preenchimento
    local LoadingShimmer = New("Frame", {
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromScale(-0.4, 0),
        Size = UDim2.fromScale(0.4, 1),
        ZIndex = 1004,
        Parent = LoadingFill,
    })
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.65),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = LoadingShimmer,
    })

    --// Glow suave atrás do preenchimento
    local LoadingGlow = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = "AccentColor",
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(0, 0, 0, 16),
        ZIndex = 1002,
        Parent = LoadingTrack,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = LoadingGlow,
    })

    --// Ponta luminosa da barra
    local LoadingTip = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(8, 8),
        ZIndex = 1005,
        Parent = LoadingTrack,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = LoadingTip,
    })
    local LoadingTipScale = New("UIScale", {
        Parent = LoadingTip,
    })
    local LoadingTipGlow = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "AccentColor",
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20),
        ZIndex = 1004,
        Parent = LoadingTip,
    })
    New("UICorner", {
        CornerRadius = UDim.new(1, 0),
        Parent = LoadingTipGlow,
    })

    --// Etapas da barra (com informações reais da sua UI)
    local LoadingStages = {
        {
            Weight = 12,
            Text = function()
                return "Initializing core"
            end,
        },
        {
            Weight = 16,
            Text = function()
                return FetchIcons and "Loading icon pack" or "Using fallback icons"
            end,
        },
        {
            Weight = 24,
            Text = function()
                local Amount = GetTableSize(Library.Tabs)
                if Amount <= 0 then
                    return "Building tabs"
                end
                return string.format("Building %d %s", Amount, Amount == 1 and "tab" or "tabs")
            end,
        },
        {
            Weight = 24,
            Text = function()
                local Amount = GetTableSize(Toggles)
                    + GetTableSize(Options)
                    + GetTableSize(Buttons)
                    + GetTableSize(Labels)
                if Amount <= 0 then
                    return "Preparing components"
                end
                return string.format("Preparing %d components", Amount)
            end,
        },
        {
            Weight = 12,
            Text = function()
                return "Applying theme"
            end,
        },
        {
            Weight = 12,
            Text = function()
                return "Welcome, " .. LocalPlayer.DisplayName
            end,
        },
    }

    local StatusToken = 0

    local function SetStatus(Text)
        Text = string.upper(Text)
        StatusToken += 1
        local Token = StatusToken

        if LoadingStatus.Text == "" then
            LoadingStatus.Text = Text
            return
        end

        local FadeOut = TweenService:Create(
            LoadingStatus,
            TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {
                TextTransparency = 1,
                Position = UDim2.fromOffset(0, SplashStatusY - 6),
            }
        )
        FadeOut.Completed:Once(function()
            if Token ~= StatusToken or Library.Unloaded then
                return
            end

            LoadingStatus.Text = Text
            LoadingStatus.Position = UDim2.fromOffset(0, SplashStatusY + 6)

            TweenService:Create(
                LoadingStatus,
                TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                {
                    TextTransparency = 0.15,
                    Position = UDim2.fromOffset(0, SplashStatusY),
                }
            ):Play()
        end)
        FadeOut:Play()
    end

    local function SetProgress(Value)
        local Alpha = math.clamp(Value / 100, 0, 1)

        LoadingFill.Size = UDim2.fromScale(Alpha, 1)
        LoadingGlow.Size = UDim2.new(Alpha, 0, 0, 16)
        LoadingTip.Position = UDim2.fromScale(Alpha, 0.5)
        LoadingPercent.Text = string.format("%d%%", math.floor(Value + 0.5))
    end

    local function PlayWindowEntrance()
        --// Cancela tweens de uma entrada anterior
        for _, Tween in Library.ActiveEntranceTweens do
            if Tween and Tween.PlaybackState == Enum.PlaybackState.Playing then
                Tween:Cancel()
            end
        end
        table.clear(Library.ActiveEntranceTweens)

        Library.Introing = true

        --// Esconde a janela NA MESMA frame em que o Toggle a mostrou (sem piscada)
        MainFrame.Visible = false

        local FinalSize = MainFrame.Size
        local FinalPosition = MainFrame.Position

        local WindowScale = Library.DPIScale
            * (Library.IsMobile and UI_CONFIG.MobileWindowScale or 1)
        local ContentScale = Library.IsMobile and UI_CONFIG.MobileSplashScale or 1

        local IntroWidth = math.min(
            Library.IsMobile and UI_CONFIG.MobileIntroWidth or UI_CONFIG.IntroWidth,
            FinalSize.X.Offset * 0.92
        )
        local IntroHeight = math.min(
            Library.IsMobile and UI_CONFIG.MobileIntroHeight or UI_CONFIG.IntroHeight,
            FinalSize.Y.Offset * 0.92
        )

        local VisualWidth = IntroWidth * WindowScale
        local VisualHeight = IntroHeight * WindowScale

        local LineSize = UDim2.fromOffset(IntroWidth, 3)
        local LinePosition = UDim2.new(0.5, -VisualWidth / 2, 0.5, -1.5)
        local IntroSize = UDim2.fromOffset(IntroWidth, IntroHeight)
        local IntroPosition = UDim2.new(0.5, -VisualWidth / 2, 0.5, -VisualHeight / 2)

        local IconProperty = IsImageLogo and "ImageTransparency" or "TextTransparency"

        local function Play(Target, Info, Properties)
            local Tween = TweenService:Create(Target, Info, Properties)
            table.insert(Library.ActiveEntranceTweens, Tween)
            Tween:Play()
            return Tween
        end

        local function Await(Tween)
            local State = Tween.PlaybackState
            if State ~= Enum.PlaybackState.Completed and State ~= Enum.PlaybackState.Cancelled then
                State = Tween.Completed:Wait()
            end
            return State == Enum.PlaybackState.Completed and not Library.Unloaded
        end

        local LastPop
        local function PopTip()
            if LastPop then
                LastPop:Cancel()
            end

            LoadingTipScale.Scale = 1.9
            LastPop = Play(
                LoadingTipScale,
                TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                { Scale = 1 }
            )
        end

        --// Estado inicial (síncrono, antes do primeiro frame)
        local SplashColor = Library:GetBetterColor(Library.Scheme.BackgroundColor, -1)

        MainFrame.ClipsDescendants = true
        MainFrame.Size = UDim2.fromOffset(0, 3)
        MainFrame.Position = UDim2.new(0.5, 0, 0.5, -1.5)
        MainFrameScale.Scale = WindowScale

        MainOutline.Color = Library.Scheme.AccentColor
        MainOutline.Transparency = 1
        MainShadowOutline.Transparency = 1

        WindowTitle.TextTransparency = 1
        WindowIcon[IconProperty] = 1

        SplashOverlay.Visible = true
        SplashOverlay.BackgroundTransparency = 0
        SplashOverlay.BackgroundColor3 = Library.Scheme.AccentColor

        for Property, Value in LogoHidden do
            SplashLogo[Property] = Value
        end
        SplashLogo.Position = SplashLogoCenter

        SplashGlowScale.Scale = 0.6
        for _, Layer in GlowLayers do
            Layer.Frame.BackgroundTransparency = 1
        end

        SplashRing.Size = UDim2.fromOffset(SplashLogoSize, SplashLogoSize)
        SplashRingStroke.Transparency = 1

        for _, Letter in TitleLetters do
            Letter.TextTransparency = 1
            Letter.Position = UDim2.fromOffset(0, 12)
        end

        SplashDivider.Size = UDim2.fromOffset(0, 2)
        SplashDivider.BackgroundTransparency = 1

        SplashSubtitle.TextTransparency = 1
        SplashSubtitle.Position = SplashSubtitleHidden

        StatusToken += 1
        LoadingStatus.Text = ""
        LoadingStatus.TextTransparency = 1
        LoadingStatus.Position = UDim2.fromOffset(0, SplashStatusY + 8)
        LoadingPercent.TextTransparency = 1
        LoadingPercent.Position = UDim2.new(1, 0, 0, SplashStatusY + 8)

        LoadingTrack.Visible = false
        LoadingTrack.Size = UDim2.fromOffset(0, 6)
        LoadingTrack.BackgroundTransparency = 1
        LoadingFill.BackgroundTransparency = 0
        LoadingShimmer.Position = UDim2.fromScale(-0.4, 0)
        LoadingTip.BackgroundTransparency = 1
        LoadingTipGlow.BackgroundTransparency = 1
        LoadingGlow.BackgroundTransparency = 1
        LoadingTipScale.Scale = 1
        SetProgress(0)

        task.spawn(function()
            --// Espera a travada do carregamento passar (3 frames estáveis seguidos)
            local Stable = 0
            local Waited = 0
            while Stable < 3 and Waited < 1.5 do
                local Dt = RunService.RenderStepped:Wait()
                if Library.Unloaded then
                    return
                end

                Waited += Dt
                Stable = Dt < 0.04 and (Stable + 1) or 0
            end

            --// Só agora a janela (já com 0x3 e overlay accent) aparece
            MainFrame.Visible = Library.Toggled

            --// 1) A linha (a própria janela) cresce do centro
            local LineTween = Play(
                MainFrame,
                TweenInfo.new(UI_CONFIG.IntroLineDuration, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut),
                {
                    Size = LineSize,
                    Position = LinePosition,
                }
            )

            if not Await(LineTween) then
                return
            end
            task.wait(UI_CONFIG.IntroLineHold)
            if Library.Unloaded then
                return
            end

            --// 2) A mesma linha se abre em janela (cor, contorno e tamanho juntos)
            local OpenInfo = TweenInfo.new(
                UI_CONFIG.IntroRevealDuration,
                Enum.EasingStyle.Quart,
                Enum.EasingDirection.InOut
            )
            local OpenTween = Play(MainFrame, OpenInfo, {
                Size = IntroSize,
                Position = IntroPosition,
            })
            Play(SplashOverlay, OpenInfo, { BackgroundColor3 = SplashColor })
            Play(MainOutline, OpenInfo, {
                Transparency = 0,
                Color = Library.Scheme.OutlineColor,
            })
            Play(MainShadowOutline, OpenInfo, { Transparency = 0 })

            if not Await(OpenTween) then
                return
            end
            task.wait(0.25)

            --// 3) Brilho + logo (gira, cresce com mola e faz fade) + anel
            local GlowInfo = TweenInfo.new(1.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            local GlowTween = Play(SplashGlowScale, GlowInfo, { Scale = 1 })
            for _, Layer in GlowLayers do
                Play(Layer.Frame, GlowInfo, { BackgroundTransparency = Layer.Target })
            end

            local LogoMotionTween = Play(
                SplashLogo,
                TweenInfo.new(UI_CONFIG.IntroLogoDuration, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                LogoMotion
            )
            Play(
                SplashLogo,
                TweenInfo.new(UI_CONFIG.IntroLogoDuration * 0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                LogoFade
            )

            SplashRingStroke.Transparency = 0.4
            local RingInfo = TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
            local RingSizeTween = Play(SplashRing, RingInfo, {
                Size = UDim2.fromOffset(SplashLogoSize * 1.7, SplashLogoSize * 1.7),
            })
            local RingFadeTween = Play(SplashRingStroke, RingInfo, { Transparency = 1 })

            task.wait(0.35)
            if Library.Unloaded then
                return
            end

            --// 4) Título aparece letra por letra
            local LetterInfo = TweenInfo.new(
                UI_CONFIG.IntroLetterDuration,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.Out
            )
            for Index, Letter in ipairs(TitleLetters) do
                task.delay((Index - 1) * UI_CONFIG.IntroLetterDelay, function()
                    if Library.Unloaded then
                        return
                    end

                    Play(Letter, LetterInfo, {
                        TextTransparency = 0,
                        Position = UDim2.fromOffset(0, 0),
                    })
                end)
            end

            if not Await(LogoMotionTween) then
                return
            end

            --// Logo flutua suavemente enquanto carrega
            local BobTween = Play(
                SplashLogo,
                TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { Position = UDim2.new(0.5, 0, 0, 41) }
            )

            task.wait(
                math.max(#TitleLetters - 1, 0) * UI_CONFIG.IntroLetterDelay
                    + UI_CONFIG.IntroLetterDuration * 0.7
            )
            if Library.Unloaded then
                return
            end

            --// Linha de destaque expande + subtítulo sobe
            local DetailInfo = TweenInfo.new(0.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Play(SplashDivider, DetailInfo, {
                Size = UDim2.fromOffset(56, 2),
                BackgroundTransparency = 0.35,
            })
            Play(SplashSubtitle, DetailInfo, {
                TextTransparency = 0.5,
                Position = SplashSubtitleShown,
            })

            if not Await(GlowTween) then
                return
            end

            --// Brilho "respira"
            local BreathTween = Play(
                SplashGlowScale,
                TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { Scale = 1.12 }
            )

            task.wait(0.4)
            if Library.Unloaded then
                return
            end

            --// 5) Barra abre do centro
            LoadingTrack.Visible = true

            local BarInfo = TweenInfo.new(
                UI_CONFIG.IntroBarShowDuration,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.Out
            )
            local BarTween = Play(LoadingTrack, BarInfo, {
                Size = UDim2.new(1, 0, 0, 6),
                BackgroundTransparency = 0.45,
            })
            Play(LoadingStatus, BarInfo, {
                TextTransparency = 0.15,
                Position = UDim2.fromOffset(0, SplashStatusY),
            })
            Play(LoadingPercent, BarInfo, {
                TextTransparency = 0,
                Position = UDim2.new(1, 0, 0, SplashStatusY),
            })
            Play(LoadingTip, BarInfo, { BackgroundTransparency = 0.1 })
            Play(LoadingTipGlow, BarInfo, { BackgroundTransparency = 0.75 })
            Play(LoadingGlow, BarInfo, { BackgroundTransparency = 0.86 })

            local ShimmerTween = Play(
                LoadingShimmer,
                TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1),
                { Position = UDim2.fromScale(1, 0) }
            )

            if not Await(BarTween) then
                return
            end
            task.wait(0.15)

            --// Faixas de cada etapa (peso -> % acumulada)
            local TotalWeight = 0
            for _, Stage in LoadingStages do
                TotalWeight += Stage.Weight
            end

            local StageEnds = {}
            local Accumulated = 0
            for Index, Stage in ipairs(LoadingStages) do
                Accumulated += Stage.Weight
                StageEnds[Index] = Accumulated / TotalWeight * 100
            end

            local StageIndex = 0
            local TotalTime = UI_CONFIG.IntroLoadingDuration

            --// Fill, glow e ponta usam a MESMA curva, interpolada pela engine (sem custo por frame)
            local BarEase = TweenInfo.new(TotalTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            Play(LoadingFill, BarEase, { Size = UDim2.fromScale(1, 1) })
            Play(LoadingGlow, BarEase, { Size = UDim2.new(1, 0, 0, 16) })
            Play(LoadingTip, BarEase, { Position = UDim2.fromScale(1, 0.5) })

            --// O Lua só acompanha a mesma curva para trocar texto e etapas
            local StartClock = os.clock()
            local LastPercent = -1

            while true do
                RunService.RenderStepped:Wait()
                if Library.Unloaded then
                    return
                end

                local Raw = math.min((os.clock() - StartClock) / TotalTime, 1)
                local Value = TweenService:GetValue(Raw, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) * 100

                while
                    StageIndex < #LoadingStages
                    and (StageIndex == 0 or Value >= StageEnds[StageIndex])
                do
                    StageIndex += 1
                    SetStatus(LoadingStages[StageIndex].Text())
                    PopTip()
                end

                local Percent = math.floor(Value + 0.5)
                if Percent ~= LastPercent then
                    LastPercent = Percent
                    LoadingPercent.Text = Percent .. "%"
                end

                if Raw >= 1 then
                    break
                end
            end

            SetProgress(100)
            PopTip()
            task.wait(0.35)
            if Library.Unloaded then
                return
            end

            --// 7) Barra fecha para o centro
            ShimmerTween:Cancel()
            RingSizeTween:Cancel()
            RingFadeTween:Cancel()
            SplashRingStroke.Transparency = 1

            BobTween:Cancel()
            Play(
                SplashLogo,
                TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Position = SplashLogoCenter }
            )

            local HideInfo = TweenInfo.new(
                UI_CONFIG.IntroBarHideDuration,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.In
            )
            local BarHide = Play(LoadingTrack, HideInfo, {
                Size = UDim2.fromOffset(0, 6),
                BackgroundTransparency = 1,
            })
            Play(LoadingTip, HideInfo, { BackgroundTransparency = 1 })
            Play(LoadingTipGlow, HideInfo, { BackgroundTransparency = 1 })
            Play(LoadingGlow, HideInfo, { BackgroundTransparency = 1 })
            Play(LoadingStatus, HideInfo, {
                TextTransparency = 1,
                Position = UDim2.fromOffset(0, SplashStatusY - 8),
            })
            Play(LoadingPercent, HideInfo, {
                TextTransparency = 1,
                Position = UDim2.new(1, 0, 0, SplashStatusY - 8),
            })

            if not Await(BarHide) then
                return
            end
            LoadingTrack.Visible = false

            --// 8) Janela expande até o Size final
            local ExpandTween = Play(
                MainFrame,
                TweenInfo.new(
                    UI_CONFIG.IntroExpandDuration,
                    Enum.EasingStyle.Quart,
                    Enum.EasingDirection.InOut
                ),
                {
                    Size = FinalSize,
                    Position = FinalPosition,
                }
            )

            if not Await(ExpandTween) then
                return
            end
            task.wait(0.2)

            --// 9) Revelação: a logo voa até o ícone do header e a interface aparece
            BreathTween:Cancel()

            local TabsGoal = Tabs.Position
            local ContainerGoal = Container.Position
            Tabs.Position = TabsGoal - UDim2.fromOffset(18, 0)
            Container.Position = ContainerGoal + UDim2.fromOffset(0, 14)

            --// Covers criados AGORA (ainda escondidos pelo overlay) -> sem piscada
            Library:FlushPendingTabEntrances(0.15)
            Library:FlushPendingEntrances(0.3)

            --// Para onde a logo vai (centro do ícone do header)
            local TotalScale = math.max(MainFrameScale.Scale * ContentScale, 0.01)
            local IconCenter = WindowIcon.AbsolutePosition + WindowIcon.AbsoluteSize / 2
            local LogoCenter = SplashLogo.AbsolutePosition + SplashLogo.AbsoluteSize / 2
            local Delta = (IconCenter - LogoCenter) / TotalScale

            local FlyGoal = {
                Position = UDim2.new(
                    SplashLogoCenter.X.Scale,
                    SplashLogoCenter.X.Offset + Delta.X,
                    SplashLogoCenter.Y.Scale,
                    SplashLogoCenter.Y.Offset + Delta.Y
                ),
                Rotation = 0,
            }
            if IsImageLogo then
                local IconSize = WindowIcon.AbsoluteSize / TotalScale
                FlyGoal.Size = UDim2.fromOffset(IconSize.X, IconSize.Y)
            else
                FlyGoal.TextSize = math.max(math.floor(16 / ContentScale + 0.5), 8)
            end

            local FadeInfo = TweenInfo.new(
                UI_CONFIG.IntroBrandFadeDuration,
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.Out
            )
            local SlideInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

            local FlyTween = Play(
                SplashLogo,
                TweenInfo.new(
                    UI_CONFIG.IntroLogoFlyDuration,
                    Enum.EasingStyle.Quint,
                    Enum.EasingDirection.InOut
                ),
                FlyGoal
            )
            local OverlayFade = Play(SplashOverlay, FadeInfo, { BackgroundTransparency = 1 })

            for _, Letter in TitleLetters do
                Play(Letter, FadeInfo, { TextTransparency = 1 })
            end
            Play(SplashDivider, FadeInfo, {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 2),
            })
            Play(SplashSubtitle, FadeInfo, { TextTransparency = 1 })
            for _, Layer in GlowLayers do
                Play(Layer.Frame, FadeInfo, { BackgroundTransparency = 1 })
            end

            Play(Tabs, SlideInfo, { Position = TabsGoal })
            Play(Container, SlideInfo, { Position = ContainerGoal })

            task.delay(0.25, function()
                if Library.Unloaded then
                    return
                end

                Play(WindowTitle, SlideInfo, { TextTransparency = 0 })
            end)

            if not Await(OverlayFade) then
                return
            end
            if not Await(FlyTween) then
                return
            end

            --// A logo "pousa" no ícone real do header
            WindowIcon[IconProperty] = 0
            SplashLogo[IconProperty] = 1

            SplashOverlay.Visible = false
            SplashOverlay.BackgroundTransparency = 0
            SplashOverlay.BackgroundColor3 = SplashColor
            MainFrame.ClipsDescendants = false

            Library.Introing = false

            if Library._ShowToggleButton then
                Library._ShowToggleButton()
            end

            task.defer(function()
                --// Recalcula o que foi pulado durante a animação, espalhado em vários frames
                local Count = 0

                for _, Label in pairs(Labels) do
                    if Library.Unloaded then
                        return
                    end

                    if typeof(Label) == "table" and Label.DoesWrap and Label.SetText then
                        Label:SetText(Label.Text)

                        Count += 1
                        if Count % 4 == 0 then
                            task.wait()
                        end
                    end
                end

                for _, Option in pairs(Options) do
                    if Library.Unloaded then
                        return
                    end

                    if typeof(Option) == "table" and Option.Type == "KeyPicker" then
                        Option:Display()

                        Count += 1
                        if Count % 4 == 0 then
                            task.wait()
                        end
                    end
                end

                for _, T in pairs(Library.Tabs) do
                    if Library.Unloaded then
                        return
                    end

                    if typeof(T) == "table" then
                        for _, TB in pairs(T.Tabboxes or {}) do
                            if TB.ForceResize then
                                TB:ForceResize()
                            end
                        end

                        for _, GB in pairs(T.Groupboxes or {}) do
                            for _, NTB in ipairs(GB.NestedTabboxes or {}) do
                                if NTB.ForceResize then
                                    NTB:ForceResize()
                                end
                            end
                            if GB.Resize then
                                GB:Resize()
                            end
                        end

                        if T.RefreshSides then
                            T:RefreshSides()
                        end
                    end

                    task.wait()
                end
            end)
        end)
    end

    --// Window Table \\--
    local Window = {}

    function Window:ChangeTitle(title)
        assert(typeof(title) == "string", "Expected string for title got: " .. typeof(title))

        WindowTitle.Text = title
        WindowInfo.Title = title
    end

    if WindowInfo.BackgroundImage then
        function Window:SetBackgroundImage(Image: string)
            assert(typeof(Image) == "string", "Expected string for Image got: " .. typeof(Image))
    
            BackgroundImage.Image = Image
            WindowInfo.BackgroundImage = Image
        end
    end

    function Window:SetFooter(footer: string)
        assert(typeof(footer) == "string", "Expected string for footer got: " .. typeof(footer))

        FooterLabel.Text = footer
        WindowInfo.Footer = footer
    end

    function Window:SetCornerRadius(Radius: number)
        assert(typeof(Radius) == "number", "Expected number for Radius got: " .. typeof(Radius))
        Radius = math.min(Radius, 20)

        for _, UICorner in Library.Corners do
            if UICorner.CornerRadius.Offset == Library.CornerRadius / 2 then
                UICorner.CornerRadius = UDim.new(0, Radius / 2)
            else
                UICorner.CornerRadius = UDim.new(0, Radius)
            end
        end

        Library.CornerRadius = Radius
        WindowInfo.CornerRadius = Radius

        ResizeButton.Position = UDim2.new(1, -Radius / 4, 0, 0)
        FooterHeight = 20 + Radius
        FooterReserve = FooterHeight

        BottomBar.Size = UDim2.new(1, 0, 0, FooterHeight)

        BottomSeparatorLine.Position = UDim2.new(0, 0, 1, -FooterHeight)

        DividerLine.Size = UDim2.new(0, 1, 1, -FooterHeight)

        Tabs.Size = UDim2.new(
            0,
            Window:GetSidebarWidth(),
            1,
            -(49 + FooterHeight) - InfoTabOffset
        )

        Container.Size = UDim2.new(
            1,
            -Window:GetSidebarWidth() - 1,
            1,
            -(49 + FooterHeight)
        )
        for _, Tab in Library.Tabs do
            if Tab.IsKeyTab then
                continue
            end

            for _, Tabbox in Tab.Tabboxes do
                Tabbox:UpdateCorners()
            end
        end
    end

    local function ApplyCompact()
        IsCompact = Window:GetSidebarWidth() == WindowInfo.SidebarCompactWidth
        if WindowInfo.DisableCompactingSnap then
            IsCompact = Window:GetSidebarWidth() <= WindowInfo.CompactWidthActivation
        end

        WindowTitle.Visible = not IsCompact
        if not WindowInfo.Icon then
            WindowIcon.Visible = IsCompact
        end

        for _, Button in Library.TabButtons do
            if not Button.Icon or not Button.Padding then
                continue
            end

            Button.Label.Visible = not IsCompact
            Button.Padding.PaddingBottom = UDim.new(0, IsCompact and 6 or 11)
            Button.Padding.PaddingLeft = UDim.new(0, IsCompact and 6 or 12)
            Button.Padding.PaddingRight = UDim.new(0, IsCompact and 6 or 12)
            Button.Padding.PaddingTop = UDim.new(0, IsCompact and 6 or 11)
            Button.Icon.SizeConstraint = IsCompact and Enum.SizeConstraint.RelativeXY or Enum.SizeConstraint.RelativeYY
        end
    end

    function Window:IsSidebarCompacted()
        return IsCompact
    end

    function Window:SetCompact(State)
        Window:SetSidebarWidth(State and WindowInfo.SidebarCompactWidth or LastExpandedWidth)
    end

    function Window:GetSidebarWidth()
        return Tabs.Size.X.Offset
    end

    function Window:SetSidebarWidth(Width)
        local maxAllowedWidth = math.max(48, MainFrame.Size.X.Offset - WindowInfo.MinContainerWidth - 1)
        Width = math.clamp(Width, 48, maxAllowedWidth)

        DividerLine.Position = UDim2.fromOffset(Width, 0)

        TitleHolder.Size = UDim2.new(0, Width, 1, 0)
        RightWrapper.Size = UDim2.new(1, -Width - 57 - 1, 1, -16)
        Tabs.Size = UDim2.new(0, Width, 1, -(49 + FooterReserve) - InfoTabOffset)
        Container.Size = UDim2.new(1, -Width - 1, 1, -(49 + FooterReserve))

        if WindowInfo.EnableCompacting then
            ApplyCompact()
        end
        if not IsCompact then
            LastExpandedWidth = Width
        end
    end

    function Window:ShowTabInfo(Name, Description)
        CurrentTabLabel.Text = Name
        CurrentTabDescription.Text = Description

        if IsDefaultSearchbarSize then
            SearchBox.Size = UDim2.fromScale(0.5, 1)
        end
        CurrentTabInfo.Visible = true
    end
    function Window:HideTabInfo()
        CurrentTabInfo.Visible = false
        if IsDefaultSearchbarSize then
            SearchBox.Size = UDim2.fromScale(1, 1)
        end
    end

    function Window:AddTab(...)
        local Name = nil
        local Icon = nil
        local Description = nil

        if select("#", ...) == 1 and typeof(...) == "table" then
            local Info = select(1, ...)
            Name = Info.Name or "Tab"
            Icon = Info.Icon
            Description = Info.Description
        else
            Name = select(1, ...)
            Icon = select(2, ...)
            Description = select(3, ...)
        end

        local TabButton: TextButton
        local TabLabel
        local TabIcon

        local TabContainer
        local TabScroll
        local TabLeft
        local TabRight

        Icon = Library:GetCustomIcon(Icon)
        local TabIndicator
        do
            TabButton = New("TextButton", {
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -12, 0, NavigationConfig.TabButtonHeight),
                Position = UDim2.fromOffset(6, 0),
                Text = "",
                Parent = Tabs,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, 6),
                    Parent = TabButton,
                })
            )

            -- Indicador lateral fino (substitui o "card" grande)
            TabIndicator = New("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, 0),
                Parent = TabButton,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(1, 0),
                    Parent = TabIndicator,
                })
            )

            -- Label mantido só por compatibilidade (não é mais mostrado, o nome vira tooltip)
            TabLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -30, 1, 0),
                Text = Name,
                TextSize = 16,
                TextTransparency = 1,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = false,
                Parent = TabButton,
            })

            if Icon then
                TabIcon = New("ImageLabel", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Image = Icon.Url,
                    ImageColor3 = Icon.Custom and "WhiteColor" or "AccentColor",
                    ImageRectOffset = Icon.ImageRectOffset,
                    ImageRectSize = Icon.ImageRectSize,
                    ImageTransparency = NavigationConfig.InactiveIconTransparency,
                    ScaleType = Enum.ScaleType.Fit,
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(NavigationConfig.IconSize, NavigationConfig.IconSize),
                    Parent = TabButton,
                })
            end

            table.insert(Library.TabButtons, {
                Label = TabLabel,
                Padding = nil,
                Icon = TabIcon,
                Indicator = TabIndicator,
            })

            --// Tab Container \\--
            TabContainer = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })

            TabScroll = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                ScrollBarImageTransparency = 1,
                ScrollBarThickness = 0,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                Size = UDim2.fromScale(1, 1),
                Parent = TabContainer,
            })

           local TabBodyLayout = New("UIListLayout", {
                Padding = UDim.new(0, 0),
                Parent = TabScroll,
            })

            local ColumnsRow = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = 3,
                Size = UDim2.new(1, 0, 0, 0),
                Parent = TabScroll,
            })

            TabLeft = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.new(0.5, -3, 0, 0),
                Parent = ColumnsRow,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 2),
                Parent = TabLeft,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 2),
                PaddingLeft = UDim.new(0, 2),
                PaddingRight = UDim.new(0, 2),
                PaddingTop = UDim.new(0, 2),
                Parent = TabLeft,
            })
            do
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = -1,
                    Parent = TabLeft,
                })
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    Parent = TabLeft,
                })
            end

            TabRight = New("Frame", {
                AnchorPoint = Vector2.new(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0.5, -3, 0, 0),
                Parent = ColumnsRow,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 2),
                Parent = TabRight,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 2),
                PaddingLeft = UDim.new(0, 2),
                PaddingRight = UDim.new(0, 2),
                PaddingTop = UDim.new(0, 2),
                Parent = TabRight,
            })
            do
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = -1,
                    Parent = TabRight,
                })
                New("Frame", {
                    BackgroundTransparency = 1,
                    LayoutOrder = 1,
                    Parent = TabRight,
                })
            end
        end

        --// Tab Header (Nome + Descrição, dentro do conteúdo, estilo referência)
        local TabHeaderInfo = New("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Position = UDim2.fromOffset(2, 0),
            Size = UDim2.new(1, -4, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Parent = TabScroll,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 2),
            PaddingBottom = UDim.new(0, 12),
            Parent = TabHeaderInfo,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, 2),
            Parent = TabHeaderInfo,
        })

        local TabHeaderTitle = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            Text = Name,
            TextSize = 20,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = TabHeaderInfo,
        })
        do
            local BoldFont = Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold)
            TabHeaderTitle.FontFace = BoldFont
            if Library.Registry[TabHeaderTitle] then
                Library.Registry[TabHeaderTitle].FontFace = nil
            end
        end

        local TabHeaderDesc = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            Text = Description or "",
            TextSize = 14,
            TextTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Visible = Description ~= nil,
            Parent = TabHeaderInfo,
        })

        --// Full-width groupbox column (para AddFullGroupbox)
        local TabFull = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 4,
            Size = UDim2.fromScale(1, 0),
            Parent = TabScroll,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, 2),
            Parent = TabFull,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 2),
            PaddingLeft = UDim.new(0, 2),
            PaddingRight = UDim.new(0, 2),
            PaddingTop = UDim.new(0, 0),
            Parent = TabFull,
        })

        --// Warning Box \\--
        local WarningBoxHolder = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Position = UDim2.fromOffset(0, 7),
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            Parent = TabScroll,
        })

        local WarningBox
        local WarningBoxOutline
        local WarningBoxShadowOutline
        local WarningBoxScrollingFrame
        local WarningTitle
        local WarningStroke
        local WarningText
        do
            WarningBox = New("Frame", {
                BackgroundColor3 = "BackgroundColor",
                Position = UDim2.fromOffset(2, 0),
                Size = UDim2.new(1, -5, 0, 0),
                Parent = WarningBoxHolder,
            })
            table.insert(
                Library.Corners,
                New("UICorner", {
                    CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                    Parent = WarningBox,
                })
            )
            WarningBoxOutline, WarningBoxShadowOutline = Library:AddOutline(WarningBox)

            WarningBoxScrollingFrame = New("ScrollingFrame", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Size = UDim2.fromScale(1, 1),
                CanvasSize = UDim2.new(0, 0, 0, 0),
                ScrollBarThickness = 3,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                Parent = WarningBox,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 4),
                Parent = WarningBoxScrollingFrame,
            })

            WarningTitle = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -4, 0, 14),
                Text = "",
                TextColor3 = Color3.fromRGB(255, 50, 50),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = WarningBoxScrollingFrame,
            })

            WarningStroke = New("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Color = Color3.fromRGB(169, 0, 0),
                LineJoinMode = Enum.LineJoinMode.Miter,
                Parent = WarningTitle,
            })

            WarningText = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 16),
                Size = UDim2.new(1, -4, 0, 0),
                Text = "",
                TextSize = 14,
                TextWrapped = true,
                Parent = WarningBoxScrollingFrame,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
            })

            New("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
                Color = "DarkColor",
                LineJoinMode = Enum.LineJoinMode.Miter,
                Parent = WarningText,
            })
        end

        --// Tab Table \\--
        local Tab = {
            Groupboxes = {},
            Tabboxes = {},
            DependencyGroupboxes = {},
            ScrollFrame = TabScroll,
            Sides = {
                TabLeft,
                TabRight,
            },
            WarningBox = {
                IsNormal = false,
                LockSize = false,
                Visible = false,
                Title = "WARNING",
                Text = "",
            },
        }

        function Tab:UpdateWarningBox(Info)
            if typeof(Info.IsNormal) == "boolean" then
                Tab.WarningBox.IsNormal = Info.IsNormal
            end
            if typeof(Info.LockSize) == "boolean" then
                Tab.WarningBox.LockSize = Info.LockSize
            end
            if typeof(Info.Visible) == "boolean" then
                Tab.WarningBox.Visible = Info.Visible
            end
            if typeof(Info.Title) == "string" then
                Tab.WarningBox.Title = Info.Title
            end
            if typeof(Info.Text) == "string" then
                Tab.WarningBox.Text = Info.Text
            end

            WarningBoxHolder.Visible = Tab.WarningBox.Visible
            WarningTitle.Text = Tab.WarningBox.Title
            WarningText.Text = Tab.WarningBox.Text
            Tab:Resize(true)

            WarningBox.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.Scheme.BackgroundColor
                or Color3.fromRGB(127, 0, 0)

            WarningBoxShadowOutline.Color = Tab.WarningBox.IsNormal == true and Library.Scheme.DarkColor
                or Color3.fromRGB(85, 0, 0)
            WarningBoxOutline.Color = Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor
                or Color3.fromRGB(255, 50, 50)

            WarningTitle.TextColor3 = Tab.WarningBox.IsNormal == true and Library.Scheme.FontColor
                or Color3.fromRGB(255, 50, 50)
            WarningStroke.Color = Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor
                or Color3.fromRGB(169, 0, 0)

            if not Library.Registry[WarningBox] then
                Library:AddToRegistry(WarningBox, {})
            end
            if not Library.Registry[WarningBoxShadowOutline] then
                Library:AddToRegistry(WarningBoxShadowOutline, {})
            end
            if not Library.Registry[WarningBoxOutline] then
                Library:AddToRegistry(WarningBoxOutline, {})
            end
            if not Library.Registry[WarningTitle] then
                Library:AddToRegistry(WarningTitle, {})
            end
            if not Library.Registry[WarningStroke] then
                Library:AddToRegistry(WarningStroke, {})
            end

            Library.Registry[WarningBox].BackgroundColor3 = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.BackgroundColor or Color3.fromRGB(127, 0, 0)
            end

            Library.Registry[WarningBoxShadowOutline].Color = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.DarkColor or Color3.fromRGB(85, 0, 0)
            end

            Library.Registry[WarningBoxOutline].Color = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(255, 50, 50)
            end

            Library.Registry[WarningTitle].TextColor3 = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.FontColor or Color3.fromRGB(255, 50, 50)
            end

            Library.Registry[WarningStroke].Color = function()
                return Tab.WarningBox.IsNormal == true and Library.Scheme.OutlineColor or Color3.fromRGB(169, 0, 0)
            end
        end

        function Tab:RefreshSides() end

        function Tab:Resize(ResizeWarningBox: boolean?)
            if ResizeWarningBox then
                local MaximumSize = math.floor(TabContainer.AbsoluteSize.Y / 3.25)
                local _, YText = Library:GetTextBounds(
                    WarningText.Text,
                    Library.Scheme.Font,
                    WarningText.TextSize,
                    WarningText.AbsoluteSize.X
                )

                local YBox = 24 + YText
                if Tab.WarningBox.LockSize == true and YBox >= MaximumSize then
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, YBox)
                    YBox = MaximumSize
                else
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, 0)
                end

                WarningText.Size = UDim2.new(1, -4, 0, YText)
                WarningBox.Size = UDim2.new(1, -5, 0, YBox + 4)
            end
        end

        TabHeaderInfo:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Tab:RefreshSides()
        end)
        TabFull:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Tab:RefreshSides()
        end)
        TabLeft:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Tab:RefreshSides()
        end)
        TabRight:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Tab:RefreshSides()
        end)

        function Tab:Resize(ResizeWarningBox: boolean?)
            if ResizeWarningBox then
                local MaximumSize = math.floor(TabContainer.AbsoluteSize.Y / 3.25)
                local _, YText = Library:GetTextBounds(
                    WarningText.Text,
                    Library.Scheme.Font,
                    WarningText.TextSize,
                    WarningText.AbsoluteSize.X
                )

                local YBox = 24 + YText
                if Tab.WarningBox.LockSize == true and YBox >= MaximumSize then
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, YBox)
                    YBox = MaximumSize
                else
                    WarningBoxScrollingFrame.CanvasSize = UDim2.fromOffset(0, 0)
                end

                WarningText.Size = UDim2.new(1, -4, 0, YText)
                WarningBox.Size = UDim2.new(1, -5, 0, YBox + 4)
            end

            Tab:RefreshSides()
        end

        function Tab:AddGroupbox(Info)
            local ParentFrame = TabLeft
            if Info.Side == 2 then
                ParentFrame = TabRight
            elseif Info.Side == "Full" or Info.Side == 3 then
                ParentFrame = TabFull
            end

            local BoxHolder = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                Parent = ParentFrame,
            })
            New("UIListLayout", {
                Padding = UDim.new(0, 6),
                Parent = BoxHolder,
            })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 4),
                PaddingTop = UDim.new(0, 4),
                Parent = BoxHolder,
            })

            local GroupboxHolder
            local GroupboxLabel
            local GroupboxArrow
            local GroupboxTitleLine
            local HeaderButton

            local GroupboxContainer
            local GroupboxList

            do
                GroupboxHolder = New("Frame", {
                    BackgroundColor3 = function()
                        return Library:GetBetterColor(Library.Scheme.BackgroundColor, 2)
                    end,
                    ClipsDescendants = true,
                    Size = UDim2.fromScale(1, 0),
                    Parent = BoxHolder,
                })
                table.insert(
                    Library.Corners,
                    New("UICorner", {
                        CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                        Parent = GroupboxHolder,
                    })
                )
                Library:AddOutline(GroupboxHolder)

                GroupboxTitleLine = Library:MakeLine(GroupboxHolder, {
                    Position = UDim2.fromOffset(0, 34),
                    Size = UDim2.new(1, 0, 0, 1),
                })

                local BoxIcon = Library:GetCustomIcon(Info.IconName)
                if BoxIcon then
                    New("ImageLabel", {
                        Image = BoxIcon.Url,
                        ImageColor3 = BoxIcon.Custom and "WhiteColor" or "AccentColor",
                        ImageRectOffset = BoxIcon.ImageRectOffset,
                        ImageRectSize = BoxIcon.ImageRectSize,
                        Position = UDim2.fromOffset(6, 6),
                        Size = UDim2.fromOffset(22, 22),
                        Parent = GroupboxHolder,
                    })
                end

                GroupboxLabel = New("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(BoxIcon and 24 or 0, 0),
                    Size = UDim2.new(1, -28, 0, 34),
                    Text = Info.Name,
                    TextSize = 15,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 2,
                    Parent = GroupboxHolder,
                })
                New("UIPadding", {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    Parent = GroupboxLabel,
                })

                -- Seta de colapso
                GroupboxArrow = New("ImageLabel", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Image = ArrowIcon and ArrowIcon.Url or "",
                    ImageColor3 = "FontColor",
                    ImageRectOffset = ArrowIcon and ArrowIcon.ImageRectOffset or Vector2.zero,
                    ImageRectSize = ArrowIcon and ArrowIcon.ImageRectSize or Vector2.zero,
                    ImageTransparency = 0.45,
                    Rotation = 180, -- aberto = seta para baixo
                    Position = UDim2.new(1, -12, 0, 17),
                    Size = UDim2.fromOffset(13, 13),
                    Visible = Info.Collapsible ~= false,
                    ZIndex = 2,
                    Parent = GroupboxHolder,
                })

                -- Botão invisível cobrindo o header inteiro (clicável)
                HeaderButton = New("TextButton", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 34),
                    Text = "",
                    ZIndex = 3,
                    Parent = GroupboxHolder,
                })

                GroupboxContainer = New("Frame", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 35),
                    Size = UDim2.new(1, 0, 1, -35),
                    Parent = GroupboxHolder,
                })

                GroupboxList = New("UIListLayout", {
                    Padding = UDim.new(0, 8),
                    Parent = GroupboxContainer,
                })
                New("UIPadding", {
                    PaddingBottom = UDim.new(0, 7),
                    PaddingLeft = UDim.new(0, 7),
                    PaddingRight = UDim.new(0, 7),
                    PaddingTop = UDim.new(0, 7),
                    Parent = GroupboxContainer,
                })
            end

            local Groupbox = {
                BoxHolder = BoxHolder,
                Holder = GroupboxHolder,
                Container = GroupboxContainer,
                TitleLine = GroupboxTitleLine,

                Tab = Tab,
                DependencyBoxes = {},
                Elements = {},

                Collapsed = false,
                Collapsible = Info.Collapsible ~= false,
                ExpandedHeight = 49,
            }

            function Groupbox:Resize()
                local Scale = Library.DPIScale *
                    (Library.IsMobile and UI_CONFIG.MobileWindowScale or 1)

                Scale = math.max(Scale, 0.01)

                local ContentHeight = math.ceil(
                    GroupboxList.AbsoluteContentSize.Y / Scale
                ) + 49

                Groupbox.ExpandedHeight = ContentHeight

                if not Groupbox.Collapsed then
                    GroupboxHolder.Size = UDim2.new(1, 0, 0, ContentHeight)
                end
            end

            GroupboxList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Groupbox:Resize()
            end)

            function Groupbox:SetCollapsed(Collapsed, SkipAnim)
                if not Groupbox.Collapsible then
                    return
                end

                Groupbox.Collapsed = Collapsed

                local ArrowGoal = Collapsed and 90 or 180
                local SizeGoal = Collapsed and UDim2.new(1, 0, 0, 35) or UDim2.new(1, 0, 0, Groupbox.ExpandedHeight)

                if SkipAnim then
                    GroupboxArrow.Rotation = ArrowGoal
                    GroupboxHolder.Size = SizeGoal
                    GroupboxContainer.Visible = not Collapsed
                    Groupbox.Tab:RefreshSides()
                    return
                end

                TweenService:Create(GroupboxArrow, TweenInfo.new(UI_CONFIG.AnimTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Rotation = ArrowGoal,
                }):Play()
                TweenService:Create(GroupboxHolder, TweenInfo.new(UI_CONFIG.AnimTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = SizeGoal,
                }):Play()

                if not Collapsed then
                    GroupboxContainer.Visible = true
                end

                task.delay(UI_CONFIG.AnimTime, function()
                    if Groupbox.Collapsed == Collapsed then
                        GroupboxContainer.Visible = not Collapsed
                        Groupbox.Tab:RefreshSides()
                    end
                end)
            end

            function Groupbox:ToggleCollapsed()
                Groupbox:SetCollapsed(not Groupbox.Collapsed)
            end

            HeaderButton.MouseButton1Click:Connect(function()
                Groupbox:ToggleCollapsed()
            end)

            setmetatable(Groupbox, BaseGroupbox)

            Groupbox:Resize()

            if Info.Collapsed then
                Groupbox:SetCollapsed(true, true)
            end

            Tab.Groupboxes[Info.Name] = Groupbox

            Library:PlayElementEntrance({ Holder = Container }, GroupboxHolder)

            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = 1, Name = Name, IconName = IconName })
        end

        function Tab:AddRightGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = 2, Name = Name, IconName = IconName })
        end

        function Tab:AddFullGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = "Full", Name = Name, IconName = IconName })
        end

        function Tab:AddTabbox(Config)
            Config = Config or {}
            Config.Side = Config.Side or 1

            local Side = (Config.Side == 1) and SideLeft or SideRight
            local Tabbox = {
                Tabs = {},
                ActiveTab = nil,
                Type = "Tabbox",
                Side = Config.Side,
            }

            local TabboxHolder = Library:Create("Frame", {
                Name = "TabboxHolder",
                Parent = Side,
                BackgroundColor3 = Library.Scheme.BackgroundColor,
                BorderColor3 = Library.Scheme.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 0, 120),
                ZIndex = 2,
            })

            Library:Create("UICorner", {
                Parent = TabboxHolder,
                CornerRadius = UDim.new(0, 4),
            })

            Library:Create("UIStroke", {
                Parent = TabboxHolder,
                Color = Library.Scheme.OutlineColor,
                Thickness = 1,
            })

            local TabButtons = Library:Create("Frame", {
                Name = "TabButtons",
                Parent = TabboxHolder,
                BackgroundColor3 = Library.Scheme.TabBackgroundColor,
                BackgroundTransparency = 0,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 28),
                ZIndex = 3,
            })

            Library:Create("UICorner", {
                Parent = TabButtons,
                CornerRadius = UDim.new(0, 4),
            })

            local ButtonLayout = Library:Create("UIListLayout", {
                Parent = TabButtons,
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 0),
            })

            local Divider = Library:Create("Frame", {
                Name = "Divider",
                Parent = TabboxHolder,
                BackgroundColor3 = Library.Scheme.OutlineColor,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 0, 28),
                Size = UDim2.new(1, 0, 0, 1),
                ZIndex = 3,
            })

            local ContentHolder = Library:Create("Frame", {
                Name = "ContentHolder",
                Parent = TabboxHolder,
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 8, 0, 35),
                Size = UDim2.new(1, -16, 1, -43),
                ZIndex = 2,
            })

            local TabTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

            local function UpdateButtonWidths()
                local Count = #Tabbox.Tabs
                if Count == 0 then
                    return
                end

                local WidthScale = 1 / Count
                for _, T in ipairs(Tabbox.Tabs) do
                    if T.Button then
                        T.Button.Size = UDim2.new(WidthScale, 0, 1, 0)
                    end
                end
            end

            function Tabbox:AddTab(TabConfig)
                TabConfig = TabConfig or {}
                local Title = TabConfig.Title or TabConfig.Name or "Tab"
                local Icon = TabConfig.Icon

                local TabObj = {
                    Title = Title,
                    Icon = Icon,
                    Tabbox = Tabbox,
                    Items = {},
                }

                local Button = Library:Create("TextButton", {
                    Name = Title .. "TabButton",
                    Parent = TabButtons,
                    BackgroundColor3 = Library.Scheme.TabBackgroundColor,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0),
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 4,
                })
                TabObj.Button = Button

                local ButtonInner = Library:Create("Frame", {
                    Name = "Inner",
                    Parent = Button,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 1, 0),
                    ZIndex = 4,
                })

                local InnerLayout = Library:Create("UIListLayout", {
                    Parent = ButtonInner,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 5),
                })

                local ButtonIcon
                if Icon then
                    ButtonIcon = Library:Create("ImageLabel", {
                        Name = "Icon",
                        Parent = ButtonInner,
                        BackgroundTransparency = 1,
                        Image = Library:GetIcon(Icon),
                        ImageColor3 = Library.Scheme.TextColor,
                        ImageTransparency = 0.5,
                        Size = UDim2.new(0, 14, 0, 14),
                        ZIndex = 5,
                    })
                end

                local ButtonLabel = Library:Create("TextLabel", {
                    Name = "Label",
                    Parent = ButtonInner,
                    BackgroundTransparency = 1,
                    Font = Library.Font,
                    Text = Title,
                    TextColor3 = Library.Scheme.TextColor,
                    TextTransparency = 0.5,
                    TextSize = Library.TextSize or 13,
                    AutomaticSize = Enum.AutomaticSize.X,
                    Size = UDim2.new(0, 0, 1, 0),
                    ZIndex = 5,
                })

                local Indicator = Library:Create("Frame", {
                    Name = "Indicator",
                    Parent = Button,
                    AnchorPoint = Vector2.new(0.5, 1),
                    BackgroundColor3 = Library.Scheme.AccentColor,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0.5, 0, 1, 0),
                    Size = UDim2.new(0, 0, 0, 2),
                    BackgroundTransparency = 1,
                    ZIndex = 5,
                })

                local Line = Library:Create("Frame", {
                    Name = "RightDivider",
                    Parent = Button,
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = Library.Scheme.OutlineColor,
                    BorderSizePixel = 0,
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.new(0, 1, 0.6, 0),
                    Visible = true,
                    ZIndex = 4,
                })

                local Container = Library:Create("ScrollingFrame", {
                    Name = Title .. "Container",
                    Parent = ContentHolder,
                    Active = true,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 1, 0),
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    ScrollBarThickness = 2,
                    ScrollBarImageColor3 = Library.Scheme.AccentColor,
                    Visible = false,
                    ZIndex = 3,
                })

                local List = Library:Create("UIListLayout", {
                    Parent = Container,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 6),
                })

                local ResizeQueued = false

                local function QueueResize()
                    if ResizeQueued then
                        return
                    end

                    ResizeQueued = true

                    task.defer(function()
                        ResizeQueued = false

                        if Tabbox.ActiveTab == TabObj and TabboxHolder.Parent and Container.Visible then
                            TabObj:Resize()
                        end
                    end)
                end


                function TabObj:Resize()
                    if Tabbox.ActiveTab ~= TabObj then
                        return
                    end

                    task.defer(function()
                        if not Container.Parent or Tabbox.ActiveTab ~= TabObj then
                            return
                        end

                        local Scale = Library.DPIScale *
                            (Library.IsMobile and UI_CONFIG.MobileWindowScale or 1)

                        Scale = math.max(Scale, 0.01)

                        local ContentHeight = math.ceil(
                            TabList.AbsoluteContentSize.Y / Scale
                        )

                        Container.CanvasSize = UDim2.new(
                            0, 0,
                            0, ContentHeight + 8
                        )

                        TabboxHolder.Size = UDim2.new(
                            1, 0,
                            0, ContentHeight + 57
                        )

                        if Tab and Tab.RefreshSides then
                            Tab:RefreshSides()
                        end
                    end)
                end

                function TabObj:Show()
                    if Tabbox.ActiveTab and Tabbox.ActiveTab ~= TabObj then
                        Tabbox.ActiveTab:Hide()
                    end

                    TweenService:Create(ButtonLabel, TabTweenInfo, { TextTransparency = 0 }):Play()
                    if ButtonIcon then
                        TweenService:Create(ButtonIcon, TabTweenInfo, { ImageTransparency = 0 }):Play()
                    end
                    TweenService:Create(Indicator, TabTweenInfo, {
                        BackgroundTransparency = 0,
                        Size = UDim2.new(0.5, 0, 0, 2),
                    }):Play()

                    Line.Visible = false
                    Container.Visible = true
                    Tabbox.ActiveTab = TabObj

                    TabObj:Resize()
                    QueueResize()

                    if Library.Searching then
                        Library:UpdateSearch(Library.SearchText)
                    end
                end

                function TabObj:Hide()
                    TweenService:Create(ButtonLabel, TabTweenInfo, { TextTransparency = 0.5 }):Play()
                    if ButtonIcon then
                        TweenService:Create(ButtonIcon, TabTweenInfo, { ImageTransparency = 0.5 }):Play()
                    end
                    TweenService:Create(Indicator, TabTweenInfo, {
                        BackgroundTransparency = 1,
                        Size = UDim2.new(0, 0, 0, 2),
                    }):Play()

                    Line.Visible = true
                    Container.Visible = false

                    if Tabbox.ActiveTab == TabObj then
                        Tabbox.ActiveTab = nil
                    end
                end

                --// Herda os métodos de elementos (Toggle, Slider, Dropdown, Button, etc.) apontando para este Container
                setmetatable(TabObj, {
                    __index = function(_, Key)
                        local Func = Funcs and Funcs[Key]
                        if type(Func) == "function" then
                            return function(_, ...)
                                local PreviousHolder = CurrentHolder
                                CurrentHolder = Container
                                local Results = { Func(TabObj, ...) }
                                CurrentHolder = PreviousHolder
                                QueueResize()
                                return unpack(Results)
                            end
                        end
                        return Funcs and Funcs[Key]
                    end,
                })

                Library:GiveSignal(Button.MouseButton1Click:Connect(function()
                    TabObj:Show()
                end))

                Library:GiveSignal(
                    List:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(QueueResize)
                )
                Library:GiveSignal(Container.ChildAdded:Connect(QueueResize))
                Library:GiveSignal(Container.ChildRemoved:Connect(QueueResize))

                table.insert(Tabbox.Tabs, TabObj)
                UpdateButtonWidths()

                if #Tabbox.Tabs == 1 then
                    TabObj:Show()
                end

                return TabObj
            end

            function Tabbox:ForceResize()
                if Tabbox.ActiveTab and Tabbox.ActiveTab.Resize then
                    Tabbox.ActiveTab:Resize()
                end
            end

            Tab.Tabboxes = Tab.Tabboxes or {}
            table.insert(Tab.Tabboxes, Tabbox)

            if Tab.Elements then
                table.insert(Tab.Elements, TabboxHolder)
            end

            return Tabbox
        end

        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Side = 1, Name = Name })
        end

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Side = 2, Name = Name })
        end

        local NavAnim = TweenInfo.new(NavigationConfig.AnimationTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

        function Tab:Hover(Hovering)
            if Library.ActiveTab == Tab then
                return
            end

            TweenService:Create(TabButton, NavAnim, {
                BackgroundTransparency = Hovering and 0.96 or 1,
            }):Play()

            if TabIcon then
                TweenService:Create(TabIcon, NavAnim, {
                    ImageTransparency = Hovering and NavigationConfig.HoverIconTransparency
                        or NavigationConfig.InactiveIconTransparency,
                }):Play()
            end
        end

        function Tab:Show()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end

            TweenService:Create(TabButton, NavAnim, {
                BackgroundTransparency = 0.92,
            }):Play()
            TweenService:Create(TabIndicator, NavAnim, {
                BackgroundTransparency = 0,
                Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, NavigationConfig.IconSize + 10),
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, NavAnim, {
                    ImageTransparency = NavigationConfig.ActiveIconTransparency,
                }):Play()
            end

            TabContainer.Visible = true
            Tab:RefreshSides()

            Library.ActiveTab = Tab

            if Tab._SwitchTween then
                Tab._SwitchTween:Cancel()
            end

            local SwitchScale = TabScroll:FindFirstChildOfClass("UIScale") or New("UIScale", { Parent = TabScroll })
            TabScroll.Position = UDim2.fromOffset(0, 8)
            SwitchScale.Scale = 0.985

            local SwitchInfo = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tab._SwitchTween = TweenService:Create(TabScroll, SwitchInfo, { Position = UDim2.fromOffset(0, 0) })
            Tab._SwitchTween:Play()
            TweenService:Create(SwitchScale, SwitchInfo, { Scale = 1 }):Play()

            if Library.Searching then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Tab:Hide()
            TweenService:Create(TabButton, NavAnim, {
                BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(TabIndicator, NavAnim, {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, 0),
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, NavAnim, {
                    ImageTransparency = NavigationConfig.InactiveIconTransparency,
                }):Play()
            end
            TabContainer.Visible = false

            Library.ActiveTab = nil
        end

        --// Execution \\--
        if not Library.ActiveTab then
            Tab:Show()
        end

        TabButton.MouseEnter:Connect(function()
            Tab:Hover(true)
        end)
        TabButton.MouseLeave:Connect(function()
            Tab:Hover(false)
        end)
        TabButton.MouseButton1Click:Connect(Tab.Show)
        Library:AddTooltip(Name, nil, TabButton)

        Library:PlayTabEntrance(TabButton)

        Library.Tabs[Name] = Tab

        return Tab
    end

    function Window:AddKeyTab(...)
        local Name = nil
        local Icon = nil
        local Description = nil

        if select("#", ...) == 1 and typeof(...) == "table" then
            local Info = select(1, ...)
            Name = Info.Name or "Tab"
            Icon = Info.Icon
            Description = Info.Description
        else
            Name = select(1, ...) or "Tab"
            Icon = select(2, ...)
            Description = select(3, ...)
        end

        Icon = Icon or "key"

        local TabButton: TextButton
        local TabLabel
        local TabIcon

        local TabContainer

        Icon = if Icon == "key" then KeyIcon else Library:GetCustomIcon(Icon)
        do
            TabButton = New("TextButton", {
                BackgroundColor3 = "MainColor",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 40),
                Text = "",
                Parent = Tabs,
            })
            local ButtonPadding = New("UIPadding", {
                PaddingBottom = UDim.new(0, IsCompact and 6 or 11),
                PaddingLeft = UDim.new(0, IsCompact and 6 or 12),
                PaddingRight = UDim.new(0, IsCompact and 6 or 12),
                PaddingTop = UDim.new(0, IsCompact and 6 or 11),
                Parent = TabButton,
            })

            TabLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -30, 1, 0),
                Text = Name,
                TextSize = 16,
                TextTransparency = 0.5,
                TextXAlignment = Enum.TextXAlignment.Left,
                Visible = not IsCompact,
                Parent = TabButton,
            })

            if Icon then
                TabIcon = New("ImageLabel", {
                    Image = Icon.Url,
                    ImageColor3 = Icon.Custom and "WhiteColor" or "AccentColor",
                    ImageRectOffset = Icon.ImageRectOffset,
                    ImageRectSize = Icon.ImageRectSize,
                    ImageTransparency = 0.5,
                    Size = UDim2.fromScale(1, 1),
                    SizeConstraint = IsCompact and Enum.SizeConstraint.RelativeXY or Enum.SizeConstraint.RelativeYY,
                    Parent = TabButton,
                })
            end

            table.insert(Library.TabButtons, {
                Label = TabLabel,
                Padding = ButtonPadding,
                Icon = TabIcon,
            })

            --// Tab Container \\--
            TabContainer = New("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                CanvasSize = UDim2.fromScale(0, 0),
                ScrollBarThickness = 0,
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Container,
            })
            New("UIListLayout", {
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Parent = TabContainer,
            })
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 1),
                PaddingRight = UDim.new(0, 1),
                Parent = TabContainer,
            })
        end

        --// Tab Table \\--
        local Tab = {
            Elements = {},
            IsKeyTab = true,
        }

        function Tab:AddKeyBox(Callback)
            assert(typeof(Callback) == "function", "Callback must be a function")

            local Holder = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(0.75, 0, 0, 21),
                Parent = TabContainer,
            })

            local Box = New("TextBox", {
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                BorderSizePixel = 1,
                PlaceholderText = "Key",
                Size = UDim2.new(1, -71, 1, 0),
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                Parent = Box,
            })

            local Button = New("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                BorderSizePixel = 1,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.new(0, 63, 1, 0),
                Text = "Execute",
                TextSize = 14,
                Parent = Holder,
            })

            Button.InputBegan:Connect(function(Input)
                if not IsClickInput(Input) then
                    return
                end

                if not Library:MouseIsOverFrame(Button, Input.Position) then
                    return
                end

                Callback(Box.Text)
            end)
        end

        function Tab:RefreshSides() end
        function Tab:Resize() end
        function Tab:UpdateCorners() end

        function Tab:Hover(Hovering)
            if Library.ActiveTab == Tab then
                return
            end

            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = Hovering and 0.25 or 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = Hovering and 0.25 or 0.5,
                }):Play()
            end
        end

        function Tab:Show()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end

            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 0,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0,
                }):Play()
            end
            TabContainer.Visible = true

            if Description then
                Window:ShowTabInfo(Name, Description)
            end

            Tab:RefreshSides()

            Library.ActiveTab = Tab

            if Library.Searching then
                Library:UpdateSearch(Library.SearchText)
            end
        end

        function Tab:Hide()
            TweenService:Create(TabButton, Library.TweenInfo, {
                BackgroundTransparency = 1,
            }):Play()
            TweenService:Create(TabLabel, Library.TweenInfo, {
                TextTransparency = 0.5,
            }):Play()
            if TabIcon then
                TweenService:Create(TabIcon, Library.TweenInfo, {
                    ImageTransparency = 0.5,
                }):Play()
            end
            TabContainer.Visible = false

            Window:HideTabInfo()

            Library.ActiveTab = nil
        end

        --// Execution \\--
        if not Library.ActiveTab then
            Tab:Show()
        end

        TabButton.MouseEnter:Connect(function()
            Tab:Hover(true)
        end)
        TabButton.MouseLeave:Connect(function()
            Tab:Hover(false)
        end)
        TabButton.MouseButton1Click:Connect(Tab.Show)
        Library:AddTooltip(Name, nil, TabButton)

        Tab.Container = TabContainer
        setmetatable(Tab, BaseGroupbox)

        Library.Tabs[Name] = Tab

        return Tab
    end

    function Window:AddDialog(Idx, Info)
        Info = Library:Validate(Info, Templates.Dialog)

        local DialogFrame
        local DialogOverlay
        local DialogContainer
        local DialogScroll
        local ButtonsHolder
        local FooterButtonsList = {}
        local DialogVerticalMargin = 48 -- espaço mínimo entre o dialog e o topo/rodapé da MainFrame
        local MainFrameSizeConn

        DialogOverlay = New("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = "DarkColor",
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            Active = false,
            ZIndex = 9000,
            Visible = true,
            Parent = MainFrame,
        })
        TweenService:Create(
            DialogOverlay,
            TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { BackgroundTransparency = 0.45 }
        ):Play()

        DialogFrame = New("CanvasGroup", {
            Active = true,
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "BackgroundColor",
            GroupTransparency = 1,
            Position = UDim2.new(0.5, 0, 0.5, 26),
            Size = UDim2.fromOffset(300, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9001,
            Parent = DialogOverlay,
        })
        table.insert(
            Library.Corners,
            New("UICorner", {
                CornerRadius = UDim.new(0, WindowInfo.CornerRadius),
                Parent = DialogFrame,
            })
        )
        Library:AddOutline(DialogFrame)

        local InnerContainer = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9002,
            Parent = DialogFrame,
        })
        local DialogScale = New("UIScale", {
            Scale = 0.9,
            Parent = DialogFrame,
        })
        TweenService:Create(
            DialogScale,
            TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Scale = 1 }
        ):Play()
        TweenService:Create(
            DialogFrame,
            TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
            { Position = UDim2.fromScale(0.5, 0.5) }
        ):Play()
        TweenService:Create(
            DialogFrame,
            TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { GroupTransparency = 0 }
        ):Play()
        local _InnerPadding = New("UIPadding", {
            PaddingBottom = UDim.new(0, 15),
            PaddingLeft = UDim.new(0, 15),
            PaddingRight = UDim.new(0, 15),
            PaddingTop = UDim.new(0, 15),
            Parent = InnerContainer,
        })
        local _InnerLayout = New("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = InnerContainer,
        })

        local HeaderContainer = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9002,
            Parent = InnerContainer,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = HeaderContainer,
        })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 5),
            Parent = HeaderContainer,
        })

        local TitleRow = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9002,
            Parent = HeaderContainer,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, 6),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = TitleRow,
        })

        if Info.Icon then
            local ParsedIcon = Library:GetCustomIcon(Info.Icon)
            if ParsedIcon then
                local IconImg = New("ImageLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(16, 16),
                    Image = ParsedIcon.Url,
                    ImageColor3 = "FontColor",
                    ImageRectOffset = ParsedIcon.ImageRectOffset,
                    ImageRectSize = ParsedIcon.ImageRectSize,
                    LayoutOrder = 1,
                    ZIndex = 9002,
                    Parent = TitleRow,
                })
                if Info.TitleColor then
                    IconImg.ImageColor3 = Info.TitleColor
                end
            end
        end

        local TitleLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Title,
            FontFace = Font.fromEnum(Enum.Font.GothamBold),
            TextSize = 17,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 2,
            ZIndex = 9002,
            Parent = TitleRow,
        })
        if Info.TitleColor then
            TitleLabel.TextColor3 = Info.TitleColor
        end

        local DescriptionLabel = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Description,
            TextSize = 14,
            TextTransparency = Info.DescriptionColor and 0 or 0.2,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            LayoutOrder = 2,
            ZIndex = 9002,
            Parent = HeaderContainer,
        })
        if Info.DescriptionColor then
            DescriptionLabel.TextColor3 = Info.DescriptionColor
        end

        DialogScroll = New("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarImageColor3 = "OutlineColor",
            ScrollBarThickness = 3,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            Size = UDim2.new(1, 0, 0, 0),
            LayoutOrder = 4,
            ZIndex = 9002,
            Parent = InnerContainer,
        })

        DialogContainer = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9002,
            Parent = DialogScroll,
        })
        local _DialogContainerLayout = New("UIListLayout", {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = DialogContainer,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 2),
            PaddingBottom = UDim.new(0, 5),
            PaddingLeft = UDim.new(0, 3),
            PaddingRight = UDim.new(0, 3),
            Parent = DialogContainer,
        })
        
        local _Sep2 = New("Frame", {
            BackgroundColor3 = "OutlineColor",
            BackgroundTransparency = 0.5,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 5,
            ZIndex = 9002,
            Parent = InnerContainer,
        })

        ButtonsHolder = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 6,
            ZIndex = 9002,
            Parent = InnerContainer,
        })
        New("UIListLayout", {
            Padding = UDim.new(0, 8),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ButtonsHolder,
        })
        New("UIPadding", {
            PaddingTop = UDim.new(0, 5),
            Parent = ButtonsHolder,
        })

        local Dialog = {
            Elements = {},
            Container = DialogContainer,
        }

        function Dialog:Resize()
            local MaxWidth = MainFrame.AbsoluteSize.X * 0.75
            local MinWidth = 400

            local TotalButtonWidth = 0
            local ButtonCount = 0
            local HasButtons = false

            for _, BtnWrap in FooterButtonsList do
                HasButtons = true
                ButtonCount = ButtonCount + 1
                TotalButtonWidth = TotalButtonWidth + BtnWrap.Container.Size.X.Offset
            end

            local TargetWidth = MinWidth
            if HasButtons then
                local RequiredWidth = TotalButtonWidth + ((ButtonCount - 1) * 8) + 30
                TargetWidth = math.max(MinWidth, math.min(RequiredWidth, MaxWidth))
            end

            DialogFrame.Size = UDim2.fromOffset(TargetWidth, 0)

            local _DescX, DescY = Library:GetTextBounds(DescriptionLabel.Text, Library.Scheme.Font, 14, TargetWidth - 30)
            DescriptionLabel.Size = UDim2.new(1, 0, 0, DescY)

            local HasElements = false
            for _, v in DialogContainer:GetChildren() do
                if not v:IsA("UIListLayout") and not v:IsA("UIPadding") then
                    HasElements = true
                    break
                end
            end
            DialogScroll.Visible = HasElements

            ButtonsHolder.Visible = HasButtons
            _Sep2.Visible = HasButtons

            -- Trava a altura do dialog para nunca passar da MainFrame, com scroll se precisar
            task.defer(function()
                if not DialogFrame or not DialogFrame.Parent then
                    return
                end

                local AvailableHeight = math.max(MainFrame.AbsoluteSize.Y - DialogVerticalMargin * 2, 100)

                local OtherHeight = HeaderContainer.AbsoluteSize.Y
                local Gaps = 0

                if HasElements then
                    Gaps += 10
                end
                if HasButtons then
                    OtherHeight += ButtonsHolder.AbsoluteSize.Y + 1
                    Gaps += 20
                end

                local MaxContainerHeight = math.max(AvailableHeight - OtherHeight - Gaps - 30, 40)
                local ContentHeight = DialogContainer.AbsoluteSize.Y

                DialogScroll.Size = UDim2.new(1, 0, 0, math.min(ContentHeight, MaxContainerHeight))
            end)
        end

        function Dialog:SetTitle(Title)
            TitleLabel.Text = Title
            Dialog:Resize()
        end

        function Dialog:SetDescription(Description)
            DescriptionLabel.Text = Description
            Dialog:Resize()
        end

        local DialogDismissed = false

        function Dialog:Dismiss()
            if DialogDismissed then
                return
            end
            DialogDismissed = true

            if Library.ActiveDialog == Dialog then
                Library.ActiveDialog = nil
            end

            if MainFrameSizeConn then
                MainFrameSizeConn:Disconnect()
                MainFrameSizeConn = nil
            end

            --// Fecha menus auxiliares (Dropdown, ColorPicker, KeyPicker etc.)
            --// que são renderizados diretamente no ScreenGui, fora do DialogFrame.
            if CurrentMenu then
                CurrentMenu:Close()
            end

            local CloseDuration = 0.28
            local CloseInfo = TweenInfo.new(CloseDuration, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            local OverlayCloseInfo = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

            TweenService:Create(DialogScale, CloseInfo, { Scale = 0.95 }):Play()
            TweenService:Create(DialogFrame, CloseInfo, {
                GroupTransparency = 1,
                Position = UDim2.new(0.5, 0, 0.5, 18),
            }):Play()
            TweenService:Create(DialogOverlay, OverlayCloseInfo, {
                BackgroundTransparency = 1,
            }):Play()

            task.delay(CloseDuration + 0.04, function()
                if DialogOverlay and DialogOverlay.Parent then
                    DialogOverlay:Destroy()
                end
            end)

            Library.Dialogues[Idx] = nil
        end

        function Dialog:RemoveFooterButton(ButtonIdx)
            if FooterButtonsList[ButtonIdx] then
                FooterButtonsList[ButtonIdx].Container:Destroy()
                FooterButtonsList[ButtonIdx] = nil
            end
        end

        function Dialog:SetButtonDisabled(ButtonIdx, Disabled)
            if FooterButtonsList[ButtonIdx] and type(FooterButtonsList[ButtonIdx].SetDisabled) == "function" then
                FooterButtonsList[ButtonIdx]:SetDisabled(Disabled)
            end
        end

        function Dialog:SetButtonOrder(ButtonIdx, Order)
            if FooterButtonsList[ButtonIdx] and FooterButtonsList[ButtonIdx].Container then
                FooterButtonsList[ButtonIdx].Container.LayoutOrder = Order
            end
        end

        function Dialog:AddFooterButton(ButtonIdx, ButtonInfo)
            Dialog:RemoveFooterButton(ButtonIdx)

            local WaitTime = ButtonInfo.WaitTime or 0

            local ButtonContainer = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 26),
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 9002,
                Parent = ButtonsHolder,
            })
            
            local BtnColor = "MainColor"
            local BtnOutline = "OutlineColor"
            local Variant = ButtonInfo.Variant or "Primary"
            
            if Variant == "Primary" then
                BtnColor = "AccentColor"
                BtnOutline = "AccentColor"
            elseif Variant == "Secondary" then
                BtnColor = "MainColor"
                BtnOutline = "OutlineColor"
            elseif Variant == "Destructive" then
                BtnColor = Color3.fromRGB(220, 38, 38)
                BtnOutline = Color3.fromRGB(220, 38, 38)
            elseif Variant == "Ghost" then
                BtnColor = "BackgroundColor"
                BtnOutline = "BackgroundColor"
            end

            local TextBtn = New("TextButton", {
                BackgroundColor3 = BtnColor,
                BorderColor3 = BtnOutline,
                BackgroundTransparency = WaitTime > 0 and 0.5 or 0,
                Size = UDim2.fromOffset(0, 26),
                Text = "",
                AutoButtonColor = false,
                ZIndex = 9002,
                Parent = ButtonContainer,
            })
            local BtnStroke = New("UIStroke", {
                Color = BtnOutline,
                Thickness = 1,
                Transparency = Variant == "Primary" and 1 or 0.3,
                Parent = TextBtn,
            })
            local BtnScale = New("UIScale", { Parent = TextBtn })
            table.insert(
                Library.Corners,
                New("UICorner", { 
                    CornerRadius = UDim.new(0, Library.CornerRadius), 
                    Parent = TextBtn 
                })
            )

            local _BtnPadding = New("UIPadding", {
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18),
                Parent = TextBtn,
            })

            local TextColor = Library.Scheme.FontColor
            if Variant == "Primary" then
                TextColor = Library.Scheme.DarkColor
            elseif Variant == "Destructive" then
                TextColor = Color3.new(1, 1, 1)
            end
            
            local BtnLabel = New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = ButtonInfo.Title or ButtonIdx,
                FontFace = Font.fromEnum(Enum.Font.GothamMedium),
                TextColor3 = TextColor,
                TextTransparency = WaitTime > 0 and 0.5 or 0,
                TextSize = 14,
                ZIndex = 9002,
                Parent = TextBtn,
            })
            
            local LabelX, _ = Library:GetTextBounds(BtnLabel.Text, Font.fromEnum(Enum.Font.GothamMedium), 14, 250)
            ButtonContainer.Size = UDim2.fromOffset(LabelX + 36, 30)
            TextBtn.Size = UDim2.fromOffset(LabelX + 36, 30)

            local ProgressBar
            if WaitTime > 0 then
                ProgressBar = New("Frame", {
                    BackgroundColor3 = "AccentColor",
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 1, -2),
                    Size = UDim2.new(0, 0, 0, 2),
                    ZIndex = 2,
                    Parent = TextBtn,
                })
                table.insert(
                    Library.Corners,
                    New("UICorner", { 
                        CornerRadius = UDim.new(0, Library.CornerRadius), 
                        Parent = ProgressBar 
                    })
                )
            end

            local IsActive = WaitTime <= 0

            local ButtonWrap = {
                Container = ButtonContainer,
                SetDisabled = function(self, Disabled)
                    IsActive = not Disabled
                    if Disabled then
                        TweenService:Create(TextBtn, Library.TweenInfo, { BackgroundTransparency = 0.5 }):Play()
                        TweenService:Create(BtnLabel, Library.TweenInfo, { TextTransparency = 0.5 }):Play()
                    else
                        TweenService:Create(TextBtn, Library.TweenInfo, { BackgroundTransparency = 0 }):Play()
                        TweenService:Create(BtnLabel, Library.TweenInfo, { TextTransparency = 0 }):Play()
                    end
                end
            }

            local ActiveColor = typeof(BtnColor) == "Color3" and BtnColor or Library.Scheme[BtnColor]
            local HoverColor = Variant == "Ghost" and Library.Scheme.MainColor or Library:GetBetterColor(ActiveColor, 10)

            TextBtn.MouseEnter:Connect(function()
                if not IsActive then return end
                TweenService:Create(TextBtn, Library.TweenInfo, {
                    BackgroundColor3 = HoverColor
                }):Play()
            end)
            TextBtn.MouseLeave:Connect(function()
                if not IsActive then return end
                TweenService:Create(TextBtn, Library.TweenInfo, {
                    BackgroundColor3 = ActiveColor
                }):Play()
            end)

            TextBtn.MouseEnter:Connect(function()
                if not IsActive or Variant == "Primary" then return end
                TweenService:Create(BtnStroke, Library.TweenInfo, { Color = Library.Scheme.AccentColor, Transparency = 0 }):Play()
            end)
            TextBtn.MouseLeave:Connect(function()
                if Variant == "Primary" then return end
                TweenService:Create(BtnStroke, Library.TweenInfo, { Transparency = 0.3 }):Play()
            end)

            TextBtn.MouseButton1Down:Connect(function()
                if not IsActive then return end
                TweenService:Create(BtnScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.95 }):Play()
            end)
            local function ReleaseButton()
                TweenService:Create(
                    BtnScale,
                    TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    { Scale = 1 }
                ):Play()
            end
            TextBtn.MouseButton1Up:Connect(ReleaseButton)
            TextBtn.MouseLeave:Connect(ReleaseButton)

            TextBtn.MouseButton1Click:Connect(function()
                if not IsActive then return end
                if ButtonInfo.Callback then
                    ButtonInfo.Callback(Dialog)
                end
                if Info.AutoDismiss then
                    Dialog:Dismiss()
                end
            end)

            if WaitTime > 0 then
                TweenService:Create(ProgressBar, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear), {
                    Size = UDim2.new(1, 0, 0, 2)
                }):Play()
                
                task.delay(WaitTime, function()
                    ButtonWrap:SetDisabled(false)
                    if ProgressBar then
                        TweenService:Create(ProgressBar, Library.TweenInfo, {
                            BackgroundTransparency = 1
                        }):Play()
                    end
                end)
            end

            FooterButtonsList[ButtonIdx] = ButtonWrap
        end

        for BIdx, BInfo in Info.FooterButtons do
            if type(BIdx) == "number" and BInfo.Id then BIdx = BInfo.Id end
            Dialog:AddFooterButton(BIdx, BInfo)
        end

        setmetatable(Dialog, BaseGroupbox)
        Library.Dialogues[Idx] = Dialog

        MainFrameSizeConn = MainFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Dialog:Resize()
        end)

        Dialog:Resize()
        
        Library.ActiveDialog = Dialog
        return Dialog
    end

    function Library:Toggle(Value: boolean?)
        if typeof(Value) == "boolean" then
            Library.Toggled = Value
        else
            Library.Toggled = not Library.Toggled
        end

        MainFrame.Visible = Library.Toggled

        if WindowInfo.UnlockMouseWhileOpen then
            ModalElement.Modal = Library.Toggled
        end

        if Library.Toggled and not Library.IsMobile then
            local OldMouseIconEnabled = UserInputService.MouseIconEnabled
            local OverrodeLock = false
            pcall(function()
                RunService:UnbindFromRenderStep("ShowCursor")
            end)
            RunService:BindToRenderStep("ShowCursor", Enum.RenderPriority.Last.Value, function()
                if not (Library.Toggled and ScreenGui and ScreenGui.Parent) then
                    UserInputService.MouseIconEnabled = OldMouseIconEnabled
                    Cursor.Visible = false

                    --// Só devolve o travamento se ainda estiver em primeira pessoa
                    if OverrodeLock then
                        OverrodeLock = false
                        local Camera = workspace.CurrentCamera
                        if Camera and (Camera.CFrame.Position - Camera.Focus.Position).Magnitude < 1.5 then
                            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
                        end
                    end

                    RunService:UnbindFromRenderStep("ShowCursor")
                    return
                end

                --// Só destrava o LockCenter (1ª pessoa / shift lock).
                --// Não mexe no LockCurrentPosition, então botão direito + arrastar gira a câmera.
                if WindowInfo.UnlockMouseWhileOpen
                    and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
                    and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                then
                    OverrodeLock = true
                    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                end

                UserInputService.MouseIconEnabled = not Library.ShowCustomCursor

                Cursor.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
                Cursor.Visible = Library.ShowCustomCursor
            end)
        elseif not Library.Toggled then
            TooltipLabel.Visible = false

            for _, Option in Library.Options do
                if Option.Type == "ColorPicker" then
                    Option.ColorMenu:Close()
                    Option.ContextMenu:Close()
                elseif Option.Type == "Dropdown" or Option.Type == "KeyPicker" then
                    Option.Menu:Close()
                end
            end
        end
    end

    if WindowInfo.EnableSidebarResize then
        local Threshold = (WindowInfo.MinSidebarWidth + WindowInfo.SidebarCompactWidth) * WindowInfo.SidebarCollapseThreshold
        local StartPos, StartWidth
        local Dragging = false
        local Changed

        local SidebarGrabber = New("TextButton", {
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0, 8, 1, 0),
            Text = "",
            Parent = DividerLine,
        })
        SidebarGrabber.MouseEnter:Connect(function()
            TweenService:Create(DividerLine, Library.TweenInfo, {
                BackgroundColor3 = Library:GetLighterColor(Library.Scheme.OutlineColor),
            }):Play()
        end)
        SidebarGrabber.MouseLeave:Connect(function()
            if Dragging then
                return
            end
            TweenService:Create(DividerLine, Library.TweenInfo, {
                BackgroundColor3 = Library.Scheme.OutlineColor,
            }):Play()
        end)

        SidebarGrabber.InputBegan:Connect(function(Input: InputObject)
            if not IsClickInput(Input) then
                return
            end

            Library.CantDragForced = true

            StartPos = Input.Position
            StartWidth = Window:GetSidebarWidth()
            Dragging = true

            Changed = Input.Changed:Connect(function()
                if Input.UserInputState ~= Enum.UserInputState.End then
                    return
                end

                Library.CantDragForced = false
                TweenService:Create(DividerLine, Library.TweenInfo, {
                    BackgroundColor3 = Library.Scheme.OutlineColor,
                }):Play()

                Dragging = false
                if Changed and Changed.Connected then
                    Changed:Disconnect()
                    Changed = nil
                end
            end)
        end)

        Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input: InputObject)
            if not Library.Toggled or not (ScreenGui and ScreenGui.Parent) then
                Dragging = false
                if Changed and Changed.Connected then
                    Changed:Disconnect()
                    Changed = nil
                end

                return
            end

            if Dragging and IsHoverInput(Input) then
                local Delta = Input.Position - StartPos
                local Width = StartWidth + Delta.X

                if WindowInfo.DisableCompactingSnap then
                    Window:SetSidebarWidth(Width)
                    return
                end

                if Width > Threshold then
                    Window:SetSidebarWidth(math.max(Width, WindowInfo.MinSidebarWidth))
                else
                    Window:SetSidebarWidth(WindowInfo.SidebarCompactWidth)
                end
            end
        end))
    end
    if WindowInfo.EnableCompacting and WindowInfo.SidebarCompacted then
        Window:SetSidebarWidth(WindowInfo.SidebarCompactWidth)
    end
    if WindowInfo.AutoShow then
        task.defer(function()
            Library:Toggle()
        end)
    end

    do
        local IconSize = 18
        local ButtonWidth = Library.IsMobile and 136 or 128
        local ButtonHeight = Library.IsMobile and 38 or 34
        local TopMargin = 6

        local Button = New("ImageButton", {
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromOffset(ButtonWidth, ButtonHeight),
            ZIndex = 10,
            Parent = ScreenGui,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Button })
        local Stroke = New("UIStroke", {
            Color = "OutlineColor",
            Thickness = 1.5,
            Parent = Button,
        })

        --// Brilho externo
        local Glow = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 6, 1, 6),
            Parent = Button,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Glow })
        local GlowStroke = New("UIStroke", {
            Color = "AccentColor",
            Thickness = 3,
            Transparency = 1,
            Parent = Glow,
        })

        local Icon = New("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            Image = "rbxassetid://92308401887821",
            Position = UDim2.new(0, 13, 0.5, 0),
            Size = UDim2.fromOffset(IconSize, IconSize),
            Parent = Button,
        })

        local Label = New("TextLabel", {
            BackgroundTransparency = 1,
            FontFace = Font.fromEnum(Enum.Font.GothamBold),
            Position = UDim2.fromOffset(38, 0),
            Size = UDim2.new(1, -62, 1, 0),
            Text = "InfinityX",
            TextSize = 13,
            TextTransparency = 1,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Button,
        })

        --// Ponto de status (aberto/fechado)
        local Indicator = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "AccentColor",
            Position = UDim2.new(1, -16, 0.5, 0),
            Size = UDim2.fromOffset(6, 6),
            Parent = Button,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Indicator })

        local Scale = New("UIScale", { Scale = 0.6, Parent = Button })

        local Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local Smooth = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        local Pop = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

        local GuiInsetY = cloneref(game:GetService("GuiService")):GetGuiInset().Y
        local RestPosition = UDim2.new(0.5, 0, 0, TopMargin - GuiInsetY)

        local function UpdateToggleButton(SkipAnim)
            local Open = Library.Toggled
            local Info = SkipAnim and TweenInfo.new(0) or Smooth

            Library.Registry[Stroke].Color = Open and "AccentColor" or "OutlineColor"

            TweenService:Create(Stroke, Info, {
                Color = Open and Library.Scheme.AccentColor or Library.Scheme.OutlineColor,
            }):Play()
            TweenService:Create(Indicator, Info, {
                Size = UDim2.fromOffset(Open and 9 or 6, Open and 9 or 6),
                BackgroundTransparency = Open and 0 or 0.6,
            }):Play()

            if Button.Visible and Button.BackgroundTransparency < 1 then
                TweenService:Create(GlowStroke, Info, { Transparency = Open and 0.8 or 1 }):Play()
            end
        end

        --// Estado inicial escondido (até a intro terminar)
        Button.Visible = false
        Button.Position = RestPosition - UDim2.fromOffset(0, 28)
        Button.BackgroundTransparency = 1
        Stroke.Transparency = 1
        Icon.ImageTransparency = 1
        Label.TextTransparency = 1
        Indicator.Visible = false

        local Shown = false
        local function ShowToggleButton()
            if Shown or Library.Unloaded then
                return
            end
            Shown = true

            Button.Visible = true
            Indicator.Visible = true
            TweenService:Create(Button, Smooth, { Position = RestPosition, BackgroundTransparency = 0.05 }):Play()
            TweenService:Create(Scale, Pop, { Scale = 1 }):Play()
            TweenService:Create(Stroke, Smooth, { Transparency = 0 }):Play()
            TweenService:Create(Icon, Smooth, { ImageTransparency = 0 }):Play()
            TweenService:Create(Label, Smooth, { TextTransparency = 0.1 }):Play()
            TweenService:Create(GlowStroke, Smooth, { Transparency = Library.Toggled and 0.8 or 1 }):Play()
        end
        Library._ShowToggleButton = ShowToggleButton

        --// Arrasto + clique (arrastar não abre nem fecha a hub)
        local MoveTween
        Library:MakeDraggable(Button, Button, true, false, {
            OnStart = function()
                if MoveTween then
                    MoveTween:Cancel()
                end
                TweenService:Create(Scale, Fast, { Scale = 0.9 }):Play()
            end,
            OnRelease = function(Moved)
                TweenService:Create(Scale, Pop, { Scale = 1 }):Play()

                if Moved then
                    --// No mobile o botão gruda na lateral mais próxima
                    MoveTween = TweenService:Create(Button, Smooth, {
                        Position = Library:GetClampedPosition(Button, Library.IsMobile),
                    })
                    MoveTween:Play()
                end
            end,
            OnClick = function()
                Library:Toggle()
            end,
        })

        if not Library.IsMobile then
            Button.MouseEnter:Connect(function()
                TweenService:Create(Scale, Fast, { Scale = 1.07 }):Play()
            end)
            Button.MouseLeave:Connect(function()
                TweenService:Create(Scale, Fast, { Scale = 1 }):Play()
            end)
        end

        --// Girar o celular não deixa o botão fora da tela
        Library:GiveSignal(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            task.defer(function()
                if Shown and not Library.Unloaded then
                    Button.Position = Library:GetClampedPosition(Button, Library.IsMobile)
                end
            end)
        end))

        if not WindowInfo.AutoShow then
            ShowToggleButton()
        end

        local WindowEntrancePlayed = false

        if not Library._ToggleEntranceHooked then
            Library._ToggleEntranceHooked = true

            local OrigToggle = Library.Toggle
            function Library:Toggle(Value)
                OrigToggle(Library, Value)
                UpdateToggleButton(false)

                if Library.Toggled and not WindowEntrancePlayed then
                    WindowEntrancePlayed = true
                    Library.HasShownOnce = true
                    PlayWindowEntrance()
                end
            end
        elseif Library.Toggled and not WindowEntrancePlayed then
            WindowEntrancePlayed = true
            Library.HasShownOnce = true
            task.defer(PlayWindowEntrance)
        end

        UpdateToggleButton(true)
    end

    --// Execution \\--
    Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input: InputObject)
        if Library.Unloaded then
            return
        end

        if UserInputService:GetFocusedTextBox() then
            return
        end

        if
            (
                typeof(Library.ToggleKeybind) == "table"
                and Library.ToggleKeybind.Type == "KeyPicker"
                and Input.KeyCode.Name == Library.ToggleKeybind.Value
            ) or Input.KeyCode == Library.ToggleKeybind
        then
            Library.Toggle()
        end
    end))

    Library:GiveSignal(UserInputService.WindowFocused:Connect(function()
        Library.IsRobloxFocused = true
    end))
    Library:GiveSignal(UserInputService.WindowFocusReleased:Connect(function()
        Library.IsRobloxFocused = false
    end))

    if WindowInfo.InfoTab then
        local InfoButtonHolder = New("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 1, -FooterReserve),
            Size = UDim2.new(0, Tabs.AbsoluteSize.X, 0, InfoTabHeight),
            Parent = MainFrame,
        })
        Tabs:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            InfoButtonHolder.Size = UDim2.new(0, Tabs.AbsoluteSize.X, 0, InfoTabHeight)
        end)
        Library:MakeLine(InfoButtonHolder, {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 0, 1),
        })

        local InfoTabButton = New("TextButton", {
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(6, (InfoTabHeight - NavigationConfig.TabButtonHeight) / 2),
            Size = UDim2.new(1, -12, 0, NavigationConfig.TabButtonHeight),
            Text = "",
            Parent = InfoButtonHolder,
        })
        table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = InfoTabButton }))

        local InfoTabIndicator = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, 0),
            Parent = InfoTabButton,
        })
        table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = InfoTabIndicator }))

        local InfoTabIcon = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = InfoIcon and InfoIcon.Url or "",
            ImageColor3 = "AccentColor",
            ImageRectOffset = InfoIcon and InfoIcon.ImageRectOffset or Vector2.zero,
            ImageRectSize = InfoIcon and InfoIcon.ImageRectSize or Vector2.zero,
            ImageTransparency = NavigationConfig.InactiveIconTransparency,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(NavigationConfig.IconSize, NavigationConfig.IconSize),
            Parent = InfoTabButton,
        })

        Library:AddTooltip("Info", nil, InfoTabButton)

        --// Content panel \\--
        local InfoContainer = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            Parent = Container,
        })
        local InfoScroll = New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.fromScale(0, 0),
            ScrollBarImageTransparency = 1,
            ScrollBarThickness = 0,
            Size = UDim2.fromScale(1, 1),
            Parent = InfoContainer,
        })
        New("UIListLayout", { Padding = UDim.new(0, 10), Parent = InfoScroll })
        New("UIPadding", {
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 2),
            PaddingRight = UDim.new(0, 2),
            PaddingTop = UDim.new(0, 2),
            Parent = InfoScroll,
        })

        --// Header, matching the other tabs \\--
        local InfoHeader = New("Frame", {
            BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = InfoScroll,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), Parent = InfoHeader })
        New("UIPadding", { PaddingBottom = UDim.new(0, 2), Parent = InfoHeader })

        local InfoHeaderTitle = New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            Text = "Info",
            TextSize = 20,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = InfoHeader,
        })
        do
            InfoHeaderTitle.FontFace = Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold)
            if Library.Registry[InfoHeaderTitle] then
                Library.Registry[InfoHeaderTitle].FontFace = nil
            end
        end
        New("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            Text = "Account, session and server details",
            TextSize = 14,
            TextTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = InfoHeader,
        })

        --// Helpers \\--
        local function AddSectionLabel(Text)
            New("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 14),
                Text = string.upper(Text),
                TextSize = 12,
                TextTransparency = 0.45,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = InfoScroll,
            })
        end

        local function AddCard()
            local Card = New("Frame", {
                BackgroundColor3 = function()
                    return Library:GetBetterColor(Library.Scheme.BackgroundColor, 2)
                end,
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, 0, 0, 0),
                Parent = InfoScroll,
            })
            table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(0, WindowInfo.CornerRadius), Parent = Card }))
            Library:AddOutline(Card)

            local Inner = New("Frame", {
                BackgroundTransparency = 1,
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, 0, 0, 0),
                Parent = Card,
            })
            New("UIListLayout", { Padding = UDim.new(0, 8), Parent = Inner })
            New("UIPadding", {
                PaddingBottom = UDim.new(0, 10),
                PaddingLeft = UDim.new(0, 10),
                PaddingRight = UDim.new(0, 10),
                PaddingTop = UDim.new(0, 10),
                Parent = Inner,
            })

            return Inner
        end

        local function AddStatRow(Parent, Label)
            local Row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Parent = Parent })
            New("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(0.5, 1),
                Text = Label, TextSize = 13, TextTransparency = 0.5,
                TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
            })
            local Value = New("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1),
                Text = "", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = Row,
            })
            return Value
        end

        --// Profile card \\--
        local ProfileCard = AddCard()
        local ProfileRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = ProfileCard,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Parent = ProfileRow,
        })

        local AvatarFrame = New("Frame", {
            BackgroundColor3 = "MainColor",
            ClipsDescendants = true,
            Size = UDim2.fromOffset(60, 60),
            Parent = ProfileRow,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AvatarFrame })
        Library:AddOutline(AvatarFrame)

        local AvatarImage = New("ImageLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = "",
            Parent = AvatarFrame,
        })
        New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = AvatarImage })

        task.spawn(function()
            local Success, Content = pcall(function()
                return Players:GetUserThumbnailAsync(
                    LocalPlayer.UserId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size180x180
                )
            end)

            if Success and AvatarImage.Parent then
                AvatarImage.Image = Content
            end
        end)

        local NameColumn = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 0),
            Parent = ProfileRow,
        })
        New("UIListLayout", { Padding = UDim.new(0, 2), Parent = NameColumn })

        local DisplayNameLabel = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 0),
            Text = LocalPlayer.DisplayName,
            TextSize = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = NameColumn,
        })
        do
            DisplayNameLabel.FontFace = Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold)
            if Library.Registry[DisplayNameLabel] then
                Library.Registry[DisplayNameLabel].FontFace = nil
            end
        end

        New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 0),
            Text = "@" .. LocalPlayer.Name,
            TextSize = 13,
            TextTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = NameColumn,
        })

        --// Quick Actions \\--
        local function AddQuickAction(Parent, IconName, Text, Callback)
            local Btn = New("TextButton", {
                BackgroundColor3 = "MainColor",
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.fromOffset(0, 35),
                Text = "",
                Parent = Parent,
            })
            table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = Btn }))
            Library:AddOutline(Btn)

            local Row = New("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(0, 16),
                Parent = Btn,
            })
            New("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), Parent = Btn })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),
                Parent = Row,
            })

            local Icon = Library:GetIcon(IconName)
            if Icon then
                New("ImageLabel", {
                    Image = Icon.Url,
                    ImageColor3 = "AccentColor",
                    ImageRectOffset = Icon.ImageRectOffset,
                    ImageRectSize = Icon.ImageRectSize,
                    Size = UDim2.fromOffset(14, 14),
                    Parent = Row,
                })
            end
            New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 16),
                Text = Text,
                TextSize = 13,
                Parent = Row,
            })

            Btn.MouseEnter:Connect(function()
                TweenService:Create(Btn, Library.TweenInfo, { BackgroundTransparency = 0.3 }):Play()
            end)
            Btn.MouseLeave:Connect(function()
                TweenService:Create(Btn, Library.TweenInfo, { BackgroundTransparency = 0 }):Play()
            end)

            Btn.MouseButton1Click:Connect(Callback)
            return Btn
        end

        local ActionsRow = New("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = InfoScroll,
        })
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),
            Parent = ActionsRow,
        })

        AddQuickAction(ActionsRow, "copy", "Job ID", function()
            if setclipboard then
                setclipboard(game.JobId)
                Library:Notify({ Title = "InfinityX", Description = "Job ID copied.", Type = "Success", Duration = 2 })
            end
        end)

        AddQuickAction(ActionsRow, "user", "User ID", function()
            if setclipboard then
                setclipboard(tostring(LocalPlayer.UserId))
                Library:Notify({ Title = "Infinity", Description = "User ID copied.", Type = "Success", Duration = 2 })
            end
        end)

        AddQuickAction(ActionsRow, "refresh-cw", "Rejoin", function()
            pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, game.JobId, LocalPlayer)
        end)

        AddQuickAction(ActionsRow, "shuffle", "RJ smallest", function()
            local PlaceId = game.PlaceId
            local JobId = game.JobId

            local function GetServer()
                local servers = {}
                local req = request({
                    Url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", PlaceId)
                })
                local data = HttpService:JSONDecode(req.Body)
                for _, v in pairs(data.data) do
                    if v.playing < v.maxPlayers and v.id ~= JobId then
                    table.insert(servers, v.id)
                    end
                end
                if #servers > 0 then
                    return servers[math.random(1, #servers)]
                end
            end
            local serverId = GetServer()
            if serverId then
                TeleportService:TeleportToPlaceInstance(PlaceId, serverId, Players.LocalPlayer)
            end
        end)

        --// Account card \\--
        local function GetServerType()
            local RobloxReplicatedStorage = game:GetService("RobloxReplicatedStorage")
            local Remote = RobloxReplicatedStorage:FindFirstChild("GetServerType")

            if Remote and Remote:IsA("RemoteFunction") then
                local Success, Result = pcall(function()
                    return Remote:InvokeServer()
                end)

                if Success and Result ~= nil then
                if Result == "VIPServer" then
                    return "Private"
                end

                return "Public"
                end
            end

            return "Public"
        end

        AddSectionLabel("Account")
        local AccountCard = AddCard()

        AddStatRow(AccountCard, "User ID").Text = tostring(LocalPlayer.UserId)
        AddStatRow(AccountCard, "Place ID").Text = tostring(game.PlaceId)
        AddStatRow(AccountCard, "Job ID").Text = (game.JobId ~= "" and game.JobId or "Studio")
        AddStatRow(AccountCard, "Server").Text = GetServerType()

        if identifyexecutor then
            local Success, ExecName, ExecVersion = pcall(identifyexecutor)
            AddStatRow(AccountCard, "Executor").Text = Success and (ExecName .. (ExecVersion and (" " .. ExecVersion) or "")) or "Unknown"
        end

        if WindowInfo.ScriptVersion ~= "" or nil then
            AddStatRow(AccountCard, "Script Version").Text = WindowInfo.ScriptVersion
        end

        --// Session card \\--
        AddSectionLabel("Session")
        local SessionCard = AddCard()
        local PlayersValue = AddStatRow(SessionCard, "Players in server")
        local SessionValue = AddStatRow(SessionCard, "Session duration")

        --// Performance card \\--
        local StatsService = cloneref(game:GetService("Stats"))

        local function GetPing()
            local Success, Ping = pcall(function()
                return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            return Success and math.floor(Ping) or 0
        end

        local FPSHistory, PingHistory = {}, {}
        local HistorySize = 30

        local function AddGraphCard(Title, Unit, InverseGood)
            -- InverseGood = true quando "menor é melhor" (ex: ping). false quando "maior é melhor" (ex: FPS)
            AddSectionLabel(Title)
            local Card = AddCard()

            local HeaderRow = New("Frame", {
                BackgroundTransparency = 1,
                AutomaticSize = Enum.AutomaticSize.Y,
                Size = UDim2.new(1, 0, 0, 0),
                Parent = Card,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),
                Parent = HeaderRow,
            })

            local StatusDot = New("Frame", {
                BackgroundColor3 = Color3.fromRGB(90, 200, 130),
                Size = UDim2.fromOffset(8, 8),
                Parent = HeaderRow,
            })
            New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = StatusDot })

            local ValueLabel = New("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 20),
                Text = "--",
                TextSize = 18,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = HeaderRow,
            })
            do
                ValueLabel.FontFace = Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold)
                if Library.Registry[ValueLabel] then Library.Registry[ValueLabel].FontFace = nil end
            end

            local GraphHolder = New("Frame", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 34),
                ClipsDescendants = true,
                Parent = Card,
            })
            New("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 2),
                Parent = GraphHolder,
            })

            local Bars = {}

            local function Refresh(History)
                local Current = History[#History]
                ValueLabel.Text = Current and (tostring(Current) .. Unit) or "--"

                if Current then
                    local Color = Color3.fromRGB(90, 200, 130) -- ok
                    if InverseGood then
                        if Current >= 150 then Color = Color3.fromRGB(235, 90, 90)
                        elseif Current >= 80 then Color = Color3.fromRGB(235, 180, 70) end
                    else
                        if Current <= 20 then Color = Color3.fromRGB(235, 90, 90)
                        elseif Current <= 40 then Color = Color3.fromRGB(235, 180, 70) end
                    end
                    TweenService:Create(StatusDot, Library.TweenInfo, { BackgroundColor3 = Color }):Play()
                end

                local Max = 1
                for _, v in History do Max = math.max(Max, v) end

                for i, v in History do
                    local Bar = Bars[i]
                    if not Bar then
                        Bar = New("Frame", {
                            BackgroundColor3 = "AccentColor",
                            BackgroundTransparency = 0.15,
                            Size = UDim2.new(0, 4, 0, 2),
                            Parent = GraphHolder,
                        })
                        table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Bar }))
                        Bars[i] = Bar
                    end
                    Bar.LayoutOrder = i
                    TweenService:Create(Bar, TweenInfo.new(0.15), {
                        Size = UDim2.new(0, 4, 0, math.max(2, (v / Max) * 34)),
                    }):Play()
                end
            end

            return Refresh
        end

        local RefreshFPS = AddGraphCard("Performance (FPS)", " FPS", false)
        local RefreshPing = AddGraphCard("Network (Ping)", " ms", true)

        local LastFrameClock = os.clock()
        Library:GiveSignal(RunService.RenderStepped:Connect(function()
            local Now = os.clock()
            local FPS = math.floor(1 / math.max(Now - LastFrameClock, 1 / 240))
            LastFrameClock = Now

            table.insert(FPSHistory, FPS)
            if #FPSHistory > HistorySize then table.remove(FPSHistory, 1) end
        end))

        task.spawn(function()
            while not Library.Unloaded do
                RefreshFPS(FPSHistory)

                table.insert(PingHistory, GetPing())
                if #PingHistory > HistorySize then table.remove(PingHistory, 1) end
                RefreshPing(PingHistory)

                task.wait(1)
            end
        end)

        local function UpdatePlayerCount()
            PlayersValue.Text = string.format("%d/%d", #Players:GetPlayers(), Players.MaxPlayers)
        end
        UpdatePlayerCount()

        --// Players card \\--
        AddSectionLabel("Players")
        local PlayersCard = AddCard()

        local function RefreshPlayersList()
            for _, Child in PlayersCard:GetChildren() do
                if Child:IsA("GuiObject") then
                    Child:Destroy()
                end
            end

            for _, Player in GetPlayers() do
                local Tag = ""
                if Player == LocalPlayer then
                    Tag = "You"
                else
                    local Success, IsFriend = pcall(LocalPlayer.IsFriendsWith, LocalPlayer, Player.UserId)
                    Tag = (Success and IsFriend) and "Friend" or ""
                end

                local Row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), Parent = PlayersCard })

                New("TextLabel", {
                    BackgroundTransparency = 1, Size = UDim2.fromScale(0.7, 1),
                    Text = Player.DisplayName ~= Player.Name
                        and string.format("%s (@%s)", Player.DisplayName, Player.Name)
                        or Player.Name,
                    TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
                })

                if Tag ~= "" then
                    local Badge = New("Frame", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundColor3 = "AccentColor",
                        BackgroundTransparency = 0.85,
                        Position = UDim2.fromScale(1, 0.5),
                        Size = UDim2.fromOffset(0, 16),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Parent = Row,
                    })
                    table.insert(Library.Corners, New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Badge }))
                    New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = Badge })

                    local BadgeLabel = New("TextLabel", {
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = 1,
                        Size = UDim2.fromScale(0, 1),
                        Text = Tag,
                        TextSize = 12,
                        Parent = Badge,
                    })
                    BadgeLabel.TextColor3 = Library.Scheme.AccentColor
                    Library.Registry[BadgeLabel].TextColor3 = "AccentColor"
                end
            end

            UpdatePlayerCount()
        end
        RefreshPlayersList()

        Library:GiveSignal(Players.PlayerAdded:Connect(RefreshPlayersList))
        Library:GiveSignal(Players.PlayerRemoving:Connect(function()
            task.defer(RefreshPlayersList)
        end))

        --// Session duration ticker \\--
        task.spawn(function()
            while not Library.Unloaded do
                local Elapsed = os.clock() - Library.StartTime
                SessionValue.Text = string.format(
                    "%02d:%02d:%02d",
                    math.floor(Elapsed / 3600),
                    math.floor((Elapsed % 3600) / 60),
                    math.floor(Elapsed % 60)
                )
                task.wait(1)
            end
        end)

        --// Show / Hide, same pattern as the other tabs \\--
        local InfoNavAnim = TweenInfo.new(NavigationConfig.AnimationTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local InfoTab = {}

        function InfoTab:Show()
            if Library.ActiveTab then
                Library.ActiveTab:Hide()
            end

            TweenService:Create(InfoTabButton, InfoNavAnim, { BackgroundTransparency = 0.92 }):Play()
            TweenService:Create(InfoTabIndicator, InfoNavAnim, {
                BackgroundTransparency = 0,
                Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, NavigationConfig.IconSize + 10),
            }):Play()
            TweenService:Create(InfoTabIcon, InfoNavAnim, { ImageTransparency = NavigationConfig.ActiveIconTransparency }):Play()

            InfoContainer.Visible = true
            Library.ActiveTab = InfoTab
        end

        function InfoTab:Hide()
            TweenService:Create(InfoTabButton, InfoNavAnim, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(InfoTabIndicator, InfoNavAnim, {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(NavigationConfig.IndicatorWidth, 0),
            }):Play()
            TweenService:Create(InfoTabIcon, InfoNavAnim, { ImageTransparency = NavigationConfig.InactiveIconTransparency }):Play()

            InfoContainer.Visible = false
            Library.ActiveTab = nil
        end

        InfoTabButton.MouseButton1Click:Connect(InfoTab.Show)
    end

    Library.Window = Window

    return Window
end

local function OnPlayerChange()
    if Library.Unloaded then
        return
    end

    local PlayerList, ExcludedPlayerList = GetPlayers(), GetPlayers(true)
    for _, Dropdown in Options do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Player" then
            Dropdown:SetValues(Dropdown.ExcludeLocalPlayer and ExcludedPlayerList or PlayerList)
        end
    end
end

local function OnTeamChange()
    if Library.Unloaded then
        return
    end

    local TeamList = GetTeams()
    for _, Dropdown in Options do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Team" then
            Dropdown:SetValues(TeamList)
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

Library:GiveSignal(Teams.ChildAdded:Connect(OnTeamChange))
Library:GiveSignal(Teams.ChildRemoved:Connect(OnTeamChange))

getgenv().Library = Library
return Library
