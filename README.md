# Симулятор риелтора — Realtor Simulator

**▶ [Играть в Roblox](https://www.roblox.com/games/124371691996183/)** · **▶ [Play on Roblox](https://www.roblox.com/games/124371691996183/)**

Игра о работе риелтора: вы начинаете без денег и офиса и растите до директора агентства.
Прототип в разработке. На русском и английском — язык берётся из настроек Roblox.

*A realtor life sim: start with no money and no office and grow your own agency. Available in Russian and English.*

## Что есть в игре

- Обзвон базы из телефонной будки: кто что сдаёт и продаёт, заранее не видно.
- Договоры с собственниками, звонки клиентов, показы на время.
- Реклама, которая затухает: без неё не звонят.
- Аренда и продажа квартир, оформление сделок в МФЦ.
- Уровни, офис, сотрудники, сохранение прогресса.

## Этапы

1. Первый прототип: диалоги, осмотр квартиры и сделка
2. Казуальная версия: звонки, мини-компьютер, показы
3. Клиенты приезжают на машине и автобусе, по улице ходят прохожие
4. Исправление: не приходили звонки и не открывался компьютер
5. Договоры с собственниками
6. Карьера: уровни, офис, сотрудники, симуляция экономики
7. Реклама с затуханием и продажа квартир
8. Обзвон базы из телефонных будок
9. Сохранение прогресса
10. Новый вид улицы и домов
11. Русский и английский языки

## Как запустить

Откройте пустое место (Baseplate) в Roblox Studio с включённым MCP-сервером и выполните при остановленной игре:

```
python -I tools/sync.py <studio_id>
```

Скрипт переносит исходники в место и строит карту. Список studio_id даёт инструмент `list_roblox_studios`.
`tools/rbxmcp.py` рассчитан на Windows (запускает `%LOCALAPPDATA%\Roblox\mcp.bat`).

### Без MCP

Создайте в Studio вручную и вставьте содержимое файлов:

| Файл | Куда | Тип |
|---|---|---|
| `src/shared/Lang.lua` | ReplicatedStorage → `Lang` | ModuleScript |
| `src/server/Content.lua` | ServerScriptService → папка `Estate` → `Content` | ModuleScript |
| `src/server/Progress.lua` | там же, `Progress` | ModuleScript |
| `src/server/World.lua` | там же, `World` | ModuleScript |
| `src/server/DealService.server.lua` | там же, `DealService` | Script |
| `src/client/Game.client.lua` | StarterPlayer → StarterPlayerScripts → `EstateClient` | LocalScript |

Затем выполните `tools/build_map.lua` в Command Bar: он построит улицу.

## Где что

- `docs/DESIGN.md` — правила игры, экономика, что не проверено.
- `src/server/Content.lua` — все числа баланса.
- `src/shared/Lang.lua` — все тексты на русском и английском.
- `tools/simulate.py` — прогон экономики.

История коммитов восстановлена по записи сессии разработки, поэтому время коммитов — это время выкладки.
