"""Переносит исходники в открытое место Studio. Запуск: python -I tools/sync.py <studio_id>"""
import json
import pathlib
import subprocess
import sys
import tempfile

root = pathlib.Path(__file__).resolve().parent.parent
rbxmcp = root / "tools" / "rbxmcp.py"
studio = sys.argv[1]
SCRIPTS = [  # файл, родитель (выражение Luau), имя, класс
    ("src/shared/Lang.lua", "game.ReplicatedStorage", "Lang", "ModuleScript"),
    ("src/server/Content.lua", "estate", "Content", "ModuleScript"),
    ("src/server/Progress.lua", "estate", "Progress", "ModuleScript"),
    ("src/server/World.lua", "estate", "World", "ModuleScript"),
    ("src/server/DealService.server.lua", "estate", "DealService", "Script"),
    ("src/client/Game.client.lua", "game.StarterPlayer.StarterPlayerScripts", "EstateClient", "LocalScript"),
]


def call(code):
    return ["execute_luau", {"studio_id": studio, "datamodel_type": "Edit", "code": code}]


calls = []
for file, parent, name, cls in SCRIPTS:
    source = (root / file).read_text(encoding="utf-8")
    assert "]==]" not in source
    calls.append(call(f"""
local estate = game.ServerScriptService:FindFirstChild("Estate") or Instance.new("Folder")
estate.Name, estate.Parent = "Estate", game.ServerScriptService
local parent = {parent}
local s = parent:FindFirstChild("{name}") or Instance.new("{cls}")
s.Name, s.Parent = "{name}", parent
s.Source = [==[
{source}]==]
return "{name}: " .. #s.Source
"""))

calls.append(call((root / "tools/build_map.lua").read_text(encoding="utf-8")))  # после Content

with tempfile.TemporaryDirectory() as tmp:
    path = pathlib.Path(tmp) / "calls.json"
    path.write_text(json.dumps(calls), encoding="utf-8")
    subprocess.run([sys.executable, "-I", str(rbxmcp), str(path)], check=True, timeout=120)
