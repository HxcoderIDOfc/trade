--[[
    © 2026 axystore - All Rights Reserved
    AXYSTORE AUTO-TRADE + LOGO MINIMIZE + DYNAMIC SERVER URL (KOYEB / VPS)
    Executor : Delta Executor (Android / Redfinger)
    Protocol : sleitnick_net@0.2.0
]]

repeat task.wait() until game:IsLoaded()
math.randomseed(os.time())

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
    -- Default URL & Key (bisa langsung diubah lewat kotak input di GUI)
    SERVER_URL = "https://your-app-name.koyeb.app",
    API_KEY = "AXYSTORE_SECRET_KEY_2026",

    -- Logo Axystore (ID: 76664506737863)
    LOGO_ASSET_ID = "rbxthumb://type=Asset&id=76664506737863&w=150&h=150",
    LOGO_IMAGE_URL = "",

    POLL_INTERVAL = 8,                            -- Cek order baru tiap 8 detik
    MAX_SLOTS_PER_TRADE = 20,                     -- Batas maksimal slot per 1x trade Fish It

    -- Pengaman Pembeli Masuk Lama / Lag
    BUYER_LOAD_DELAY = 8,                         -- Tunggu 8 detik setelah karakter pembeli spawn sebelum trade
    TRADE_OPEN_TIMEOUT = 30,                      -- Batas tunggu pembeli acc request trade (30 detik)
    TRADE_CLOSE_TIMEOUT = 40,                     -- Batas tunggu pembeli confirm trade (40 detik)
    RETRY_COOLDOWN = 15,                          -- Jeda sebelum kirim ulang request jika pembeli belum acc

    AUTO_RECONNECT = true,

    -- Pengaturan Auto-Stock Warning
    STOCK_WARNING_THRESHOLD = 100,                -- Peringatan jika stok Evo / Blob Shark di bawah 100
    STOCK_SCAN_INTERVAL = 45,                     -- Hitung ulang stok otomatis tiap 45 detik
    STOCK_ALERT_COOLDOWN = 1800,                  -- Jeda alert WhatsApp via backend (30 menit)

    -- RemoteFunction hasil tangkapan SimpleSpy (sleitnick_net@0.2.0)
    NET_PACKAGE = "sleitnick_net@0.2.0",
    REMOTES = {
        REQUEST_TRADE = "RF/a829729ff9873abdb761f8d56d7380cabd1ae5d40711fbe11ebbe54d62f90af6",
        ADD_ITEM      = "RF/92c63ca7e42404c52db407234eb100979891e436e288fa43ac7f571e1159ee28",
        ADD_TOKEN     = "", -- Isi RF/... jika sudah menangkap remote khusus Token Plaza
        ACCEPT_TRADE  = "RF/34165e088574262644c1d86cce5be5550ceeb33556e5c9423eca51e6f3eff412",
        CONFIRM_TRADE = "RF/92c2bb3be4208359a22ec952a7e181e6dcb8487526af5e826e69d69720864f04",
    },

    -- Pemetaan kode order backend -> { category = "Kategori Argumen 1", name = "Nama Item" }
    ITEM_MAP = {
        ["enchant_stone"]         = { category = "Enchant Stones", name = "Enchant Stone" },
        ["super_enchant_stone"]   = { category = "Enchant Stones", name = "Super Enchant Stone" },
        ["evolved_enchant_stone"] = { category = "Enchant Stones", name = "Evolved Enchant Stone" },
        ["runic_enchant_stone"]   = { category = "Enchant Stones", name = "Runic Enchant Stone" },
        ["candy_enchant_stone"]   = { category = "Enchant Stones", name = "Candy Enchant Stone" },
        ["eggy_enchant_stone"]    = { category = "Enchant Stones", name = "Eggy Enchant Stone" },
        ["blob"]                  = { category = "Fish", name = "Blob" },
        ["blob_shark"]            = { category = "Fish", name = "Blob Shark" },
        ["token_plaza"]           = { category = "Currency", name = "Token Plaza" },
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
                if data.server_url and data.server_url ~= "" then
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

-- State Runtime & Pelacak Loading Pembeli
local STATE = {
    enabled = true,
    isProcessing = false,
    completedOrders = 0,
    totalItemsSent = 0,
    evoStock = 0,
    blobSharkStock = 0,
    lastLowStockAlertTime = 0,
    playerSpawnTimes = {},
    orderRetryTimers = {},
}

local function trackPlayerSpawn(plr)
    if plr == LocalPlayer then return end
    if plr.Character then
        STATE.playerSpawnTimes[plr.UserId] = os.clock()
    end
    plr.CharacterAdded:Connect(function()
        STATE.playerSpawnTimes[plr.UserId] = os.clock()
    end)
end

for _, plr in ipairs(Players:GetPlayers()) do
    trackPlayerSpawn(plr)
end
Players.PlayerAdded:Connect(trackPlayerSpawn)
Players.PlayerRemoving:Connect(function(plr)
    STATE.playerSpawnTimes[plr.UserId] = nil
end)

-- ==========================================
-- 2. HTTP REQUEST WRAPPER & LOADER LOGO
-- ==========================================
local httpRequest = request or http_request or (syn and syn.request)

local function resolveLogoImage()
    if CONFIG.LOGO_ASSET_ID and CONFIG.LOGO_ASSET_ID ~= "" then
        return CONFIG.LOGO_ASSET_ID
    end

    if CONFIG.LOGO_IMAGE_URL and CONFIG.LOGO_IMAGE_URL ~= ""
        and httpRequest and type(writefile) == "function" and type(getcustomasset) == "function" then
        local fileName = "axystore_logo_cache.png"
        local ok, res = pcall(function()
            return httpRequest({ Url = CONFIG.LOGO_IMAGE_URL, Method = "GET" })
        end)
        if ok and res and res.Body and #res.Body > 100 then
            writefile(fileName, res.Body)
            local assetOk, customAsset = pcall(getcustomasset, fileName)
            if assetOk and customAsset then
                return customAsset
            end
        end
    end

    return ""
end

local function apiCall(endpoint, method, bodyTable)
    if not httpRequest or CONFIG.SERVER_URL == "" then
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
-- 3. PEMBUATAN FLOATING GUI + LOGO MINIMIZE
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

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- Panel Utama (Tampilan Besar / Maximize)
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

-- Header Bar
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
titleLabel.Size = UDim2.new(1, -72, 1, 0)
titleLabel.Position = UDim2.new(0, 36, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "AXYSTORE AUTO-SEND"
titleLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 12
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 22)
minBtn.Position = UDim2.new(1, -32, 0.5, -11)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 72)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = header

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

-- Tombol Floating Minimized: HANYA LOGO AXYSTORE (54x54)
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
    if resolved ~= "" then
        miniLogoBtn.Image = resolved
        headerLogo.Image = resolved
        miniFallbackText.Visible = false
    end
end)

makeDraggable(header, mainFrame)

-- Logika Geser vs Ketuk pada Ikon Logo Minimized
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

    UserInputService.InputChanged:Connect(function(input)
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
    end)
end

minBtn.MouseButton1Click:Connect(function()
    miniLogoBtn.Position = mainFrame.Position
    mainFrame.Visible = false
    miniLogoBtn.Visible = true
end)

-- Tombol Toggle ON / OFF
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 30)
toggleBtn.Position = UDim2.new(0, 10, 0, 40)
toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
toggleBtn.Text = "AUTO-TRADE: AKTIF (ON)"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 12
toggleBtn.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 7)
toggleCorner.Parent = toggleBtn

-- Kotak Pantauan Stok Evo & Blob Shark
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

-- Kotak Status Live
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

-- Statistik Akun & Order
local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -20, 0, 18)
statsLabel.Position = UDim2.new(0, 10, 0, 152)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = string.format("Akun: %s | Selesai: 0 (0 item)", LocalPlayer.Name)
statsLabel.TextColor3 = Color3.fromRGB(180, 190, 215)
statsLabel.Font = Enum.Font.Gotham
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = mainFrame

-- ==========================================
-- KOTAK INPUT SERVER URL (KOYEB / VPS) & API KEY
-- ==========================================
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
urlInput.PlaceholderText = "https://link-koyeb-atau-vps.com"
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

-- Tombol Hitung Stok Manual
local scanStockBtn = Instance.new("TextButton")
scanStockBtn.Size = UDim2.new(1, -20, 0, 26)
scanStockBtn.Position = UDim2.new(0, 10, 0, 256)
scanStockBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
scanStockBtn.Text = "Hitung Stok Sekarang"
scanStockBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
scanStockBtn.Font = Enum.Font.GothamBold
scanStockBtn.TextSize = 11
scanStockBtn.Parent = mainFrame

local scanStockCorner = Instance.new("UICorner")
scanStockCorner.CornerRadius = UDim.new(0, 6)
scanStockCorner.Parent = scanStockBtn

-- Footer Copyright axystore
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
-- 4. EVENT HANDLER TOMBOL GUI
-- ==========================================
local function updateStatus(msg, color)
    statusLabel.Text = "Status: " .. msg
    statusLabel.TextColor3 = color or Color3.fromRGB(148, 226, 213)
end

local function refreshStats()
    statsLabel.Text = string.format(
        "Akun: %s | Selesai: %d (%d item)",
        LocalPlayer.Name,
        STATE.completedOrders,
        STATE.totalItemsSent
    )
end

toggleBtn.MouseButton1Click:Connect(function()
    STATE.enabled = not STATE.enabled
    if STATE.enabled then
        toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
        toggleBtn.Text = "AUTO-TRADE: AKTIF (ON)"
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
            updateStatus("Server baru terhubung!", Color3.fromRGB(110, 231, 183))
        else
            updateStatus("Link tersimpan, tapi server belum merespons.", Color3.fromRGB(255, 200, 110))
        end
        task.wait(2)
        saveUrlBtn.Text = "Simpan"
        saveUrlBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
    end)
end)

pingBtn.MouseButton1Click:Connect(function()
    pingBtn.Text = "..."
    task.spawn(function()
        local res = apiCall("/api/orders/pending?warehouse=" .. LocalPlayer.Name, "GET")
        if res then
            pingBtn.Text = "OK"
            pingBtn.BackgroundColor3 = Color3.fromRGB(16, 140, 100)
            updateStatus("Koneksi backend aktif!", Color3.fromRGB(110, 231, 183))
        else
            pingBtn.Text = "ERR"
            pingBtn.BackgroundColor3 = Color3.fromRGB(185, 50, 60)
            updateStatus("Gagal terhubung ke link server.", Color3.fromRGB(255, 120, 120))
        end
        task.wait(2.5)
        pingBtn.Text = "Tes"
        pingBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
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
    LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)

    task.spawn(function()
        while task.wait(math.random(480, 660)) do
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end)
end

local function initAutoReconnect()
    if not CONFIG.AUTO_RECONNECT then return end

    GuiService.ErrorMessageChanged:Connect(function(errMsg)
        if errMsg and errMsg ~= "" then
            updateStatus("Terputus! Rejoin otomatis...", Color3.fromRGB(255, 200, 100))
            task.wait(5)
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end
    end)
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
        if obj:IsA("GuiObject") and obj.Visible and not obj:IsDescendantOf(screenGui) then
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
    while elapsed < timeout do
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
    while elapsed < timeout do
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
-- 7. SCANNER UUID & AUTO-HITUNG STOK
-- ==========================================
local function isUUIDFormat(str)
    return type(str) == "string" and string.match(str, "^%x+%-%x+%-%x+%-%x+%-%x+$") ~= nil
end

local function collectAvailableUUIDs(targetItemName, quantityNeeded)
    local uuids = {}
    local seen = {}
    local targetLower = string.lower(targetItemName)

    local function tryAddUUID(uuid, itemData)
        if not uuid or seen[uuid] or not isUUIDFormat(uuid) then return end
        if type(itemData) == "table" then
            if itemData.Favorited == true or itemData.Locked == true or itemData.Equipped == true then
                return
            end
        end
        seen[uuid] = true
        table.insert(uuids, uuid)
    end

    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                for k, v in pairs(obj) do
                    if isUUIDFormat(k) and type(v) == "table" then
                        local nameField = v.Name or v.ItemName or v.Id or v.DisplayName
                        if type(nameField) == "string" and string.lower(nameField) == targetLower then
                            tryAddUUID(k, v)
                            if quantityNeeded and #uuids >= quantityNeeded then return uuids end
                        end
                    end
                end

                local uid = obj.UUID or obj.Uuid or obj.Id
                local itemName = obj.Name or obj.ItemName or obj.DisplayName
                if isUUIDFormat(uid) and type(itemName) == "string" and string.lower(itemName) == targetLower then
                    tryAddUUID(uid, obj)
                    if quantityNeeded and #uuids >= quantityNeeded then return uuids end
                end
            end
        end
    end

    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    if playerGui and (not quantityNeeded or #uuids < quantityNeeded) then
        for _, guiObj in ipairs(playerGui:GetDescendants()) do
            if isUUIDFormat(guiObj.Name) then
                local attrName = guiObj:GetAttribute("ItemName") or guiObj:GetAttribute("Name")
                if type(attrName) == "string" and string.lower(attrName) == targetLower then
                    tryAddUUID(guiObj.Name, nil)
                    if quantityNeeded and #uuids >= quantityNeeded then return uuids end
                end
            end
        end
    end

    return uuids
end

local function refreshStockMonitor()
    local evoUUIDs = collectAvailableUUIDs("Evolved Enchant Stone", nil)
    local sharkUUIDs = collectAvailableUUIDs("Blob Shark", nil)

    STATE.evoStock = #evoUUIDs
    STATE.blobSharkStock = #sharkUUIDs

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
        scanStockBtn.Text = "Stok Diperbarui!"
        task.wait(2)
        scanStockBtn.Text = "Hitung Stok Sekarang"
    end)
end)

-- ==========================================
-- 8. VALIDASI KESIAPAN PEMBELI & EKSEKUSI TRADE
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

local function teleportToBuyer(buyerPlayer)
    local myChar = LocalPlayer.Character
    local buyerChar = buyerPlayer and buyerPlayer.Character
    if myChar and myChar:FindFirstChild("HumanoidRootPart") and buyerChar and buyerChar:FindFirstChild("HumanoidRootPart") then
        local offsetX = (math.random() - 0.5) * 1.6
        myChar.HumanoidRootPart.CFrame = buyerChar.HumanoidRootPart.CFrame * CFrame.new(offsetX, 0, -3.2)
        randomDelay(0.7, 1.2)
        return true
    end
    return false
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
    if isTradeWindowOpen() then
        updateStatus("Menunggu layar trade lama tutup...", Color3.fromRGB(255, 210, 120))
        if not waitForTradeClose(CONFIG.TRADE_CLOSE_TIMEOUT) then
            return false, "Timeout layar trade sebelumnya"
        end
    end

    if not teleportToBuyer(buyer) then
        return false, "Karakter pembeli belum siap"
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
        if not STATE.enabled then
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
    if not isTradeWindowOpen() then
        return false, "Trade batal sebelum Accept"
    end

    invokeNet(CONFIG.REMOTES.ACCEPT_TRADE, true)
    randomDelay(1.3, 2.1)

    if not isTradeWindowOpen() then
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
    if not STATE.enabled or STATE.isProcessing then return end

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
        if teleportToBuyer(buyer) then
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
        if not STATE.enabled then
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
    refreshStockMonitor()
end)

task.spawn(function()
    while task.wait(CONFIG.STOCK_SCAN_INTERVAL) do
        if not STATE.isProcessing then
            refreshStockMonitor()
        end
    end
end)

task.spawn(function()
    while task.wait(CONFIG.POLL_INTERVAL) do
        if STATE.enabled and not STATE.isProcessing then
            local data = apiCall("/api/orders/pending?warehouse=" .. LocalPlayer.Name, "GET")
            if data and data.orders and #data.orders > 0 then
                for _, order in ipairs(data.orders) do
                    if not STATE.enabled then break end
                    processOrder(order)
                    randomDelay(1.5, 2.5)
                end
            else
                updateStatus("Standby menunggu order...", Color3.fromRGB(148, 226, 213))
            end
        end
    end
end)
