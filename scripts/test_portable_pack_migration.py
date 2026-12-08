"""Cross-host pack reuse gate: unchanged assets reuse; changed assets fail closed."""
from pathlib import Path
import subprocess
import tempfile
from plan_content_reuse_v221 import same_committed_pack_inputs, PACK_INPUT_PATHS

def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args],
                                   stderr=subprocess.DEVNULL, text=True).strip()

with tempfile.TemporaryDirectory(prefix="foh-pack-migration-gate-") as dirname:
    root=Path(dirname)
    git(root, "init", "-q")
    git(root, "config", "user.name", "Local Gate")
    git(root, "config", "user.email", "gate@example.invalid")
    for rel in PACK_INPUT_PATHS:
        if rel.endswith(".gd") or rel.endswith(".json") or rel.endswith("project.godot"):
            path=root/rel
            path.parent.mkdir(parents=True,exist_ok=True)
            path.write_text("original import rules\n",encoding="utf-8")
    asset=root/"godot/assets/characters/test.glb"
    asset.parent.mkdir(parents=True,exist_ok=True)
    asset.write_bytes(b"source supplied model")
    other=root/"godot/mobile_textures/characters/test.png"
    other.parent.mkdir(parents=True,exist_ok=True)
    other.write_bytes(b"source supplied mobile texture")
    workflow=root/".github/workflows/godot-android.yml"
    workflow.parent.mkdir(parents=True,exist_ok=True)
    workflow.write_text("      V=4.5.1\n",encoding="utf-8")
    git(root, "add", ".")
    git(root, "commit", "-qm", "initial pack")
    anchor=git(root, "rev-parse", "HEAD")
    assert same_committed_pack_inputs(anchor,root)
    (root/"godot/world.gd").write_text("gameplay only",encoding="utf-8")
    assert same_committed_pack_inputs(anchor,root), "Unrelated gameplay edit blocked reuse"
    asset.write_bytes(b"modified source supplied model")
    assert not same_committed_pack_inputs(anchor,root), "Changed worktree asset incorrectly reused"
    git(root, "add", "godot/assets")
    git(root, "commit", "-qm", "changed model")
    assert not same_committed_pack_inputs(anchor,root), "Changed committed asset incorrectly reused"
    git(root, "reset", "--hard", anchor)
    workflow.write_text("      V=4.5.2\n",encoding="utf-8")
    assert not same_committed_pack_inputs(anchor,root), "Different Godot import version incorrectly reused"
    workflow.write_text("      V=4.5.1\n",encoding="utf-8")
    assert same_committed_pack_inputs(anchor,root)
print("PORTABLE_PACK_MIGRATION_OK unaffected gameplay reuses; modified model/import engine fails closed")
