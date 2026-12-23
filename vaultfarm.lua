-- ts the settings boi
-- idc if u have src dork ts vibecoded
--   getgenv().Csync = true
--   getgenv().RedeemCodes = true
--   getgenv().Status = true
--   getgenv().Serverhop = true
--   getgenv().DisableRendering = true
--   getgenv().FPSCap = 30
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/quelevient/distortline/refs/heads/main/vaultfarm.lua"))()

local Csync = getgenv().Csync == true
local RedeemCodes = getgenv().RedeemCodes == true
local StatusOn = getgenv().Status ~= false
local ServerhopOn = getgenv().Serverhop ~= false
local DisableRendering = getgenv().DisableRendering == true
local FPSCap = tonumber(getgenv().FPSCap) or 0
local SCRIPT_URL = "https://raw.githubusercontent.com/quelevient/distortline/refs/heads/main/vaultfarm.lua"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local MainEvent = ReplicatedStorage:WaitForChild("MainEvent", 10)

local CONFIG = {
    grenadeName = "[Grenade]",
    grenadeCount = 1,
    entryPos = Vector3.new(-626.30, -20.59, -285.48),
    insidePos = Vector3.new(-657.36, -31.06, -286.84),
    cashRadius = 40,
    vaultDoors = {
        Vector3.new(-670.94, -27.30, -268.13),
        Vector3.new(-642.74, -27.38, -268.13),
        Vector3.new(-671.47, -27.30, -302.75),
        Vector3.new(-643.27, -27.36, -302.75),
    },
}

local GUN_ALIASES = {
    ["lmg"] = { tool = "[LMG]", ammo = "LMG Ammo" },
    ["drum-shotgun"] = { tool = "[Drum-ShotGun]", ammo = "Drum-ShotGun Ammo" },
    ["drum shotgun"] = { tool = "[Drum-ShotGun]", ammo = "Drum-ShotGun Ammo" },
    ["double-barrel"] = { tool = "[Double-Barrel SG]", ammo = "Double-Barrel SG Ammo" },
    ["double-barrel sg"] = { tool = "[Double-Barrel SG]", ammo = "Double-Barrel SG Ammo" },
    ["shotgun"] = { tool = "[ShotGun]", ammo = "ShotGun Ammo" },
    ["rifle"] = { tool = "[Rifle]", ammo = "Rifle Ammo" },
}
local GUN = GUN_ALIASES[tostring(getgenv().Gun or "LMG"):lower()] or GUN_ALIASES["lmg"]
----------------------------------------------------------------
-- status indicator
----------------------------------------------------------------
local statusGui = Instance.new("ScreenGui")
statusGui.Name = "VaultFarmStatus"
statusGui.ResetOnSpawn = false
statusGui.IgnoreGuiInset = true
statusGui.DisplayOrder = 100000
statusGui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local statusLabel = Instance.new("TextLabel")
statusLabel.AnchorPoint = Vector2.new(0.5, 0.5)
statusLabel.Position = UDim2.fromScale(0.5, 0.56)
statusLabel.Size = UDim2.fromOffset(420, 16)
statusLabel.BackgroundTransparency = 1
statusLabel.BorderSizePixel = 0
statusLabel.Text = "vault: loading in..."
statusLabel.TextSize = 13
statusLabel.Font = Enum.Font.Code
statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
statusLabel.TextStrokeTransparency = 0.1
statusLabel.TextXAlignment = Enum.TextXAlignment.Center
statusLabel.TextYAlignment = Enum.TextYAlignment.Center
statusLabel.ZIndex = 18000000000000000000
statusLabel.Visible = StatusOn
statusLabel.Parent = statusGui

local function status(text)
    if not StatusOn then return end
    statusLabel.Text = text
end

----------------------------------------------------------------
-- character / loading
----------------------------------------------------------------
local function char()
    return LocalPlayer.Character
end

local function root()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function humanoid()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- like Distorted Codeline: wait until the game loaded, the character exists,
-- has a live humanoid and the spawn forcefield is gone
local function waitForCharacter()
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    for _ = 1, 600 do
        local c = char()
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if c and hum and r and hum.Health > 0 and not c:FindFirstChildOfClass("ForceField") then
            task.wait(0.3)
            return true
        end
        task.wait(0.1)
    end
    return false
end

----------------------------------------------------------------
-- csync (skidded from Distorted Codeline's desync)
----------------------------------------------------------------
local voidFrame, realCFrame, realLinear, realAngular, physRoot

local function restoreRoot()
    if physRoot and physRoot.Parent and realCFrame then
        physRoot.CFrame = realCFrame
        physRoot.AssemblyLinearVelocity = realLinear
        physRoot.AssemblyAngularVelocity = realAngular
    end
    realCFrame, realLinear, realAngular = nil, nil, nil
end

local function moveDesync(position)
    if typeof(position) == "Vector3" then position = CFrame.new(position) end
    voidFrame = position
end

local function syncDesync()
    voidFrame = nil
    restoreRoot()
end

local function teleportReal(position)
    syncDesync()
    local r = root()
    if not r then return false end
    pcall(function()
        r.CFrame = CFrame.new(position)
        r.AssemblyLinearVelocity = Vector3.zero
    end)
    return true
end

local function teleport(position)
    if Csync then
        moveDesync(position)
        return true
    end
    return teleportReal(position)
end

if Csync then
    RunService.Heartbeat:Connect(function()
        restoreRoot()
        local c = char()
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        physRoot = c and c:FindFirstChild("HumanoidRootPart")
        if not voidFrame or not physRoot or not hum or hum.Health <= 0 then return end
        local mass = physRoot.AssemblyMass
        if physRoot.Anchored or mass <= 0 or mass == math.huge then return end
        realCFrame = physRoot.CFrame
        realLinear = physRoot.AssemblyLinearVelocity
        realAngular = physRoot.AssemblyAngularVelocity
        physRoot.CFrame = voidFrame
        physRoot:ApplyImpulse(Vector3.new(mass * 0.05 * ((math.floor(os.clock() * 2) % 2 == 0) and 1 or -1), 0, 0))
    end)
    RunService.PreSimulation:Connect(restoreRoot)
end

----------------------------------------------------------------
-- inventory / ammo
----------------------------------------------------------------
local function inventory()
    local tools = {}
    local c = char()
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    for _, container in ipairs({ c, bp }) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    tools[tool.Name] = tool
                end
            end
        end
    end
    return tools
end

local function findTool(namePart)
    local lower = namePart:lower()
    for name, tool in pairs(inventory()) do
        if name:lower():find(lower, 1, true) then
            return tool
        end
    end
    return nil
end

local function ammoOf(tool)
    local ammo = tool and tool:FindFirstChild("Ammo")
    local mag, spare = 0, nil
    if ammo then
        local m, s = tostring(ammo.Value):match("^%s*(%d+)%s*/%s*(%d+)%s*$")
        if m then
            mag, spare = tonumber(m), tonumber(s)
        else
            mag = tonumber(tostring(ammo.Value):match("%d+")) or 0
        end
    end
    if spare == nil and tool then
        local data = LocalPlayer:FindFirstChild("DataFolder")
        local inv = data and data:FindFirstChild("Inventory")
        if inv then
            local key = tool.Name:gsub("[%[%]]", ""):lower()
            for _, child in ipairs(inv:GetChildren()) do
                if child.Name:lower():find(key, 1, true) then
                    spare = tonumber(tostring(child.Value):match("%d+"))
                    break
                end
            end
        end
    end
    return mag, spare
end

----------------------------------------------------------------
-- shop
----------------------------------------------------------------
local function shopFolder()
    local ignored = workspace:FindFirstChild("Ignored")
    return ignored and ignored:FindFirstChild("Shop")
end

local function findShopItem(name)
    local shop = shopFolder()
    if not shop then return nil end
    local exact = shop:FindFirstChild(name)
    if exact then return exact end
    local lower = name:lower()
    for _, child in ipairs(shop:GetChildren()) do
        if child.Name:lower():sub(1, #lower) == lower then
            return child
        end
    end
    for _, child in ipairs(shop:GetChildren()) do
        if child.Name:lower():find(lower, 1, true) then
            return child
        end
    end
    return nil
end

local function buyItem(name)
    local item = findShopItem(name)
    local detector = item and item:FindFirstChildWhichIsA("ClickDetector", true)
    local part = item and item:FindFirstChildWhichIsA("BasePart", true)
    if not detector or not part then
        warn("[vault farm] cannot buy " .. tostring(name))
        return false
    end
    local old = detector.MaxActivationDistance
    pcall(function() detector.MaxActivationDistance = math.huge end)
    teleport(part.Position + Vector3.new(0, -4, 0))
    task.wait(0.25)
    pcall(fireclickdetector, detector)
    task.wait(0.4)
    if not findTool(name) then
        pcall(fireclickdetector, detector)
        task.wait(0.3)
    end
    pcall(function() detector.MaxActivationDistance = old end)
    return true
end

----------------------------------------------------------------
-- vault
----------------------------------------------------------------
local function vaultModels()
    local vaults = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "VAULT" and obj:IsA("Model") then
            vaults[#vaults + 1] = obj
        end
    end
    return vaults
end

local function shoot(target)
    local tool = findTool(GUN.tool)
    local handle = tool and tool:FindFirstChild("Handle")
    local r = root()
    if not tool or not handle or not r or not target then return false end
    if tool.Parent ~= char() then
        pcall(function() tool.Parent = char() end)
    end
    local origin = r.Position
    local delta = target.Position - origin
    if delta.Magnitude < 0.001 then return false end
    return pcall(function()
        MainEvent:FireServer("ShootGun", handle, origin, target.Position, target, delta.Unit)
    end)
end

local function reload(tool)
    if not tool then return false end
    return pcall(function() MainEvent:FireServer("Reload", tool) end)
end

----------------------------------------------------------------
-- grenades
----------------------------------------------------------------
local function useGrenades()
    status("vault: purchasing grenades")
    local used = 0
    for _ = 1, CONFIG.grenadeCount do
        local grenade = findTool(CONFIG.grenadeName)
        if not grenade then
            buyItem(CONFIG.grenadeName)
            grenade = findTool(CONFIG.grenadeName)
        end
        -- the buy teleports you to the shop: come back to the vault before it goes off
        teleport(CONFIG.entryPos)
        task.wait(0.35)
        local hum = humanoid()
        if grenade and hum then
            pcall(function() grenade.Parent = char() end)
            task.wait(0.2)
            pcall(function() hum:EquipTool(grenade) end)
            task.wait(0.3)
            pcall(function() grenade:Activate() end)
            task.wait(0.1)
            local vim = game:GetService("VirtualInputManager")
            local viewport = workspace.CurrentCamera.ViewportSize
            pcall(function()
                vim:SendMouseButtonEvent(viewport.X / 2, viewport.Y / 2, 0, true, game, 0)
                vim:SendMouseButtonEvent(viewport.X / 2, viewport.Y / 2, 0, false, game, 0)
            end)
            used = used + 1
            for _ = 1, 20 do
                task.wait(0.1)
                if not grenade.Parent then break end
            end
            task.wait(0.3)
        end
    end
    if used == 0 then warn("[vault farm] no grenade to use") end
    return used
end

----------------------------------------------------------------
-- money (skidded cash aura)
----------------------------------------------------------------
local function money()
    local data = LocalPlayer:FindFirstChild("DataFolder")
    local currency = data and data:FindFirstChild("Currency")
    return currency and tonumber(currency.Value) or nil
end

local function getMoneyDrops(origin)
    local found = {}
    local ignored = workspace:FindFirstChild("Ignored")
    local drop = ignored and ignored:FindFirstChild("Drop")
    if not drop or not origin then return found end
    for _, child in ipairs(drop:GetChildren()) do
        if child.Name == "MoneyDrop" then
            local pos = child:GetAttribute("OriginalPos") or (child:IsA("BasePart") and child.Position)
            if typeof(pos) == "Vector3" and (pos - origin).Magnitude <= CONFIG.cashRadius then
                found[#found + 1] = child
            end
        end
    end
    return found
end

local function claimCash()
    local r = root()
    local origin = r and r.Position or CONFIG.insidePos
    for _ = 1, 40 do
        local drops = getMoneyDrops(origin)
        if #drops == 0 then break end
        for _, cash in ipairs(drops) do
            local detector = cash:FindFirstChildOfClass("ClickDetector")
                or (cash.Parent and cash.Parent:FindFirstChildOfClass("ClickDetector"))
            if detector then
                pcall(fireclickdetector, detector)
            end
            local pos = cash:GetAttribute("OriginalPos") or (cash:IsA("BasePart") and cash.Position)
            if pos then
                teleportReal(pos + Vector3.new(0, 1, 0))
            end
            task.wait(0.15)
        end
        status("vault: claiming cash.. (" .. tostring(money()) .. "$)")
        task.wait(0.2)
    end
    status("vault: claiming cash.. (" .. tostring(money()) .. "$)")
end

----------------------------------------------------------------
-- code redemption (skidded from Distorted Codeline)
----------------------------------------------------------------
local function redeemCodes()
    if not RedeemCodes then return end
    task.spawn(function()
        local source = "https://progameguides.com/roblox/roblox-da-hood-codes-2/"
        local fallback = { "HALLOWEEN26", "MACRO!", "ETERNAL", "ESKETIT", "PRESIDENT", "PVP", "BUFF", "DOG", "SHARK" }
        local codes
        local ok, html = pcall(function() return game:HttpGet(source) end)
        if ok and type(html) == "string" and #html > 0 then
            local found = {}
            for code in html:gmatch("data%-code%s*=%s*[\"'](.-)[\"']") do
                code = code:gsub("&amp;", "&"):gsub("^%s+", ""):gsub("%s+$", "")
                if #code > 0 and #code <= 128 and not code:find("[<>%c]") then
                    found[#found + 1] = code
                end
            end
            if #found > 0 then codes = found end
        end
        codes = codes or fallback
        local attempts = getgenv().VaultPromoAttempts or {}
        getgenv().VaultPromoAttempts = attempts
        local sent = 0
        for _, code in ipairs(codes) do
            if attempts[code] then
                -- already tried
            else
                attempts[code] = true
                pcall(function() MainEvent:FireServer("EnterPromoCode", code) end)
                sent = sent + 1
                task.wait(0.6)
            end
        end
        warn("[vault farm] promo codes sent: " .. sent)
    end)
end

----------------------------------------------------------------
-- server hop with re-execute
----------------------------------------------------------------
local function queueSelf()
    local payload = string.format(
        "getgenv().Csync=%s;getgenv().RedeemCodes=%s;getgenv().Status=%s;getgenv().Serverhop=%s;getgenv().DisableRendering=%s;getgenv().FPSCap=%d;loadstring(game:HttpGet('%s'))()",
        tostring(Csync), tostring(RedeemCodes), tostring(StatusOn), tostring(ServerhopOn), tostring(DisableRendering), FPSCap, SCRIPT_URL
    )
    local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if queue then
        pcall(queue, payload)
    end
end

local function serverHop()
    if not ServerhopOn then
        return
    end
    status("vault: serverhopping...")
    queueSelf()
    local ok, body = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Desc&limit=100")
    end)
    local target
    if ok and body then
        local decoded = HttpService:JSONDecode(body)
        for _, server in ipairs((decoded and decoded.data) or {}) do
            if server.id ~= game.JobId and server.playing and server.playing < (server.maxPlayers or 30) then
                target = server.id
            end
        end
    end
    if target then
        TeleportService:TeleportToPlaceInstance(game.PlaceId, target, LocalPlayer)
        return
    end
    TeleportService:Teleport(game.PlaceId, LocalPlayer)
end

-- if the game kicks you, rejoin on our own terms
do
    local rejoining = false
    local function rejoin(reason)
        if rejoining then return end
        rejoining = true
        print("[vault farm] rejoining: " .. tostring(reason))
        pcall(queueSelf)
        task.delay(0.5, function()
            pcall(function()
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
            end)
            task.delay(2, function()
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end)
                rejoining = false
            end)
        end)
    end
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if method == "Kick" and not checkcaller() then
            local reason = select(1, ...)
            rejoin(reason)
            return
        end
        return oldNamecall(self, ...)
    end))
    -- if the disconnect got through anyway, try once from the player removing
    LocalPlayer.AncestryChanged:Connect(function(_, parent)
        if not parent then rejoin("disconnected") end
    end)
end

----------------------------------------------------------------
-- anti stomp (always on)
----------------------------------------------------------------
task.spawn(function()
    while true do
        task.wait(0.1)
        local c = char()
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local effects = c and c:FindFirstChild("BodyEffects")
        local ko = effects and effects:FindFirstChild("K.O")
        if hum and hum.Health > 0 and ko and ko:IsA("BoolValue") and ko.Value then
            pcall(function()
                hum.Health = 0
                c:BreakJoints()
            end)
        end
    end
end)

----------------------------------------------------------------
-- zero recoil
----------------------------------------------------------------
do
    local makeClosure = newcclosure or function(fn)
        return fn
    end
    local function shouldBlockRecoil(self, idx, val)
        if idx ~= "CFrame" then return false, val end
        local isRecoil = false
        pcall(function()
            if not self then return end
            local callingScript = getcallingscript and getcallingscript()
            if not callingScript then return end
            if tostring(self):lower():find("camera") and tostring(callingScript):lower():find("framework") then
                isRecoil = true
            end
        end)
        return isRecoil, val
    end
    if hookmetamethod then
        pcall(function()
            local old
            old = hookmetamethod(game, "__newindex", makeClosure(function(self, idx, val)
                local block, nv = shouldBlockRecoil(self, idx, val)
                if block then return end
                return old(self, idx, nv)
            end))
        end)
    end
end

----------------------------------------------------------------
-- main
----------------------------------------------------------------
local function farmOnce()
    status("vault: loading in...")
    if not waitForCharacter() then return end
    syncDesync()
    local vaults = vaultModels()
    if #vaults == 0 then
        serverHop()
        return
    end

    -- 1. grenade at the entry
    teleport(CONFIG.entryPos)
    task.wait(0.5)
    status("vault: activating grenades")
    useGrenades()
    status("vault: voiding")
    teleport(Vector3.new(8000, 3000, 8000))
    -- hold the lmg and reload while the grenade cooks
    pcall(function()
        local tool = findTool(GUN.tool)
        local hum = humanoid()
        if tool and hum then
            tool.Parent = char()
            hum:EquipTool(tool)
            task.wait(0.2)
            reload(tool)
        end
    end)
    task.wait(CONFIG.grenadeCount * 2.2)

    -- 2. middle: real character teleport, csync and the lmg don't mix
    syncDesync()
    teleportReal(CONFIG.insidePos)
    task.wait(0.5)

    -- 3. the lmg
    local lmg = findTool(GUN.tool)
    if not lmg then
        status("vault: purchasing lmg")
        buyItem(GUN.tool)
        lmg = findTool(GUN.tool)
    end
    if not lmg then
        warn("[vault farm] no lmg, stopping this run")
        return
    end
    pcall(function() lmg.Parent = char() end)
    task.wait(0.2)

    -- 4. open every vault, one model at a time
    local targets = {}
    for _, vault in ipairs(vaultModels()) do
        local head = vault:FindFirstChild("Head") or vault:FindFirstChild("Door")
        local vaultHum = vault:FindFirstChildOfClass("Humanoid")
        if head and (not vaultHum or vaultHum.Health > 0) then
            targets[#targets + 1] = vault
        end
    end
    for _, vault in ipairs(targets) do
        local guard = 0
        while vault.Parent and guard < 120 do
            guard = guard + 1
            local vaultHum = vault:FindFirstChildOfClass("Humanoid")
            if vaultHum and vaultHum.Health <= 0 then break end
            local head = vault:FindFirstChild("Head") or vault:FindFirstChild("Door")
            if not head then break end
            local tool = findTool(GUN.tool)
            local mag, spare = ammoOf(tool)
            status("vault: opening vaults... (" .. tostring(mag) .. ")")
            if mag <= 0 then
                status("vault: reloading (" .. tostring(spare or 0) .. ")")
                reload(tool)
                task.wait(1.0)
                local mag2, spare2 = ammoOf(tool)
                if mag2 <= 0 and (spare2 or 0) <= 0 then
                    status("vault: purchasing ammo")
                    buyItem(GUN.ammo)
                    task.wait(0.3)
                    reload(tool)
                    task.wait(1.0)
                end
            end
            shoot(head)
            task.wait(0.08)
        end
    end

    -- 5. cash
    claimCash()

    -- 6. next server
    serverHop()
end

-- setup toggles
if DisableRendering then
    pcall(function() RunService:Set3dRenderingEnabled(false) end)
end
if FPSCap > 0 and type(setfpscap) == "function" then
    pcall(setfpscap, FPSCap)
end

redeemCodes()

task.spawn(function()
    while true do
        local ok, err = pcall(farmOnce)
        if not ok then
            warn("[vault farm] " .. tostring(err))
            status("vault: error, retrying")
            task.wait(2)
        end
        task.wait(1)
    end
end)
