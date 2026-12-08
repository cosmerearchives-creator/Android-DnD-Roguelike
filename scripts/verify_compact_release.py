"""Exercise real compact-installer bootstrap and mounted native gameplay."""
from pathlib import Path
import os
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='foh-published-game-') as temporary:
    folder = Path(temporary)
    env = os.environ.copy()
    env.update(APPDATA=str(folder / 'Roaming'), LOCALAPPDATA=str(folder / 'Local'), XDG_DATA_HOME=str(folder / 'xdg'), FOH_TEST_PC='1', FOH_TEST_MOBILE_STARTUP='0', FOH_PACK_DIST=str(ROOT / 'dist'))
    command = [os.environ.get('GODOT', 'godot'), '--headless', '--main-pack', str(ROOT / 'dist/Forests-of-Hell-PC.pck'), '--script', str(ROOT / 'scripts/ci_active_pack_mount.gd')]
    result = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf-8', errors='replace', timeout=900)
    print(result.stdout)
    print('COMPACT_PACKAGED_GATE_EXIT', result.returncode, flush=True)
    if result.returncode != 0 or 'ACTIVE_RELEASE_PACKAGED_GAMEPLAY_OK failures=[]' not in result.stdout or re.search(r'SCRIPT ERROR|Parse Error|Assertion failed|ACTIVE_PACK_FAIL', result.stdout):
        raise SystemExit('Compact installed-game gate failed')
print('COMPACT_RELEASE_PLAYTHROUGH_OK')
