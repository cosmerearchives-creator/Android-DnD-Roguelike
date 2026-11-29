#!/usr/bin/env python3
"""Source-fidelity gate for the supplied 2048px Bugbear fur normal map."""
import hashlib
import pathlib
import struct
root=pathlib.Path(__file__).resolve().parents[1]
p=root/"godot"/"assets"/"appearance"/"bugbear_fur_normal.png"
data=p.read_bytes()
expected="e7e7ad497b26a96d5e887d3a72c0c9628054076f02529452a64a2922188ccec6"
assert hashlib.sha256(data).hexdigest()==expected,"Original fur normal map bytes changed"
assert data[:8]==b"\x89PNG\r\n\x1a\n","Source is no longer PNG"
assert data[12:16]==b"IHDR","Missing PNG IHDR"
assert struct.unpack(">II",data[16:24])==(2048,2048),"Source map resolution changed"
params=p.with_suffix(p.suffix+".import")
if params.is_file():
    raw=params.read_text(encoding="utf-8")
    assert "compress/mode=0" in raw,"Normal map import compressed"
    assert "process/size_limit=0" in raw,"Normal map import downscaled"
print("FUR_NORMAL_SOURCE_QUALITY_OK",len(data),"bytes, 2048x2048, SHA256",expected)
