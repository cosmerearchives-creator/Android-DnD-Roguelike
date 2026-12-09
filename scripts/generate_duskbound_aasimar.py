#!/usr/bin/env python3
"""Author the Duskbound Aasimar artwork; retain supplied rig, clips, skin joints.
The original user-supplied GLB remains untouched. Output uses entirely new
procedural vertices/materials with exact original animation/rig buffers.
"""
from pathlib import Path
import copy
import hashlib
import json
import math
import struct
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "godot/assets/origin_preview_local/unknown_aasimar_source.glb"
OUT = ROOT / "godot/assets/origin_preview_local/unknown_aasimar_duskbound.glb"
SWORD = ROOT / "godot/assets/final_character_weapons/duskbound_oathblade.glb"
COLORS = [
    ("Obsidian enamel", [0.025,0.029,0.045,1],0.65,0.28,[0,0,0]),
    ("Dull black steel", [0.083,0.094,0.125,1],0.83,0.32,[0,0,0]),
    ("Antique fractured gold", [0.62,0.37,0.13,1],0.80,0.24,[0.06,0.025,0]),
    ("Ivory ash skin", [0.54,0.49,0.48,1],0.04,0.78,[0,0,0]),
    ("Violet cloth", [0.074,0.037,0.115,1],0.12,0.74,[0,0,0]),
    ("Gold fire", [0.96,0.55,0.12,1],0.33,0.26,[0.9,0.42,0.07]),
    ("Moon-white hair", [0.67,0.71,0.77,1],0.24,0.45,[0,0,0]),
    ("Ghost cyan", [0.26,0.76,0.89,1],0.22,0.34,[0.17,0.66,0.82]),
    ("Raven feather", [0.035,0.026,0.065,1],0.19,0.67,[0,0,0]),
    ("Cold silver trim", [0.31,0.38,0.44,1],0.82,0.28,[0,0,0]),
]
def materials():
    return [{"name":name,
             "pbrMetallicRoughness":{"baseColorFactor":rgba,"metallicFactor":metallic,"roughnessFactor":rough},
             "emissiveFactor":emit,"doubleSided":True}
            for name,rgba,metallic,rough,emit in COLORS]

def vec(x):return np.asarray(x,dtype=np.float64)
class Art:
    def __init__(self,skinned=True):
        self.skinned=skinned
        self.groups={i:[] for i in range(len(COLORS))}
        self.triangle_count=0
    def tri(self,a,b,c,mat,bone=0):
        a,b,c=vec(a),vec(b),vec(c)
        n=np.cross(b-a,c-a)
        if np.linalg.norm(n)<1e-9:return
        n/=np.linalg.norm(n)
        self.groups[mat].append((a,b,c,n,int(bone)))
        self.triangle_count+=1
    def quad(self,a,b,c,d,mat,bone=0):
        self.tri(a,b,c,mat,bone);self.tri(a,c,d,mat,bone)
    def band(self,lo,hi,r0,r1,mat,bone=0,segments=8,rad_z=0.8):
        a,b=vec(lo),vec(hi);axis=b-a
        if np.linalg.norm(axis)<1e-6:return
        axis/=np.linalg.norm(axis)
        ref=vec([0,0,1]) if abs(axis[2])<0.8 else vec([0,1,0])
        u=np.cross(axis,ref);u/=np.linalg.norm(u);v=np.cross(axis,u)
        rings=[]
        for pt,r in [(a,r0),(b,r1)]:
            rings.append([pt+r*(math.cos(t*math.tau/segments)*u+math.sin(t*math.tau/segments)*v*rad_z) for t in range(segments)])
        for i in range(segments):
            j=(i+1)%segments
            self.quad(rings[0][i],rings[0][j],rings[1][j],rings[1][i],mat,bone)
            self.tri(a,rings[0][j],rings[0][i],mat,bone)
            self.tri(b,rings[1][i],rings[1][j],mat,bone)
    def gem(self,at,radius,mat,bone=0):
        x,y,z=map(float,at);r=radius
        top=[x,y+r*1.5,z];bottom=[x,y-r*1.2,z]
        rim=[[x+r,y,z],[x,y,z+r*.70],[x-r,y,z],[x,y,z-r*.70]]
        for i in range(4):
            j=(i+1)%4
            self.tri(top,rim[i],rim[j],mat,bone)
            self.tri(bottom,rim[j],rim[i],mat,bone)
    def box(self,center,size,mat,bone=0):
        x,y,z=map(float,center);a,b,c=vec(size)*.5
        p=[(x+sx*a,y+sy*b,z+sz*c) for sx in (-1,1) for sy in (-1,1) for sz in (-1,1)]
        for face in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)):
            self.quad(*(p[i] for i in face),mat,bone)
    def feather(self,start,end,width,mat,bone=0,lift=0.05):
        a,b=vec(start),vec(end)
        delta=b-a
        side=vec([-delta[1],delta[0],0.0])
        if np.linalg.norm(side)<1e-5:side=vec([1,0,0])
        side/=np.linalg.norm(side)
        mid=a+delta*.47+vec([0,0,lift])
        self.tri(a,mid+side*width,b,mat,bone)
        self.tri(a,b,mid-side*width,mat,bone)
    def plate(self,vertices,mat,bone=0):
        a=vec(vertices[0])
        for i in range(1,len(vertices)-1):self.tri(a,vertices[i],vertices[i+1],mat,bone)

def unpack_glb(path):
    raw=path.read_bytes()
    assert raw[:4]==b"glTF" and struct.unpack_from("<I",raw,4)[0]==2
    json_len,chunk_type=struct.unpack_from("<I4s",raw,12)
    assert chunk_type==b"JSON"
    doc=json.loads(raw[20:20+json_len])
    base=20+json_len
    binary_len,bin_type=struct.unpack_from("<I4s",raw,base)
    assert bin_type==b"BIN\x00"
    binary=raw[base+8:base+8+binary_len]
    return doc,binary
def make_glb(doc,binary,path):
    js=json.dumps(doc,ensure_ascii=False,separators=(",",":")).encode("utf-8")
    js+=b" "*((-len(js))%4)
    binary+=b"\0"*((-len(binary))%4)
    total=12+8+len(js)+8+len(binary)
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_bytes(struct.pack("<4sII",b"glTF",2,total)+struct.pack("<I4s",len(js),b"JSON")+js+struct.pack("<I4s",len(binary),b"BIN\0")+binary)
class Buffer:
    def __init__(self):self.data=bytearray();self.views=[];self.accessors=[]
    def blob(self,payload,target=None):
        self.data+=b"\0"*((-len(self.data))%4)
        view={"buffer":0,"byteOffset":len(self.data),"byteLength":len(payload)}
        if target:view["target"]=target
        self.views.append(view);self.data+=payload
        return len(self.views)-1
    def accessor(self,a,type_name,component=5126,target=None):
        a=np.asarray(a)
        datatype={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}[component]
        payload=np.ascontiguousarray(a,dtype=datatype).tobytes()
        view=self.blob(payload,target)
        count=len(a)
        entry={"bufferView":view,"componentType":component,"count":count,"type":type_name}
        if type_name=="VEC3" and component==5126 and count:
            entry["min"]=a.min(axis=0).tolist();entry["max"]=a.max(axis=0).tolist()
        self.accessors.append(entry)
        return len(self.accessors)-1
    def add_mesh(self,art):
        primitives=[]
        for mat,triangles in art.groups.items():
            if not triangles:continue
            positions=[];normals=[];indices=[];joints=[];weights=[]
            for a,b,c,n,bone in triangles:
                start=len(positions)
                positions.extend([a,b,c]);normals.extend([n,n,n])
                indices.extend([start,start+1,start+2])
                joints.extend([[bone,0,0,0]]*3)
                weights.extend([[1.0,0,0,0]]*3)
            attrs={"POSITION":self.accessor(positions,"VEC3",target=34962),
                   "NORMAL":self.accessor(normals,"VEC3",target=34962)}
            if art.skinned:
                attrs["JOINTS_0"]=self.accessor(joints,"VEC4",5123,target=34962)
                attrs["WEIGHTS_0"]=self.accessor(weights,"VEC4",target=34962)
            idxcomp=5123 if len(positions)<65536 else 5125
            idx=self.accessor(indices,"SCALAR",idxcomp,target=34963)
            primitives.append({"attributes":attrs,"indices":idx,"material":mat,"mode":4})
        return [{"name":"Original Duskbound armor and celestial effects" if art.skinned else "Duskbound oathblade","primitives":primitives}]

def character_art(skeleton):
    arm=Art(True)
    index={skeleton["nodes"][node]["name"].split(":")[-1]:i for i,node in enumerate(skeleton["skins"][0]["joints"])}
    def bone(n):return index[n]
    hips=bone("Hips");spine=bone("Spine1");upper=bone("Spine2");head=bone("Head")
    # Entire visible body is hand-authored; no source polygon or source texture is displayed.
    # Dark under-armor and faceted segmented cuirass.
    arm.band([0,1.38,.256],[0,1.88,.235],.217,.274,0,spine,12,0.70)
    for y,w,depth,front in [(1.38,.195,.14,.263),(1.43,.215,.17,.268),(1.52,.225,.177,.255),(1.65,.271,.188,.247),(1.79,.259,.181,.235),(1.84,.225,.157,.236)]:
        arm.box([0,y,front],[2*w,.045,2*depth],0,spine)
    # Angular split breastplates with inset silver/gold seams.
    for sign in (-1,1):
        arm.plate([[0,1.76,.445],[sign*.243,1.78,.392],[sign*.264,1.60,.404],[sign*.074,1.535,.449]],1,upper)
        arm.plate([[sign*.04,1.76,.46],[sign*.204,1.75,.439],[sign*.169,1.64,.448],[sign*.01,1.62,.477]],0,upper)
        arm.band([sign*.095,1.57,.48],[sign*.215,1.77,.437],.012,.010,2,upper,5)
        # Sharp tailored pauldrons; silhouette is deliberately high-fantasy, not practical plate armor.
        shoulder=bone("LeftArm" if sign>0 else "RightArm")
        arm.plate([[sign*.16,1.92,.23],[sign*.32,1.91,.26],[sign*.46,1.845,.17],[sign*.28,1.79,.37]],1,shoulder)
        arm.plate([[sign*.20,1.94,.29],[sign*.46,2.03,.21],[sign*.30,1.87,.31]],2,shoulder)
        arm.band([sign*.31,1.90,.18],[sign*.47,2.10,.09],.014,.002,9,shoulder,6)
        arm.gem([sign*.30,1.861,.353],.034,5,shoulder)
    # Celestial fracture across the chest; original lore is Fallen Aasimar.
    arm.plate([[0,1.78,.473],[.062,1.699,.481],[0,1.59,.490],[-.062,1.699,.481]],2,upper)
    arm.gem([0,1.688,.491],.045,7,upper)
    for sign in (-1,1):
        arm.band([0,1.695,.488],[sign*.118,1.743,.465],.008,.007,5,upper,5)
        arm.band([sign*.10,1.57,.473],[sign*.19,1.53,.436],.008,.004,2,spine,5)
    # Rib and waist plate trim, belt and separate hanging pointed faulds.
    arm.band([-.22,1.435,.425],[.22,1.435,.425],.023,.023,2,hips,8)
    arm.box([0,1.409,.453],[.095,.064,.037],9,hips)
    arm.gem([0,1.423,.480],.03,5,hips)
    arm.plate([[-.22,1.44,.384],[0,1.45,.441],[0,1.03,.368],[-.145,.92,.297]],4,hips)
    arm.plate([[.22,1.44,.384],[.14,.93,.316],[.025,1.03,.385],[0,1.45,.44]],4,hips)
    arm.plate([[-.18,1.42,.433],[-.04,1.39,.480],[-.06,.90,.38],[-.19,1.03,.339]],1,hips)
    arm.plate([[.18,1.42,.433],[.19,1.03,.339],[.06,.90,.38],[.04,1.39,.480]],1,hips)
    for sign in (-1,1):
        arm.band([sign*.12,1.36,.465],[sign*.13,1.06,.38],.014,.006,2,hips,6)
        for k in range(4):
            y=1.31-k*.088
            arm.gem([sign*(.124+.008*k),y,.475-k*.023],.014,2,hips)
    # Armored limbs are rigid-weighted to the existing supplied limb bone transforms.
    for sign in (-1,1):
        left=sign>0
        shoulder=bone("LeftArm" if left else "RightArm")
        fore=bone("LeftForeArm" if left else "RightForeArm")
        hand=bone("LeftHand" if left else "RightHand")
        arm.band([sign*.19,1.86,.188],[sign*.39,1.65,.167],.097,.079,0,shoulder,10)
        arm.band([sign*.29,1.77,.20],[sign*.38,1.66,.171],.092,.083,1,shoulder,8)
        arm.band([sign*.383,1.66,.167],[sign*.60,1.43,.214],.071,.051,1,fore,9)
        arm.band([sign*.48,1.555,.198],[sign*.59,1.437,.216],.076,.06,0,fore,8)
        arm.band([sign*.56,1.48,.218],[sign*.62,1.415,.22],.073,.066,2,fore,8)
        arm.band([sign*.609,1.425,.216],[sign*.69,1.328,.248],.048,.037,0,hand,8)
        # Wrist knot and tiny rune gold relief.
        arm.gem([sign*.547,1.484,.277],.019,5,fore)
    # Legs: underlayers, etched layered guards, boot soles and elongated sabatons.
    for sign in (-1,1):
        left=sign>0
        upperleg=bone("LeftUpLeg" if left else "RightUpLeg")
        shin=bone("LeftLeg" if left else "RightLeg")
        foot=bone("LeftFoot" if left else "RightFoot")
        arm.band([sign*.128,1.31,.243],[sign*.160,.768,.234],.124,.097,4,upperleg,10)
        arm.band([sign*.13,1.25,.28],[sign*.16,.82,.295],.108,.084,1,upperleg,8)
        arm.band([sign*.151,.81,.234],[sign*.218,.19,.204],.092,.079,0,shin,10)
        arm.band([sign*.17,.73,.284],[sign*.21,.26,.260],.087,.067,1,shin,8)
        arm.gem([sign*.17,.759,.33],.040,9,shin)
        for k in range(4):
            y=.68-k*.115
            arm.band([sign*.17,y,.289],[sign*.19,y-.05,.288],.090,.084,2,shin,5)
        arm.box([sign*.23,.134,.276],[.198,.207,.27],1,foot)
        arm.plate([[sign*.133,.13,.38],[sign*.325,.13,.38],[sign*.27,.055,.54],[sign*.17,.055,.54]],0,foot)
        arm.box([sign*.231,.055,.31],[.218,.049,.38],0,foot)
        arm.band([sign*.225,.16,.28],[sign*.241,.12,.445],.018,.009,2,foot,5)
    # Neck armored gorget, entire new sculptural head, silver hair and angular mask.
    arm.band([0,1.91,.208],[0,2.07,.217],.080,.061,3,head,10)
    arm.band([0,1.93,.218],[0,1.997,.224],.115,.098,1,upper,10)
    arm.band([0,2.025,.214],[0,2.232,.245],.129,.118,3,head,12,0.88)
    arm.band([0,2.185,.185],[0,2.29,.198],.145,.075,6,head,10)
    # Split-face visor: one blackened half, one cracked gold sliver.
    arm.plate([[-.139,2.235,.291],[-.011,2.245,.342],[-.015,2.082,.363],[-.115,2.095,.304]],0,head)
    arm.plate([[-.113,2.16,.353],[-.034,2.186,.363],[-.023,2.145,.38],[-.099,2.137,.374]],9,head)
    arm.band([-.013,2.25,.353],[-.027,2.052,.378],.009,.005,2,head,5)
    for sign in (-1,1):
        arm.gem([sign*.062,2.16,.371],.021,7,head)
        arm.band([sign*.045,2.084,.365],[sign*.115,2.105,.332],.007,.005,2,head,5)
        arm.plate([[sign*.117,2.213,.263],[sign*.17,2.26,.14],[sign*.155,2.125,.196]],6,head)
        # Pale trailing hair locks fixed to the original head: no new animation data.
        for i in range(3):
            x=sign*(.093+i*.035)
            arm.feather([x,2.235,.158],[x+sign*(.025+i*.01),1.67-i*.087,.055],.025,6,head,.05)
    # Broken halo / crown arcing behind the skull: level-one cosmetic only.
    for k in range(13):
        angle=(k/12.0)*math.pi*1.48-math.pi*.25
        if k in (3,8):continue
        x0=math.cos(angle)*.265; y0=2.20+math.sin(angle)*.20
        x1=math.cos(angle+.10)*.285; y1=2.20+math.sin(angle+.10)*.23
        arm.band([x0,y0,.072],[x1,y1,.066],.012,.009,2,head,5)
    for sign in (-1,1):
        arm.feather([sign*.10,2.266,.18],[sign*.245,2.46,.112],.04,0,head)
        arm.feather([sign*.18,2.40,.105],[sign*.33,2.54,.073],.03,2,head)
    # The shattered raven mantle is a visual theme, NOT a granted level-one flight/shroud power.
    for sign in (-1,1):
        arm.band([sign*.16,1.85,.022],[sign*.56,1.59,-.165],.037,.016,1,upper,7)
        for i in range(9):
            t=i/8
            base=[sign*(.15+.52*t),1.81-.18*t,-.105-.16*t]
            tip=[sign*(.49+.74*t),1.47-.74*t,-.20-.055*t]
            arm.feather(base,tip,.105-t*.04,8 if i%3 else 4,upper,-.065)
            arm.feather([base[0],base[1]-.06,base[2]-.014],
                        [tip[0]*.93,tip[1]-.11,tip[2]-.03],
                        .065,0,upper,-.02)
        arm.band([sign*.25,1.88,-.04],[sign*.78,1.37,-.28],.014,.008,2,upper,6)
        for i in range(5):
            x=sign*(.28+i*.12)
            arm.gem([x,1.76-i*.115,-.08-i*.04],.018,7,upper)
    # Tattered cape panels overlap the wing roots, leaving the legs/foot silhouettes free.
    for sign in (-1,1):
        arm.plate([[sign*.15,1.75,.061],[sign*.28,1.72,-.065],
                   [sign*.42,1.04,-.17],[sign*.22,.44,-.18],
                   [sign*.09,.75,-.10]],4,upper)
        arm.plate([[sign*.23,1.65,-.078],[sign*.34,1.25,-.145],
                   [sign*.35,.66,-.19],[sign*.30,.91,-.175]],8,upper)
        arm.band([sign*.18,1.73,-.048],[sign*.36,.89,-.189],.012,.006,2,upper,6)
    # Godot's GLB importer drops animation tracks for skin joints without
    # any influenced vertices. Tiny internal triangles bind every supplied
    # joint and retain all 56 tracks/clip (28 rotations + 28 positions).
    for all_original_joint in range(len(skeleton["skins"][0]["joints"])):
        arm.tri([-.009,1.40,.24],[-.006,1.40,.24],[-.009,1.403,.24],1,all_original_joint)
    return arm

def sword_art():
    a=Art(False)
    # Sculpted greatsword with a forked obsidian blade, sharp taper, gold cracks.
    a.band([0,-.36,0],[0,.32,0],.055,.046,0,0,8)
    for y in [-.32,-.22,-.12,-.02,.08,.18,.28]:
        a.band([0,y,0],[0,y+.025,0],.060,.058,2,0,6)
    a.gem([0,-.42,0],.098,5)
    a.band([-.31,.33,0],[.31,.33,0],.042,.039,2,0,6)
    a.feather([-.28,.32,0],[-.42,.41,0],.069,0)
    a.feather([.28,.32,0],[.42,.41,0],.069,0)
    a.gem([0,.35,.05],.074,7)
    a.plate([[-.099,.41,0],[-.112,1.66,0],[0,1.98,0],[.11,1.66,0],[.099,.41,0]],1)
    a.plate([[-.043,.42,.026],[-.043,1.56,.025],[0,1.89,.025],[.045,1.56,.025],[.044,.42,.026]],0)
    a.band([0,.48,.036],[0,1.72,.029],.012,.006,5,0,6)
    for i in range(6):a.gem([0,.58+i*.20,.055],.025-i*.002,7)
    for sign in (-1,1):
        a.feather([sign*.11,1.67,0],[sign*.19,1.88,0],.03,2)
        a.feather([sign*.10,.75,0],[sign*.15,.95,0],.02,9)
    return a

def preserve_animation_and_bone_data(source,original):
    """Repack byte-identical source rig/animation buffers with new visual vertices."""
    doc=copy.deepcopy(source)
    keeper=set()
    for skin in doc["skins"]:
        if "inverseBindMatrices" in skin:keeper.add(skin["inverseBindMatrices"])
    for clip in doc["animations"]:
        for sample in clip["samplers"]:
            keeper.add(sample["input"]);keeper.add(sample["output"])
    buffer=Buffer()
    view_remap={}
    accessor_remap={}
    for aid in sorted(keeper):
        old=source["accessors"][aid]
        if "sparse" in old or "bufferView" not in old:
            raise RuntimeError("Unrecognized original animation or skin accessor, refusing conversion")
        vid=old["bufferView"]
        if vid not in view_remap:
            view=source["bufferViews"][vid]
            assert view["buffer"]==0
            start=view.get("byteOffset",0);end=start+view["byteLength"]
            dst=buffer.blob(original[start:end])
            buffer.views[dst].update({k:v for k,v in view.items() if k not in ("buffer","byteOffset","byteLength")})
            view_remap[vid]=dst
        replacement=copy.deepcopy(old)
        replacement["bufferView"]=view_remap[vid]
        accessor_remap[aid]=len(buffer.accessors)
        buffer.accessors.append(replacement)
    for skin in doc["skins"]:
        if "inverseBindMatrices" in skin:skin["inverseBindMatrices"]=accessor_remap[skin["inverseBindMatrices"]]
    for clip in doc["animations"]:
        for sample in clip["samplers"]:
            sample["input"]=accessor_remap[sample["input"]]
            sample["output"]=accessor_remap[sample["output"]]
    art=character_art(doc)
    doc["meshes"]=buffer.add_mesh(art)
    doc["accessors"]=buffer.accessors
    doc["bufferViews"]=buffer.views
    doc["materials"]=materials()
    doc["buffers"]=[{"byteLength":len(buffer.data)}]
    doc.pop("images",None);doc.pop("textures",None);doc.pop("samplers",None)
    doc.pop("extensionsUsed",None);doc.pop("extensionsRequired",None)
    doc["asset"]["generator"]="Forests of Hell original Duskbound artwork; user-owned rig retained"
    doc["asset"]["copyright"]="Original procedural visual art, original supplied rig and animation data"
    doc["extras"]={"base_rig_source":"unknown_aasimar_source.glb","all_28_original_joints":True,
                   "animation_and_inverse_bind_binary_identical":True,
                   "artwork":"Fallen Aasimar: obsidian armor, fractured-gold sun, raven mantle"}
    # Structural checks at source level before writing.
    assert len(doc["skins"][0]["joints"])==28 and len(doc["animations"])==len(source["animations"])
    assert [a.get("name") for a in doc["animations"]]==[a.get("name") for a in source["animations"]]
    assert [len(a["channels"]) for a in doc["animations"]]==[len(a["channels"]) for a in source["animations"]]
    assert doc["nodes"]==source["nodes"]  # preserves hierarchy, names, rest transforms, bindings
    return doc,bytes(buffer.data),art.triangle_count

def make_sword():
    buffer=Buffer()
    art=sword_art()
    mesh=buffer.add_mesh(art)
    document={
        "asset":{"version":"2.0","generator":"Forests of Hell original Duskbound Oathblade"},
        "scene":0,"scenes":[{"nodes":[0]}],
        "nodes":[{"name":"Duskbound Oathblade","mesh":0}],
        "materials":materials(),"meshes":mesh,
        "accessors":buffer.accessors,"bufferViews":buffer.views,
        "buffers":[{"byteLength":len(buffer.data)}]
    }
    return document,bytes(buffer.data),art.triangle_count

def main():
    source,original=unpack_glb(SOURCE)
    assert len(source["skins"])==1 and len(source["skins"][0]["joints"])==28
    original_hash=hashlib.sha256(SOURCE.read_bytes()).hexdigest()
    original_clip_names=[x["name"] for x in source["animations"]]
    a,b,faces=preserve_animation_and_bone_data(source,original)
    c,d,sword_faces=make_sword()
    make_glb(a,b,OUT)
    make_glb(c,d,SWORD)
    out_doc,_=unpack_glb(OUT)
    sword_doc,_=unpack_glb(SWORD)
    assert out_doc["nodes"]==source["nodes"]
    assert [x["name"] for x in out_doc["animations"]]==original_clip_names
    assert len(out_doc["skins"][0]["joints"])==28 and len(out_doc["meshes"][0]["primitives"])>5
    assert not out_doc.get("images") and not out_doc.get("textures")
    assert len(sword_doc["meshes"][0]["primitives"])>2
    assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==original_hash
    report={
        "source":str(SOURCE.relative_to(ROOT)).replace("\\","/"),
        "source_sha256":original_hash,
        "source_bytes":SOURCE.stat().st_size,
        "generated_character":str(OUT.relative_to(ROOT)).replace("\\","/"),
        "generated_character_bytes":OUT.stat().st_size,
        "generated_character_triangles":faces,
        "generated_sword":str(SWORD.relative_to(ROOT)).replace("\\","/"),
        "generated_sword_bytes":SWORD.stat().st_size,
        "generated_sword_triangles":sword_faces,
        "source_skin_joints":len(source["skins"][0]["joints"]),
        "preserved_original_clips":original_clip_names,
        "source_gltf_node_hierarchy_unchanged":out_doc["nodes"]==source["nodes"],
        "original_input_unchanged":hashlib.sha256(SOURCE.read_bytes()).hexdigest()==original_hash,
        "no_original_texture_used":True,
    }
    print(json.dumps(report,indent=2))

if __name__=="__main__":
    main()
