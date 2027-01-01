import json
import random
import subprocess
import tempfile
from pathlib import Path

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/Bloodpane"


def ask(folder, **query):
    run = subprocess.run([binary, "--library", str(folder), json.dumps(query)], stdout=subprocess.PIPE, timeout=20, check=True)
    return json.loads(run.stdout)


def add(root, name, project, *files):
    folder = root / name
    folder.mkdir()
    (folder / "project.json").write_bytes(project if isinstance(project, bytes) else json.dumps(project).encode())
    for file in files:
        (folder / file).parent.mkdir(parents=True, exist_ok=True)
        (folder / file).write_bytes(b"x")


with tempfile.TemporaryDirectory() as temp:
    root = Path(temp).resolve()
    add(root, "1", {"title": " Ärger 10 ", "type": "Video", "file": "a.mp4", "preview": "p.jpg", "tags": ["Anime", 4, None], "contentrating": "Mature", "version": "3"}, "a.mp4", "p.jpg")
    add(root, "2", b"\xef\xbb\xbf" + json.dumps({"title": "arger 9", "type": "video", "file": "b.WEBM", "tags": None}).encode(), "b.WEBM")
    add(root, "3", {"title": "Scene", "type": "scene", "file": "scene.json", "tags": ["Unspecified"]})
    add(root, "4", {"title": "Gone", "type": "video", "file": "missing.mp4"})
    add(root, "5", {"title": "Escape", "type": "video", "file": "../1/a.mp4"})
    add(root, "6", {"title": 12, "type": "web", "file": "index.html", "preview": "../1/p.jpg"})
    add(root, "7", b"{broken")
    add(root, "8", b"[1,2]")
    add(root, "9", {"file": "clips/c.mov", "type": "video"}, "clips/c.mov")
    (root / "loose.txt").write_text("x")
    everything = {w["id"]: w for w in ask(root, type="all")}
    assert sorted(everything) == ["1", "2", "3", "6", "9"]
    assert everything["1"]["title"] == "Ärger 10" and everything["1"]["tags"] == ["Anime"] and everything["1"]["state"] == "ready"
    assert everything["1"]["preview"] == str(root / "1/p.jpg")
    assert everything["2"]["state"] == "convert" and everything["2"]["rating"] == "Everyone"
    assert everything["3"]["state"] == "unsupported" and everything["3"]["tags"] == []
    assert everything["6"]["title"] == "6" and "preview" not in everything["6"]
    assert everything["9"]["title"] == "9"
    assert [w["id"] for w in ask(root, type="ready")] == ["9", "2", "1"]
    assert [w["id"] for w in ask(root, type="all", search="arger")] == ["2", "1"]
    assert [w["id"] for w in ask(root, type="all", search="anime ÄRG")] == ["1"]
    assert [w["id"] for w in ask(root, type="all", rating="mature")] == ["1"]
    assert [w["id"] for w in ask(root, type="scene")] == ["3"]
    assert ask(root, search="nothing here") == [] and ask(root / "absent") == []

rng = random.Random(90210)
with tempfile.TemporaryDirectory() as temp:
    root = Path(temp).resolve()
    junk = [None, 3, -1.5, True, [], {}, ["a", {}], "", " ", "..", "/", "a.mp4", "x/../../a.mp4", "🩸.webm", "\u0000", "video", "VIDEO", "scene", "%@ %n", "x" * 3000]
    for n in range(300):
        keys = ["title", "type", "file", "preview", "tags", "contentrating", "general", "version"]
        data = json.dumps({k: rng.choice(junk) for k in keys if rng.random() < 0.85}).encode()
        if rng.random() < 0.3 and data:
            at = rng.randrange(len(data))
            data = data[:at] + bytes([rng.randrange(256)]) + data[at + rng.randrange(3):]
        add(root, f"r{n}", data, "a.mp4", "🩸.webm")
    for item in ask(root, type="all"):
        assert item["title"] and item["state"] in ("ready", "convert", "unsupported") and isinstance(item["tags"], list)
        for key in ("file", "preview"):
            if key in item:
                assert Path(item[key]).resolve().is_relative_to(Path(item["folder"]))

print("library ok")
