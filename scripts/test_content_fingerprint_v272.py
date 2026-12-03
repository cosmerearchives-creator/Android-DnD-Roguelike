#!/usr/bin/env python3
"""Regression: installer-only MP3 inclusion must not alter content pack SHA256.

This test is local and offline; the release gate separately compares all
twelve hosted pack URLs, digests and sizes with a verified historical manifest.
"""
import importlib.util
import pathlib

ROOT=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("asset_pack_reuse_v272",ROOT/"scripts/plan_content_reuse_v221.py")
module=importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

path=ROOT/"scripts/prepare_content_packs_v218.py"
original=pathlib.Path.read_bytes
current=original(path)
baseline=original(ROOT/"scripts/content_pack_exporter_baseline_v269.py")
assert baseline!=current,"Expected installer-only music inclusion difference"
assert module.project_import_fingerprint_bytes(module.BASELINE_PROJECT_CONFIG)==module.BASELINE_PROJECT_CONFIG

# Run on the smallest real pack, with its real original source files.
# The versioned script bytes must be identical across the two cases.
actual=module.fingerprint("weapon-animations")
def replaced(self):
    if self==path:return baseline
    return original(self)
pathlib.Path.read_bytes=replaced
try:
    historical=module.fingerprint("weapon-animations")
finally:
    pathlib.Path.read_bytes=original
assert actual==historical, "Installer-only music changes invalidated a real original asset pack"

def unexpected(self):
    if self==path:return current+b"\n# unreviewed content exporter change\n"
    return original(self)
pathlib.Path.read_bytes=unexpected
try:
    try:
        module.fingerprint("weapon-animations")
        raise AssertionError("Unreviewed asset pack exporter change was silently accepted")
    except ValueError as error:
        assert "Content exporter changed" in str(error),str(error)
finally:
    pathlib.Path.read_bytes=original

print("CONTENT_FINGERPRINT_V272_OK original source pack fingerprint unchanged by installer-only music; unexpected changes rejected")
