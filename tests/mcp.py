import json
import random
import subprocess
from pathlib import Path

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/Bloodpane"
rng = random.Random(734)
ids = ["".join(rng.choices('abc🩸"\\\nø', k=rng.randrange(40))) for _ in range(100)]
requests = [
    {"id": 1, "method": "initialize", "params": {"protocolVersion": "2025-11-25"}},
    {"method": "notifications/initialized"},
    {"id": 2, "method": "tools/list"},
    {"id": 3, "method": "unknown"},
    {"id": 4, "method": "tools/call", "params": {}},
    *[{"id": value, "method": "ping"} for value in ids],
]
lines = [json.dumps(dict(jsonrpc="2.0", **req), ensure_ascii=False) for req in requests]
wire = "\n{invalid}\r\n" + "\n".join(lines) + "\n"
run = subprocess.run([binary, "--mcp"], input=wire, text=True, stdout=subprocess.PIPE, timeout=10, check=True)
bad, init, catalog, unknown, missing, *pings = map(json.loads, run.stdout.splitlines())
assert bad["error"]["code"] == -32700
assert init["result"]["protocolVersion"] == "2025-11-25"
assert [tool["name"] for tool in catalog["result"]["tools"]] == ["layout", "focus", "command", "set_opacity", "remove_floating_app", "set_column_width", "set_animation_duration", "set_scroll_sensitivity", "set_shortcut", "set_swipe_gesture", "set_mouse_hyper", "pair_with", "set_pair_split", "set_app_rule", "create_activity", "switch_activity", "rename_activity", "delete_activity", "send_to_activity", "list_wallpapers", "set_wallpaper", "set_wallpaper_favorite", "set_wallpaper_options", "add_wallpaper", "remove_wallpaper", "wallpaper_rules", "static_wallpapers", "bloodpane_assistant", "window_tools"]
schemas = {t["name"]: t["inputSchema"] for t in catalog["result"]["tools"]}
assert schemas["set_opacity"]["properties"]["percent"] == {"type": "integer", "minimum": 0, "maximum": 100, "multipleOf": 5}
assert schemas["set_column_width"]["properties"]["percent"] == {"type": "integer", "minimum": 35, "maximum": 95, "multipleOf": 5}
assert schemas["set_animation_duration"]["properties"]["milliseconds"] == {"type": "integer", "minimum": 0, "maximum": 450, "multipleOf": 30}
assert schemas["set_scroll_sensitivity"]["properties"]["percent"] == {"type": "integer", "minimum": 25, "maximum": 300, "multipleOf": 25}
assert {"open_settings", "toggle_default_carousel", "toggle_live_background", "request_accessibility", "quit", "undo", "toggle_open_at_login", "overview", "previous_window", "open_shortcuts", "reset_shortcuts", "toggle_pinch", "toggle_reverse_scroll", "toggle_reverse_swipe", "choose_wallpaper", "toggle_wallpaper"} <= set(schemas["command"]["properties"]["action"]["enum"])
assert set(schemas["set_shortcut"]["required"]) == {"action", "key"}
assert len(schemas["set_shortcut"]["properties"]["action"]["enum"]) == 28
assert schemas["set_swipe_gesture"]["properties"]["fingers"] == {"type": "string", "enum": ["off", "three", "four"]}
assert schemas["set_mouse_hyper"]["properties"]["button"] == {"type": "string", "enum": ["off", "back", "forward"]}
assert schemas["pair_with"]["properties"]["window_id"] == {"type": "integer"}
assert schemas["set_pair_split"]["properties"]["percent"] == {"type": "integer", "minimum": 20, "maximum": 80, "multipleOf": 5}
assert schemas["set_app_rule"]["required"] == ["app"]
assert schemas["set_app_rule"]["properties"] == {"app": {"type": "string"}, "width": {"type": ["integer", "null"], "minimum": 35, "maximum": 95, "multipleOf": 5}, "opacity": {"type": ["integer", "null"], "minimum": 0, "maximum": 100, "multipleOf": 5}, "display": {"type": ["string", "null"]}, "floating": {"type": "boolean"}}
assert schemas["rename_activity"]["required"] == ["name", "new_name"]
assert schemas["send_to_activity"]["required"] == ["name", "window_id"]
assert schemas["switch_activity"]["properties"] == {"name": {"type": "string"}}
assert schemas["set_wallpaper"]["required"] == ["id"]
assert schemas["set_wallpaper"]["properties"]["id"]["type"] == ["string", "null"]
assert schemas["set_wallpaper_options"]["properties"]["volume"] == {"type": "integer", "minimum": 0, "maximum": 100, "multipleOf": 5}
assert schemas["list_wallpapers"]["properties"]["type"]["enum"] == ["ready", "all", "video", "scene", "web"]
for key in ("t3Theme", "hermesTheme", "tmuxTheme", "legcordTheme", "braveTheme", "chromiumTheme", "zedTheme", "sketchyTheme", "paneruTheme", "claudeTheme"):
    assert schemas["wallpaper_rules"]["properties"][key] == {"type": "boolean"}
assert schemas["wallpaper_rules"]["properties"]["action"]["enum"] == ["list", "open", "request_wifi", "open_themes", "reapply", "import", "save", "delete", "options"]
assert schemas["wallpaper_rules"]["properties"]["sceneFPS"]["enum"] == [30, 60]
assert schemas["static_wallpapers"]["properties"]["slot"]["maximum"] == 4
assert unknown["error"]["code"] == -32601
assert missing["error"]["code"] == -32602
assert [p["id"] for p in pings] == ids
assert all(p["result"] == {} for p in pings)

assert "scratchpad" in schemas["set_shortcut"]["properties"]["action"]["enum"]
assert "solar" in schemas["wallpaper_rules"]["properties"]["phase"]["enum"]
assert schemas["wallpaper_rules"]["properties"]["nightMinutes"]["maximum"] == 1440
assert "set_trigger" in schemas["window_tools"]["properties"]["action"]["enum"]
