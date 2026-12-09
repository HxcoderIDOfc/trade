--[[
  © 2026 axystore - All Rights Reserved
  AXYSTORE SAFE v2.8 (MULTI-PAGE: AUTO + MANUAL KIRIM + CEK ENCHANT)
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
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- 1. KONFIGURASI UTAMA & PENYIMPANAN LOKAL
-- ==========================================
local CONFIG_FILE = "axystore_server_config.json"

local CONFIG = {
    SERVER_URL = "http://159.65.89.72:2002",
    API_KEY = "AXYSTORE_SECRET_KEY_2026",

    LOGO_ASSET_ID = "rbxthumb://type=Asset&id=76664506737863&w=150&h=150",

    POLL_INTERVAL = 8,
    MAX_SLOTS_PER_TRADE = 20,

    BUYER_LOAD_DELAY = 8,
    TRADE_OPEN_TIMEOUT = 30,
    TRADE_CLOSE_TIMEOUT = 40,
    RETRY_COOLDOWN = 15,

    AUTO_RECONNECT = true,

    STOCK_WARNING_THRESHOLD = 100,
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

    -- Daftar item untuk dropdown Manual Kirim
    MANUAL_ITEMS = {
        { code = "evolved_enchant_stone", label = "Evolved Enchant Stone", category = "Enchant Stones", name = "Evolved Enchant Stone" },
        { code = "super_enchant_stone",   label = "Super Enchant Stone",   category = "Enchant Stones", name = "Super Enchant Stone" },
        { code = "enchant_stone",         label = "Enchant Stone",         category = "Enchant Stones", name = "Enchant Stone" },
        { code = "runic_enchant_stone",   label = "Runic Enchant Stone",   category = "Enchant Stones", name = "Runic Enchant Stone" },
        { code = "candy_enchant_stone",   label = "Candy Enchant Stone",   category = "Enchant Stones", name = "Candy Enchant Stone" },
        { code = "eggy_enchant_stone",    label = "Eggy Enchant Stone",    category = "Enchant Stones", name = "Eggy Enchant Stone" },
        { code = "blob_shark",            label = "Blob Shark",            category = "Fish",           name = "Blob Shark" },
        { code = "blob",                  label = "Blob",                  category = "Fish",           name = "Blob" },
    },

    ITEM_ALIASES = {
        ["Enchant Stone"] = {
            "enchant stone", "enchant_stone", "enchantstone",
            "batu ajaib", "batu pesona", "batu sihir", "batu enchant"
        },
        ["Super Enchant Stone"] = {
            "super enchant stone", "super_enchant_stone", "superenchantstone",
            "batu ajaib super", "batu pesona super", "batu super enchant"
        },
        ["Evolved Enchant Stone"] = {
            "evolved enchant stone", "evolved_enchant_stone", "evolvedenchantstone",
            "evolved stone", "evolvedstone", "evo stone",
            "batu ajaib yang telah berevolusi", "batu ajaib berevolusi", "batu ajaib evolusi",
            "batu pesona yang telah berevolusi", "batu pesona berevolusi", "batu pesona evolusi",
            "batu evolved enchant", "pesona berevolusi"
        },
        ["Runic Enchant Stone"] = {
            "runic enchant stone", "runic_enchant_stone", "runicenchantstone",
            "batu ajaib runik", "batu ajaib rune", "batu pesona runik", "batu pesona rune"
        },
        ["Candy Enchant Stone"] = {
            "candy enchant stone", "candy_enchant_stone", "candyenchantstone",
            "batu ajaib permen", "batu pesona permen"
        },
        ["Eggy Enchant Stone"] = {
            "eggy enchant stone", "eggy_enchant_stone", "eggyenchantstone",
            "batu ajaib telur", "batu pesona telur"
        },
        ["Blob"] = {
            "blob", "ikan blob", "gumpalan"
        },
        ["Blob Shark"] = {
            "blob shark", "blob_shark", "blobshark",
            "hiu blob", "hiu gumpal", "hiu gumpalan", "ikan hiu blob"
        },
    },

    -- Kata kunci nama Enchant Joran Fish It (EN & ID) untuk fitur Cek Enchant
    KNOWN_ROD_ENCHANTS = {
        "leprechaun", "mutated", "big", "empowered", "lucky", "glistening",
        "reeler", "stormhunter", "prismatic", "cursed", "xperienced",
        "stargazer", "gold digger", "secret hunter", "perfection",
        "mutation hunter", "fairy hunter", "shiny hunter", "abyssal",
        "divine", "mythic", "legendary", "pesona", "enchanted"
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
    isScanning = false,
    activePage = "auto", -- "auto" | "manual" | "enchant"
    selectedPlayerName = nil,
    selectedItemIndex = 1,
    completedOrders = 0,
    totalItemsSent = 0,
    totalScannedItems = 0,
    evoStock = 0,
    blobSharkStock = 0,
    lastLowStockAlertTime = 0,
    inventoryCache = {},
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
-- 2. HTTP REQUEST WRAPPER
-- ==========================================
local httpRequest = request or http_request or (syn and syn.request)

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
-- 3. PEMBUATAN FLOATING GUI MULTI-HALAMAN (PROTECTED gethui)
-- ==========================================
local guiParent = (type(gethui) == "function" and gethui())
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
mainFrame.Size = UDim2.new(0, 276, 0, 344)
mainFrame.Position = UDim2.new(0.03, 0, 0.12, 0)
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

-- Header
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
headerLogo.Image = CONFIG.LOGO_ASSET_ID
headerLogo.Parent = header

local headerLogoCorner = Instance.new("UICorner")
headerLogoCorner.CornerRadius = UDim.new(0, 6)
headerLogoCorner.Parent = headerLogo

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -100, 1, 0)
titleLabel.Position = UDim2.new(0, 36, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "AXYSTORE SAFE v2.8"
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

-- Mini Logo Button saat di-minimize
local miniLogoBtn = Instance.new("ImageButton")
miniLogoBtn.Name = "MiniLogoButton"
miniLogoBtn.Size = UDim2.new(0, 54, 0, 54)
miniLogoBtn.Position = UDim2.new(0.03, 0, 0.12, 0)
miniLogoBtn.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
miniLogoBtn.BorderSizePixel = 0
miniLogoBtn.ScaleType = Enum.ScaleType.Crop
miniLogoBtn.Image = CONFIG.LOGO_ASSET_ID
miniLogoBtn.Visible = false
miniLogoBtn.Parent = screenGui

local miniLogoCorner = Instance.new("UICorner")
miniLogoCorner.CornerRadius = UDim.new(0, 14)
miniLogoCorner.Parent = miniLogoBtn

local miniLogoStroke = Instance.new("UIStroke")
miniLogoStroke.Color = Color3.fromRGB(56, 189, 248)
miniLogoStroke.Thickness = 2.2
miniLogoStroke.Parent = miniLogoBtn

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

-- ==========================================
-- NAVIGASI TAB HALAMAN (AUTO | KIRIM | CEK ENCHANT)
-- ==========================================
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 26)
tabBar.Position = UDim2.new(0, 10, 0, 39)
tabBar.BackgroundColor3 = Color3.fromRGB(22, 26, 39)
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame

local tabBarCorner = Instance.new("UICorner")
tabBarCorner.CornerRadius = UDim.new(0, 7)
tabBarCorner.Parent = tabBar

local function createTabButton(text, posScale, widthScale)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(widthScale, -4, 1, -4)
    btn.Position = UDim2.new(posScale, 2, 0, 2)
    btn.BackgroundColor3 = Color3.fromRGB(22, 26, 39)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(160, 175, 205)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = tabBar

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn
    return btn
end

local tabAutoBtn    = createTabButton("Auto & Server", 0,     0.34)
local tabManualBtn  = createTabButton("Kirim Manual",  0.34,  0.33)
local tabEnchantBtn = createTabButton("Cek Enchant",   0.67,  0.33)

local function createPageFrame()
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 250)
    f.Position = UDim2.new(0, 0, 0, 68)
    f.BackgroundTransparency = 1
    f.Visible = false
    f.Parent = mainFrame
    return f
end

local pageAuto    = createPageFrame()
local pageManual  = createPageFrame()
local pageEnchant = createPageFrame()

-- ==========================================
-- HALAMAN 1: AUTO & SERVER
-- ==========================================
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 28)
toggleBtn.Position = UDim2.new(0, 10, 0, 2)
toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
toggleBtn.Text = "AUTO-TRADE: AKTIF (AMAN)"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 11
toggleBtn.Parent = pageAuto

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 7)
toggleCorner.Parent = toggleBtn

local stockBox = Instance.new("Frame")
stockBox.Size = UDim2.new(1, -20, 0, 24)
stockBox.Position = UDim2.new(0, 10, 0, 35)
stockBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
stockBox.BorderSizePixel = 0
stockBox.Parent = pageAuto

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
stockLabel.Text = "Stok: Buka Tas 1x lalu klik [Hitung Stok]"
stockLabel.TextColor3 = Color3.fromRGB(125, 211, 252)
stockLabel.Font = Enum.Font.GothamBold
stockLabel.TextSize = 10
stockLabel.TextXAlignment = Enum.TextXAlignment.Left
stockLabel.Parent = stockBox

local statusBox = Instance.new("Frame")
statusBox.Size = UDim2.new(1, -20, 0, 38)
statusBox.Position = UDim2.new(0, 10, 0, 64)
statusBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
statusBox.BorderSizePixel = 0
statusBox.Parent = pageAuto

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
statusLabel.TextSize = 10
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Parent = statusBox

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -20, 0, 16)
statsLabel.Position = UDim2.new(0, 10, 0, 105)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = string.format("Akun: %s | Terbaca: 0 ID | Terkirim: 0", LocalPlayer.Name)
statsLabel.TextColor3 = Color3.fromRGB(180, 190, 215)
statsLabel.Font = Enum.Font.Gotham
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = pageAuto

local serverBox = Instance.new("Frame")
serverBox.Size = UDim2.new(1, -20, 0, 74)
serverBox.Position = UDim2.new(0, 10, 0, 124)
serverBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
serverBox.BorderSizePixel = 0
serverBox.Parent = pageAuto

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
urlInput.Size = UDim2.new(1, -68, 0, 23)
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
saveUrlBtn.Size = UDim2.new(0, 54, 0, 23)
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
keyInput.Size = UDim2.new(1, -68, 0, 23)
keyInput.Position = UDim2.new(0, 6, 0, 46)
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
pingBtn.Size = UDim2.new(0, 54, 0, 23)
pingBtn.Position = UDim2.new(1, -58, 0, 46)
pingBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
pingBtn.Text = "Tes"
pingBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
pingBtn.Font = Enum.Font.GothamBold
pingBtn.TextSize = 10
pingBtn.Parent = serverBox

local pingCorner = Instance.new("UICorner")
pingCorner.CornerRadius = UDim.new(0, 5)
pingCorner.Parent = pingBtn

local scanStockBtn = Instance.new("TextButton")
scanStockBtn.Size = UDim2.new(1, -86, 0, 26)
scanStockBtn.Position = UDim2.new(0, 10, 0, 204)
scanStockBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
scanStockBtn.Text = "Hitung Stok"
scanStockBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
scanStockBtn.Font = Enum.Font.GothamBold
scanStockBtn.TextSize = 11
scanStockBtn.Parent = pageAuto

local scanStockCorner = Instance.new("UICorner")
scanStockCorner.CornerRadius = UDim.new(0, 6)
scanStockCorner.Parent = scanStockBtn

local dumpIdBtn = Instance.new("TextButton")
dumpIdBtn.Size = UDim2.new(0, 62, 0, 26)
dumpIdBtn.Position = UDim2.new(1, -72, 0, 204)
dumpIdBtn.BackgroundColor3 = Color3.fromRGB(55, 65, 95)
dumpIdBtn.Text = "Cek UI"
dumpIdBtn.TextColor3 = Color3.fromRGB(186, 230, 253)
dumpIdBtn.Font = Enum.Font.GothamBold
dumpIdBtn.TextSize = 10
dumpIdBtn.Parent = pageAuto

local dumpIdCorner = Instance.new("UICorner")
dumpIdCorner.CornerRadius = UDim.new(0, 6)
dumpIdCorner.Parent = dumpIdBtn

-- ==========================================
-- HALAMAN 2: KIRIM MANUAL (DROPDOWN PLAYER & ITEM + NOMINAL CUSTOM)
-- ==========================================
local manualPlayerLbl = Instance.new("TextLabel")
manualPlayerLbl.Size = UDim2.new(1, -20, 0, 14)
manualPlayerLbl.Position = UDim2.new(0, 10, 0, 2)
manualPlayerLbl.BackgroundTransparency = 1
manualPlayerLbl.Text = "1. Pilih Player Tujuan:"
manualPlayerLbl.TextColor3 = Color3.fromRGB(165, 185, 220)
manualPlayerLbl.Font = Enum.Font.GothamBold
manualPlayerLbl.TextSize = 10
manualPlayerLbl.TextXAlignment = Enum.TextXAlignment.Left
manualPlayerLbl.Parent = pageManual

local playerDropBtn = Instance.new("TextButton")
playerDropBtn.Size = UDim2.new(1, -84, 0, 28)
playerDropBtn.Position = UDim2.new(0, 10, 0, 18)
playerDropBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
playerDropBtn.Text = "  -- Pilih Player --  ▼"
playerDropBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
playerDropBtn.Font = Enum.Font.GothamSemibold
playerDropBtn.TextSize = 10
playerDropBtn.TextXAlignment = Enum.TextXAlignment.Left
playerDropBtn.ClipsDescendants = true
playerDropBtn.Parent = pageManual

local playerDropCorner = Instance.new("UICorner")
playerDropCorner.CornerRadius = UDim.new(0, 6)
playerDropCorner.Parent = playerDropBtn

local playerDropStroke = Instance.new("UIStroke")
playerDropStroke.Color = Color3.fromRGB(56, 189, 248)
playerDropStroke.Thickness = 1
playerDropStroke.Parent = playerDropBtn

local refreshPlayerBtn = Instance.new("TextButton")
refreshPlayerBtn.Size = UDim2.new(0, 60, 0, 28)
refreshPlayerBtn.Position = UDim2.new(1, -70, 0, 18)
refreshPlayerBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
refreshPlayerBtn.Text = "Refresh"
refreshPlayerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshPlayerBtn.Font = Enum.Font.GothamBold
refreshPlayerBtn.TextSize = 10
refreshPlayerBtn.Parent = pageManual

local refreshPlayerCorner = Instance.new("UICorner")
refreshPlayerCorner.CornerRadius = UDim.new(0, 6)
refreshPlayerCorner.Parent = refreshPlayerBtn

local manualItemLbl = Instance.new("TextLabel")
manualItemLbl.Size = UDim2.new(1, -20, 0, 14)
manualItemLbl.Position = UDim2.new(0, 10, 0, 52)
manualItemLbl.BackgroundTransparency = 1
manualItemLbl.Text = "2. Pilih Item yang Dikirim:"
manualItemLbl.TextColor3 = Color3.fromRGB(165, 185, 220)
manualItemLbl.Font = Enum.Font.GothamBold
manualItemLbl.TextSize = 10
manualItemLbl.TextXAlignment = Enum.TextXAlignment.Left
manualItemLbl.Parent = pageManual

local itemDropBtn = Instance.new("TextButton")
itemDropBtn.Size = UDim2.new(1, -20, 0, 28)
itemDropBtn.Position = UDim2.new(0, 10, 0, 68)
itemDropBtn.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
itemDropBtn.Text = "  Evolved Enchant Stone  ▼"
itemDropBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
itemDropBtn.Font = Enum.Font.GothamSemibold
itemDropBtn.TextSize = 10
itemDropBtn.TextXAlignment = Enum.TextXAlignment.Left
itemDropBtn.ClipsDescendants = true
itemDropBtn.Parent = pageManual

local itemDropCorner = Instance.new("UICorner")
itemDropCorner.CornerRadius = UDim.new(0, 6)
itemDropCorner.Parent = itemDropBtn

local itemDropStroke = Instance.new("UIStroke")
itemDropStroke.Color = Color3.fromRGB(56, 189, 248)
itemDropStroke.Thickness = 1
itemDropStroke.Parent = itemDropBtn

local manualQtyLbl = Instance.new("TextLabel")
manualQtyLbl.Size = UDim2.new(1, -20, 0, 14)
manualQtyLbl.Position = UDim2.new(0, 10, 0, 102)
manualQtyLbl.BackgroundTransparency = 1
manualQtyLbl.Text = "3. Nominal Custom (Otomatis kloter 20 slot):"
manualQtyLbl.TextColor3 = Color3.fromRGB(165, 185, 220)
manualQtyLbl.Font = Enum.Font.GothamBold
manualQtyLbl.TextSize = 10
manualQtyLbl.TextXAlignment = Enum.TextXAlignment.Left
manualQtyLbl.Parent = pageManual

local customQtyInput = Instance.new("TextBox")
customQtyInput.Size = UDim2.new(0, 110, 0, 30)
customQtyInput.Position = UDim2.new(0, 10, 0, 118)
customQtyInput.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
customQtyInput.Text = "1"
customQtyInput.PlaceholderText = "Jumlah..."
customQtyInput.TextColor3 = Color3.fromRGB(245, 250, 255)
customQtyInput.PlaceholderColor3 = Color3.fromRGB(110, 120, 145)
customQtyInput.Font = Enum.Font.GothamBold
customQtyInput.TextSize = 12
customQtyInput.ClearTextOnFocus = false
customQtyInput.Parent = pageManual

local customQtyCorner = Instance.new("UICorner")
customQtyCorner.CornerRadius = UDim.new(0, 6)
customQtyCorner.Parent = customQtyInput

local customQtyStroke = Instance.new("UIStroke")
customQtyStroke.Color = Color3.fromRGB(65, 80, 115)
customQtyStroke.Thickness = 1
customQtyStroke.Parent = customQtyInput

local manualSendBtn = Instance.new("TextButton")
manualSendBtn.Size = UDim2.new(1, -136, 0, 30)
manualSendBtn.Position = UDim2.new(0, 126, 0, 118)
manualSendBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
manualSendBtn.Text = "KIRIM SEKARANG"
manualSendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
manualSendBtn.Font = Enum.Font.GothamBold
manualSendBtn.TextSize = 11
manualSendBtn.Parent = pageManual

local manualSendCorner = Instance.new("UICorner")
manualSendCorner.CornerRadius = UDim.new(0, 6)
manualSendCorner.Parent = manualSendBtn

local manualStatusBox = Instance.new("Frame")
manualStatusBox.Size = UDim2.new(1, -20, 0, 74)
manualStatusBox.Position = UDim2.new(0, 10, 0, 155)
manualStatusBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
manualStatusBox.BorderSizePixel = 0
manualStatusBox.Parent = pageManual

local manualStatusCorner = Instance.new("UICorner")
manualStatusCorner.CornerRadius = UDim.new(0, 7)
manualStatusCorner.Parent = manualStatusBox

local manualStatusLabel = Instance.new("TextLabel")
manualStatusLabel.Size = UDim2.new(1, -12, 1, -8)
manualStatusLabel.Position = UDim2.new(0, 6, 0, 4)
manualStatusLabel.BackgroundTransparency = 1
manualStatusLabel.Text = "Siap kirim manual. Pilih player & item, isi nominal lalu klik KIRIM SEKARANG."
manualStatusLabel.TextColor3 = Color3.fromRGB(148, 226, 213)
manualStatusLabel.Font = Enum.Font.GothamMedium
manualStatusLabel.TextSize = 10
manualStatusLabel.TextWrapped = true
manualStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
manualStatusLabel.TextYAlignment = Enum.TextYAlignment.Top
manualStatusLabel.Parent = manualStatusBox

-- Overlay Dropdown Menu (Mengambang di atas halaman Manual)
local dropdownOverlay = Instance.new("Frame")
dropdownOverlay.Name = "DropdownOverlay"
dropdownOverlay.Size = UDim2.new(1, -20, 0, 145)
dropdownOverlay.Position = UDim2.new(0, 10, 0, 50)
dropdownOverlay.BackgroundColor3 = Color3.fromRGB(20, 24, 38)
dropdownOverlay.BorderSizePixel = 0
dropdownOverlay.Visible = false
dropdownOverlay.ZIndex = 40
dropdownOverlay.Parent = pageManual

local dropOverlayCorner = Instance.new("UICorner")
dropOverlayCorner.CornerRadius = UDim.new(0, 8)
dropOverlayCorner.Parent = dropdownOverlay

local dropOverlayStroke = Instance.new("UIStroke")
dropOverlayStroke.Color = Color3.fromRGB(56, 189, 248)
dropOverlayStroke.Thickness = 1.4
dropOverlayStroke.Parent = dropdownOverlay

local dropdownScroll = Instance.new("ScrollingFrame")
dropdownScroll.Size = UDim2.new(1, -8, 1, -8)
dropdownScroll.Position = UDim2.new(0, 4, 0, 4)
dropdownScroll.BackgroundTransparency = 1
dropdownScroll.BorderSizePixel = 0
dropdownScroll.ScrollBarThickness = 4
dropdownScroll.ScrollBarImageColor3 = Color3.fromRGB(56, 189, 248)
dropdownScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
dropdownScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
dropdownScroll.ZIndex = 41
dropdownScroll.Parent = dropdownOverlay

local dropdownListLayout = Instance.new("UIListLayout")
dropdownListLayout.SortOrder = Enum.SortOrder.LayoutOrder
dropdownListLayout.Padding = UDim.new(0, 3)
dropdownListLayout.Parent = dropdownScroll

-- ==========================================
-- HALAMAN 3: CEK ENCHANT (REFRESH & CEK)
-- ==========================================
local enchantHeaderLbl = Instance.new("TextLabel")
enchantHeaderLbl.Size = UDim2.new(1, -20, 0, 16)
enchantHeaderLbl.Position = UDim2.new(0, 10, 0, 2)
enchantHeaderLbl.BackgroundTransparency = 1
enchantHeaderLbl.Text = "Cek Enchant Stone & Status Enchant UI:"
enchantHeaderLbl.TextColor3 = Color3.fromRGB(165, 185, 220)
enchantHeaderLbl.Font = Enum.Font.GothamBold
enchantHeaderLbl.TextSize = 10
enchantHeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
enchantHeaderLbl.Parent = pageEnchant

local enchantRefreshBtn = Instance.new("TextButton")
enchantRefreshBtn.Size = UDim2.new(0.48, -12, 0, 28)
enchantRefreshBtn.Position = UDim2.new(0, 10, 0, 22)
enchantRefreshBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
enchantRefreshBtn.Text = "Refresh"
enchantRefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
enchantRefreshBtn.Font = Enum.Font.GothamBold
enchantRefreshBtn.TextSize = 11
enchantRefreshBtn.Parent = pageEnchant

local enchantRefreshCorner = Instance.new("UICorner")
enchantRefreshCorner.CornerRadius = UDim.new(0, 6)
enchantRefreshCorner.Parent = enchantRefreshBtn

local enchantCheckBtn = Instance.new("TextButton")
enchantCheckBtn.Size = UDim2.new(0.52, -12, 0, 28)
enchantCheckBtn.Position = UDim2.new(0.48, 2, 0, 22)
enchantCheckBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
enchantCheckBtn.Text = "Cek"
enchantCheckBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
enchantCheckBtn.Font = Enum.Font.GothamBold
enchantCheckBtn.TextSize = 11
enchantCheckBtn.Parent = pageEnchant

local enchantCheckCorner = Instance.new("UICorner")
enchantCheckCorner.CornerRadius = UDim.new(0, 6)
enchantCheckCorner.Parent = enchantCheckBtn

local enchantResultBox = Instance.new("Frame")
enchantResultBox.Size = UDim2.new(1, -20, 0, 174)
enchantResultBox.Position = UDim2.new(0, 10, 0, 56)
enchantResultBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
enchantResultBox.BorderSizePixel = 0
enchantResultBox.Parent = pageEnchant

local enchantResultCorner = Instance.new("UICorner")
enchantResultCorner.CornerRadius = UDim.new(0, 7)
enchantResultCorner.Parent = enchantResultBox

local enchantResultStroke = Instance.new("UIStroke")
enchantResultStroke.Color = Color3.fromRGB(45, 55, 78)
enchantResultStroke.Thickness = 1
enchantResultStroke.Parent = enchantResultBox

local enchantScroll = Instance.new("ScrollingFrame")
enchantScroll.Size = UDim2.new(1, -10, 1, -10)
enchantScroll.Position = UDim2.new(0, 5, 0, 5)
enchantScroll.BackgroundTransparency = 1
enchantScroll.BorderSizePixel = 0
enchantScroll.ScrollBarThickness = 4
enchantScroll.ScrollBarImageColor3 = Color3.fromRGB(56, 189, 248)
enchantScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
enchantScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
enchantScroll.Parent = enchantResultBox

local enchantResultLabel = Instance.new("TextLabel")
enchantResultLabel.Size = UDim2.new(1, -6, 0, 0)
enchantResultLabel.AutomaticSize = Enum.AutomaticSize.Y
enchantResultLabel.BackgroundTransparency = 1
enchantResultLabel.Text = "Tekan [Refresh] untuk menyegarkan data UI, lalu tekan [Cek] untuk melihat rincian semua Enchant Stone & status Enchant yang terdeteksi."
enchantResultLabel.TextColor3 = Color3.fromRGB(215, 228, 250)
enchantResultLabel.Font = Enum.Font.GothamMedium
enchantResultLabel.TextSize = 10
enchantResultLabel.TextWrapped = true
enchantResultLabel.TextXAlignment = Enum.TextXAlignment.Left
enchantResultLabel.TextYAlignment = Enum.TextYAlignment.Top
enchantResultLabel.Parent = enchantScroll

-- Footer Copyright
local copyrightLabel = Instance.new("TextLabel")
copyrightLabel.Name = "CopyrightLabel"
copyrightLabel.Size = UDim2.new(1, -20, 0, 18)
copyrightLabel.Position = UDim2.new(0, 10, 1, -22)
copyrightLabel.BackgroundTransparency = 1
copyrightLabel.Text = "© 2026 axystore • All Rights Reserved"
copyrightLabel.TextColor3 = Color3.fromRGB(130, 142, 172)
copyrightLabel.Font = Enum.Font.GothamSemibold
copyrightLabel.TextSize = 10
copyrightLabel.TextXAlignment = Enum.TextXAlignment.Center
copyrightLabel.Parent = mainFrame

-- ==========================================
-- 4. SWITCH TAB HALAMAN & HELPER STATUS
-- ==========================================
local currentDropdownMode = nil -- nil | "player" | "item"

local function closeDropdown()
    currentDropdownMode = nil
    dropdownOverlay.Visible = false
end

local function switchPage(pageName)
    STATE.activePage = pageName
    closeDropdown()

    pageAuto.Visible    = (pageName == "auto")
    pageManual.Visible  = (pageName == "manual")
    pageEnchant.Visible = (pageName == "enchant")

    local activeBg   = Color3.fromRGB(37, 99, 235)
    local inactiveBg = Color3.fromRGB(22, 26, 39)
    local activeTxt  = Color3.fromRGB(255, 255, 255)
    local inactiveTxt = Color3.fromRGB(160, 175, 205)

    tabAutoBtn.BackgroundColor3    = (pageName == "auto") and activeBg or inactiveBg
    tabAutoBtn.TextColor3          = (pageName == "auto") and activeTxt or inactiveTxt

    tabManualBtn.BackgroundColor3  = (pageName == "manual") and activeBg or inactiveBg
    tabManualBtn.TextColor3        = (pageName == "manual") and activeTxt or inactiveTxt

    tabEnchantBtn.BackgroundColor3 = (pageName == "enchant") and activeBg or inactiveBg
    tabEnchantBtn.TextColor3       = (pageName == "enchant") and activeTxt or inactiveTxt
end

tabAutoBtn.MouseButton1Click:Connect(function() switchPage("auto") end)
tabManualBtn.MouseButton1Click:Connect(function() switchPage("manual") end)
tabEnchantBtn.MouseButton1Click:Connect(function() switchPage("enchant") end)

switchPage("auto")

local function updateStatus(msg, color)
    if STATE.destroyed then return end
    local c = color or Color3.fromRGB(148, 226, 213)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = "Status: " .. msg
        statusLabel.TextColor3 = c
    end
    if manualStatusLabel and manualStatusLabel.Parent then
        manualStatusLabel.Text = msg
        manualStatusLabel.TextColor3 = c
    end
end

local function refreshStats()
    if STATE.destroyed or not statsLabel or not statsLabel.Parent then return end
    local count = 0
    for _ in pairs(STATE.inventoryCache) do
        count = count + 1
    end
    STATE.totalScannedItems = count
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
        toggleBtn.Text = "AUTO-TRADE: AKTIF (AMAN)"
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
-- 5. HELPER JEDA ACAK, REMOTE & SAFE ANTI-AFK
-- ==========================================
local function randomDelay(minSec, maxSec)
    local duration = minSec + (math.random() * (maxSec - minSec))
    task.wait(duration)
end

local function getNetFolder()
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local index = packages and packages:FindFirstChild("_Index")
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

local function performSafeAntiAFK()
    if STATE.destroyed then return end
    pcall(function()
        local cam = Workspace.CurrentCamera
        if cam then
            local orig = cam.CFrame
            cam.CFrame = orig * CFrame.Angles(0, math.rad(0.05), 0)
            task.wait(0.05)
            cam.CFrame = orig
        end
    end)
end

local function initAntiAFK()
    addConn(LocalPlayer.Idled:Connect(function()
        performSafeAntiAFK()
    end))

    task.spawn(function()
        while not STATE.destroyed and task.wait(math.random(540, 720)) do
            if STATE.destroyed then break end
            performSafeAntiAFK()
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
-- 7. PASSIVE UI CACHE + AUTO-SCROLL BACKPACK SCANNER (100% ANTI-KICK)
-- ==========================================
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

local function cleanText(str)
    local s = tostring(str or ""):gsub("<[^>]+>", "")
    s = s:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1")
    return s
end

local function matchesSingleCandidate(rawCandidate, targetCanonicalName)
    if rawCandidate == nil then return false end
    local strVal = cleanText(rawCandidate)
    if strVal == "" then return false end

    local checkLower = string.lower(strVal)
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

local function upsertCachedEntry(uuid)
    if not isValidInstanceUUID(uuid) then return nil end
    local entry = STATE.inventoryCache[uuid]
    if not entry then
        entry = {
            uuid = uuid,
            candidates = {},
            seenCand = {},
            locked = false,
        }
        STATE.inventoryCache[uuid] = entry
    end
    return entry
end

local function addCandidateToEntry(entry, val)
    if not entry or val == nil then return end
    local s = cleanText(val)
    if s == "" or isValidInstanceUUID(s) then return end
    if not entry.seenCand[s] then
        entry.seenCand[s] = true
        table.insert(entry.candidates, s)
    end
end

local function inspectSingleGuiCard(guiObj)
    if not guiObj or (screenGui and guiObj:IsDescendantOf(screenGui)) then return nil end

    local attrUUID = guiObj:GetAttribute("UUID") or guiObj:GetAttribute("Uuid") or guiObj:GetAttribute("uuid")
    local resolvedUUID = isValidInstanceUUID(guiObj.Name) and guiObj.Name
        or (isValidInstanceUUID(attrUUID) and attrUUID or nil)

    if not resolvedUUID then return nil end

    local entry = upsertCachedEntry(resolvedUUID)
    if not entry then return nil end

    if guiObj:GetAttribute("Favorited") == true or guiObj:GetAttribute("Locked") == true or guiObj:GetAttribute("Equipped") == true then
        entry.locked = true
    end

    for _, attrKey in ipairs({ "ItemName", "Name", "DisplayName", "Id", "ItemId", "Title" }) do
        local attrVal = guiObj:GetAttribute(attrKey)
        if attrVal ~= nil then
            addCandidateToEntry(entry, attrVal)
        end
    end

    for _, child in ipairs(guiObj:GetDescendants()) do
        if child:IsA("TextLabel") and child.Text ~= "" then
            addCandidateToEntry(entry, child.Text)
        end
    end

    return entry
end

local function extractPacketItems(tbl, depth)
    if type(tbl) ~= "table" or (depth or 0) > 4 then return end

    local uid = tbl.UUID or tbl.Uuid or tbl.uuid or tbl.Guid or tbl.GUID
    if isValidInstanceUUID(uid) then
        local entry = upsertCachedEntry(uid)
        if entry then
            if tbl.Favorited == true or tbl.favorited == true or tbl.Locked == true or tbl.locked == true or tbl.Equipped == true then
                entry.locked = true
            end
            for _, field in ipairs({ "Name", "name", "ItemName", "itemName", "DisplayName", "displayName", "Id", "id", "ItemId", "itemId" }) do
                local v = tbl[field]
                if type(v) == "string" or type(v) == "number" then
                    addCandidateToEntry(entry, v)
                end
            end
        end
    end

    for k, v in pairs(tbl) do
        if isValidInstanceUUID(k) and type(v) == "table" then
            local entry = upsertCachedEntry(k)
            if entry then
                if v.Favorited == true or v.favorited == true or v.Locked == true or v.locked == true or v.Equipped == true then
                    entry.locked = true
                end
                for _, field in ipairs({ "Name", "name", "ItemName", "itemName", "DisplayName", "displayName", "Id", "id", "ItemId", "itemId" }) do
                    local val = v[field]
                    if type(val) == "string" or type(val) == "number" then
                        addCandidateToEntry(entry, val)
                    end
                end
            end
        elseif type(v) == "table" then
            extractPacketItems(v, (depth or 0) + 1)
        end
    end
end

local function initPassiveListeners()
    local netFolder = getNetFolder()
    if netFolder then
        for _, child in ipairs(netFolder:GetChildren()) do
            if child:IsA("RemoteEvent") then
                addConn(child.OnClientEvent:Connect(function(...)
                    if STATE.destroyed then return end
                    local args = { ... }
                    for _, arg in ipairs(args) do
                        if type(arg) == "table" then
                            extractPacketItems(arg, 0)
                        end
                    end
                end))
            end
        end
    end

    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui then
        addConn(playerGui.DescendantAdded:Connect(function(desc)
            if STATE.destroyed or (screenGui and desc:IsDescendantOf(screenGui)) then return end
            if isValidInstanceUUID(desc.Name) then
                task.defer(function()
                    if desc and desc.Parent then
                        inspectSingleGuiCard(desc)
                    end
                end)
            elseif desc:IsA("TextLabel") then
                local cur = desc.Parent
                for _ = 1, 4 do
                    if not cur or cur == playerGui then break end
                    if isValidInstanceUUID(cur.Name) then
                        task.defer(function()
                            if cur and cur.Parent then
                                inspectSingleGuiCard(cur)
                            end
                        end)
                        break
                    end
                    cur = cur.Parent
                end
            end
        end))
    end
end

local function scanVisiblePlayerGuiCards()
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local activeScroller = nil
    if not playerGui then return nil end

    for _, guiObj in ipairs(playerGui:GetDescendants()) do
        if not screenGui or not guiObj:IsDescendantOf(screenGui) then
            local entry = inspectSingleGuiCard(guiObj)
            if entry and not activeScroller then
                local scroller = guiObj:FindFirstAncestorWhichIsA("ScrollingFrame")
                if scroller and isGuiActuallyVisible(scroller) then
                    activeScroller = scroller
                end
            end
        end
    end

    refreshStats()
    return activeScroller
end

local function scanFullInventoryWithAutoScroll(updateProgress)
    if STATE.isScanning then return end
    STATE.isScanning = true

    local scroller = scanVisiblePlayerGuiCards()
    if scroller and scroller.Parent then
        local origPos = scroller.CanvasPosition
        local maxScrollY = math.max(0, scroller.AbsoluteCanvasSize.Y - scroller.AbsoluteWindowSize.Y)

        if maxScrollY > 0 then
            local stepY = math.max(120, math.floor(scroller.AbsoluteWindowSize.Y * 0.75))
            local currentY = 0

            while currentY <= maxScrollY + stepY and not STATE.destroyed do
                scroller.CanvasPosition = Vector2.new(origPos.X, math.min(currentY, maxScrollY))
                task.wait(0.11)
                scanVisiblePlayerGuiCards()

                if updateProgress then
                    updateStatus(string.format("Memindai tas... (%d ID terbaca)", STATE.totalScannedItems), Color3.fromRGB(125, 211, 252))
                end

                if currentY >= maxScrollY then
                    break
                end
                currentY = currentY + stepY
            end

            if scroller and scroller.Parent then
                scroller.CanvasPosition = origPos
                task.wait(0.08)
                scanVisiblePlayerGuiCards()
            end
        end
    end

    STATE.isScanning = false
    refreshStats()
end

local function countCachedItem(targetCanonicalName)
    local cnt = 0
    for _, entry in pairs(STATE.inventoryCache) do
        if not entry.locked and matchesTargetEntry(entry, targetCanonicalName) then
            cnt = cnt + 1
        end
    end
    return cnt
end

local function collectAvailableUUIDs(targetItemName, quantityNeeded)
    scanVisiblePlayerGuiCards()

    local uuids = {}
    for _, entry in pairs(STATE.inventoryCache) do
        if not entry.locked and matchesTargetEntry(entry, targetItemName) then
            table.insert(uuids, entry.uuid)
            if quantityNeeded and #uuids >= quantityNeeded then
                return uuids
            end
        end
    end

    if #uuids < (quantityNeeded or 1) then
        scanFullInventoryWithAutoScroll(false)
        uuids = {}
        for _, entry in pairs(STATE.inventoryCache) do
            if not entry.locked and matchesTargetEntry(entry, targetItemName) then
                table.insert(uuids, entry.uuid)
                if quantityNeeded and #uuids >= quantityNeeded then
                    return uuids
                end
            end
        end
    end

    return uuids
end

local function refreshStockMonitor(useAutoScroll)
    if STATE.destroyed then return end
    if useAutoScroll then
        scanFullInventoryWithAutoScroll(true)
    else
        scanVisiblePlayerGuiCards()
    end

    if STATE.destroyed or not stockLabel or not stockLabel.Parent then return end

    STATE.evoStock = countCachedItem("Evolved Enchant Stone")
    STATE.blobSharkStock = countCachedItem("Blob Shark")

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
    if STATE.isScanning then return end
    scanStockBtn.Text = "Memindai..."
    task.spawn(function()
        refreshStockMonitor(true)
        if not STATE.destroyed and scanStockBtn and scanStockBtn.Parent then
            scanStockBtn.Text = string.format("Terbaca %d ID!", STATE.totalScannedItems)
            if STATE.totalScannedItems == 0 then
                updateStatus("0 slot UI! Buka menu Barang/Ikan dulu lalu klik Hitung Stok.", Color3.fromRGB(255, 205, 110))
            else
                updateStatus(string.format("Selesai! Evo: %d | Shark: %d (Total %d ID)", STATE.evoStock, STATE.blobSharkStock, STATE.totalScannedItems), Color3.fromRGB(110, 231, 183))
            end
        end
        task.wait(2)
        if not STATE.destroyed and scanStockBtn and scanStockBtn.Parent then
            scanStockBtn.Text = "Hitung Stok"
        end
    end)
end)

dumpIdBtn.MouseButton1Click:Connect(function()
    dumpIdBtn.Text = "..."
    task.spawn(function()
        scanVisiblePlayerGuiCards()
        local freq = {}

        for _, entry in pairs(STATE.inventoryCache) do
            for _, cand in ipairs(entry.candidates) do
                local key = tostring(cand)
                if not string.match(key, "^x%d+$") then
                    freq[key] = (freq[key] or 0) + 1
                end
            end
        end

        local sorted = {}
        for k, count in pairs(freq) do
            table.insert(sorted, { label = k, count = count })
        end
        table.sort(sorted, function(a, b) return a.count > b.count end)

        local lines = {
            string.format("=== AXYSTORE UI DIAGNOSTIC (%s) ===", LocalPlayer.Name),
            string.format("Total UUID Tercatat: %d", STATE.totalScannedItems)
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
                updateStatus(string.format("Top UI: %s (%dx) - disalin!", sorted[1].label, sorted[1].count), Color3.fromRGB(125, 211, 252))
            else
                updateStatus("0 UI terbaca. Buka menu Barang/Ikan lalu coba lagi!", Color3.fromRGB(255, 195, 110))
            end
            dumpIdBtn.Text = "OK"
            task.wait(2)
            if not STATE.destroyed and dumpIdBtn and dumpIdBtn.Parent then
                dumpIdBtn.Text = "Cek UI"
            end
        end
    end)
end)

-- ==========================================
-- 8. LOGIKA DROPDOWN MANUAL KIRIM & CEK ENCHANT
-- ==========================================
local function clearDropdownItems()
    for _, child in ipairs(dropdownScroll:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function updateSelectedPlayerLabel()
    if STATE.selectedPlayerName then
        local plr = Players:FindFirstChild(STATE.selectedPlayerName)
        if plr then
            if plr.DisplayName ~= plr.Name then
                playerDropBtn.Text = string.format("  %s (@%s)  ▼", plr.DisplayName, plr.Name)
            else
                playerDropBtn.Text = string.format("  @%s  ▼", plr.Name)
            end
        else
            playerDropBtn.Text = string.format("  @%s (Keluar)  ▼", STATE.selectedPlayerName)
        end
    else
        playerDropBtn.Text = "  -- Pilih Player --  ▼"
    end
end

local function updateSelectedItemLabel()
    local spec = CONFIG.MANUAL_ITEMS[STATE.selectedItemIndex]
    if spec then
        local stockCnt = countCachedItem(spec.name)
        itemDropBtn.Text = string.format("  %s (Stok: %d)  ▼", spec.label, stockCnt)
    else
        itemDropBtn.Text = "  -- Pilih Item --  ▼"
    end
end

local function populatePlayerDropdown()
    clearDropdownItems()
    local otherPlayers = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            table.insert(otherPlayers, plr)
        end
    end
    table.sort(otherPlayers, function(a, b)
        return string.lower(a.Name) < string.lower(b.Name)
    end)

    if #otherPlayers == 0 then
        local emptyLbl = Instance.new("TextLabel")
        emptyLbl.Size = UDim2.new(1, -6, 0, 28)
        emptyLbl.BackgroundTransparency = 1
        emptyLbl.Text = "Tidak ada player lain di server ini."
        emptyLbl.TextColor3 = Color3.fromRGB(255, 190, 120)
        emptyLbl.Font = Enum.Font.GothamMedium
        emptyLbl.TextSize = 10
        emptyLbl.ZIndex = 42
        emptyLbl.Parent = dropdownScroll
        return
    end

    for idx, plr in ipairs(otherPlayers) do
        local optBtn = Instance.new("TextButton")
        optBtn.Size = UDim2.new(1, -6, 0, 26)
        optBtn.LayoutOrder = idx
        optBtn.BackgroundColor3 = (STATE.selectedPlayerName == plr.Name)
            and Color3.fromRGB(37, 99, 235)
            or Color3.fromRGB(30, 36, 54)
        optBtn.TextColor3 = Color3.fromRGB(240, 245, 255)
        optBtn.Font = Enum.Font.GothamSemibold
        optBtn.TextSize = 10
        optBtn.TextXAlignment = Enum.TextXAlignment.Left
        optBtn.ZIndex = 42

        if plr.DisplayName ~= plr.Name then
            optBtn.Text = string.format("  %s (@%s)", plr.DisplayName, plr.Name)
        else
            optBtn.Text = string.format("  @%s", plr.Name)
        end

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 5)
        c.Parent = optBtn

        optBtn.MouseButton1Click:Connect(function()
            STATE.selectedPlayerName = plr.Name
            updateSelectedPlayerLabel()
            closeDropdown()
            updateStatus("Target player dipilih: @" .. plr.Name, Color3.fromRGB(125, 211, 252))
        end)

        optBtn.Parent = dropdownScroll
    end
end

local function populateItemDropdown()
    clearDropdownItems()
    scanVisiblePlayerGuiCards()

    for idx, spec in ipairs(CONFIG.MANUAL_ITEMS) do
        local stockCnt = countCachedItem(spec.name)
        local optBtn = Instance.new("TextButton")
        optBtn.Size = UDim2.new(1, -6, 0, 26)
        optBtn.LayoutOrder = idx
        optBtn.BackgroundColor3 = (STATE.selectedItemIndex == idx)
            and Color3.fromRGB(37, 99, 235)
            or Color3.fromRGB(30, 36, 54)
        optBtn.Text = string.format("  %s  [Stok: %d]", spec.label, stockCnt)
        optBtn.TextColor3 = Color3.fromRGB(240, 245, 255)
        optBtn.Font = Enum.Font.GothamSemibold
        optBtn.TextSize = 10
        optBtn.TextXAlignment = Enum.TextXAlignment.Left
        optBtn.ZIndex = 42

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 5)
        c.Parent = optBtn

        optBtn.MouseButton1Click:Connect(function()
            STATE.selectedItemIndex = idx
            updateSelectedItemLabel()
            closeDropdown()
            updateStatus("Item dipilih: " .. spec.label, Color3.fromRGB(125, 211, 252))
        end)

        optBtn.Parent = dropdownScroll
    end
end

playerDropBtn.MouseButton1Click:Connect(function()
    if currentDropdownMode == "player" then
        closeDropdown()
    else
        currentDropdownMode = "player"
        dropdownOverlay.Position = UDim2.new(0, 10, 0, 49)
        populatePlayerDropdown()
        dropdownOverlay.Visible = true
    end
end)

refreshPlayerBtn.MouseButton1Click:Connect(function()
    updateSelectedPlayerLabel()
    if currentDropdownMode == "player" then
        populatePlayerDropdown()
    end
    local countOthers = math.max(0, #Players:GetPlayers() - 1)
    refreshPlayerBtn.Text = "OK!"
    updateStatus(string.format("Daftar player diperbarui (%d player di server).", countOthers), Color3.fromRGB(110, 231, 183))
    task.delay(1.2, function()
        if not STATE.destroyed and refreshPlayerBtn and refreshPlayerBtn.Parent then
            refreshPlayerBtn.Text = "Refresh"
        end
    end)
end)

itemDropBtn.MouseButton1Click:Connect(function()
    if currentDropdownMode == "item" then
        closeDropdown()
    else
        currentDropdownMode = "item"
        dropdownOverlay.Position = UDim2.new(0, 10, 0, 99)
        populateItemDropdown()
        dropdownOverlay.Visible = true
    end
end)

-- Fitur Halaman 3: Cek Enchant (Refresh & Cek)
local function runEnchantInspection(autoScrollFirst)
    if autoScrollFirst then
        scanFullInventoryWithAutoScroll(false)
    else
        scanVisiblePlayerGuiCards()
    end

    local stoneTypes = {
        { key = "Evolved Enchant Stone", label = "Evolved Enchant Stone" },
        { key = "Super Enchant Stone",   label = "Super Enchant Stone" },
        { key = "Enchant Stone",         label = "Enchant Stone" },
        { key = "Runic Enchant Stone",   label = "Runic Enchant Stone" },
        { key = "Candy Enchant Stone",   label = "Candy Enchant Stone" },
        { key = "Eggy Enchant Stone",    label = "Eggy Enchant Stone" },
    }

    local lines = { "📦 STOK ENCHANT STONE (TERBACA):" }
    local totalStones = 0
    for _, st in ipairs(stoneTypes) do
        local cnt = countCachedItem(st.key)
        totalStones = totalStones + cnt
        table.insert(lines, string.format("• %s: %d", st.label, cnt))
    end
    table.insert(lines, string.format("Total Batu Enchant: %d ID", totalStones))
    table.insert(lines, "")
    table.insert(lines, "✨ STATUS ENCHANT JORAN / UI TERBUKA:")

    local detectedEnchants = {}
    local seenLines = {}
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui then
        for _, obj in ipairs(playerGui:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Text ~= "" and (not screenGui or not obj:IsDescendantOf(screenGui)) then
                if isGuiActuallyVisible(obj) then
                    local txt = cleanText(obj.Text)
                    local txtLower = string.lower(txt)
                    if #txt >= 3 and #txt <= 60 and not seenLines[txt] then
                        for _, kw in ipairs(CONFIG.KNOWN_ROD_ENCHANTS) do
                            if string.find(txtLower, kw, 1, true) then
                                seenLines[txt] = true
                                table.insert(detectedEnchants, txt)
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    if #detectedEnchants > 0 then
        for i = 1, math.min(12, #detectedEnchants) do
            table.insert(lines, "• " .. detectedEnchants[i])
        end
    else
        table.insert(lines, "• Belum ada teks enchant joran aktif di layar (buka menu Joran / Altar Enchant lalu klik Cek).")
    end

    enchantResultLabel.Text = table.concat(lines, "\n")
end

enchantRefreshBtn.MouseButton1Click:Connect(function()
    enchantRefreshBtn.Text = "..."
    task.spawn(function()
        scanVisiblePlayerGuiCards()
        updateSelectedItemLabel()
        refreshStockMonitor(false)
        enchantResultLabel.Text = string.format(
            "🔄 UI disegarkan (%d ID terbaca di cache).\nKlik tombol [Cek] untuk menampilkan rincian lengkap Enchant Stone & status Enchant UI.",
            STATE.totalScannedItems
        )
        if not STATE.destroyed and enchantRefreshBtn and enchantRefreshBtn.Parent then
            enchantRefreshBtn.Text = "OK!"
        end
        task.wait(1.2)
        if not STATE.destroyed and enchantRefreshBtn and enchantRefreshBtn.Parent then
            enchantRefreshBtn.Text = "Refresh"
        end
    end)
end)

enchantCheckBtn.MouseButton1Click:Connect(function()
    if STATE.isScanning then return end
    enchantCheckBtn.Text = "Mengecek..."
    enchantResultLabel.Text = "⏳ Sedang memindai UI & tas..."
    task.spawn(function()
        runEnchantInspection(true)
        updateSelectedItemLabel()
        refreshStockMonitor(false)
        if not STATE.destroyed and enchantCheckBtn and enchantCheckBtn.Parent then
            enchantCheckBtn.Text = "Cek"
        end
    end)
end)

-- ==========================================
-- 9. VALIDASI KESIAPAN PEMBELI & EKSEKUSI TRADE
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
    local sentUUIDsInBatch = {}
    for idx, uuid in ipairs(batchUUIDs) do
        if STATE.destroyed then
            return false, "Script dihentikan"
        end
        if not isTradeWindowOpen() then
            return false, "Trade ditutup pembeli saat isi item"
        end

        updateStatus(string.format("Isi slot %d/%d (Kloter %d/%d)...", idx, #batchUUIDs, batchIndex, totalBatches), Color3.fromRGB(130, 200, 255))
        local addOk = invokeNet(CONFIG.REMOTES.ADD_ITEM, category, uuid)
        if addOk then
            insertedCount = insertedCount + 1
            table.insert(sentUUIDsInBatch, uuid)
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

    for _, sentUid in ipairs(sentUUIDsInBatch) do
        STATE.inventoryCache[sentUid] = nil
    end
    refreshStats()
    updateSelectedItemLabel()

    return true, insertedCount
end

-- Handler Tombol KIRIM SEKARANG (Manual Trade)
manualSendBtn.MouseButton1Click:Connect(function()
    closeDropdown()
    if STATE.destroyed or STATE.isProcessing then
        updateStatus("Sedang memproses trade lain, tunggu selesai...", Color3.fromRGB(255, 200, 110))
        return
    end

    if not STATE.selectedPlayerName then
        updateStatus("Pilih player tujuan di dropdown dulu!", Color3.fromRGB(255, 130, 130))
        return
    end

    local buyer = findPlayerCaseInsensitive(STATE.selectedPlayerName)
    if not buyer then
        updateStatus("Player @" .. tostring(STATE.selectedPlayerName) .. " sudah keluar server!", Color3.fromRGB(255, 130, 130))
        return
    end

    local itemSpec = CONFIG.MANUAL_ITEMS[STATE.selectedItemIndex]
    if not itemSpec then
        updateStatus("Pilih item yang akan dikirim dulu!", Color3.fromRGB(255, 130, 130))
        return
    end

    local qty = math.floor(tonumber(customQtyInput.Text) or 0)
    if qty < 1 then
        updateStatus("Masukkan nominal custom minimal 1!", Color3.fromRGB(255, 130, 130))
        return
    end

    STATE.isProcessing = true
    manualSendBtn.Text = "MENGIRIM..."
    manualSendBtn.BackgroundColor3 = Color3.fromRGB(217, 119, 6)

    task.spawn(function()
        local allUUIDs = collectAvailableUUIDs(itemSpec.name, qty)
        if #allUUIDs < qty then
            updateStatus(string.format("Stok %s kurang! Butuh %d, terbaca %d (buka Barang lalu Hitung Stok).", itemSpec.label, qty, #allUUIDs), Color3.fromRGB(255, 110, 110))
            STATE.isProcessing = false
            if not STATE.destroyed and manualSendBtn and manualSendBtn.Parent then
                manualSendBtn.Text = "KIRIM SEKARANG"
                manualSendBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
            end
            return
        end

        local batches = chunkUUIDs(allUUIDs, CONFIG.MAX_SLOTS_PER_TRADE)
        local totalBatches = #batches
        local totalSent = 0

        for batchIdx, batchUUIDs in ipairs(batches) do
            if STATE.destroyed then break end
            local currentBuyer = findPlayerCaseInsensitive(STATE.selectedPlayerName)
            if not currentBuyer then
                updateStatus(string.format("Player keluar saat kirim (%d/%d terkirim).", totalSent, qty), Color3.fromRGB(255, 170, 110))
                break
            end

            local ok, res = executeSingleTradeBatch(currentBuyer, itemSpec.category, batchUUIDs, batchIdx, totalBatches)
            if not ok then
                updateStatus(string.format("Gagal di kloter %d/%d: %s (%d/%d terkirim)", batchIdx, totalBatches, tostring(res), totalSent, qty), Color3.fromRGB(255, 130, 110))
                break
            end

            totalSent = totalSent + res
        end

        if totalSent > 0 then
            STATE.totalItemsSent = STATE.totalItemsSent + totalSent
            refreshStats()
            refreshStockMonitor(false)
            updateSelectedItemLabel()
            if totalSent >= qty then
                updateStatus(string.format("✅ Sukses kirim %dx %s ke @%s!", totalSent, itemSpec.label, buyer.Name), Color3.fromRGB(110, 231, 183))
            end
        end

        STATE.isProcessing = false
        if not STATE.destroyed and manualSendBtn and manualSendBtn.Parent then
            manualSendBtn.Text = "KIRIM SEKARANG"
            manualSendBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
        end
    end)
end)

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
        updateStatus(string.format("STOK KURANG! %s (%d/%d) - Buka Barang 1x!", itemSpec.name, #allUUIDs, totalAmount), Color3.fromRGB(255, 110, 110))
        apiCall("/api/orders/alert", "POST", {
            order_id = order.order_id,
            status = "out_of_stock",
            message = string.format("Stok %s di %s kurang (butuh %d, terbaca %d)", itemSpec.name, LocalPlayer.Name, totalAmount, #allUUIDs)
        })
        STATE.isProcessing = false
        return
    end

    local batches = chunkUUIDs(allUUIDs, CONFIG.MAX_SLOTS_PER_TRADE)
    local totalBatches = #batches
    local totalSent = 0

    for batchIdx, batchUUIDs in ipairs(batches) do
        if STATE.destroyed or not STATE.enabled then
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
    updateStatus(string.format("Selesai kirim %dx %s ke %s!", totalSent, itemSpec.name, buyer.Name), Color3.fromRGB(120, 255, 170))
    STATE.isProcessing = false
end

-- ==========================================
-- 10. MAIN LOOP
-- ==========================================
initPassiveListeners()
initAntiAFK()
initAutoReconnect()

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
