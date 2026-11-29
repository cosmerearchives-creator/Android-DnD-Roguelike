"""Clip the user's full-body GLB to a head+neck visual, preserving original PBR image bytes.
Unrigged geometry extraction only: no skeleton, weights, bones, animations or source rewrite.
Deterministic: uses glTF mesh coordinates with interpolated planar neck cut and UV/normals.
"""
from pathlib import Path
import copy, json, math, struct, hashlib

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'godot/assets/appearance/heads/female_goblin_face.glb'
DST = ROOT / 'godot/assets/appearance/heads/female_goblin_head_only.glb'
NECK_CUT_Y = 0.650
HEAD_RECENTER_Y = 0.800

def read_glb(path):
    payload = path.read_bytes()
    magic,version,length=struct.unpack_from('<4sII',payload,0)
    assert magic==b'glTF' and version==2 and length==len(payload)
    n,t=struct.unpack_from('<II',payload,12)
    assert t==0x4E4F534A
    obj=json.loads(payload[20:20+n])
    offset=20+n
    bsize,btype=struct.unpack_from('<II',payload,offset)
    assert btype==0x004E4942
    binary=payload[offset+8:offset+8+bsize]
    return obj,binary

def accessor(obj,binary,index):
    a=obj['accessors'][index]; v=obj['bufferViews'][a['bufferView']]
    assert not a.get('sparse')
    fmt={5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]
    comps={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    f='<'+fmt*comps
    stride=v.get('byteStride',struct.calcsize(f))
    start=v.get('byteOffset',0)+a.get('byteOffset',0)
    return [struct.unpack_from(f,binary,start+i*stride) for i in range(a['count'])]

def generate():
    document,binary=read_glb(SRC)
    assert len(document.get('skins',[]))==0 and len(document.get('animations',[]))==0
    assert len(document['meshes'])==1 and len(document['meshes'][0]['primitives'])==1
    primitive=document['meshes'][0]['primitives'][0]
    assert primitive.get('mode',4)==4
    assert set(primitive['attributes'])=={'POSITION','NORMAL','TEXCOORD_0'}
    pos=accessor(document,binary,primitive['attributes']['POSITION'])
    normal=accessor(document,binary,primitive['attributes']['NORMAL'])
    uv=accessor(document,binary,primitive['attributes']['TEXCOORD_0'])
    indices=[x[0] for x in accessor(document,binary,primitive['indices'])]
    assert len(pos)==len(normal)==len(uv)==26215 and len(indices)%3==0
    values=list(zip(pos,normal,uv))
    new_pos=[];new_normal=[];new_uv=[]; new_indices=[]
    old_cache={};edge_cache={}
    def add(p,n,tex):
        out=len(new_pos);new_pos.append((p[0],p[1]-HEAD_RECENTER_Y,p[2]))
        new_normal.append(n);new_uv.append(tex)
        return out
    def old_vertex(i):
        if i not in old_cache:
            p,n,tex=values[i]
            old_cache[i]=add(p,n,tex)
        return old_cache[i]
    def crossing(a,b):
        key=(min(a,b),max(a,b))
        if key not in edge_cache:
            p,n,tex=values[a];q,m,other=values[b]
            den=q[1]-p[1]
            assert abs(den)>1e-10
            t=(NECK_CUT_Y-p[1])/den
            assert -1e-6<=t<=1+1e-6
            pp=tuple(p[j]+(q[j]-p[j])*t for j in range(3))
            nn=tuple(n[j]+(m[j]-n[j])*t for j in range(3))
            nnlen=math.sqrt(sum(x*x for x in nn))
            nn=tuple(x/nnlen for x in nn) if nnlen>1e-9 else n
            tt=tuple(tex[j]+(other[j]-tex[j])*t for j in range(2))
            edge_cache[key]=add(pp,nn,tt)
        return edge_cache[key]
    for i in range(0,len(indices),3):
        triangle=indices[i:i+3]
        out=[]
        for j in range(3):
            a=triangle[j];b=triangle[(j+1)%3]
            pa=pos[a][1];pb=pos[b][1]
            ina=pa>=NECK_CUT_Y;inb=pb>=NECK_CUT_Y
            if ina and inb:out.append(old_vertex(b))
            elif ina and not inb:out.append(crossing(a,b))
            elif not ina and inb:
                out.append(crossing(a,b))
                out.append(old_vertex(b))
        for j in range(1,len(out)-1):
            if len({out[0],out[j],out[j+1]})==3:
                new_indices.extend([out[0],out[j],out[j+1]])
    assert 1000<len(new_pos)<len(pos)//2
    assert 3000<len(new_indices)<len(indices)//2
    assert all(-0.16 <=p[1] <=0.17 for p in new_pos)
    assert all(abs(p[0])<0.35 for p in new_pos)
    body_images=[]
    for image in document['images']:
        view=document['bufferViews'][image['bufferView']]
        begin=view.get('byteOffset',0);end=begin+view['byteLength']
        body_images.append(binary[begin:end])
    out_json=copy.deepcopy(document)
    out_json['nodes'][0]['name']='Female Goblin Head Only'
    out_json['meshes'][0]['name']='Female Goblin Head Only'
    out_json['bufferViews']=[]
    out_json['accessors']=[]
    buffer=bytearray()
    def view(raw,target=None):
        while len(buffer)%4:buffer.append(0)
        offset=len(buffer);buffer.extend(raw)
        result={'buffer':0,'byteOffset':offset,'byteLength':len(raw)}
        if target is not None:result['target']=target
        out_json['bufferViews'].append(result)
        return len(out_json['bufferViews'])-1
    def encode(values,fmt):
        return b''.join(struct.pack('<'+fmt,*row) for row in values)
    vp=view(encode(new_pos,'fff'),34962)
    vn=view(encode(new_normal,'fff'),34962)
    vu=view(encode(new_uv,'ff'),34962)
    vi=view(encode([(i,) for i in new_indices],'I'),34963)
    for item in [dict(bufferView=vp,componentType=5126,count=len(new_pos),type='VEC3',min=[min(p[j] for p in new_pos) for j in range(3)],max=[max(p[j] for p in new_pos) for j in range(3)]),
                 dict(bufferView=vn,componentType=5126,count=len(new_normal),type='VEC3'),
                 dict(bufferView=vu,componentType=5126,count=len(new_uv),type='VEC2'),
                 dict(bufferView=vi,componentType=5125,count=len(new_indices),type='SCALAR')]:
        out_json['accessors'].append(item)
    out_json['meshes'][0]['primitives'][0]['attributes']={'POSITION':0,'NORMAL':1,'TEXCOORD_0':2}
    out_json['meshes'][0]['primitives'][0]['indices']=3
    for item,raw in zip(out_json['images'],body_images):
        item['bufferView']=view(raw)
    while len(buffer)%4:buffer.append(0)
    out_json['buffers'][0]['byteLength']=len(buffer)
    jdata=json.dumps(out_json,separators=(',',':'),ensure_ascii=True).encode('utf-8')
    jdata+=b' '*((-len(jdata))%4)
    total=12+8+len(jdata)+8+len(buffer)
    payload=struct.pack('<4sII',b'glTF',2,total)+struct.pack('<II',len(jdata),0x4E4F534A)+jdata+struct.pack('<II',len(buffer),0x004E4942)+buffer
    DST.write_bytes(payload)
    check,checkbin=read_glb(DST)
    assert check['accessors'][0]['count']==len(new_pos)
    for before,after in zip(body_images,check['images']):
        view_=check['bufferViews'][after['bufferView']]
        assert before==checkbin[view_['byteOffset']:view_['byteOffset']+view_['byteLength']]
    print('EXTRACTED_HEAD_ONLY_OK','vertices',len(new_pos),'triangles',len(new_indices)//3,'y',round(min(p[1] for p in new_pos),4),round(max(p[1] for p in new_pos),4),'x',round(min(p[0] for p in new_pos),4),round(max(p[0] for p in new_pos),4),'bytes',len(payload),'sha256',hashlib.sha256(payload).hexdigest())
    print('PBR_IMAGE_BYTES_UNCHANGED',list(map(len,body_images)))

if __name__=='__main__':generate()
