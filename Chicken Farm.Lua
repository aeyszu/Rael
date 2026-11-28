-- ============================================================
-- RAELHUB | CHICKEN FARM
-- PlaceId: 137233438285284 | Made by Rael Community
-- ============================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- 1. CONFIGURATION STATE
-- ============================================================
getgenv().RaelHub = {
    EggMagnet = false,
    MagnetRadius = 90,
    AutoDepositEggs = false,
    AutoCollectCash = false,
    AutoBuyChicken = false,
    BuyChickenQty = 25,
    AutoMergeChicken = false,
    AutoUpgradeProcess = false,
    BlockRobuxPrompts = true,
    WalkSpeedSpoof = true,
    WalkSpeed = 50,
    AntiKick = true,
    AntiAFK = true
}

-- ============================================================
-- 2. DIRECT REMOTES
-- ============================================================
local PaperRemotes = ReplicatedStorage:WaitForChild("Paper"):WaitForChild("Remotes")
local RemoteEvent = PaperRemotes:WaitForChild("__remoteevent")
local RemoteFunction = PaperRemotes:WaitForChild("__remotefunction")

local function DirectInvoke(action, ...)
    local args = { ... }
    local ok, res = pcall(function()
        return RemoteFunction:InvokeServer(action, unpack(args))
    end)
    return ok and res or nil
end

-- ============================================================
-- 3. DROPPED EGG FILTER (MAGNET)
-- ============================================================
local function IsDroppedEggOnly(part, hrp)
    if not part or not part:IsA("BasePart") or not part.Parent then return false end
    if part.Anchored or part.Size.Magnitude > 8 then return false end
    if (part.Position - hrp.Position).Magnitude > (getgenv().RaelHub.MagnetRadius or 90) then return false end

    if part:FindFirstChildWhichIsA("BillboardGui") or part:FindFirstChildWhichIsA("SurfaceGui") then return false end
    if part.Parent and (part.Parent:FindFirstChildWhichIsA("BillboardGui") or part.Parent:FindFirstChildWhichIsA("SurfaceGui")) then return false end

    local fullPath = part:GetFullName():lower()
    if fullPath:find("robux") or fullPath:find("gamepass") or fullPath:find("x2") or fullPath:find("pad") or fullPath:find("button") then
        return false
    end

    local objName = part.Name:lower()
    local parentName = part.Parent and part.Parent.Name:lower() or ""
    local hasNumericId = tonumber(part.Name) ~= nil or (part.Parent and tonumber(part.Parent.Name) ~= nil)
    local hasEggAttr = part:GetAttribute("Id") ~= nil or part:GetAttribute("EggId") ~= nil or (part.Parent and (part.Parent:GetAttribute("Id") ~= nil or part.Parent:GetAttribute("EggId") ~= nil))
    local isEggNamed = objName:find("egg") or parentName:find("egg") or fullPath:find("paper_vfx") or fullPath:find("collectable") or objName:find("lucky")

    return hasNumericId or hasEggAttr or isEggNamed
end

-- ============================================================
-- 4. METATABLE HOOK (ANTI-ROBUX POPUP & SPOOF)
-- ============================================================
if hookmetamethod and getrawmetatable and setreadonly and newcclosure and checkcaller then
    pcall(function()
        local mt = getrawmetatable(game)
        local oldIndex = mt.__index
        local oldNamecall = mt.__namecall
        setreadonly(mt, false)

        mt.__index = newcclosure(function(self, key)
            if not checkcaller() and getgenv().RaelHub.WalkSpeedSpoof and self:IsA("Humanoid") then
                if key == "WalkSpeed" then return 16 end
                if key == "JumpPower" then return 50 end
            end
            return oldIndex(self, key)
        end)

        mt.__namecall = newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if not checkcaller() then
                if self == LocalPlayer and (method == "Kick" or method == "kick") and getgenv().RaelHub.AntiKick then
                    return nil
                end
                if self == MarketplaceService and getgenv().RaelHub.BlockRobuxPrompts and method:find("Prompt") then
                    return nil
                end
            end
            return oldNamecall(self, ...)
        end)

        setreadonly(mt, true)
    end)
end

-- ============================================================
-- 5. RAYFIELD UI SETUP
-- ============================================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "RAELHUB  |  Chicken Farm",
    LoadingTitle = "RAELHUB",
    LoadingSubtitle = "Made by Rael Community",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "RaelHub",
        FileName = "ChickenFarm_Direct"
    },
    Discord = { Enabled = false },
    KeySystem = false
})

-- TAB 1: FARMING
local FarmTab = Window:CreateTab("Farming", 4483362458)

FarmTab:CreateSection("Egg Magnet")

FarmTab:CreateToggle({
    Name = "Egg Magnet (Pull Eggs to Character)",
    CurrentValue = false,
    Flag = "EggMagnet",
    Callback = function(Value)
        getgenv().RaelHub.EggMagnet = Value
    end
})

FarmTab:CreateSlider({
    Name = "Magnet Radius",
    Range = { 30, 150 },
    Increment = 5,
    Suffix = "Studs",
    CurrentValue = 90,
    Flag = "MagnetRadius",
    Callback = function(Value)
        getgenv().RaelHub.MagnetRadius = Value
    end
})

FarmTab:CreateSection("Deposit & Cash (No Teleport)")

FarmTab:CreateToggle({
    Name = "Auto Deposit Eggs",
    CurrentValue = false,
    Flag = "AutoDepositEggs",
    Callback = function(Value)
        getgenv().RaelHub.AutoDepositEggs = Value
    end
})

FarmTab:CreateToggle({
    Name = "Auto Collect Cash",
    CurrentValue = false,
    Flag = "AutoCollectCash",
    Callback = function(Value)
        getgenv().RaelHub.AutoCollectCash = Value
    end
})

FarmTab:CreateSection("Chickens & Upgrades")

FarmTab:CreateToggle({
    Name = "Auto Buy Chickens",
    CurrentValue = false,
    Flag = "AutoBuyChicken",
    Callback = function(Value)
        getgenv().RaelHub.AutoBuyChicken = Value
    end
})

FarmTab:CreateDropdown({
    Name = "Buy Chickens Quantity",
    Options = { "1 (x1)", "5 (x5)", "25 (x25)", "100 (x100)" },
    CurrentOption = { "25 (x25)" },
    MultipleOptions = false,
    Flag = "BuyChickenQty",
    Callback = function(Option)
        local chosen = type(Option) == "table" and Option[1] or Option
        if chosen:find("100") then
            getgenv().RaelHub.BuyChickenQty = 100
        elseif chosen:find("25") then
            getgenv().RaelHub.BuyChickenQty = 25
        elseif chosen:find("5") then
            getgenv().RaelHub.BuyChickenQty = 5
        else
            getgenv().RaelHub.BuyChickenQty = 1
        end
    end
})

FarmTab:CreateToggle({
    Name = "Auto Merge Chickens",
    CurrentValue = false,
    Flag = "AutoMergeChicken",
    Callback = function(Value)
        getgenv().RaelHub.AutoMergeChicken = Value
    end
})

FarmTab:CreateToggle({
    Name = "Auto Upgrade Process Level",
    CurrentValue = false,
    Flag = "AutoUpgradeProcess",
    Callback = function(Value)
        getgenv().RaelHub.AutoUpgradeProcess = Value
    end
})

-- TAB 2: PLAYER & GUARD
local PlayerTab = Window:CreateTab("Player & Guard", 4483362458)

PlayerTab:CreateToggle({
    Name = "Block Robux Purchase Popups",
    CurrentValue = true,
    Flag = "BlockRobuxPrompts",
    Callback = function(Value)
        getgenv().RaelHub.BlockRobuxPrompts = Value
    end
})

PlayerTab:CreateToggle({
    Name = "WalkSpeed Spoof",
    CurrentValue = true,
    Flag = "WalkSpeedSpoof",
    Callback = function(Value)
        getgenv().RaelHub.WalkSpeedSpoof = Value
    end
})

PlayerTab:CreateSlider({
    Name = "WalkSpeed",
    Range = { 16, 200 },
    Increment = 1,
    Suffix = "WS",
    CurrentValue = 50,
    Flag = "WalkSpeed",
    Callback = function(Value)
        getgenv().RaelHub.WalkSpeed = Value
    end
})

PlayerTab:CreateToggle({
    Name = "Anti-Kick Protection",
    CurrentValue = true,
    Flag = "AntiKick",
    Callback = function(Value)
        getgenv().RaelHub.AntiKick = Value
    end
})

PlayerTab:CreateToggle({
    Name = "Anti-AFK Bypass",
    CurrentValue = true,
    Flag = "AntiAFK",
    Callback = function(Value)
        getgenv().RaelHub.AntiAFK = Value
    end
})

PlayerTab:CreateButton({
    Name = "Destroy UI",
    Callback = function()
        Rayfield:Destroy()
    end
})

-- ============================================================
-- 6. EXECUTION LOOPS (DIRECT INVOKE - NON-BLOCKING)
-- ============================================================

-- Loop 1: Egg Magnet
task.spawn(function()
    while task.wait(0.15) do
        if getgenv().RaelHub.EggMagnet then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end

            local scanRoots = {
                workspace:FindFirstChild("PAPER_VFX_OBJS"),
                workspace:FindFirstChild("Eggs"),
                workspace:FindFirstChild("Collectables"),
                workspace:FindFirstChild("Drops"),
                workspace
            }

            local checked = {}
            for _, root in ipairs(scanRoots) do
                if root and not checked[root] then
                    checked[root] = true
                    local list = (root == workspace) and workspace:GetChildren() or root:GetDescendants()
                    for _, obj in ipairs(list) do
                        local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)))
                        if part and IsDroppedEggOnly(part, hrp) then
                            pcall(function()
                                part.CanCollide = false
                                part.Velocity = Vector3.zero
                                part.CFrame = hrp.CFrame
                                if firetouchinterest then
                                    firetouchinterest(hrp, part, 0)
                                    firetouchinterest(hrp, part, 1)
                                end
                            end)
                        end
                    end
                end
            end
        end
    end
end)

-- Loop 2: Auto Deposit Eggs
task.spawn(function()
    while task.wait(0.6) do
        if getgenv().RaelHub.AutoDepositEggs then
            task.spawn(function()
                DirectInvoke("Deposit Eggs")
            end)
        end
    end
end)

-- Loop 3: Auto Collect Cash
task.spawn(function()
    while task.wait(0.6) do
        if getgenv().RaelHub.AutoCollectCash then
            task.spawn(function()
                DirectInvoke("Collect Cash")
            end)
        end
    end
end)

-- Loop 4: Auto Buy Chickens (1 / 5 / 25 / 100)
task.spawn(function()
    while task.wait(0.7) do
        if getgenv().RaelHub.AutoBuyChicken then
            task.spawn(function()
                DirectInvoke("Buy Chickens", tonumber(getgenv().RaelHub.BuyChickenQty) or 25)
            end)
        end
    end
end)

-- Loop 5: Auto Merge Chickens
task.spawn(function()
    while task.wait(0.8) do
        if getgenv().RaelHub.AutoMergeChicken then
            task.spawn(function()
                DirectInvoke("Merge Chickens")
            end)
        end
    end
end)

-- Loop 6: Auto Upgrade Process Level
task.spawn(function()
    while task.wait(1.2) do
        if getgenv().RaelHub.AutoUpgradeProcess then
            task.spawn(function()
                DirectInvoke("Upgrade Process Level")
            end)
        end
    end
end)

-- Anti-AFK & WalkSpeed
LocalPlayer.Idled:Connect(function()
    if getgenv().RaelHub.AntiAFK then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

task.spawn(function()
    while task.wait(0.8) do
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            local target = getgenv().RaelHub.WalkSpeedSpoof and getgenv().RaelHub.WalkSpeed or 16
            if hum.WalkSpeed ~= target then
                hum.WalkSpeed = target
            end
        end
    end
end)

Rayfield:LoadConfiguration()
