from pathlib import Path
import os, subprocess, time, sys
root=Path(r'G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource')
game=root/'godot'
qa=Path(r'G:\ChatGPT Projects\Forests of Hell\Workflow Pipeline QA')
sandbox=qa/'v226-isolated-appdata'
sandbox.mkdir(parents=True,exist_ok=True)
godot=Path(r'G:\ChatGPT Projects\Dungeon Crawler PC\.tools\Godot_v4.5.1-stable_win64_console.exe')
env=os.environ.copy()
env['APPDATA']=str(sandbox)
env['FOH_TEST_PC']='1'
cases=[
('weapon_grip_v222_smoke','WEAPON_GRIP_V222_OK',20),
('wrist_pan_skin_v223_smoke','WRIST_PAN_SKIN_V223_OK',40),
('fitting_presets_ui_v224_smoke','FITTING_PRESETS_UI_V224_OK',40),
('male_fullmap_v225_smoke','MALE_FULLMAP_V225_OK',40),
('grip_ear_uv_v225_smoke','V225_GRIP_EAR_UV_OK',40),
('creator_gender_v225_smoke','CREATOR_GENDER_V225_OK',40),
('modular_heads_v226_smoke','MODULAR_HEADS_V226_OK',40),
('inventory_square_mobile_v221_smoke','INVENTORY_MOBILE_SQUARE_V221_OK',40),
]
npass=0
for name,marker,timeout in cases:
    print('RUN',name,flush=True)
    localenv=env.copy()
    if name.startswith('inventory_square_mobile'):localenv.pop('FOH_TEST_PC',None)
    p=subprocess.Popen([str(godot),'--headless','--path',str(game),'--script',f'res://tests/{name}.gd'],env=localenv,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,errors='replace')
    try:
        output,_=p.communicate(timeout=timeout)
        ok=p.returncode==0 and marker in output and not any(x in output for x in ['SCRIPT ERROR','Parse Error','Assertion failed'])
    except subprocess.TimeoutExpired:
        subprocess.run(['taskkill','/T','/F','/PID',str(p.pid)],capture_output=True,text=True,timeout=10)
        output='TIMEOUT after '+str(timeout)+'s'
        ok=False
    logfile=qa/f'v226_regression_{name}.log'
    logfile.write_text(output,encoding='utf-8')
    print(('PASS' if ok else 'FAIL'),name,'exit=',p.returncode, 'log=',logfile,flush=True)
    if not ok:print(output[-2500:],flush=True)
    else:npass+=1
print('V226_ISOLATED_REGRESSION_RESULT',npass,'/',len(cases),flush=True)
sys.exit(0 if npass==len(cases) else 1)
