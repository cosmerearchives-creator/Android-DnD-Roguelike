"""Verify locked source provenance plus explicitly approved Lite model substitutions."""
from pathlib import Path
import hashlib, json, re, sys
from active_release_scope import ROOT, GAME, assets

RECORD = ROOT/'scripts/release_asset_provenance_v285.json'
LITE_RECORD = ROOT/'scripts/release_approved_lite_models_v300.json'

def snapshot():
    result={}
    for p in assets():
        key=p.relative_to(ROOT).as_posix()
        size=p.stat().st_size
        if p.suffix.lower() in {'.svg','.json','.gd','.tscn','.tres'}:
            data=p.read_text(encoding='utf-8-sig').encode('utf-8')
            digest=hashlib.sha256(data).hexdigest()
            size=len(data)
        else:
            with p.open('rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
        row={'bytes':size,'sha256':digest}
        meta=p.with_suffix(p.suffix+'.import')
        if meta.exists():row['import_params']=meta.read_text(encoding='utf-8-sig').split('[params]',1)[-1]
        result[key]=row
    return result

def apply_approved_lite_substitutions(expected, actual):
    if not LITE_RECORD.is_file():return 0
    approved=json.loads(LITE_RECORD.read_text(encoding='utf-8-sig'))
    if approved.get('schema')!=1 or approved.get('baseline_commit')!='8fbdd5ea992c596834c629ea4e93077cd0924efd':
        raise SystemExit('Invalid approved Lite baseline metadata')
    entries=approved.get('files',{})
    if len(entries)!=159:raise SystemExit('Approved Lite model count changed unexpectedly')
    for key,entry in entries.items():
        if not key.startswith('godot/assets/') or not key.endswith('.glb') or '..' in Path(key).parts:
            raise SystemExit('Unexpected approved Lite path: '+key)
        if not re.fullmatch(r'[0-9a-f]{40}',entry.get('original_git_blob','')):
            raise SystemExit('Missing original Git object record: '+key)
        if not re.fullmatch(r'[0-9a-f]{64}',entry.get('optimized_sha256','')):
            raise SystemExit('Missing approved optimized checksum: '+key)
        target=ROOT/key
        if not target.is_file() or target.stat().st_size!=entry['optimized_bytes']:
            raise SystemExit('Missing or resized optimized model: '+key)
        if key in expected:
            source=expected[key]
            if source['sha256']!=entry['original_sha256'] or source['bytes']!=entry['original_bytes']:
                raise SystemExit('Original provenance mismatch: '+key)
            override=dict(source)
            override.update(bytes=entry['optimized_bytes'],sha256=entry['optimized_sha256'])
            expected[key]=override
            if key not in actual or actual[key]!=override:
                raise SystemExit('Approved model or import settings mismatch: '+key)
        else:
            with target.open('rb') as f:
                if hashlib.file_digest(f,'sha256').hexdigest()!=entry['optimized_sha256']:
                    raise SystemExit('Unscoped optimized model checksum mismatch: '+key)
    return len(entries)

if __name__=='__main__':
    actual=snapshot()
    if sys.argv[1:]==['--record-approved-baseline']:
        RECORD.write_text(json.dumps({'schema':1,'files':actual},indent=2)+'\n',encoding='utf-8')
        print('APPROVED_SOURCE_BASELINE_RECORDED',len(actual))
    else:
        expected=json.loads(RECORD.read_text(encoding='utf-8-sig'))['files']
        lite_count=apply_approved_lite_substitutions(expected,actual)
        changed=[k for k in sorted(set(expected)|set(actual)) if expected.get(k)!=actual.get(k)]
        if changed:raise SystemExit('Approved source/import mismatch: '+', '.join(changed))
        print('APPROVED_SOURCE_PROVENANCE_OK',len(actual),'original import settings retained; optimized models',lite_count)
