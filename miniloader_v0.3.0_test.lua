-- Paporotnic mini-loader v0.3.0-test
local API = "https://paporotnic.duckdns.org/v1/hub/fetch"
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
assert(player, "Paporotnic: войдите в игру перед запуском.")
local global = type(getgenv) == "function" and getgenv() or _G
if type(global.__PaporotnicMiniLoaderStop) == "function" then
    pcall(global.__PaporotnicMiniLoaderStop)
end

if type(global.__PaporotnicLauncherStop) == "function" then
    pcall(global.__PaporotnicLauncherStop)
end
local alive, busy, serial = true, false, 0
local fetching = false
local launcherStop
local supportsFiles = type(readfile) == "function" and type(writefile) == "function"
local function readJSON(path)
    if type(readfile) ~= "function" then return nil end
    local ok, body = pcall(readfile, path)
    if not ok or type(body) ~= "string" or #body > 16384 then return nil end
    local parsed, data = pcall(HttpService.JSONDecode, HttpService, body)
    return parsed and type(data) == "table" and data or nil
end
local preferences = readJSON("PaporotnicHub/preferences.json") or {}
local rememberMe = supportsFiles and preferences.rememberMe == true

local strings = {
    ru = {
        key="Введите ключ доступа",
        enter="АКТИВИРОВАТЬ",
        gateSubtitle="Для доступа к хабу требуется ключ",
        gateIdle="Введите ключ для продолжения.",
        recentForget="ЗАБЫТЬ КЛЮЧ",
        recentForgot="Сохранённый временный ключ удалён.",
        recentForgetError="Не удалось очистить сохранённый временный ключ.",
        recentPrefilled="Ключ подставлен. Нажми «Активировать».",
        rememberChecking="Проверяем сохранённый ключ через сервер...",
        rememberUnavailable="Исполнитель не поддерживает readfile/writefile. Запоминание недоступно.",
        verifyFail="Проверка недоступна.",
        activated="Ключ подтверждён!",
        invalid="Ключ не принят.",
    },
    en = {
        key="Enter access key",
        enter="ACTIVATE",
        gateSubtitle="An access key is required to continue",
        gateIdle="Enter your key to continue.",
        recentForget="FORGET KEY",
        recentForgot="Saved temporary key cleared.",
        recentForgetError="Could not clear your saved temporary key.",
        recentPrefilled="Temporary key prefilled. Press Activate.",
        rememberChecking="Checking saved key with server...",
        rememberUnavailable="This executor does not support readfile/writefile. Cannot remember keys.",
        verifyFail="Verification is unavailable.",
        activated="Key accepted!",
        invalid="Key was rejected.",
    },
}
local lang = preferences.language == "ru" and "ru" or "en"
local function T(k)return (strings[lang] or strings.en)[k] or k end
local themes = {
    forest = {
        background=Color3.fromRGB(7,10,11), panel=Color3.fromRGB(14,18,20),
        card=Color3.fromRGB(18,27,23), highlight=Color3.fromRGB(101,244,43),
        text=Color3.fromRGB(246,251,248), muted=Color3.fromRGB(156,170,162),
        border=Color3.fromRGB(46,65,53), alert=Color3.fromRGB(255,139,150),
        fern=Color3.fromRGB(103,153,84), fern2=Color3.fromRGB(131,186,108),
        fernShadow=Color3.fromRGB(41,60,39)
    },
    ocean = {
        background=Color3.fromRGB(10,17,29), panel=Color3.fromRGB(20,32,49),
        card=Color3.fromRGB(28,46,66), highlight=Color3.fromRGB(88,199,255),
        text=Color3.fromRGB(236,247,255), muted=Color3.fromRGB(150,180,205),
        border=Color3.fromRGB(60,91,125), alert=Color3.fromRGB(255,162,132),
        fern=Color3.fromRGB(103,153,84), fern2=Color3.fromRGB(131,186,108),
        fernShadow=Color3.fromRGB(41,60,39)
    },
    ember = {
        background=Color3.fromRGB(24,15,20), panel=Color3.fromRGB(42,25,31),
        card=Color3.fromRGB(57,36,43), highlight=Color3.fromRGB(255,155,112),
        text=Color3.fromRGB(255,243,237), muted=Color3.fromRGB(199,169,169),
        border=Color3.fromRGB(117,70,73), alert=Color3.fromRGB(255,206,108),
        fern=Color3.fromRGB(103,153,84), fern2=Color3.fromRGB(131,186,108),
        fernShadow=Color3.fromRGB(41,60,39)
    },
    violet = {
        background=Color3.fromRGB(18,15,29), panel=Color3.fromRGB(31,26,49),
        card=Color3.fromRGB(44,36,65), highlight=Color3.fromRGB(197,158,255),
        text=Color3.fromRGB(247,242,255), muted=Color3.fromRGB(186,169,212),
        border=Color3.fromRGB(90,74,128), alert=Color3.fromRGB(255,155,175),
        fern=Color3.fromRGB(103,153,84), fern2=Color3.fromRGB(131,186,108),
        fernShadow=Color3.fromRGB(41,60,39)
    }
}
local function parseAccentHex(input)
    if type(input) ~= "string" then return nil end
    local hex=input:gsub("%s+", ""):upper()
    local r,g,b=hex:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not r then return nil end
    r,g,b=tonumber(r,16),tonumber(g,16),tonumber(b,16)
    if 0.299*r + 0.587*g + 0.114*b < 140 then return nil end
    return string.format("#%02X%02X%02X",r,g,b), Color3.fromRGB(r,g,b)
end
local palette = table.clone(themes[preferences.theme] or themes.forest)
local _, accent = parseAccentHex(preferences.accentHex)
if accent then palette.highlight = accent end
preferences = nil
local connections = {}
local introBlur
local tweens = {}
local verifyingKey = false
local uiPhase = "AUTH"
local gui = Instance.new("ScreenGui")
gui.Name = "PaporotnicMiniLoader"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local screen = gui
local function connect(signal, callback)
    table.insert(connections, signal:Connect(callback))
end
local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end
local function corner(target, radius)
    return create("UICorner", {CornerRadius=UDim.new(0,radius or 10)}, target)
end
local function pad(parent, x, y)
    return create("UIPadding", {PaddingLeft=UDim.new(0,x), PaddingRight=UDim.new(0,x), PaddingTop=UDim.new(0,y), PaddingBottom=UDim.new(0,y)}, parent)
end
local function txt(parent, value, size, color, height, align)
    return create("TextLabel", {
        Size=UDim2.new(1,0,0,height or 28), BackgroundTransparency=1,
        Font=Enum.Font.Gotham, TextColor3=color or palette.text,
        Text= tostring(value or ""), TextSize=size or 14,
        TextXAlignment=align or Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Center, TextWrapped=true
    }, parent)
end
local function button(parent, label, width, height, click, accent)
    local b = create("TextButton", {
        Size=UDim2.fromOffset(width or 145,height or 35), BackgroundColor3=accent and palette.highlight or palette.card,
        BorderSizePixel=0, Font=Enum.Font.GothamBold,
        TextColor3=accent and palette.background or palette.text,
        TextSize=13, Text=label, AutoButtonColor=true
    }, parent)
    corner(b,8)
    if click then connect(b.MouseButton1Click,click) end
    return b
end
local authInput, authStatusLabel, authSubmitButton, recentForgetButton
local function stop()
    if not alive then return end
    alive = false
    serial += 1
    authInput.Text = ""
    if launcherStop and global.__PaporotnicLauncherStop == launcherStop then
        pcall(launcherStop)
    end
    launcherStop = nil
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    for _, tween in ipairs(tweens) do pcall(function() tween:Cancel() end) end
    table.clear(tweens)
    if introBlur then introBlur:Destroy(); introBlur = nil end
    gui:Destroy()
    if global.__PaporotnicMiniLoaderStop == stop then
        global.__PaporotnicMiniLoaderStop = nil
    end
end
global.__PaporotnicMiniLoaderStop = stop
local function info(text, warning)
    authStatusLabel.Text = tostring(text)
    authStatusLabel.TextColor3 = warning and palette.alert or palette.highlight
    authSubmitButton.Text = verifyingKey and (lang=="ru" and "ПРОВЕРЯЕМ..." or "VERIFYING...") or T("enter")
    authSubmitButton.Active = not verifyingKey
    authSubmitButton.AutoButtonColor = not verifyingKey
end
local function clearRecentTemporaryKey()
    local path = "PaporotnicHub/recent-temporary.json"
    if type(delfile) == "function" then
        local ok = pcall(delfile, path)
        if ok then return true end
    end
    if type(writefile) == "function" then
        if type(makefolder) == "function" then pcall(makefolder, "PaporotnicHub") end
        return pcall(writefile, path, HttpService:JSONEncode({version=1}))
    end
    return false
end
    local overlay=create("Frame",{
        Name="PaporotnicGateOverlay", Size=UDim2.fromScale(1,1),
        Position=UDim2.fromScale(0,0), BackgroundColor3=palette.background,
        BackgroundTransparency=0.57, BorderSizePixel=0,
        Active=true, ZIndex=100
    },screen)

    local Lighting=game:GetService("Lighting")
    local blur=Instance.new("BlurEffect")
    blur.Name="PaporotnicLauncherIntroBlur"
    blur.Size=0
    blur.Enabled=true
    blur.Parent=Lighting
    introBlur=blur
    TweenService:Create(blur,TweenInfo.new(0.55,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
        Size=9
    }):Play()

    local glow=create("Frame",{
        Name="GateAmbientGlow", AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(514,394),
        BackgroundColor3=palette.highlight,BackgroundTransparency=0.975,
        BorderSizePixel=0,ZIndex=101
    },overlay)
    corner(glow,22)
    create("UIStroke",{Thickness=8,Color=palette.highlight,Transparency=0.965},glow)

    local gate=create("Frame",{
        Name="AccessGate", AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(480,370),
        BackgroundColor3=palette.panel, BackgroundTransparency=0.025,
        BorderSizePixel=0,ZIndex=102
    },overlay)
    corner(gate,15)
    create("UIStroke",{Thickness=1.5,Color=palette.highlight,Transparency=0.62},gate)

    local miniAccent=create("Frame",{
        Position=UDim2.fromOffset(28,28),Size=UDim2.fromOffset(34,3),
        BackgroundColor3=palette.highlight,BorderSizePixel=0,ZIndex=103
    },gate)
    corner(miniAccent,3)

    local authBody=create("CanvasGroup",{
        Name="AuthContent", Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        BorderSizePixel=0,GroupTransparency=0,Visible=true,ZIndex=104
    },gate)

    local authTitle=txt(authBody,"PAPOROTNIC HUB",27,palette.text,42)
    authTitle.Font=Enum.Font.GothamBold
    authTitle.Position=UDim2.fromOffset(28,55)
    authTitle.Size=UDim2.new(1,-56,0,42)
    local authSub=txt(authBody,T("gateSubtitle"),13,palette.muted,24)
    authSub.Position=UDim2.fromOffset(29,94)
    authSub.Size=UDim2.new(1,-58,0,24)

    authInput=create("TextBox",{
        Name="AccessKeyInput",Size=UDim2.new(1,-58,0,42),
        Position=UDim2.fromOffset(29,132),BackgroundColor3=palette.card,
        BackgroundTransparency=0.05,BorderSizePixel=0,ClearTextOnFocus=false,
        Text="",PlaceholderText=T("key"),Font=Enum.Font.Gotham,
        TextSize=15,TextColor3=palette.text,PlaceholderColor3=palette.muted,
        TextXAlignment=Enum.TextXAlignment.Left
    },authBody)
    corner(authInput,8)
    pad(authInput,13,0)
    create("UIStroke",{Thickness=1,Color=palette.border,Transparency=0.28},authInput)

    local prefilledRecentKey=nil
    -- A one-click privacy control on the login screen. It is visible only
    -- when a verified temporary key has been prefilled from the local cache.
    recentForgetButton=button(authBody,T("recentForget"),116,22,function()
        if not alive or uiPhase~="AUTH" or verifyingKey then return end
        local cleared=clearRecentTemporaryKey()
        prefilledRecentKey=nil
        if authInput then authInput.Text="" end
        if recentForgetButton then recentForgetButton.Visible=false end
        info(cleared and T("recentForgot") or T("recentForgetError"),not cleared)
    end,false)
    recentForgetButton.Name="ForgetRecentTemporaryKey"
    recentForgetButton.Position=UDim2.fromOffset(335,179)
    recentForgetButton.TextSize=10
    recentForgetButton.Visible=false

    authStatusLabel=txt(authBody,T("gateIdle"),12,palette.muted,22)
    authStatusLabel.Name="KeyStatus"
    authStatusLabel.Position=UDim2.fromOffset(29,179)
    authStatusLabel.Size=UDim2.new(1,-185,0,22)
    authStatusLabel.TextWrapped=false

    authSubmitButton=button(authBody,T("enter"),422,43,nil,true)
    authSubmitButton.Name="ActivateKeyButton"
    authSubmitButton.Position=UDim2.fromOffset(29,218)

    -- Reserved actions for upcoming key distribution / lifetime purchase.
    -- These are visual-only placeholders: no URL, payment or key issuance yet.
    local keyActions=create("Frame",{
        Name="KeyOptions", Position=UDim2.fromOffset(29,276),
        Size=UDim2.fromOffset(422,40), BackgroundTransparency=1,
        BorderSizePixel=0
    },authBody)

    local getKeyButton=create("TextButton",{
        Name="GetKeyButton", Position=UDim2.fromOffset(0,0),
        Size=UDim2.fromOffset(205,40), BackgroundColor3=Color3.fromRGB(245,195,65),
        BorderSizePixel=0, Text="",
        AutoButtonColor=false, Active=false, Selectable=false
    },keyActions)
    corner(getKeyButton,9)
    create("TextLabel",{
        Name="GetKeyLabel", Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1, Text="GET KEY",
        Font=Enum.Font.GothamBold, TextSize=13,
        TextColor3=Color3.fromRGB(49,34,9)
    },getKeyButton)
    create("UIGradient",{
        Rotation=10,
        Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(255,230,132)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(239,169,43))
        })
    },getKeyButton)
    create("UIStroke",{
        Thickness=1.4, Color=Color3.fromRGB(255,223,116), Transparency=0.36
    },getKeyButton)

    local lifetimeButton=create("TextButton",{
        Name="LifetimeButton", Position=UDim2.fromOffset(217,0),
        Size=UDim2.fromOffset(205,40), BackgroundColor3=Color3.fromRGB(24,103,69),
        BorderSizePixel=0, Text="",
        AutoButtonColor=false, Active=false, Selectable=false
    },keyActions)
    corner(lifetimeButton,9)
    create("TextLabel",{
        Name="LifetimeLabel", Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1, Text="LIFETIME",
        Font=Enum.Font.GothamBold, TextSize=13,
        TextColor3=Color3.fromRGB(241,255,246)
    },lifetimeButton)
    local lifetimeGradient=create("UIGradient",{
        Offset=Vector2.new(-0.35,0),
        Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(18,80,57)),
            ColorSequenceKeypoint.new(0.35,Color3.fromRGB(35,139,97)),
            ColorSequenceKeypoint.new(0.5,Color3.fromRGB(95,209,148)),
            ColorSequenceKeypoint.new(0.65,Color3.fromRGB(35,139,97)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(18,80,57))
        })
    },lifetimeButton)
    local lifetimeGlow=create("UIStroke",{
        Thickness=1.8, Color=Color3.fromRGB(98,238,163), Transparency=0.55
    },lifetimeButton)
    -- Soft emerald shimmer, deliberately subtle and never flashing.
    local shimmer = TweenService:Create(lifetimeGradient,
        TweenInfo.new(3.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
        {Offset=Vector2.new(0.35,0)})
    shimmer:Play();table.insert(tweens,shimmer)
    local shimmerGlow = TweenService:Create(lifetimeGlow,
        TweenInfo.new(2.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
        {Transparency=0.20,Thickness=2.3})
    shimmerGlow:Play();table.insert(tweens,shimmerGlow)

    local authFoot=txt(authBody,"PAPOROTNIC  /  SECURE ACCESS",10,palette.muted,20)
    authFoot.Position=UDim2.fromOffset(29,336)
    authFoot.Size=UDim2.new(1,-58,0,20)

    local close=button(gate,"X",29,29,function() stop() end,false)
    close.Name="CloseGate"
    close.Position=UDim2.new(1,-47,0,18)
    close.TextSize=13
    close.ZIndex=110

local messages = {
    invalid_key = T("invalid"),
    expired = lang=="ru" and "Срок действия ключа истёк." or "Key has expired.",
    revoked = lang=="ru" and "Ключ заблокирован." or "Key was revoked.",
    hwid_required = lang=="ru" and "Не удалось получить HWID устройства. Обратись в поддержку." or "Device HWID unavailable. Contact support.",
    hwid_mismatch = lang=="ru" and "HWID не совпадает. Требуется сброс привязки." or "HWID mismatch. Device reset required.",
    rate_limited = lang=="ru" and "Слишком много проверок. Попробуй позже." or "Too many attempts. Try later.",
    launcher_unavailable = lang=="ru" and "На сервере пока нет доступной версии хаба." or "No published Hub version is available.",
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
    local key = authInput.Text:match("^%s*(.-)%s*$")
    if #key < 4 or #key > 128 then
        info(T("invalid"), true)
        return
    end
    local requester = (syn and syn.request) or http_request or request
    if type(requester) ~= "function" or type(loadstring) ~= "function" then
        authStatusLabel.Text = "Экзекьютор должен поддерживать request и loadstring."
        return
    end
    busy = true
    verifyingKey = true
    fetching = true
    local selectedRemember = rememberMe
    serial += 1
    local attempt = serial
    authSubmitButton.Active = false
    info(lang=="ru" and "Проверяем ключ..." or "Verifying key...")
    local function failed(message)
        if not alive or serial ~= attempt then return end
        busy = false
        verifyingKey = false
        fetching = false
        gui.Enabled = true
        if launcherStop and global.__PaporotnicLauncherStop == launcherStop then
            pcall(launcherStop)
        end
        launcherStop = nil
        serial += 1
        key = nil
        authSubmitButton.Active = true
        info(message, true)
    end
    task.delay(20, function()
        if fetching then failed("Сервер не ответил за 20 секунд. Повторите попытку.") end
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
            local rejected = data.code == "invalid_key" or data.code == "expired" or data.code == "revoked"
            if rejected and prefilledRecentKey == key then
                clearRecentTemporaryKey()
                prefilledRecentKey = nil
                recentForgetButton.Visible = false
            end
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
        fetching = false
        gui.Enabled = false
        local context = {
            key = key,
            rememberMe = selectedRemember,
            onReady = function()
                if not alive or serial ~= attempt then return end
                launcherStop = nil
                stop()
            end,
            onFailure = function()
                failed("Повторная проверка ключа не пройдена. Проверьте ключ и повторите вход.")
            end,
        }
        key = nil
        local launched = pcall(chunk, context)
        table.clear(context)
        if not launched then
            failed("Ошибка запуска хаба. Повторите попытку или обратитесь в поддержку.")
            return
        end
        if alive and serial == attempt then
            launcherStop = global.__PaporotnicLauncherStop
        end
    end)
end
connect(authSubmitButton.MouseButton1Click, begin)
connect(authInput.FocusLost, function(enterPressed)
    if enterPressed then begin() end
end)


local saved = rememberMe and readJSON("PaporotnicHub/session.json")
    or readJSON("PaporotnicHub/recent-temporary.json")
if saved and saved.version == 1 and type(saved.key) == "string" and #saved.key >= 4 and #saved.key <= 128
    and (rememberMe or saved.kind == "temporary") then
    authInput.Text = saved.key
    if rememberMe then
        info(T("rememberChecking"))
        task.defer(begin)
    else
        prefilledRecentKey = saved.key
        recentForgetButton.Visible = true
        authStatusLabel.Text = T("recentPrefilled")
    end
end
saved = nil


connect(authInput:GetPropertyChangedSignal("Text"), function()
    if not busy then
        recentForgetButton.Visible = prefilledRecentKey ~= nil and authInput.Text == prefilledRecentKey
        authStatusLabel.Text = T("gateIdle")
        authStatusLabel.TextColor3 = palette.muted
    end
end)
