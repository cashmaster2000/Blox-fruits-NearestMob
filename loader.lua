-- Blox Fruits | Auto Farm Nearest (alive mob finder, 150 stud radius)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local player = Players.LocalPlayer

local RADIUS = 150      -- mob search radius (studs)
local HEIGHT = 15       -- hover height above mob (studs)
local ATTACK_DELAY = 0  -- 0 = as fast as possible

getgenv().AutoFarmNearest = true

-- Fast attack remotes (these change with game updates)
local RegisterAttack, RegisterHit
pcall(function()
    local Net = ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("Net", 5)
    RegisterAttack = Net:FindFirstChild("RE/RegisterAttack")
    RegisterHit = Net:FindFirstChild("RE/RegisterHit")
end)

local function getRoot(model)
    return model and model:FindFirstChild("HumanoidRootPart")
end

local function isAlive(mob)
    local hum = mob:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0 and getRoot(mob)
end

-- Alive mob finder: closest alive mob within RADIUS
local function findNearestMob()
    local char = player.Character
    local myRoot = getRoot(char)
    local enemies = workspace:FindFirstChild("Enemies")
    if not (myRoot and enemies) then return nil end

    local closest, closestDist = nil, RADIUS
    for _, mob in ipairs(enemies:GetChildren()) do
        if isAlive(mob) then
            local d = (getRoot(mob).Position - myRoot.Position).Magnitude
            if d <= closestDist then
                closest, closestDist = mob, d
            end
        end
    end
    return closest
end

local function equipMelee()
    local char = player.Character
    if not char then return end
    if char:FindFirstChildOfClass("Tool") then return end
    for _, tool in ipairs(player.Backpack:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == "Melee" then
            char.Humanoid:EquipTool(tool)
            return
        end
    end
    local any = player.Backpack:FindFirstChildOfClass("Tool")
    if any then char.Humanoid:EquipTool(any) end
end

local function attack(mob)
    local hrp = getRoot(mob)
    if not hrp then return end
    -- remote-based fast attack
    pcall(function()
        if RegisterAttack and RegisterHit then
            RegisterAttack:FireServer(0)
            RegisterHit:FireServer(mob:FindFirstChild("Head") or hrp, {{mob, hrp}})
        end
    end)
    -- fallback click
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:Button1Down(Vector2.new(1280, 672))
        VirtualUser:Button1Up(Vector2.new(1280, 672))
    end)
end

-- Hover loop: stay ~15 studs above the locked target, facing it
local target
RunService.Heartbeat:Connect(function()
    if not getgenv().AutoFarmNearest then return end
    local char = player.Character
    local myRoot = getRoot(char)
    if not myRoot then return end

    if not (target and target.Parent and isAlive(target)) then
        target = findNearestMob()
    end
    if target then
        local tRoot = getRoot(target)
        local pos = tRoot.Position + Vector3.new(0, HEIGHT, 0)
        myRoot.CFrame = CFrame.new(pos, tRoot.Position)
        myRoot.AssemblyLinearVelocity = Vector3.zero
    end
end)

-- Attack loop
task.spawn(function()
    while true do
        if getgenv().AutoFarmNearest and target and isAlive(target) then
            equipMelee()
            attack(target)
        end
        if ATTACK_DELAY > 0 then task.wait(ATTACK_DELAY) else RunService.Heartbeat:Wait() end
    end
end)

-- Small on-screen toggle button (works on mobile)
local gui = Instance.new("ScreenGui")
gui.Name = "AutoFarmToggle"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 130, 0, 40)
btn.Position = UDim2.new(0, 10, 0.4, 0)
btn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
btn.TextColor3 = Color3.fromRGB(0, 255, 120)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 14
btn.Text = "AutoFarm: ON"
btn.Parent = gui
Instance.new("UICorner", btn)

btn.MouseButton1Click:Connect(function()
    getgenv().AutoFarmNearest = not getgenv().AutoFarmNearest
    btn.Text = "AutoFarm: " .. (getgenv().AutoFarmNearest and "ON" or "OFF")
    btn.TextColor3 = getgenv().AutoFarmNearest and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 70, 70)
    if not getgenv().AutoFarmNearest then target = nil end
end)
