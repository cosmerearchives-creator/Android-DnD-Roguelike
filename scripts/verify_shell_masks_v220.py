#!/usr/bin/env python3
"""Mandatory source-quality gate: both supplied shell-fur masks stay byte-identical."""
import hashlib
import pathlib
import struct
root=pathlib.Path(__file__).resolve().parents[1]
checks={
    "Bugbear_Fur_Shell_Mask.png":("d8272b789abfca9d83d3669eeea3e18b8cb2ca3aed42a892d03f1d7bc2e1ec80",4027504),
    "Bugbear_Fur_Undercoat_Mask.png":("cf288f4fbb598c8ac2d3fcb672fa034f3c482c6242255f075d83f85401c933da",3974265),
}
for name,(digest,size) in checks.items():
    p=root/"godot"/"assets"/"appearance"/name
    data=p.read_bytes()
    assert len(data)==size and hashlib.sha256(data).hexdigest()==digest,f"Supplied fur mask modified: {name}"
    assert data[:8]==b"\x89PNG\r\n\x1a\n" and data[12:16]==b"IHDR",name
    assert struct.unpack(">II",data[16:24])==(1254,1254),f"Supplied mask resolution changed: {name}"
    assert data[25]==6,f"Source mask RGBA channels changed: {name}"
    meta=p.with_suffix(p.suffix+".import")
    if meta.is_file():
        cfg=meta.read_text(encoding="utf-8")
        assert "compress/mode=0" in cfg and "process/size_limit=0" in cfg,f"Lossy/downscaled fur import: {name}"
    print("ORIGINAL_FUR_SHELL_MASK_OK",name,size,"1254x1254 RGBA SHA256",digest)
print("FUR_SHELL_QUALITY_GATE_OK")
