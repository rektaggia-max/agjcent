
--[[
    Universal Aimbot Module by Exunys © CC0 1.0 Universal (2023)
    https://github.com/Exunys

    Custom team filtering integration.
]]

--// Luraph Macros

if LPH_OBFUSCATED == nil then
    LPH_NO_VIRTUALIZE = function(...)
        return ...
    end
end

--// Cache

local game, workspace = game, workspace
local getrawmetatable, pcall, next, tick, getgenv = getrawmetatable, pcall, next, tick, getgenv
local Vector2new, Vector3zero, CFramenew, Color3fromRGB, Color3fromHSV, Drawingnew, TweenInfonew =
    Vector2.new, Vector3.zero, CFrame.new, Color3.fromRGB, Color3.fromHSV, Drawing and Drawing.new, TweenInfo.new

local mousemoverel, mousemoveabs, tablefind, tableremove, stringlower, stringsub, mathclamp =
    mousemoverel or (Input and Input.MouseMove), mousemoveabs, table.find, table.remove, string.lower, string.sub, math.clamp

local mouse1press, mouse1release, mouse1click, taskwait =
    mouse1press, mouse1release, mouse1click, task.wait

local clonefunction, cloneref = clonefunction or LPH_NO_VIRTUALIZE(function(...)
    return ...
end), cloneref or LPH_NO_VIRTUALIZE(function(...)
    return ...
end)

local GameMetatable = getrawmetatable and getrawmetatable(game) or {
    __index = LPH_NO_VIRTUALIZE(function(self, Index)
        return self[Index]
    end),

    __newindex = LPH_NO_VIRTUALIZE(function(self, Index, Value)
        self[Index] = Value
    end)
}

local __index = GameMetatable.__index
local __newindex = GameMetatable.__newindex

local getrenderproperty, setrenderproperty = getrenderproperty or __index, setrenderproperty or __newindex

local _GetService = __index(game, "GetService")

local GetService = function(Service)
    return cloneref(_GetService(game, Service))
end

--// Services

local RunService = GetService("RunService")
local UserInputService = GetService("UserInputService")
local TweenService = GetService("TweenService")
local Players = GetService("Players")

--// Service Methods

local LocalPlayer = __index(Players, "LocalPlayer")
local Camera = __index(workspace, "CurrentCamera")

local FindFirstChild, FindFirstChildOfClass =
    __index(game, "FindFirstChild"), __index(game, "FindFirstChildOfClass")

local GetDescendants = __index(game, "GetDescendants")
local WorldToViewportPoint = __index(Camera, "WorldToViewportPoint")
local GetPartsObscuringTarget = __index(Camera, "GetPartsObscuringTarget")
local GetMouseLocation = __index(UserInputService, "GetMouseLocation")
local GetPlayers = __index(Players, "GetPlayers")
local GetPlayerFromCharacter = __index(Players, "GetPlayerFromCharacter")
local Mouse = __index(LocalPlayer, "GetMouse")(LocalPlayer)
local CameraViewportSize = __index(Camera, "ViewportSize")

--// Variables

local RequiredDistance, Typing, Running, ServiceConnections, Animation, OriginalSensitivity =
    2000, false, false, {}, nil, nil

local Connect, Disconnect = __index(game, "DescendantAdded").Connect

do
    local TemporaryConnection = Connect(__index(game, "DescendantAdded"), function() end)
    Disconnect = TemporaryConnection.Disconnect
    Disconnect(TemporaryConnection)
end

--// Environment

getgenv().ExunysDeveloperAimbot = {
    DeveloperSettings = {
        UpdateMode = "RenderStepped",
        TeamCheckOption = "TeamColor",
        RainbowSpeed = 1,
        DisableWarnings = false
    },

    Settings = {
        Enabled = true,

        TeamCheck = false,
        AliveCheck = true,
        WallCheck = false,

        OffsetToMoveDirection = false,
        OffsetIncrement = 15,

        Sensitivity = 0,
        Sensitivity2 = 1,

        LockMode = 1,
        LockPart = "Head",

        TriggerKey = Enum.UserInputType.MouseButton2,
        Toggle = false
    },

    Triggerbot = {
        Enabled = false,

        TeamCheck = false,
        AliveCheck = true,
        AimLockedCheck = false,

        Delay = 0
    },

    ClosestPlayerTracer = {
        Enabled = true,
        Position = 3,

        Transparency = 0.5,
        Thickness = 1,

        RainbowColor = false,
        Color = Color3fromRGB(150, 150, 255)
    },

    FOVSettings = {
        Enabled = true,
        Visible = true,

        Radius = 180,
        NumSides = 60,

        Thickness = 1,
        Transparency = 1,
        Filled = false,

        RainbowColor = false,
        RainbowOutlineColor = false,

        Color = Color3fromRGB(255, 255, 255),
        OutlineColor = Color3fromRGB(0, 0, 0),
        LockedColor = Color3fromRGB(255, 150, 150)
    },

    Blacklisted = {},
    FOVCircleOutline = Drawingnew("Circle"),
    FOVCircle = Drawingnew("Circle"),
    Tracer = Drawingnew("Line")
}

local Environment = getgenv().ExunysDeveloperAimbot

local _warn = clonefunction(warn)

warn = function(...)
    return not Environment.DeveloperSettings.DisableWarnings and _warn(...)
end

repeat
    taskwait(0)
until Environment and Environment.FOVCircle and Environment.FOVCircleOutline

setrenderproperty(Environment.FOVCircle, "Visible", false)
setrenderproperty(Environment.FOVCircleOutline, "Visible", false)

--// Core Functions

local FixUsername = LPH_NO_VIRTUALIZE(function(String)
    for _, Value in next, GetPlayers(Players) do
        local Name = __index(Value, "Name")

        if stringsub(stringlower(Name), 1, #String) == stringlower(String) then
            return Name
        end
    end
end)

local GetRainbowColor = LPH_NO_VIRTUALIZE(function()
    local RainbowSpeed = Environment.DeveloperSettings.RainbowSpeed
    return Color3fromHSV(tick() % RainbowSpeed / RainbowSpeed, 1, 1)
end)

local ConvertVector = LPH_NO_VIRTUALIZE(function(Vector)
    return Vector2new(Vector.X, Vector.Y)
end)

--// Custom Team Filtering

local AFK_TEAM = ".AFK"

local FFA_TEAMS = {
    ["FFA Kills"] = true,
    ["Free For All"] = true
}

local SPECIAL_TEAMS = {
    ["Juggernaut"] = "Avengers",
    ["Avengers"] = "Juggernaut"
}

local NORMAL_TEAMS = {
    ["Blue Team"] = true,
    ["Yellow Team"] = true,
    ["Green Team"] = true,
    ["Red Team"] = true
}

local function GetTeamName(Player)
    if not Player then
        return nil
    end

    local Team = __index(Player, "Team")
    return Team and __index(Team, "Name") or nil
end

local function IsAllowedTarget(Player)
    if not Player or Player == LocalPlayer then
        return false
    end

    local LocalTeamName = GetTeamName(LocalPlayer)
    local TargetTeamName = GetTeamName(Player)

    -- Exclude AFK players unconditionally.
    if TargetTeamName == AFK_TEAM then
        return false
    end

    -- Juggernaut and Avengers are exclusive.
    if SPECIAL_TEAMS[LocalTeamName] then
        return TargetTeamName == SPECIAL_TEAMS[LocalTeamName]
    end

    -- Different teams are allowed.
    if LocalTeamName ~= TargetTeamName then
        return true
    end

    -- FFA exceptions: teammates can be targeted.
    if FFA_TEAMS[LocalTeamName] then
        return true
    end

    -- Count same-team players.
    local TeamCount = 0

    for _, OtherPlayer in next, GetPlayers(Players) do
        if GetTeamName(OtherPlayer) == LocalTeamName then
            TeamCount = TeamCount + 1
        end
    end

    -- More than seven teammates allows targeting.
    if TeamCount > 7 then
        return true
    end

    -- Normal teams exclude teammates.
    if NORMAL_TEAMS[LocalTeamName] then
        return false
    end

    -- Default: exclude teammates.
    return false
end

--// Cancel Lock

local CancelLock = LPH_NO_VIRTUALIZE(function()
    Environment.Locked = nil

    setrenderproperty(Environment.FOVCircle, "Color", Environment.FOVSettings.Color)
    __newindex(UserInputService, "MouseDeltaSensitivity", OriginalSensitivity)

    if Animation then
        Animation:Cancel()
    end

    setrenderproperty(Environment.Tracer, "Visible", Environment.ClosestPlayerTracer.Enabled)
end)

--// Closest Player

local GetClosestPlayer = LPH_NO_VIRTUALIZE(function(Aux)
    local Settings = Environment.Settings
    local LockPart = Settings.LockPart

    if not Environment.Locked or Aux then
        RequiredDistance = Environment.FOVSettings.Enabled and Environment.FOVSettings.Radius or 2000
        Required3DDistance = 10000

        for _, Value in next, GetPlayers(Players) do
            local Character = __index(Value, "Character")
            local Humanoid = Character and FindFirstChildOfClass(Character, "Humanoid")

            if IsAllowedTarget(Value)
                and not tablefind(Environment.Blacklisted, __index(Value, "Name"))
                and Character
                and FindFirstChild(Character, LockPart)
                and Humanoid then

                local PartPosition = __index(Character[LockPart], "Position")
                local TeamCheckOption = Environment.DeveloperSettings.TeamCheckOption

                if Settings.TeamCheck
                    and __index(Value, TeamCheckOption) == __index(LocalPlayer, TeamCheckOption) then
                    continue
                end

                if Settings.AliveCheck and __index(Humanoid, "Health") <= 0 then
                    continue
                end

                if Settings.WallCheck then
                    local BlacklistTable = GetDescendants(__index(LocalPlayer, "Character"))

                    for _, _Value in next, GetDescendants(Character) do
                        BlacklistTable[#BlacklistTable + 1] = _Value
                    end

                    if #GetPartsObscuringTarget(Camera, {PartPosition}, BlacklistTable) > 0 then
                        continue
                    end
                end

                local Vector, OnScreen = WorldToViewportPoint(Camera, PartPosition)

                Vector = ConvertVector(Vector)

                local Distance = (GetMouseLocation(UserInputService) - Vector).Magnitude
                local _3DDistance = (__index(Camera, "CFrame").Position - PartPosition).Magnitude

                if Distance < RequiredDistance
                    and _3DDistance < Required3DDistance
                    and OnScreen then

                    RequiredDistance, Required3DDistance = Distance, _3DDistance

                    if not Aux then
                        Environment.Locked = Value
                    elseif not Running and not Environment.Locked then
                        return Value
                    end
                end
            end
        end

    elseif (GetMouseLocation(UserInputService) - ConvertVector(
        WorldToViewportPoint(
            Camera,
            __index(
                __index(__index(Environment.Locked, "Character"), LockPart),
                "Position"
            )
        )
    )).Magnitude > RequiredDistance then

        CancelLock()
    end
end)

--// Load

local Load = function()
    OriginalSensitivity = __index(UserInputService, "MouseDeltaSensitivity")

    local Settings = Environment.Settings
    local Triggerbot = Environment.Triggerbot
    local Tracer = Environment.Tracer
    local FOVCircle = Environment.FOVCircle
    local FOVCircleOutline = Environment.FOVCircleOutline
    local TracerSettings = Environment.ClosestPlayerTracer
    local FOVSettings = Environment.FOVSettings
    local Offset = nil

    local OffsetToMoveDirection = Settings.OffsetToMoveDirection
    local LockPart = Settings.LockPart

    local DeveloperSettings = Environment.DeveloperSettings
    local UpdateMode = DeveloperSettings.UpdateMode
    local TeamCheckOption = DeveloperSettings.TeamCheckOption

    --// Triggerbot

    if mouse1press and mouse1release then
        ServiceConnections.Triggerbot = Connect(
            __index(RunService, UpdateMode),
            LPH_NO_VIRTUALIZE(function()

                if Triggerbot.Enabled and Mouse.Target then
                    local Character = Mouse.Target.Parent
                    local Humanoid = FindFirstChildOfClass(Character, "Humanoid")
                    local Player = GetPlayerFromCharacter(Players, Character)

                    if Character and Humanoid and Player
                        and IsAllowedTarget(Player) then

                        if Triggerbot.TeamCheck
                            and __index(Player, TeamCheckOption) == __index(LocalPlayer, TeamCheckOption) then
                            return
                        end

                        if Triggerbot.AliveCheck
                            and __index(Humanoid, "Health") <= 0 then
                            return
                        end

                        if Triggerbot.AimLockedCheck and not Environment.Locked then
                            return
                        end

                        if Triggerbot.Delay ~= 0 then
                            taskwait(Triggerbot.Delay)
                        end

                        mouse1press()
                        __index(RunService, UpdateMode):Wait()
                        mouse1release()
                        mouse1click()
                        __index(RunService, UpdateMode):Wait()
                    end
                end
            end)
        )
    end

    --// Update Tracer

    ServiceConnections.UpdateTracer = Connect(
        __index(RunService, UpdateMode),
        LPH_NO_VIRTUALIZE(function()

            local ClosestPlayer =
                TracerSettings.Enabled and Settings.Enabled and GetClosestPlayer(true)

            if ClosestPlayer then
                setrenderproperty(Tracer, "Visible", true)

                for Index, Value in next, TracerSettings do
                    if Index == "Color" then
                        continue
                    end

                    if pcall(getrenderproperty, Tracer, Index) then
                        setrenderproperty(Tracer, Index, Value)
                    end
                end

                setrenderproperty(
                    Tracer,
                    "Color",
                    TracerSettings.RainbowColor and GetRainbowColor() or TracerSettings.Color
                )

                if TracerSettings.Position == 1 then
                    setrenderproperty(
                        Tracer,
                        "From",
                        Vector2new(CameraViewportSize.X / 2, CameraViewportSize.Y)
                    )

                elseif TracerSettings.Position == 2 then
                    setrenderproperty(Tracer, "From", CameraViewportSize / 2)

                elseif TracerSettings.Position == 3 then
                    setrenderproperty(Tracer, "From", GetMouseLocation(UserInputService))

                else
                    TracerSettings.Position = 3
                end

                setrenderproperty(
                    Tracer,
                    "To",
                    ConvertVector(
                        WorldToViewportPoint(
                            Camera,
                            __index(
                                __index(ClosestPlayer, "Character")[Settings.LockPart],
                                "Position"
                            )
                        )
                    )
                )

            else
                setrenderproperty(Tracer, "Visible", false)
            end
        end)
    )

    --// Render Stepped

    ServiceConnections.RenderSteppedConnection = Connect(
        __index(RunService, UpdateMode),
        LPH_NO_VIRTUALIZE(function()

            if FOVSettings.Enabled and Settings.Enabled then
                for Index, Value in next, FOVSettings do
                    if Index == "Color" then
                        continue
                    end

                    if pcall(getrenderproperty, FOVCircle, Index) then
                        setrenderproperty(FOVCircle, Index, Value)
                        setrenderproperty(FOVCircleOutline, Index, Value)
                    end
                end

                setrenderproperty(
                    FOVCircle,
                    "Color",
                    (Environment.Locked and FOVSettings.LockedColor)
                    or FOVSettings.RainbowColor and GetRainbowColor()
                    or FOVSettings.Color
                )

                setrenderproperty(
                    FOVCircleOutline,
                    "Color",
                    FOVSettings.RainbowOutlineColor and GetRainbowColor()
                    or FOVSettings.OutlineColor
                )

                setrenderproperty(FOVCircleOutline, "Thickness", FOVSettings.Thickness + 1)
                setrenderproperty(FOVCircle, "Position", GetMouseLocation(UserInputService))
                setrenderproperty(FOVCircleOutline, "Position", GetMouseLocation(UserInputService))

            else
                setrenderproperty(FOVCircle, "Visible", false)
                setrenderproperty(FOVCircleOutline, "Visible", false)
            end

            if Running and Settings.Enabled then
                GetClosestPlayer()

                if Environment.Locked then
                    Offset = OffsetToMoveDirection
                        and __index(
                            FindFirstChildOfClass(
                                __index(Environment.Locked, "Character"),
                                "Humanoid"
                            ),
                            "MoveDirection"
                        ) * (mathclamp(Settings.OffsetIncrement, 1, 30) / 10)
                        or Vector3zero

                    local LockedPosition_Vector3 =
                        __index(
                            __index(Environment.Locked, "Character")[LockPart],
                            "Position"
                        )

                    local LockedPosition =
                        WorldToViewportPoint(
                            Camera,
                            LockedPosition_Vector3 + Offset
                        )

                    if Settings.LockMode == 2 then
                        mousemoverel(
                            (LockedPosition.X - GetMouseLocation(UserInputService).X)
                                / Settings.Sensitivity2,
                            (LockedPosition.Y - GetMouseLocation(UserInputService).Y)
                                / Settings.Sensitivity2
                        )

                    elseif Settings.LockMode == 3 and mousemoveabs then
                        mousemoveabs(LockedPosition.X, LockedPosition.Y)

                    else
                        if Settings.Sensitivity > 0 then
                            Animation = TweenService:Create(
                                Camera,
                                TweenInfonew(
                                    Settings.Sensitivity,
                                    Enum.EasingStyle.Sine,
                                    Enum.EasingDirection.Out
                                ),
                                {
                                    CFrame = CFramenew(
                                        Camera.CFrame.Position,
                                        LockedPosition_Vector3 + Offset
                                    )
                                }
                            )

                            Animation:Play()

                        else
                            __newindex(
                                Camera,
                                "CFrame",
                                CFramenew(
                                    Camera.CFrame.Position,
                                    LockedPosition_Vector3 + Offset
                                )
                            )
                        end

                        __newindex(UserInputService, "MouseDeltaSensitivity", 0)
                    end

                    setrenderproperty(FOVCircle, "Color", FOVSettings.LockedColor)
                    setrenderproperty(Tracer, "Visible", false)
                end
            end
        end)
    )

    --// Input Began

    ServiceConnections.InputBeganConnection = Connect(
        __index(UserInputService, "InputBegan"),
        LPH_NO_VIRTUALIZE(function(Input)

            if Typing then
                return
            end

            local TriggerKey = Settings.TriggerKey
            local Toggle = Settings.Toggle

            if Input.UserInputType == Enum.UserInputType.Keyboard
                and Input.KeyCode == TriggerKey
                or Input.UserInputType == TriggerKey then

                if Toggle then
                    Running = not Running

                    if not Running then
                        CancelLock()
                    end

                else
                    Running = true
                end
            end
        end)
    )

    --// Input Ended

    ServiceConnections.InputEndedConnection = Connect(
        __index(UserInputService, "InputEnded"),
        LPH_NO_VIRTUALIZE(function(Input)

            if Typing then
                return
            end

            local TriggerKey = Settings.TriggerKey

            if Input.UserInputType == Enum.UserInputType.Keyboard
                and Input.KeyCode == TriggerKey
                or Input.UserInputType == TriggerKey then

                Running = false
                CancelLock()
            end
        end)
    )
end

--// Typing Check

ServiceConnections.TypingStartedConnection = Connect(
    __index(UserInputService, "TextBoxFocused"),
    function()
        Typing = true
    end
)

ServiceConnections.TypingEndedConnection = Connect(
    __index(UserInputService, "TextBoxFocusReleased"),
    function()
        Typing = false
    end
)

--// Interactive User Methods

repeat
    taskwait(0)
until Environment and Load

Environment.Exit = LPH_NO_VIRTUALIZE(function(self)
    assert(self, "EXUNYS_AIMBOT-V3.Exit: Missing parameter #1 \"self\" <table>.")

    for Index, _ in next, ServiceConnections do
        pcall(Disconnect, ServiceConnections[Index])
    end

    Load = nil
    ConvertVector = nil
    CancelLock = nil
    GetClosestPlayer = nil
    GetRainbowColor = nil
    FixUsername = nil

    self.FOVCircle:Remove()
    self.FOVCircleOutline:Remove()
    self.Tracer:Remove()

    getgenv().ExunysDeveloperAimbot = nil
    pcall(collectgarbage, "step", 200)
end)

Environment.Restart = LPH_NO_VIRTUALIZE(function()
    for Index, _ in next, ServiceConnections do
        pcall(Disconnect, ServiceConnections[Index])
    end

    Load()
end)

Environment.Blacklist = LPH_NO_VIRTUALIZE(function(self, Username)
    assert(self, "EXUNYS_AIMBOT-V3.Blacklist: Missing parameter #1 \"self\" <table>.")
    assert(Username, "EXUNYS_AIMBOT-V3.Blacklist: Missing parameter #2 \"Username\" <string>.")

    Username = FixUsername(Username)

    assert(Username, "EXUNYS_AIMBOT-V3.Blacklist: User " .. Username .. " couldn't be found.")

    self.Blacklisted[#self.Blacklisted + 1] = Username
end)

Environment.Whitelist = LPH_NO_VIRTUALIZE(function(self, Username)
    assert(self, "EXUNYS_AIMBOT-V3.Whitelist: Missing parameter #1 \"self\" <table>.")
    assert(Username, "EXUNYS_AIMBOT-V3.Whitelist: Missing parameter #2 \"Username\" <string>.")

    Username = FixUsername(Username)

    assert(Username, "EXUNYS_AIMBOT-V3.Whitelist: User " .. Username .. " couldn't be found.")

    local Index = tablefind(self.Blacklisted, Username)

    assert(Index, "EXUNYS_AIMBOT-V3.Whitelist: User " .. Username .. " is not blacklisted.")

    tableremove(self.Blacklisted, Index)
end)

Environment.GetClosestPlayer = LPH_NO_VIRTUALIZE(function()
    return GetClosestPlayer(true)
end)

Environment.Load = Load

return Environment
