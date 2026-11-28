"""Run versioned Godot smoke suite with hard per-test timeouts and error audit."""
import os,subprocess
from pathlib import Path
root=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
exe=r"G:\ChatGPT Projects\Dungeon Crawler PC\.tools\Godot_v4.5.1-stable_win64_console.exe"
names=["creator_workshop_smoke","creator_v204_scale_smoke","creator_v205_ui_smoke",
"creator_preview_smoke","creator_camera_controls_smoke","creator_psd_theme_smoke",
"character_appearance_smoke","appearance_head_fit_smoke","appearance_xyz_ui_smoke",
"appearance_style_switch_smoke","hair_color_smoke","ear_appearance_smoke",
"inventory_desktop_layout_smoke","display_camera_persistence_smoke",
"pc_update_smoke","pc_platform_smoke","inventory_pause_and_blend_smoke"]
env=dict(os.environ);env["FOH_TEST_PC"]="1"
bad=[]
for name in names:
    try:
        run=subprocess.run([exe,"--headless","--path",str(root/"godot"),
            "--script","res://tests/"+name+".gd"],capture_output=True,
            text=True,timeout=30,env=env,errors="replace")
    except subprocess.TimeoutExpired:
        bad.append(name+": timeout")
        print("TEST",name,"TIMEOUT",flush=True);continue
    output=(run.stdout or "")+"\n"+(run.stderr or "")
    errors=[line for line in output.splitlines()
        if "SCRIPT ERROR:" in line or "ERROR:" in line or "Parse Error:" in line]
    ok=run.returncode==0 and "SCRIPT ERROR" not in output and "Assertion failed" not in output
    if not ok:bad.append(name+" return "+str(run.returncode))
    print("TEST",name,"PASS" if ok else "FAIL","exit",run.returncode,
          "renderer_errors",len(errors),flush=True)
    if not ok:print("\n".join(output.splitlines()[-15:]),flush=True)
print("TOTAL",len(names),"FAILED",len(bad),"LIST",bad,flush=True)
raise SystemExit(1 if bad else 0)
