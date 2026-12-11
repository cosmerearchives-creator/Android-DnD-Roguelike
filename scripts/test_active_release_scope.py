"""Check retirement policy and owner-specific invalidation without real asset edits."""
from pathlib import Path
import json
import tempfile
import active_release_scope as scope

actual = scope.assets()
relative = {p.relative_to(scope.GAME).as_posix() for p in actual}
assert 'assets/quest_creatures/ironclaw_queen.glb' in relative
assert 'assets/quest_creatures/razorclaw.glb' in relative
assert not any(scope.excluded(p) for p in relative)
assert not any(p.startswith(('assets/weapons/', 'assets/appearance/')) for p in relative)
assert 'assets/campfire/campfire_animated.glb' in relative  # used by the hub campsite
assert 'assets/sewer_boss/hob_boss.glb' in relative
assert {scope.owner(p) for p in actual} == {'characters', 'environment'}
original = scope.ROOT, scope.GAME, scope.POLICY
with tempfile.TemporaryDirectory() as temporary:
    root = Path(temporary)
    scope.ROOT, scope.GAME, scope.POLICY = root, root / 'godot', root / 'scripts/release_scope_v281.json'
    files = {
        'scripts/release_scope_v281.json': original[2].read_text(),
        'scripts/active_release_scope.py': 'fixture exporter policy',
        'scripts/prepare_content_packs_v218.py': 'fixture pack layout',
        '.github/workflows/godot-android.yml': 'V=4.5.1',
        'godot/project.godot': '[rendering]\nrenderer/rendering_method="gl_compatibility"',
        'godot/addons/mobile_textures/export.gd': 'fixture mobile policy',
        'godot/mobile_texture_manifest.json': '{"textures":{}}',
        'godot/assets/quest_creatures/guard.glb': 'fixture native source bytes',
        'godot/assets/terrain/ground.glb': 'fixture terrain source bytes',
        'godot/assets/weapons/retired.glb': 'fixture retired bytes',
    }
    for name, text in files.items():
        p = root / name; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(text)
    before = {g: scope.fingerprint(g)[0] for g in ('characters', 'environment')}
    (scope.GAME / 'world.gd').write_text('unrelated gameplay change')
    assert scope.fingerprint('characters')[0] == before['characters']
    (scope.GAME / 'assets/weapons/retired.glb').write_text('changed retired source')
    assert scope.fingerprint('characters')[0] == before['characters']
    (scope.GAME / 'assets/quest_creatures/guard.glb').write_text('changed approved source')
    assert scope.fingerprint('characters')[0] != before['characters']
    assert scope.fingerprint('environment')[0] == before['environment']
    (scope.GAME / 'assets/terrain/ground.glb.import').write_text('[params]\nmeshes/force_disable_compression=true')
    assert scope.fingerprint('environment')[0] != before['environment']
scope.ROOT, scope.GAME, scope.POLICY = original
print('ACTIVE_RELEASE_SCOPE_OK retired assets excluded; current owners and import changes invalidate; gameplay does not')
