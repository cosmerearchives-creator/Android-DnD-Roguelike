"""Approved runtime scope and source fingerprints; never rewrites assets."""
from pathlib import Path
import fnmatch
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / 'godot'
POLICY = ROOT / 'scripts/release_scope_v281.json'
EXTENSIONS = {'.glb', '.png', '.jpg', '.jpeg', '.webp', '.svg', '.tres', '.res', '.tscn', '.gd', '.json', '.ogg', '.mp3', '.wav'}

def policy():
    return json.loads(POLICY.read_text(encoding='utf-8-sig'))

def excluded(relative):
    return any(fnmatch.fnmatchcase(relative, pattern) for pattern in policy()['exclude'])

def assets():
    files = [p for p in (GAME / 'assets').rglob('*') if p.is_file() and p.suffix.lower() in EXTENSIONS and not excluded(p.relative_to(GAME).as_posix())]
    # Companion mobile textures preserve the user's existing phone baseline.
    manifest = GAME / 'mobile_texture_manifest.json'
    if manifest.exists():
        active = {'res://' + p.relative_to(GAME).as_posix() for p in files}
        for source, entry in json.loads(manifest.read_text(encoding='utf-8-sig')).get('textures', {}).items():
            if source.startswith('res://') and not excluded(source.removeprefix('res://')) and (GAME / source.removeprefix('res://')).is_file():
                p = GAME / entry['mobile'].removeprefix('res://')
                if not p.is_file():
                    raise ValueError('Missing original mobile texture: ' + str(p))
                files.append(p)
    return sorted(set(files))

def owner(path):
    relative = path.relative_to(GAME).as_posix().removeprefix('mobile_textures/')
    return 'environment' if relative.startswith(('assets/terrain/', 'assets/ground_cover/', 'generated_ground/')) else 'characters'

def fingerprint(group):
    if group not in policy()['groups']:
        raise ValueError('Retired/unknown active content group: ' + group)
    paths = [p for p in assets() if owner(p) == group]
    if not paths:
        raise ValueError('Empty content group: ' + group)
    sha = hashlib.sha256()
    sha.update(b'forests-approved-active-scope-v281\0')
    sha.update(group.encode())
    for p in [POLICY, ROOT / 'scripts/active_release_scope.py', ROOT / 'scripts/prepare_content_packs_v218.py', GAME / 'addons/mobile_textures/export.gd', GAME / 'mobile_texture_manifest.json']:
        sha.update(p.relative_to(ROOT).as_posix().encode() + b'\0')
        sha.update(p.read_text(encoding='utf-8-sig').encode('utf-8'))
    workflow = (ROOT / '.github/workflows/godot-android.yml').read_text(encoding='utf-8-sig')
    sha.update(re.search(r'\bV=(\d+\.\d+\.\d+)', workflow)[1].encode())
    section = ''
    for raw in (GAME / 'project.godot').read_text(encoding='utf-8-sig').splitlines():
        line = raw.strip()
        if line.startswith('['): section = line
        if section in ('[rendering]', '[importer_defaults]', '[filesystem]') and '=' in line:
            sha.update((section + line).encode())
    for p in paths:
        sha.update(p.relative_to(GAME).as_posix().encode() + b'\0')
        if p.suffix.lower() in {'.svg','.json','.gd','.tscn','.tres'}:
            sha.update(p.read_text(encoding='utf-8-sig').encode('utf-8'))
        else:
            with p.open('rb') as stream:
                while chunk := stream.read(1024 * 1024): sha.update(chunk)
        meta = p.with_suffix(p.suffix + '.import')
        if meta.exists():
            # Exclude generated cache paths and UIDs; preserve actual import settings.
            sha.update(meta.read_text(encoding='utf-8-sig').split('[params]', 1)[-1].encode())
    return sha.hexdigest(), len(paths)
