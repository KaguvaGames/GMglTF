"""Makes a smaller copy of a .glb by scaling its embedded images down (the demo ships a few Khronos sample models
whose 2048x2048 textures weigh 8-10 MB). Geometry, animation and everything else are copied unchanged.

    python tools/shrink_glb.py <in.glb> <out.glb> [max_size=512]

PNG images with transparency stay PNG; the others become JPEG (quality 88). Needs Pillow.
"""
import io, json, struct, sys
from PIL import Image


def read_glb(path):
    data = open(path, "rb").read()
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    assert magic == b"glTF" and version == 2, "not a GLB 2.0 file"
    off, js, bin_ = 12, None, b""
    while off < length:
        clen, ctype = struct.unpack_from("<I4s", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == b"JSON":
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == b"BIN\0":
            bin_ = chunk
        off += 8 + clen
    return js, bin_


def shrink_image(raw, max_size):
    im = Image.open(io.BytesIO(raw))
    alpha = im.mode in ("RGBA", "LA") or (im.mode == "P" and "transparency" in im.info)
    if alpha:
        im = im.convert("RGBA")
        if im.getextrema()[3][0] == 255:
            alpha = False
    if not alpha:
        im = im.convert("RGB")
    w, h = im.size
    k = min(1.0, max_size / max(w, h))
    if k < 1.0:
        im = im.resize((max(1, int(w * k)), max(1, int(h * k))), Image.LANCZOS)
    out = io.BytesIO()
    if alpha:
        im.save(out, "PNG", optimize=True)
        return out.getvalue(), "image/png"
    im.save(out, "JPEG", quality=88, optimize=True)
    return out.getvalue(), "image/jpeg"


def main():
    src, dst = sys.argv[1], sys.argv[2]
    max_size = int(sys.argv[3]) if len(sys.argv) > 3 else 512
    js, bin_ = read_glb(src)
    views = js.get("bufferViews", [])
    images = js.get("images", [])
    replaced = {}
    for im in images:
        if "bufferView" not in im:
            continue
        v = views[im["bufferView"]]
        raw = bin_[v.get("byteOffset", 0): v.get("byteOffset", 0) + v["byteLength"]]
        new, mime = shrink_image(raw, max_size)
        replaced[im["bufferView"]] = new
        im["mimeType"] = mime
    # rebuild the binary chunk view by view (4-byte aligned)
    out = bytearray()
    for i, v in enumerate(views):
        if v.get("buffer", 0) != 0:
            continue
        payload = replaced.get(i)
        if payload is None:
            payload = bin_[v.get("byteOffset", 0): v.get("byteOffset", 0) + v["byteLength"]]
        while len(out) % 4:
            out.append(0)
        v["byteOffset"] = len(out)
        v["byteLength"] = len(payload)
        out += payload
    while len(out) % 4:
        out.append(0)
    js["buffers"][0]["byteLength"] = len(out)
    js.setdefault("asset", {})["extras"] = {"note": "textures scaled to %d px for the GMglTF demo" % max_size}
    jb = json.dumps(js, separators=(",", ":")).encode("utf-8")
    while len(jb) % 4:
        jb += b" "
    total = 12 + 8 + len(jb) + 8 + len(out)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(jb), b"JSON") + jb)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
    print("%s: %d -> %d bytes" % (dst, len(open(src, "rb").read()), total))


if __name__ == "__main__":
    main()
