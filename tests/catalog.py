import json
import subprocess
import tempfile
import time
from pathlib import Path

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/Bloodpane"
library = Path.home() / "Library/Application Support/Bloodpane/Wallpapers"


def search(key):
    requests = [
        dict(id=1, method="initialize", params=dict(protocolVersion="2025-11-25")),
        dict(method="notifications/initialized"),
        dict(id=2, method="tools/call", params=dict(name="list_wallpapers", arguments=dict(type="all", search=key))),
    ]
    wire = "".join(json.dumps(dict(jsonrpc="2.0", **req)) + "\n" for req in requests)
    reply = subprocess.run([binary, "--mcp"], input=wire, text=True, capture_output=True, check=True, timeout=5)
    result = json.loads(reply.stdout.splitlines()[-1])["result"]
    assert not result.get("isError"), result
    return [row["title"] for row in json.loads(result["content"][0]["text"])["wallpapers"]]


def expect(key, titles):
    end = time.monotonic() + 4
    while True:
        result = search(key)
        if result == titles:
            return
        assert time.monotonic() < end, (result, titles)
        time.sleep(0.1)


with tempfile.TemporaryDirectory(dir=library, prefix="BloodpaneCatalogTest") as tmp:
    folder = Path(tmp)
    key = folder.name
    project = folder / "project.json"
    expect(key, [])
    for title in ["First", "Other", "Replaced"]:
        pending = folder / "pending"
        pending.write_text(json.dumps(dict(title=title, type="web", file="index.html")))
        pending.replace(project)
        expect(key, [title])
    project.write_text("{")
    expect(key, [])
    project.write_text(json.dumps(dict(title="Recovered", type="web", file="index.html")))
    expect(key, ["Recovered"])
expect(key, [])
print("Live catalog creation, replacement, invalidation, recovery and deletion passed")
