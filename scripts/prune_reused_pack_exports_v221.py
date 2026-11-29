#!/usr/bin/env python3
"""Remove only throwaway *rebuilt CI exports* for verified reused pack refs.

Run after rig/content smoke test. Never touch original assets, user cache, or
historical hosted binaries. The manifest retains the old release URL/SHA.
"""
from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
dist=root/"dist"
layout=json.loads((dist/"content-layout.json").read_text())
reuse=json.loads((dist/"content-reuse-plan.json").read_text())
removed=[]
for platform in ("android","windows"):
    for row in layout[platform+"_packs"]:
        if row["id"] not in reuse[platform]:continue
        p=dist/row["file"]
        assert p.parent==dist and p.name.startswith("foh-"+platform+"-") and p.suffix==".pck"
        assert p.is_file() and p.stat().st_size>1000
        p.unlink()
        removed.append(p.name)
print("REUSED_PACK_LOCAL_EXPORTS_PRUNED",len(removed),removed)
