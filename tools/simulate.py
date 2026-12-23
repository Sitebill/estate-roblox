"""Обновляет Content в Studio и печатает прогон экономики. Запуск: python -I tools/simulate.py <studio_id>"""
import json
import pathlib
import subprocess
import sys
import tempfile

root = pathlib.Path(__file__).resolve().parent.parent
studio = sys.argv[1]


def call(code):
    return ["execute_luau", {"studio_id": studio, "datamodel_type": "Edit", "code": code}]


content = (root / "src/server/Content.lua").read_text(encoding="utf-8")
calls = [
    call(f'game.ServerScriptService.Estate.Content.Source = [==[\n{content}]==] return "content ok"'),
    call((root / "tools/simulate_economy.lua").read_text(encoding="utf-8")),
]
with tempfile.TemporaryDirectory() as tmp:
    path = pathlib.Path(tmp) / "calls.json"
    path.write_text(json.dumps(calls), encoding="utf-8")
    subprocess.run([sys.executable, "-I", str(root / "tools/rbxmcp.py"), str(path)], check=True, timeout=120)
