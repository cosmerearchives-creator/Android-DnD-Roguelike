"""Lock the approved active source bytes and import settings before CI imports."""
from pathlib import Path
import hashlib
import json
import sys
from active_release_scope import ROOT, GAME, assets

RECORD = ROOT / 'scripts/release_asset_provenance_v284.json'

def snapshot():
    result = {}
    for p in assets():
        key = p.relative_to(ROOT).as_posix()
        size=p.stat().st_size
        if p.suffix.lower() in {'.svg','.json','.gd','.tscn','.tres'}:
            data=p.read_text(encoding='utf-8-sig').encode('utf-8');digest=hashlib.sha256(data).hexdigest();size=len(data)
        else:
            with p.open('rb') as f: digest = hashlib.file_digest(f, 'sha256').hexdigest()
        row = {'bytes': size, 'sha256': digest}
        meta = p.with_suffix(p.suffix + '.import')
        if meta.exists(): row['import_params'] = meta.read_text(encoding='utf-8-sig').split('[params]', 1)[-1]
        result[key] = row
    return result

if __name__ == '__main__':
    actual = snapshot()
    if sys.argv[1:] == ['--record-approved-baseline']:
        RECORD.write_text(json.dumps({'schema': 1, 'files': actual}, indent=2) + '\n', encoding='utf-8')
        print('APPROVED_SOURCE_BASELINE_RECORDED', len(actual))
    else:
        expected = json.loads(RECORD.read_text(encoding='utf-8-sig'))['files']
        changed = [k for k in sorted(set(expected) | set(actual)) if expected.get(k) != actual.get(k)]
        if changed: raise SystemExit('Approved source/import mismatch: ' + ', '.join(changed))
        print('APPROVED_SOURCE_PROVENANCE_OK', len(actual), 'original sources and full-quality import settings')
