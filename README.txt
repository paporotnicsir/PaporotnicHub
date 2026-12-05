PAPOROTNIC HUB — Universal Launcher

Актуальная документация: README.md.
Номер текущей сборки задаётся одним VERSION в launcher.lua (v0.2.40).
Запуск: существующий loader.lua; F7 скрывает/показывает окно.

Доступ требует серверной проверки ключа: это не public/test режим.
Ответ {"valid":true} не подходит текущему протоколу.
Успех: HTTP 200 и JSON {"ok":true,"code":"valid","hub":"paporotnic-hub"}.
Запрос: POST JSON {key,hub,hwid}, URL из catalog.json.
Таймаут проверки: 15 секунд, после него можно повторить вход.

hub.lua для Disassemble Car Tycoon и catalog.json в этом обновлении не менялись.
Выгрузка лаунчера не выгружает уже запущенные игровые модули.
Существующий Voxel Gun сюда пока не подключён.

Проверки: checks/validation_v0.2.40.json.
Модельные проверки и компиляция не заменяют тест в Roblox.
Реальный сервер авторизации в проверках не вызывался.
