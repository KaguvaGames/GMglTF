"""Writes the .bbmodel test files of the self-test (datafiles/blockbench) and what has to come out of them
(expected.json). The models are made for this project (CC0). The numbers are worked out here with plain matrices, by
other code than GMglTF_Blockbench.gml's, from the description in docs/BLOCKBENCH.md.

    python tools/make_blockbench.py
"""
import base64, copy, io, json, math, os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "source", "GMglTF_gml", "datafiles", "blockbench")


def rot(axis, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    m = np.eye(4)
    a, b = [(1, 2), (2, 0), (0, 1)][axis]
    m[a, a] = c; m[b, b] = c; m[a, b] = -s; m[b, a] = s
    return m


def move(v):
    m = np.eye(4); m[:3, 3] = v
    return m


def zyx(a): return rot(2, a[2]) @ rot(1, a[1]) @ rot(0, a[0])     # cubes and groups: x turns first
def xyz(a): return rot(0, a[0]) @ rot(1, a[1]) @ rot(2, a[2])     # free meshes: z turns first


def png(w, h, f):
    im = Image.new("RGBA", (w, h))
    im.putdata([f(x, y) for y in range(h) for x in range(w)])
    b = io.BytesIO(); im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


TEX = [
    dict(name="tiles.png", id="0", uuid="tex-0", width=16, height=16, uv_width=16, uv_height=16, render_mode="default", render_sides="auto", source=png(16, 16, lambda x, y: (40 + x * 12, 60 + y * 10, 200 if (x // 4 + y // 4) % 2 else 90, 255))),
    # two frames under each other: 32 x 64 pixels, but its numbers count 32 x 32
    dict(name="fire.png", id="1", uuid="tex-1", width=32, height=64, uv_width=32, uv_height=32, render_mode="emissive", render_sides="double", fps=5, source=png(32, 64, lambda x, y: (255, (x * 7 + y * 3) % 200, 30 if y < 32 else 90, 255))),
]

SIDES = {  # corners for top left, top right, bottom left, bottom right; 1 = the higher end
    "north": ([(1, 1, 0), (0, 1, 0), (1, 0, 0), (0, 0, 0)], (0, 0, -1)), "south": ([(0, 1, 1), (1, 1, 1), (0, 0, 1), (1, 0, 1)], (0, 0, 1)),
    "east": ([(1, 1, 1), (1, 1, 0), (1, 0, 1), (1, 0, 0)], (1, 0, 0)), "west": ([(0, 1, 0), (0, 1, 1), (0, 0, 0), (0, 0, 1)], (-1, 0, 0)),
    "up": ([(0, 1, 0), (1, 1, 0), (0, 1, 1), (1, 1, 1)], (0, 1, 0)), "down": ([(0, 0, 1), (1, 0, 1), (0, 0, 0), (1, 0, 0)], (0, -1, 0))}


def cube_points(e, res, textures, fmt="free"):
    """[(position before the cube's own turn, normal, uv)] and the area"""
    f, t, o = np.array(e["from"], float), np.array(e["to"], float), np.array(e.get("origin", [0, 0, 0]), float)
    a = e.get("rotation", [0, 0, 0])
    mid, half = (f + t) / 2, ((t - f) / 2 + e.get("inflate", 0)) * np.array(e.get("stretch", [1, 1, 1]), float)
    lo, hi = mid - half - o, mid + half - o
    if e.get("rescale"):
        k = np.ones(3)
        for i in range(3):
            g = abs(a[i]); g = 90 - g if g > 45 else g
            for j in range(3):
                if j != i: k[j] /= math.cos(math.radians(g))
        lo, hi = lo * k, hi * k
    m = move(o) @ zyx(a)
    pts, area = [], 0
    box = {}
    if e.get("box_uv"):
        X, Y, Z = [int(math.floor(v + 1e-7)) for v in (t - f)]
        u, v = e.get("uv_offset", [0, 0])
        box = dict(east=(0, Z, Z, Z + Y), north=(Z, Z, Z + X, Z + Y), west=(Z + X, Z, 2 * Z + X, Z + Y), south=(2 * Z + X, Z, 2 * Z + 2 * X, Z + Y), up=(Z + X, Z, Z, 0), down=(Z + 2 * X, 0, Z + X, Z))
        if e.get("mirror_uv"):
            box["east"], box["west"] = box["west"], box["east"]
            box = {n: (r[2], r[1], r[0], r[3]) for n, r in box.items()}
        box = {n: (r[0] + u, r[1] + v, r[2] + u, r[3] + v) for n, r in box.items()}
    for name, (corners, normal) in SIDES.items():
        face = e["faces"][name]
        if face.get("texture", -1) is None: continue
        r = box.get(name, face["uv"])
        tex = face.get("texture", -1)
        w, h, k = res[0], res[1], 1
        if fmt == "free" and tex >= 0: w, h = textures[tex]["uv_width"], textures[tex]["uv_height"]
        if tex >= 0: k = round((textures[tex]["height"] / textures[tex]["width"]) / (textures[tex]["uv_height"] / textures[tex]["uv_width"]))
        ring = [(r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3])]       # around the picture from the top left
        turn = face.get("rotation", 0) // 90
        # turned clockwise: the top left corner shows what was at the bottom left
        tl, tr, br, bl = [ring[(i - turn) % 4] for i in range(4)]
        for c, uv in zip(corners, (tl, tr, bl, br)):
            p = [hi[i] if c[i] else lo[i] for i in range(3)]
            pts.append((m @ np.array(p + [1]), m @ np.array(list(normal) + [0]), (uv[0] / w, uv[1] / h / k), 0))
        s = hi - lo
        area += abs({0: s[1] * s[2], 1: s[0] * s[2], 2: s[0] * s[1]}[[abs(n) for n in normal].index(1)])
    return pts, area


def mesh_points(e, textures, rings):
    m = move(e.get("origin", [0, 0, 0])) @ xyz(e.get("rotation", [0, 0, 0]))
    v = {k: np.array(p, float) for k, p in e["vertices"].items()}
    pts, area, sums, faces = [], 0, {}, []
    for key, f in e["faces"].items():
        ring = rings.get(key, f["vertices"])
        a, b, c = v[ring[0]], v[ring[1]], v[ring[2]]
        n = np.cross(b - a, c - a); n /= np.linalg.norm(n)
        for i in range(1, len(ring) - 1): area += np.linalg.norm(np.cross(v[ring[i]] - a, v[ring[i + 1]] - a)) / 2
        for k in ring: sums[k] = sums.get(k, 0) + n
        faces.append((f, ring, n))
    for f, ring, n in faces:
        t = textures[f["texture"]]
        for k in ring:
            nn = sums[k] / np.linalg.norm(sums[k]) if e.get("shading") == "smooth" else n
            pts.append((m @ np.array(list(v[k]) + [1]), m @ np.array(list(nn) + [0]), (f["uv"][k][0] / t["uv_width"], f["uv"][k][1] / t["uv_height"]), k))
    return pts, area


# ---------------------------------------------------------------------------------------------- animation
def curve(keys, t, loops=False):
    """keys: [(time, kind, arriving, leaving, handles)] for one axis; the value may be a function of the time"""
    val = lambda x: x(t) if callable(x) else x
    if t < keys[0][0]: return val(keys[0][2])
    i = max(k for k in range(len(keys)) if keys[k][0] <= t + 1e-9)
    a = keys[i]
    if i == len(keys) - 1 or a[1] == "step": return val(a[3])
    b = keys[i + 1]
    s = (t - a[0]) / (b[0] - a[0]); va, vb = val(a[3]), val(b[2])
    if a[1] == "linear" and b[1] in ("linear", "step"): return va + (vb - va) * s
    if "catmullrom" in (a[1], b[1]):
        p = keys[i - 1][3] if i > 0 else (keys[-2][3] if loops and len(keys) > 2 else a[3])
        n = keys[i + 2][2] if i + 2 < len(keys) else (keys[1][2] if loops and len(keys) > 2 else b[2])
        p, n = val(p), val(n)
        return 0.5 * (2 * va + (vb - p) * s + (2 * p - 5 * va + 4 * vb - n) * s * s + (3 * va - p - 3 * vb + n) * s ** 3)
    gap = b[0] - a[0]
    x1, y1 = (min(max(a[4][2], 0), gap), a[4][3]) if a[1] == "bezier" else (0, 0)
    x2, y2 = (max(min(b[4][0], 0), -gap), b[4][1]) if b[1] == "bezier" else (0, 0)
    P = [(0, va), (x1, va + y1), (gap + x2, vb + y2), (gap, vb)]
    lo, hi = 0, 1
    at = lambda q, j: (1 - q) ** 3 * P[0][j] + 3 * (1 - q) ** 2 * q * P[1][j] + 3 * (1 - q) * q * q * P[2][j] + q ** 3 * P[3][j]
    for _ in range(60):
        q = (lo + hi) / 2
        if at(q, 0) < t - a[0]: lo = q
        else: hi = q
    return at(q, 1)


class Key:
    def __init__(self, time, kind, value, leave=None, left=None, right=None):
        # left, right: handles ([times], [values])
        self.time, self.kind, self.value, self.leave = time, kind, value, leave
        self.left, self.right = left or ([-0.1] * 3, [0] * 3), right or ([0.1] * 3, [0] * 3)

    def axis(self, i, fns):
        f = lambda v: fns[v] if isinstance(v, str) else v
        return (self.time, self.kind, f(self.value[i]), f((self.leave or self.value)[i]), (self.left[0][i], self.left[1][i], self.right[0][i], self.right[1][i]))

    def json(self, channel, old):
        flip = [1, 1, 1]
        if old and channel == "rotation": flip = [-1, -1, 1]
        if old and channel == "position": flip = [-1, 1, 1]
        def text(v, s):
            if isinstance(v, str): return "-(%s)" % v if s < 0 else v
            return str(v * s)
        out = dict(channel=channel, uuid="k", time=self.time, color=-1, interpolation=self.kind,
                   data_points=[{n: text(v[i], flip[i]) for i, n in enumerate("xyz")} for v in ([self.value] + ([self.leave] if self.leave else []))])
        if self.kind == "bezier":
            out.update(bezier_linked=False, bezier_left_time=self.left[0], bezier_left_value=[a * b for a, b in zip(self.left[1], flip)], bezier_right_time=self.right[0], bezier_right_value=[a * b for a, b in zip(self.right[1], flip)])
        return out


FNS = {  # what the expressions are worth
    "math.sin(query.anim_time * 180) * 30": lambda t: math.sin(math.radians(t * 180)) * 30,
    "q.anim_time > 0.5 ? math.lerp(0, 40, q.anim_time - 0.5) : -10 + 2 * 3": lambda t: 40 * (t - 0.5) if t > 0.5 else -4,
    "Math.clamp(-q.anim_time * 20, -12, 0) + math.mod(-7, 4) + math.pow(2, 3) / 0": lambda t: max(-12, min(0, -t * 20)) - 3,
    "v.lift * 2 + variable.own": lambda t: 2 * 2.5 + (1.5 + t),
    "!(1 == 2) && 3 >= 3 ? math.hermite_blend(0.25) * 16 : 99": lambda t: (3 * 0.0625 - 2 * 0.015625) * 16,
}

GROUPS = {  # name: (parent, origin, rotation)
    "body": (None, [0, 8, 0], [0, 30, 0]), "arm": ("body", [6, 10, 1], [20, -35, 50]), "hand": ("arm", [12, 10, 2], [0, 0, -15]), "tail": (None, [0, 4, 6], [-25, 0, 0])}
def uv4(u, v, w=4, h=4): return [u, v, u + w, v + h]
def faces(tex, turns=(0,) * 6, uv=None):
    return {n: dict(uv=(uv or [uv4(i % 4 * 4, i // 4 * 4) for i in range(6)])[i], texture=tex, **({"rotation": turns[i]} if turns[i] else {})) for i, n in enumerate(SIDES)}
CUBES = [
    ("body", dict(name="turned", uuid="c-turned", **{"from": [-3, 4, -2]}, to=[3, 12, 3], origin=[1, 6, 0], rotation=[10, 25, -40], faces=faces(0))),
    ("arm", dict(name="faces", uuid="c-faces", **{"from": [6, 9, 0]}, to=[12, 11, 3], origin=[6, 10, 1], faces=faces(0, (90, 180, 270, 0, 90, 270)))),
    ("hand", dict(name="fire", uuid="c-fire", **{"from": [12, 8.5, 0]}, to=[14, 12, 4], origin=[12, 10, 2], rotation=[0, 0, 22.5], inflate=0.25, faces=faces(1, uv=[uv4(8, 4, 8, 16)] * 6))),
    ("tail", dict(name="box", uuid="c-box", **{"from": [-1, 3, 6]}, to=[2, 5.5, 10], origin=[0, 4, 6], box_uv=True, mirror_uv=True, uv_offset=[1, 2], inflate=-0.2, faces=faces(0))),
]
FLAT = dict(name="open", uuid="c-open", **{"from": [-8, 0, -8]}, to=[-4, 5, -5], origin=[-6, 0, -6], stretch=[1.5, 1, 0.5], faces=faces(0))
FLAT["faces"]["up"]["texture"] = None      # this side isn't there
del FLAT["faces"]["down"]["texture"]       # and this one has no picture: a plain colour
MESH = dict(name="roof", uuid="m-roof-1", type="mesh", origin=[1, 14, -1], rotation=[30, 0, 65], shading="flat",
            vertices=dict(aa=[-3, 0, -3], bb=[3, 0, -3], cc=[3, 0, 3], dd=[-3, 0, 3], ee=[0, 4, 0]),
            faces={"f1": dict(vertices=["aa", "bb", "ee"][::-1], uv=dict(aa=[0, 0], bb=[4, 0], ee=[2, 4]), texture=0), "f2": dict(vertices=["bb", "cc", "ee"][::-1], uv=dict(bb=[0, 0], cc=[4, 0], ee=[2, 4]), texture=0),
                   "f3": dict(vertices=["cc", "dd", "ee"][::-1], uv=dict(cc=[0, 0], dd=[4, 0], ee=[2, 4]), texture=0), "f4": dict(vertices=["dd", "aa", "ee"][::-1], uv=dict(dd=[0, 0], aa=[4, 0], ee=[2, 4]), texture=0),
                   # the corners of this one aren't in the order around it
                   "f5": dict(vertices=["aa", "bb", "dd", "cc"], uv=dict(aa=[8, 8], bb=[12, 8], cc=[12, 12], dd=[8, 12]), texture=0)})
RINGS = {"f5": ["dd", "aa", "bb", "cc"]}
SMOOTH = copy.deepcopy(MESH); SMOOTH.update(name="smooth", uuid="m-smooth", origin=[-9, 6, 4], rotation=[0, 40, 0], shading="smooth")
SMOOTH["faces"]["f5"]["vertices"] = ["dd", "aa", "bb", "cc"]
ANIMS = {
    "linear": ("loop", 1.0, {("body", "rotation"): [Key(0, "linear", [0, 0, 0]), Key(0.5, "linear", [30, -20, 45]), Key(1, "linear", [0, 0, 0])], ("body", "position"): [Key(0.2, "linear", [1, 2, 3]), Key(0.8, "linear", [-4, 5, 0])], ("hand", "scale"): [Key(0, "linear", [1, 1, 1]), Key(1, "linear", [2, 0.5, 1.5])]}),
    "smooth": ("loop", 1.2, {("arm", "rotation"): [Key(0, "catmullrom", [0, 0, 0]), Key(0.4, "catmullrom", [40, 10, -30]), Key(0.6, "linear", [10, 0, 60]), Key(1.2, "catmullrom", [0, 0, 0])], ("tail", "position"): [Key(0.1, "catmullrom", [0, 1, 0]), Key(0.5, "catmullrom", [3, -2, 1]), Key(1, "catmullrom", [0, 4, -2])]}),
    "handles": ("once", 1.0, {("arm", "position"): [Key(0, "bezier", [0, 0, 0], right=([0.4, 0.2, 0.1], [0, 5, -3])), Key(1, "bezier", [8, 0, 4], left=([-0.5, -0.1, -0.9], [0, -6, 2]))], ("tail", "rotation"): [Key(0, "bezier", [0, 0, 0], right=([0.3] * 3, [60, 0, -20])), Key(0.5, "linear", [-20, 10, 5]), Key(1, "bezier", [0, 90, 0], left=([-2] * 3, [10, 20, 30]))]}),
    "steps": ("hold", 1.5, {("body", "position"): [Key(0, "step", [0, 0, 0]), Key(0.5, "step", [0, 6, 0]), Key(1, "linear", [2, 2, 2])], ("arm", "rotation"): [Key(0, "linear", [0, 0, 0]), Key(0.5, "linear", [0, 0, 60], leave=[0, 0, -60]), Key(1, "linear", [0, 0, 0])]}),
    "sums": ("loop", 1.0, {("body", "rotation"): [Key(0, "linear", ["math.sin(query.anim_time * 180) * 30", 0, "Math.clamp(-q.anim_time * 20, -12, 0) + math.mod(-7, 4) + math.pow(2, 3) / 0"])], ("tail", "position"): [Key(0, "linear", ["q.anim_time > 0.5 ? math.lerp(0, 40, q.anim_time - 0.5) : -10 + 2 * 3", "v.lift * 2 + variable.own", "!(1 == 2) && 3 >= 3 ? math.hermite_blend(0.25) * 16 : 99"])]}),
}
TIMES = {"linear": [0, 0.1, 0.3, 0.5, 0.9, 1], "smooth": [0, 0.1, 0.2, 0.5, 0.8, 1.1], "handles": [0, 0.1, 0.4, 0.7, 0.9], "steps": [0.1, 0.45, 0.6, 0.9, 1.2], "sums": [0, 0.2, 0.5, 0.7, 1]}


def pose(anim, t):
    val = {}
    if anim:
        loop, _, tracks = ANIMS[anim]
        for (g, ch), keys in tracks.items(): val[g, ch] = [curve([k.axis(i, FNS) for k in keys], t, loop == "loop") for i in range(3)]
    world = {}
    for g, (par, o, r) in GROUPS.items():
        po = GROUPS[par][1] if par else [0, 0, 0]
        p, a, s = val.get((g, "position"), [0] * 3), val.get((g, "rotation"), [0] * 3), val.get((g, "scale"), [1] * 3)
        world[g] = (world[par] if par else np.eye(4)) @ move(np.array(o) - po + p) @ zyx(np.array(r) + a) @ np.diag(list(s) + [1])
    return world


def expect(world, parts):
    """parts: [(group or None, points in the model's space)] -> numbers x y z nx ny nz u v"""
    out = []
    for g, pts in parts:
        m = world[g] @ move(-np.array(GROUPS[g][1], float)) if g else np.eye(4)
        nm = np.linalg.inv(m[:3, :3]).T
        for p, n, uv, _k in pts:
            q, d = (m @ p)[:3] / 16, nm @ n[:3]
            out.append(list(q) + list(d / np.linalg.norm(d)) + list(uv))
    return out


def tidy(rows):
    seen, out = set(), []
    for r in rows:
        k = tuple(round(v, 4) + 0.0 for v in r)
        if k not in seen: seen.add(k); out += [round(v, 5) + 0.0 for v in r]
    return out


def save(name, d):
    with open(os.path.join(OUT, name), "w", newline="\n") as f: json.dump(d, f, separators=(",", ":"))


def anim_json(old):
    out = []
    for n, (loop, length, tracks) in ANIMS.items():
        an = {}
        for (g, ch), keys in tracks.items():
            an.setdefault("g-" + g, dict(name=g, type="bone", keyframes=[]))["keyframes"] += [k.json(ch, old) for k in keys][::-1]   # not in the order of time
        if n == "linear":
            an["effects"] = dict(name="Effects", type="effect", keyframes=[dict(channel="sound", time=0.5, data_points=[dict(effect="step", file="")]), dict(channel="particle", time=0.25, data_points=[dict(effect="dust", locator="tip", script="")])])
        out.append(dict(uuid="a-" + n, name=n, loop=loop, override=False, length=length, snapping=24, anim_time_update="", blend_weight="", start_delay="", loop_delay="", animators=an, markers=[dict(time=0.3, color=0, name="here")] if n == "linear" else []))
    out.append(dict(uuid="a-bad", name="chance", loop="loop", length=1, animators={"g-body": dict(name="body", type="bone", keyframes=[dict(channel="rotation", time=0, interpolation="linear", data_points=[dict(x="math.random(0, 5)", y="0", z="0")])])}))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    exp = {}
    cubes = [(g, dict(c, box_uv=c.get("box_uv", False))) for g, c in CUBES]
    parts, area = [], 0
    for g, c in cubes + [(None, FLAT)]:
        p, a = cube_points(c, (16, 16), TEX); parts.append((g, p)); area += a
    for g, m in (("body", MESH), (None, SMOOTH)):
        p, a = mesh_points(m, TEX, RINGS); parts.append((g, p)); area += a
    elements = [dict(c, type="cube") for _, c in cubes] + [FLAT, MESH, SMOOTH, dict(name="tip", uuid="l-tip", type="locator", position=[14, 10, 2]), dict(name="gone", uuid="c-gone", **{"from": [0, 0, 0]}, to=[40, 40, 40], visibility=False, faces=faces(0))]

    def tree(g, old):
        kids = [tree(k, old) for k, v in GROUPS.items() if v[0] == g] + [c["uuid"] for q, c in cubes if q == g] + (["m-roof-1"] if g == "body" else []) + (["l-tip"] if g == "hand" else [])
        d = dict(uuid="g-" + g, isOpen=True, children=kids)
        if old: d.update(name=g, origin=GROUPS[g][1], rotation=GROUPS[g][2], color=0, export=True)
        return d
    base = dict(name="kinds", model_identifier="", visible_box=[1, 1, 0], variable_placeholders="variable.own = 1.5 + q.anim_time\nq.never = slider('x')", resolution=dict(width=16, height=16), textures=TEX)
    roots = [g for g, v in GROUPS.items() if v[0] is None]
    new = dict(meta=dict(format_version="5.0", model_format="free", box_uv=False), **base, elements=elements, groups=[dict(name=g, uuid="g-" + g, origin=o, rotation=r, export=True, visibility=True, children=[]) for g, (_, o, r) in GROUPS.items()],
               outliner=[tree(g, False) for g in roots] + ["c-open", "m-smooth"], animations=anim_json(False))   # c-gone is in no group at all
    old = dict(meta=dict(format_version="4.10", model_format="free", box_uv=False), **base, elements=elements, outliner=[tree(g, True) for g in roots] + ["c-open", "m-smooth", "c-gone"], animations=anim_json(True))
    save("kinds.bbmodel", new); save("kinds_4.bbmodel", old)
    exp["kinds"] = dict(area=round(area / 256, 5), poses=[dict(animation="", time=0, points=tidy(expect(pose(None, 0), parts)))])
    for n, ts in TIMES.items():
        for t in ts: exp["kinds"]["poses"].append(dict(animation=n, time=t, points=tidy(expect(pose(n, t), parts))))
    m = pose(None, 0)["hand"] @ np.array([2, 0, 0, 1]); exp["kinds"]["tip"] = [round(v / 16, 5) for v in m[:3]]

    # a block for a block game: 0 to 16, no bones, turned parts made longer
    leaf = dict(name="leaf", uuid="j-1", **{"from": [0.8, 0, 7]}, to=[15.2, 16, 9], origin=[8, 8, 8], rotation=[0, 45, 0], rescale=True, faces=faces(0), light_emission=15)
    stone = dict(name="stone", uuid="j-2", **{"from": [2, 0, 2]}, to=[14, 3, 14], origin=[8, 0, 8], rotation=[0, 0, 22.5], faces=faces(0))
    jt = [dict(TEX[0], uv_width=32, uv_height=32)]     # not used by this kind: the resolution counts
    save("block.bbmodel", dict(meta=dict(format_version="4.9", model_format="java_block", box_uv=False), name="block", resolution=dict(width=16, height=16), elements=[leaf, stone], textures=[jt[0]],
                               outliner=[dict(name="ignored", uuid="jg", origin=[5, 5, 5], rotation=[0, 90, 0], children=["j-1", "j-2"])]))
    p1, a1 = cube_points(leaf, (16, 16), TEX, "java"); p2, a2 = cube_points(stone, (16, 16), TEX, "java")
    exp["block"] = dict(area=round((a1 + a2) / 256, 5), poses=[dict(animation="", time=0, points=tidy(expect({}, [(None, p1), (None, p2)])))])

    # an armature: a strip that bends, weights on its corners
    n = 6
    verts, fc, weights = {}, {}, [{}, {}]
    for i in range(n + 1):
        for s in (0, 1):
            k = "v%d%d" % (i, s)
            verts[k] = [s * 4 - 2, i * 4, 0]
            w = min(max((i - 2) / 2, 0), 1)
            weights[0]["m-stri:" + k] = (1 - w) * 0.5; weights[1]["m-stri:" + k] = w * 0.5   # they don't add up to 1
    for i in range(n): fc["f%d" % i] = dict(vertices=["v%d0" % i, "v%d1" % i, "v%d1" % (i + 1), "v%d0" % (i + 1)], uv={"v%d0" % i: [0, i], "v%d1" % i: [4, i], "v%d1" % (i + 1): [4, i + 1], "v%d0" % (i + 1): [0, i + 1]}, texture=0)
    strip = dict(name="strip", uuid="m-strip", type="mesh", origin=[3, 1, 0], rotation=[0, 0, 0], vertices=verts, faces=fc)
    save("bones.bbmodel", dict(meta=dict(format_version="5.0", model_format="free", box_uv=False), name="bones", resolution=dict(width=16, height=16), textures=[TEX[0]],
        elements=[strip, dict(name="armature", uuid="arm-1", type="armature"), dict(name="low", uuid="b-1", type="armature_bone", origin=[3, 1, 0], rotation=[0, 0, 0], length=12, vertex_weights=weights[0]), dict(name="high", uuid="b-2", type="armature_bone", origin=[0, 12, 0], rotation=[0, 90, 0], length=12, vertex_weights=weights[1])],
        groups=[], outliner=[dict(uuid="arm-1", isOpen=True, children=["m-strip", dict(uuid="b-1", isOpen=True, children=[dict(uuid="b-2", isOpen=True, children=[])])])],
        animations=[dict(uuid="a-b", name="bend", loop="loop", length=1, animators={"b-2": dict(name="high", type="armature_bone", keyframes=[Key(0, "linear", [0, 0, 0]).json("rotation", False), Key(1, "linear", [60, 0, 0]).json("rotation", False)])})]))
    pts, area = mesh_points(strip, TEX, {})
    poses = []
    for t in (0, 0.5, 1):
        b1 = move([3, 1, 0]); b2r = b1 @ move([0, 12, 0]) @ zyx([0, 90, 0]); b2 = b1 @ move([0, 12, 0]) @ zyx([60 * t, 90, 0])
        rows = []
        for p, nrm, uv, k in pts:
            w = weights[1]["m-stri:" + k] * 2
            s = (1 - w) * np.eye(4) + w * b2 @ np.linalg.inv(b2r)
            d = s[:3, :3] @ nrm[:3]
            rows.append(list((s @ p)[:3] / 16) + list(d / np.linalg.norm(d)) + list(uv))
        poses.append(dict(animation="bend" if t else "", time=t, points=tidy(rows)))
    exp["bones"] = dict(area=round(area / 256, 5), poses=poses)
    save("expected.json", exp)
    for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))


if __name__ == "__main__":
    main()
