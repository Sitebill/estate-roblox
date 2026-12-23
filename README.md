# estate-roblox — «Город сделок»

Симулятор риелтора для Roblox. Прототип.

## Этапы

1. Первый прототип: диалоги, осмотр квартиры и сделка

## Как запустить

Откройте пустое место (Baseplate) в Roblox Studio с включённым MCP-сервером и выполните при остановленной игре:

```
python -I tools/sync.py <studio_id>
```

Скрипт переносит исходники в место и строит карту. Список studio_id даёт инструмент `list_roblox_studios`.
`tools/rbxmcp.py` рассчитан на Windows (запускает `%LOCALAPPDATA%\Roblox\mcp.bat`).
