-- Paporotnic mini-loader v0.1.0-test
local API = "https://paporotnic.duckdns.org/v1/hub/fetch"
local HttpService = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
assert(player, "Paporotnic: войдите в игру перед запуском.")
local global = type(getgenv) == "function" and getgenv() or _G
if type(global.__PaporotnicMiniLoaderStop) == "function" then
    pcall(global.__PaporotnicMiniLoaderStop)
end

local alive, busy, serial = true, false, 0
local connections = {}
local gui = Instance.new("ScreenGui")
gui.Name = "PaporotnicMiniLoader"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local panel = create("Frame", {
    Size = UDim2.fromOffset(390, 250),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Color3.fromRGB(14, 20, 29),
    BorderSizePixel = 0,
}, gui)
create("UICorner", {CornerRadius = UDim.new(0, 14)}, panel)
create("UISizeConstraint", {MaxSize = Vector2.new(390, 250)}, panel)
create("TextLabel", {
    Text = "PAPOROTNIC HUB", TextSize = 22, Font = Enum.Font.GothamBold,
    TextColor3 = Color3.fromRGB(118, 232, 187), BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 15), Size = UDim2.new(1, -70, 0, 36),
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local close = create("TextButton", {
    Name = "MiniClose", Text = "×", TextSize = 24,
    TextColor3 = Color3.fromRGB(230, 237, 246), BackgroundTransparency = 1,
    Position = UDim2.new(1, -44, 0, 15), Size = UDim2.fromOffset(30, 36),
}, panel)
local input = create("TextBox", {
    Name = "MiniKey", Text = "", PlaceholderText = "Введите ключ доступа",
    ClearTextOnFocus = false, TextSize = 15, Font = Enum.Font.Gotham,
    TextColor3 = Color3.fromRGB(230, 237, 246),
    BackgroundColor3 = Color3.fromRGB(24, 34, 47),
    Position = UDim2.fromOffset(20, 65), Size = UDim2.new(1, -40, 0, 42),
}, panel)
local submit = create("TextButton", {
    Name = "MiniSubmit", Text = "Открыть хаб", TextSize = 16, Font = Enum.Font.GothamBold,
    TextColor3 = Color3.fromRGB(12, 22, 24),
    BackgroundColor3 = Color3.fromRGB(118, 232, 187),
    Position = UDim2.fromOffset(20, 119), Size = UDim2.new(1, -40, 0, 42),
}, panel)
local status = create("TextLabel", {
    Name = "MiniStatus", Text = "Ключ проверяется на сервере.", TextSize = 13,
    TextColor3 = Color3.fromRGB(186, 200, 217), BackgroundTransparency = 1,
    Position = UDim2.fromOffset(20, 172), Size = UDim2.new(1, -40, 0, 62),
    TextWrapped = true,
}, panel)
local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end
local function stop()
    if not alive then return end
    alive = false
    serial += 1
    input.Text = ""
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    gui:Destroy()
    if global.__PaporotnicMiniLoaderStop == stop then
        global.__PaporotnicMiniLoaderStop = nil
    end
end
global.__PaporotnicMiniLoaderStop = stop
connect(close.MouseButton1Click, stop)

local messages = {
    invalid_key = "Ключ не найден. Проверьте введённый ключ.",
    expired = "Срок действия ключа истёк.",
    revoked = "Ключ отозван.",
    hwid_required = "Для Lifetime нужен gethwid в вашем экзекьюторе.",
    hwid_mismatch = "Ключ Lifetime привязан к другому устройству.",
    rate_limited = "Слишком много запросов. Повторите позже.",
    launcher_unavailable = "На сервере пока нет доступной версии хаба.",
}
local function deviceHWID()
    local fn = type(gethwid) == "function" and gethwid or global.gethwid
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn)
    if ok and type(value) == "string" and #value >= 8 and #value <= 256 and value:match("^[!-~]+$") then
        return value
    end
    return nil
end
local function begin()
    if not alive or busy then return end
    local key = input.Text:match("^%s*(.-)%s*$")
    if #key < 4 or #key > 128 then
        status.Text = "Введите ключ доступа."
        return
    end
    local requester = (syn and syn.request) or http_request or request
    if type(requester) ~= "function" or type(loadstring) ~= "function" then
        status.Text = "Экзекьютор должен поддерживать request и loadstring."
        return
    end
    busy = true
    serial += 1
    local attempt = serial
    submit.Active = false
    status.Text = "Проверяем ключ и загружаем хаб…"
    local function failed(message)
        if not alive or serial ~= attempt then return end
        busy = false
        serial += 1
        key = nil
        submit.Active = true
        status.Text = message
    end
    task.delay(20, function()
        failed("Сервер не ответил за 20 секунд. Повторите попытку.")
    end)
    task.spawn(function()
        local ok, response = pcall(requester, {
            Url = API, Method = "POST", Timeout = 20,
            Headers = {["Content-Type"] = "application/json"},
            Body = HttpService:JSONEncode({key = key, hub = "paporotnic-hub", hwid = deviceHWID()}),
        })
        if not alive or attempt ~= serial then key = nil; return end
        if not ok or type(response) ~= "table" or type(response.Body) ~= "string" or #response.Body > 6 * 8 * 1024 * 1024 + 4096 then
            failed("Ошибка связи с сервером.")
            return
        end
        local parsed, data = pcall(HttpService.JSONDecode, HttpService, response.Body)
        if not parsed or type(data) ~= "table" then
            failed("Сервер вернул неверный ответ.")
            return
        end
        local codeStatus = tonumber(response.StatusCode or response.Status)
        if codeStatus ~= 200 or data.ok ~= true then
            failed(messages[data.code] or "Сервер отклонил запрос. Повторите позже.")
            return
        end
        if type(data.code) ~= "string" or #data.code == 0 or #data.code > 8 * 1024 * 1024
            or type(data.version) ~= "string" or #data.version > 48
            or type(data.sha256) ~= "string" or #data.sha256 ~= 64 or not data.sha256:match("^%x+$") then
            failed("Неполный ответ сервера.")
            return
        end
        local compiled, chunk = pcall(loadstring, data.code, "@PaporotnicHub")
        data.code = nil
        if not compiled or type(chunk) ~= "function" then
            failed("Опубликованная версия хаба содержит ошибку загрузки.")
            return
        end
        local context = {key = key}
        key = nil
        stop()
        local launched = pcall(chunk, context)
        context.key = nil
        if not launched then
            warn("[Paporotnic] Ошибка запуска хаба. Перезапустите минилоадер или обратитесь в поддержку.")
        end
    end)
end
connect(submit.MouseButton1Click, begin)
connect(input.FocusLost, function(enterPressed)
    if enterPressed then begin() end
end)
