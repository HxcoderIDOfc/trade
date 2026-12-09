--[[
  © 2026 axystore - All Rights Reserved
  AXYSTORE NO-TP v2.4 (NO-TELEPORT + EXIT UNLOAD + DEEP INVENTORY RESOLVER)
  Executor : Delta Executor (Android / Redfinger)
  Protocol : sleitnick_net@0.2.0
]]

repeat task.wait() until game:IsLoaded()
math.randomseed(os.time())

-- Hentikan instance script lama secara bersih jika dijalankan ulang
if type(_G.AxystoreCleanup) == "function" then
    pcall(_G.AxystoreCleanup)
end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- 1. KONFIGURASI UTAMA & PENYIMPANAN LOKAL
-- ==========================================
local CONFIG_FILE = "axystore_server_config.json"

local CONFIG = {
    SERVER_URL = "http://159.65.89.72:2002",
    API_KEY = "AXYSTORE_SECRET_KEY_2026",

    LOGO_ASSET_ID = "rbxthumb://type=Asset&id=76664506737863&w=150&h=150",
    LOGO_IMAGE_URL = "",

    POLL_INTERVAL = 8,
    MAX_SLOTS_PER_TRADE = 20,

    BUYER_LOAD_DELAY = 8,
    TRADE_OPEN_TIMEOUT = 30,
    TRADE_CLOSE_TIMEOUT = 40,
    RETRY_COOLDOWN = 15,

    AUTO_RECONNECT = true,

    STOCK_WARNING_THRESHOLD = 100,
    STOCK_SCAN_INTERVAL = 45,
    STOCK_ALERT_COOLDOWN = 1800,

    NET_PACKAGE = "sleitnick_net@0.2.0",
    REMOTES = {
        REQUEST_TRADE = "RF/a829729ff9873abdb761f8d56d7380cabd1ae5d40711fbe11ebbe54d62f90af6",
        ADD_ITEM      = "RF/92c63ca7e42404c52db407234eb100979891e436e288fa43ac7f571e1159ee28",
        ADD_TOKEN     = "",
        ACCEPT_TRADE  = "RF/34165e088574262644c1d86cce5be5550ceeb33556e5c9423eca51e6f3eff412",
        CONFIRM_TRADE = "RF/92c2bb3be4208359a22ec952a7e181e6dcb8487526af5e826e69d69720864f04",
    },

    ITEM_MAP = {
        ["enchant_stone"]         = { category = "Enchant Stones", name = "Enchant Stone" },
        ["super_enchant_stone"]   = { category = "Enchant Stones", name = "Super Enchant Stone" },
        ["evolved_enchant_stone"] = { category = "Enchant Stones", name = "Evolved Enchant Stone" },
        ["runic_enchant_stone"]   = { category = "Enchant Stones", name = "Runic Enchant Stone" },
        ["candy_enchant_stone"]   = { category = "Enchant Stones", name = "Candy Enchant Stone" },
        ["eggy_enchant_stone"]    = { category = "Enchant Stones", name = "Eggy Enchant Stone" },
        ["blob"]                  = { category = "Fish",           name = "Blob" },
        ["blob_shark"]            = { category = "Fish",           name = "Blob Shark" },
        ["token_plaza"]           = { category = "Currency",       name = "Token Plaza" },
    },

    -- Alias exact-match (mencegah "Enchant Stone" memakan "Evolved Enchant Stone"
    -- dan mencegah "Blob" memakan "Blob Shark" atau "Ikan Pelangi Blobby")
    ITEM_ALIASES = {
        ["Enchant Stone"] = {
            "enchant stone", "enchant_stone", "enchantstone",
            "batu pesona", "batu sihir", "batu enchant"
        },
        ["Super Enchant Stone"] = {
            "super enchant stone", "super_enchant_stone", "superenchantstone",
            "batu pesona super", "batu super enchant"
        },
        ["Evolved Enchant Stone"] = {
            "evolved enchant stone", "evolved_enchant_stone", "evolvedenchantstone",
            "evolved stone", "evolvedstone", "evo stone",
            "batu pesona berevolusi", "batu pesona evolusi", "batu evolved enchant", "pesona berevolusi"
        },
        ["Runic Enchant Stone"] = {
            "runic enchant stone", "runic_enchant_stone", "runicenchantstone",
            "batu pesona runik", "batu pesona rune"
        },
        ["Candy Enchant Stone"] = {
            "candy enchant stone", "candy_enchant_stone", "candyenchantstone",
            "batu pesona permen"
        },
        ["Eggy Enchant Stone"] = {
            "eggy enchant stone", "eggy_enchant_stone", "eggyenchantstone",
            "batu pesona telur"
        },
        ["Blob"] = {
            "blob", "ikan blob", "gumpalan"
        },
        ["Blob Shark"] = {
            "blob shark", "blob_shark", "blobshark",
            "hiu blob", "hiu gumpal", "hiu gumpalan", "ikan hiu blob"
        },
    }
}

local function normalizeUrl(rawUrl)
    local cleaned = tostring(rawUrl or ""):gsub("^%s*(.-)%s*$", "%1")
    cleaned = cleaned:gsub("/+$", "")
    return cleaned
end

local function loadSavedServerConfig()
    if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
        local ok, raw = pcall(readfile, CONFIG_FILE)
        if ok and raw then
            local decOk, data = pcall(function()
                return HttpService:JSONDecode(raw)
            end)
            if decOk and type(data) == "table" then
                if data.server_url and data.server_url ~= "" and not string.find(data.server_url, "your%-app%-name") then
                    CONFIG.SERVER_URL = normalizeUrl(data.server_url)
                end
                if data.api_key and data.api_key ~= "" then
                    CONFIG.API_KEY = tostring(data.api_key)
                end
            end
        end
    end
end

local function saveServerConfig(newUrl, newKey)
    CONFIG.SERVER_URL = normalizeUrl(newUrl)
    CONFIG.API_KEY = tostring(newKey or ""):gsub("^%s*(.-)%s*$", "%1")

    if type(writefile) == "function" then
        pcall(function()
            local encoded = HttpService:JSONEncode({
                server_url = CONFIG.SERVER_URL,
                api_key = CONFIG.API_KEY
            })
            writefile(CONFIG_FILE, encoded)
        end)
    end
end

loadSavedServerConfig()

local STATE = {
    enabled = true,
    destroyed = false,
    isProcessing = false,
    completedOrders = 0,
    totalItemsSent = 0,
    totalScannedItems = 0,
    evoStock = 0,
    blobSharkStock = 0,
    lastLowStockAlertTime = 0,
    lastEntries = {},
    playerSpawnTimes = {},
    orderRetryTimers = {},
    connections = {},
}

local function addConn(conn)
    if conn then
        table.insert(STATE.connections, conn)
    end
    return conn
end

local function trackPlayerSpawn(plr)
    if plr == LocalPlayer then return end
    if plr.Character then
        STATE.playerSpawnTimes[plr.UserId] = os.clock()
    end
    addConn(plr.CharacterAdded:Connect(function()
        STATE.playerSpawnTimes[plr.UserId] = os.clock()
    end))
end

for _, plr in ipairs(Players:GetPlayers()) do
    trackPlayerSpawn(plr)
end
addConn(Players.PlayerAdded:Connect(trackPlayerSpawn))
addConn(Players.PlayerRemoving:Connect(function(plr)
    STATE.playerSpawnTimes[plr.UserId] = nil
end))

-- ==========================================
-- 2. HTTP REQUEST WRAPPER & LOADER LOGO
-- ==========================================
local httpRequest = request or http_request or (syn and syn.request)

local function resolveLogoImage()
    if CONFIG.LOGO_ASSET_ID and CONFIG.LOGO_ASSET_ID ~= "" then
        return CONFIG.LOGO_ASSET_ID
    end
    return ""
end

local function apiCall(endpoint, method, bodyTable)
    if STATE.destroyed or not httpRequest or CONFIG.SERVER_URL == "" then
        return nil
    end

    local ok, response = pcall(function()
        return httpRequest({
            Url = CONFIG.SERVER_URL .. endpoint,
            Method = method or "GET",
            Headers = {
                ["Content-Type"] = "application/json",
                ["x-api-key"] = CONFIG.API_KEY
            },
            Body = bodyTable and HttpService:JSONEncode(bodyTable) or nil
        })
    end)

    if not ok or not response or not response.Body then
        return nil
    end

    local decodeOk, decoded = pcall(function()
        return HttpService:JSONDecode(response.Body)
    end)

    return decodeOk and decoded or nil
end

-- ==========================================
-- 3. PEMBUATAN FLOATING GUI + MINIMIZE + EXIT
-- ==========================================
local guiParent = (type(gethui) == "function" and gethui())
    or CoreGui
    or LocalPlayer:WaitForChild("PlayerGui")

local oldGui = guiParent:FindFirstChild("AxystoreControlPanel")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AxystoreControlPanel"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local function makeDraggable(dragHandle, targetFrame)
    local dragging = false
    local dragStart, startPos

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    addConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
end

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 265, 0, 312)
mainFrame.Position = UDim2.new(0.03, 0, 0.14, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 27)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 11)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(56, 189, 248)
mainStroke.Thickness = 1.2
mainStroke.Parent = mainFrame

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 34)
header.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
header.BorderSizePixel = 0
header.Parent = mainFrame

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 11)
headerCorner.Parent = header

local headerLogo = Instance.new("ImageLabel")
headerLogo.Size = UDim2.new(0, 22, 0, 22)
headerLogo.Position = UDim2.new(0, 8, 0.5, -11)
headerLogo.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
headerLogo.BorderSizePixel = 0
headerLogo.ScaleType = Enum.ScaleType.Crop
headerLogo.Parent = header

local headerLogoCorner = Instance.new("UICorner")
headerLogoCorner.CornerRadius = UDim.new(0, 6)
headerLogoCorner.Parent = headerLogo

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -100, 1, 0)
titleLabel.Position = UDim2.new(0, 36, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "AXYSTORE NO-TP"
titleLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 12
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 24, 0, 22)
minBtn.Position = UDim2.new(1, -58, 0.5, -11)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 72)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = header

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.new(0, 24, 0, 22)
exitBtn.Position = UDim2.new(1, -30, 0.5, -11)
exitBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 55)
exitBtn.Text = "X"
exitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
exitBtn.Font = Enum.Font.GothamBold
exitBtn.TextSize = 12
exitBtn.Parent = header

local exitCorner = Instance.new("UICorner")
exitCorner.CornerRadius = UDim.new(0, 6)
exitCorner.Parent = exitBtn

local miniLogoBtn = Instance.new("ImageButton")
miniLogoBtn.Name = "MiniLogoButton"
miniLogoBtn.Size = UDim2.new(0, 54, 0, 54)
miniLogoBtn.Position = UDim2.new(0.03, 0, 0.14, 0)
miniLogoBtn.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
miniLogoBtn.BorderSizePixel = 0
miniLogoBtn.ScaleType = Enum.ScaleType.Crop
miniLogoBtn.Visible = false
miniLogoBtn.Parent = screenGui

local miniLogoCorner = Instance.new("UICorner")
miniLogoCorner.CornerRadius = UDim.new(0, 14)
miniLogoCorner.Parent = miniLogoBtn

local miniLogoStroke = Instance.new("UIStroke")
miniLogoStroke.Color = Color3.fromRGB(56, 189, 248)
miniLogoStroke.Thickness = 2.2
miniLogoStroke.Parent = miniLogoBtn

local miniFallbackText = Instance.new("TextLabel")
miniFallbackText.Size = UDim2.new(1, 0, 1, 0)
miniFallbackText.BackgroundTransparency = 1
miniFallbackText.Text = "AXY"
miniFallbackText.TextColor3 = Color3.fromRGB(125, 211, 252)
miniFallbackText.Font = Enum.Font.GothamBlack
miniFallbackText.TextSize = 15
miniFallbackText.Parent = miniLogoBtn

task.spawn(function()
    local resolved = resolveLogoImage()
    if resolved ~= "" and not STATE.destroyed then
        miniLogoBtn.Image = resolved
        headerLogo.Image = resolved
        miniFallbackText.Visible = false
    end
end)

makeDraggable(header, mainFrame)

do
    local draggingLogo = false
    local movedDistance = 0
    local dragStart, startPos

    miniLogoBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingLogo = true
            movedDistance = 0
            dragStart = input.Position
            startPos = miniLogoBtn.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    draggingLogo = false
                    if movedDistance < 10 then
                        mainFrame.Position = miniLogoBtn.Position
                        miniLogoBtn.Visible = false
                        mainFrame.Visible = true
                    end
                end
            end)
        end
    end)

    addConn(UserInputService.InputChanged:Connect(function(input)
        if draggingLogo and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            movedDistance = delta.Magnitude
            miniLogoBtn.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
end

minBtn.MouseButton1Click:Connect(function()
    miniLogoBtn.Position = mainFrame.Position
    mainFrame.Visible = false
    miniLogoBtn.Visible = true
end)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 30)
toggleBtn.Position = UDim2.new(0, 10, 0, 40)
toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
toggleBtn.Text = "AUTO-TRADE: AKTIF (NO-TP)"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 12
toggleBtn.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 7)
toggleCorner.Parent = toggleBtn

local stockBox = Instance.new("Frame")
stockBox.Size = UDim2.new(1, -20, 0, 26)
stockBox.Position = UDim2.new(0, 10, 0, 76)
stockBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
stockBox.BorderSizePixel = 0
stockBox.Parent = mainFrame

local stockCorner = Instance.new("UICorner")
stockCorner.CornerRadius = UDim.new(0, 6)
stockCorner.Parent = stockBox

local stockStroke = Instance.new("UIStroke")
stockStroke.Color = Color3.fromRGB(45, 55, 78)
stockStroke.Thickness = 1
stockStroke.Parent = stockBox

local stockLabel = Instance.new("TextLabel")
stockLabel.Size = UDim2.new(1, -12, 1, 0)
stockLabel.Position = UDim2.new(0, 6, 0, 0)
stockLabel.BackgroundTransparency = 1
stockLabel.Text = "Stok: Menghitung Evo & Blob Shark..."
stockLabel.TextColor3 = Color3.fromRGB(125, 211, 252)
stockLabel.Font = Enum.Font.GothamBold
stockLabel.TextSize = 11
stockLabel.TextXAlignment = Enum.TextXAlignment.Left
stockLabel.Parent = stockBox

local statusBox = Instance.new("Frame")
statusBox.Size = UDim2.new(1, -20, 0, 40)
statusBox.Position = UDim2.new(0, 10, 0, 108)
statusBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
statusBox.BorderSizePixel = 0
statusBox.Parent = mainFrame

local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 7)
statusCorner.Parent = statusBox

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -12, 1, -6)
statusLabel.Position = UDim2.new(0, 6, 0, 3)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Standby menunggu order..."
statusLabel.TextColor3 = Color3.fromRGB(148, 226, 213)
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.TextSize = 11
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Parent = statusBox

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -20, 0, 18)
statsLabel.Position = UDim2.new(0, 10, 0, 152)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = string.format("Akun: %s | Terbaca: 0 ID | Terkirim: 0", LocalPlayer.Name)
statsLabel.TextColor3 = Color3.fromRGB(180, 190, 215)
statsLabel.Font = Enum.Font.Gotham
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = mainFrame

local serverBox = Instance.new("Frame")
serverBox.Size = UDim2.new(1, -20, 0, 76)
serverBox.Position = UDim2.new(0, 10, 0, 174)
serverBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
serverBox.BorderSizePixel = 0
serverBox.Parent = mainFrame

local serverCorner = Instance.new("UICorner")
serverCorner.CornerRadius = UDim.new(0, 7)
serverCorner.Parent = serverBox

local serverTitle = Instance.new("TextLabel")
serverTitle.Size = UDim2.new(1, -12, 0, 14)
serverTitle.Position = UDim2.new(0, 6, 0, 3)
serverTitle.BackgroundTransparency = 1
serverTitle.Text = "Link Server (Koyeb / VPS) & API Key:"
serverTitle.TextColor3 = Color3.fromRGB(165, 180, 210)
serverTitle.Font = Enum.Font.GothamBold
serverTitle.TextSize = 10
serverTitle.TextXAlignment = Enum.TextXAlignment.Left
serverTitle.Parent = serverBox

local urlInput = Instance.new("TextBox")
urlInput.Size = UDim2.new(1, -68, 0, 24)
urlInput.Position = UDim2.new(0, 6, 0, 19)
urlInput.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
urlInput.Text = CONFIG.SERVER_URL
urlInput.PlaceholderText = "http://159.65.89.72:2002"
urlInput.TextColor3 = Color3.fromRGB(235, 240, 255)
urlInput.PlaceholderColor3 = Color3.fromRGB(110, 120, 145)
urlInput.Font = Enum.Font.Gotham
urlInput.TextSize = 10
urlInput.ClearTextOnFocus = false
urlInput.TextXAlignment = Enum.TextXAlignment.Left
urlInput.ClipsDescendants = true
urlInput.Parent = serverBox

local urlCorner = Instance.new("UICorner")
urlCorner.CornerRadius = UDim.new(0, 5)
urlCorner.Parent = urlInput

local saveUrlBtn = Instance.new("TextButton")
saveUrlBtn.Size = UDim2.new(0, 54, 0, 24)
saveUrlBtn.Position = UDim2.new(1, -58, 0, 19)
saveUrlBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
saveUrlBtn.Text = "Simpan"
saveUrlBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveUrlBtn.Font = Enum.Font.GothamBold
saveUrlBtn.TextSize = 10
saveUrlBtn.Parent = serverBox

local saveUrlCorner = Instance.new("UICorner")
saveUrlCorner.CornerRadius = UDim.new(0, 5)
saveUrlCorner.Parent = saveUrlBtn

local keyInput = Instance.new("TextBox")
keyInput.Size = UDim2.new(1, -68, 0, 24)
keyInput.Position = UDim2.new(0, 6, 0, 47)
keyInput.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
keyInput.Text = CONFIG.API_KEY
keyInput.PlaceholderText = "API Key Server"
keyInput.TextColor3 = Color3.fromRGB(200, 210, 235)
keyInput.PlaceholderColor3 = Color3.fromRGB(110, 120, 145)
keyInput.Font = Enum.Font.Gotham
keyInput.TextSize = 10
keyInput.ClearTextOnFocus = false
keyInput.TextXAlignment = Enum.TextXAlignment.Left
keyInput.ClipsDescendants = true
keyInput.Parent = serverBox

local keyCorner = Instance.new("UICorner")
keyCorner.CornerRadius = UDim.new(0, 5)
keyCorner.Parent = keyInput

local pingBtn = Instance.new("TextButton")
pingBtn.Size = UDim2.new(0, 54, 0, 24)
pingBtn.Position = UDim2.new(1, -58, 0, 47)
pingBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
pingBtn.Text = "Tes"
pingBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
pingBtn.Font = Enum.Font.GothamBold
pingBtn.TextSize = 10
pingBtn.Parent = serverBox

local pingCorner = Instance.new("UICorner")
pingCorner.CornerRadius = UDim.new(0, 5)
pingCorner.Parent = pingBtn

-- Baris tombol bawah: Hitung Stok (kiri) + Cek ID (kanan)
local scanStockBtn = Instance.new("TextButton")
scanStockBtn.Size = UDim2.new(1, -86, 0, 26)
scanStockBtn.Position = UDim2.new(0, 10, 0, 256)
scanStockBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
scanStockBtn.Text = "Hitung Stok"
scanStockBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
scanStockBtn.Font = Enum.Font.GothamBold
scanStockBtn.TextSize = 11
scanStockBtn.Parent = mainFrame

local scanStockCorner = Instance.new("UICorner")
scanStockCorner.CornerRadius = UDim.new(0, 6)
scanStockCorner.Parent = scanStockBtn

local dumpIdBtn = Instance.new("TextButton")
dumpIdBtn.Size = UDim2.new(0, 62, 0, 26)
dumpIdBtn.Position = UDim2.new(1, -72, 0, 256)
dumpIdBtn.BackgroundColor3 = Color3.fromRGB(55, 65, 95)
dumpIdBtn.Text = "Cek ID"
dumpIdBtn.TextColor3 = Color3.fromRGB(186, 230, 253)
dumpIdBtn.Font = Enum.Font.GothamBold
dumpIdBtn.TextSize = 10
dumpIdBtn.Parent = mainFrame

local dumpIdCorner = Instance.new("UICorner")
dumpIdCorner.CornerRadius = UDim.new(0, 6)
dumpIdCorner.Parent = dumpIdBtn

local copyrightLabel = Instance.new("TextLabel")
copyrightLabel.Name = "CopyrightLabel"
copyrightLabel.Size = UDim2.new(1, -20, 0, 20)
copyrightLabel.Position = UDim2.new(0, 10, 0, 287)
copyrightLabel.BackgroundTransparency = 1
copyrightLabel.Text = "© 2026 axystore • All Rights Reserved"
copyrightLabel.TextColor3 = Color3.fromRGB(130, 142, 172)
copyrightLabel.Font = Enum.Font.GothamSemibold
copyrightLabel.TextSize = 10
copyrightLabel.TextXAlignment = Enum.TextXAlignment.Center
copyrightLabel.Parent = mainFrame

-- ==========================================
-- 4. EVENT HANDLER TOMBOL GUI & FUNGSI EXIT
-- ==========================================
local function updateStatus(msg, color)
    if STATE.destroyed or not statusLabel or not statusLabel.Parent then return end
    statusLabel.Text = "Status: " .. msg
    statusLabel.TextColor3 = color or Color3.fromRGB(148, 226, 213)
end

local function refreshStats()
    if STATE.destroyed or not statsLabel or not statsLabel.Parent then return end
    statsLabel.Text = string.format(
        "Akun: %s | Terbaca: %d ID | Terkirim: %d",
        LocalPlayer.Name,
        STATE.totalScannedItems,
        STATE.totalItemsSent
    )
end

local function unloadScript()
    if STATE.destroyed then return end
    STATE.destroyed = true
    STATE.enabled = false

    for _, conn in ipairs(STATE.connections) do
        pcall(function()
            if conn and conn.Connected then
                conn:Disconnect()
            end
        end)
    end
    STATE.connections = {}

    if screenGui then
        pcall(function()
            screenGui:Destroy()
        end)
    end
    _G.AxystoreCleanup = nil
end

_G.AxystoreCleanup = unloadScript

local exitConfirmPending = false
exitBtn.MouseButton1Click:Connect(function()
    if not exitConfirmPending then
        exitConfirmPending = true
        exitBtn.Text = "?"
        exitBtn.BackgroundColor3 = Color3.fromRGB(234, 88, 12)
        updateStatus("Ketuk [?] lagi dalam 3d untuk EXIT total!", Color3.fromRGB(255, 190, 110))

        task.delay(3, function()
            if exitConfirmPending and not STATE.destroyed and exitBtn and exitBtn.Parent then
                exitConfirmPending = false
                exitBtn.Text = "X"
                exitBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 55)
            end
        end)
    else
        unloadScript()
    end
end)

toggleBtn.MouseButton1Click:Connect(function()
    STATE.enabled = not STATE.enabled
    if STATE.enabled then
        toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
        toggleBtn.Text = "AUTO-TRADE: AKTIF (NO-TP)"
        miniLogoStroke.Color = Color3.fromRGB(56, 189, 248)
        updateStatus("Standby menunggu order...", Color3.fromRGB(148, 226, 213))
    else
        toggleBtn.BackgroundColor3 = Color3.fromRGB(220, 53, 69)
        toggleBtn.Text = "AUTO-TRADE: JEDA (OFF)"
        miniLogoStroke.Color = Color3.fromRGB(239, 68, 68)
        updateStatus("Dijeda manual oleh user.", Color3.fromRGB(255, 170, 170))
    end
end)

saveUrlBtn.MouseButton1Click:Connect(function()
    saveServerConfig(urlInput.Text, keyInput.Text)
    urlInput.Text = CONFIG.SERVER_URL
    saveUrlBtn.Text = "OK!"
    saveUrlBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
    updateStatus("Link server disimpan! Mengecek koneksi...", Color3.fromRGB(125, 211, 252))

    task.spawn(function()
        local res = apiCall("/api/orders/pending?warehouse=" .. LocalPlayer.Name, "GET")
        if res then
            updateStatus("Server terhubung!", Color3.fromRGB(110, 231, 183))
        else
            updateStatus("Link tersimpan, tapi server belum merespons.", Color3.fromRGB(255, 200, 110))
        end
        task.wait(2)
        if not STATE.destroyed and saveUrlBtn and saveUrlBtn.Parent then
            saveUrlBtn.Text = "Simpan"
            saveUrlBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
        end
    end)
end)

pingBtn.MouseButton1Click:Connect(function()
    pingBtn.Text = "..."
    task.spawn(function()
        local res = apiCall("/api/orders/pending?warehouse=" .. LocalPlayer.Name, "GET")
        if not STATE.destroyed and pingBtn and pingBtn.Parent then
            if res then
                pingBtn.Text = "OK"
                pingBtn.BackgroundColor3 = Color3.fromRGB(16, 140, 100)
                updateStatus("Koneksi backend aktif!", Color3.fromRGB(110, 231, 183))
            else
                pingBtn.Text = "ERR"
                pingBtn.BackgroundColor3 = Color3.fromRGB(185, 50, 60)
                updateStatus("Gagal terhubung ke link server.", Color3.fromRGB(255, 120, 120))
            end
        end
        task.wait(2.5)
        if not STATE.destroyed and pingBtn and pingBtn.Parent then
            pingBtn.Text = "Tes"
            pingBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
        end
    end)
end)

-- ==========================================
-- 5. HELPER JEDA ACAK, REMOTE & ANTI-AFK
-- ==========================================
local function randomDelay(minSec, maxSec)
    local duration = minSec + (math.random() * (maxSec - minSec))
    task.wait(duration)
end

local function getNetFolder()
    local packages = ReplicatedStorage:WaitForChild("Packages", 15)
    local index = packages and packages:WaitForChild("_Index", 15)
    local sleitnick = index and index:FindFirstChild(CONFIG.NET_PACKAGE)
    return sleitnick and sleitnick:FindFirstChild("net")
end

local function invokeNet(remoteName, ...)
    if STATE.destroyed then return false, "Script dihentikan" end
    if not remoteName or remoteName == "" then
        return false, "Remote belum diatur"
    end

    local netFolder = getNetFolder()
    local remote = netFolder and netFolder:FindFirstChild(remoteName)
    if not remote then
        return false, "Remote tidak ditemukan: " .. tostring(remoteName)
    end

    local args = { ... }
    return pcall(function()
        return remote:InvokeServer(unpack(args))
    end)
end

local function initAntiAFK()
    addConn(LocalPlayer.Idled:Connect(function()
        if STATE.destroyed then return end
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end))

    task.spawn(function()
        while not STATE.destroyed and task.wait(math.random(480, 660)) do
            if STATE.destroyed then break end
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end)
end

local function initAutoReconnect()
    if not CONFIG.AUTO_RECONNECT then return end

    addConn(GuiService.ErrorMessageChanged:Connect(function(errMsg)
        if STATE.destroyed then return end
        if errMsg and errMsg ~= "" then
            updateStatus("Terputus! Rejoin otomatis...", Color3.fromRGB(255, 200, 100))
            task.wait(5)
            if not STATE.destroyed then
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        end
    end))
end

-- ==========================================
-- 6. PENDETEKSI LAYAR TRADE GAME
-- ==========================================
local function isGuiActuallyVisible(guiObj)
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local current = guiObj
    while current and current ~= playerGui do
        if current:IsA("ScreenGui") and not current.Enabled then
            return false
        elseif current:IsA("GuiObject") and not current.Visible then
            return false
        end
        current = current.Parent
    end
    return current ~= nil
end

local function isTradeWindowOpen()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return false end

    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("GuiObject") and obj.Visible and (not screenGui or not obj:IsDescendantOf(screenGui)) then
            local nameLower = string.lower(obj.Name)
            local parentGui = obj:FindFirstAncestorWhichIsA("ScreenGui")
            local screenNameLower = parentGui and string.lower(parentGui.Name) or ""

            if (string.find(nameLower, "trade") or string.find(screenNameLower, "trade"))
                and not string.find(nameLower, "request")
                and not string.find(nameLower, "invite")
                and not string.find(nameLower, "notif") then
                if obj.AbsoluteSize.X >= 220 and obj.AbsoluteSize.Y >= 160 then
                    if isGuiActuallyVisible(obj) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function waitForTradeOpen(timeout)
    local elapsed = 0
    while elapsed < timeout and not STATE.destroyed do
        if isTradeWindowOpen() then
            randomDelay(0.55, 0.95)
            return true
        end
        task.wait(0.3)
        elapsed = elapsed + 0.3
    end
    return false
end

local function waitForTradeClose(timeout)
    local elapsed = 0
    while elapsed < timeout and not STATE.destroyed do
        if not isTradeWindowOpen() then
            randomDelay(1.3, 2.2)
            return true
        end
        task.wait(0.4)
        elapsed = elapsed + 0.4
    end
    return false
end

-- ==========================================
-- 7. DEEP INVENTORY RESOLVER FISH IT (UUID MERGE + CASE-INSENSITIVE + CATALOG)
-- ==========================================
local ITEM_ID_REGISTRY = {}
local REGISTRY_ENTRY_COUNT = 0

local function addRegistryMapping(rawKey, rawName)
    if rawKey == nil or type(rawName) ~= "string" or rawName == "" then return end
    local idStr = tostring(rawKey)
    if #idStr >= 32 then return end -- Hindari UUID dianggap sebagai ID katalog
    if not ITEM_ID_REGISTRY[idStr] then
        REGISTRY_ENTRY_COUNT = REGISTRY_ENTRY_COUNT + 1
    end
    ITEM_ID_REGISTRY[idStr] = rawName
    ITEM_ID_REGISTRY[string.lower(idStr)] = rawName
end

local function extractNameFromDef(def)
    if type(def) ~= "table" then return nil end
    local n = rawget(def, "Name") or rawget(def, "name")
        or rawget(def, "ItemName") or rawget(def, "itemName")
        or rawget(def, "DisplayName") or rawget(def, "displayName")
        or rawget(def, "Title") or rawget(def, "title")
    if type(n) == "string" and n ~= "" then
        return n
    end
    return nil
end

local function extractIdFromDef(def)
    if type(def) ~= "table" then return nil end
    return rawget(def, "Id") or rawget(def, "id")
        or rawget(def, "ItemId") or rawget(def, "itemId") or rawget(def, "item_id")
        or rawget(def, "Key") or rawget(def, "key")
        or rawget(def, "Slug") or rawget(def, "slug")
end

local function buildItemIdRegistry()
    local function registerDef(def, fallbackKey)
        if type(def) ~= "table" then return end
        local rawName = extractNameFromDef(def)
        local rawId = extractIdFromDef(def)
        if rawName then
            if rawId ~= nil then
                addRegistryMapping(rawId, rawName)
            end
            if fallbackKey ~= nil and (type(fallbackKey) == "number" or type(fallbackKey) == "string") then
                addRegistryMapping(fallbackKey, rawName)
            end
        end
    end

    -- 1. Pindai ModuleScript data/catalog di ReplicatedStorage
    for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
        if inst:IsA("ModuleScript") then
            local fullLower = string.lower(inst:GetFullName())
            if not string.find(fullLower, "client")
                and not string.find(fullLower, "controller")
                and not string.find(fullLower, "ui")
                and not string.find(fullLower, "component")
                and not string.find(fullLower, "visual")
                and not string.find(fullLower, "vfx")
                and not string.find(fullLower, "sfx") then
                local ok, mod = pcall(require, inst)
                if ok and type(mod) == "table" then
                    registerDef(mod, inst.Name)
                    for k, v in pairs(mod) do
                        if type(v) == "table" then
                            registerDef(v, k)
                            local subData = rawget(v, "Data") or rawget(v, "data") or rawget(v, "Info") or rawget(v, "info")
                            if type(subData) == "table" then
                                registerDef(subData, k)
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. Pindai tabel definisi item di memori (getgc) termasuk dictionary { [id] = { Name = ... } }
    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                local hasUUID = rawget(obj, "UUID") or rawget(obj, "Uuid") or rawget(obj, "uuid") or rawget(obj, "Guid") or rawget(obj, "GUID")
                if not hasUUID then
                    registerDef(obj, nil)
                    for k, v in pairs(obj) do
                        if type(v) == "table" and not (rawget(v, "UUID") or rawget(v, "Uuid") or rawget(v, "uuid")) then
                            if type(k) == "number" or (type(k) == "string" and #k < 32) then
                                local subName = extractNameFromDef(v)
                                if subName then
                                    addRegistryMapping(k, subName)
                                    local subId = extractIdFromDef(v)
                                    if subId ~= nil then
                                        addRegistryMapping(subId, subName)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function isValidInstanceUUID(str)
    if type(str) ~= "string" then return false end
    if string.match(str, "^%x+%-%x+%-%x+%-%x+%-%x+$") then
        return true
    end
    if #str >= 20 and string.match(str, "^[%x%-_]+$") then
        return true
    end
    return false
end

local function matchesSingleCandidate(rawCandidate, targetCanonicalName)
    if rawCandidate == nil then return false end
    local strVal = tostring(rawCandidate):gsub("^%s*(.-)%s*$", "%1")
    if strVal == "" then return false end

    local mappedName = ITEM_ID_REGISTRY[strVal] or ITEM_ID_REGISTRY[string.lower(strVal)]
    local checkLower = string.lower(mappedName or strVal)
    local targetLower = string.lower(targetCanonicalName)

    if checkLower == targetLower then
        return true
    end

    local aliases = CONFIG.ITEM_ALIASES[targetCanonicalName]
    if aliases then
        for _, alias in ipairs(aliases) do
            if checkLower == alias then
                return true
            end
        end
    end

    return false
end

local function matchesTargetEntry(entry, targetCanonicalName)
    if not entry or not entry.candidates then return false end
    for _, cand in ipairs(entry.candidates) do
        if matchesSingleCandidate(cand, targetCanonicalName) then
            return true
        end
    end
    return false
end

local function collectAllInventoryEntries()
    buildItemIdRegistry()

    local entriesByUUID = {}

    local function ensureEntry(uuid)
        if not isValidInstanceUUID(uuid) then return nil end
        local entry = entriesByUUID[uuid]
        if not entry then
            entry = {
                uuid = uuid,
                candidates = {},
                seenCand = {},
                locked = false,
            }
            entriesByUUID[uuid] = entry
        end
        return entry
    end

    local function addCandidate(entry, val)
        if not entry or val == nil then return end
        local s = tostring(val)
        if s == "" or isValidInstanceUUID(s) then return end
        if not entry.seenCand[s] then
            entry.seenCand[s] = true
            table.insert(entry.candidates, val)
        end
    end

    local function inspectTableFields(entry, tbl, depth)
        if type(tbl) ~= "table" or (depth or 0) > 2 then return end

        if rawget(tbl, "Favorited") == true or rawget(tbl, "favorited") == true
            or rawget(tbl, "Locked") == true or rawget(tbl, "locked") == true
            or rawget(tbl, "Equipped") == true or rawget(tbl, "equipped") == true
            or rawget(tbl, "IsFavorited") == true or rawget(tbl, "IsLocked") == true then
            entry.locked = true
        end

        local keysToCheck = {
            "Name", "name", "ItemName", "itemName", "DisplayName", "displayName",
            "Title", "title", "Id", "id", "ItemId", "itemId", "item_id",
            "Key", "key", "Slug", "slug", "FishId", "fishId", "StoneId", "stoneId",
            "EnchantId", "enchantId", "Type", "type"
        }
        for _, field in ipairs(keysToCheck) do
            local v = rawget(tbl, field)
            if type(v) == "string" or type(v) == "number" then
                addCandidate(entry, v)
            end
        end

        for _, subKey in ipairs({ "Data", "data", "Info", "info", "Meta", "meta", "Item", "item" }) do
            local sub = rawget(tbl, subKey)
            if type(sub) == "table" then
                inspectTableFields(entry, sub, (depth or 0) + 1)
            elseif type(sub) == "string" or type(sub) == "number" then
                addCandidate(entry, sub)
            end
        end
    end

    local function mergeEntry(uuid, itemTable, fallbackVal)
        local entry = ensureEntry(uuid)
        if not entry then return end
        if type(itemTable) == "table" then
            inspectTableFields(entry, itemTable, 0)
        end
        if fallbackVal ~= nil and (type(fallbackVal) == "string" or type(fallbackVal) == "number") then
            addCandidate(entry, fallbackVal)
        end
    end

    -- 1. Pindai memori Lua (getgc) & gabungkan semua metadata untuk setiap UUID
    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                for k, v in pairs(obj) do
                    if isValidInstanceUUID(k) then
                        if type(v) == "table" then
                            mergeEntry(k, v, nil)
                        elseif type(v) == "string" or type(v) == "number" then
                            mergeEntry(k, nil, v)
                        else
                            ensureEntry(k)
                        end
                    end
                end

                local uid = rawget(obj, "UUID") or rawget(obj, "Uuid") or rawget(obj, "uuid") or rawget(obj, "Guid") or rawget(obj, "GUID")
                if isValidInstanceUUID(uid) then
                    mergeEntry(uid, obj, nil)
                end
            end
        end
    end

    -- 2. Pindai Instance di LocalPlayer & ReplicatedStorage
    for _, root in ipairs({ LocalPlayer, ReplicatedStorage }) do
        for _, inst in ipairs(root:GetDescendants()) do
            if isValidInstanceUUID(inst.Name) then
                local entry = ensureEntry(inst.Name)
                if entry then
                    for _, attrKey in ipairs({ "Id", "id", "ItemId", "itemId", "Name", "name", "ItemName", "DisplayName" }) do
                        local attrVal = inst:GetAttribute(attrKey)
                        if attrVal ~= nil then
                            addCandidate(entry, attrVal)
                        end
                    end
                end
            end
        end
    end

    -- 3. Pindai slot UI di PlayerGui (ambil SEMUA TextLabel di dalam slot UUID)
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui then
        for _, guiObj in ipairs(playerGui:GetDescendants()) do
            if (not screenGui or not guiObj:IsDescendantOf(screenGui)) and isValidInstanceUUID(guiObj.Name) then
                local entry = ensureEntry(guiObj.Name)
                if entry then
                    for _, attrKey in ipairs({ "ItemName", "Name", "DisplayName", "Id", "ItemId" }) do
                        local attrVal = guiObj:GetAttribute(attrKey)
                        if attrVal ~= nil then
                            addCandidate(entry, attrVal)
                        end
                    end
                    for _, child in ipairs(guiObj:GetDescendants()) do
                        if child:IsA("TextLabel") and child.Text ~= "" then
                            addCandidate(entry, child.Text)
                        end
                    end
                end
            end
        end
    end

    local allEntries = {}
    for _, entry in pairs(entriesByUUID) do
        table.insert(allEntries, entry)
    end

    STATE.totalScannedItems = #allEntries
    STATE.lastEntries = allEntries
    refreshStats()
    return allEntries
end

local function collectAvailableUUIDs(targetItemName, quantityNeeded)
    local allEntries = collectAllInventoryEntries()
    local uuids = {}

    for _, entry in ipairs(allEntries) do
        if not entry.locked and matchesTargetEntry(entry, targetItemName) then
            table.insert(uuids, entry.uuid)
            if quantityNeeded and #uuids >= quantityNeeded then
                return uuids
            end
        end
    end

    return uuids
end

local function refreshStockMonitor()
    if STATE.destroyed then return end
    local allEntries = collectAllInventoryEntries()
    if STATE.destroyed or not stockLabel or not stockLabel.Parent then return end

    local evoCount = 0
    local sharkCount = 0

    for _, entry in ipairs(allEntries) do
        if not entry.locked then
            if matchesTargetEntry(entry, "Evolved Enchant Stone") then
                evoCount = evoCount + 1
            elseif matchesTargetEntry(entry, "Blob Shark") then
                sharkCount = sharkCount + 1
            end
        end
    end

    STATE.evoStock = evoCount
    STATE.blobSharkStock = sharkCount

    local limit = CONFIG.STOCK_WARNING_THRESHOLD
    local isEvoLow = STATE.evoStock < limit
    local isSharkLow = STATE.blobSharkStock < limit

    if isEvoLow or isSharkLow then
        stockLabel.Text = string.format("⚠️ LOW (<%d) | Evo: %d | Shark: %d", limit, STATE.evoStock, STATE.blobSharkStock)
        stockLabel.TextColor3 = Color3.fromRGB(255, 105, 105)
        stockBox.BackgroundColor3 = Color3.fromRGB(55, 22, 28)
        stockStroke.Color = Color3.fromRGB(220, 65, 75)
        miniLogoStroke.Color = Color3.fromRGB(239, 68, 68)

        local now = os.time()
        if (now - STATE.lastLowStockAlertTime) >= CONFIG.STOCK_ALERT_COOLDOWN then
            STATE.lastLowStockAlertTime = now
            task.spawn(function()
                apiCall("/api/stock/alert", "POST", {
                    warehouse = LocalPlayer.Name,
                    threshold = limit,
                    evo_stock = STATE.evoStock,
                    blob_shark_stock = STATE.blobSharkStock,
                    message = string.format(
                        "⚠️ PERINGATAN STOK AXYSTORE (%s)\nStok di bawah %d:\n• Evolved Enchant Stone: %d\n• Blob Shark: %d",
                        LocalPlayer.Name,
                        limit,
                        STATE.evoStock,
                        STATE.blobSharkStock
                    )
                })
            end)
        end
    else
        stockLabel.Text = string.format("Stok Aman | Evo: %d | Shark: %d", STATE.evoStock, STATE.blobSharkStock)
        stockLabel.TextColor3 = Color3.fromRGB(110, 231, 183)
        stockBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
        stockStroke.Color = Color3.fromRGB(45, 55, 78)
        miniLogoStroke.Color = STATE.enabled and Color3.fromRGB(56, 189, 248) or Color3.fromRGB(239, 68, 68)
        STATE.lastLowStockAlertTime = 0
    end
end

scanStockBtn.MouseButton1Click:Connect(function()
    scanStockBtn.Text = "Menghitung..."
    task.spawn(function()
        refreshStockMonitor()
        if not STATE.destroyed and scanStockBtn and scanStockBtn.Parent then
            scanStockBtn.Text = string.format("Terbaca %d ID!", STATE.totalScannedItems)
            if STATE.evoStock == 0 and STATE.blobSharkStock == 0 and STATE.totalScannedItems > 0 then
                updateStatus("0 cocok! Buka Tas/Barang 1x lalu klik Hitung Stok.", Color3.fromRGB(255, 205, 110))
            end
        end
        task.wait(2)
        if not STATE.destroyed and scanStockBtn and scanStockBtn.Parent then
            scanStockBtn.Text = "Hitung Stok"
        end
    end)
end)

-- Tombol Diagnostik: menampilkan & menyalin sampel ID item terbanyak ke clipboard
dumpIdBtn.MouseButton1Click:Connect(function()
    dumpIdBtn.Text = "..."
    task.spawn(function()
        local entries = collectAllInventoryEntries()
        local freq = {}
        local withDataCount = 0

        for _, entry in ipairs(entries) do
            if #entry.candidates > 0 then
                withDataCount = withDataCount + 1
                for _, cand in ipairs(entry.candidates) do
                    local key = tostring(cand)
                    local mapped = ITEM_ID_REGISTRY[key] or ITEM_ID_REGISTRY[string.lower(key)]
                    local label = mapped and (key .. " (" .. mapped .. ")") or key
                    freq[label] = (freq[label] or 0) + 1
                end
            end
        end

        local sorted = {}
        for k, count in pairs(freq) do
            table.insert(sorted, { label = k, count = count })
        end
        table.sort(sorted, function(a, b) return a.count > b.count end)

        local lines = {
            string.format("=== AXYSTORE INVENTORY DIAGNOSTIC (%s) ===", LocalPlayer.Name),
            string.format("Total UUID: %d | Punya Metadata: %d | Katalog: %d", #entries, withDataCount, REGISTRY_ENTRY_COUNT)
        }
        for i = 1, math.min(15, #sorted) do
            table.insert(lines, string.format("%d. %s = %dx", i, sorted[i].label, sorted[i].count))
        end

        local report = table.concat(lines, "\n")
        print(report)

        local clipFn = setclipboard or toclipboard or (syn and syn.write_clipboard)
        if type(clipFn) == "function" then
            pcall(clipFn, report)
        end

        if not STATE.destroyed then
            if #sorted > 0 then
                updateStatus(string.format("Top ID: %s (%dx) - disalin!", sorted[1].label, sorted[1].count), Color3.fromRGB(125, 211, 252))
            else
                updateStatus(string.format("%d UUID tanpa label. Buka Tas/Barang 1x!", #entries), Color3.fromRGB(255, 195, 110))
            end
            dumpIdBtn.Text = "OK"
            task.wait(2)
            if not STATE.destroyed and dumpIdBtn and dumpIdBtn.Parent then
                dumpIdBtn.Text = "Cek ID"
            end
        end
    end)
end)

-- ==========================================
-- 8. VALIDASI KESIAPAN PEMBELI & EKSEKUSI TRADE (TANPA TELEPORT)
-- ==========================================
local function findPlayerCaseInsensitive(username)
    if not username then return nil end
    local target = string.lower(tostring(username))
    for _, plr in ipairs(Players:GetPlayers()) do
        if string.lower(plr.Name) == target then
            return plr
        end
    end
    return nil
end

local function isBuyerFullyLoaded(buyerPlayer)
    if not buyerPlayer or not buyerPlayer.Parent then
        return false, "Belum masuk server"
    end

    local char = buyerPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if not hrp or not hum or hum.Health <= 0 then
        return false, "Karakter pembeli masih loading..."
    end

    local spawnTime = STATE.playerSpawnTimes[buyerPlayer.UserId]
    if not spawnTime then
        STATE.playerSpawnTimes[buyerPlayer.UserId] = os.clock()
        return false, "Menunggu layar pembeli stabil..."
    end

    local elapsedSinceSpawn = os.clock() - spawnTime
    if elapsedSinceSpawn < CONFIG.BUYER_LOAD_DELAY then
        local sisa = math.ceil(CONFIG.BUYER_LOAD_DELAY - elapsedSinceSpawn)
        return false, string.format("Pembeli baru masuk, tunggu %ds...", sisa)
    end

    return true, "Siap"
end

local function chunkUUIDs(uuidList, maxPerBatch)
    local batches = {}
    local currentBatch = {}
    for _, uuid in ipairs(uuidList) do
        table.insert(currentBatch, uuid)
        if #currentBatch >= maxPerBatch then
            table.insert(batches, currentBatch)
            currentBatch = {}
        end
    end
    if #currentBatch > 0 then
        table.insert(batches, currentBatch)
    end
    return batches
end

local function executeSingleTradeBatch(buyer, category, batchUUIDs, batchIndex, totalBatches)
    if STATE.destroyed then return false, "Script dihentikan" end

    if isTradeWindowOpen() then
        updateStatus("Menunggu layar trade lama tutup...", Color3.fromRGB(255, 210, 120))
        if not waitForTradeClose(CONFIG.TRADE_CLOSE_TIMEOUT) then
            return false, "Timeout layar trade sebelumnya"
        end
    end

    updateStatus(string.format("Request trade ke %s (%d/%d)...", buyer.Name, batchIndex, totalBatches), Color3.fromRGB(130, 200, 255))
    local reqOk, reqRes = invokeNet(CONFIG.REMOTES.REQUEST_TRADE, buyer)
    if not reqOk then
        return false, "Gagal Request Trade: " .. tostring(reqRes)
    end

    if not waitForTradeOpen(CONFIG.TRADE_OPEN_TIMEOUT) then
        return false, "Pembeli belum menekan Accept"
    end

    local insertedCount = 0
    for idx, uuid in ipairs(batchUUIDs) do
        if STATE.destroyed or not STATE.enabled then
            return false, "Dihentikan manual dari GUI"
        end
        if not isTradeWindowOpen() then
            return false, "Trade ditutup pembeli saat isi item"
        end

        updateStatus(string.format("Isi slot %d/%d (Kloter %d/%d)...", idx, #batchUUIDs, batchIndex, totalBatches), Color3.fromRGB(130, 200, 255))
        local addOk = invokeNet(CONFIG.REMOTES.ADD_ITEM, category, uuid)
        if addOk then
            insertedCount = insertedCount + 1
        end
        randomDelay(0.45, 0.85)
    end

    if insertedCount == 0 then
        return false, "Tidak ada item masuk slot"
    end

    randomDelay(0.9, 1.5)
    if STATE.destroyed or not isTradeWindowOpen() then
        return false, "Trade batal sebelum Accept"
    end

    invokeNet(CONFIG.REMOTES.ACCEPT_TRADE, true)
    randomDelay(1.3, 2.1)

    if STATE.destroyed or not isTradeWindowOpen() then
        return false, "Trade batal sebelum Confirm"
    end

    invokeNet(CONFIG.REMOTES.CONFIRM_TRADE)
    updateStatus(string.format("Menunggu confirm %s (%d/%d)...", buyer.Name, batchIndex, totalBatches), Color3.fromRGB(255, 220, 130))

    if not waitForTradeClose(CONFIG.TRADE_CLOSE_TIMEOUT) then
        return false, "Timeout pembeli confirm akhir"
    end

    return true, insertedCount
end

local function processOrder(order)
    if STATE.destroyed or not STATE.enabled or STATE.isProcessing then return end

    local buyer = findPlayerCaseInsensitive(order.buyer_username)
    if not buyer then
        return
    end

    local ready, loadMsg = isBuyerFullyLoaded(buyer)
    if not ready then
        updateStatus(buyer.Name .. ": " .. loadMsg, Color3.fromRGB(255, 220, 130))
        return
    end

    local orderKey = tostring(order.order_id)
    local nextAllowedTime = STATE.orderRetryTimers[orderKey] or 0
    if os.clock() < nextAllowedTime then
        return
    end

    local itemSpec = CONFIG.ITEM_MAP[order.item_code]
    if not itemSpec then
        updateStatus("Kode item tidak dikenal: " .. tostring(order.item_code), Color3.fromRGB(255, 130, 130))
        return
    end

    STATE.isProcessing = true
    local totalAmount = tonumber(order.amount) or 1

    if itemSpec.category == "Currency" then
        if CONFIG.REMOTES.ADD_TOKEN == "" then
            updateStatus("Remote Token Plaza belum diisi!", Color3.fromRGB(255, 130, 130))
            STATE.isProcessing = false
            return
        end
        invokeNet(CONFIG.REMOTES.REQUEST_TRADE, buyer)
        if waitForTradeOpen(CONFIG.TRADE_OPEN_TIMEOUT) then
            invokeNet(CONFIG.REMOTES.ADD_TOKEN, totalAmount)
            randomDelay(1.0, 1.6)
            invokeNet(CONFIG.REMOTES.ACCEPT_TRADE, true)
            randomDelay(1.3, 2.0)
            invokeNet(CONFIG.REMOTES.CONFIRM_TRADE)
            if waitForTradeClose(CONFIG.TRADE_CLOSE_TIMEOUT) then
                STATE.orderRetryTimers[orderKey] = nil
                apiCall("/api/orders/complete", "POST", {
                    order_id = order.order_id,
                    fulfilled_by = LocalPlayer.Name,
                    sent_amount = totalAmount,
                    status = "completed"
                })
                STATE.completedOrders = STATE.completedOrders + 1
                STATE.totalItemsSent = STATE.totalItemsSent + totalAmount
                refreshStats()
            end
        else
            STATE.orderRetryTimers[orderKey] = os.clock() + CONFIG.RETRY_COOLDOWN
            updateStatus(buyer.Name .. " belum acc, coba lagi 15d...", Color3.fromRGB(255, 210, 120))
        end
        STATE.isProcessing = false
        return
    end

    local allUUIDs = collectAvailableUUIDs(itemSpec.name, totalAmount)
    if #allUUIDs < totalAmount then
        updateStatus(string.format("STOK KURANG! %s (%d/%d)", itemSpec.name, #allUUIDs, totalAmount), Color3.fromRGB(255, 110, 110))
        apiCall("/api/orders/alert", "POST", {
            order_id = order.order_id,
            status = "out_of_stock",
            message = string.format("Stok %s di %s kurang (butuh %d, ada %d)", itemSpec.name, LocalPlayer.Name, totalAmount, #allUUIDs)
        })
        refreshStockMonitor()
        STATE.isProcessing = false
        return
    end

    local batches = chunkUUIDs(allUUIDs, CONFIG.MAX_SLOTS_PER_TRADE)
    local totalBatches = #batches
    local totalSent = 0

    for batchIdx, batchUUIDs in ipairs(batches) do
        if STATE.destroyed or not STATE.enabled then
            refreshStockMonitor()
            STATE.isProcessing = false
            return
        end

        local currentBuyer = findPlayerCaseInsensitive(order.buyer_username)
        if not currentBuyer then
            if totalSent > 0 then
                updateStatus(string.format("Pembeli DC di kloter %d/%d (%d/%d)", batchIdx, totalBatches, totalSent, totalAmount), Color3.fromRGB(255, 180, 100))
                apiCall("/api/orders/partial", "POST", {
                    order_id = order.order_id,
                    sent_amount = totalSent,
                    remaining_amount = totalAmount - totalSent,
                    status = "partial_disconnected"
                })
            else
                updateStatus("Pembeli keluar sebelum trade, menunggu masuk lagi...", Color3.fromRGB(255, 210, 120))
            end
            refreshStockMonitor()
            STATE.isProcessing = false
            return
        end

        local ok, res = executeSingleTradeBatch(currentBuyer, itemSpec.category, batchUUIDs, batchIdx, totalBatches)
        if not ok then
            STATE.orderRetryTimers[orderKey] = os.clock() + CONFIG.RETRY_COOLDOWN

            if totalSent > 0 then
                updateStatus("Terhenti sebagian: " .. tostring(res), Color3.fromRGB(255, 140, 110))
                apiCall("/api/orders/partial", "POST", {
                    order_id = order.order_id,
                    sent_amount = totalSent,
                    remaining_amount = totalAmount - totalSent,
                    status = "partial_error"
                })
            else
                updateStatus(string.format("%s (%s), ulang 15d...", currentBuyer.Name, tostring(res)), Color3.fromRGB(255, 210, 120))
            end

            refreshStockMonitor()
            STATE.isProcessing = false
            return
        end

        totalSent = totalSent + res
    end

    STATE.orderRetryTimers[orderKey] = nil
    apiCall("/api/orders/complete", "POST", {
        order_id = order.order_id,
        fulfilled_by = LocalPlayer.Name,
        sent_amount = totalSent,
        status = "completed"
    })

    STATE.completedOrders = STATE.completedOrders + 1
    STATE.totalItemsSent = STATE.totalItemsSent + totalSent
    refreshStats()
    refreshStockMonitor()
    updateStatus(string.format("Selesai kirim %dx %s ke %s!", totalSent, itemSpec.name, buyer.Name), Color3.fromRGB(120, 255, 170))
    STATE.isProcessing = false
end

-- ==========================================
-- 9. MAIN LOOP (ORDER POLLING & STOCK MONITOR)
-- ==========================================
initAntiAFK()
initAutoReconnect()

task.spawn(function()
    task.wait(2)
    if not STATE.destroyed then
        refreshStockMonitor()
    end
end)

task.spawn(function()
    while not STATE.destroyed and task.wait(CONFIG.STOCK_SCAN_INTERVAL) do
        if STATE.destroyed then break end
        if not STATE.isProcessing then
            refreshStockMonitor()
        end
    end
end)

task.spawn(function()
    while not STATE.destroyed and task.wait(CONFIG.POLL_INTERVAL) do
        if STATE.destroyed then break end
        if STATE.enabled and not STATE.isProcessing then
            local data = apiCall("/api/orders/pending?warehouse=" .. LocalPlayer.Name, "GET")
            if data and data.orders and #data.orders > 0 then
                for _, order in ipairs(data.orders) do
                    if STATE.destroyed or not STATE.enabled then break end
                    processOrder(order)
                    randomDelay(1.5, 2.5)
                end
            else
                updateStatus("Standby menunggu order...", Color3.fromRGB(148, 226, 213))
            end
        end
    end
end)
