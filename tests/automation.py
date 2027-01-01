import json
import random
import subprocess
import tempfile
from pathlib import Path

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/Bloodpane"


def parse(folder, profiles, playlists):
    a = folder / "automation-profiles.json"
    b = folder / "playlists.json"
    a.write_text(json.dumps(profiles))
    b.write_text(json.dumps(playlists))
    return json.loads(subprocess.check_output([binary, "--mirage-rules", a, b], timeout=10))


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    pair = {"daySource": {"wallpaperID": "/Library/A/"}, "nightSource": {"playlistID": "loop"}}
    profile = {"name": "Desk", "ssid": "Home", "assignments": ["uuid:screen", pair, "odd"]}
    book = {"saved": [{"id": "loop", "items": [{"wallpaperID": "/Library/B/"}, {"wallpaperID": "/Library/C/"}]}]}
    assert parse(root, {"profiles": [profile]}, book) == [
        {"name": "Desk · screen", "wifi": "Home", "display": "screen", "day": "A", "night": "B | C", "minutes": 30}
    ]
    pair["useSameWallpaper"] = True
    assert parse(root, {"profiles": [profile]}, book)[0]["night"] == ""
    assert parse(root, {"profiles": "bad"}, None) == []
    rng = random.Random(47451)
    noise = [None, {}, 0, False, True, -5, [], ["uuid:foo"], "ø", "uuid:", "uuid:abc", {"wallpaperID": 42}]
    rows = []
    for i in range(450):
        source = {"wallpaperID": rng.choice(noise), "playlistID": rng.choice(noise)}
        entry = {"daySource": source, "nightSource": rng.choice(noise), "useSameWallpaper": rng.choice(noise)}
        rows.append({"name": str(i), "ssid": rng.choice(noise), "assignments": [rng.choice(noise), entry, rng.choice(noise)]})
    for row in parse(root, {"profiles": rows + noise}, {"currents": {"1": False}, "saved": noise}):
        assert row["display"] and row["day"] and isinstance(row["wifi"], str)
print("automation import ok")
