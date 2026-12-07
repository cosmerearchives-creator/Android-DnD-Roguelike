"""Portable release checks for the approved native-origin game, with isolated saves."""
from pathlib import Path
import os
import re
import subprocess
import tempfile
import sys

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT', 'godot')
CASES = [
    ('rules', 'tests/condition_action_v257_smoke.gd', 'CONDITION_ACTION', 'pc'),
    ('native-assets', 'tests/goblin_asset_gate.gd', 'GOBLIN_ASSET_GATE_RESULT failures=[]', 'pc'),
    ('target-hide', 'tests/cursor_hide_smoke.gd', 'CURSOR_HIDE_RESULT failures=[]', 'pc'),
    ('bounty', 'tests/goblin_bounty_flow.gd', 'GOBLIN_BOUNTY_FLOW_RESULT failures=[]', 'pc'),
    ('integration', 'tests/continuation_validation.tscn', 'CONTINUATION_RESULT failures=[]', 'pc'),
    ('inventory', 'tests/inventory_equipment_refactor_smoke.tscn', 'INVENTORY_EQUIPMENT_REFACTOR_RESULT failures=[]', 'pc'),
    ('rest', 'tests/rest_recovery_refactor_smoke.tscn', 'REST_RECOVERY_REFACTOR_RESULT failures=[]', 'pc'),
    ('clock', 'tests/clock_lighting_refactor_smoke.tscn', 'CLOCK_LIGHTING_REFACTOR_RESULT failures=[]', 'pc'),
    ('motion', 'tests/motion_camera_refactor_smoke.tscn', 'MOTION_CAMERA_REFACTOR_RESULT failures=[]', 'pc'),
    ('scenery', 'tests/scenery_stream_refactor_smoke.gd', 'SCENERY_STREAM_REFACTOR_RESULT failures=[]', 'pc'),
    ('abilities', 'tests/abilities_refactor_smoke.tscn', 'ABILITIES_REFACTOR_RESULT failures=[]', 'pc'),
    ('terrain-phone', 'tests/generic_ground_v277_smoke.gd', 'GENERIC_GROUND', 'mobile'),
    ('updates', 'tests/pc_update_smoke.gd', 'PC_UPDATE_AND_LOADING_SMOKE_OK', 'pc'),
    ('download-resume', 'tests/content_download_resume_v229_smoke.gd', 'CONTENT_DOWNLOAD_V229_OK', 'pc'),
]

def run(name, resource, marker, mode, args=()):
    with tempfile.TemporaryDirectory(prefix='foh-' + name + '-') as directory:
        path = Path(directory)
        env = os.environ.copy()
        env.update(APPDATA=str(path / 'Roaming'), LOCALAPPDATA=str(path / 'Local'), XDG_DATA_HOME=str(path / 'xdg'), FOH_TEST_PC='1' if mode == 'pc' else '0', FOH_TEST_MOBILE_STARTUP='1' if mode == 'mobile' else '0')
        command = [GODOT, '--headless', '--path', str(ROOT / 'godot'), '--quit-after', '900']
        if resource.endswith('.gd'): command.append('--script')
        command.append('res://' + resource)
        if args: command += ['--', *args]
        result = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf-8', errors='replace', timeout=150)
        if result.returncode != 0 or marker not in result.stdout or re.search(r'SCRIPT ERROR|Parse Error|Assertion failed|_FAIL(?:ED)?\b', result.stdout):
            print(result.stdout)
            raise RuntimeError('Baseline gate failed: ' + name)
        print('CURRENT_BASELINE_OK', name, flush=True)

if __name__ == '__main__':
    selected = sys.argv[1:]
    for case in CASES:
        if not selected or case[0] in selected: run(*case)
    if not selected or 'full-game' in selected:
        for character in ('shifter', 'gnome'):
            run('full-' + character, 'tests/full_restored_gameplay_character_flow_local.gd', 'RESTORED_GAMEPLAY_PASS ' + character, 'pc', ['--character=' + character])
    print('CURRENT_BASELINE_SUITE_OK', flush=True)
