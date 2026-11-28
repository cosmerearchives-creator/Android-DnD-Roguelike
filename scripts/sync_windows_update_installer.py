"""Embed the reviewed Windows installer script in the exported Godot updater.

The source PowerShell script remains independently testable on Windows.
"""
from pathlib import Path
root = Path(__file__).resolve().parent.parent
script = (root / "scripts/windows-update-installer.ps1").read_text(encoding="utf-8")
file = root / "godot/pc_release_updates.gd"
gd = file.read_text(encoding="utf-8")
mark = 'func _installer_script() -> String:\n\treturn """\n'
assert gd.count(mark) == 1, "Windows installer function must occur exactly once"
start = gd.index(mark)
assert gd[start:].count('"""') == 2, "Expected a single embedded PowerShell string"
new = gd[:start] + mark + script.replace("\\", "\\\\").rstrip("\n") + '\n"""\n'
file.write_text(new, encoding="utf-8")
print("Windows installer synced into Godot: %d PowerShell lines" % len(script.splitlines()))
