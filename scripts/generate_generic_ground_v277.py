"""Lossless original generic 5-foot terrain tiles and reusable 47-blob connected maps."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import random, json, math

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"godot"/"generated_ground"
OUT.mkdir(parents=True,exist_ok=True)
S=512
COLORS={"grass":(83,101,63),"dirt":(116,91,66),"leaves":(112,82,57),
        "moss":(70,98,68),"mud":(81,75,64),"rocky":(108,107,99)}
def noise(seed,period):
    r=random.Random(seed)
    tiny=Image.new("L",(period,period))
    tiny.putdata([r.randrange(50,207) for _ in range(period*period)])
    tiled=Image.new("L",(period*3,period*3))
    for ix in range(3):
        for iy in range(3):tiled.paste(tiny,(ix*period,iy*period))
    return tiled.resize((S*3,S*3),Image.Resampling.BICUBIC).crop((S,S,2*S,2*S))
def wrap_line(d,coords,color,width=1):
    for dx in [-S,0,S]:
        for dy in [-S,0,S]:
            d.line([(x+dx,y+dy) for x,y in coords],fill=color,width=width)
def wrap_ellipse(d,rect,color):
    for dx in [-S,0,S]:
        for dy in [-S,0,S]:
            d.ellipse((rect[0]+dx,rect[1]+dy,rect[2]+dx,rect[3]+dy),fill=color)
for index,(kind,base) in enumerate(COLORS.items()):
    a=noise(19+index*51,9).tobytes()
    b=noise(29+index*51,31).tobytes()
    c=noise(39+index*51,127).tobytes()
    raw=bytearray(S*S*3)
    for p in range(S*S):
        light=(a[p]-128)*.32+(b[p]-128)*.20+(c[p]-128)*.09
        for chan in range(3):
            raw[p*3+chan]=max(0,min(255,int(base[chan]+light*(1.0 if chan==0 else .96 if chan==1 else .85))))
    im=Image.frombytes("RGB",(S,S),bytes(raw)).convert("RGBA")
    r=random.Random(index*942+27)
    overlay=Image.new("RGBA",(S,S))
    d=ImageDraw.Draw(overlay,"RGBA")
    population={"grass":880,"dirt":1600,"leaves":480,"moss":1400,"mud":850,"rocky":570}[kind]
    colors={"grass":[(40,70,42,110),(145,143,80,65),(77,115,53,95)],
        "dirt":[(47,44,37,85),(162,129,91,70),(89,73,53,65)],
        "leaves":[(59,46,32,125),(172,115,61,95),(124,82,45,95)],
        "moss":[(42,93,59,95),(139,143,77,65),(32,76,51,95)],
        "mud":[(36,43,41,95),(135,119,92,55),(55,53,45,65)],
        "rocky":[(63,68,64,100),(154,149,128,85),(84,83,75,80)]}[kind]
    for j in range(population):
        x=r.randrange(S);y=r.randrange(S);rad=r.uniform(.65,4.0)
        color=colors[j%len(colors)]
        if kind=="grass":
            wrap_line(d,[(x-rad,y+rad),(x,y),(x+rad*.7,y-rad)],color)
        else:
            if kind=="leaves":rad*=1.3
            if kind=="moss":rad*=.6
            wrap_ellipse(d,(x-rad,y-rad*.6,x+rad,y+rad*.6),color)
    im=Image.alpha_composite(im,overlay).convert("RGB")
    im.save(OUT/(kind+".png"),compress_level=6)
# 47 valid 8-neighbor blob masks; corners count only with both cardinal links.
T=128
corners=((16,1,2),(32,2,4),(64,4,8),(128,8,1))
patterns=[n for n in range(256) if all(not n&bit or (n&a and n&b) for bit,a,b in corners)]
assert len(patterns)==47
mask_atlas=Image.new("RGBA",(T*8,T*6))
data=[]
for i,code in enumerate(patterns):
    buf=bytearray(T*T*4)
    for y in range(T):
        for x in range(T):
            alpha=1.0
            if not code&1:alpha*=min(1.0,y/22.0)
            if not code&2:alpha*=min(1.0,(T-1-x)/22.0)
            if not code&4:alpha*=min(1.0,(T-1-y)/22.0)
            if not code&8:alpha*=min(1.0,x/22.0)
            for bit,a,b,cx,cy in ((16,1,2,T-1,0),(32,2,4,T-1,T-1),(64,4,8,0,T-1),(128,8,1,0,0)):
                if code&a and code&b and not code&bit:
                    alpha*=min(1.0,math.hypot(x-cx,y-cy)/27.0)
            alpha=max(0.0,min(1.0,alpha))
            alpha=alpha*alpha*(3.0-2.0*alpha)
            pos=(y*T+x)*4
            buf[pos:pos+4]=bytes((255,255,255,int(alpha*255)))
    tile=Image.frombytes("RGBA",(T,T),bytes(buf))
    mask_atlas.paste(tile,((i%8)*T,(i//8)*T))
    data.append({"index":i,"neighbor_bits":code,"col":i%8,"row":i//8})
mask_atlas.save(OUT/"47_blob_connection_masks.png",compress_level=6)
# Six map sheets; all 47 transitions available for each material.
for kind in COLORS:
    src=Image.open(OUT/(kind+".png")).convert("RGBA").resize((T,T),Image.Resampling.LANCZOS)
    sheet=Image.new("RGBA",mask_atlas.size)
    for entry in data:
        x=entry["col"]*T;y=entry["row"]*T
        tile=src.copy()
        tile.putalpha(mask_atlas.crop((x,y,x+T,y+T)).getchannel("A"))
        sheet.paste(tile,(x,y))
    sheet.save(OUT/(kind+"_47_autotile.png"),compress_level=6)
# Shared source atlas with 4px wrap gutters to protect mipmaps.
G=4
stride=S+G*2
combined=Image.new("RGB",(stride*3,stride*2))
for i,kind in enumerate(COLORS):
    im=Image.open(OUT/(kind+".png"))
    x=(i%3)*stride+G;y=(i//3)*stride+G
    combined.paste(im,(x,y))
    combined.paste(im.crop((S-G,0,S,S)),(x-G,y))
    combined.paste(im.crop((0,0,G,S)),(x+S,y))
    combined.paste(im.crop((0,S-G,S,S)),(x,y-G))
    combined.paste(im.crop((0,0,S,G)),(x,y+S))
    for ox,oy,sx,sy in ((-G,-G,S-G,S-G),(S,-G,0,S-G),(-G,S,S-G,0),(S,S,0,0)):
        combined.paste(im.crop((sx,sy,sx+G,sy+G)),(x+ox,y+oy))
combined.save(OUT/"six_terrain_atlas.png",compress_level=6)
manifest={"kinds":list(COLORS),"size_px":S,"tile_world_m":1.524,
    "atlas_file":"six_terrain_atlas.png","atlas_size_px":list(combined.size),
    "atlas_stride_px":stride,"atlas_gutter_px":G,
    "autotile":{"scheme":"47 blob","bits":{"N":1,"E":2,"S":4,"W":8,"NE":16,"SE":32,"SW":64,"NW":128},
        "mask_atlas":"47_blob_connection_masks.png","mask_size_px":T,"columns":8,
        "sheet_pattern": "{kind}_47_autotile.png","patterns":data}}
(OUT/"terrain_atlas_manifest.json").write_text(json.dumps(manifest,indent=2),encoding="utf-8")
print("GENERIC_TERRAIN_ATLAS_V277_OK 6 terrains 47 mask patterns six full autotile sheets",combined.size)
