local SOURCE=[====[-- PAPOROTNIC HUB | universal launcher
local VERSION="0.3.2"
local Runtime=(function()
local Runtime={}
function Runtime.scope()
 local scope={items={}}
 function scope:add(c)table.insert(self.items,c);return c end
 function scope:clear()for _,c in ipairs(self.items)do pcall(function()c:Disconnect()end)end;table.clear(self.items)end
 return scope
end
function Runtime.window(x,y,vx,vy,scale)
 local w,h=1332*scale,754*scale
 return w+16>vx and vx/2 or math.clamp(x,w/2+8,vx-w/2-8),h+16>vy and vy/2 or math.clamp(y,h/2+8,vy-h/2-8)
end
function Runtime.png(body,spec)
 if type(body)~='string'or #body~=spec.bytes or body:sub(1,8)~='\137PNG\r\n\26\n' then return false end
 local function u32(at)local a,b,c,d=body:byte(at,at+3);if not d then return nil end;return ((a*256+b)*256+c)*256+d end
 if u32(9)~=13 or body:sub(13,16)~='IHDR'or u32(17)~=spec.w or u32(21)~=spec.h then return false end
 local at=9;local chunks=0;local idat=false
 while at<=#body-11 do
  chunks+=1;if chunks>10000 then return false end
  local size=u32(at);if not size or size>#body-at-11 then return false end
  local kind=body:sub(at+4,at+7)
  if kind=='IDAT'then idat=true end
  if kind=='IEND'then return idat and size==0 and at+11==#body end
  at+=size+12
 end
 return false
end
return Runtime

end)()
-- 3-second loading gate, key-only entry, and quiet accent-glow interface.
-- Based on the user's v0.2.14 launcher; auth API and game module flow preserved.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
if not localPlayer then return end
local playerGui = localPlayer:WaitForChild("PlayerGui")
local global = ((type(getgenv) == "function") and getgenv()) or _G

if type(global.__PaporotnicLauncherStop) == "function" then
    pcall(global.__PaporotnicLauncherStop)
end

local BASE = "https://raw.githubusercontent.com/paporotnicsir/PaporotnicHub/refs/heads/main/"
local CATALOG_URL = BASE .. "catalog.json"
local MODULE_BASE="https://paporotnic.duckdns.org"
-- Layered artwork v0.2.27. Every PNG is an independent file in assets/.
-- To display artwork in Roblox, use a Roblox uploaded Image ID, OR an executor
-- with writefile + getcustomasset / getsynasset. Without either, safe GUI fallbacks remain.
-- These files must ALSO be uploaded to this repository's assets/ directory.
local PREMIUM_ASSETS = {
    heroBanner = "",         -- optional Roblox Image ID: rbxassetid://...
    infiniteYield = "",      -- the supplied Infinite Yield logo
    infiniteYieldCard = "",  -- horizontal crop of the very same user image
    fernLogo = "",           -- isolated fern from our original design mockup
    fernCorners = "",        -- transparent fern decorations
    wallpaper = "",          -- subtle atmospheric backdrop
}
local LAYERED_FILES = {
    heroBanner = "featured-banner-v038.png",
    infiniteYield = "infinite-yield.png",
    infiniteYieldCard = "infinite-yield-card.png",
    fernLogo = "fern-logo.png",
    fernCorners = "fern-corners.png",
    wallpaper = "dashboard-wallpaper.png",
}
local function premiumImageId(value)
    if type(value)=="number" and value > 0 then return "rbxassetid://"..tostring(math.floor(value)) end
    if type(value)=="string" and value:match("^%d+$") and tonumber(value)>0 then
        return "rbxassetid://"..value
    end
    return type(value)=="string" and value:match("^rbxassetid://%d+$") and value or nil
end
-- Roblox-supported GameIcon thumbnail sizes are 50/150/256/512, NOT 420.
-- If a game's thumbnail is unavailable in a particular executor, catalog.json
-- can optionally provide imageAssetId as an uploaded Roblox image ID.
local function gameIconContent(item)
    if type(item)~="table" then return nil end
    local uploaded=premiumImageId(item.imageAssetId or item.iconAssetId)
    if uploaded then return uploaded end
    local universe=tonumber(item.universeId)
    if universe and universe>0 then
        return "rbxthumb://type=GameIcon&id="..tostring(math.floor(universe)).."&w=512&h=512"
    end
    return nil
end

local FALLBACK = {
    version = VERSION.." (offline catalog)",
    latestVersion = "Paporotnic Hub Core v"..VERSION,
    lifetimePrice = "$ ?? / TBA",
    announcement = "Welcome, LIL Paporotnics! The universal hub is online.",
    releases = {
        {title = "v0.2.0", body = "Bigger launcher UI, fern background, Releases tab, and top activation block."},
        {title = "v0.1.0", body = "Initial universal launcher prototype with Games and Settings."},
    },
    -- Each major release owns its smaller patches. This preview entry can be
    -- removed from catalog.json when the official changelog is published.
    releaseGroups = {
        {
            id = "release-020", version = "v0.2.0", name = "Launcher redesign",
            summary = "Larger interface, fern background and a dedicated Releases page.",
            updates = {
                {version="v"..VERSION,title="Original artwork loading fix",body="Restored original artwork cache, retry loading and original-only embedded logo.",bodyRu="Возвращён прежний кеш, повторная загрузка картинок и только оригинальный логотип."},
                {version = "v0.2.39", title = "Active Status Indicator",
                  body = "Added a fixed green status dot with a subtle glow to the ACTIVE badge.",
                  bodyRu = "В плашку ACTIVE добавлен зелёный индикатор с лёгким свечением."},
                {version = "v0.2.38", title = "Banner Position Fix",
                  body = "Raised the signature character by 40 pixels and versioned the updated image.",
                  bodyRu = "Персонаж поднят на 40 пикселей; баннер обновляется без ручной очистки кэша."},
                {version = "v0.2.37", title = "Signature Artwork & Cache Fix",
                  body = "New signature banner with a versioned artwork filename.",
                  bodyRu = "Фирменный баннер и новое имя файла для обновления кэша."},
                {version = "v0.2.36", title = "Avatar backplate isolation hotfix",
                  body = "WHITE and THEME now affect only the avatar background; regular controls keep their theme colors.",
                  bodyRu = "WHITE/THEME меняют только фон аватарки, без побеления кнопок и HEX-полей."},
                {version = "v0.2.35", title = "Panel-linked dividers · avatar backplate",
                  body = "Header and sidebar separators now follow their surface colors; avatar background can be White or Theme.",
                  bodyRu = "Разделители берут цвет верхней и боковой панелей; фон аватарки переключается между белым и цветом темы."},
                {version = "v0.2.34", title = "Header control colors · themed borders",
                  body = "Independent badge and profile/button colors, live accent-colored shell lines and borderless quick actions.",
                  bodyRu = "Отдельные цвета плашек и кнопок сверху, линии под цвет акцента, блок Switch Key без подложки."},
                {version = "v0.2.33", title = "Sidebar opacity · clean card edges",
                  body = "Optional translucent sidebar, live theme colors for quick actions and avatar ring, 0.2.31 art alignment restored and highlighted outlines removed.",
                  bodyRu = "Полупрозрачная боковая панель, корректные цвета кнопок и аватара, оформление картинок v0.2.31 без светящихся рамок."},
                {version = "v0.2.32", title = "Panel color hotfix · precise artwork corners",
                  body = "Live panel colors without Settings scroll resets, aligned game/IY artwork and preserved settings position.",
                  bodyRu = "Цвет панелей меняется без сброса прокрутки Settings; выровнены изображения игр и Infinite Yield."},
                {version = "v0.2.31", title = "Panel colors · navigation cleanup",
                  body = "Independent top-bar/sidebar colors, streamlined Games navigation and clearer Temporary status; no changes to license checks.",
                  bodyRu = "Отдельная окраска верхней и боковой панелей, упрощённые кнопки Games/Universal Scripts и более заметный Temporary."},
                {version = "v0.2.30", title = "UI Polish · clipping and license styling",
                  body = "No green transition flash, rounded game and IY artwork, compact sidebar controls, corrected game thumbnails and license typography.",
                  bodyRu = "Убрана зелёная рамка при входе, исправлены скругления картинок игр и IY, упрощены кнопки слева, возвращены обложки и оформлены статусы лицензий."},
                {version = "v0.2.29", title = "Game Library 2.0 · game details",
                  body = "A catalog-driven game library with a focused game page, real metadata, listed features, compatibility status, and a safe Launch button. No placeholder games.",
                  bodyRu = "Библиотека игр из каталога с отдельной страницей игры, настоящими данными, описанием возможностей и проверкой совместимости перед запуском. Никаких выдуманных игр."},
                {version = "v0.2.28", title = "Theme Editor · custom accents",
                  body = "Added editable accent colors with six presets, hex entry, a reset button and an optional foliage toggle. Preferences save locally when supported.",
                  bodyRu = "Редактор цвета акцента: шесть готовых цветов, ввод HEX, сброс к стандартному и переключатель декоративной листвы. Настройки сохраняются локально при поддержке исполнителем."},
                {version = "v0.2.27", title = "Layered Visual Fix",
                  body = "Manually separated fern artwork, exact user-provided Infinite Yield image, one real Game Library entry, and properly spaced script buttons. Added optional executor-side image loading.",
                  bodyRu = "Отдельные слои папоротника, точная картинка Infinite Yield от пользователя, одна настоящая игра в библиотеке и нормальные отступы между кнопками. Добавлена загрузка графики в поддерживаемых исполнителях."},
                {version = "v0.2.26", title = "Clean Dashboard Rework",
                  body = "Replaced the faux fern icon with a clean monogram, redesigned empty image areas as built-in premium graphics, reduced border clutter and improved layout readability.",
                  bodyRu = "Вместо неудачного значка — чистая монограмма; вместо пустых картинок — оформленные встроенные баннеры, меньше лишних рамок и лучше читаемость."},
                {version = "v0.2.25", title = "Premium Dashboard · visual fidelity",
                  body = "Screenshot-inspired dashboard with a wide featured banner, lime navigation, game tiles, universal tools, access and update rails, plus responsive scaling.",
                  bodyRu = "Главная максимально приближена к макету: большой баннер, зелёное меню, карточки игр, универсальные инструменты, доступ и обновления; адаптивный масштаб."},
                {version = "v0.2.24", title = "Home Dashboard Foundation",
                  body = "A new dashboard, sidebar navigation, featured catalog module, access summary, recent game, quick launch and changelog.",
                  bodyRu = "Новый Home Dashboard: боковое меню, главный модуль каталога, доступ, последняя игра, быстрый запуск и обновления."},
                {version = "v0.2.23", title = "Game & Universal Script categories",
                  body = "Scripts now separates game-specific modules and universal tools. Infinite Yield runs from the official EdgeIY repository after key verification.",
                  bodyRu = "Скрипты разделены на игровые и универсальные. Infinite Yield запускается из официального EdgeIY только после проверки ключа."},
                {version = "v0.2.22", title = "Recent temporary key prefill",
                  body = "The last verified temporary key is prefilled for manual activation. Remember Me remains opt-in for auto-login; Lifetime keys stay hidden by default.",
                  bodyRu = "Последний подтверждённый временный ключ подставляется для ручной активации. Автовход — только через Remember Me; Lifetime без него не сохраняется."},
                {version = "v0.2.21", title = "Optional Remember Me",
                  body = "Opt-in local session saving with a fresh server check on every startup. Switch Key clears saved access.",
                  bodyRu = "Необязательное запоминание ключа с проверкой через сервер при каждом запуске. Switch Key очищает сохранённый доступ."},
                {version = "v0.2.20", title = "Switch Key in launcher",
                  body = "Change access keys from the main hub without restarting or revoking a license.",
                  bodyRu = "Смена ключа прямо из хаба без перезапуска и блокировки лицензии."},
                {version = "v0.2.18", title = "Clean background restored",
                  body = "Removed the experimental fern border. The launcher uses a clean background and ambient panel glow.",
                  bodyRu = "Экспериментальная кайма из папоротников убрана. Возвращён чистый фон с мягкой подсветкой панелей."},
                {version = "v0.2.16", title = "Key options preview",
                  body = "Added yellow Get Key and gently shimmering green Lifetime buttons below the key activation field.",
                  bodyRu = "Добавлены жёлтая кнопка Get Key и мягко переливающаяся зелёная Lifetime под активацией ключа."},
                {version = "v0.2.15", title = "Loading and access gate redesign",
                  body = "Minimal 3-second loading panel, key-only activation, subtle ambient panel glow and a clean background.",
                  bodyRu = "Новая трёхсекундная загрузка, отдельное окно ключа, мягкая подсветка панелей и чистый фон."},
                {version = "v0.2.14", title = "Smaller hub background leaves",
                 body = "Reduced the in-hub fern-leaf size by about 17% without changing the diagonal animation.",
                 bodyRu = "Размер фоновых листьев уменьшен примерно на 17%; диагональная анимация сохранена."},
                {version = "v0.2.13", title = "New hub fern icon",
                 body = "The in-hub background now uses a new minimal green leaf, while the splash keeps the outlined fern.",
                 bodyRu = "Фон внутри хаба теперь использует новый минималистичный зелёный лист, а заставка сохраняет старый папоротник с белой обводкой."},
                {version = "v0.2.12", title = "Splash border visibility fix",
                 body = "The launcher outline now stays hidden until the startup animation is fully complete.",
                 bodyRu = "Рамка окна скрыта во время заставки и появляется только после завершения перехода."},
                {version = "v0.2.11", title = "Smooth diagonal fern movement",
                 body = "The whole fern grid glides slowly down-right with seamless wraparound and no random motion.",
                 bodyRu = "Вся сетка папоротников плавно движется вниз-вправо, без рандома и рывков на краях."},
                {version = "v0.2.10", title = "Visible game behind splash",
                 body = "Splash now uses a truly translucent backdrop and lightly blurs the game behind it.",
                 bodyRu = "Теперь за полупрозрачной заставкой видно игру, немного размытую на время запуска."},
                {version = "v0.2.9", title = "Intro transparency and faster typing",
                 body = "Semi-transparent startup overlay and faster title typing.",
                 bodyRu = "Полупрозрачный фон заставки и ускоренная печать названия."},
                {version = "v0.2.8", title = "Themes and animated launch intro",
                 body = "Added four color themes in Settings and an animated fern splash with typewriter title.",
                 bodyRu = "Добавлены четыре темы оформления и плавная заставка с папоротником и печатающимся названием."},
                {version = "v0.2.7", title = "TEST: expandable release notes",
                 body = "If this test entry is visible, you have loaded the updated launcher. Tap the release header to collapse or expand these notes.",
                 bodyRu = "Если видишь это тестовое обновление, загрузился новый launcher.lua. Нажми заголовок релиза, чтобы свернуть или раскрыть список."},
                {version = "v0.2.6", title = "Fern background adjustments",
                 body = "Static fern layout: the background no longer uses falling animations.",
                 bodyRu = "Статичный фон из папоротников без анимации падения."},
                {version = "v0.2.1", title = "Game search",
                 body = "Added a search field to the Games tab.",
                 bodyRu = "Добавлен поиск по списку игр."},
            }
        },
        {
            id = "release-010", version = "v0.1.0", name = "First launcher",
            summary = "Universal launcher with Home, Games and Settings.",
            updates = {}
        }
    },
    auth = { mode = "server", verifyUrl = "" },
    games = {
        {
            id = "disassemble_car_tycoon", title = "Disassemble Car Tycoon",
            description = "Containers ESP, TP, Movement, Auction, Configs",
            version = "v9.0", placeIds = {89472775643845},
            universeId = 10537055421, enabled = true,
            script = BASE .. "hub.lua"
        }
    }
}

local catalog = FALLBACK
local catalogOk = false
local ok, response = pcall(function() return game:HttpGet(CATALOG_URL) end)
if ok and type(response) == "string" then
    local parsedOk, data = pcall(function() return HttpService:JSONDecode(response) end)
    if parsedOk and type(data) == "table" and type(data.games) == "table" and type(data.auth) == "table" then
        if type(data.releases) ~= "table" then data.releases = FALLBACK.releases end
        -- New format is optional: keep the built-in grouped history until
        -- catalog.json provides its own releaseGroups array.
        if type(data.releaseGroups) ~= "table" then data.releaseGroups = FALLBACK.releaseGroups end
        catalog = data
        catalogOk = true
    end
end

local strings = {
    ru = {
        dashboardFeatured="ВЫБРАННЫЙ МОДУЛЬ", dashboardWelcome="Добро пожаловать в Paporotnic Hub",
        dashboardLead="Панель управления твоими скриптами", dashboardLaunch="ЗАПУСТИТЬ МОДУЛЬ",
        dashboardBrowse="СМОТРЕТЬ ИГРЫ", dashboardRecent="НЕДАВНЯЯ ИГРА",
        dashboardDiscover="ДОСТУПНЫЕ ИГРЫ", dashboardUniversal="УНИВЕРСАЛЬНЫЕ",
        dashboardOpen="ОТКРЫТЬ РАЗДЕЛ", dashboardAccess="МОЙ ДОСТУП",
        dashboardAccessStatus="Статус", dashboardAccessType="Тип ключа", dashboardLifetime="ПОСТОЯННЫЙ",
        dashboardTemporary="ВРЕМЕННЫЙ", dashboardVerified="ПОДТВЕРЖДЁН",
        dashboardRemember="Автовход", dashboardOn="Вкл", dashboardOff="Выкл",
        dashboardServer="СЕРВЕР АВТОРИЗАЦИИ", dashboardServerChecked="Ключ проверен через VPS",
        dashboardServerNote="Это статус последней проверки, а не мониторинг 24/7.",
        dashboardUpdates="ОБНОВЛЕНИЯ", dashboardEmpty="Пока не запускались игровые модули",
        dashboardCurrent="ТЕКУЩИЙ ПЛЕЙС", dashboardOther="ИГРА В КАТАЛОГЕ",
        dashboardNoModule="Добавь игры в catalog.json, чтобы они появились здесь.",
        dashboardTip="Универсальные скрипты запускаются вручную.",
        dashboardIYInfo="Infinite Yield · EdgeIY · сторонний код",
        dashboardNavigation="НАВИГАЦИЯ", dashboardShortGames="ИГРЫ", dashboardShortUniversal="UNIVERSAL",
        dashboardShortSettings="НАСТРОЙКИ", dashboardSideAccess="ДОСТУП АКТИВЕН",
        dashboardNoRecent="Недавних запусков пока нет",
        searchHint="Поиск игры...", noSearchResults="Игры по запросу не найдены",
        scriptsGame="ИГРОВЫЕ СКРИПТЫ", scriptsUniversal="УНИВЕРСАЛЬНЫЕ",
        universalTitle="УНИВЕРСАЛЬНЫЕ СКРИПТЫ", universalSub="Инструменты, не привязанные к конкретному плейсу.",
        infiniteDesc="Админ-команды и утилиты для Roblox. Совместимость зависит от игры и исполнителя.",
        infiniteCredit="Авторы: EdgeIY и участники проекта • MIT • сторонний скрипт",
        infiniteSource="Источник: github.com/EdgeIY/infiniteyield",
        infiniteWarning="Запускается внешний код из официального репозитория. Выполняй только если доверяешь источнику.",
        infiniteLaunch="EXECUTE IY", infiniteLoading="Загружаем Infinite Yield...",
        infiniteLoaded="Infinite Yield запущен.", infiniteBusy="Уже выполняется запуск скрипта.",
        infiniteMissing="Исполнитель не поддерживает loadstring / HttpGet.",
        home="ГЛАВНАЯ", games="СКРИПТЫ", releases="РЕЛИЗЫ", settings="НАСТРОЙКИ", title="PAPOROTNIC HUB",
        switchKey="СМЕНИТЬ КЛЮЧ", switchReady="Введи другой ключ. Старый ключ остаётся действительным.",
        switchBusy="Дождись завершения проверки ключа.",
        rememberTitle="ЗАПОМНИТЬ МЕНЯ", rememberOn="ЗАПОМИНАНИЕ: ВКЛ", rememberOff="ЗАПОМИНАНИЕ: ВЫКЛ",
        rememberHint="Сохранять этот ключ и проверять его через сервер при следующем запуске.",
        rememberWarning="Внимание: ключ хранится в локальном файле без шифрования. Не включай на общем ПК.",
        rememberEnabled="Ключ сохранён. При следующем запуске проверим его через VPS.",
        rememberDisabled="Запоминание выключено. Локальный сохранённый ключ очищен.",
        rememberUnavailable="Исполнитель не поддерживает readfile/writefile. Запоминание недоступно.",
        rememberSaveError="Не удалось сохранить сессию. Запоминание осталось выключенным.",
        rememberDeleteError="Не удалось гарантированно удалить локальный ключ. Проверь файлы исполнителя.",
        rememberChecking="Проверяем сохранённый ключ через сервер...",
        recentPrefilled="Ключ подставлен. Нажми «Активировать».",
        recentForget="ЗАБЫТЬ КЛЮЧ", recentForgot="Сохранённый временный ключ удалён.",
        recentForgetError="Не удалось очистить сохранённый временный ключ.",
        recentWarning="Временные ключи сохраняются локально без шифрования для подстановки при следующем запуске. Не используй на общем ПК.",
        welcome="Welcome, LIL Paporotnics!", heroSub="One hub for your scripts, updates, and supported games.",
        status="АКТУАЛЬНАЯ ВЕРСИЯ", price="LIFETIME-КЛЮЧ", news="НОВОСТИ", login="АКТИВАЦИЯ",
        key="Введите ключ доступа", enter="АКТИВИРОВАТЬ", noBackend="Тестовый режим: ключи пока не включены.",
        secure="Доступ по ключу обязателен.", unauth="Сначала активируй ключ.",
        activated="Ключ подтверждён!", invalid="Ключ не принят.", verifyFail="Проверка недоступна.",
        authNeedServer="Сервер проверки ключей ещё не настроен.", current="ТЕКУЩАЯ ИГРА",
        other="ДРУГАЯ ИГРА", start="ЗАПУСТИТЬ", unsupported="Игра не опознана. Открой нужный плейс Roblox.",
        unavailable="Модуль временно отключён.", badUrl="Небезопасная ссылка на модуль.",
        loading="Загрузка игрового модуля...", loaded="Модуль запущен.", loadFail="Не удалось запустить модуль: ",
        lang="Язык: Русский / English", hide="Показать / скрыть окно: F7", footer="Paporotnic Hub • Universal Launcher",
        note="Новые игры добавляются через catalog.json на GitHub.", exit="ЗАКРЫТЬ LAUNCHER",
        offline="Показан встроенный каталог (сеть недоступна).", later="Ключи появятся после подключения сервера проверки.",
        noGames="Пока нет доступных игр", supported="ПОДДЕРЖИВАЕМЫЕ ИГРЫ", releaseTitle="ПОСЛЕДНИЕ РЕЛИЗЫ",
        releaseSub="Новости и изменения Paporotnic Hub", totalGames="Игр в каталоге", authState="Статус доступа",
        accessPublic="PUBLIC / TEST", accessGranted="Ключ активирован", accessNeed="Ожидает ключ",
        patches="ПОДОБНОВЛЕНИЙ", expandedHint="Нажми на релиз, чтобы увидеть изменения",
        releaseBuild="СБОРКА ЛАУНЧЕРА: v"..VERSION,
        themeHeading="ТЕМА ОФОРМЛЕНИЯ", themeHint="Изменения применяются сразу. Сохранение работает, если исполнитель поддерживает запись файлов.",
        themeForest="ЛЕСНАЯ", themeOcean="НОЧНОЙ ОКЕАН", themeEmber="ЗАКАТ", themeViolet="ФИОЛЕТОВАЯ", themeActive="ВЫБРАНО",
         gateSubtitle="Для доступа к хабу требуется ключ", gateIdle="Введите ключ для продолжения.",
         gateProgress="ПОДГОТОВКА ЛАУНЧЕРА", gateLoading="ЗАГРУЗКА", gateReady="ГОТОВО", gateClose="Закрыть лаунчер"
    },
    en = {
        dashboardFeatured="FEATURED MODULE", dashboardWelcome="Welcome to Paporotnic Hub",
        dashboardLead="Your scripts control center", dashboardLaunch="LAUNCH MODULE",
        dashboardBrowse="BROWSE GAMES", dashboardRecent="RECENTLY PLAYED",
        dashboardDiscover="AVAILABLE GAMES", dashboardUniversal="UNIVERSAL TOOLS",
        dashboardOpen="OPEN TOOLS", dashboardAccess="YOUR ACCESS",
        dashboardAccessStatus="Status", dashboardAccessType="Key type", dashboardLifetime="LIFETIME",
        dashboardTemporary="TEMPORARY", dashboardVerified="VERIFIED",
        dashboardRemember="Remember Me", dashboardOn="On", dashboardOff="Off",
        dashboardServer="VERIFICATION SERVER", dashboardServerChecked="Key verified by VPS",
        dashboardServerNote="Last verification only; not a live uptime monitor.",
        dashboardUpdates="LATEST UPDATES", dashboardEmpty="No game module launched yet",
        dashboardCurrent="CURRENT PLACE", dashboardOther="CATALOG GAME",
        dashboardNoModule="Add games to catalog.json to show them here.",
        dashboardTip="Third-party universal tools run only when clicked.",
        dashboardIYInfo="Infinite Yield · EdgeIY · third-party code",
        dashboardNavigation="NAVIGATION", dashboardShortGames="GAMES", dashboardShortUniversal="UNIVERSAL",
        dashboardShortSettings="SETTINGS", dashboardSideAccess="ACCESS GRANTED",
        dashboardNoRecent="No recent launches yet",
        searchHint="Search games...", noSearchResults="No matching games",
        scriptsGame="GAME SCRIPTS", scriptsUniversal="UNIVERSAL SCRIPTS",
        universalTitle="UNIVERSAL SCRIPTS", universalSub="Tools that do not target a single Roblox place.",
        infiniteDesc="Admin commands and Roblox utilities. Compatibility depends on the game and executor.",
        infiniteCredit="By EdgeIY & contributors • MIT • third-party script",
        infiniteSource="Source: github.com/EdgeIY/infiniteyield",
        infiniteWarning="Runs external code directly from the official repository. Only execute if you trust the source.",
        infiniteLaunch="EXECUTE IY", infiniteLoading="Loading Infinite Yield...",
        infiniteLoaded="Infinite Yield started.", infiniteBusy="A script is already launching.",
        infiniteMissing="Executor lacks loadstring / HttpGet support.",
        home="HOME", games="SCRIPTS", releases="RELEASES", settings="SETTINGS", title="PAPOROTNIC HUB",
        switchKey="SWITCH KEY", switchReady="Enter another key. Your previous key stays valid.",
        switchBusy="Wait until verification finishes.",
        rememberTitle="REMEMBER ME", rememberOn="REMEMBER ME: ON", rememberOff="REMEMBER ME: OFF",
        rememberHint="Save this key and verify it with the server on your next launch.",
        rememberWarning="Warning: the key is saved in an unencrypted local file. Avoid shared computers.",
        rememberEnabled="Key saved. It will be checked with the VPS at next launch.",
        rememberDisabled="Remember Me disabled. The locally saved key was cleared.",
        rememberUnavailable="This executor does not support readfile/writefile. Cannot remember keys.",
        rememberSaveError="Could not persist your session. Remember Me remains disabled.",
        rememberDeleteError="Could not fully remove the local key. Check your executor files.",
        rememberChecking="Checking saved key with server...",
        recentPrefilled="Temporary key prefilled. Press Activate.",
        recentForget="FORGET KEY", recentForgot="Saved temporary key cleared.",
        recentForgetError="Could not clear your saved temporary key.",
        recentWarning="Temporary keys are saved locally without encryption for next-launch prefill. Avoid shared computers.",
        welcome="Welcome, LIL Paporotnics!", heroSub="One hub for your scripts, updates, and supported games.",
        status="LATEST VERSION", price="LIFETIME KEY", news="ANNOUNCEMENTS", login="ACTIVATION",
        key="Enter access key", enter="ACTIVATE", noBackend="Preview access: keys are not enabled yet.",
        secure="A valid key is required.", unauth="Activate your key first.",
        activated="Key accepted!", invalid="Key was rejected.", verifyFail="Verification is unavailable.",
        authNeedServer="Key verification server is not configured.", current="CURRENT GAME",
        other="OTHER GAME", start="LOAD SCRIPT", unsupported="Wrong game. Open the supported Roblox place.",
        unavailable="Module currently disabled.", badUrl="Untrusted module URL.",
        loading="Loading game module...", loaded="Module loaded.", loadFail="Module failed: ",
        lang="Language: Русский / English", hide="Toggle window: F7", footer="Paporotnic Hub • Universal Launcher",
        note="Add new games via GitHub catalog.json.", exit="UNLOAD LAUNCHER",
        offline="Using built-in catalog (remote catalog unavailable).", later="Keys can be enabled when a verification backend is deployed.",
        noGames="No games yet", supported="SUPPORTED GAMES", releaseTitle="LATEST RELEASES",
        releaseSub="News and changes for Paporotnic Hub", totalGames="Games in catalog", authState="Access status",
        accessPublic="PUBLIC / TEST", accessGranted="Key activated", accessNeed="Awaiting key",
        patches="PATCHES", expandedHint="Click a release to view its updates",
        releaseBuild="LAUNCHER BUILD: v"..VERSION,
        themeHeading="COLOR THEME", themeHint="Themes apply instantly. Saving needs executor file access.",
        themeForest="FOREST", themeOcean="NIGHT OCEAN", themeEmber="SUNSET", themeViolet="VIOLET", themeActive="ACTIVE",
         gateSubtitle="An access key is required to continue", gateIdle="Enter your key to continue.",
         gateProgress="PREPARING LAUNCHER", gateLoading="LOADING", gateReady="READY", gateClose="Close launcher"
    }
}
local lang = "en"
local function T(k) return (strings[lang] or strings.en)[k] or k end

-- Themes recolor existing GUI elements instantly; the original fern PNG stays green.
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
local themeOrder = {"forest", "ocean", "ember", "violet"}
local accentSwatches = {
    {"#65F42B", "FERN"}, {"#76E8BB", "MINT"}, {"#58C7FF", "CYAN"},
    {"#C59EFF", "VIOLET"}, {"#FFB36A", "PEACH"}, {"#FF83C1", "ROSE"},
}
-- Require a bright, legible accent: the launcher draws dark text on accent buttons.
local function parseAccentHex(input)
    if type(input) ~= "string" then return nil end
    local hex=input:gsub("%s+", ""):upper()
    local r,g,b=hex:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not r then return nil end
    r,g,b=tonumber(r,16),tonumber(g,16),tonumber(b,16)
    if 0.299*r + 0.587*g + 0.114*b < 140 then return nil end
    return string.format("#%02X%02X%02X",r,g,b), Color3.fromRGB(r,g,b)
end
-- Header and sidebar have their own surface palettes; this is deliberately
-- independent of the global theme/accent. Keep surface colors dark so the
-- existing light labels/icons remain readable in every theme.
local surfaceSwatches = {
    {"#071311", "FOREST"}, {"#102333", "OCEAN"}, {"#22192F", "VIOLET"},
    {"#261B1B", "EMBER"}, {"#181C20", "SLATE"}, {"#10292A", "TEAL"},
}
local function parseSurfaceHex(input)
    if type(input)~="string" then return nil end
    local hex=input:gsub("%s+", ""):upper()
    local r,g,b=hex:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not r then return nil end
    r,g,b=tonumber(r,16),tonumber(g,16),tonumber(b,16)
    -- White labels need dark surfaces. Limit luminance rather than requiring
    -- vibrant colors: the ordinary accent parser does the opposite.
    if 0.299*r+0.587*g+0.114*b > 110 then return nil end
    return string.format("#%02X%02X%02X",r,g,b),Color3.fromRGB(r,g,b)
end
local settingsPath = "PaporotnicHub/preferences.json"
local sessionPath = "PaporotnicHub/session.json"
local recentTemporaryPath = "PaporotnicHub/recent-temporary.json"
local supportsSessionFiles = type(readfile)=="function" and type(writefile)=="function"
local rememberMe = false -- OFF by default; never save a key before explicit opt-in.
local themeName = "forest"
local customAccentHex = nil
local headerSurfaceHex = nil
local sidebarSurfaceHex = nil
local headerBadgesHex = nil  -- ACCESS VERIFIED / KEY SYSTEM / HUB VERSION
local headerActionsHex = nil -- profile, settings, minimize and close
local sidebarOpacity = 0 -- 0 = solid, .75 = noticeably translucent
local avatarBackplateMode = "white" -- 'white' (default) or 'theme'; no extra HEX setting
local showFoliage = true
local lastLaunchedGameId = nil
do
    if type(readfile)=="function" then
        local success, body = pcall(readfile, settingsPath)
        if success and type(body)=="string" then
            local parsed, saved = pcall(function() return HttpService:JSONDecode(body) end)
            if parsed and type(saved)=="table" then
                if type(saved.theme)=="string" and themes[saved.theme] then themeName=saved.theme end
                local normalizedAccent = parseAccentHex(saved.accentHex)
                if normalizedAccent then customAccentHex=normalizedAccent end
                local topHex=parseSurfaceHex(saved.headerSurfaceHex)
                local sideHex=parseSurfaceHex(saved.sidebarSurfaceHex)
                if topHex then headerSurfaceHex=topHex end
                if sideHex then sidebarSurfaceHex=sideHex end
                local badgeHex=parseSurfaceHex(saved.headerBadgesHex)
                local actionHex=parseSurfaceHex(saved.headerActionsHex)
                if badgeHex then headerBadgesHex=badgeHex end
                if actionHex then headerActionsHex=actionHex end
                if type(saved.sidebarOpacity)=="number" and saved.sidebarOpacity>=0 and saved.sidebarOpacity<=0.75 then
                    sidebarOpacity=saved.sidebarOpacity
                end
                if saved.avatarBackplateMode=="white" or saved.avatarBackplateMode=="theme" then
                    avatarBackplateMode=saved.avatarBackplateMode
                end
                if saved.showFoliage == false then showFoliage=false end
                if saved.language=="ru" or saved.language=="en" then lang=saved.language end
                if saved.rememberMe == true and supportsSessionFiles then rememberMe=true end
                if type(saved.recentGameId)=="string" and #saved.recentGameId<100 then
                    lastLaunchedGameId=saved.recentGameId
                end
            end
        end
    end
end
local palette = {}
for key,color in pairs(themes[themeName]) do palette[key]=color end
if customAccentHex then
    local _,accentColor=parseAccentHex(customAccentHex)
    if accentColor then palette.highlight=accentColor end
end
-- Keep separators visually tied to the PANEL they border rather than the
-- separately customizable accent. This slight lift preserves each panel hue.
local function separatorShade(surface)
    return Color3.new(
        math.clamp(surface.R * 1.9 + 0.11, 0, 1),
        math.clamp(surface.G * 1.9 + 0.11, 0, 1),
        math.clamp(surface.B * 1.9 + 0.11, 0, 1)
    )
end
local function syncSurfacePalette()
    local _,topColor=parseSurfaceHex(headerSurfaceHex)
    local _,sideColor=parseSurfaceHex(sidebarSurfaceHex)
    local _,badgeColor=parseSurfaceHex(headerBadgesHex)
    local _,actionColor=parseSurfaceHex(headerActionsHex)
    palette.headerSurface=topColor or palette.background
    palette.sidebarSurface=sideColor or palette.background
    -- With no override, each group follows the current theme's card/panel color.
    palette.headerBadges=badgeColor or palette.panel
    palette.headerActions=actionColor or palette.panel
    palette.headerDividerColor=separatorShade(palette.headerSurface)
    palette.sidebarDividerColor=separatorShade(palette.sidebarSurface)
end
syncSurfacePalette()
-- v0.2.36: avatar backplate is NOT a palette entry.  When THEME made it
-- equal to palette.card, the old automatic matching accidentally bound many
-- ordinary card-colored inputs/buttons to the avatar. WHITE then painted them
-- all white.  The image is now updated only via its own reference.
local avatarImage = nil
local function avatarBackplateColor()
    return avatarBackplateMode=="white" and Color3.fromRGB(255,255,255) or palette.card
end
local function updateAvatarBackplate()
    if avatarImage and avatarImage.Parent then
        avatarImage.BackgroundColor3=avatarBackplateColor()
        avatarImage.BackgroundTransparency=0
    end
end
local themeBindings = setmetatable({}, {__mode="k"})
-- Only canonical theme colors may be inferred by equality. Derived surface
-- aliases (header, sidebar, etc.) must use explicit bindings to avoid collisions.
local inferredThemeKeys = {"background","panel","card","highlight","text","muted","border","alert","fern","fern2","fernShadow"}
local surfaceFrames = {} -- live panel Frame references: no page reconstruction needed
local chromeRefs = {headerBadges={}, headerActions={}}
local quickActionRefs = {} -- independent of themeBindings' automatic matching
local function ensureDataFolder()
    if type(makefolder)=="function" then pcall(makefolder,"PaporotnicHub") end
end
local function savePreferences()
    if type(writefile)~="function" then return false end
    ensureDataFolder()
    local ok = pcall(writefile, settingsPath,
        HttpService:JSONEncode({theme=themeName, accentHex=customAccentHex,
            headerSurfaceHex=headerSurfaceHex, sidebarSurfaceHex=sidebarSurfaceHex,
            headerBadgesHex=headerBadgesHex, headerActionsHex=headerActionsHex,
            sidebarOpacity=sidebarOpacity, avatarBackplateMode=avatarBackplateMode,
            showFoliage=showFoliage, language=lang, rememberMe=rememberMe,
            recentGameId=lastLaunchedGameId}))
    return ok
end

-- Warning: executor file APIs offer no secure keychain. This local JSON stores
-- the real access key in plain text, strictly after an explicit user opt-in.
-- Cached data is NEVER accepted as proof of access without HTTPS /v1/verify.
local function saveSessionKey(key)
    if not rememberMe or not supportsSessionFiles or type(key)~="string" then return false end
    if #key < 4 or #key > 128 then return false end
    ensureDataFolder()
    local ok = pcall(writefile, sessionPath, HttpService:JSONEncode({version=1, key=key}))
    return ok
end
local function readSessionKey()
    if not rememberMe or not supportsSessionFiles then return nil end
    local ok, body = pcall(readfile, sessionPath)
    if not ok or type(body)~="string" then return nil end
    local parsed, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not parsed or type(data)~="table" or data.version ~= 1 then return nil end
    if type(data.key)~="string" or #data.key < 4 or #data.key > 128 then return nil end
    return data.key
end
-- Used for manual prefill ONLY. A saved temporary key is NEVER trusted as
-- authentication, even if the file was written on a previous successful login.
-- Deliberately never store a Lifetime key here (Lifetime may only be saved
-- via the explicit Remember Me opt-in above).
local function saveRecentTemporaryKey(key)
    if not supportsSessionFiles or type(key)~="string" or #key < 4 or #key > 128 then return false end
    ensureDataFolder()
    return pcall(writefile, recentTemporaryPath,
        HttpService:JSONEncode({version=1,kind="temporary",key=key}))
end
local function readRecentTemporaryKey()
    if not supportsSessionFiles then return nil end
    local ok,body=pcall(readfile,recentTemporaryPath)
    if not ok or type(body)~="string" then return nil end
    local parsed,data=pcall(function() return HttpService:JSONDecode(body) end)
    if not parsed or type(data)~="table" or data.version~=1 or data.kind~="temporary" then return nil end
    if type(data.key)~="string" or #data.key < 4 or #data.key > 128 then return nil end
    return data.key
end
local function clearRecentTemporaryKey()
    if type(delfile)=="function" then
        local ok=pcall(delfile,recentTemporaryPath)
        if ok then return true end
    end
    if type(writefile)=="function" then
        ensureDataFolder()
        return pcall(writefile,recentTemporaryPath,HttpService:JSONEncode({version=1}))
    end
    return false
end

local function clearSessionKey()
    -- delfile may not exist. Overwrite with an empty object as a fallback so
    -- stale credentials cannot be read by this launcher even after logout.
    if type(delfile)=="function" then
        local ok = pcall(delfile, sessionPath)
        if ok then return true end
    end
    if type(writefile)=="function" then
        ensureDataFolder()
        return pcall(writefile, sessionPath, HttpService:JSONEncode({version=1}))
    end
    return false
end

local permanentConnections,pageConnections=Runtime.scope(),Runtime.scope()
local buildingPage=false
local alive = true
local authenticated = false
local approvedKeyKind = nil -- "temporary" or "lifetime", confirmed by the VPS response.
local authMode = "server"  -- fail closed, even with an offline or stale catalog
local selectedTab = "home"
local selectedGameDetailsId = nil -- UI-only selection, always resolved from catalog.json
local scriptCategory = "games" -- Game Scripts / Universal Scripts
local universalRunning = false
local moduleDelivery=nil
local universalAttempt=nil
local statusText = ""
local uiPhase = "BOOT" -- BOOT / AUTH / UNLOCKING / MAIN
local verifyingKey = false
local managedCatalogStatus="pending"
local verificationSerial=0
local VERIFY_TIMEOUT=15
-- Incremented on Switch Key to cancel any in-flight module fetch from a prior session.
local sessionEpoch = 0
local returnToAuthGate = nil
local authStatusLabel, authSubmitButton, authInput
local recentForgetButton
local screen, root, content, statusLabel, titleLabel, footerLabel
local switchKeyButton -- forward declaration for language changes in Settings
local sidebarButtons = {}
local sidebarAccessText, topVerifyText
local rightRail, premiumHeaderType, premiumHeaderName, premiumScale
local dashboardWallpaper, cornerFerns -- actual graphics are created later, after Settings
local renderRightRail = function() end
local approvedSecondsLeft = nil

local function navigateTo(page, category)
    selectedTab=page
    if category then scriptCategory=category end
    if type(render)=="function" then render() end
end

local function connect(signal, cb)
    local c = signal:Connect(cb)
    return (buildingPage and pageConnections or permanentConnections):add(c)
end
local function create(class, props, parent)
    local x = Instance.new(class)
    local tracked = nil
    for k,v in pairs(props or {}) do
        x[k] = v
        -- Remember which colors belong to the active theme so we can recolor
        -- the whole GUI without destroying it or restarting the intro.
        if typeof(v)=="Color3" then
            for _,paletteKey in ipairs(inferredThemeKeys) do
                if v==palette[paletteKey] then
                    tracked = tracked or {}
                    tracked[k] = paletteKey
                    break
                end
            end
        end
    end
    x.Parent = parent
    if tracked then themeBindings[x]=tracked end
    return x
end
local EmbeddedLogo=(function()
local Assets={}
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits={};for i=1,#alphabet do digits[alphabet:byte(i)]=i-1 end
function Assets.decode(encoded,expected,yieldFn)
 assert(type(encoded)=="string"and #encoded%4==0 and #encoded<=3*1024*1024,"Invalid embedded asset")
 local chunks={};local part={}
 for offset=1,#encoded,4 do
  local a,b,c,d=encoded:byte(offset,offset+3);local x,y=digits[a],digits[b];assert(x and y,"Invalid base64")
  assert((c~=61 or d==61)and (c~=61 and d~=61 or offset==#encoded-3),"Invalid base64 padding")
  local z=digits[c]or 0;local w=digits[d]or 0;local n=x*262144+y*4096+z*64+w
  local bytes=string.char(math.floor(n/65536)%256)
  if c~=61 then assert(digits[c],"Invalid base64");bytes..=string.char(math.floor(n/256)%256)end
  if d~=61 then assert(digits[d],"Invalid base64");bytes..=string.char(n%256)end
  table.insert(part,bytes)
  if #part>=16384 then table.insert(chunks,table.concat(part));table.clear(part);if yieldFn then yieldFn()end end
 end
 if #part>0 then table.insert(chunks,table.concat(part))end
 local data=table.concat(chunks);assert(#data==expected and data:sub(1,8)=="\137PNG\r\n\26\n","Embedded PNG validation failed");return data
end
function Assets.logo()return Assets.decode([=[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]=],55934)end
return {decode=Assets.logo}
end)()
local imageSpecs={
 heroBanner={bytes=260364,w=1000,h=342},infiniteYield={bytes=55205,w=500,h=500},
 infiniteYieldCard={bytes=85432,w=988,h=494},fernLogo={bytes=55934,w=256,h=256},
 fernCorners={bytes=1267638,w=1332,h=750},wallpaper={bytes=934935,w=1332,h=750}
}
local imageStates={}
local graphicCache,graphicWaiters,graphicBusy={},{},{}
local customAssetFn=(type(getcustomasset)=='function'and getcustomasset)
 or(type(getsynasset)=='function'and getsynasset)
 or(type(global.getcustomasset)=='function'and global.getcustomasset)
 or(type(global.getsynasset)=='function'and global.getsynasset)
local imageRead=(type(readfile)=='function'and readfile)or global.readfile
local imageWrite=(type(writefile)=='function'and writefile)or global.writefile
local function imageState(key,status,reason)imageStates[key]={status=status,reason=reason}end
local function imageURI(path)
 local ok,uri=pcall(customAssetFn,path)
 return ok and type(uri)=='string'and #uri>0 and uri or nil
end
local function downloadImage(url,spec)
 local requester=(syn and syn.request)or http_request or request
 if type(requester)=='function'then
  local good,response=pcall(requester,{Url=url,Method='GET',Headers={Accept='image/png'},Timeout=12})
  if good and type(response)=='table'and tonumber(response.StatusCode or response.Status)==200 and Runtime.png(response.Body,spec)then return response.Body end
 end
 local good,body=pcall(function()return game:HttpGet(url)end)
 if good and Runtime.png(body,spec)then return body end
 return nil
end
local function resolveLayeredImage(key,valid)
 local function active()return alive and(not valid or valid())end
 local direct=premiumImageId(PREMIUM_ASSETS[key]);if direct then return direct end
 local fileName=LAYERED_FILES[key]
 if not fileName then return nil,'unknown image'end
 if type(customAssetFn)~='function'then return nil,'local image API unavailable'end
 -- Preserve the v0.2.39 executor bridge: a registered local PNG does not
 -- require readfile to return exactly the same bytes as the downloaded file.
 local existsFn=(type(isfile)=='function'and isfile)or global.isfile
 for _,prefix in ipairs({'art_v027_','art_v040_'})do
  local path='PaporotnicHub/'..prefix..fileName;local existing=false
  if type(existsFn)=='function'then local ok,value=pcall(existsFn,path);existing=ok and value==true
  elseif type(imageRead)=='function'then local ok,value=pcall(imageRead,path);existing=ok and type(value)=='string'and #value>8 end
  if existing then local uri=imageURI(path);if uri then return uri end end
 end
 if type(imageWrite)~='function'then return nil,'image write API unavailable'end
 local body
 if key=='fernLogo'then body=EmbeddedLogo.decode()
 else
  local ok,value=pcall(function()return game:HttpGet(BASE..'assets/'..fileName)end)
  if ok and type(value)=='string'and #value>64 and #value<3000000 and value:sub(1,8)=='\137PNG\r\n\26\n' then body=value end
  if not body then
   local requester=(syn and syn.request)or http_request or request
   if type(requester)=='function'then
    local fetched,response=pcall(requester,{Url=BASE..'assets/'..fileName,Method='GET',Timeout=12})
    if fetched and type(response)=='table'and tonumber(response.StatusCode or response.Status)==200 then
     local data=response.Body
     if type(data)=='string'and #data>64 and #data<3000000 and data:sub(1,8)=='\137PNG\r\n\26\n' then body=data end
    end
   end
  end
 end
 if not body then return nil,'image download unavailable'end
 if not active()then return nil,'cancelled'end
 ensureDataFolder();local path='PaporotnicHub/art_v027_'..fileName
 local written,result=pcall(imageWrite,path,body)
 if not written or result==false then return nil,'image write failed'end
 if not active()then return nil,'cancelled'end
 local uri=imageURI(path);if uri then return uri end
 return nil,'image registration failed'
end

local function assignLayer(image,key,uri)
 image.Image=uri
 if image.IsLoaded then imageState(key,'loaded')end
 task.delay(10,function()
  if alive and image.Parent and image.Image==uri and not image.IsLoaded then imageState(key,'texture_pending','URI assigned; executor may not report IsLoaded')end
 end)
end
local function beginLayerLoad(key)
 if graphicBusy[key]or graphicCache[key]then return end
 local cycle={tries=0,pending=0};graphicBusy[key]=cycle
 local function valid()return alive and graphicBusy[key]==cycle and not graphicCache[key]end
 local attempt
 attempt=function()
  if not valid()then return end
  cycle.tries+=1;cycle.pending+=1;local number=cycle.tries;imageState(key,'loading','attempt '..number)
  task.delay(15,function()
   if not valid()then return end
   if cycle.tries==number then
    if number<3 then attempt()
    else imageState(key,'waiting','slow image response; late success is still accepted')end
   end
  end)
  task.spawn(function()
   local good,asset,reason=pcall(resolveLayeredImage,key,valid)
   cycle.pending-=1
   if not valid()then return end
   if not good then asset=nil;reason='image API raised an error'end
   if asset then
    graphicCache[key]=asset;imageState(key,'registered')
    for _,target in ipairs(graphicWaiters[key]or {})do if target.Parent then assignLayer(target,key,asset)end end
    graphicWaiters[key]=nil;graphicBusy[key]=nil
   else
    imageState(key,'unavailable',reason)
    if reason=='local image API unavailable'or reason=='image write API unavailable'then graphicBusy[key]=nil;graphicWaiters[key]=nil
    elseif cycle.pending==0 then
     if cycle.tries<3 then task.delay(2,function()if valid()and cycle.pending==0 then attempt()end end)
     else graphicBusy[key]=nil;graphicWaiters[key]=nil end
    end
   end
  end)
 end
 attempt()
end
local function attachLayer(image,key)
 connect(image:GetPropertyChangedSignal('IsLoaded'),function()
  if alive and image.Parent and image.Image~=''and image.IsLoaded then imageState(key,'loaded')end
 end)
 local direct=premiumImageId(PREMIUM_ASSETS[key])
 if direct then imageState(key,'registered');assignLayer(image,key,direct);return end
 if graphicCache[key]then assignLayer(image,key,graphicCache[key]);return end
 local waiting={}
 for _,target in ipairs(graphicWaiters[key]or {})do if target.Parent then table.insert(waiting,target)end end
 table.insert(waiting,image);graphicWaiters[key]=waiting
 beginLayerLoad(key)
end

local gameThumbCache={}
local function attachGameIcon(image,item)
    if type(item)~="table"or type(item.thumbnailUrl)~="string"or not item.thumbnailUrl:match("^https://[%w%.%-]+%.rbxcdn%.com/")or type(item.thumbnailKey)~="string"or #item.thumbnailKey~=16 or item.thumbnailKey:find("[^0-9a-f]")then return end
    if type(customAssetFn)~="function"or type(readfile)~="function"or type(writefile)~="function"then return end
    local function assign(uri)
        local previous=image.Image;image.Image=uri
        task.delay(10,function()if alive and image.Parent and image.Image==uri and not image.IsLoaded then image.Image=previous end end)
    end
    local key=item.thumbnailKey
    if gameThumbCache[key]then assign(gameThumbCache[key]);return end
    task.spawn(function()
        local path="PaporotnicHub/game_"..key..".png"
        local good,body=pcall(readfile,path)
        if not good or type(body)~="string"or #body>3000000 or not Runtime.png(body,{bytes=#body,w=512,h=512})then
            good,body=pcall(function()return game:HttpGet(item.thumbnailUrl)end)
            if not alive or not good or type(body)~="string"or #body>3000000 or not Runtime.png(body,{bytes=#body,w=512,h=512})then return end
            ensureDataFolder();local written,result=pcall(writefile,path,body)
            if not written or result==false then return end
            local readOK,data=pcall(readfile,path);if not readOK or data~=body then return end
        end
        local registered,uri=pcall(customAssetFn,path)
        if alive and registered and type(uri)=="string"and #uri>0 then gameThumbCache[key]=uri;if image.Parent then assign(uri)end end
    end)
end

local function repaintPalette(skipRender)
    for object, properties in pairs(themeBindings) do
        if object.Parent then
            for property, paletteKey in pairs(properties) do
                pcall(function() object[property]=palette[paletteKey] end)
            end
        end
    end
    -- Explicit update covers all persistent shell widgets and prevents
    -- stale violet rectangles after switching theme or accent several times.
    for _,panel in ipairs(chromeRefs.headerBadges) do
        if panel.Parent then panel.BackgroundColor3=palette.headerBadges end
    end
    for _,panel in ipairs(chromeRefs.headerActions) do
        if panel.Parent then panel.BackgroundColor3=palette.headerActions end
    end
    local sw=quickActionRefs.switch
    local hide=quickActionRefs.hide
    if sw and sw.Parent then
        sw.BackgroundColor3=palette.highlight
        sw.TextColor3=palette.background
    end
    if hide and hide.Parent then
        hide.BackgroundColor3=palette.card
        hide.TextColor3=palette.text
    end
    for _,entry in ipairs(sidebarButtons) do
        local nav=entry.button
        if nav and nav.Parent then
            local selected=entry.page==selectedTab and
                (entry.page~="games" or entry.category==scriptCategory)
            nav.BackgroundColor3=selected and palette.highlight or palette.card
            nav.TextColor3=selected and palette.background or palette.text
        end
    end
    -- Theme switches may change palette.card; update only the avatar image.
    updateAvatarBackplate()
    if not skipRender then
        task.defer(function() if alive and type(render)=="function" then render() end end)
    end
end
local function setTheme(name)
    if not themes[name] or name==themeName then return end
    themeName=name
    for key,color in pairs(themes[name]) do palette[key]=color end
    -- A user's explicit custom accent takes priority over a theme's default.
    if customAccentHex then
        local _,color=parseAccentHex(customAccentHex)
        if color then palette.highlight=color end
    end
    syncSurfacePalette() -- overrides persist across whole-theme changes
    repaintPalette()
    savePreferences()
end
local function setCustomAccent(input)
    local normalized,color=parseAccentHex(input)
    if not normalized then return false end
    customAccentHex=normalized
    palette.highlight=color
    repaintPalette()
    savePreferences()
    return true
end
local function resetCustomAccent()
    customAccentHex=nil
    palette.highlight=themes[themeName].highlight
    repaintPalette()
    savePreferences()
end
local function getSurfaceHex(section)
    if section=="header" then return headerSurfaceHex end
    if section=="sidebar" then return sidebarSurfaceHex end
    if section=="badges" then return headerBadgesHex end
    if section=="actions" then return headerActionsHex end
    return nil
end
local function setSurfaceColor(section,input)
    local normalized,color=parseSurfaceHex(input)
    if not normalized then return false end
    if section=="header" then headerSurfaceHex=normalized
    elseif section=="sidebar" then sidebarSurfaceHex=normalized
    elseif section=="badges" then headerBadgesHex=normalized
    elseif section=="actions" then headerActionsHex=normalized
    else return false end
    syncSurfacePalette()
    repaintPalette(true) -- live update without resetting the Settings scrollbar
    local panel=surfaceFrames[section]
    if panel and panel.Parent then panel.BackgroundColor3=color end
    savePreferences()
    return true
end
local function resetSurfaceColor(section)
    if section=="header" then headerSurfaceHex=nil
    elseif section=="sidebar" then sidebarSurfaceHex=nil
    elseif section=="badges" then headerBadgesHex=nil
    elseif section=="actions" then headerActionsHex=nil
    else return end
    syncSurfacePalette()
    repaintPalette(true)
    local panel=surfaceFrames[section]
    if panel and panel.Parent then
        panel.BackgroundColor3=section=="header" and palette.headerSurface or palette.sidebarSurface
    end
    savePreferences()
end
local function setSidebarOpacity(value)
    if type(value)~="number" or value<0 or value>0.75 then return false end
    sidebarOpacity=value
    local side=surfaceFrames.sidebar
    if side and side.Parent then side.BackgroundTransparency=value end
    savePreferences()
    return true
end
local function setAvatarBackplate(mode)
    if mode~="white" and mode~="theme" then return false end
    avatarBackplateMode=mode
    -- NEVER repaint every GUI control for an avatar-only setting.
    -- Updating this one ImageLabel also preserves Settings scroll position.
    updateAvatarBackplate()
    savePreferences()
    return true
end
local function setFoliageVisible(enabled)
    showFoliage=(enabled==true)
    if dashboardWallpaper and dashboardWallpaper.Parent then dashboardWallpaper.Visible=showFoliage end
    if cornerFerns and cornerFerns.Parent then cornerFerns.Visible=showFoliage end
    savePreferences()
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
local function stack(parent, spacing)
    return create("UIListLayout", {Padding=UDim.new(0,spacing or 8), SortOrder=Enum.SortOrder.LayoutOrder}, parent)
end
local function card(parent, height)
    local x=create("Frame", {Size=UDim2.new(1,-10,0,height), BorderSizePixel=0, BackgroundColor3=palette.panel, BackgroundTransparency=0.05},parent)
    corner(x,12)
    pad(x,16,14)
    -- A muted highlight rim and a tiny interior light wash. The page stays
    -- clean and static; no moving fern textures or background particles.
    create("UIStroke", {Thickness=1.5, Color=palette.highlight, Transparency=0.82}, x)
    local wash=create("Frame", {
        Name="AmbientGlow", Position=UDim2.new(0.44,0,0,0), Size=UDim2.new(0.56,0,1,0),
        BackgroundColor3=palette.highlight, BackgroundTransparency=0.90,
        BorderSizePixel=0, ZIndex=1
    },x)
    corner(wash,12)
    create("UIGradient", {Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(0.75,0.77),
        NumberSequenceKeypoint.new(1,0.92)
    })}, wash)
    return x
end
local function clearPage()
    pageConnections:clear()
    for _,child in ipairs(content:GetChildren()) do child:Destroy() end
end
local function info(text, warning)
    statusText=tostring(text or "")
    if statusLabel then
        statusLabel.Text=statusText
        statusLabel.TextColor3 = warning and palette.alert or palette.highlight
    end
    -- Display verification results right beneath the access-key textbox,
    -- never in a distant footer while the user is at the AUTH gate.
    if uiPhase=="AUTH" and authStatusLabel and authStatusLabel.Parent then
        authStatusLabel.Text=statusText
        authStatusLabel.TextColor3=warning and palette.alert or palette.highlight
        if authSubmitButton then
            authSubmitButton.Text=verifyingKey and (lang=="ru" and "ПРОВЕРЯЕМ..." or "VERIFYING...") or T("enter")
            authSubmitButton.Active=not verifyingKey
            authSubmitButton.AutoButtonColor=not verifyingKey
        end
    end
end
local function isSupported(gameRow)
    if type(gameRow) ~= "table" or type(gameRow.placeIds) ~= "table" then return false end
    for _,id in ipairs(gameRow.placeIds) do
        if tonumber(id) == game.PlaceId then return true end
    end
    return false
end
local function trustedUrl(url)
    return type(url)=="string" and url:sub(1,#BASE)==BASE and not url:find("%.%./")
end

-- Decorative asset requests removed: startup and main background are clean.

local approvedKey = nil
-- Fixed, reviewed source; never accept arbitrary URLs from catalog.json here.
local INFINITE_YIELD_SOURCE = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"

-- Some Luau executors expose gethwid(). Standard Roblox Luau does not.
-- Never invent a fingerprint: an unsupported executor must be reported to the user.
local function getDeviceHWID()
    local fn = nil
    if type(gethwid) == "function" then fn = gethwid end
    if not fn and type(global.gethwid) == "function" then fn = global.gethwid end
    if not fn then return nil end
    local ok, value = pcall(fn)
    if not ok or type(value) ~= "string" or #value < 8 or #value > 256 then return nil end
    if not value:match("^[!-~]+$") then return nil end
    return value -- Only sent to our own HTTPS API, never printed or stored locally.
end

local function verifyKey(key, onSuccess, onRejected, onFailure)
    local function failed(message)info(message,true);if type(onFailure)=="function"then pcall(onFailure)end end
    local auth = catalog.auth or {}
    local url = auth.verifyUrl
    if type(url) ~= "string" or not url:match("^https://") or not url:match("/v1/verify$") then
        failed(T("authNeedServer"))
        return
    end
    local requester = (syn and syn.request) or http_request or request
    if type(requester) ~= "function" then failed(T("verifyFail")); return end
    key = tostring(key or ""):match("^%s*(.-)%s*$")
    if #key < 4 or #key > 128 then failed(T("invalid")); return end
    if verifyingKey then return end

    verificationSerial+=1;local attempt=verificationSerial
    verifyingKey = true
    authenticated = false
    approvedKey = nil
    approvedKeyKind = nil
    approvedSecondsLeft = nil
    info(lang == "ru" and "Проверяем ключ..." or "Verifying key...")
    task.delay(VERIFY_TIMEOUT,function()
        if not alive or attempt~=verificationSerial or not verifyingKey then return end
        verificationSerial+=1;verifyingKey=false
        failed(lang=="ru"and "Сервер не ответил за 15 секунд. Повтори проверку."or "Verification timed out after 15 seconds. Try again.")
        task.defer(function()if alive then render()end end)
    end)
    task.spawn(function()
        local success, result = pcall(function()
            return requester({
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode({ key = key, hub = "paporotnic-hub", hwid = getDeviceHWID() }),
            })
        end)
        if not alive or attempt~=verificationSerial then return end
        verifyingKey = false
        if not success or type(result) ~= "table" then failed(T("verifyFail")); return end

        local status = tonumber(result.StatusCode or result.Status)
        local parsed, data = pcall(function() return HttpService:JSONDecode(result.Body or "") end)
        if not parsed or type(data) ~= "table" then failed(T("verifyFail")); return end

        if status == 200 and data.ok == true and data.code == "valid" and data.hub == "paporotnic-hub" then
            authenticated = true
            approvedKey = key
            -- KeySystem v0.3.4 only supplies seconds_left for time-limited keys.
            -- Unknown response shapes fail safe to Lifetime rules: never
            -- persist credentials into recent-temporary.json on mere guesses.
            approvedKeyKind = (type(data.seconds_left)=="number" and data.seconds_left>0)
                and "temporary" or "lifetime"
            approvedSecondsLeft = type(data.seconds_left)=="number" and data.seconds_left or nil
            info(T("activated"))
            task.defer(function() if alive then render() end end)
            if type(onSuccess) == "function" then onSuccess() end
            return
        end

        if type(onFailure)=="function"then pcall(onFailure)end
        authenticated = false
        approvedKey = nil
        approvedKeyKind = nil
        approvedSecondsLeft = nil
        local reason = data.code
        if status == 429 or reason == "rate_limited" then
            info(lang == "ru" and "Слишком много проверок. Попробуй позже." or "Too many attempts. Try later.", true)
        elseif reason == "expired" then
            info(lang == "ru" and "Срок действия ключа истёк." or "Key has expired.", true)
        elseif reason == "revoked" then
            info(lang == "ru" and "Ключ заблокирован." or "Key was revoked.", true)
        elseif reason == "hwid_required" then
            info(lang == "ru" and "Не удалось получить HWID устройства. Обратись в поддержку." or "Device HWID unavailable. Contact support.", true)
        elseif reason == "hwid_mismatch" then
            info(lang == "ru" and "HWID не совпадает. Требуется сброс привязки." or "HWID mismatch. Device reset required.", true)
        elseif status == 403 or reason == "invalid_key" then
            info(T("invalid"),true)
        else
            info(T("verifyFail"),true)
        end
        -- Network failures and rate limits are not proof that the key is invalid.
        -- Clear Remember Me only when the VPS definitively rejects a credential.
        if type(onRejected)=="function" and (
            reason=="expired" or reason=="revoked" or reason=="invalid_key" or
            reason=="hwid_mismatch" or reason=="hwid_required" or
            (status == 403 and reason ~= "rate_limited")
        ) then
            onRejected(reason)
        end
        task.defer(function() if alive then render() end end)
    end)
end

local function launch(row)
    if verifyingKey or row.moduleId and moduleDelivery then return end
    local launchEpoch = sessionEpoch
    if not authenticated or type(approvedKey) ~= "string" then info(T("unauth"),true); return end
    if not isSupported(row) then info(T("unsupported"),true); return end
    if row.enabled == false then info(T("unavailable"),true); return end
    if not row.moduleId and not trustedUrl(row.script) then info(T("badUrl"),true); return end

    -- Check the key again immediately before loading a game module.
    -- A key revoked/expired since the initial activation must be rejected.
    verifyKey(approvedKey, function()
        if not alive or launchEpoch ~= sessionEpoch or not authenticated then return end
        local delivery=row.moduleId and {}or nil
        if delivery then
            moduleDelivery=delivery
            task.delay(20,function()
                if alive and moduleDelivery==delivery and not delivery.executing then
                    delivery.expired=true;moduleDelivery=nil
                    info(lang=="ru"and "Загрузка модуля превысила 20 секунд. Повтори запуск."or "Module download timed out. Try again.",true)
                end
            end)
        end
        local function releaseDelivery()if delivery and moduleDelivery==delivery then moduleDelivery=nil end end
        info(T("loading"))
        task.spawn(function()
            local fetched,code=pcall(function()
                if not row.moduleId then return game:HttpGet(row.script)end
                local requester=(syn and syn.request)or http_request or request
                assert(type(requester)=="function","HTTP request API unavailable")
                local response=requester({Url=MODULE_BASE.."/v1/modules/fetch",Method="POST",Headers={["Content-Type"]="application/json"},Body=HttpService:JSONEncode({key=approvedKey,hub="paporotnic-hub",hwid=getDeviceHWID(),module_id=row.moduleId,place_id=game.PlaceId})})
                assert(type(response)=="table"and tonumber(response.StatusCode or response.Status)==200,"Module access rejected or service unavailable")
                local data=HttpService:JSONDecode(response.Body or "")
                assert(type(data)=="table"and data.ok==true and data.module_id==row.moduleId and type(data.code)=="string"and #data.code>0 and #data.code<=4*1024*1024,"Invalid module response")
                assert(type(data.sha256)=="string"and #data.sha256==64 and not data.sha256:find("[^0-9a-f]"),"Missing module checksum")
                return data.code
            end)
            if not alive or launchEpoch ~= sessionEpoch or not authenticated or delivery and delivery.expired then releaseDelivery();return end
            if not fetched or type(code)~="string" then releaseDelivery();info(T("loadFail")..tostring(code),true); return end
            if type(loadstring)~="function" then releaseDelivery();info(T("loadFail").."loadstring unavailable",true); return end
            local buildOK, fn = pcall(function() return loadstring(code) end)
            if not buildOK or type(fn)~="function" then releaseDelivery();info(T("loadFail")..tostring(fn),true); return end
            -- Lua cannot terminate a module already running, but a pending
            -- network fetch must never start a module after Switch Key.
            if launchEpoch ~= sessionEpoch or not authenticated then return end
            if delivery then delivery.executing=true end
            local launched,err=pcall(fn)
            releaseDelivery()
            if not alive or launchEpoch ~= sessionEpoch then return end
            if launched then
                if type(row.id)=="string" then
                    lastLaunchedGameId=row.id
                    savePreferences()
                end
                info(T("loaded")); screen.Enabled=false
            else info(T("loadFail")..tostring(err),true) end
        end)
    end)
end

-- Universal tools may run in any Roblox place, unlike game-specific modules.
-- Reuse the SAME server authorization check, including revoked keys and HWID.
-- The only supported third-party source is the exact, hardcoded official URL.
local function launchInfiniteYield()
    if universalRunning or verifyingKey then info(T("infiniteBusy"),true); return end
    if not authenticated or type(approvedKey)~="string" then info(T("unauth"),true); return end
    local launchEpoch = sessionEpoch
    local token={};universalAttempt=token;local fetchPending=true
    local function release()if universalAttempt==token then universalRunning=false end end
    universalRunning=true
    -- The external script executes with the permissions of the user's executor.
    -- Its source can change upstream. It is never launched automatically.
    verifyKey(approvedKey,function()
        if not alive or launchEpoch~=sessionEpoch or universalAttempt~=token or not authenticated then
            release()
            return
        end
        info(T("infiniteLoading"))
        task.spawn(function()
            if type(loadstring)~="function" then
                release()
                info(T("infiniteMissing"),true)
                return
            end
            local fetched, code=pcall(function() return game:HttpGet(INFINITE_YIELD_SOURCE) end)
            if not alive or launchEpoch~=sessionEpoch or universalAttempt~=token or not authenticated then
                release()
                return
            end
            if not fetched or type(code)~="string" or #code==0 then
                release()
                info(T("loadFail")..tostring(code),true)
                return
            end
            local compiled, fn=pcall(function() return loadstring(code) end)
            if not compiled or type(fn)~="function" then
                release()
                info(T("loadFail")..tostring(fn),true)
                return
            end
            if not alive or launchEpoch~=sessionEpoch or universalAttempt~=token or not authenticated then
                release()
                return
            end
            fetchPending=false
            local launched,err=pcall(fn)
            release()
            if not alive or launchEpoch~=sessionEpoch then return end
            if launched then
                info(T("infiniteLoaded"))
                screen.Enabled=false
            else
                info(T("loadFail")..tostring(err),true)
            end
        end)
    end,nil,function()fetchPending=false;if universalAttempt==token then release() end end)
    -- A timed-out image/code fetch cannot launch later or unlock another attempt.
    task.delay(20,function()
        if alive and launchEpoch==sessionEpoch and universalAttempt==token and fetchPending then
            release();universalAttempt=nil
        end
    end)
end

local function createMagnifier(parent, pos)
    local holder = create("Frame", {BackgroundTransparency=1, Size=UDim2.fromOffset(18,18), Position=pos}, parent)
    local ring = create("Frame", {
        Size=UDim2.fromOffset(11,11), Position=UDim2.fromOffset(0,0), AnchorPoint=Vector2.new(0,0),
        BackgroundTransparency=1, BorderSizePixel=0
    }, holder)
    corner(ring, 99)
    create("UIStroke", {Thickness=2, Color=palette.muted, Transparency=0.08}, ring)
    local handle = create("Frame", {
        Size=UDim2.fromOffset(7,2), Position=UDim2.fromOffset(9,11),
        Rotation=45, BackgroundColor3=palette.muted, BorderSizePixel=0
    }, holder)
    corner(handle, 99)
    return holder
end

-- Static background; old diagonal fern field removed.

function render() end

local function renderHome()
    clearPage()
    local function L(ru,en) return lang=="ru" and ru or en end

    -- v0.2.27: layered artwork with a complete graphical fallback for the dashboard to look complete.
    -- ImageLabels overlay an actual styled surface, so missing or restricted
    -- Roblox thumbnails never produce empty black hero/tiles.
    local function block(parent, pos, size, color, radius)
        local f=create("Frame",{
            Position=pos or UDim2.fromOffset(0,0),Size=size or UDim2.fromOffset(100,100),
            BackgroundColor3=color or palette.panel,BorderSizePixel=0,ClipsDescendants=true
        },parent)
        corner(f,radius or 12)
        return f
    end
    local function line(parent,x,y,w,h,color,alpha)
        return create("Frame",{
            Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
            BackgroundColor3=color or palette.border,BackgroundTransparency=alpha or 0,
            BorderSizePixel=0
        },parent)
    end
    local function textAt(parent,value,size,color,x,y,w,h,bold)
        local obj=txt(parent,value,size,color or palette.text,h)
        obj.Position=UDim2.fromOffset(x,y)
        obj.Size=UDim2.fromOffset(w,h)
        obj.TextWrapped=true
        obj.TextTruncate=Enum.TextTruncate.AtEnd
        if bold then obj.Font=Enum.Font.GothamBold end
        return obj
    end
    local function thinBorder(parent,color,alpha)
        create("UIStroke",{Color=color or palette.border,Thickness=1,Transparency=alpha or 0.65},parent)
    end
    local function imageOverlay(parent,url,radius,item)
        if type(url)~="string" or url=="" then return nil end
        -- v0.2.31 card art geometry, restored as requested.
        local img=create("ImageLabel",{
            Name="OptionalArtwork",Position=UDim2.fromOffset(1,1),
            Size=UDim2.new(1,-2,1,-2),
            BackgroundTransparency=1,BorderSizePixel=0,
            Image=url,ScaleType=Enum.ScaleType.Crop,
            ImageTransparency=0.16
        },parent)
        corner(img,radius or 11)
        if item then attachGameIcon(img,item)end
        return img
    end
    local function section(parent,ru,en,target,category)
        local bar=block(parent,nil,UDim2.new(1,-4,0,31),palette.background,0)
        bar.BackgroundTransparency=1
        local dot=block(bar,UDim2.fromOffset(1,9),UDim2.fromOffset(10,10),palette.highlight,4)
        local heading=textAt(bar,L(ru,en),16,palette.text,20,1,450,29,true)
        local all=button(bar,L("СМОТРЕТЬ ВСЕ  >","SEE ALL  >"),118,28,function()
            navigateTo(target,category)
        end,false)
        all.Size=UDim2.fromOffset(118,26)
        all.Position=UDim2.new(1,-122,0,1)
        all.TextSize=11
        all.BackgroundTransparency=0.45
        corner(all,8)
        return bar
    end
    local function callToAction(parent,caption,x,y,w,onClick,accent)
        local b=button(parent,caption,w,39,onClick,accent)
        b.Position=UDim2.fromOffset(x,y)
        b.TextSize=13
        corner(b,10)
        connect(b.MouseEnter,function()
            if b.Parent then TweenService:Create(b,TweenInfo.new(0.13),{BackgroundTransparency=0.14}):Play() end
        end)
        connect(b.MouseLeave,function()
            if b.Parent then TweenService:Create(b,TweenInfo.new(0.16),{BackgroundTransparency=0}):Play() end
        end)
        return b
    end

    local scroll=create("ScrollingFrame",{
        Name="PremiumHomeScroll",Size=UDim2.new(1,0,1,0),
        BackgroundTransparency=1,BorderSizePixel=0,
        ScrollBarThickness=3,ScrollBarImageColor3=palette.highlight,
        ScrollingDirection=Enum.ScrollingDirection.Y,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,
        CanvasSize=UDim2.fromOffset(0,0)
    },content)
    create("UIListLayout",{Padding=UDim.new(0,13),SortOrder=Enum.SortOrder.LayoutOrder},scroll)

    local games={}
    local featured
    for _,gameRow in ipairs(catalog.games or {}) do
        if type(gameRow)=="table" and gameRow.enabled~=false then
            table.insert(games,gameRow)
            if not featured and isSupported(gameRow) then featured=gameRow end
        end
    end
    if not featured then featured=games[1] end

    -- Featured: illustrated-in-UI right third, dark readable left side.
    local hero=block(scroll,nil,UDim2.new(1,-4,0,234),palette.panel,15)
    hero.Name="FeaturedModule"
    -- No outline: the featured artwork itself defines the rounded card.
    create("UIGradient",{Rotation=0,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(9,22,18)),
        ColorSequenceKeypoint.new(0.58,Color3.fromRGB(17,21,35)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(35,25,47))
    })},hero)
    local artPanel=block(hero,UDim2.new(0.57,0,0,0),UDim2.new(0.43,0,1,0),Color3.fromRGB(30,37,54),0)
    create("UIGradient",{Rotation=35,Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(19,47,43)),
        ColorSequenceKeypoint.new(0.45,Color3.fromRGB(28,24,49)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(88,48,65))
    })},artPanel)
    -- Fallback graphic: an angled futuristic module frame, not blank space.
    for i=1,7 do
        line(artPanel,-20+(i*52),-16,2,280,palette.highlight,0.84)
    end
    local halo=block(artPanel,UDim2.new(.53,-88,.48,-88),UDim2.fromOffset(176,176),palette.background,88)
    halo.BackgroundTransparency=0.67
    create("UIStroke",{Color=palette.highlight,Thickness=3,Transparency=0.60},halo)
    local innerRing=block(artPanel,UDim2.new(.53,-55,.48,-55),UDim2.fromOffset(110,110),palette.panel,55)
    innerRing.BackgroundTransparency=0.22
    create("UIStroke",{Color=palette.highlight,Thickness=1.5,Transparency=0.35},innerRing)
    local emblem=textAt(innerRing,"◆",39,palette.highlight,0,24,110,61,true)
    emblem.TextXAlignment=Enum.TextXAlignment.Center
    textAt(artPanel,"MODULE  /  01",10,palette.text,16,15,205,21,true).TextTransparency=0.22
    textAt(artPanel,"PAPOROTNIC",11,palette.text,18,205,230,18,true).TextTransparency=0.48
    -- No game-icon overlay behind the anime illustration: it caused the
    -- half-visible DISASSEMBLE logo underneath the character. Game icons
    -- remain on their actual Library/Games cards.
    -- Real layered hero art sourced from the original mockup, independent of UI buttons.
    local featuredArtwork=create("ImageLabel",{
        Name="FeaturedArtwork",Position=UDim2.fromOffset(1,1),
        Size=UDim2.new(1,-2,1,-2),BackgroundTransparency=1,
        BorderSizePixel=0,Image="",ImageTransparency=0.04,
        ScaleType=Enum.ScaleType.Crop
    },hero)
    corner(featuredArtwork,14)
    attachLayer(featuredArtwork,"heroBanner")
    -- Dark left mask keeps copy legible even with a bright user-supplied art.
    local textBackdrop=block(hero,UDim2.fromOffset(0,0),UDim2.new(.67,0,1,0),palette.background,0)
    textBackdrop.BackgroundTransparency=0.08
    create("UIGradient",{Rotation=0,Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,0.05),
        NumberSequenceKeypoint.new(0.70,0.28),
        NumberSequenceKeypoint.new(1,1)
    })},textBackdrop)
    local pill=block(hero,UDim2.fromOffset(22,18),UDim2.fromOffset(166,27),palette.highlight,9)
    pill.BackgroundTransparency=0.81
    textAt(pill,L("●  ВЫБРАННЫЙ МОДУЛЬ","●  FEATURED MODULE"),10,palette.highlight,10,1,148,25,true)
    local heroTitle=featured and tostring(featured.title or "Game") or T("dashboardWelcome")
    local hTitle=textAt(hero,heroTitle,30,palette.text,22,57,455,71,true)
    hTitle.TextYAlignment=Enum.TextYAlignment.Top
    local desc=textAt(hero,featured and tostring(featured.description or "") or T("dashboardNoModule"),
        13,palette.muted,24,133,445,37,false)
    desc.TextYAlignment=Enum.TextYAlignment.Top
    callToAction(hero,featured and L("▶  ЗАПУСТИТЬ","▶  LAUNCH") or T("dashboardBrowse"),
        23,184,163,function()
            if featured then launch(featured) else navigateTo("games","games") end
        end,true)
    callToAction(hero,L("ПОДРОБНЕЕ","DETAILS"),199,184,123,function()
        selectedGameDetailsId=featured and featured.id or nil
        navigateTo("games","games")
    end,false)
    local version=block(hero,UDim2.new(1,-139,1,-47),UDim2.fromOffset(121,31),palette.background,9)
    version.BackgroundTransparency=0.12
    -- Leave version badge clean without a secondary rim.
    textAt(version,featured and tostring(featured.version or "CATALOG") or "LIBRARY",
        11,palette.text,9,1,102,15,true)
    textAt(version,featured and (isSupported(featured) and L("● ТЕКУЩИЙ ПЛЕЙС","● CURRENT PLACE")
        or L("● В КАТАЛОГЕ","● CATALOG")) or "—",9,palette.highlight,9,16,107,14,true)

    section(scroll,"БИБЛИОТЕКА ИГР","GAME LIBRARY","games","games")
    local gameRows=math.max(1,math.ceil(#games/4))
    local gallery=block(scroll,nil,UDim2.new(1,-4,0,gameRows*157),palette.background,0)
    gallery.BackgroundTransparency=1
    -- Only real catalog games. No fake Universal Tools / Updates / Settings tiles.
    for i,item in ipairs(games) do
        local col=(i-1)%4
        local rowIndex=math.floor((i-1)/4)
        local tile=block(gallery,UDim2.new(col*.25,col*3,0,rowIndex*157),
            UDim2.new(.25,-10,0,151),palette.panel,12)
        -- No glowing border on the Disassemble Car Tycoon card.
        local cover=block(tile,UDim2.fromOffset(1,1),UDim2.new(1,-2,0,97),palette.card,11)
        create("UIGradient",{Rotation=35,Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,palette.card),
            ColorSequenceKeypoint.new(.55,palette.panel),
            ColorSequenceKeypoint.new(1,palette.background)
        })},cover)
        local graphic=block(cover,UDim2.new(.5,-36,.5,-36),UDim2.fromOffset(72,72),palette.highlight,36)
        graphic.BackgroundTransparency=.90
        create("UIStroke",{Color=palette.highlight,Thickness=2,Transparency=.66},graphic)
        local letter=textAt(graphic,tostring(item.title or "G"):sub(1,1):upper(),29,
            palette.highlight,0,12,72,48,true)
        letter.TextXAlignment=Enum.TextXAlignment.Center
        if tonumber(item.universeId) then
            imageOverlay(cover,gameIconContent(item),11,item)
        end
        local itemTitle=textAt(tile,tostring(item.title or "Game"),12,palette.text,10,102,156,28,true)
        itemTitle.Size=UDim2.new(1,-20,0,27)
        local state=(item.id==lastLaunchedGameId and L("● НЕДАВНО","● RECENT") or
            (isSupported(item) and L("● ТЕКУЩАЯ ИГРА","● CURRENT PLACE") or L("● В КАТАЛОГЕ","● IN CATALOG")))
        local gameStatus=textAt(tile,state,9,palette.highlight,10,132,154,16,true)
        gameStatus.Size=UDim2.new(1,-20,0,16)
        local tap=create("TextButton",{Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1)},tile)
        connect(tap.MouseButton1Click,function()
            selectedGameDetailsId=item.id
            navigateTo("games","games")
        end)
    end
    if #games==0 then
        textAt(gallery,L("Игры скоро появятся","Games coming soon"),14,palette.muted,14,28,450,34,false)
    end

    section(scroll,"УНИВЕРСАЛЬНЫЕ СКРИПТЫ","UNIVERSAL SCRIPTS","games","universal")
    local utils=block(scroll,nil,UDim2.new(1,-4,0,171),palette.background,0)
    utils.BackgroundTransparency=1
    local tile=block(utils,UDim2.fromOffset(0,0),UDim2.new(.25,-10,1,-2),palette.panel,12)
    -- No glowing border on the Infinite Yield card.
    local banner=block(tile,UDim2.fromOffset(1,1),UDim2.new(1,-2,0,99),Color3.fromRGB(25,23,27),11)
    local iyFallback=textAt(banner,"INFINITE YIELD",17,Color3.fromRGB(240,240,240),7,27,170,46,true)
    iyFallback.Size=UDim2.new(1,-14,0,46)
    iyFallback.TextXAlignment=Enum.TextXAlignment.Center
    -- The user's own Infinite Yield image is the *only* image source for this card.
    local iyImage=create("ImageLabel",{
        Name="UserInfiniteYieldArtwork",Position=UDim2.fromOffset(1,1),
        Size=UDim2.new(1,-2,1,-2),
        BackgroundTransparency=1,BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Crop
    },banner)
    corner(iyImage,10)
    attachLayer(iyImage,"infiniteYieldCard")
    local name=textAt(tile,"Infinite Yield",13,palette.text,10,107,165,21,true)
    name.Size=UDim2.new(1,-20,0,22)
    local sub=textAt(tile,L("Админ-команды и утилиты","Admin commands & utilities"),10,palette.muted,10,128,164,27,false)
    sub.Size=UDim2.new(1,-20,0,26)
    local badge=block(tile,UDim2.fromOffset(10,155),UDim2.fromOffset(85,14),palette.highlight,5)
    textAt(badge,"UNIVERSAL",9,palette.background,8,0,77,14,true)
    local tap=create("TextButton",{Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1)},tile)
    connect(tap.MouseButton1Click,function() navigateTo("games","universal") end)
    if not catalogOk then
        local note=txt(scroll,T("offline"),10,palette.alert,24)
        note.Size=UDim2.new(1,-8,0,24)
    end
end

local function renderGameScripts(panel)
    local L = function(ru,en) return lang=="ru" and ru or en end

    -- Game Library 2.0: no invented modules, ratings or compatibility numbers.
    -- Every item shown here is read from catalog.json (or the offline fallback).
    local list={}
    for _,item in ipairs(catalog.games or {}) do
        if type(item)=="table" then table.insert(list,item) end
    end
    local selected=nil
    if selectedGameDetailsId~=nil then
        for _,item in ipairs(list) do
            if item.id==selectedGameDetailsId then selected=item;break end
        end
        if not selected then selectedGameDetailsId=nil end
    end
    local function surface(parent,pos,size,col,radius)
        local f=create("Frame",{
            Position=pos or UDim2.fromOffset(0,0),
            Size=size or UDim2.new(1,0,0,100),BackgroundColor3=col or palette.panel,
            BorderSizePixel=0,ClipsDescendants=true
        },parent)
        corner(f,radius or 12)
        return f
    end
    local function border(f,color,alpha)
        create("UIStroke",{Color=color or palette.border,Thickness=1,Transparency=alpha or 0.5},f)
    end
    local function caption(parent,label,x,y,w,h,fontSize,color,bold)
        local t=txt(parent,label,fontSize or 13,color or palette.text,h or 24)
        t.Position=UDim2.fromOffset(x,y)
        t.Size=UDim2.new(1,-x-(w or 0),0,h or 24)
        t.TextYAlignment=Enum.TextYAlignment.Center
        t.TextTruncate=Enum.TextTruncate.AtEnd
        if bold then t.Font=Enum.Font.GothamBold end
        return t
    end
    local function simpleLabel(parent,label,pos,size,textSize,color,bold)
        local t=txt(parent,label,textSize or 12,color or palette.text,24)
        t.Position=pos
        t.Size=size
        t.TextTruncate=Enum.TextTruncate.AtEnd
        if bold then t.Font=Enum.Font.GothamBold end
        return t
    end
    local function gameThumb(parent,item,pos,size)
        local holder=surface(parent,pos,size,palette.card,12)
        create("UIGradient",{Rotation=35,Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,palette.card),
            ColorSequenceKeypoint.new(.6,palette.panel),
            ColorSequenceKeypoint.new(1,palette.background)
        })},holder)
        local ring=surface(holder,UDim2.new(.5,-45,.5,-45),UDim2.fromOffset(90,90),palette.highlight,45)
        ring.BackgroundTransparency=.92
        border(ring,palette.highlight,.55)
        local first=tostring(item.title or "G"):sub(1,1):upper()
        local letter=simpleLabel(ring,first,UDim2.fromScale(0,0),UDim2.fromScale(1,1),36,palette.highlight,true)
        letter.TextXAlignment=Enum.TextXAlignment.Center
        local thumb=gameIconContent(item)
        if thumb then
            local artwork=create("ImageLabel",{
                Name="RealGameThumbnail",Position=UDim2.fromOffset(1,1),
                Size=UDim2.new(1,-2,1,-2),
                BackgroundTransparency=1,BorderSizePixel=0,
                Image=thumb,ScaleType=Enum.ScaleType.Crop,ImageTransparency=.04
            },holder)
            corner(artwork,11)
            attachGameIcon(artwork,item)
        end
        return holder
    end
    local function featureList(item)
        -- Catalog wording is descriptive metadata, NOT a claim of tested support.
        local result={}
        local description=type(item.description)=="string" and item.description or ""
        for part in string.gmatch(description,"[^,;]+") do
            part=part:match("^%s*(.-)%s*$")
            if part and #part>0 and #part<=60 then
                table.insert(result,part)
            end
            if #result>=10 then break end
        end
        return result
    end
    local function openDetails(item)
        if type(item.id)=="string" then
            selectedGameDetailsId=item.id
            navigateTo("games","games")
        end
    end
    local function launchButton(parent,item,label,pos,w,h)
        local ready=item.enabled~=false and isSupported(item)
        local b=button(parent,label,w,h,function() launch(item) end,ready)
        b.Position=pos
        b.TextSize=12
        if not ready then
            b.BackgroundColor3=palette.card
            b.TextColor3=palette.muted
        end
        return b
    end

    if selected then
        -- Dedicated details page, using a scroll area so feature text never clips.
        local back=button(panel,L("‹  К БИБЛИОТЕКЕ","‹  BACK TO LIBRARY"),190,34,function()
            selectedGameDetailsId=nil
            navigateTo("games","games")
        end,false)
        back.Position=UDim2.fromOffset(0,0)
        back.TextSize=12
        local topRight=simpleLabel(panel,L("КАРТОЧКА ИГРЫ","GAME PROFILE"),
            UDim2.new(1,-280,0,0),UDim2.fromOffset(270,34),12,palette.muted,true)
        topRight.TextXAlignment=Enum.TextXAlignment.Right
        local scroll=create("ScrollingFrame",{
            Position=UDim2.fromOffset(0,45),Size=UDim2.new(1,0,1,-45),
            BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,
            ScrollBarImageColor3=palette.highlight,CanvasSize=UDim2.fromOffset(0,690),
            ScrollingDirection=Enum.ScrollingDirection.Y
        },panel)
        local hero=surface(scroll,UDim2.fromOffset(0,0),UDim2.new(1,-8,0,236),palette.panel,15)
        border(hero,palette.border,.34)
        create("UIGradient",{Rotation=0,Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(13,31,24)),
            ColorSequenceKeypoint.new(.58,palette.panel),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(37,27,51))
        })},hero)
        local icon=gameThumb(hero,selected,UDim2.new(1,-232,0,20),UDim2.fromOffset(207,196))
        border(icon,palette.highlight,.58)
        local pre=simpleLabel(hero,L("ИГРОВОЙ МОДУЛЬ  /  PAPOROTNIC","GAME MODULE  /  PAPOROTNIC"),
            UDim2.fromOffset(24,21),UDim2.new(1,-275,0,24),11,palette.highlight,true)
        local heading=simpleLabel(hero,tostring(selected.title or "Game"),
            UDim2.fromOffset(24,50),UDim2.new(1,-270,0,60),27,palette.text,true)
        heading.TextWrapped=true
        local teaser=simpleLabel(hero,tostring(selected.description or ""),
            UDim2.fromOffset(24,117),UDim2.new(1,-277,0,35),13,palette.muted,false)
        teaser.TextWrapped=true
        local label=(selected.enabled==false)
            and L("● МОДУЛЬ ОТКЛЮЧЁН","● MODULE DISABLED")
            or (isSupported(selected) and L("● ТЕКУЩИЙ ПЛЕЙС","● CURRENT PLACE")
                or L("● ОТКРОЙ НУЖНУЮ ИГРУ","● OPEN SUPPORTED GAME"))
        simpleLabel(hero,label,UDim2.fromOffset(24,164),UDim2.new(1,-290,0,25),
            12,isSupported(selected) and selected.enabled~=false and palette.highlight or palette.muted,true)
        launchButton(hero,selected,L("▶  ЗАПУСТИТЬ","▶  LAUNCH"),UDim2.fromOffset(24,193),165,36)
        local verifyNote=simpleLabel(hero,L("Проверка ключа через VPS перед запуском","VPS key check before launch"),
            UDim2.fromOffset(202,196),UDim2.new(1,-477,0,28),11,palette.muted,false)

        -- Verifiable game facts only (no fake player count or made-up updates).
        local metadata={
            {L("ВЕРСИЯ МОДУЛЯ","MODULE VERSION"),tostring(selected.version or "—")},
            {L("ДОСТУПНОСТЬ","AVAILABILITY"),selected.enabled==false and L("Выключен","Disabled") or L("В каталоге","Listed")},
            {L("ПЛЕЙСОВ В КАТАЛОГЕ","CATALOG PLACES"),
                tostring(type(selected.placeIds)=="table" and #selected.placeIds or 0)}
        }
        local metaBox=surface(scroll,UDim2.fromOffset(0,251),UDim2.new(1,-8,0,87),palette.panel,12)
        border(metaBox,palette.border,.54)
        for i,data in ipairs(metadata) do
            local cell=surface(metaBox,UDim2.new((i-1)/3,8,0,8),UDim2.new(1/3,-16,1,-16),palette.card,9)
            simpleLabel(cell,data[1],UDim2.fromOffset(12,8),UDim2.new(1,-22,0,22),10,palette.muted,true)
            simpleLabel(cell,data[2],UDim2.fromOffset(12,34),UDim2.new(1,-22,0,26),17,palette.text,true)
        end

        local features=featureList(selected)
        simpleLabel(scroll,L("ВОЗМОЖНОСТИ ИЗ КАТАЛОГА","FEATURES LISTED IN CATALOG"),
            UDim2.fromOffset(2,355),UDim2.new(1,-18,0,28),17,palette.text,true)
        local featureRows=math.max(1,math.ceil(#features/2))
        local featureY=391
        local featureArea=surface(scroll,UDim2.fromOffset(0,featureY),
            UDim2.new(1,-8,0,featureRows*49+14),palette.background,11)
        featureArea.BackgroundTransparency=1
        if #features==0 then
            simpleLabel(featureArea,L("Описание возможностей ещё не добавлено в catalog.json.",
                "No feature description supplied in catalog.json yet."),
                UDim2.fromOffset(9,8),UDim2.new(1,-20,0,28),13,palette.muted,false)
        else
            for i,feature in ipairs(features) do
                local col=(i-1)%2
                local row=math.floor((i-1)/2)
                local tag=surface(featureArea,UDim2.new(col*.5,8,0,row*49+6),
                    UDim2.new(.5,-16,0,39),palette.card,10)
                border(tag,palette.border,.55)
                local dot=surface(tag,UDim2.fromOffset(13,16),UDim2.fromOffset(7,7),palette.highlight,4)
                simpleLabel(tag,feature,UDim2.fromOffset(28,4),UDim2.new(1,-39,0,30),12,palette.text,true)
            end
        end
        local noteY=featureY+featureRows*49+25
        local noteBox=surface(scroll,UDim2.fromOffset(0,noteY),UDim2.new(1,-8,0,83),palette.panel,12)
        border(noteBox,palette.border,.58)
        simpleLabel(noteBox,L("ПЕРЕД ЗАПУСКОМ","BEFORE LAUNCH"),
            UDim2.fromOffset(14,8),UDim2.new(1,-26,0,21),12,palette.highlight,true)
        local note=simpleLabel(noteBox,L(
            "Запусти поддерживаемый плейс Roblox. Если он не совпадает или модуль выключен, запуск будет отклонён. Ключ проверяется сервером повторно.",
            "Open a supported Roblox place. Wrong place or disabled module blocks launch. Your key is checked by the server again."),
            UDim2.fromOffset(14,30),UDim2.new(1,-28,0,44),12,palette.muted,false)
        note.TextWrapped=true
        scroll.CanvasSize=UDim2.fromOffset(0,noteY+100)
        return
    end

    -- Catalog overview. One real game now; new entries appear automatically.
    local heading=txt(panel,L("БИБЛИОТЕКА ИГР","GAME LIBRARY"),24,palette.text,36)
    heading.Font=Enum.Font.GothamBold
    heading.Size=UDim2.new(1,-372,0,38)
    local count=simpleLabel(panel,L("ИГР В КАТАЛОГЕ: ","GAMES IN CATALOG: ")..tostring(#list),
        UDim2.new(1,-209,0,3),UDim2.fromOffset(200,26),11,palette.highlight,true)
    count.TextXAlignment=Enum.TextXAlignment.Right
    local description=txt(panel,L("Только реальные модули из catalog.json — без заглушек и выдуманных игр.",
        "Real modules from catalog.json only. No dummy game cards."),12,palette.muted,29)
    description.Position=UDim2.fromOffset(1,40)
    description.Size=UDim2.new(1,-12,0,28)

    local searchWrap=surface(panel,UDim2.fromOffset(0,84),UDim2.new(1,-8,0,43),palette.card,10)
    border(searchWrap,palette.border,.48)
    createMagnifier(searchWrap,UDim2.fromOffset(15,13))
    local searchBox=create("TextBox",{
        Position=UDim2.fromOffset(45,0),Size=UDim2.new(1,-61,1,0),
        BackgroundTransparency=1,BorderSizePixel=0,
        ClearTextOnFocus=false,Text="",PlaceholderText=T("searchHint"),
        Font=Enum.Font.Gotham,TextSize=14,
        TextColor3=palette.text,PlaceholderColor3=palette.muted,
        TextXAlignment=Enum.TextXAlignment.Left
    },searchWrap)
    local scroll=create("ScrollingFrame",{
        Position=UDim2.fromOffset(0,141),Size=UDim2.new(1,0,1,-141),
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,
        ScrollBarImageColor3=palette.highlight,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0),
        ScrollingDirection=Enum.ScrollingDirection.Y
    },panel)
    stack(scroll,14)
    local rows={}
    for _,item in ipairs(list) do
        local row=surface(scroll,nil,UDim2.new(1,-8,0,195),palette.panel,14)
        border(row,palette.border,.38)
        gameThumb(row,item,UDim2.fromOffset(12,12),UDim2.fromOffset(183,171))
        local current=isSupported(item)
        local allowed=item.enabled~=false
        local badge=surface(row,UDim2.fromOffset(211,14),UDim2.fromOffset(162,24),palette.card,7)
        simpleLabel(badge,allowed and (current and L("● ТЕКУЩИЙ ПЛЕЙС","● CURRENT PLACE")
            or L("● В КАТАЛОГЕ","● IN CATALOG")) or L("● ОТКЛЮЧЁН","● DISABLED"),
            UDim2.fromOffset(10,0),UDim2.new(1,-20,1,0),10,
            allowed and current and palette.highlight or palette.muted,true)
        local title=simpleLabel(row,tostring(item.title or "Unknown"),
            UDim2.fromOffset(211,46),UDim2.new(1,-230,0,32),22,palette.text,true)
        local desc=simpleLabel(row,tostring(item.description or ""),
            UDim2.fromOffset(211,87),UDim2.new(1,-235,0,35),13,palette.muted,false)
        desc.TextWrapped=true
        local version=simpleLabel(row,L("ВЕРСИЯ ","VERSION ")..tostring(item.version or "—"),
            UDim2.fromOffset(211,126),UDim2.fromOffset(190,24),11,palette.highlight,true)
        local details=button(row,L("ПОДРОБНЕЕ","DETAILS"),138,36,function() openDetails(item) end,false)
        details.Position=UDim2.new(1,-309,1,-48)
        details.TextSize=12
        launchButton(row,item,L("▶ ЗАПУСТИТЬ","▶ LAUNCH"),UDim2.new(1,-160,1,-48),147,36)
        table.insert(rows,{frame=row,text=string.lower(table.concat({
            tostring(item.title or ""),tostring(item.description or ""),tostring(item.id or "")}," "))})
    end
    local empty=txt(scroll,#list==0 and T("noGames") or T("noSearchResults"),14,palette.muted,40)
    empty.Visible=(#list==0)
    local function filter()
        local query=string.lower(searchBox.Text):gsub("^%s+",""):gsub("%s+$","")
        local visible=0
        for _,entry in ipairs(rows) do
            local match=(query=="") or (string.find(entry.text,query,1,true)~=nil)
            entry.frame.Visible=match
            if match then visible=visible+1 end
        end
        empty.Visible=visible==0
    end
    connect(searchBox:GetPropertyChangedSignal("Text"),filter)
    filter()
    if not catalogOk then
        local note=txt(panel,T("offline"),11,palette.alert,23)
        note.Position=UDim2.new(0,0,1,-24)
    end
end

local function renderUniversalScripts(panel)
    local heading=txt(panel,T("universalTitle"),22,palette.text,38)
    heading.Font=Enum.Font.GothamBold
    local subtitle=txt(panel,T("universalSub"),13,palette.muted,26)
    subtitle.Position=UDim2.fromOffset(0,37)

    local row=card(panel,204)
    row.Position=UDim2.fromOffset(0,78)
    local iconHolder=create("Frame",{
        Position=UDim2.fromOffset(4,13), Size=UDim2.fromOffset(86,86),
        BackgroundColor3=palette.card,BorderSizePixel=0
    },row)
    corner(iconHolder,14)
    local iconText=txt(iconHolder,"IY",29,palette.highlight,56,Enum.TextXAlignment.Center)
    iconText.Font=Enum.Font.GothamBold
    iconText.Position=UDim2.fromOffset(0,15)
    local iconArtwork=create("ImageLabel",{
        Name="InfiniteYieldOriginalLogo",Position=UDim2.fromOffset(1,1),
        Size=UDim2.new(1,-2,1,-2),BackgroundTransparency=1,
        BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Fit
    },iconHolder)
    corner(iconArtwork,13)
    attachLayer(iconArtwork,"infiniteYield")
    local title=txt(row,"Infinite Yield",21,palette.text,30)
    title.Font=Enum.Font.GothamBold
    title.Position=UDim2.fromOffset(106,3)
    title.Size=UDim2.new(1,-112,0,30)
    local desc=txt(row,T("infiniteDesc"),13,palette.muted,42)
    desc.Position=UDim2.fromOffset(106,39)
    desc.Size=UDim2.new(1,-112,0,42)
    local credit=txt(row,T("infiniteCredit"),12,palette.highlight,22)
    credit.Position=UDim2.fromOffset(106,84)
    credit.Size=UDim2.new(1,-112,0,22)
    local source=txt(row,T("infiniteSource"),12,palette.muted,22)
    source.Position=UDim2.fromOffset(4,113)
    source.Size=UDim2.new(1,-10,0,22)
    local run=button(row,T("infiniteLaunch"),144,38,launchInfiniteYield,true)
    run.Name="InfiniteYieldExecute"
    run.Position=UDim2.new(1,-148,1,-40)
    local foot=txt(row,T("infiniteWarning"),11,palette.alert,38)
    foot.Position=UDim2.fromOffset(4,149)
    foot.Size=UDim2.new(1,-166,0,38)
end

local function renderGames()
    clearPage()
    -- Navigation is owned by the left sidebar: Games and Universal Scripts.
    -- No second Game Scripts/Universal Scripts switcher above the library.
    local panel=create("Frame",{
        Name="SelectedGamesContent",Position=UDim2.fromOffset(0,0),
        Size=UDim2.fromScale(1,1),BackgroundTransparency=1
    },content)
    if scriptCategory=="universal" then
        renderUniversalScripts(panel)
    else
        renderGameScripts(panel)
    end
end

local function renderReleases()
    clearPage()
    local heading=txt(content,T("releaseTitle"),22,palette.text,36)
    heading.Font=Enum.Font.GothamBold
    local sub=txt(content,T("expandedHint"),13,palette.muted,24)
    sub.Position=UDim2.fromOffset(0,34)
    local scroll=create("ScrollingFrame",{
        Size=UDim2.new(1,0,1,-95),Position=UDim2.fromOffset(0,60),
        BackgroundTransparency=1,ScrollBarThickness=4,BorderSizePixel=0,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(0,0,0,0),
        ScrollingDirection=Enum.ScrollingDirection.Y
    },content)
    stack(scroll,12)

    -- Catalog format: releaseGroups = [{id, version, name, summary,
    -- updates = [{version, title, body, bodyRu?}, ...]}, ...]
    local groups = catalog.releaseGroups or FALLBACK.releaseGroups
    for _, group in ipairs(groups) do
        if type(group) == "table" then
            local changes = type(group.updates) == "table" and group.updates or {}
            local groupId = tostring(group.id or group.version or group.name or "release")
            local opened = (global.__PaporotnicReleaseExpanded or {})[groupId] == true
            local row = card(scroll,74)
            row.ClipsDescendants = true
            local head = create("TextButton",{
                Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,0,56),
                BorderSizePixel=0,BackgroundTransparency=1,Text="",
                AutoButtonColor=false
            },row)
            local releaseTitle = txt(head,
                tostring(group.version or "—").."  |  "..tostring(group.name or ""),
                18,palette.highlight,27)
            releaseTitle.Font=Enum.Font.GothamBold
            releaseTitle.Position=UDim2.fromOffset(4,0)
            releaseTitle.Size=UDim2.new(1,-56,0,27)
            local summary=txt(head,tostring(group.summary or ""),12,palette.muted,23)
            summary.Position=UDim2.fromOffset(4,28)
            summary.Size=UDim2.new(1,-68,0,23)
            -- Draw the arrow using GUI shapes so Roblox fonts cannot replace it
            -- with a missing-character square.
            local arrow = create("Frame", {
                Position=UDim2.new(1,-40,0,13),Size=UDim2.fromOffset(25,25),
                BackgroundTransparency=1,Rotation=opened and 90 or 0
            },head)
            for _,v in ipairs({{x=7,y=7,angle=45},{x=7,y=15,angle=-45}}) do
                local stroke=create("Frame",{
                    Position=UDim2.fromOffset(v.x,v.y),Size=UDim2.fromOffset(13,2),
                    Rotation=v.angle,BackgroundColor3=palette.highlight,BorderSizePixel=0
                },arrow)
                corner(stroke,3)
            end

            local changeList=create("Frame",{
                Position=UDim2.fromOffset(0,64),Size=UDim2.new(1,-2,0,0),
                BackgroundTransparency=1,Visible=opened
            },row)
            local function updateLayout()
                local changeHeight = #changes * 85
                row.Size = UDim2.new(1,-10,0,opened and (76 + changeHeight) or 74)
                arrow.Rotation = opened and 90 or 0
                changeList.Visible=opened
                changeList.Size=UDim2.new(1,-2,0,changeHeight)
            end
            for n, patch in ipairs(changes) do
                local item=create("Frame",{
                    Position=UDim2.fromOffset(3,(n-1)*85),Size=UDim2.new(1,-8,0,79),
                    BackgroundColor3=palette.card,BorderSizePixel=0
                },changeList)
                corner(item,8)
                local label=txt(item,tostring(patch.version or "").."   "..tostring(patch.title or ""),
                    13,palette.highlight,22)
                label.Font=Enum.Font.GothamBold
                label.Position=UDim2.fromOffset(12,7)
                label.Size=UDim2.new(1,-24,0,22)
                local bodyText=(lang=="ru" and patch.bodyRu) or patch.body or ""
                local description=txt(item,tostring(bodyText),12,palette.text,45)
                description.Position=UDim2.fromOffset(12,29)
                description.Size=UDim2.new(1,-24,0,45)
                description.TextYAlignment=Enum.TextYAlignment.Top
            end
            updateLayout()
            connect(head.MouseButton1Click,function()
                opened = not opened
                global.__PaporotnicReleaseExpanded = global.__PaporotnicReleaseExpanded or {}
                global.__PaporotnicReleaseExpanded[groupId] = opened
                updateLayout()
            end)
        end
    end
    local buildLabel=txt(content,T("releaseBuild"),12,palette.highlight,25,
        Enum.TextXAlignment.Right)
    buildLabel.Position=UDim2.new(0,0,1,-27)
    buildLabel.Size=UDim2.new(1,-6,0,25)
end

local lastSettingsScrollY=0
local function renderSettings()
    local restoreScrollY=lastSettingsScrollY
    clearPage()
    local L=function(ru,en) return lang=="ru" and ru or en end
    local scroll=create("ScrollingFrame",{
        Name="ThemeEditorScroll",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=palette.highlight,
        ScrollingDirection=Enum.ScrollingDirection.Y,
        CanvasSize=UDim2.fromOffset(0,1755)
    },content)
    scroll.CanvasPosition=Vector2.new(0,restoreScrollY)
    connect(scroll:GetPropertyChangedSignal("CanvasPosition"),function()
        if scroll.Parent then lastSettingsScrollY=scroll.CanvasPosition.Y end
    end)
    task.defer(function()
        if alive and scroll.Parent and selectedTab=="settings" then
            scroll.CanvasPosition=Vector2.new(0,restoreScrollY)
        end
    end)
    local page=create("Frame",{
        Size=UDim2.new(1,-14,0,1744),BackgroundTransparency=1,BorderSizePixel=0
    },scroll)
    local heading=txt(page,T("settings"),22,palette.text,38)
    heading.Font=Enum.Font.GothamBold
    local languageButton=button(page,T("lang"),240,39,function()
        lang=lang=="ru" and "en" or "ru"
        savePreferences()
        if titleLabel then titleLabel.Text=T("title") end
        if footerLabel then footerLabel.Text=T("footer") end
        if switchKeyButton then switchKeyButton.Text=T("switchKey") end
        task.defer(function() if alive then render() end end)
    end,false)
    languageButton.Position=UDim2.fromOffset(0,48)

    local themeHeading=txt(page,T("themeHeading"),16,palette.text,27)
    themeHeading.Font=Enum.Font.GothamBold
    themeHeading.Position=UDim2.fromOffset(0,107)
    for index,name in ipairs(themeOrder) do
        local theme=themes[name]
        local selected=(name==themeName)
        local label=T("theme"..name:sub(1,1):upper()..name:sub(2))
        local tile=create("TextButton",{
            Position=UDim2.fromOffset((index-1)*204,141),Size=UDim2.fromOffset(190,74),
            BackgroundColor3=palette.panel,BorderSizePixel=0,Text="",AutoButtonColor=true
        },page)
        corner(tile,11)
        create("UIStroke",{Thickness=selected and 2 or 1,
            Color=selected and palette.highlight or palette.border,
            Transparency=selected and 0 or .35},tile)
        local swatch=create("Frame",{
            Position=UDim2.fromOffset(13,14),Size=UDim2.fromOffset(18,18),
            BackgroundColor3=theme.highlight,BorderSizePixel=0
        },tile)
        corner(swatch,5)
        local labelText=txt(tile,label,13,palette.text,24)
        labelText.Font=Enum.Font.GothamBold
        labelText.Position=UDim2.fromOffset(40,11)
        labelText.Size=UDim2.new(1,-49,0,26)
        local selection=txt(tile,selected and T("themeActive") or "",11,palette.highlight,20)
        selection.Position=UDim2.fromOffset(13,44)
        selection.Size=UDim2.new(1,-25,0,20)
        connect(tile.MouseButton1Click,function() setTheme(name) end)
    end
    local hint=txt(page,T("themeHint"),12,palette.muted,26)
    hint.Position=UDim2.fromOffset(0,219)
    hint.TextYAlignment=Enum.TextYAlignment.Center

    local accentTitle=txt(page,L("ЦВЕТ АКЦЕНТА", "ACCENT COLOR"),16,palette.text,26)
    accentTitle.Font=Enum.Font.GothamBold
    accentTitle.Position=UDim2.fromOffset(0,257)
    local accentInfo=txt(page,L("Выбери цвет или введи HEX; фон и акцент настраиваются отдельно.",
        "Pick a swatch or enter HEX; the theme and accent are independent."),12,palette.muted,22)
    accentInfo.Position=UDim2.fromOffset(0,281)
    for i,swatch in ipairs(accentSwatches) do
        local hex,name=swatch[1],swatch[2]
        local _,color=parseAccentHex(hex)
        local selected=customAccentHex==hex
        local b=create("TextButton",{
            Position=UDim2.fromOffset((i-1)*57,310),Size=UDim2.fromOffset(47,38),
            BackgroundColor3=color,Text="",BorderSizePixel=0,AutoButtonColor=true
        },page)
        corner(b,9)
        create("UIStroke",{Thickness=selected and 2.5 or 1,
            Color=selected and palette.text or palette.border,
            Transparency=selected and 0 or .3},b)
        connect(b.MouseButton1Click,function() setCustomAccent(hex) end)
    end
    local accentLabel=txt(page,L("Свой цвет", "Custom HEX"),12,palette.muted,24)
    accentLabel.Position=UDim2.fromOffset(0,364)
    local hexBox=create("TextBox",{
        Position=UDim2.fromOffset(112,363),Size=UDim2.fromOffset(160,32),
        BackgroundColor3=palette.card,TextColor3=palette.text,
        PlaceholderText="#65F42B",PlaceholderColor3=palette.muted,
        Text=customAccentHex or "",BorderSizePixel=0,
        Font=Enum.Font.Code,TextSize=14,ClearTextOnFocus=false
    },page)
    corner(hexBox,7)
    local applyButton=button(page,L("ПРИМЕНИТЬ", "APPLY"),113,32,function()
        local ok=setCustomAccent(hexBox.Text)
        if not ok then
            info(L("Введите яркий HEX-цвет: #RRGGBB.", "Enter a bright HEX color: #RRGGBB."),true)
        else
            info(L("Цвет акцента изменён.", "Accent color updated."))
        end
    end,true)
    applyButton.Position=UDim2.fromOffset(283,363)
    local resetButton=button(page,L("СБРОСИТЬ ЦВЕТ", "RESET ACCENT"),162,32,function()
        resetCustomAccent()
        info(L("Вернули стандартный цвет выбранной темы.", "Restored this theme's default accent."))
    end,false)
    resetButton.Position=UDim2.fromOffset(408,363)
    local fileWarning=txt(page,L("Настройки сохраняются между запусками, если исполнитель поддерживает запись файлов.",
        "Preferences persist when the executor supports file access."),11,palette.muted,25)
    fileWarning.Position=UDim2.fromOffset(0,402)

    -- Independent color controls for two structural UI regions. These are
    -- surfaces, not accents: swatches and HEX are deliberately dark.
    local sectionTitle=txt(page,L("ЦВЕТ ПАНЕЛЕЙ", "PANEL COLORS"),16,palette.text,27)
    sectionTitle.Font=Enum.Font.GothamBold
    sectionTitle.Position=UDim2.fromOffset(0,436)
    local sectionHint=txt(page,L("Верхняя панель и боковина настраиваются отдельно от темы и акцента.",
        "Top bar and sidebar colors are independent of theme and accent."),12,palette.muted,25)
    sectionHint.Position=UDim2.fromOffset(0,462)
    local function drawPanelControl(section,y,ru,en)
        local activeHex=getSurfaceHex(section)
        local optionBorders={}
        local heading=txt(page,L(ru,en),13,palette.text,25)
        heading.Font=Enum.Font.GothamBold
        heading.Position=UDim2.fromOffset(0,y)
        for i,swatch in ipairs(surfaceSwatches) do
            local hex,name=swatch[1],swatch[2]
            local _,swatchColor=parseSurfaceHex(hex)
            local choice=create("TextButton",{
                Name="PanelColor_"..section.."_"..name,
                Position=UDim2.fromOffset((i-1)*57,y+30),Size=UDim2.fromOffset(46,34),
                BackgroundColor3=swatchColor,BorderSizePixel=0,Text="",AutoButtonColor=true
            },page)
            corner(choice,8)
            local outline=create("UIStroke",{Thickness=hex==activeHex and 2.5 or 1,
                Color=hex==activeHex and palette.highlight or palette.border,
                Transparency=hex==activeHex and 0 or .25},choice)
            table.insert(optionBorders,{hex=hex,stroke=outline})
            connect(choice.MouseButton1Click,function()
                if setSurfaceColor(section,hex) then
                    activeHex=hex
                    for _,option in ipairs(optionBorders) do
                        local selected=option.hex==activeHex
                        option.stroke.Thickness=selected and 2.5 or 1
                        option.stroke.Color=selected and palette.highlight or palette.border
                        option.stroke.Transparency=selected and 0 or .25
                    end
                    local field=page:FindFirstChild("PanelHex_"..section)
                    if field and field:IsA("TextBox") then field.Text=activeHex end
                end
            end)
        end
        local customLabel=txt(page,"HEX",12,palette.muted,25)
        customLabel.Position=UDim2.fromOffset(0,y+76)
        local box=create("TextBox",{
            Name="PanelHex_"..section,
            Position=UDim2.fromOffset(46,y+76),Size=UDim2.fromOffset(158,32),
            BackgroundColor3=palette.card,TextColor3=palette.text,
            PlaceholderText="#102333",PlaceholderColor3=palette.muted,
            Text=activeHex or "",BorderSizePixel=0,
            Font=Enum.Font.Code,TextSize=14,ClearTextOnFocus=false
        },page)
        corner(box,7)
        local function refreshControl()
            activeHex=getSurfaceHex(section)
            box.Text=activeHex or ""
            for _,option in ipairs(optionBorders) do
                local selected=option.hex==activeHex
                option.stroke.Thickness=selected and 2.5 or 1
                option.stroke.Color=selected and palette.highlight or palette.border
                option.stroke.Transparency=selected and 0 or .25
            end
        end
        local apply=button(page,L("ПРИМЕНИТЬ", "APPLY"),116,32,function()
            if not setSurfaceColor(section,box.Text) then
                info(L("Нужен тёмный HEX-цвет (#RRGGBB), чтобы текст читался.",
                    "Use a dark HEX color (#RRGGBB) to keep labels readable."),true)
            else
                refreshControl()
                info(L("Цвет панели изменён.","Panel color updated."))
            end
        end,true)
        apply.Position=UDim2.fromOffset(216,y+76)
        local reset=button(page,L("КАК В ТЕМЕ", "USE THEME"),146,32,function()
            resetSurfaceColor(section)
            refreshControl()
            info(L("Панель снова следует выбранной теме.","Panel now follows the selected theme."))
        end,false)
        reset.Position=UDim2.fromOffset(346,y+76)
    end
    drawPanelControl("header",496,"ВЕРХНЯЯ ПАНЕЛЬ","TOP BAR")
    drawPanelControl("sidebar",638,"БОКОВАЯ ПАНЕЛЬ","SIDEBAR")
    drawPanelControl("badges",780,"ВЕРХНИЕ ПЛАШКИ","HEADER BADGES")
    drawPanelControl("actions",922,"АККАУНТ И КНОПКИ","PROFILE & WINDOW BUTTONS")
    local colorTip=txt(page,L("Выбери тёмный HEX для плашек/кнопок; 'КАК В ТЕМЕ' восстанавливает автоматический цвет.",
        "Dark HEX overrides are optional; USE THEME restores automatic theme colors."),11,palette.muted,28)
    colorTip.Position=UDim2.fromOffset(0,1045)

    -- Translucency applies only to the left Sidebar surface; Top Bar remains solid.
    local opacityHeading=txt(page,L("ПРОЗРАЧНОСТЬ БОКОВОЙ ПАНЕЛИ","SIDEBAR OPACITY"),14,palette.text,24)
    opacityHeading.Font=Enum.Font.GothamBold
    opacityHeading.Position=UDim2.fromOffset(0,1073)
    local opacityOptions={0,0.2,0.4,0.6,0.75}
    local opacityChoices={}
    local function refreshOpacityColors()
        for _,entry in ipairs(opacityChoices) do
            local selected=math.abs(sidebarOpacity-entry.value)<0.001
            entry.button.BackgroundColor3=selected and palette.highlight or palette.card
            entry.button.TextColor3=selected and palette.background or palette.text
        end
    end
    for i,value in ipairs(opacityOptions) do
        local label=value==0 and L("НЕПРОЗР.","SOLID") or tostring(math.floor(value*100+0.5)).."%"
        local choice=button(page,label,88,34,function()
            if setSidebarOpacity(value) then
                refreshOpacityColors() -- no page rebuild; scroll position stays put
            end
        end,false)
        choice.Name="SidebarOpacity_"..tostring(i)
        choice.Position=UDim2.fromOffset((i-1)*94,1104)
        table.insert(opacityChoices,{value=value,button=choice})
    end
    refreshOpacityColors()
    local opacityHint=txt(page,L("0% — сплошной фон, 75% — полупрозрачный. Не влияет на кнопки.",
        "0% is solid, 75% lets the wallpaper through; controls stay opaque."),11,palette.muted,31)
    opacityHint.Position=UDim2.fromOffset(0,1145)

    -- Avatar backplate belongs to one ImageLabel, NOT the global palette.
    -- These controls update it directly and preserve Settings scroll.
    local avatarHeading=txt(page,L("ФОН АВАТАРКИ", "AVATAR BACKPLATE"),14,palette.text,24)
    avatarHeading.Font=Enum.Font.GothamBold
    avatarHeading.Position=UDim2.fromOffset(0,1187)
    local avatarChoices={}
    local function refreshAvatarChoices()
        for _,entry in ipairs(avatarChoices) do
            local selected=avatarBackplateMode==entry.mode
            entry.button.BackgroundColor3=selected and palette.highlight or palette.card
            entry.button.TextColor3=selected and palette.background or palette.text
        end
    end
    for i,mode in ipairs({"white", "theme"}) do
        local label=mode=="white" and L("БЕЛЫЙ", "WHITE") or L("ЦВЕТ ТЕМЫ", "THEME")
        local choice=button(page,label,136,35,function()
            if setAvatarBackplate(mode) then refreshAvatarChoices() end
        end,false)
        choice.Name="AvatarBackplate_"..mode
        choice.Position=UDim2.fromOffset((i-1)*147,1218)
        table.insert(avatarChoices,{mode=mode,button=choice})
    end
    refreshAvatarChoices()
    local avatarNote=txt(page,L("Белый фон по умолчанию; цвет темы использует фон карточки.",
        "White by default; Theme uses the current card background color."),11,palette.muted,29)
    avatarNote.Position=UDim2.fromOffset(0,1258)

    local foliageToggle=button(page,showFoliage and L("ЛИСТВА: ВКЛ", "FOLIAGE: ON")
        or L("ЛИСТВА: ВЫКЛ", "FOLIAGE: OFF"),206,34,function()
        setFoliageVisible(not showFoliage)
        if alive then render() end
    end,showFoliage)
    foliageToggle.Position=UDim2.fromOffset(0,1312)
    local foliageInfo=txt(page,L("Декоративные папоротники по краям. Логотип останется.",
        "Decorative corner ferns; the logo stays visible."),12,palette.muted,32)
    foliageInfo.Position=UDim2.fromOffset(222,1312)
    foliageInfo.Size=UDim2.new(1,-230,0,32)

    local rememberHeading=txt(page,T("rememberTitle"),16,palette.text,28)
    rememberHeading.Font=Enum.Font.GothamBold
    rememberHeading.Position=UDim2.fromOffset(0,1370)
    local rememberToggle=button(page,rememberMe and T("rememberOn") or T("rememberOff"),246,38,function()
        if not supportsSessionFiles then info(T("rememberUnavailable"),true);return end
        if rememberMe then
            rememberMe=false
            local cleared=clearSessionKey()
            local prefsSaved=savePreferences()
            if approvedKeyKind=="temporary" and type(approvedKey)=="string" then
                saveRecentTemporaryKey(approvedKey)
            else clearRecentTemporaryKey() end
            info(cleared and prefsSaved and T("rememberDisabled") or T("rememberDeleteError"),
                not (cleared and prefsSaved))
        else
            if not authenticated or type(approvedKey)~="string" then return end
            rememberMe=true
            local stored=saveSessionKey(approvedKey)
            local prefsSaved=stored and savePreferences()
            if not stored or not prefsSaved then
                rememberMe=false;clearSessionKey();savePreferences()
                info(T("rememberSaveError"),true)
            else
                clearRecentTemporaryKey()
                info(T("rememberEnabled"))
            end
        end
        if alive then render() end
    end,rememberMe)
    rememberToggle.Position=UDim2.fromOffset(0,1405)
    if not supportsSessionFiles then
        rememberToggle.Active=false
        rememberToggle.AutoButtonColor=false
    end
    local rememberDesc=txt(page,T("rememberHint"),12,palette.muted,34)
    rememberDesc.Position=UDim2.fromOffset(261,1407)
    rememberDesc.Size=UDim2.new(1,-270,0,34)
    local rememberWarning=txt(page,T("rememberWarning"),11,palette.alert,32)
    rememberWarning.Position=UDim2.fromOffset(0,1449)
    rememberWarning.Size=UDim2.new(1,-15,0,32)
    local recentHint=txt(page,T("recentWarning"),11,palette.alert,34)
    recentHint.Position=UDim2.fromOffset(0,1478)
    recentHint.Size=UDim2.new(1,-15,0,34)
    recentHint.TextWrapped=true
    local hideHint=txt(page,T("hide"),13,palette.muted,28)
    hideHint.Position=UDim2.fromOffset(0,1524)
    local exit=button(page,T("exit"),260,39,function()
        if global.__PaporotnicLauncherStop then global.__PaporotnicLauncherStop() end
    end,false)
    exit.Position=UDim2.fromOffset(0,1555)
    local note=txt(page,T("note"),12,palette.muted,36)
    note.Position=UDim2.fromOffset(0,1597)
    note.Size=UDim2.new(1,-15,0,32)
end

function render()
    if not alive or not content then return end
    buildingPage=true
    local good,why=xpcall(function()
    -- Repaint navigation selection and language on every page change.
    for _,entry in ipairs(sidebarButtons) do
        local nav=entry.button
        if nav and nav.Parent then
            local selected=entry.page==selectedTab and
                (entry.page~="games" or entry.category==scriptCategory)
            nav.BackgroundColor3=selected and palette.highlight or palette.card
            nav.TextColor3=selected and palette.background or palette.text
            nav.Text=entry.prefix..T(entry.labelKey)
        end
    end
    if sidebarAccessText and sidebarAccessText.Parent then
        sidebarAccessText.Text=authenticated and
            ((approvedKeyKind=="temporary" and T("dashboardTemporary") or T("dashboardLifetime")).."  •  "..T("dashboardVerified")) or "—"
    end
    if rightRail then
        rightRail.Visible=(selectedTab=="home")
        if selectedTab=="home" then
            content.Size=UDim2.new(1,-573,1,-116)
            renderRightRail()
        else
            content.Size=UDim2.new(1,-266,1,-116)
        end
    end
    if premiumHeaderType and premiumHeaderType.Parent then
        local lifetime=approvedKeyKind=="lifetime"
        premiumHeaderType.Text=lifetime and "👑 LIFETIME" or T("dashboardTemporary")
        premiumHeaderType.TextColor3=lifetime and Color3.fromRGB(255,207,82)
            or Color3.fromRGB(218,221,229)
        premiumHeaderType.Font=Enum.Font.GothamBold
        premiumHeaderType.TextSize=12
    end
    if selectedTab=="games" then renderGames()
    elseif selectedTab=="releases" then renderReleases()
    elseif selectedTab=="settings" then renderSettings()
    else renderHome() end
    end,debug.traceback)
    buildingPage=false
    if not good then warn("[Paporotnic Launcher] "..tostring(why))end
end

screen=create("ScreenGui",{Name="PaporotnicUniversalLauncher",ResetOnSpawn=false,
    IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=1000},playerGui)
-- Responsive premium desktop layout. The screenshot uses a 1.77 aspect ratio;
-- UIScale keeps it visible on 1366x768 and downscales on smaller viewports.
root=create("CanvasGroup",{
    Name="LayeredDashboardWindow",AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1332,754),
    Active=true,Visible=false,BackgroundColor3=palette.background,
    BorderSizePixel=0,ClipsDescendants=true,GroupTransparency=1},screen)
corner(root,15)
local rootStroke=create("UIStroke",{Thickness=1,Color=palette.highlight,Transparency=1,Enabled=false},root)
themeBindings[rootStroke]={Color="highlight"}
premiumScale=create("UIScale",{Scale=1},root)
local windowMoved=false
local dragging,dragStart,startCenter=false,nil,nil
local cameraViewportConnection
local function positionWindow(x,y)
    local camera=workspace.CurrentCamera;local vp=camera and camera.ViewportSize or Vector2.new(1600,900)
    local cx,cy=Runtime.window(x,y,vp.X,vp.Y,premiumScale.Scale)
    root.Position=UDim2.fromOffset(cx,cy)
end
local function fitPremiumWindow()
    local camera=workspace.CurrentCamera;local vp=camera and camera.ViewportSize or Vector2.new(1600,900)
    premiumScale.Scale=math.clamp(math.min((vp.X-28)/1332,(vp.Y-30)/754),0.48,1)
    dragging=false
    local p=root.Position
    positionWindow(windowMoved and (p.X.Scale*vp.X+p.X.Offset)or vp.X/2,windowMoved and (p.Y.Scale*vp.Y+p.Y.Offset)or vp.Y/2)
end
local function bindCamera()
    if cameraViewportConnection then cameraViewportConnection:Disconnect();cameraViewportConnection=nil end
    local camera=workspace.CurrentCamera
    if camera then cameraViewportConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitPremiumWindow)end
    fitPremiumWindow()
end
bindCamera()
connect(workspace:GetPropertyChangedSignal("CurrentCamera"),bindCamera)

-- First visual layer: true graphic wallpaper. All controls are separate GUI elements.
dashboardWallpaper=create("ImageLabel",{
    Name="LayeredForestBackground",Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,1),
    Visible=showFoliage,BackgroundTransparency=1,BorderSizePixel=0,Image="",ImageTransparency=.69,
    ScaleType=Enum.ScaleType.Crop
},root)
attachLayer(dashboardWallpaper,"wallpaper")

local top=create("Frame",{Size=UDim2.new(1,0,0,77),Active=true,
    BackgroundColor3=palette.headerSurface,BorderSizePixel=0},root)
-- Explicit binding avoids ambiguous matching when panel color equals background.
themeBindings[top]={BackgroundColor3="headerSurface"}
surfaceFrames.header=top
-- Divider tracks the Top Bar surface even if its HEX override changes.
local headerDivider=create("Frame",{Position=UDim2.fromOffset(0,75),Size=UDim2.new(1,0,0,2),
    BackgroundColor3=palette.headerDividerColor,BackgroundTransparency=0.20,BorderSizePixel=0},top)
themeBindings[headerDivider]={BackgroundColor3="headerDividerColor"}
-- Actual fern icon, manually extracted from the visual reference (not a faux P).
local brandMark=create("Frame",{
    Name="BrandMark",Position=UDim2.fromOffset(21,13),
    Size=UDim2.fromOffset(48,48),BackgroundColor3=palette.background,
    BackgroundTransparency=1,BorderSizePixel=0
},top)
local brandFern=create("ImageLabel",{
    Name="RealFernLogo",Position=UDim2.fromOffset(0,0),Size=UDim2.fromScale(1,1),
    BackgroundTransparency=1,BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Fit
},brandMark)
attachLayer(brandFern,"fernLogo")
titleLabel=txt(top,"Paporotnic Hub",24,palette.text,37)
titleLabel.Font=Enum.Font.GothamBold
titleLabel.Position=UDim2.fromOffset(77,10)
titleLabel.Size=UDim2.fromOffset(244,38)
local subtitle=txt(top,"ROBLOX SCRIPT PLATFORM",10,palette.muted,20)
subtitle.Position=UDim2.fromOffset(79,47)
subtitle.Size=UDim2.fromOffset(239,19)
local accentLine=create("Frame",{Position=UDim2.fromOffset(0,75),
    Size=UDim2.fromOffset(238,2),BackgroundColor3=palette.headerDividerColor,BorderSizePixel=0},top)
themeBindings[accentLine]={BackgroundColor3="headerDividerColor"}
create("UIGradient",{Rotation=0,Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,0.8)
})},accentLine)

local function headerChip(textValue,x,w)
    local chip=create("Frame",{Position=UDim2.fromOffset(x,20),Size=UDim2.fromOffset(w,36),
        BackgroundColor3=palette.headerBadges,BorderSizePixel=0},top)
    corner(chip,19)
    themeBindings[chip]={BackgroundColor3="headerBadges"}
    table.insert(chromeRefs.headerBadges,chip)
    local chipEdge=create("UIStroke",{Color=palette.highlight,Thickness=1,Transparency=0.86},chip)
    themeBindings[chipEdge]={Color="highlight"}
    local t=txt(chip,textValue,11,palette.text,36,Enum.TextXAlignment.Center)
    t.Font=Enum.Font.GothamBold
    return chip,t
end
local stateChip,stateText=headerChip("●  ACCESS VERIFIED",326,170)
local apiChip,apiText=headerChip("KEY SYSTEM",510,139)
local buildChip,buildText=headerChip("HUB  v"..VERSION,663,150)

local profile=create("Frame",{Position=UDim2.new(1,-333,0,9),Size=UDim2.fromOffset(189,58),
    BackgroundColor3=palette.headerActions,BorderSizePixel=0},top)
corner(profile,25)
themeBindings[profile]={BackgroundColor3="headerActions"}
table.insert(chromeRefs.headerActions,profile)
local avatar=create("ImageLabel",{Position=UDim2.fromOffset(8,6),Size=UDim2.fromOffset(46,46),
    Image="rbxthumb://type=AvatarHeadShot&id="..tostring(localPlayer.UserId).."&w=150&h=150",
    BackgroundColor3=avatarBackplateColor(),BorderSizePixel=0},profile)
-- No themeBindings entry: the dedicated updater owns this one background.
avatarImage=avatar
themeBindings[avatar]=nil
updateAvatarBackplate()
corner(avatar,23)
local avatarOutline=create("UIStroke",{Color=palette.highlight,Thickness=1.8,Transparency=0.30},avatar)
themeBindings[avatarOutline]={Color="highlight"}
premiumHeaderName=txt(profile,localPlayer.DisplayName,12,palette.text,21)
premiumHeaderName.Font=Enum.Font.GothamBold
premiumHeaderName.Position=UDim2.fromOffset(61,8)
premiumHeaderName.Size=UDim2.fromOffset(121,20)
premiumHeaderName.TextTruncate=Enum.TextTruncate.AtEnd
premiumHeaderType=txt(profile,"LICENSE VERIFIED",10,palette.highlight,20)
premiumHeaderType.Position=UDim2.fromOffset(62,29)
premiumHeaderType.Size=UDim2.fromOffset(121,19)
local topSettings=button(top,"⚙",36,36,function() navigateTo("settings") end,false)
topSettings.Position=UDim2.new(1,-133,0,19)
topSettings.TextSize=19
themeBindings[topSettings]={BackgroundColor3="headerActions",TextColor3="text"}
table.insert(chromeRefs.headerActions,topSettings)
local collapse=button(top,"—",36,36,function() screen.Enabled=not screen.Enabled end,false)
collapse.Position=UDim2.new(1,-90,0,19)
themeBindings[collapse]={BackgroundColor3="headerActions",TextColor3="text"}
table.insert(chromeRefs.headerActions,collapse)
local close=button(top,"×",36,36,function()
    if type(global.__PaporotnicLauncherStop)=="function" then global.__PaporotnicLauncherStop() end
end,false)
close.Position=UDim2.new(1,-47,0,19)
close.TextSize=24
themeBindings[close]={BackgroundColor3="headerActions",TextColor3="text"}
table.insert(chromeRefs.headerActions,close)

local sidebar=create("Frame",{
    Name="DashboardSidebar",Position=UDim2.fromOffset(0,77),
    Size=UDim2.new(0,224,1,-77),BackgroundColor3=palette.sidebarSurface,
    BackgroundTransparency=sidebarOpacity,BorderSizePixel=0},root)
themeBindings[sidebar]={BackgroundColor3="sidebarSurface"}
surfaceFrames.sidebar=sidebar
local sidebarDivider=create("Frame",{Position=UDim2.new(1,-1,0,0),Size=UDim2.new(0,1,1,0),
    BackgroundColor3=palette.sidebarDividerColor,BackgroundTransparency=0.12,BorderSizePixel=0},sidebar)
themeBindings[sidebarDivider]={BackgroundColor3="sidebarDividerColor"}
sidebar.ClipsDescendants=true
cornerFerns=create("ImageLabel",{
    Name="LayeredFernCornerDecor",Position=UDim2.fromOffset(0,-77),
    Size=UDim2.fromOffset(1332,750),Visible=showFoliage,BackgroundTransparency=1,
    BorderSizePixel=0,Image="",ImageTransparency=.06,
    ScaleType=Enum.ScaleType.Stretch
},sidebar)
attachLayer(cornerFerns,"fernCorners")
local sideAccent=create("Frame",{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(4,332),
    BorderSizePixel=0,BackgroundColor3=palette.sidebarDividerColor,BackgroundTransparency=0.88},sidebar)
themeBindings[sideAccent]={BackgroundColor3="sidebarDividerColor"}
create("UIGradient",{Rotation=90,Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(1,1)
})},sideAccent)
local navOptions={
    {"home",nil,"  ","home"},
    {"games","games","  ","dashboardShortGames"},
    {"games","universal","  ","scriptsUniversal"},
    {"releases",nil,"  ","releases"},
    {"settings",nil,"  ","settings"}
}
for i,row in ipairs(navOptions) do
    local page,category,icon,labelKey=row[1],row[2],row[3],row[4]
    local positions={22,80,138,196,254}
    local nav=button(sidebar,icon..T(labelKey),197,i==1 and 48 or 42,function()
        navigateTo(page,category)
    end,false)
    nav.Name="Sidebar_"..(category or page)
    nav.TextSize=13
    nav.Position=UDim2.fromOffset(13,positions[i])
    nav.TextXAlignment=Enum.TextXAlignment.Left
    create("UIPadding",{PaddingLeft=UDim.new(0,14)},nav)
    corner(nav,9)
    table.insert(sidebarButtons,{button=nav,page=page,category=category,prefix=icon,labelKey=labelKey})
end
local separator=create("Frame",{Position=UDim2.fromOffset(14,315),Size=UDim2.fromOffset(194,1),
    BackgroundColor3=palette.sidebarDividerColor,BackgroundTransparency=0.16,BorderSizePixel=0},sidebar)
themeBindings[separator]={BackgroundColor3="sidebarDividerColor"}

-- No duplicated "YOUR ACCESS" summary here: the top profile and right-hand
-- Access Status already show the license, leaving the sidebar for actions.
local accessSection=create("Frame",{
    Name="SidebarQuickActions",Position=UDim2.new(0,12,1,-128),
    Size=UDim2.new(1,-25,0,111),BackgroundTransparency=1,BorderSizePixel=0
},sidebar)
-- Container is fully transparent: ONLY the two buttons are visible, with no
-- violet panel/stroke/padding rectangle behind them.
local sideSwitch=button(accessSection,T("switchKey"),170,40,function()
    if type(returnToAuthGate)=="function" then returnToAuthGate() end
end,true)
sideSwitch.Name="SidebarSwitchKey"
quickActionRefs.switch=sideSwitch
themeBindings[sideSwitch]={BackgroundColor3="highlight",TextColor3="background"}
sideSwitch.Position=UDim2.fromOffset(13,11)
sideSwitch.TextSize=13
corner(sideSwitch,9)
local sideHide=button(accessSection,"F7  ·  HIDE",170,39,function() screen.Enabled=false end,false)
sideHide.Name="SidebarHide"
quickActionRefs.hide=sideHide
themeBindings[sideHide]={BackgroundColor3="card",TextColor3="text"}
sideHide.Position=UDim2.fromOffset(13,61)
sideHide.TextSize=14
sideHide.Font=Enum.Font.GothamBold
sideHide.BackgroundTransparency=0.20
corner(sideHide,9)

content=create("Frame",{
    Name="PageContent",Position=UDim2.fromOffset(239,93),
    Size=UDim2.new(1,-573,1,-116),BackgroundTransparency=1
},root)
rightRail=create("Frame",{
    Name="DashboardRightRail",Position=UDim2.new(1,-313,0,93),
    Size=UDim2.fromOffset(296,637),BackgroundTransparency=1
},root)
local function rrLabel(parent,val,size,color,x,y,w,h,bold)
    local t=txt(parent,val,size,color or palette.text,h)
    t.Position=UDim2.fromOffset(x,y)
    t.Size=UDim2.fromOffset(w,h)
    t.TextWrapped=true
    if bold then t.Font=Enum.Font.GothamBold end
    return t
end
local function rrPanel(y,height)
    local p=create("Frame",{Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(295,height),
        BackgroundColor3=palette.panel,BorderSizePixel=0},rightRail)
    corner(p,13)
    create("UIStroke",{Color=palette.border,Transparency=0.62,Thickness=1},p)
    return p
end
renderRightRail=function()
    if not rightRail or not rightRail.Parent then return end
    for _,child in ipairs(rightRail:GetChildren()) do child:Destroy() end
    local L=function(ru,en) return lang=="ru" and ru or en end
    local access=rrPanel(0,184)
    rrLabel(access,L("Доступ","Access Status"),16,palette.text,13,10,180,29,true)
    local active=create("Frame",{Position=UDim2.fromOffset(215,14),Size=UDim2.fromOffset(66,22),
        BackgroundColor3=palette.highlight,BackgroundTransparency=0.83,BorderSizePixel=0},access)
    corner(active,12)
    create("UIStroke",{Color=palette.highlight,Thickness=1,Transparency=0.21},active)
    rrLabel(active,"ACTIVE",10,palette.highlight,7,2,42,18,true)
    do
        local glow = create("Frame",{Name="ActiveStatusGlow",Position=UDim2.fromOffset(49,5),
            Size=UDim2.fromOffset(12,12),BackgroundColor3=Color3.fromRGB(85,255,56),
            BackgroundTransparency=0.88,BorderSizePixel=0},active)
        corner(glow,6)
        local inner = create("Frame",{Name="ActiveStatusHalo",Position=UDim2.fromOffset(51,7),
            Size=UDim2.fromOffset(8,8),BackgroundColor3=Color3.fromRGB(85,255,56),
            BackgroundTransparency=0.65,BorderSizePixel=0},active)
        corner(inner,4)
        local dot = create("Frame",{Name="ActiveStatusDot",Position=UDim2.fromOffset(52,8),
            Size=UDim2.fromOffset(6,6),BackgroundColor3=Color3.fromRGB(85,255,56),
            BackgroundTransparency=0,BorderSizePixel=0},active)
        corner(dot,3)
    end
    local timeText= approvedKeyKind=="temporary" and
        (type(approvedSecondsLeft)=="number" and
            (tostring(math.max(1,math.ceil(approvedSecondsLeft/3600))).."h "..L("осталось","left")) or L("Ограничен","Limited")) or L("Никогда","Never")
    local rows={
        {L("Тип лицензии","License Type"),approvedKeyKind=="temporary" and L("Временный","Temporary") or "👑 Lifetime"},
        {L("Срок","Expires"),timeText},
        {"HWID",(type(gethwid)=="function" or type(global.gethwid)=="function") and L("Доступен","Available") or L("Нет API","Not available")},
        {L("Проверка","Verification"),"VERIFIED"},
    }
    for i,r in ipairs(rows) do
        local y=47+(i-1)*30
        rrLabel(access,r[1],11,palette.muted,16,y,150,22,false)
        local labelColor=palette.highlight
        if i==1 then
            labelColor=approvedKeyKind=="temporary" and Color3.fromRGB(218,221,229)
                or Color3.fromRGB(255,207,82)
        end
        local v=rrLabel(access,r[2],i==1 and 13 or 11,labelColor,161,y,120,22,true)
        v.TextXAlignment=Enum.TextXAlignment.Right
        if i==1 then v.Font=Enum.Font.GothamBold end
        if i~=4 then
            create("Frame",{Position=UDim2.fromOffset(14,y+27),Size=UDim2.fromOffset(267,1),
                BackgroundColor3=palette.border,BackgroundTransparency=0.55,BorderSizePixel=0},access)
        end
    end
    local server=rrPanel(197,126)
    rrLabel(server,"▤  "..L("Статус систем","System Status"),15,palette.text,13,10,254,27,true)
    local srv={
        {L("Проверка ключа","Key verification"),"PASSED"},
        {L("Каталог модулей","Module catalog"),catalogOk and L("ЗАГРУЖЕН","LOADED") or "OFFLINE"},
        {L("Мониторинг 24/7","Live uptime"),L("НЕТ ДАННЫХ","NOT TRACKED")}
    }
    for i,r in ipairs(srv) do
        rrLabel(server,"●",11,i==3 and palette.muted or palette.highlight,14,38+(i-1)*26,13,21,true)
        rrLabel(server,r[1],10,palette.muted,30,38+(i-1)*26,148,21,false)
        local v=rrLabel(server,r[2],10,i==3 and palette.muted or (r[2]=="OFFLINE" and palette.alert or palette.highlight),174,38+(i-1)*26,105,21,true)
        v.TextXAlignment=Enum.TextXAlignment.Right
    end
    local announces=rrPanel(337,134)
    rrLabel(announces,"◈  "..L("Объявления","Announcements"),15,palette.text,13,9,270,28,true)
    local note=create("Frame",{Position=UDim2.fromOffset(10,40),Size=UDim2.fromOffset(274,83),
        BackgroundColor3=palette.card,BorderSizePixel=0},announces)
    corner(note,9)
    rrLabel(note,L("Добро пожаловать!","Welcome to Paporotnic"),12,palette.text,10,8,249,23,true)
    local message=tostring(catalog.announcement or L("Больше игр скоро.","More modules coming soon."))
    local announcetext=rrLabel(note,message,10,palette.muted,11,30,253,49,false)
    announcetext.TextYAlignment=Enum.TextYAlignment.Top
    announcetext.TextTruncate=Enum.TextTruncate.AtEnd
    local updates=rrPanel(485,150)
    rrLabel(updates,L("Обновления","Latest Updates"),15,palette.text,13,8,250,28,true)
    local recent={
        {"v"..VERSION,L("Загрузка фирменных картинок","Original artwork loading")},
        {"v0.2.39",L("Индикатор активности","Active Status Indicator")},
        {"v0.2.38",L("Положение баннера","Banner Position Fix")},
        {"v0.2.37",L("Фирменный баннер","Signature Artwork")},
    }
    for i,r in ipairs(recent) do
        local y=40+(i-1)*26
        local bg=create("Frame",{Position=UDim2.fromOffset(10,y),Size=UDim2.fromOffset(275,22),
            BorderSizePixel=0,BackgroundColor3=i==1 and palette.card or palette.panel},updates)
        if i==1 then corner(bg,6) end
        rrLabel(bg,r[1],10,i==1 and palette.highlight or palette.muted,7,0,64,21,true)
        rrLabel(bg,r[2],10,palette.text,81,0,181,21,false)
    end
end

-- Existing status is preserved, now as a subtle bottom overlay (not a fake monitor).
statusLabel=txt(root,"",11,palette.highlight,23)
statusLabel.Position=UDim2.new(0,239,1,-26)
statusLabel.Size=UDim2.new(1,-572,0,22)
statusLabel.TextXAlignment=Enum.TextXAlignment.Center
footerLabel=txt(root,"",9,palette.muted,18)
footerLabel.Position=UDim2.new(1,-315,1,-20)
footerLabel.Size=UDim2.new(0,295,0,18)
footerLabel.TextXAlignment=Enum.TextXAlignment.Center

local dragHandle=create("TextButton",{Name="WindowDragHandle",Size=UDim2.new(1,-345,1,0),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=10},top)
connect(dragHandle.InputBegan,function(input)
    if not alive or not screen.Enabled or uiPhase~="MAIN"or UIS:GetFocusedTextBox()then return end
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        dragging=input;dragStart=input.Position
        local camera=workspace.CurrentCamera;local vp=camera and camera.ViewportSize or Vector2.new(1600,900)
        startCenter=Vector2.new(root.Position.X.Scale*vp.X+root.Position.X.Offset,root.Position.Y.Scale*vp.Y+root.Position.Y.Offset)
    end
end)
connect(UIS.InputChanged,function(input)
    if not dragging then return end
    if not screen.Enabled or not alive then dragging=false;return end
    local touch=dragging.UserInputType==Enum.UserInputType.Touch
    if touch and input~=dragging or not touch and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    windowMoved=true;local delta=input.Position-dragStart
    positionWindow(startCenter.X+delta.X,startCenter.Y+delta.Y)
end)
connect(UIS.InputEnded,function(input)
    if dragging and (input==dragging or dragging.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)then dragging=false end
end)
connect(UIS.WindowFocusReleased,function()dragging=false end)
connect(screen:GetPropertyChangedSignal("Enabled"),function()if not screen.Enabled then dragging=false end end)

connect(UIS.InputBegan,function(input,processed)
    if processed or UIS:GetFocusedTextBox() then return end
    if input.KeyCode==Enum.KeyCode.F7 then screen.Enabled=not screen.Enabled end
end)

local introBlur = nil
local diagnostics
local catalogEpoch=0
local function stop()
    if not alive then return end
    catalogEpoch+=1
    alive=false;verificationSerial+=1;verifyingKey=false;dragging=false
    if cameraViewportConnection then cameraViewportConnection:Disconnect();cameraViewportConnection=nil end
    returnToAuthGate=nil
    authenticated=false
    approvedKey=nil
    approvedKeyKind=nil
    if introBlur then
        pcall(function() introBlur:Destroy() end)
        introBlur = nil
    end
    pageConnections:clear();permanentConnections:clear()
    if screen then screen:Destroy() end
    if global.__PaporotnicLauncherDiagnostics==diagnostics then global.__PaporotnicLauncherDiagnostics=nil end
    if global.__PaporotnicLauncherStop==stop then global.__PaporotnicLauncherStop=nil end
end
diagnostics=function()
    local images={};for key,state in pairs(imageStates)do images[key]=table.clone(state)end
    return {version=VERSION,phase=uiPhase,module_catalog=managedCatalogStatus,verifying=verifyingKey,launchingUniversal=universalRunning,images=images,connections={permanent=#permanentConnections.items,page=#pageConnections.items}}
end
global.__PaporotnicLauncherDiagnostics=diagnostics
global.__PaporotnicLauncherStop=stop
render()
if not catalogOk then info(T("offline"),true) end

-- Intro and login share a single fixed-size panel. The existing screen blur
-- remains until the key has been verified; the full hub is inaccessible before then.
local function playLaunchIntro()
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

    local bootBody=create("CanvasGroup",{
        Name="BootContent", Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        BorderSizePixel=0,GroupTransparency=0,ZIndex=104
    },gate)
    local authBody=create("CanvasGroup",{
        Name="AuthContent", Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
        BorderSizePixel=0,GroupTransparency=1,Visible=false,ZIndex=104
    },gate)

    local bootTitle=txt(bootBody,"PAPOROTNIC HUB",32,palette.text,50)
    bootTitle.Font=Enum.Font.GothamBold
    bootTitle.Position=UDim2.fromOffset(28,89)
    bootTitle.Size=UDim2.new(1,-56,0,50)
    local bootSub=txt(bootBody,T("gateProgress"),12,palette.muted,22)
    bootSub.Position=UDim2.fromOffset(29,144)
    bootSub.Size=UDim2.new(1,-58,0,22)

    local progressTrack=create("Frame",{
        Position=UDim2.fromOffset(29,215),Size=UDim2.new(1,-58,0,11),
        BackgroundColor3=palette.card,BorderSizePixel=0,ClipsDescendants=true
    },bootBody)
    corner(progressTrack,8)
    create("UIStroke",{Thickness=1,Color=palette.border,Transparency=0.55},progressTrack)
    local progressFill=create("Frame",{
        Name="ProgressFill",Size=UDim2.fromScale(0,1),
        BackgroundColor3=palette.highlight,BorderSizePixel=0
    },progressTrack)
    corner(progressFill,8)
    create("UIGradient",{Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,palette.highlight:Lerp(palette.text,0.28)),
        ColorSequenceKeypoint.new(1,palette.highlight)
    })},progressFill)

    local loadingLabel=txt(bootBody,T("gateLoading"),12,palette.muted,25)
    loadingLabel.Position=UDim2.fromOffset(29,241)
    loadingLabel.Size=UDim2.new(0.72,0,0,25)
    local progressLabel=txt(bootBody,"0%",15,palette.highlight,25,Enum.TextXAlignment.Right)
    progressLabel.Font=Enum.Font.GothamBold
    progressLabel.Position=UDim2.new(1,-126,0,241)
    progressLabel.Size=UDim2.fromOffset(97,25)
    local bootFoot=txt(bootBody,"PAPOROTNIC  /  ACCESS CONTROL",10,palette.muted,20)
    bootFoot.Position=UDim2.fromOffset(29,335)
    bootFoot.Size=UDim2.new(1,-58,0,20)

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
    TweenService:Create(lifetimeGradient,
        TweenInfo.new(3.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
        {Offset=Vector2.new(0.35,0)}):Play()
    TweenService:Create(lifetimeGlow,
        TweenInfo.new(2.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
        {Transparency=0.20,Thickness=2.3}):Play()

    local authFoot=txt(authBody,"PAPOROTNIC  /  SECURE ACCESS",10,palette.muted,20)
    authFoot.Position=UDim2.fromOffset(29,336)
    authFoot.Size=UDim2.new(1,-58,0,20)

    local close=button(gate,"X",29,29,function() stop() end,false)
    close.Name="CloseGate"
    close.Position=UDim2.new(1,-47,0,18)
    close.TextSize=13
    close.ZIndex=110

    local function revealMain()
        if not alive or uiPhase~="UNLOCKING" or not overlay.Parent then return end
        -- Remove the old gate's green UIStroke AND its whole panel before
        -- revealing Home. A transparent Frame alone does not hide UIStroke.
        gate.Visible=false
        glow.Visible=false
        -- Keep UNLOCKING until the UI transition has completed.
        root.Visible=true
        -- Keep the main window at its original 980 x 720 size, but reveal it
        -- only after successful server authorization.
        local t=TweenInfo.new(0.70,Enum.EasingStyle.Quart,Enum.EasingDirection.Out)
        local mainFade=TweenService:Create(root,t,{GroupTransparency=0})
        local backdropFade=TweenService:Create(overlay,t,{BackgroundTransparency=1})
        local gateFade=TweenService:Create(gate,t,{BackgroundTransparency=1})
        local bootOrAuthFade=TweenService:Create(authBody,t,{GroupTransparency=1})
        local glowFade=TweenService:Create(glow,t,{BackgroundTransparency=1})
        local blurFade=TweenService:Create(blur,t,{Size=0})
        mainFade:Play()
        backdropFade:Play()
        gateFade:Play()
        bootOrAuthFade:Play()
        glowFade:Play()
        blurFade:Play()
        mainFade.Completed:Wait()
        if not alive or not root.Parent then return end
        root.GroupTransparency=0
        rootStroke.Enabled=true
        TweenService:Create(rootStroke,TweenInfo.new(0.24,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
            Transparency=0
        }):Play()
        -- Preserve the activation gate for Switch Key (no 3-second boot again).
        -- Hiding the whole overlay removes its click surface from the hub.
        if overlay.Parent then overlay.Visible=false end
        if introBlur==blur then
            blur.Size=0
            blur.Enabled=false
        end
        uiPhase="MAIN"
    end

    -- Return to the original gate. Switching keys is also a local logout:
    -- drop the remembered credential, so developer tests can start clean.
    returnToAuthGate = function()
        if not alive or uiPhase~="MAIN" then return end
        if verifyingKey then
            info(T("switchBusy"),true)
            return
        end
        dragging=false;universalAttempt=nil;universalRunning=false;moduleDelivery=nil
        sessionEpoch = sessionEpoch + 1
        rememberMe=false
        local cacheCleared=not supportsSessionFiles or clearSessionKey()
        local recentCleared=not supportsSessionFiles or clearRecentTemporaryKey()
        local preferenceCleared=not supportsSessionFiles or savePreferences()
        authenticated=false
        approvedKey=nil
        approvedKeyKind=nil
        approvedSecondsLeft=nil
        selectedTab="home"
        statusText=""
        if statusLabel then statusLabel.Text="" end
        if authInput then authInput.Text="" end
        prefilledRecentKey=nil
        if recentForgetButton then recentForgetButton.Visible=false end
        uiPhase="AUTH"
        if authStatusLabel then
            local cacheOk=cacheCleared and recentCleared and preferenceCleared
            authStatusLabel.Text=cacheOk and T("switchReady") or T("rememberDeleteError")
            authStatusLabel.TextColor3=cacheOk and palette.muted or palette.alert
        end
        if authSubmitButton then
            authSubmitButton.Text=T("enter")
            authSubmitButton.Active=true
            authSubmitButton.AutoButtonColor=true
        end

        -- Fail closed: fully hide the unlocked interface before showing AUTH.
        root.Visible=false
        root.GroupTransparency=1
        rootStroke.Enabled=false
        overlay.Visible=true
        overlay.BackgroundTransparency=0.57
        gate.Visible=true
        glow.Visible=true
        gate.BackgroundTransparency=0.025
        glow.BackgroundTransparency=0.975
        bootBody.Visible=false
        authBody.Visible=true
        authBody.GroupTransparency=0
        if blur.Parent then
            blur.Size=0
            blur.Enabled=true
            TweenService:Create(blur,TweenInfo.new(0.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
                Size=9
            }):Play()
        end
    end

    local function finishActivation()
        if not alive or uiPhase~="AUTH" or not authenticated then return end
        -- A verified temporary key is cached solely for MANUAL prefill.
        -- Lifetime keys are never cached unless Remember Me was enabled.
        if rememberMe and type(approvedKey)=="string" then
            if not saveSessionKey(approvedKey) then
                rememberMe=false
                clearSessionKey()
                savePreferences()
                if approvedKeyKind=="temporary" then saveRecentTemporaryKey(approvedKey) end
                info(T("rememberSaveError"),true)
            else
                clearRecentTemporaryKey()
            end
        elseif approvedKeyKind=="temporary" and type(approvedKey)=="string" then
            saveRecentTemporaryKey(approvedKey)
        else
            -- Last successful sign-in was Lifetime: do not keep a previous
            -- temporary key as the "most recent" login.
            clearRecentTemporaryKey()
        end
        if not rememberMe then clearSessionKey() end -- purge any stale auto-login file
        uiPhase="UNLOCKING"
        authSubmitButton.Text=T("gateReady")
        task.delay(0.42,function()
            if alive then revealMain() end
        end)
    end

    local function submitKey()
        if not alive or uiPhase~="AUTH" or verifyingKey then return end
        local entered=authInput.Text
        verifyKey(entered,finishActivation,function(reason)
            -- Definitive rejection of an old prefilled temporary key.
            -- Never erase a different cached key or clear on network errors.
            local old=readRecentTemporaryKey()
            if old and old==entered and (reason=="expired" or reason=="revoked" or reason=="invalid_key") then
                clearRecentTemporaryKey()
                prefilledRecentKey=nil
                if recentForgetButton then recentForgetButton.Visible=false end
            end
        end)
    end
    connect(authSubmitButton.MouseButton1Click,submitKey)
    connect(authInput.FocusLost,function(enterPressed)
        if enterPressed then submitKey() end
    end)
    connect(authInput:GetPropertyChangedSignal("Text"),function()
        if uiPhase=="AUTH" and not verifyingKey then
            if recentForgetButton then
                recentForgetButton.Visible=(prefilledRecentKey~=nil and authInput.Text==prefilledRecentKey)
            end
            authStatusLabel.Text=T("gateIdle")
            authStatusLabel.TextColor3=palette.muted
        end
    end)

    -- A genuine 0→100 counter with a 3.15-second linear animation. There is
    -- no progress-jumping or early reveal on fast clients.
    local counter=Instance.new("NumberValue")
    counter.Name="PaporotnicBootProgress"
    counter.Value=0
    counter.Parent=overlay
    connect(counter:GetPropertyChangedSignal("Value"),function()
        if not alive or not progressFill.Parent then return end
        local fraction=math.clamp(counter.Value/100,0,1)
        progressFill.Size=UDim2.new(fraction,0,1,0)
        progressLabel.Text=string.format("%d%%",math.floor(counter.Value+0.5))
    end)
    local counterTween=TweenService:Create(counter,TweenInfo.new(3.15,Enum.EasingStyle.Linear),{
        Value=100
    })
    counterTween:Play()
    counterTween.Completed:Wait()
    if not alive or not overlay.Parent then return end
    progressFill.Size=UDim2.fromScale(1,1)
    progressLabel.Text="100%"
    loadingLabel.Text=T("gateReady")
    counter:Destroy()

    task.wait(0.22)
    if not alive or not overlay.Parent then return end
    authBody.Visible=true
    local transition=TweenInfo.new(0.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
    TweenService:Create(bootBody,transition,{GroupTransparency=1}):Play()
    local authFade=TweenService:Create(authBody,transition,{GroupTransparency=0})
    authFade:Play()
    authFade.Completed:Wait()
    if not alive or not overlay.Parent then return end
    bootBody.Visible=false
    uiPhase="AUTH"
    if not catalogOk then
        info(T("authNeedServer"),true)
    else
        authStatusLabel.Text=T("gateIdle")
        -- Without Remember Me, ONLY prefill the last verified temporary key;
        -- do not attempt auto-login and never prefill Lifetime credentials.
        if not rememberMe then
            local lastTemporary=readRecentTemporaryKey()
            if lastTemporary then
                prefilledRecentKey=lastTemporary
                authInput.Text=lastTemporary
                authStatusLabel.Text=T("recentPrefilled")
                if recentForgetButton then recentForgetButton.Visible=true end
            end
        end
        -- One auto-login attempt per launch. Even a saved key MUST pass the
        -- existing HTTPS verifier and HWID binding before revealing the hub.
        local savedKey=readSessionKey()
        if savedKey then
            authStatusLabel.Text=T("rememberChecking")
            verifyKey(savedKey,finishActivation,function()
                -- Only a definite server rejection invalidates a cache.
                rememberMe=false
                clearSessionKey()
                savePreferences()
            end)
        end
    end
end

-- Public metadata contains no source code or license credentials.
local legacyGames=table.clone(catalog.games or {})
local catalogFetching=false
local managedSignature
local function refreshModuleCatalog()
    if not alive or catalogFetching then return end
    catalogFetching=true;catalogEpoch+=1;local epoch=catalogEpoch
    task.delay(12,function()if alive and epoch==catalogEpoch and catalogFetching then catalogEpoch+=1;catalogFetching=false;managedCatalogStatus="timeout"end end)
    task.spawn(function()
        local good,data=pcall(function()
            local requester=(syn and syn.request)or http_request or request
            assert(type(requester)=="function")
            local response=requester({Url=MODULE_BASE.."/v1/catalog",Method="GET",Headers={Accept="application/json"}})
            assert(type(response)=="table"and tonumber(response.StatusCode or response.Status)==200)
            assert(type(response.Body)=="string"and #response.Body<=1024*1024)
            return HttpService:JSONDecode(response.Body)
        end)
        if not alive or epoch~=catalogEpoch then return end
        catalogFetching=false
        if not good or type(data)~="table"or data.ok~=true or data.schema~=1 or type(data.games)~="table"or #data.games>500 then managedCatalogStatus="unavailable";return end
        local managed={};local seen={};local universes={}
        for _,item in ipairs(data.games)do
            if type(item)~="table"or type(item.id)~="string"or #item.id>64 or not item.id:match("^[a-z0-9][a-z0-9_-]*$")or seen[item.id]or type(item.title)~="string"or #item.title>1200 or type(item.description)~="string"or #item.description>8000 or type(item.version)~="string"or #item.version>48 or type(item.placeIds)~="table"or #item.placeIds<1 or #item.placeIds>20 or type(item.universeId)~="number"or item.universeId<1 or item.universeId>9007199254740991 or item.universeId~=math.floor(item.universeId)then managedCatalogStatus="invalid";return end
            for _,id in ipairs(item.placeIds)do if type(id)~="number"or id<1 or id>9007199254740991 or id~=math.floor(id)then managedCatalogStatus="invalid";return end end
            seen[item.id]=true;universes[item.universeId]=true
            table.insert(managed,{id=item.id,moduleId=item.id,title=item.title,description=item.description,version=item.version,placeIds=item.placeIds,universeId=item.universeId,enabled=true,thumbnailUrl=item.thumbnailUrl,thumbnailKey=item.thumbnailKey})
        end
        local combined={};for _,row in ipairs(legacyGames)do if not universes[row.universeId]then table.insert(combined,row)end end
        for _,row in ipairs(managed)do table.insert(combined,row)end
        local signature=HttpService:JSONEncode(combined)
        managedCatalogStatus="ready"
        if signature~=managedSignature then
            managedSignature=signature;catalog.games=combined
            if uiPhase=="MAIN"and (selectedTab=="home"or selectedTab=="games")then render()end
        end
    end)
end
refreshModuleCatalog()
task.spawn(function()while alive do task.wait(30);if alive then refreshModuleCatalog()end end end)

task.spawn(playLaunchIntro)
print("[Paporotnic Universal Launcher] v"..VERSION.." | PlaceId="..tostring(game.PlaceId))
]====]
local setup=(function()
local function setup(source,options)
 options=options or {};local now=0;local timers={};local pending={};local objects={};local files={};local env={};local signals={}
 local function signal()
  local s={list={}};table.insert(signals,s)
  function s:Connect(fn)local c={Connected=true,fn=fn};function c:Disconnect()self.Connected=false end;table.insert(self.list,c);return c end
  function s:Fire(...)for _,c in ipairs(table.clone(self.list))do if c.Connected then c.fn(...)end end end
  function s:Wait()return end
  return s
 end
 local function enumNode(name)
  return setmetatable({Name=name},{__index=function(t,k)local v=enumNode(k);rawset(t,k,v);return v end})
 end
 local Enum=enumNode('Enum')
 local vmt={};vmt.__index=vmt
 local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z or 0},vmt)end
 vmt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
 local cmt={};cmt.__index=cmt
 local function color(r,g,b)return setmetatable({R=r,G=g,B=b,_type='Color3'},cmt)end
 function cmt:Lerp(b,t)return color(self.R+(b.R-self.R)*t,self.G+(b.G-self.G)*t,self.B+(b.B-self.B)*t)end
 cmt.__eq=function(a,b)return a.R==b.R and a.G==b.G and a.B==b.B end
 local Color3={new=color,fromRGB=function(r,g,b)return color(r/255,g/255,b/255)end}
 local function udim(s,o)return {Scale=s,Offset=o}end
 local function udim2(xs,xo,ys,yo)return {X=udim(xs,xo),Y=udim(ys,yo)}end
 local UDim2={new=udim2,fromOffset=function(x,y)return udim2(0,x,0,y)end,fromScale=function(x,y)return udim2(x,0,y,0)end}
 local object
 object=function(class)
  local props={ClassName=class,Name=class,Visible=true,Enabled=true,IsLoaded=false,Image='',Position=udim2(0,0,0,0),Size=udim2(0,100,0,100),CanvasPosition=vec(0,0),AbsoluteSize=vec(1332,754)}
  local children={};local events={};local changes={};local methods={}
  local o
  function methods:GetChildren()return table.clone(children)end
  function methods:GetPropertyChangedSignal(k)changes[k]=changes[k]or signal();return changes[k]end
  function methods:IsA(c)return c==class end
  function methods:FindFirstChild(n)for _,c in ipairs(children)do if c.Name==n then return c end end end
  function methods:WaitForChild(n)return self:FindFirstChild(n)end
  function methods:Destroy()if props.Destroyed then return end;props.Destroyed=true;for _,c in ipairs(table.clone(children))do c:Destroy()end;for _,e in pairs(events)do for _,c in ipairs(e.list)do c:Disconnect()end end;for _,e in pairs(changes)do for _,c in ipairs(e.list)do c:Disconnect()end end;self.Parent=nil end
  o=setmetatable({}, {__index=function(_,k)
   if methods[k]then return methods[k]end
   if props[k]~=nil then return props[k]end
   if k=='Parent'then return nil end
   if k=='MouseButton1Click'or k=='InputBegan'or k=='MouseEnter'or k=='MouseLeave'or k=='FocusLost'then events[k]=events[k]or signal();return events[k]end
  end,__newindex=function(_,k,v)
   if k=='Parent'then if props.Parent then local old=props.Parent._children;local i=table.find(old,o);if i then table.remove(old,i)end end;if v then table.insert(v._children,o)end end
   props[k]=v;if changes[k]then changes[k]:Fire()end
  end})
  props._children=children;table.insert(objects,o);return o
 end
 local world=object('Workspace');local camera=object('Camera');camera.ViewportSize=vec(1600,1000);world.CurrentCamera=camera
 local player=object('Player');player.UserId=42;player.DisplayName='Tester';local pg=object('PlayerGui');pg.Name='PlayerGui';pg.Parent=player
 local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function()return nil end}
 local catalog={version='0.1.0',games={{id='test',title='Test game',description='Test',enabled=true,placeIds={123},universeId=456,script='https://raw.githubusercontent.com/paporotnicsir/PaporotnicHub/refs/heads/main/hub.lua'}},auth={mode='server',verifyUrl='https://paporotnic.duckdns.org/v1/verify'}}
 if options.legacyOtherPlace then catalog.games[1].placeIds={999}end
 local responses={};local writes=0;local warnings={}
 local http={JSONDecode=function(_,s)if s=='CATALOG'then return catalog end;assert(responses[s],'unknown JSON fixture');return responses[s]end,JSONEncode=function(_,v)return v end}
 local function resume(co,...)local ok,why=coroutine.resume(co,...);assert(ok,tostring(why))end
 local task={}
 function task.spawn(fn)local co=coroutine.create(fn);resume(co);return co end
 function task.defer(fn)return task.spawn(fn)end
 function task.delay(dt,fn)table.insert(timers,{at=now+dt,fn=fn})end
 function task.wait(dt)local co=coroutine.running();task.delay(dt or .01,function()resume(co)end);return coroutine.yield()end
 local tween={Create=function(_,target,_,values)return {Play=function()for k,v in pairs(values)do target[k]=v end end,Completed=signal()}end}
 local moduleTasks={};local moduleExecutions=0
 local game={PlaceId=123,HttpGet=function(_,url)if url:find('catalog.json',1,true)then return 'CATALOG'end;if options.moduleHang and url:find('EdgeIY',1,true)then table.insert(moduleTasks,coroutine.running());coroutine.yield();return 'MODULE'end;error('unexpected external fetch')end}
 function game:GetService(n)return ({Players={LocalPlayer=player},UserInputService=input,HttpService=http,TweenService=tween,Lighting=object('Lighting')})[n]end
 local fake={game=game,workspace=world,Enum=Enum,getgenv=function()return env end,Instance={new=object},Vector2={new=vec},Color3=Color3,UDim={new=udim},UDim2=UDim2,typeof=function(v)return type(v)=='table'and v._type or type(v)end,TweenInfo={new=function()return {}end},task=task,print=function()end,warn=function(msg)table.insert(warnings,msg)end,os={clock=function()return now end}}
 for _,name in ipairs({'NumberSequence','ColorSequence','NumberSequenceKeypoint','ColorSequenceKeypoint'})do fake[name]={new=function(...)return {...}end}end
 fake.loadstring=function(code)if code=="MODULE"then return function()moduleExecutions+=1 end end;return loadstring(code)end
 local managedRows={};local moduleFetches={};local managedPending={}
 if options.logoAPI then fake.getcustomasset=function(path)assert(files[path]);return 'local:'..path end end
 fake.request=function(req)
  if options.logoAPI and req.Url:find('/assets/',1,true)then return {StatusCode=404,Body=''}end
  if req.Method=="GET"and req.Url:find("/v1/catalog",1,true)then
   responses.CATALOG_MODULES={ok=true,schema=1,games=managedRows};return {StatusCode=200,Body="CATALOG_MODULES"}
  end
  if req.Url:find("/v1/modules/fetch",1,true)then
   table.insert(moduleFetches,req);if options.managedHang then table.insert(managedPending,coroutine.running());coroutine.yield()end;responses.MODULE_RESPONSE={ok=true,module_id=req.Body.module_id,sha256=string.rep('a',64),code='MODULE'};return {StatusCode=options.moduleDenied and 403 or 200,Body='MODULE_RESPONSE'}
  end
  table.insert(pending,{co=coroutine.running(),request=req});return coroutine.yield()
 end
 if options.files then fake.readfile=function(p)assert(files[p]);return files[p]end;fake.writefile=function(p,data)writes+=1;files[p]=data end;fake.makefolder=function()end;fake.delfile=function(p)files[p]=nil end end
 local fn=assert(loadstring(source));setfenv(fn,setmetatable(fake,{__index=getfenv()}));fn()
 local function named(name)for i=#objects,1,-1 do if not objects[i].Destroyed and objects[i].Name==name then return objects[i]end end;error('missing '..name)end
 local function advance(dt)
  now+=dt;local again=true;local n=0
  while again do again=false;for i=#timers,1,-1 do if timers[i].at<=now then local t=table.remove(timers,i);t.fn();again=true;n+=1;assert(n<10000)end end end
 end
 local function reply(i,status,data)local item=assert(pending[i]);local token='response'..i;responses[token]=data;resume(item.co,{StatusCode=status,Body=token})end
 local function activate()named('AccessKeyInput').Text='test-key';named('ActivateKeyButton').MouseButton1Click:Fire()end
 advance(.3)
 return {env=env,named=named,advance=advance,reply=reply,pending=pending,activate=activate,files=files,input=input,Enum=Enum,world=world,vec=vec,objects=objects,camera=camera,object=object,setManaged=function(rows)managedRows=rows end,fetches=moduleFetches,resumeManaged=function(i)resume(managedPending[i])end,moduleCount=function()return moduleExecutions end,resumeModule=function(i)resume(moduleTasks[i])end,stop=function()env.__PaporotnicLauncherStop();assert(#warnings==0,table.concat(warnings,"\n"))end,diagnostics=function()return env.__PaporotnicLauncherDiagnostics()end}
end
return setup

end)()
local count=0
local function test(name,fn)fn();count+=1;print("PASS "..name)end
local valid={ok=true,code="valid",hub="paporotnic-hub"}
test("full launcher starts at AUTH and keeps modules unexecuted",function()local x=setup(SOURCE);assert(x.diagnostics().phase=="AUTH"and not x.named("LayeredDashboardWindow").Visible);x.stop()end)
test("verification times out without accepting or clearing cached credentials",function()local x=setup(SOURCE,{files=true});x.files["PaporotnicHub/session.json"]="sentinel";x.activate();assert(x.diagnostics().verifying);x.advance(15);assert(not x.diagnostics().verifying and x.named("ActivateKeyButton").Active and x.diagnostics().phase=="AUTH"and x.files["PaporotnicHub/session.json"]=="sentinel");x.stop()end)
test("late old success cannot unlock a new attempt",function()local x=setup(SOURCE);x.activate();x.advance(15);x.activate();assert(#x.pending==2);x.reply(1,200,valid);assert(x.diagnostics().verifying and x.diagnostics().phase=="AUTH");x.reply(2,403,{code="invalid_key"});assert(not x.diagnostics().verifying and x.diagnostics().phase=="AUTH");x.stop()end)
test("old rejection cannot erase newer successful authorization",function()local x=setup(SOURCE);x.activate();x.advance(15);x.activate();x.reply(2,200,valid);x.advance(.5);assert(x.diagnostics().phase=="MAIN");x.reply(1,403,{code="revoked"});assert(x.diagnostics().phase=="MAIN"and x.named("LayeredDashboardWindow").Visible);x.stop()end)
test("valid response unlocks but wrong response shape does not",function()
 for _,data in ipairs({{valid=true},{ok=true,code="valid",hub="other"}})do local x=setup(SOURCE);x.activate();x.reply(1,200,data);assert(x.diagnostics().phase=="AUTH");x.stop()end
 local x=setup(SOURCE);x.activate();assert(x.pending[1].request.Method=="POST"and x.pending[1].request.Body.hub=="paporotnic-hub");x.reply(1,200,valid);x.advance(.5);assert(x.diagnostics().phase=="MAIN");x.advance(20);assert(x.diagnostics().phase=="MAIN");x.stop()
end)
test("page connections remain bounded across 100 navigations",function()local x=setup(SOURCE);x.activate();x.reply(1,200,valid);x.advance(.5);local permanent=x.diagnostics().connections.permanent
 for i=1,100 do x.named("Sidebar_settings").MouseButton1Click:Fire();assert(x.diagnostics().connections.page<100);x.named("Sidebar_home").MouseButton1Click:Fire();assert(x.diagnostics().connections.permanent==permanent and x.diagnostics().connections.page<100)end;x.stop();assert(not x.env.__PaporotnicLauncherDiagnostics)end)
test("stop ignores an in-flight successful response",function()local x=setup(SOURCE);x.activate();x.stop();x.reply(1,200,valid);x.advance(20);assert(not x.env.__PaporotnicLauncherStop and not x.env.__PaporotnicLauncherDiagnostics)end)
print("PASS "..count.." full-launcher checks")
local function unlock(x)x.activate();x.reply(1,200,valid);x.advance(.5)end
local function drag(x,dx,dy)
 local input={UserInputType=x.Enum.UserInputType.MouseButton1,Position=x.vec(300,100)}
 x.named('WindowDragHandle').InputBegan:Fire(input);x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(300+dx,100+dy)});x.input.InputEnded:Fire(input)
end
test('mouse dragging is bounded, release and focus loss stop movement',function()
 local x=setup(SOURCE);unlock(x);local root=x.named('LayeredDashboardWindow');local at=root.Position;drag(x,40,30);assert(root.Position.X.Offset==at.X.Offset+40 and root.Position.Y.Offset==at.Y.Offset+30)
 x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(900,900)});assert(root.Position.X.Offset==at.X.Offset+40)
 drag(x,9999,9999);assert(root.Position.X.Offset+666<=1592 and root.Position.Y.Offset+377<=992)
 local old=root.Position.X.Offset;local finger={UserInputType=x.Enum.UserInputType.MouseButton1,Position=x.vec(300,100)};x.named('WindowDragHandle').InputBegan:Fire(finger);x.input.WindowFocusReleased:Fire();x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.MouseMovement,Position=x.vec(100,100)});assert(root.Position.X.Offset==old);x.stop()
end)
test('touch drag ignores other fingers, hidden GUI cancels drag',function()
 local x=setup(SOURCE);unlock(x);local root=x.named('LayeredDashboardWindow');local touch={UserInputType=x.Enum.UserInputType.Touch,Position=x.vec(300,100)};local before=root.Position.X.Offset;x.named('WindowDragHandle').InputBegan:Fire(touch)
 x.input.InputChanged:Fire({UserInputType=x.Enum.UserInputType.Touch,Position=x.vec(900,900)});assert(root.Position.X.Offset==before)
 touch.Position=x.vec(320,120);x.input.InputChanged:Fire(touch);assert(root.Position.X.Offset==before+20)
 x.named('PaporotnicUniversalLauncher').Enabled=false;x.named('PaporotnicUniversalLauncher').Enabled=true;touch.Position=x.vec(400,200);x.input.InputChanged:Fire(touch);assert(root.Position.X.Offset==before+20);x.stop()
end)
test('resize and camera replacement clamp a moved window and disconnect the old camera',function()
 local x=setup(SOURCE);unlock(x);drag(x,9999,9999);x.camera.ViewportSize=x.vec(1000,700);local root=x.named('LayeredDashboardWindow');assert(root.Position.X.Offset<1000 and root.Position.Y.Offset<700)
 local old=x.camera:GetPropertyChangedSignal('ViewportSize');local new=x.object('Camera');new.ViewportSize=x.vec(1400,900);x.world.CurrentCamera=new
 for _,c in ipairs(old.list)do assert(not c.Connected)end;x.stop();for _,c in ipairs(new:GetPropertyChangedSignal('ViewportSize').list)do assert(not c.Connected)end
end)
test('launcher never draws an invented fern even when image API is unavailable',function()
 local x=setup(SOURCE);for _,o in ipairs(x.objects)do assert(o.Name~='FernFallback')end;assert(x.named('RealFernLogo').ClassName=='ImageLabel');x.stop()
end)
test('module launch revalidates the key before any game code fetch',function()
 local x=setup(SOURCE);unlock(x);local launch
 for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end
 assert(launch);launch.MouseButton1Click:Fire();assert(#x.pending==2 and x.diagnostics().verifying);x.reply(2,403,{code='revoked'});assert(not x.diagnostics().verifying);x.stop()
end)
test('transient failure allows retry without deleting saved keys',function()
 local x=setup(SOURCE,{files=true});x.files['PaporotnicHub/session.json']='sentinel';x.activate();x.reply(1,429,{code='rate_limited'});assert(not x.diagnostics().verifying and x.files['PaporotnicHub/session.json']=='sentinel');x.activate();x.reply(2,200,valid);x.advance(.5);assert(x.diagnostics().phase=='MAIN');x.stop()
end)
print('PASS '..count..' full-launcher checks')

test('old universal launch timer and fetch cannot reset or execute a later retry',function()
 local x=setup(SOURCE,{moduleHang=true});unlock(x);x.named('Sidebar_universal').MouseButton1Click:Fire();x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(2,200,valid);assert(x.diagnostics().launchingUniversal)
 x.advance(20);assert(not x.diagnostics().launchingUniversal);x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(3,200,valid);assert(x.diagnostics().launchingUniversal);x.resumeModule(1);assert(x.moduleCount()==0 and x.diagnostics().launchingUniversal);x.stop()
end)
test('Switch Key cancels pending universal fetch without executing it after a new login',function()
 local x=setup(SOURCE,{moduleHang=true});unlock(x);x.named('Sidebar_universal').MouseButton1Click:Fire();x.named('InfiniteYieldExecute').MouseButton1Click:Fire();x.reply(2,200,valid)
 x.named('SidebarSwitchKey').MouseButton1Click:Fire();assert(x.diagnostics().phase=='AUTH'and not x.diagnostics().launchingUniversal);x.activate();x.reply(3,200,valid);x.advance(.5);x.resumeModule(1);assert(x.moduleCount()==0 and x.diagnostics().phase=='MAIN');x.stop()
end)
print('PASS '..count..' full-launcher checks')

test('server catalog merges with legacy game and adds a managed game without launcher edits',function()
 local x=setup(SOURCE);unlock(x);x.setManaged({{id='game_222',moduleId='game_222',title='Voxel managed',description='Managed features',version='1.0.3',placeIds={123},universeId=222}});x.advance(30);local found=false;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='Voxel managed'then found=true end end;assert(found and x.diagnostics().module_catalog=='ready');x.stop()
end)
test('managed game code uses authenticated POST and correct module/place identifiers',function()
 local x=setup(SOURCE,{legacyOtherPlace=true});unlock(x);x.setManaged({{id='game_222',title='Voxel managed',description='Managed features',version='1.0.3',placeIds={123},universeId=222}});x.advance(30);local launch
 for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end
 assert(launch);launch.MouseButton1Click:Fire();x.reply(2,200,valid);assert(#x.fetches==1 and x.fetches[1].Body.module_id=='game_222'and x.fetches[1].Body.place_id==123 and x.fetches[1].Body.key=='test-key');assert(x.moduleCount()==1);x.stop()
end)
test('denied module response never executes code',function()
 local x=setup(SOURCE,{moduleDenied=true,legacyOtherPlace=true});unlock(x);x.setManaged({{id='game_222',title='Voxel managed',description='Managed',version='1',placeIds={123},universeId=222}});x.advance(30);local launch;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end;launch.MouseButton1Click:Fire();x.reply(2,200,valid);assert(x.moduleCount()==0);x.stop()
end)
test('managed catalog removal updates open library while legacy game stays',function()
 local x=setup(SOURCE);unlock(x);x.setManaged({{id='game_222',title='Managed temporary card',description='Managed',version='1',placeIds={123},universeId=222}});x.advance(30);x.setManaged({});x.advance(30);for _,o in ipairs(x.objects)do assert(o.Destroyed or o.Text~='Managed temporary card')end;x.stop()
end)
test('closing access gate cleans up launcher and catalog callbacks',function()local x=setup(SOURCE);x.named('CloseGate').MouseButton1Click:Fire();assert(not x.env.__PaporotnicLauncherStop and not x.env.__PaporotnicLauncherDiagnostics);x.advance(40)end)
test('timed-out managed fetch cannot execute after it returns late',function()
 local x=setup(SOURCE,{legacyOtherPlace=true,managedHang=true});unlock(x);x.setManaged({{id='game_222',title='Managed timeout',description='Test',version='1',placeIds={123},universeId=222}});x.advance(30);local launch;for _,o in ipairs(x.objects)do if not o.Destroyed and o.Text=='▶  LAUNCH'then launch=o end end;launch.MouseButton1Click:Fire();x.reply(2,200,valid);x.advance(20);x.resumeManaged(1);assert(x.moduleCount()==0);x.stop()
end)
print('PASS '..count..' launcher checks')

test('original embedded logo registers without any logo network fetch or invented overlay',function()
 local x=setup(SOURCE,{files=true,logoAPI=true});assert(x.named('RealFernLogo').Image=='local:PaporotnicHub/art_v027_fern-logo.png');assert(#x.files['PaporotnicHub/art_v027_fern-logo.png']==55934)
 for _,o in ipairs(x.objects)do assert(o.Name~='FernFallback')end;x.stop()
end)
print('PASS '..count..' launcher checks')
