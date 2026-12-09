--[[
  © 2026 axystore - All Rights Reserved
  AXYSTORE SAFE v2.9 (NO-BAG MEMORY SCANNER + AUTO-TRADE + KIRIM MANUAL + CEK ENCHANT)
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
    SERVER_URL = "http://159.65.89.72:2002",
    API_KEY = "AXYSTORE_SECRET_KEY_2026",

    -- Logo Axystore
    LOGO_ASSET_ID = "rbxthumb://type=Asset&id=76664506737863&w=150&h=150",
    LOGO_IMAGE_URL = "",

    POLL_INTERVAL = 8,
    MAX_SLOTS_PER_TRADE = 20,

    -- Pengaman Pembeli Masuk Lama / Lag
    BUYER_LOAD_DELAY = 8,
    TRADE_OPEN_TIMEOUT = 30,
    TRADE_CLOSE_TIMEOUT = 40,
    RETRY_COOLDOWN = 15,

    AUTO_RECONNECT = true,

    -- Pengaturan Auto-Stock Warning
    STOCK_WARNING_THRESHOLD = 100,
    STOCK_SCAN_INTERVAL = 45,
    STOCK_ALERT_COOLDOWN = 1800,

    -- RemoteFunction hasil tangkapan SimpleSpy (sleitnick_net@0.2.0)
    NET_PACKAGE = "sleitnick_net@0.2.0",
    REMOTES = {
        REQUEST_TRADE = "RF/a829729ff9873abdb761f8d56d7380cabd1ae5d40711fbe11ebbe54d62f90af6",
        ADD_ITEM      = "RF/92c63ca7e42404c52db407234eb100979891e436e288fa43ac7f571e1159ee28",
        ADD_TOKEN     = "",
        ACCEPT_TRADE  = "RF/34165e088574262644c1d86cce5be5550ceeb33556e5c9423eca51e6f3eff412",
        CONFIRM_TRADE = "RF/92c2bb3be4208359a22ec952a7e181e6dcb8487526af5e826e69d69720864f04",
    },

    -- Pemetaan kode order backend -> kategori & nama kanonik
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
    }
}

-- Kamus Normalisasi Nama (Inggris + Translasi Indonesia Roblox + Slug)
local CANONICAL_ALIASES = {
    -- Evolved Enchant Stone
    ["evolved enchant stone"]           = "Evolved Enchant Stone",
    ["evolved_enchant_stone"]           = "Evolved Enchant Stone",
    ["evolvedenchantstone"]             = "Evolved Enchant Stone",
    ["batu ajaib yang telah berevolusi"] = "Evolved Enchant Stone",
    ["batu ajaib berevolusi"]           = "Evolved Enchant Stone",

    -- Super Enchant Stone
    ["super enchant stone"]             = "Super Enchant Stone",
    ["super_enchant_stone"]             = "Super Enchant Stone",
    ["superenchantstone"]               = "Super Enchant Stone",
    ["batu ajaib super"]                = "Super Enchant Stone",

    -- Enchant Stone
    ["enchant stone"]                   = "Enchant Stone",
    ["enchant_stone"]                   = "Enchant Stone",
    ["enchantstone"]                    = "Enchant Stone",
    ["batu ajaib"]                      = "Enchant Stone",

    -- Runic Enchant Stone
    ["runic enchant stone"]             = "Runic Enchant Stone",
    ["runic_enchant_stone"]             = "Runic Enchant Stone",
    ["runicenchantstone"]               = "Runic Enchant Stone",
    ["batu ajaib runic"]                = "Runic Enchant Stone",
    ["batu ajaib rune"]                 = "Runic Enchant Stone",

    -- Candy Enchant Stone
    ["candy enchant stone"]             = "Candy Enchant Stone",
    ["candy_enchant_stone"]             = "Candy Enchant Stone",
    ["candyenchantstone"]               = "Candy Enchant Stone",
    ["batu ajaib permen"]               = "Candy Enchant Stone",

    -- Eggy Enchant Stone
    ["eggy enchant stone"]              = "Eggy Enchant Stone",
    ["eggy_enchant_stone"]              = "Eggy Enchant Stone",
    ["eggyenchantstone"]                = "Eggy Enchant Stone",
    ["batu ajaib telur"]                = "Eggy Enchant Stone",

    -- Blob & Blob Shark
    ["blob shark"]                      = "Blob Shark",
    ["blob_shark"]                      = "Blob Shark",
    ["blobshark"]                       = "Blob Shark",
    ["hiu gumpal"]                      = "Blob Shark",
    ["blob"]                            = "Blob",
}

local ENCHANT_STONE_ORDER = {
    "Evolved Enchant Stone",
    "Super Enchant Stone",
    "Enchant Stone",
    "Runic Enchant Stone",
    "Candy Enchant Stone",
    "Eggy Enchant Stone",
}

local function normalizeUrl(rawUrl)
    local cleaned = tostring(rawUrl or ""):gsub("^%s*(.-)%s*$", "%1")
    return cleaned:gsub("/+$", "")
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
            writefile(CONFIG_FILE, HttpService:JSONEncode({
                server_url = CONFIG.SERVER_URL,
                api_key = CONFIG.API_KEY
            }))
        end)
    end
end

loadSavedServerConfig()

-- State Runtime
local STATE = {
    enabled = true,
    isProcessing = false,
    completedOrders = 0,
    totalItemsSent = 0,
    totalReadableIDs = 0,
    evoStock = 0,
    blobSharkStock = 0,
    lastLowStockAlertTime = 0,
    playerSpawnTimes = {},
    orderRetryTimers = {},
    idToCanonicalCache = {},
    dbBuilt = false,
    unmappedSamples = {},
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
-- 3. RESOLVER DATABASE ITEM & MEMORY SCANNER (TANPA BUKA TAS)
-- ==========================================
local function isUUIDFormat(str)
    return type(str) == "string" and string.match(str, "^%x+%-%x+%-%x+%-%x+%-%x+$") ~= nil
end

local function resolveCanonicalName(rawVal)
    if rawVal == nil then return nil end

    -- Cek langsung dari cache Id numerik / string
    local cached = STATE.idToCanonicalCache[rawVal] or STATE.idToCanonicalCache[tostring(rawVal)]
    if cached then
        return cached
    end

    if type(rawVal) ~= "string" then
        return nil
    end

    local lower = string.lower((rawVal:gsub("^%s*(.-)%s*$", "%1")))
    if CANONICAL_ALIASES[lower] then
        return CANONICAL_ALIASES[lower]
    end

    -- Pencocokan parsial aman untuk variasi terjemahan
    if string.find(lower, "evolved enchant", 1, true) or string.find(lower, "berevolusi", 1, true) then
        return "Evolved Enchant Stone"
    elseif string.find(lower, "super enchant", 1, true) or string.find(lower, "batu ajaib super", 1, true) then
        return "Super Enchant Stone"
    elseif string.find(lower, "runic enchant", 1, true) or string.find(lower, "batu ajaib run", 1, true) then
        return "Runic Enchant Stone"
    elseif string.find(lower, "candy enchant", 1, true) or string.find(lower, "batu ajaib permen", 1, true) then
        return "Candy Enchant Stone"
    elseif string.find(lower, "eggy enchant", 1, true) or string.find(lower, "batu ajaib telur", 1, true) then
        return "Eggy Enchant Stone"
    elseif lower == "enchant stone" or lower == "batu ajaib" then
        return "Enchant Stone"
    elseif string.find(lower, "blob shark", 1, true) or string.find(lower, "hiu gumpal", 1, true) then
        return "Blob Shark"
    end

    return nil
end

local function registerDatabaseEntry(idKey, nameVal)
    if idKey == nil or type(nameVal) ~= "string" then return end
    local canonical = resolveCanonicalName(nameVal)
    if canonical then
        STATE.idToCanonicalCache[idKey] = canonical
        STATE.idToCanonicalCache[tostring(idKey)] = canonical
    end
end

local function scanTableForItemDefinitions(tbl, depth, visited)
    if type(tbl) ~= "table" or depth > 3 or visited[tbl] then return end
    visited[tbl] = true

    local rawId = rawget(tbl, "Id") or rawget(tbl, "ItemId") or rawget(tbl, "TemplateId") or rawget(tbl, "Key")
    local rawName = rawget(tbl, "Name") or rawget(tbl, "ItemName") or rawget(tbl, "DisplayName") or rawget(tbl, "Title")
    if rawId ~= nil and type(rawName) == "string" then
        registerDatabaseEntry(rawId, rawName)
    end

    for k, v in pairs(tbl) do
        if type(v) == "table" then
            local subName = rawget(v, "Name") or rawget(v, "ItemName") or rawget(v, "DisplayName")
            local subId = rawget(v, "Id") or rawget(v, "ItemId") or k
            if type(subName) == "string" then
                registerDatabaseEntry(k, subName)
                registerDatabaseEntry(subId, subName)
            end
            scanTableForItemDefinitions(v, depth + 1, visited)
        elseif type(v) == "string" and (type(k) == "number" or type(k) == "string") then
            registerDatabaseEntry(k, v)
        end
    end
end

local function buildItemDatabase(forceRebuild)
    if STATE.dbBuilt and not forceRebuild then return end
    local visited = {}

    -- 1. Pindai tabel definisi item yang sudah ada di memori (getgc)
    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                local hasEvo = rawget(obj, "Evolved Enchant Stone") or rawget(obj, "evolved_enchant_stone")
                local hasShark = rawget(obj, "Blob Shark") or rawget(obj, "blob_shark")
                local rawName = rawget(obj, "Name") or rawget(obj, "ItemName")
                local rawId = rawget(obj, "Id") or rawget(obj, "ItemId")

                if hasEvo or hasShark then
                    scanTableForItemDefinitions(obj, 0, visited)
                elseif rawId ~= nil and type(rawName) == "string" and not isUUIDFormat(tostring(rawId)) then
                    registerDatabaseEntry(rawId, rawName)
                end
            end
        end
    end

    -- 2. Pindai ModuleScript data item di ReplicatedStorage
    for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
        if desc:IsA("ModuleScript") then
            local n = string.lower(desc.Name)
            if string.find(n, "item") or string.find(n, "enchant") or string.find(n, "fish") or string.find(n, "data") or string.find(n, "catalog") then
                local ok, mod = pcall(require, desc)
                if ok and type(mod) == "table" then
                    scanTableForItemDefinitions(mod, 0, visited)
                end
            end
        end
    end

    STATE.dbBuilt = true
end

local function isItemBlocked(itemData)
    if type(itemData) ~= "table" then return false end
    return rawget(itemData, "Favorited") == true
        or rawget(itemData, "Locked") == true
        or rawget(itemData, "Equipped") == true
        or rawget(itemData, "IsFavorited") == true
        or rawget(itemData, "IsLocked") == true
end

local function extractCanonicalFromEntry(entryTable, fallbackKey)
    if type(entryTable) ~= "table" then return nil, "not_table" end

    local candidateFields = {
        rawget(entryTable, "Name"),
        rawget(entryTable, "ItemName"),
        rawget(entryTable, "DisplayName"),
        rawget(entryTable, "Item"),
        rawget(entryTable, "Key"),
        rawget(entryTable, "Slug"),
        rawget(entryTable, "Id"),
        rawget(entryTable, "ItemId"),
        rawget(entryTable, "TemplateId"),
        rawget(entryTable, "FishId"),
        rawget(entryTable, "StoneId"),
        fallbackKey
    }

    for _, val in ipairs(candidateFields) do
        if val ~= nil and not isUUIDFormat(tostring(val)) then
            local resolved = resolveCanonicalName(val)
            if resolved then
                return resolved, nil
            end
        end
    end

    local sampleId = rawget(entryTable, "Id") or rawget(entryTable, "ItemId") or rawget(entryTable, "Name") or "?"
    return nil, tostring(sampleId)
end

-- Pemindai Memori Lengkap (Tanpa Buka/Scroll Tas, Tanpa Scraping UI)
local function scanInventoryMemory()
    buildItemDatabase(false)

    local byCanonical = {
        ["Evolved Enchant Stone"] = {},
        ["Super Enchant Stone"]   = {},
        ["Enchant Stone"]         = {},
        ["Runic Enchant Stone"]   = {},
        ["Candy Enchant Stone"]   = {},
        ["Eggy Enchant Stone"]    = {},
        ["Blob Shark"]            = {},
        ["Blob"]                  = {},
    }

    local allSeenUUIDs = {}
    local unmapped = {}
    local totalIDs = 0

    local function registerUUID(uuid, entryTable, fallbackKey)
        if not isUUIDFormat(uuid) or allSeenUUIDs[uuid] then return end
        allSeenUUIDs[uuid] = true
        totalIDs = totalIDs + 1

        if isItemBlocked(entryTable) then
            return
        end

        local canonical, debugTag = extractCanonicalFromEntry(entryTable, fallbackKey)
        if canonical and byCanonical[canonical] then
            table.insert(byCanonical[canonical], uuid)
        elseif debugTag and #unmapped < 8 then
            table.insert(unmapped, debugTag)
        end
    end

    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                -- Pola 1: Dictionary [UUID] = { Id = ..., Name = ... }
                for k, v in pairs(obj) do
                    if isUUIDFormat(k) and type(v) == "table" then
                        registerUUID(k, v, nil)
                    end
                end

                -- Pola 2: Array / Object { UUID = "...", Id = ..., Name = ... }
                local uid = rawget(obj, "UUID") or rawget(obj, "Uuid") or rawget(obj, "Guid") or rawget(obj, "Id")
                if isUUIDFormat(uid) then
                    registerUUID(uid, obj, nil)
                end
            end
        end
    end

    STATE.totalReadableIDs = totalIDs
    STATE.unmappedSamples = unmapped
    return byCanonical, totalIDs
end

local function collectAvailableUUIDs(targetItemName, quantityNeeded)
    local canonical = resolveCanonicalName(targetItemName) or targetItemName
    local inventory = scanInventoryMemory()
    local list = inventory[canonical] or {}

    if not quantityNeeded then
        return list
    end

    local sliced = {}
    for i = 1, math.min(quantityNeeded, #list) do
        sliced[i] = list[i]
    end
    return sliced
end

-- Baca Status Enchant Joran dari Memori (Tanpa UI Scraping)
local function scanEquippedRodEnchants()
    local foundEnchants = {}
    local seen = {}

    if type(getgc) == "function" then
        for _, obj in ipairs(getgc(true)) do
            if type(obj) == "table" then
                local isEquipped = rawget(obj, "Equipped") == true
                local rodName = rawget(obj, "RodName") or rawget(obj, "Name")
                local ench = rawget(obj, "Enchant") or rawget(obj, "Enchantment") or rawget(obj, "Enchants")

                if isEquipped and type(rodName) == "string" and ench ~= nil then
                    if type(ench) == "string" and ench ~= "" and not seen[ench] then
                        seen[ench] = true
                        table.insert(foundEnchants, rodName .. " -> " .. ench)
                    elseif type(ench) == "table" then
                        for k, v in pairs(ench) do
                            local label = type(v) == "string" and v or tostring(k)
                            if label ~= "" and not seen[label] then
                                seen[label] = true
                                table.insert(foundEnchants, rodName .. " -> " .. label)
                            end
                        end
                    end
                end
            end
        end
    end

    return foundEnchants
end

-- ==========================================
-- 4. PEMBUATAN FLOATING GUI 3-TAB + LOGO MINIMIZE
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

-- Panel Utama
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 290, 0, 345)
mainFrame.Position = UDim2.new(0.03, 0, 0.12, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 27)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 11)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(56, 189, 248)
mainStroke.Thickness = 1.3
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
titleLabel.Size = UDim2.new(1, -100, 1, 0)
titleLabel.Position = UDim2.new(0, 36, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "AXYSTORE SAFE v2.9"
titleLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 12
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 26, 0, 22)
minBtn.Position = UDim2.new(1, -62, 0.5, -11)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 72)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 22)
closeBtn.Position = UDim2.new(1, -32, 0.5, -11)
closeBtn.BackgroundColor3 = Color3.fromRGB(210, 55, 65)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

-- Tombol Floating Minimized: Logo Axystore (54x54)
local miniLogoBtn = Instance.new("ImageButton")
miniLogoBtn.Name = "MiniLogoButton"
miniLogoBtn.Size = UDim2.new(0, 54, 0, 54)
miniLogoBtn.Position = UDim2.new(0.03, 0, 0.12, 0)
miniLogoBtn.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
miniLogoBtn.BorderSizePixel = 0
miniLogoBtn.ScaleType = Enum.ScaleType.Crop
miniLogoBtn.Visible = false
miniLogoBtn.Parent = screenGui
Instance.new("UICorner", miniLogoBtn).CornerRadius = UDim.new(0, 14)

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

closeBtn.MouseButton1Click:Connect(function()
    STATE.enabled = false
    screenGui:Destroy()
end)

-- ==========================================
-- TAB BAR (Auto & Server | Kirim Manual | Cek Enchant)
-- ==========================================
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -20, 0, 26)
tabBar.Position = UDim2.new(0, 10, 0, 40)
tabBar.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 7)

local function createTabButton(text, xScale, widthScale)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(widthScale, -4, 1, -4)
    btn.Position = UDim2.new(xScale, 2, 0, 2)
    btn.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(175, 185, 210)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = tabBar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    return btn
end

local tabAutoBtn = createTabButton("Auto & Server", 0, 0.34)
local tabManualBtn = createTabButton("Kirim Manual", 0.34, 0.33)
local tabEnchantBtn = createTabButton("Cek Enchant", 0.67, 0.33)

local function createTabPage()
    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, -20, 1, -92)
    page.Position = UDim2.new(0, 10, 0, 72)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = mainFrame
    return page
end

local pageAuto = createTabPage()
local pageManual = createTabPage()
local pageEnchant = createTabPage()

local function switchTab(activeName)
    pageAuto.Visible = (activeName == "auto")
    pageManual.Visible = (activeName == "manual")
    pageEnchant.Visible = (activeName == "enchant")

    local tabs = {
        { btn = tabAutoBtn, key = "auto" },
        { btn = tabManualBtn, key = "manual" },
        { btn = tabEnchantBtn, key = "enchant" },
    }
    for _, t in ipairs(tabs) do
        if t.key == activeName then
            t.btn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
            t.btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            t.btn.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
            t.btn.TextColor3 = Color3.fromRGB(175, 185, 210)
        end
    end
end

tabAutoBtn.MouseButton1Click:Connect(function() switchTab("auto") end)
tabManualBtn.MouseButton1Click:Connect(function() switchTab("manual") end)
tabEnchantBtn.MouseButton1Click:Connect(function() switchTab("enchant") end)
switchTab("auto")

-- ==========================================
-- PAGE 1: AUTO & SERVER
-- ==========================================
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, 0, 0, 28)
toggleBtn.Position = UDim2.new(0, 0, 0, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
toggleBtn.Text = "AUTO-TRADE: AKTIF (AMAN)"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 11
toggleBtn.Parent = pageAuto
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 7)

local stockBox = Instance.new("Frame")
stockBox.Size = UDim2.new(1, 0, 0, 24)
stockBox.Position = UDim2.new(0, 0, 0, 33)
stockBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
stockBox.BorderSizePixel = 0
stockBox.Parent = pageAuto
Instance.new("UICorner", stockBox).CornerRadius = UDim.new(0, 6)

local stockStroke = Instance.new("UIStroke")
stockStroke.Color = Color3.fromRGB(45, 55, 78)
stockStroke.Thickness = 1
stockStroke.Parent = stockBox

local stockLabel = Instance.new("TextLabel")
stockLabel.Size = UDim2.new(1, -12, 1, 0)
stockLabel.Position = UDim2.new(0, 6, 0, 0)
stockLabel.BackgroundTransparency = 1
stockLabel.Text = "Menghitung stok memori..."
stockLabel.TextColor3 = Color3.fromRGB(125, 211, 252)
stockLabel.Font = Enum.Font.GothamBold
stockLabel.TextSize = 10
stockLabel.TextXAlignment = Enum.TextXAlignment.Left
stockLabel.Parent = stockBox

local statusBox = Instance.new("Frame")
statusBox.Size = UDim2.new(1, 0, 0, 34)
statusBox.Position = UDim2.new(0, 0, 0, 62)
statusBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
statusBox.BorderSizePixel = 0
statusBox.Parent = pageAuto
Instance.new("UICorner", statusBox).CornerRadius = UDim.new(0, 7)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -12, 1, -4)
statusLabel.Position = UDim2.new(0, 6, 0, 2)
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
statsLabel.Size = UDim2.new(1, 0, 0, 16)
statsLabel.Position = UDim2.new(0, 0, 0, 100)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = string.format("Akun: %s | Terbaca: 0 ID | Terkirim: 0", LocalPlayer.Name)
statsLabel.TextColor3 = Color3.fromRGB(180, 190, 215)
statsLabel.Font = Enum.Font.Gotham
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = pageAuto

local serverBox = Instance.new("Frame")
serverBox.Size = UDim2.new(1, 0, 0, 74)
serverBox.Position = UDim2.new(0, 0, 0, 120)
serverBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
serverBox.BorderSizePixel = 0
serverBox.Parent = pageAuto
Instance.new("UICorner", serverBox).CornerRadius = UDim.new(0, 7)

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
urlInput.PlaceholderText = "http://ip-atau-domain:port"
urlInput.TextColor3 = Color3.fromRGB(235, 240, 255)
urlInput.Font = Enum.Font.Gotham
urlInput.TextSize = 10
urlInput.ClearTextOnFocus = false
urlInput.TextXAlignment = Enum.TextXAlignment.Left
urlInput.ClipsDescendants = true
urlInput.Parent = serverBox
Instance.new("UICorner", urlInput).CornerRadius = UDim.new(0, 5)

local saveUrlBtn = Instance.new("TextButton")
saveUrlBtn.Size = UDim2.new(0, 54, 0, 23)
saveUrlBtn.Position = UDim2.new(1, -58, 0, 19)
saveUrlBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
saveUrlBtn.Text = "Simpan"
saveUrlBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveUrlBtn.Font = Enum.Font.GothamBold
saveUrlBtn.TextSize = 10
saveUrlBtn.Parent = serverBox
Instance.new("UICorner", saveUrlBtn).CornerRadius = UDim.new(0, 5)

local keyInput = Instance.new("TextBox")
keyInput.Size = UDim2.new(1, -68, 0, 23)
keyInput.Position = UDim2.new(0, 6, 0, 46)
keyInput.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
keyInput.Text = CONFIG.API_KEY
keyInput.PlaceholderText = "API Key Server"
keyInput.TextColor3 = Color3.fromRGB(200, 210, 235)
keyInput.Font = Enum.Font.Gotham
keyInput.TextSize = 10
keyInput.ClearTextOnFocus = false
keyInput.TextXAlignment = Enum.TextXAlignment.Left
keyInput.ClipsDescendants = true
keyInput.Parent = serverBox
Instance.new("UICorner", keyInput).CornerRadius = UDim.new(0, 5)

local pingBtn = Instance.new("TextButton")
pingBtn.Size = UDim2.new(0, 54, 0, 23)
pingBtn.Position = UDim2.new(1, -58, 0, 46)
pingBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
pingBtn.Text = "Tes"
pingBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
pingBtn.Font = Enum.Font.GothamBold
pingBtn.TextSize = 10
pingBtn.Parent = serverBox
Instance.new("UICorner", pingBtn).CornerRadius = UDim.new(0, 5)

local scanStockBtn = Instance.new("TextButton")
scanStockBtn.Size = UDim2.new(0.63, -3, 0, 26)
scanStockBtn.Position = UDim2.new(0, 0, 0, 200)
scanStockBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
scanStockBtn.Text = "Hitung Stok"
scanStockBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
scanStockBtn.Font = Enum.Font.GothamBold
scanStockBtn.TextSize = 11
scanStockBtn.Parent = pageAuto
Instance.new("UICorner", scanStockBtn).CornerRadius = UDim.new(0, 6)

local debugBtn = Instance.new("TextButton")
debugBtn.Size = UDim2.new(0.37, -3, 0, 26)
debugBtn.Position = UDim2.new(0.63, 3, 0, 200)
debugBtn.BackgroundColor3 = Color3.fromRGB(45, 55, 80)
debugBtn.Text = "Cek Memori"
debugBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
debugBtn.Font = Enum.Font.GothamBold
debugBtn.TextSize = 10
debugBtn.Parent = pageAuto
Instance.new("UICorner", debugBtn).CornerRadius = UDim.new(0, 6)

-- ==========================================
-- PAGE 2: KIRIM MANUAL
-- ==========================================
local manualTargetInput = Instance.new("TextBox")
manualTargetInput.Size = UDim2.new(1, 0, 0, 26)
manualTargetInput.Position = UDim2.new(0, 0, 0, 2)
manualTargetInput.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
manualTargetInput.Text = ""
manualTargetInput.PlaceholderText = "Username Roblox Pembeli..."
manualTargetInput.TextColor3 = Color3.fromRGB(240, 245, 255)
manualTargetInput.PlaceholderColor3 = Color3.fromRGB(120, 130, 155)
manualTargetInput.Font = Enum.Font.Gotham
manualTargetInput.TextSize = 11
manualTargetInput.ClearTextOnFocus = false
manualTargetInput.Parent = pageManual
Instance.new("UICorner", manualTargetInput).CornerRadius = UDim.new(0, 6)

local manualItemList = {
    { label = "Evolved Enchant Stone", code = "evolved_enchant_stone" },
    { label = "Super Enchant Stone",   code = "super_enchant_stone" },
    { label = "Enchant Stone",         code = "enchant_stone" },
    { label = "Runic Enchant Stone",   code = "runic_enchant_stone" },
    { label = "Candy Enchant Stone",   code = "candy_enchant_stone" },
    { label = "Eggy Enchant Stone",    code = "eggy_enchant_stone" },
    { label = "Blob Shark",            code = "blob_shark" },
    { label = "Blob",                  code = "blob" },
}
local selectedManualIdx = 1

local manualItemBtn = Instance.new("TextButton")
manualItemBtn.Size = UDim2.new(1, 0, 0, 28)
manualItemBtn.Position = UDim2.new(0, 0, 0, 34)
manualItemBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
manualItemBtn.Text = "Item: " .. manualItemList[selectedManualIdx].label .. " (Klik Ganti)"
manualItemBtn.TextColor3 = Color3.fromRGB(125, 211, 252)
manualItemBtn.Font = Enum.Font.GothamBold
manualItemBtn.TextSize = 10
manualItemBtn.Parent = pageManual
Instance.new("UICorner", manualItemBtn).CornerRadius = UDim.new(0, 6)

manualItemBtn.MouseButton1Click:Connect(function()
    selectedManualIdx = (selectedManualIdx % #manualItemList) + 1
    manualItemBtn.Text = "Item: " .. manualItemList[selectedManualIdx].label .. " (Klik Ganti)"
end)

local manualQtyInput = Instance.new("TextBox")
manualQtyInput.Size = UDim2.new(1, 0, 0, 26)
manualQtyInput.Position = UDim2.new(0, 0, 0, 68)
manualQtyInput.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
manualQtyInput.Text = "1"
manualQtyInput.PlaceholderText = "Jumlah kirim (contoh: 20)"
manualQtyInput.TextColor3 = Color3.fromRGB(240, 245, 255)
manualQtyInput.Font = Enum.Font.GothamBold
manualQtyInput.TextSize = 11
manualQtyInput.ClearTextOnFocus = false
manualQtyInput.Parent = pageManual
Instance.new("UICorner", manualQtyInput).CornerRadius = UDim.new(0, 6)

local manualStatusLabel = Instance.new("TextLabel")
manualStatusLabel.Size = UDim2.new(1, 0, 0, 48)
manualStatusLabel.Position = UDim2.new(0, 0, 0, 100)
manualStatusLabel.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
manualStatusLabel.Text = "Siap kirim manual (auto-kloter maks 20 slot/trade)."
manualStatusLabel.TextColor3 = Color3.fromRGB(180, 195, 220)
manualStatusLabel.Font = Enum.Font.Gotham
manualStatusLabel.TextSize = 10
manualStatusLabel.TextWrapped = true
manualStatusLabel.Parent = pageManual
Instance.new("UICorner", manualStatusLabel).CornerRadius = UDim.new(0, 6)

local sendManualBtn = Instance.new("TextButton")
sendManualBtn.Size = UDim2.new(1, 0, 0, 30)
sendManualBtn.Position = UDim2.new(0, 0, 0, 156)
sendManualBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
sendManualBtn.Text = "Kirim Sekarang"
sendManualBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
sendManualBtn.Font = Enum.Font.GothamBold
sendManualBtn.TextSize = 11
sendManualBtn.Parent = pageManual
Instance.new("UICorner", sendManualBtn).CornerRadius = UDim.new(0, 6)

-- ==========================================
-- PAGE 3: CEK ENCHANT (MURNI DARI MEMORI TANPA BUKA TAS)
-- ==========================================
local enchantHeaderLabel = Instance.new("TextLabel")
enchantHeaderLabel.Size = UDim2.new(1, 0, 0, 16)
enchantHeaderLabel.Position = UDim2.new(0, 0, 0, 0)
enchantHeaderLabel.BackgroundTransparency = 1
enchantHeaderLabel.Text = "Cek Enchant Stone (Direct Memory Scan):"
enchantHeaderLabel.TextColor3 = Color3.fromRGB(210, 220, 245)
enchantHeaderLabel.Font = Enum.Font.GothamBold
enchantHeaderLabel.TextSize = 10
enchantHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
enchantHeaderLabel.Parent = pageEnchant

local refreshEnchBtn = Instance.new("TextButton")
refreshEnchBtn.Size = UDim2.new(0.49, 0, 0, 24)
refreshEnchBtn.Position = UDim2.new(0, 0, 0, 20)
refreshEnchBtn.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
refreshEnchBtn.Text = "Refresh"
refreshEnchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshEnchBtn.Font = Enum.Font.GothamBold
refreshEnchBtn.TextSize = 10
refreshEnchBtn.Parent = pageEnchant
Instance.new("UICorner", refreshEnchBtn).CornerRadius = UDim.new(0, 6)

local checkEnchBtn = Instance.new("TextButton")
checkEnchBtn.Size = UDim2.new(0.49, 0, 0, 24)
checkEnchBtn.Position = UDim2.new(0.51, 0, 0, 20)
checkEnchBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
checkEnchBtn.Text = "Cek"
checkEnchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
checkEnchBtn.Font = Enum.Font.GothamBold
checkEnchBtn.TextSize = 10
checkEnchBtn.Parent = pageEnchant
Instance.new("UICorner", checkEnchBtn).CornerRadius = UDim.new(0, 6)

local enchantOutputBox = Instance.new("TextLabel")
enchantOutputBox.Size = UDim2.new(1, 0, 0, 176)
enchantOutputBox.Position = UDim2.new(0, 0, 0, 50)
enchantOutputBox.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
enchantOutputBox.Text = "Klik Refresh / Cek untuk memindai memori..."
enchantOutputBox.TextColor3 = Color3.fromRGB(225, 235, 255)
enchantOutputBox.Font = Enum.Font.Gotham
enchantOutputBox.TextSize = 10
enchantOutputBox.TextWrapped = true
enchantOutputBox.TextXAlignment = Enum.TextXAlignment.Left
enchantOutputBox.TextYAlignment = Enum.TextYAlignment.Top
enchantOutputBox.Parent = pageEnchant
Instance.new("UICorner", enchantOutputBox).CornerRadius = UDim.new(0, 6)

local enchPad = Instance.new("UIPadding")
enchPad.PaddingTop = UDim.new(0, 6)
enchPad.PaddingLeft = UDim.new(0, 8)
enchPad.PaddingRight = UDim.new(0, 8)
enchPad.Parent = enchantOutputBox

-- Footer Copyright
local copyrightLabel = Instance.new("TextLabel")
copyrightLabel.Size = UDim2.new(1, -20, 0, 16)
copyrightLabel.Position = UDim2.new(0, 10, 1, -18)
copyrightLabel.BackgroundTransparency = 1
copyrightLabel.Text = "© 2026 axystore • All Rights Reserved"
copyrightLabel.TextColor3 = Color3.fromRGB(130, 142, 172)
copyrightLabel.Font = Enum.Font.GothamSemibold
copyrightLabel.TextSize = 9
copyrightLabel.TextXAlignment = Enum.TextXAlignment.Center
copyrightLabel.Parent = mainFrame

-- ==========================================
-- 5. FUNGSI UPDATE TAMPILAN & TOMBOL GUI
-- ==========================================
local function updateStatus(msg, color)
    statusLabel.Text = "Status: " .. msg
    statusLabel.TextColor3 = color or Color3.fromRGB(148, 226, 213)
end

local function refreshStats()
    statsLabel.Text = string.format(
        "Akun: %s | Terbaca: %d ID | Terkirim: %d",
        LocalPlayer.Name,
        STATE.totalReadableIDs,
        STATE.totalItemsSent
    )
end

local function updateEnchantTabView(inventory, totalIDs)
    local lines = { "STOK ENCHANT STONE (MEMORI):" }
    local totalStoneCount = 0

    for _, stoneName in ipairs(ENCHANT_STONE_ORDER) do
        local cnt = inventory[stoneName] and #inventory[stoneName] or 0
        totalStoneCount = totalStoneCount + cnt
        table.insert(lines, string.format("• %s: %d", stoneName, cnt))
    end

    local sharkCount = inventory["Blob Shark"] and #inventory["Blob Shark"] or 0
    table.insert(lines, string.format("• Blob Shark: %d", sharkCount))
    table.insert(lines, string.format("Total Batu: %d | Total ID Memori: %d", totalStoneCount, totalIDs))

    local rodEnchants = scanEquippedRodEnchants()
    table.insert(lines, "\nENCHANT JORAN TERPASANG:")
    if #rodEnchants > 0 then
        for _, info in ipairs(rodEnchants) do
            table.insert(lines, "• " .. info)
        end
    else
        table.insert(lines, "• (Tidak ada joran ber-enchant aktif)")
    end

    enchantOutputBox.Text = table.concat(lines, "\n")
end

local function refreshStockMonitor(forceDbRebuild)
    if forceDbRebuild then
        buildItemDatabase(true)
    end

    local inventory, totalIDs = scanInventoryMemory()
    STATE.evoStock = #inventory["Evolved Enchant Stone"]
    STATE.blobSharkStock = #inventory["Blob Shark"]

    refreshStats()
    updateEnchantTabView(inventory, totalIDs)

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

    updateStatus(string.format("Selesai! Evo: %d | Shark: %d (Total %d ID)", STATE.evoStock, STATE.blobSharkStock, totalIDs))
end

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

scanStockBtn.MouseButton1Click:Connect(function()
    scanStockBtn.Text = "Memindai..."
    task.spawn(function()
        refreshStockMonitor(true)
        scanStockBtn.Text = "Hitung Stok"
    end)
end)

debugBtn.MouseButton1Click:Connect(function()
    refreshStockMonitor(true)
    if #STATE.unmappedSamples > 0 then
        updateStatus("ID belum terpetakan: " .. table.concat(STATE.unmappedSamples, ", "), Color3.fromRGB(255, 215, 120))
    else
        updateStatus(string.format("Semua %d ID memori dikenali!", STATE.totalReadableIDs), Color3.fromRGB(110, 231, 183))
    end
end)

refreshEnchBtn.MouseButton1Click:Connect(function()
    refreshStockMonitor(true)
end)

checkEnchBtn.MouseButton1Click:Connect(function()
    refreshStockMonitor(false)
end)

-- ==========================================
-- 6. HELPER JEDA ACAK, REMOTE & ANTI-AFK
-- ==========================================
local function randomDelay(minSec, maxSec)
    task.wait(minSec + (math.random() * (maxSec - minSec)))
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
-- 7. PENDETEKSI LAYAR TRADE GAME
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
                if obj.AbsoluteSize.X >= 220 and obj.AbsoluteSize.Y >= 160 and isGuiActuallyVisible(obj) then
                    return true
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
-- 8. VALIDASI PEMBELI & EKSEKUSI TRADE (AUTO + MANUAL)
-- ==========================================
local function findPlayerCaseInsensitive(username)
    if not username then return nil end
    local target = string.lower(tostring(username):gsub("^%s*(.-)%s*$", "%1"))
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

local function executeSingleTradeBatch(buyer, category, batchUUIDs, batchIndex, totalBatches, allowWhenPaused)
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
        if not allowWhenPaused and not STATE.enabled then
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

-- Handler Tombol Kirim Manual
sendManualBtn.MouseButton1Click:Connect(function()
    if STATE.isProcessing then
        manualStatusLabel.Text = "Sedang memproses trade lain, tunggu selesai..."
        return
    end

    local targetName = manualTargetInput.Text
    local buyer = findPlayerCaseInsensitive(targetName)
    if not buyer then
        manualStatusLabel.Text = "Pembeli '" .. tostring(targetName) .. "' tidak ditemukan di server!"
        return
    end

    local qty = math.max(1, math.floor(tonumber(manualQtyInput.Text) or 1))
    local specEntry = manualItemList[selectedManualIdx]
    local itemSpec = CONFIG.ITEM_MAP[specEntry.code]

    task.spawn(function()
        STATE.isProcessing = true
        sendManualBtn.Text = "Mengirim..."

        local uuids = collectAvailableUUIDs(itemSpec.name, qty)
        if #uuids < qty then
            manualStatusLabel.Text = string.format("Stok %s kurang! Butuh %d, terbaca %d.", itemSpec.name, qty, #uuids)
            STATE.isProcessing = false
            sendManualBtn.Text = "Kirim Sekarang"
            return
        end

        local batches = chunkUUIDs(uuids, CONFIG.MAX_SLOTS_PER_TRADE)
        local sent = 0
        for idx, batch in ipairs(batches) do
            manualStatusLabel.Text = string.format("Mengirim kloter %d/%d ke %s...", idx, #batches, buyer.Name)
            local ok, res = executeSingleTradeBatch(buyer, itemSpec.category, batch, idx, #batches, true)
            if not ok then
                manualStatusLabel.Text = "Gagal: " .. tostring(res)
                refreshStockMonitor(false)
                STATE.isProcessing = false
                sendManualBtn.Text = "Kirim Sekarang"
                return
            end
            sent = sent + res
        end

        STATE.totalItemsSent = STATE.totalItemsSent + sent
        refreshStockMonitor(false)
        manualStatusLabel.Text = string.format("Sukses kirim %dx %s ke %s!", sent, itemSpec.name, buyer.Name)
        STATE.isProcessing = false
        sendManualBtn.Text = "Kirim Sekarang"
    end)
end)

-- Proses Order Otomatis dari Backend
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
        refreshStockMonitor(false)
        STATE.isProcessing = false
        return
    end

    local batches = chunkUUIDs(allUUIDs, CONFIG.MAX_SLOTS_PER_TRADE)
    local totalBatches = #batches
    local totalSent = 0

    for batchIdx, batchUUIDs in ipairs(batches) do
        if not STATE.enabled then
            refreshStockMonitor(false)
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
            refreshStockMonitor(false)
            STATE.isProcessing = false
            return
        end

        local ok, res = executeSingleTradeBatch(currentBuyer, itemSpec.category, batchUUIDs, batchIdx, totalBatches, false)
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

            refreshStockMonitor(false)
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
    refreshStockMonitor(false)
    updateStatus(string.format("Selesai kirim %dx %s ke %s!", totalSent, itemSpec.name, buyer.Name), Color3.fromRGB(120, 255, 170))
    STATE.isProcessing = false
end

-- ==========================================
-- 9. MAIN LOOP (ORDER POLLING & STOCK MONITOR)
-- ==========================================
initAntiAFK()
initAutoReconnect()

task.spawn(function()
    task.wait(1.5)
    refreshStockMonitor(true)
end)

task.spawn(function()
    while task.wait(CONFIG.STOCK_SCAN_INTERVAL) do
        if not STATE.isProcessing then
            refreshStockMonitor(false)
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
