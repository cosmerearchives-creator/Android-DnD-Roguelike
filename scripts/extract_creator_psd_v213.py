"""Lossless PSD layer extraction for user-owned Appearance Body Screen.psd.
Only decorative layers are exported, all at their original resolution/alpha.
"""
import struct,re,json
from pathlib import Path
from PIL import Image
root=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
psd=Path(r"C:\Users\thebl\Downloads\Appearance Body Screen.psd")
dst=root/"godot/creator_ui/psd_theme"
dst.mkdir(parents=True,exist_ok=True)
data=psd.read_bytes()
assert data[:4]==b"8BPS" and struct.unpack_from(">H",data,4)[0]==1
channels,height,width,depth,mode=struct.unpack_from(">HIIHH",data,12)
assert (width,height,depth,mode)==(1920,1254,8,3)
off=26
for _ in range(2):
 n=struct.unpack_from(">I",data,off)[0];off+=4+n
mask_len=struct.unpack_from(">I",data,off)[0];off+=4
info_len=struct.unpack_from(">I",data,off)[0];off+=4
num=abs(struct.unpack_from(">h",data,off)[0]);off+=2
records=[]
for i in range(num):
 top,left,bottom,right=struct.unpack_from(">iiii",data,off);off+=16
 count=struct.unpack_from(">H",data,off)[0];off+=2
 ch=[]
 for j in range(count):
  cid,sz=struct.unpack_from(">hI",data,off);off+=6;ch.append((cid,sz))
 off+=8
 opacity,clip,flags,blank=struct.unpack_from(">BBBB",data,off);off+=4
 extra=struct.unpack_from(">I",data,off)[0];off+=4
 end=off+extra
 mask=struct.unpack_from(">I",data,off)[0];off+=4+mask
 blend=struct.unpack_from(">I",data,off)[0];off+=4+blend
 namelen=data[off]
 name=data[off+1:off+1+namelen].decode("latin1","replace")
 off+=namelen+1+(4-(namelen+1)%4)%4
 while off+12<=end:
  tag=data[off+4:off+8];sz=struct.unpack_from(">I",data,off+8)[0];off+=12
  if tag==b"luni":
   n=struct.unpack_from(">I",data,off)[0]
   name=data[off+4:off+4+n*2].decode("utf-16-be","replace")
  off+=sz+(sz%2)
 off=end
 records.append(dict(index=i,name=name,top=top,left=left,bottom=bottom,right=right,channels=ch,opacity=opacity,flags=flags))

def packbits(raw,expected):
 out=bytearray();i=0
 while i<len(raw):
  n=struct.unpack_from("b",raw,i)[0];i+=1
  if n>=0:
   out.extend(raw[i:i+n+1]);i+=n+1
  elif n>=-127:
   out.extend(raw[i:i+1]*(1-n));i+=1
 assert len(out)==expected,(len(out),expected)
 return out

# Export essential original art layers, not text or rasterized glyphs.
selection={
 1:"title_frame",2:"header_emblem",4:"top_button",5:"next_button",
 9:"left_panel",17:"right_panel",18:"value_box",22:"girth_icon",
 25:"male_icon",26:"female_icon",27:"height_icon",31:"frame_icon",
 32:"height_slider",33:"category_header",35:"category_button",
 36:"category_skin_button",39:"category_hair_button",50:"frame_slider",
 51:"girth_slider",52:"height_marker",53:"frame_marker",54:"girth_marker"
}
manifest={}
for rec in records:
 w=rec["right"]-rec["left"];h=rec["bottom"]-rec["top"]
 keep=rec["index"] in selection
 rasters={}
 for cid,length in rec["channels"]:
  payload=data[off:off+length];off+=length
  if not keep or cid not in (-1,0,1,2) or w*h==0:continue
  comp=struct.unpack_from(">H",payload)[0]
  if comp==0:r=payload[2:]
  elif comp==1:
   rowlen=struct.unpack_from(">"+"H"*h,payload,2)
   ptr=2+h*2;buf=bytearray()
   for ln in rowlen:
    buf.extend(packbits(payload[ptr:ptr+ln],w));ptr+=ln
   r=bytes(buf)
  else:
   import zlib
   r=zlib.decompress(payload[2:])
   if comp==3:
    ar=bytearray(r)
    for y in range(h):
     for x in range(1,w):
      k=y*w+x;ar[k]=(ar[k]+ar[k-1])%256
    r=bytes(ar)
  assert len(r)==w*h
  rasters[cid]=r
 if not keep:continue
 img=Image.frombytes("RGBA",(w,h),bytes(v for rgba in zip(rasters[0],rasters[1],rasters[2],rasters.get(-1,bytes([255])*(w*h))) for v in rgba))
 if rec["opacity"]!=255:
  img.putalpha(img.getchannel("A").point(lambda x:x*rec["opacity"]//255))
 name=selection[rec["index"]]+".png"
 img.save(dst/name)
 manifest[selection[rec["index"]]]=dict(file=name,source_layer=rec["name"],rect=[rec["left"],rec["top"],w,h],bytes=(dst/name).stat().st_size)
 print("PSD_ASSET",name,w,h)
(dst/"source_layers.json").write_text(json.dumps(manifest,indent=2)+"\n")
src=root/"assets-source/ui";src.mkdir(parents=True,exist_ok=True)
original=src/psd.name
if not original.exists() or original.read_bytes()!=data:original.write_bytes(data)
print("PSD_EXTRACT_OK",len(manifest),"source preserved",original.stat().st_size)
