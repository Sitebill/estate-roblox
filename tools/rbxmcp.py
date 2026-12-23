"""Мини-клиент MCP (stdio) для Roblox Studio.

python rbxmcp.py list
python rbxmcp.py calls.json     [[tool, args], ...]; "@file.lua" в значении = содержимое файла
"""
import json
import os
import queue
import subprocess
import sys
import threading
import time

proc = subprocess.Popen(["cmd.exe", "/c", os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat")],
                        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
inbox = queue.Queue()


def reader():
    for line in proc.stdout:
        try:
            inbox.put(json.loads(line.decode("utf-8")))
        except ValueError:
            pass


threading.Thread(target=reader, daemon=True).start()
next_id = 0


def send(msg):
    proc.stdin.write((json.dumps(msg) + "\n").encode("utf-8"))
    proc.stdin.flush()


def request(method, params, timeout=150):
    global next_id
    next_id += 1
    send({"jsonrpc": "2.0", "id": next_id, "method": method, "params": params})
    end = time.time() + timeout
    while time.time() < end:
        try:
            msg = inbox.get(timeout=1)
        except queue.Empty:
            continue
        if msg.get("id") == next_id and "method" not in msg:
            return msg
    return {"error": "timeout " + method}


request("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                       "clientInfo": {"name": "script-client", "version": "1.0"}})
send({"jsonrpc": "2.0", "method": "notifications/initialized"})
for _ in range(30):  # Studio подключается к прокси не сразу
    r = request("tools/call", {"name": "list_roblox_studios", "arguments": {}}, 20)
    if '"id"' in json.dumps(r.get("result", {})).replace("\\", ""):
        break
    time.sleep(2)

sys.stdout.reconfigure(encoding="utf-8")
if sys.argv[1] == "list":
    for t in request("tools/list", {})["result"]["tools"]:
        props = t.get("inputSchema", {}).get("properties", {})
        print(f"## {t['name']}({', '.join(props)}): {t.get('description', '')[:300]}")
else:
    base = os.path.dirname(os.path.abspath(sys.argv[1]))
    with open(sys.argv[1], encoding="utf-8") as f:
        calls = json.load(f)
    for name, args in calls:
        for k, v in args.items():
            if isinstance(v, str) and v.startswith("@"):
                with open(os.path.join(base, v[1:]), encoding="utf-8") as src:
                    args[k] = src.read()
        reply = request("tools/call", {"name": name, "arguments": args})
        result = reply.get("result")
        if result is None:
            print(f"--- {name}: ERROR {reply.get('error')}")
            continue
        print(f"--- {name}{' (isError)' if result.get('isError') else ''}")
        for i, c in enumerate(result.get("content", [])):
            if c.get("type") == "text":
                print(c["text"][:6000])
            elif c.get("type") == "image":
                import base64
                ext = c.get("mimeType", "image/png").split("/")[-1]
                path = os.path.join(base, f"{name}_{int(time.time())}_{i}.{ext}")
                with open(path, "wb") as out:
                    out.write(base64.b64decode(c["data"]))
                print("image:", path)
proc.kill()
