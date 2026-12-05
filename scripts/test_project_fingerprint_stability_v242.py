#!/usr/bin/env python3
"""Release guard: viewport/orientation changes must never invalidate imported PCKs."""
import importlib.util
import pathlib
import subprocess

root=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("pack_reuse",root/"scripts/plan_content_reuse_v221.py")
module=importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

baseline=module.BASELINE_PROJECT_CONFIG
committed=subprocess.check_output(["git","-C",str(root),"show","HEAD:godot/project.godot"])
assert module.project_import_fingerprint_bytes(committed)==baseline, (
    "Display-only changes incorrectly invalidated historical content")
alternative=baseline.replace(b"window/handheld/orientation=1",b"window/handheld/orientation=0")
alternative=alternative.replace(b"window/size/viewport_width=720",b"window/size/viewport_width=1280")
alternative=alternative.replace(b"window/size/viewport_height=1280",b"window/size/viewport_height=720")
assert module.project_import_fingerprint_bytes(alternative)==baseline
# Godot 4.5 writes its default feature declaration when opening the project;
# the baseline implicitly used that same feature set. Reuse historical packs.
implicit_45=alternative.replace(b'run/main_scene="res://front_menu.tscn"',
    b'run/main_scene="res://front_menu.tscn"\nconfig/features=PackedStringArray("4.5")')
assert module.project_import_fingerprint_bytes(implicit_45)==baseline
# Any changed or additional engine feature still invalidates imported content.
for features in [b'PackedStringArray("4.6")',b'PackedStringArray("4.5", "GL Compatibility")',
                 b'PackedStringArray("4.5", "new_custom_feature")']:
    changed_features=implicit_45.replace(b'PackedStringArray("4.5")',features)
    assert module.project_import_fingerprint_bytes(changed_features)!=baseline, (
        "Changed/additional engine features must invalidate old content")
# Non-content changes elsewhere in project.godot also must not invalidate PCKs.
alternative+=b'\n[input]\nquick_menu={"deadzone":0.5}\n'
assert module.project_import_fingerprint_bytes(alternative)==baseline
changed=alternative.replace(b'renderer/rendering_method="gl_compatibility"',
                            b'renderer/rendering_method="gl_compatibility_DIFFERENT"')
assert module.project_import_fingerprint_bytes(changed)!=baseline, (
    "Real rendering/import setting changes must invalidate content")
print("DISPLAY_ONLY_FINGERPRINT_V242_OK unchanged source preserved, rendering changes invalidate")
