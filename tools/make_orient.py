"""Writes datafiles/models/orient.glb: a one-sided textured quad facing +Z (glTF's front) with "GMglTF R ->" written
on it, for checking the axis conversion by eye. From the front the text must read left to right; a mirrored
conversion shows it backwards, and wrong culling hides the quad from the front. Made for this project (CC0).

    python tools/make_orient.py
"""
import io, json, os, struct
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "source", "GMglTF_gml", "datafiles", "models", "orient.glb")

img = Image.new("RGBA", (256, 256), (40, 90, 170, 255))
d = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("arialbd.ttf", 54)
except OSError:
    font = ImageFont.load_default()
d.text((20, 30), "GMglTF", fill=(255, 255, 255, 255), font=font)
d.text((20, 110), "R", fill=(255, 220, 60, 255), font=font)
d.polygon([(110, 125), (200, 125), (200, 105), (240, 140), (200, 175), (200, 155), (110, 155)], fill=(230, 60, 50, 255))
d.text((20, 190), "front", fill=(200, 230, 255, 255), font=ImageFont.truetype("arialbd.ttf", 30) if font != ImageFont.load_default() else font)
png = io.BytesIO()
img.save(png, "PNG")
png = png.getvalue()

# quad: x -0.5..0.5, y 0..1, z 0, normal +Z; uv (0,0) = top-left; counter-clockwise seen from +Z
pos = [(-0.5, 0, 0), (0.5, 0, 0), (0.5, 1, 0), (-0.5, 1, 0)]
uv = [(0, 1), (1, 1), (1, 0), (0, 0)]
idx = [0, 1, 2, 0, 2, 3]
bin_ = b"".join(struct.pack("<3f", *p) for p in pos)
bin_ += b"".join(struct.pack("<3f", 0, 0, 1) for _ in pos)
bin_ += b"".join(struct.pack("<2f", *t) for t in uv)
bin_ += b"".join(struct.pack("<H", i) for i in idx)
bin_ += b"\0\0"  # pad to 4
img_off = len(bin_)
bin_ += png
while len(bin_) % 4:
    bin_ += b"\0"
g = {
    "asset": {"version": "2.0", "generator": "GMglTF make_orient.py"},
    "scene": 0, "scenes": [{"nodes": [0]}],
    "nodes": [{"name": "orient", "mesh": 0}],
    "meshes": [{"name": "quad", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
    "materials": [{"name": "label", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0}}],
    "textures": [{"source": 0}],
    "images": [{"bufferView": 4, "mimeType": "image/png"}],
    "buffers": [{"byteLength": len(bin_)}],
    "bufferViews": [
        {"buffer": 0, "byteOffset": 0, "byteLength": 48},
        {"buffer": 0, "byteOffset": 48, "byteLength": 48},
        {"buffer": 0, "byteOffset": 96, "byteLength": 32},
        {"buffer": 0, "byteOffset": 128, "byteLength": 12},
        {"buffer": 0, "byteOffset": img_off, "byteLength": len(png)},
    ],
    "accessors": [
        {"bufferView": 0, "componentType": 5126, "count": 4, "type": "VEC3", "min": [-0.5, 0, 0], "max": [0.5, 1, 0]},
        {"bufferView": 1, "componentType": 5126, "count": 4, "type": "VEC3"},
        {"bufferView": 2, "componentType": 5126, "count": 4, "type": "VEC2"},
        {"bufferView": 3, "componentType": 5123, "count": 6, "type": "SCALAR"},
    ],
}
js = json.dumps(g, separators=(",", ":")).encode()
while len(js) % 4:
    js += b" "
glb = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_))
glb += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bin_
open(OUT, "wb").write(glb)
print(OUT, len(glb))
