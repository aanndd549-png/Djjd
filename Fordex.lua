local g = game
local pcall = pcall
local setmetatable = setmetatable
local Instance = Instance
local Color3 = Color3
local UDim2 = UDim2
local UDim = UDim
local Enum = Enum
local ipairs = ipairs
local task = task
local Vector3 = Vector3

-- Защита от моментального кика античитом игры
if hookmetamethod then
    pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(g, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if (method == "Kick" or method == "kick") and not checkcaller() then 
                return nil
            end
            return oldNamecall(self, ...)
        end))
    end)
end

-- Обход блокировок портов HttpGet
local function BypassLoadString(url)
    local sourceCode = nil
    local requestFunc = (request or syn and syn.request or http_request or http and http.request)
    
    if requestFunc then
        local success, response = pcall(function()
            return requestFunc({
                Url = url,
                Method = "GET",
                Headers = {
                    ["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                    ["Cache-Control"] = "no-cache"
                }
            })
        end)
        if success and response and response.StatusCode == 200 then
            sourceCode = response.Body
        end
    end
    
    if not sourceCode then
        local success
        task.spawn(function()
            success, sourceCode = pcall(function() return g:HttpGet(url) end)
        end)
        local timeout = 0
        while not success and timeout < 40 do
            task.wait(0.1)
            timeout = timeout + 1
        end
    end
    return sourceCode
end

-- Загрузка Orion Library вместо Rayfield
local orionSource = BypassLoadString('https://githubusercontent.com')
assert(orionSource, "Критическая ошибка: Сетевой обход заблокирован!")
local Orion = loadstring(orionSource)()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

_G.EspEnabled = false
_G.AutoFarmCoins = false
local EspHighlights = {}

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "RobloxCore_UI"
ScreenGui.Parent = game:GetService("CoreGui")
ScreenGui.ResetOnSpawn = false

local function GetTargetRole(roleName)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local hasKnife = p.Character:FindFirstChild("Knife") or (p:FindFirstChild("Backpack") and p.Backpack:FindFirstChild("Knife"))
            local hasGun = p.Character:FindFirstChild("Gun") or (p:FindFirstChild("Backpack") and p.Backpack:FindFirstChild("Gun"))
            
            if roleName == "Murderer" and hasKnife then return p.Character.HumanoidRootPart end
            if roleName == "Sheriff" and hasGun then return p.Character.HumanoidRootPart end
        end
    end
    return nil
end

local function ShootAtTargetPredicted(targetPart)
    if not targetPart or not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end
    
    local gun = LocalPlayer.Character:FindFirstChild("Gun") or (LocalPlayer:FindFirstChild("Backpack") and LocalPlayer.Backpack:FindFirstChild("Gun"))
    if gun then
        if gun.Parent == LocalPlayer.Backpack then
            LocalPlayer.Character:FindFirstChildOfClass("Humanoid"):EquipTool(gun)
        end
        
        local currentPos = targetPart.Position
        local velocity = targetPart.Velocity
        local distance = (currentPos - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
        
        local bulletSpeed = 260
        local timeToTarget = distance / bulletSpeed
        local predictedPosition = currentPos + (velocity * timeToTarget)
        
        local cam = Workspace.CurrentCamera
        if cam then cam.CFrame = CFrame.new(cam.CFrame.Position, predictedPosition) end
        
        task.wait(0.03)
        local r = gun:FindFirstChild("Shoot") or gun:FindFirstChild("KnifeLocal")
        if r and r:IsA("RemoteEvent") then r:FireServer(predictedPosition) end
    end
end

task.spawn(function()
    while true do
        task.wait(0.7)
        if _G.EspEnabled then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
                    local c = Color3.fromRGB(0, 255, 0)
                    if p.Character:FindFirstChild("Knife") or (p:FindFirstChild("Backpack") and p.Backpack:FindFirstChild("Knife")) then
                        c = Color3.fromRGB(255, 0, 0)
                    elseif p.Character:FindFirstChild("Gun") or (p:FindFirstChild("Backpack") and p.Backpack:FindFirstChild("Gun")) then
                        c = Color3.fromRGB(0, 0, 255)
                    end
                    if EspHighlights[p] then pcall(function() EspHighlights[p]:Destroy() end) end
                    local hl = Instance.new("Highlight")
                    hl.FillColor = c
                    hl.FillTransparency = 0.5
                    hl.OutlineTransparency = 0.3
                    hl.Adornee = p.Character
                    hl.Parent = p.Character
                    EspHighlights[p] = hl
                end
            end
        else
            if next(EspHighlights) ~= nil then
                for p, h in pairs(EspHighlights) do pcall(function() h:Destroy() end) end
                table.clear(EspHighlights)
            end
        end
    end
end)
local function ExecuteFling(targetPart)
    if not targetPart or not LocalPlayer.Character or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then return end
    
    local root = LocalPlayer.Character.HumanoidRootPart
    local oldCFrame = root.CFrame
    
    local bV = Instance.new("AngularVelocity")
    bV.MaxTorque = math.huge
    bV.AngularVelocity = Vector3.new(0, 99999, 0)
    bV.RelativeTo = Enum.ActuatorRelativeTo.Attachment0
    
    local att = Instance.new("Attachment", root)
    bV.Attachment0 = att
    bV.Parent = root
    
    local iterations = 0
    while iterations < 500 and targetPart and targetPart.Parent do
        root.CFrame = targetPart.CFrame * CFrame.new(0, 0, 0.4)
        task.wait(0.01)
        iterations = iterations + 1
    end
    
    bV:Destroy()
    att:Destroy()
    task.wait(0.05)
    root.CFrame = oldCFrame
end

local function CollectDroppedGun()
    local drop = Workspace:FindFirstChild("GunDrop") or Workspace:FindFirstChild("Luger")
    if drop and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local root = LocalPlayer.Character.HumanoidRootPart
        local originalCFrame = root.CFrame
        
        root.CFrame = drop.CFrame
        task.wait(0.35)
        root.CFrame = originalCFrame
    end
end
local function CreateMobileButton(text, color, pos, callback)
    local btn = Instance.new("TextButton", ScreenGui)
    btn.Size = UDim2.new(0, 55, 0, 55)
    btn.Position = pos
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 9
    btn.Font = Enum.Font.SourceSansBold
    btn.Visible = false
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 100)
    corner.Parent = btn
    
    local s = Instance.new("UIStroke", btn) s.Thickness = 2 s.Color = Color3.fromRGB(255, 255, 255)
    
    local drag, dragIn, start, startPos
    btn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true start = i.Position startPos = btn.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
        end
    end)
    btn.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then dragIn = i end end)
    game:GetService("UserInputService").InputChanged:Connect(function(i)
        if i == dragIn and drag then
            local d = i.Position - start
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    btn.MouseButton1Click:Connect(function() task.spawn(callback) end)
    return btn
end

local ShootBtn = CreateMobileButton("SHOOT", Color3.fromRGB(180, 40, 40), UDim2.new(0.85, 0, 0.45, 0), function()
    local target = GetTargetRole("Murderer")
    if target then ShootAtTargetPredicted(target) end
end)

local FlingMurdBtn = CreateMobileButton("FLING M", Color3.fromRGB(230, 100, 0), UDim2.new(0.85, 0, 0.55, 0), function()
    local target = GetTargetRole("Murderer")
    if target then ExecuteFling(target) end
end)

local FlingSherBtn = CreateMobileButton("FLING S", Color3.fromRGB(0, 100, 230), UDim2.new(0.85, 0, 0.65, 0), function()
    local target = GetTargetRole("Sheriff")
    if target then ExecuteFling(target) end
end)

local GunCollectBtn = CreateMobileButton("GET GUN", Color3.fromRGB(0, 180, 100), UDim2.new(0.85, 0, 0.35, 0), function()
    CollectDroppedGun()
end)

task.spawn(function()
    while true do
        task.wait(0.4)
        if _G.AutoFarmCoins and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            local container = Workspace:FindFirstChild("Normal") or Workspace:FindFirstChild("CoinContainer") or Workspace
            for _, obj in ipairs(container:GetDescendants()) do
                if _G.AutoFarmCoins and (obj.Name == "Coin_Sub" or obj.Name == "Coin") and obj:IsA("BasePart") then
                    LocalPlayer.Character.HumanoidRootPart.CFrame = obj.CFrame
                    task.wait(0.35)
                end
            end
        end
    end
end)
-- Создание главного окна Orion UI
local Window = Orion:MakeWindow({
    Name = "Kraken:Script", 
    HidePremium = false, 
    SaveConfig = false, 
    IntroText = "Kraken Loading..."
})

-- Создание вкладки Main
local MainTab = Window:MakeTab({
    Name = "Main",
    Icon = "rbxassetid://4483362458",
    PremiumOnly = false
})

MainTab:AddToggle({
    Name = "Включить ESP (Роли)",
    Default = false,
    Callback = function(Value)
        _G.EspEnabled = Value
    end    
})

MainTab:AddToggle({
    Name = "Кнопка авто-выстрела (Упреждение)",
    Default = false,
    Callback = function(Value)
        ShootBtn.Visible = Value
    end    
})

MainTab:AddToggle({
    Name = "Активировать Fling Панель (5 сек)",
    Default = false,
    Callback = function(Value)
        FlingMurdBtn.Visible = Value
        FlingSherBtn.Visible = Value
    end    
})

MainTab:AddToggle({
    Name = "Кнопка авто-сбора пистолета",
    Default = false,
    Callback = function(Value)
        GunCollectBtn.Visible = Value
    end    
})

MainTab:AddToggle({
    Name = "Авто-сбор монет (Farm)",
    Default = false,
    Callback = function(Value)
        _G.AutoFarmCoins = Value
    end    
})

Orion:Init() -- Инициализация интерфейса Orion
