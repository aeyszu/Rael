-- ============================================================
-- RAELHUB | CHICKEN FARM (FILTERED EGG MAGNET - NO GAMEPASS PAD)
-- PlaceId: 137233438285284 | Made by Aeyszu
-- ============================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- 1. KONFIGURASI STATE
-- ============================================================
getgenv().RaelHub = {
    AutoCollectEgg = false,
    EggMagnet = true,
    CoopPatrol = false,
    AutoDepositAndCash = false,
    AutoBuyChicken = false,
    BuyChickenAmount = 5,
    AutoMergeChicken = false,
    AutoUpgradeProcess = false,
    BlockRobuxPrompts = true,
    WalkSpeedSpoof = true,
    AntiKick = true,
    AntiAFK = true,
    WalkSpeed = 50,
    CustomDepositCFrame = nil,
    CustomCashCFrame = nil
}

-- ============================================================
-- 2. PAPER NETWORK & COLLECTABLE CLIENT RESOLVER
-- ============================================================
local PaperFolder = ReplicatedStorage:WaitForChild("Paper")
local PaperRemotes = PaperFolder:WaitForChild("Remotes")
local RawEvent = PaperRemotes:WaitForChild("__remoteevent")
local RawFunc = PaperRemotes:WaitForChild("__remotefunction")

local PaperNet, CollectableMod = nil, nil
pcall(function() PaperNet = require(PaperFolder.Client.Network) end)
pcall(function() CollectableMod = require(PaperFolder.Client.CollectableClient) end)

local DetectedEventFn, DetectedFuncFn = nil, nil
if type(PaperNet) == "table" then
    for k, v in pairs(PaperNet) do
        if type(v) == "function" then
            local kl = tostring(k):lower()
            if kl:find("fire") or kl:find("send") or kl:find("event") or kl:find("emit") then
                DetectedEventFn = k
            elseif kl:find("invoke") or kl:find("call") or kl:find("func") or kl:find("request") then
                DetectedFuncFn = k
            end
        end
    end
end

local function FireGameEvent(eventName, ...)
    local args = { ... }
    if type(PaperNet) == "table" and DetectedEventFn then
        if pcall(function() PaperNet[DetectedEventFn](PaperNet, eventName, unpack(args)) end) then return end
        if pcall(function() PaperNet[DetectedEventFn](eventName, unpack(args)) end) then return end
    end
    pcall(function() RawEvent:FireServer(eventName, unpack(args)) end)
end

local function InvokeGameFunc(funcName, ...)
    local args = { ... }
    if type(PaperNet) == "table" and DetectedFuncFn then
        local ok, res = pcall(function() return PaperNet[DetectedFuncFn](PaperNet, funcName, unpack(args)) end)
        if ok then return res end
        local ok2, res2 = pcall(function() return PaperNet[DetectedFuncFn](funcName, unpack(args)) end)
        if ok2 then return res2 end
    end
    local _, rawRes = pcall(function() return RawFunc:InvokeServer(funcName, unpack(args)) end)
    return rawRes
end

-- ============================================================
-- 3. DETEKSI PLOT & PAD (DEPOSIT / CASH)
-- ============================================================
local function GetMyPlot()
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end

    for _, plot in ipairs(plots:GetChildren()) do
        local ownerAttr = tostring(plot:GetAttribute("Owner") or plot:GetAttribute("UserId") or "")
        if ownerAttr == LocalPlayer.Name or ownerAttr == LocalPlayer.DisplayName or ownerAttr == tostring(LocalPlayer.UserId) then
            return plot
        end
        for _, desc in ipairs(plot:GetDescendants()) do
            if desc:IsA("StringValue") and (desc.Value == LocalPlayer.Name or desc.Value == tostring(LocalPlayer.UserId)) then
                return plot
            elseif desc:IsA("TextLabel") and (desc.Text:find(LocalPlayer.Name) or desc.Text:find(LocalPlayer.DisplayName)) then
                return plot
            end
        end
    end

    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        local nearest, bestDist = nil, math.huge
        for _, plot in ipairs(plots:GetChildren()) do
            local dist = (hrp.Position - plot:GetPivot().Position).Magnitude
            if dist < bestDist then
                bestDist = dist
                nearest = plot
            end
        end
        return nearest
    end
    return nil
end

local function FindPadPart(plot, keyword)
    if not plot then return nil end
    local kw = keyword:lower()

    for _, desc in ipairs(plot:GetDescendants()) do
        if desc:IsA("TextLabel") and desc.Text:lower():find(kw) then
            local gui = desc:FindFirstAncestorWhichIsA("BillboardGui") or desc:FindFirstAncestorWhichIsA("SurfaceGui")
            if gui then
                local target = gui.Adornee or gui.Parent
                if target then
                    if target:IsA("BasePart") then return target
                    elseif target:IsA("Model") then return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true) end
                end
            end
        end
    end

    for _, desc in ipairs(plot:GetDescendants()) do
        local n = desc.Name:lower()
        if n:find(kw) and not (n:find("robux") or n:find("pass") or n:find("x2")) then
            if desc:IsA("BasePart") then return desc
            elseif desc:IsA("Model") then return desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart", true) end
        end
    end
    return nil
end

-- ============================================================
-- 4. FILTER TELUR ASLI (BLOKIR PAD GAMEPASS / ANCHORED MAP PARTS)
-- ============================================================
local function IsValidDroppedEggPart(part, idNum)
    if not part or not part:IsA("BasePart") or not part.Parent then return false end

    -- 1. Jangan pernah tarik part map/pad yang berukuran besar atau punya BillboardGui Gamepass
    if part.Size.Magnitude > 14 then return false end
    if part:FindFirstChildWhichIsA("BillboardGui") or part:FindFirstChildWhichIsA("SurfaceGui") then
        return false
    end
    if part.Parent:FindFirstChildWhichIsA("BillboardGui") or part.Parent:FindFirstChildWhichIsA("SurfaceGui") then
        return false
    end

    -- 2. Blokir nama-nama pad/tombol/gamepass di plot
    local fullL = part:GetFullName():lower()
    if fullL:find("pad") or fullL:find("button") or fullL:find("gamepass") or fullL:find("robux") or fullL:find("x2") or fullL:find("shop") or fullL:find("upgrade") or fullL:find("deposit") or fullL:find("collect") then
        return false
    end

    -- 3. Telur valid: punya ID numerik ATAU berada di folder telur/VFX
    local inEggFolder = fullL:find("eggs") or fullL:find("paper_vfx") or fullL:find("collectable")
    if idNum or inEggFolder then
        return true
    end

    return false
end

local function GetLiveCollectableEggs()
    local activeEggs = {}

    -- A. Baca langsung dari tabel/upvalue CollectableClient
    local getupvals = debug.getupvalues or getupvalues
    if type(CollectableMod) == "table" and getupvals then
        for _, fn in pairs(CollectableMod) do
            if type(fn) == "function" then
                pcall(function()
                    for _, upval in pairs(getupvals(fn)) do
                        if type(upval) == "table" then
                            for k, entry in pairs(upval) do
                                local idNum = tonumber(k) or (type(entry) == "table" and tonumber(entry.Id or entry.id or entry.Index))
                                if idNum and idNum >= 1 then
                                    local pos, part = nil, nil
                                    if typeof(entry) == "Instance" then
                                        part = entry:IsA("BasePart") and entry or entry:FindFirstChildWhichIsA("BasePart", true)
                                        pos = part and part.Position
                                    elseif type(entry) == "table" then
                                        pos = entry.Position or entry.Pos or (entry.CFrame and entry.CFrame.Position)
                                        local inst = entry.Model or entry.Part or entry.Instance or entry.Object
                                        if typeof(inst) == "Instance" then
                                            part = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
                                            pos = pos or (part and part.Position)
                                        end
                                    end
                                    if not part or IsValidDroppedEggPart(part, idNum) then
                                        table.insert(activeEggs, { id = idNum, pos = pos, part = part })
                                    end
                                end
                            end
                        end
                    end
                end)
            end
        end
    end

    -- B. Pindai folder telur khusus di Workspace (TANPA memindai seluruh bangunan plot)
    for _, folderName in ipairs({ "Eggs", "PAPER_VFX_OBJS", "Collectables", "Drops" }) do
        local container = workspace:FindFirstChild(folderName)
        if container then
            for _, obj in ipairs(container:GetDescendants()) do
                local numId = tonumber(obj.Name) or tonumber(obj:GetAttribute("Id")) or tonumber(obj:GetAttribute("EggId"))
                local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)))
                if part and IsValidDroppedEggPart(part, numId) then
                    table.insert(activeEggs, {
                        id = numId,
                        pos = part.Position,
                        part = part
                    })
                end
            end
        end
    end

    return activeEggs
end

-- ============================================================
-- 5. HOOK BYPASS & ANTI-ROBUX PROMPT
-- ============================================================
if hookmetamethod and getrawmetatable and setreadonly and newcclosure and checkcaller then
    pcall(function()
        local mt = getrawmetatable(game)
        local oldIndex = mt.__index
        local oldNamecall = mt.__namecall
        setreadonly(mt, false)

        mt.__index = newcclosure(function(self, key)
            if not checkcaller() and getgenv().RaelHub.WalkSpeedSpoof and self:IsA("Humanoid") then
                if key == "WalkSpeed" then return 16
                elseif key == "JumpPower" then return 50 end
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
-- 6. RAYFIELD UI LIBRARY
-- ============================================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "RAELHUB  |  Chicken Farm",
    LoadingTitle = "RAELHUB",
    LoadingSubtitle = "Made by Aeyszu",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "RaelHub",
        FileName = "ChickenFarm_V4"
    },
    Discord = { Enabled = false },
    KeySystem = false
})

-- TAB 1: FARMING
local FarmTab = Window:CreateTab("Farming", 4483362458)

FarmTab:CreateSection("Egg Collection (Safe Filter - No Gamepass Pad)")

FarmTab:CreateToggle({
    Name = "Auto Collect Eggs (Live Memory + Magnet)",
    CurrentValue = false,
    Flag = "AutoCollectEgg",
    Callback = function(Value)
        getgenv().RaelHub.AutoCollectEgg = Value
    end
})

FarmTab:CreateToggle({
    Name = "Pull Dropped Eggs Only (Filtered Magnet)",
    CurrentValue = true,
    Flag = "EggMagnet",
    Callback = function(Value)
        getgenv().RaelHub.EggMagnet = Value
    end
})

FarmTab:CreateToggle({
    Name = "Auto Patrol Coop (Sapu Area Kandang)",
    CurrentValue = false,
    Flag = "CoopPatrol",
    Callback = function(Value)
        getgenv().RaelHub.CoopPatrol = Value
    end
})

FarmTab:CreateSection("Deposit & Cash")

FarmTab:CreateToggle({
    Name = "Auto Deposit Eggs & Collect Cash",
    CurrentValue = false,
    Flag = "AutoDepositAndCash",
    Callback = function(Value)
        getgenv().RaelHub.AutoDepositAndCash = Value
    end
})

FarmTab:CreateButton({
    Name = "Lock Current Pos = Deposit Pad",
    Callback = function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            getgenv().RaelHub.CustomDepositCFrame = hrp.CFrame
            Rayfield:Notify({ Title = "Deposit Pad Locked", Content = "Koordinat Deposit disimpan!", Duration = 3 })
        end
    end
})

FarmTab:CreateButton({
    Name = "Lock Current Pos = Collect Cash Pad",
    Callback = function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            getgenv().RaelHub.CustomCashCFrame = hrp.CFrame
            Rayfield:Notify({ Title = "Cash Pad Locked", Content = "Koordinat Collect Cash disimpan!", Duration = 3 })
        end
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
    Name = "Buy Chickens Mode",
    Options = { "1 (Single Buy)", "5 (Bulk Buy x5)" },
    CurrentOption = { "5 (Bulk Buy x5)" },
    MultipleOptions = false,
    Flag = "BuyChickenMode",
    Callback = function(Option)
        local chosen = type(Option) == "table" and Option[1] or Option
        getgenv().RaelHub.BuyChickenAmount = chosen:find("5") and 5 or 1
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
    Name = "Block Robux Popups",
    CurrentValue = true,
    Flag = "BlockRobuxPrompts",
    Callback = function(Value)
        getgenv().RaelHub.BlockRobuxPrompts = Value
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

-- TAB 3: UI
local MiscTab = Window:CreateTab("UI", 4483362458)

MiscTab:CreateButton({
    Name = "Destroy Rayfield UI",
    Callback = function()
        Rayfield:Destroy()
    end
})

-- ============================================================
-- 7. AUTOMATION LOOPS
-- ============================================================

-- Loop 1: Auto Collect Eggs (Filtered Magnet + Live Memory ID)
task.spawn(function()
    while task.wait(0.25) do
        if getgenv().RaelHub.AutoCollectEgg then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end

            local liveEggs = GetLiveCollectableEggs()
            for _, egg in ipairs(liveEggs) do
                if not getgenv().RaelHub.AutoCollectEgg then break end

                if getgenv().RaelHub.EggMagnet and egg.part and IsValidDroppedEggPart(egg.part, egg.id) then
                    pcall(function()
                        egg.part.CanCollide = false
                        egg.part.CFrame = hrp.CFrame
                        if firetouchinterest then
                            firetouchinterest(hrp, egg.part, 0)
                            firetouchinterest(hrp, egg.part, 1)
                        end
                    end)
                end

                if egg.id then
                    FireGameEvent("Collect Egg", egg.id)
                end
            end
        end
    end
end)

-- Loop 2: Auto Patrol Coop
task.spawn(function()
    local gridIndex = 0
    while task.wait(0.35) do
        if getgenv().RaelHub.CoopPatrol then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local myPlot = GetMyPlot()
            if hrp and myPlot then
                local center = myPlot:GetPivot().Position
                local gx = (gridIndex % 4) - 1.5
                local gz = (math.floor(gridIndex / 4) % 4) - 1.5
                gridIndex = gridIndex + 1

                hrp.CFrame = CFrame.new(center + Vector3.new(gx * 10, 3, gz * 10))
            end
        end
    end
end)

-- Loop 3: Auto Deposit Eggs & Collect Cash
task.spawn(function()
    while task.wait(1.2) do
        if getgenv().RaelHub.AutoDepositAndCash then
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local myPlot = GetMyPlot()
            local depPart = FindPadPart(myPlot, "deposit")
            local cashPart = FindPadPart(myPlot, "cash") or FindPadPart(myPlot, "collect")

            local targetDepCF = getgenv().RaelHub.CustomDepositCFrame or (depPart and depPart.CFrame * CFrame.new(0, 3, 0))
            if hrp and targetDepCF then
                if (hrp.Position - targetDepCF.Position).Magnitude > 6 then
                    hrp.CFrame = targetDepCF
                    task.wait(0.15)
                end
                if depPart and firetouchinterest then
                    pcall(function()
                        firetouchinterest(hrp, depPart, 0)
                        firetouchinterest(hrp, depPart, 1)
                    end)
                end
            end
            task.spawn(function() InvokeGameFunc("Deposit Eggs") end)

            task.wait(0.25)

            local targetCashCF = getgenv().RaelHub.CustomCashCFrame or (cashPart and cashPart.CFrame * CFrame.new(0, 3, 0))
            if hrp and targetCashCF then
                if (hrp.Position - targetCashCF.Position).Magnitude > 6 then
                    hrp.CFrame = targetCashCF
                    task.wait(0.15)
                end
                if cashPart and firetouchinterest then
                    pcall(function()
                        firetouchinterest(hrp, cashPart, 0)
                        firetouchinterest(hrp, cashPart, 1)
                    end)
                end
            end
            task.spawn(function() InvokeGameFunc("Collect Cash") end)
        end
    end
end)

-- Loop 4: Auto Buy & Merge Chickens
task.spawn(function()
    while task.wait(0.9) do
        if getgenv().RaelHub.AutoBuyChicken then
            task.spawn(function()
                InvokeGameFunc("Buy Chickens", getgenv().RaelHub.BuyChickenAmount)
            end)
        end
        if getgenv().RaelHub.AutoMergeChicken then
            task.spawn(function()
                InvokeGameFunc("Merge Chickens")
            end)
        end
    end
end)

-- Loop 5: Auto Upgrade Process
task.spawn(function()
    while task.wait(2.5) do
        if getgenv().RaelHub.AutoUpgradeProcess then
            task.spawn(function()
                InvokeGameFunc("Upgrade Process Level")
            end)
        end
    end
end)

-- Anti-AFK & WalkSpeed Loop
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
