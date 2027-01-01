import json
import random
import subprocess
from pathlib import Path

binary = Path(__file__).resolve().parents[1] / "Bloodpane.app/Contents/MacOS/BloodpaneAssistant"
context = dict(
    windows=[
        dict(id=7, app="Editor", appID="org.example.Editor", title="Budget"),
        dict(id=8, app="Editor", appID="org.example.Editor", title="Project — 猫"),
        dict(id=20, app="Browser", appID="org.example.Browser", title="News"),
    ],
    focused=7,
    shortcuts={"move_left": "Y", "left": "H"},
    profiles=["Writing"],
    activities=[dict(name="Work", active=True),dict(name="Reading", active=False)],
    actions=["quit","left","right","move_left","move_right","widen","narrow","next_activity","send_next","overview","toggle_pair","toggle_native_opacity"],
    preferNativeOpacity=False,
)

def preview(prompt):
    payload = json.dumps(dict(context, prompt=prompt))
    return json.loads(subprocess.check_output([binary],input=payload,text=True,timeout=10))

def check(prompt, tool, **arguments):
    result = preview(prompt)
    assert result["operation"] == {"name":tool,"arguments":arguments}, (prompt,result)
    assert result["focused"] == 7

check("Open the window inspector","window_tools",action="open")
check("Make this window a bit wider","command",action="widen")
check("Please focus the window to the left","command",action="left")
check("Switch to the next activity","command",action="next_activity")
check("Move this window to the next monitor","command",action="send_next")
check("Please move this window left","command",action="move_left")
check("Move Browser left","window_tools",action="adjust",adjustment="move_left",id=20)
check("Make Browser wider","window_tools",action="adjust",adjustment="widen",id=20)
check("Stack Browser below","window_tools",action="adjust",adjustment="stack_below",id=20)
check("Focus Project — 猫","focus",window_id=8)
check("Focus window 20","focus",window_id=20)
check("Pair with Browser","pair_with",window_id=20)
check("Set pair split to 60/40","set_pair_split",percent=60)
check("Set Editor opacity to 65%","set_app_rule",app="org.example.Editor",opacity=65)
check("Set Editor width to default","set_app_rule",app="org.example.Editor",width=None)
check("Always float Browser by title","window_tools",action="save_rule",id=20,mode="float",match="title")
check("Stash this window","window_tools",action="scratch",id=7)
check("Enable native transparency","command",action="toggle_native_opacity")
check("Restore layout writing","window_tools",action="restore_profile",name="Writing")
check("Set layout Writing trigger to Wi-Fi","window_tools",action="set_trigger",trigger="wifi",name="Writing")
check("Rename activity Work to Desk","rename_activity",name="Work",new_name="Desk")
check("Send Browser to activity Reading","send_to_activity",window_id=20,name="Reading")
check("Switch to Work","switch_activity",name="Work")
check("Set shortcut move left to F6","set_shortcut",action="move_left",key="F6")
check("Exclude left in Editor","window_tools",action="exclude",id=7,shortcut="left")
check("Set mouse Hyper to back","set_mouse_hyper",button="back")
check("Set swipe gesture to 4 fingers","set_swipe_gesture",fingers="four")
for prompt in ["Don't float this window","Focus Editor","Float window 500","Set Editor width to 100%","Set pair split to 60/50","Pair with window 7","Delete layout Unknown","Quit","List windows"]:
    assert "error" in preview(prompt), prompt
rng = random.Random(981)
for i in range(40):
    name = "Desk " + "".join(rng.choices('abc猫𐐷"🩸\\-9ø',k=12))
    check(f"Save layout {name}","window_tools",action="save_profile",name=name)
