"""Derive a non-destructive head albedo matching the back of the original female body.

Source base-color atlas of the female body is UV sampled at *rear-facing skin
vertices*, not guessed from a front screenshot or generic skin-color preset.
Head skin chroma is LAB-transferred toward that sampled reference, preserving
visible sculpt detail, pores, highlights, lips/eyes and original UV coordinates.
Original .glb, three PBR maps, skeletons and texture dimensions remain unchanged.
Requires Pillow with LittleCMS (PIL.ImageCms). Never called by export CI.
"""
import hashlib
import io
import json
import pathlib
import statistics
import struct
from PIL import Image, ImageCms, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
BODY = ROOT / "godot/assets/female_no_race_base.glb"
HEAD = ROOT / "godot/assets/appearance/heads/female_goblin_head_only.glb"
OUTPUT = ROOT / "godot/assets/appearance/heads/female_goblin_head_body_matched_basecolor.png"

def source_data(path):
    data = path.read_bytes()
    magic, version, total = struct.unpack_from("<4sII", data, 0)
    assert magic == b"glTF" and version == 2 and total == len(data)
    json_length, json_tag = struct.unpack_from("<II", data, 12)
    assert json_tag == 0x4E4F534A
    document = json.loads(data[20:20 + json_length])
    bin_pos = 20 + json_length
    bin_len, bin_tag = struct.unpack_from("<II", data, bin_pos)
    assert bin_tag == 0x004E4942
    binary = data[bin_pos + 8:bin_pos + 8 + bin_len]
    return document, binary

def vectors(document, binary, accessor_idx):
    accessor = document["accessors"][accessor_idx]
    view = document["bufferViews"][accessor["bufferView"]]
    assert accessor["componentType"] == 5126
    count = {"VEC2": 2, "VEC3": 3}[accessor["type"]]
    fmt = "<" + "f" * count
    step = view.get("byteStride", struct.calcsize(fmt))
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return [struct.unpack_from(fmt, binary, start + i * step) for i in range(accessor["count"])]

def albedo_and_uv(document, binary):
    mesh = document["meshes"][0]["primitives"][0]
    attributes = mesh["attributes"]
    assert mesh["material"] == 0
    uv = vectors(document, binary, attributes["TEXCOORD_0"])
    position = vectors(document, binary, attributes["POSITION"])
    normal = vectors(document, binary, attributes["NORMAL"])
    texture_index = document["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    source_index = document["textures"][texture_index]["source"]
    view = document["bufferViews"][document["images"][source_index]["bufferView"]]
    start = view.get("byteOffset", 0)
    raw = binary[start:start + view["byteLength"]]
    original = Image.open(io.BytesIO(raw))
    assert original.size == (2048, 2048)
    return original, position, normal, uv

def at_uv(image, coords):
    x = min(image.width - 1, max(0, int(coords[0] * (image.width - 1))))
    y = min(image.height - 1, max(0, int(coords[1] * (image.height - 1))))
    return image.getpixel((x,y))[:3]

def median_color(pixels):
    assert len(pixels) >= 75
    return tuple(int(statistics.median(pixel[band] for pixel in pixels)) for band in range(3))

def skin_vertex_samples(image, pos, normals, uv, body):
    samples = []
    hsv = image.convert("HSV")
    for p, n, coord in zip(pos, normals, uv):
        if body:
            # Original body rear-facing torso/back and shoulders, away from limbs.
            if not (.65 <= p[1] <= 1.40 and abs(p[0]) < .18 and n[2] < -.40):
                continue
        else:
            # Original head's crown/cheeks/outer ears, excluding eyes and mouth.
            if not (-.115 <= p[1] <= .135 and n[2] > -.7):
                continue
        c = at_uv(image, coord)
        if body:
            if not (c[0] > 140 and c[0] > c[1] * 1.18 and c[1] > c[2] * 1.13):
                continue
        else:
            h, s, v = at_uv(hsv,coord)
            if not (29 <= h <= 52 and s > 65 and v > 65):
                continue
        samples.append(c)
    return samples

def smooth_mask(original):
    hue, sat, val = original.convert("RGB").convert("HSV").split()
    # Original atlas is olive-yellow; inner-ear reds and lips use red hue.
    # Gentle falloffs avoid hard lines around texture highlights and creases.
    def peak(value, left, middle_l, middle_r, right):
        if value <= left or value >= right:
            return 0
        if value < middle_l:
            return round(255 * (value - left) / (middle_l - left))
        if value > middle_r:
            return round(255 * (right - value) / (right - middle_r))
        return 255
    hmask = hue.point([peak(i,22,29,53,63) for i in range(256)])
    smask = sat.point([peak(i,24,65,254,255) for i in range(256)])
    vmask = val.point([peak(i,20,56,254,255) for i in range(256)])
    mask = ImageChops.multiply(ImageChops.multiply(hmask,smask),vmask)
    return mask.filter(ImageFilter.GaussianBlur(1.1))

def transfer_lab(rgb, source, target):
    srgb = ImageCms.createProfile("sRGB")
    lab = ImageCms.createProfile("LAB")
    to_lab = ImageCms.buildTransformFromOpenProfiles(srgb,lab,"RGB","LAB")
    to_rgb = ImageCms.buildTransformFromOpenProfiles(lab,srgb,"LAB","RGB")
    def as_lab(color):
        return ImageCms.applyTransform(Image.new("RGB",(1,1),color),to_lab).getpixel((0,0))
    from_lab = as_lab(source)
    to_lab_sample = as_lab(target)
    shifts = [to_lab_sample[i] - from_lab[i] for i in range(3)]
    old = ImageCms.applyTransform(rgb.convert("RGB"),to_lab)
    channels = []
    for channel, shift in zip(old.split(),shifts):
        channels.append(channel.point([min(255,max(0,k+shift)) for k in range(256)]))
    corrected = ImageCms.applyTransform(Image.merge("LAB",channels),to_rgb)
    return corrected,from_lab,to_lab_sample,shifts

def main():
    body_doc,body_bin=source_data(BODY)
    head_doc,head_bin=source_data(HEAD)
    body_image, body_pos, body_normals, body_uv = albedo_and_uv(body_doc, body_bin)
    head_image, head_pos, head_normals, head_uv = albedo_and_uv(head_doc, head_bin)
    body_pixels=skin_vertex_samples(body_image, body_pos, body_normals, body_uv,True)
    head_pixels=skin_vertex_samples(head_image, head_pos, head_normals, head_uv,False)
    source=median_color(head_pixels)
    target=median_color(body_pixels)
    corrected,lab_from,lab_to,shifts=transfer_lab(head_image.convert("RGB"),source,target)
    mask=smooth_mask(head_image)
    matched=Image.composite(corrected,head_image.convert("RGB"),mask)
    if "A" in head_image.getbands():
        matched.putalpha(head_image.getchannel("A"))
    OUTPUT.parent.mkdir(parents=True,exist_ok=True)
    matched.save(OUTPUT,optimize=True,compress_level=6)
    assert matched.size == head_image.size
    # Input assets are only read, not changed by the generator.
    print("REAR_BODY_COLOR_TARGET",target,"samples",len(body_pixels))
    print("HEAD_SKIN_COLOR_SOURCE",source,"samples",len(head_pixels))
    print("LAB_SHIFT",shifts,"source",lab_from,"target",lab_to)
    print("DERIVED_HEAD_BASECOLOR",OUTPUT,"size",OUTPUT.stat().st_size,"sha256",hashlib.sha256(OUTPUT.read_bytes()).hexdigest())
    print("UV_NORMAL_METALLIC_ROUGHNESS_AND_ORIGINAL_TEXTURES_UNTOUCHED")

if __name__ == "__main__":
    main()
