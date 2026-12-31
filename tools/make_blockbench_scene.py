"""Writes the .bbmodel files of the demo's meadow (datafiles/blockbench): golem, chick, butterfly and a kit of plants and
rocks. Shapes, pictures and movements are made here for this project (CC0); the files open in Blockbench.

    python tools/make_blockbench_scene.py
"""
import base64, io, json, math, os, random, uuid
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "source", "GMglTF_gml", "datafiles", "blockbench")
FACES = ["north", "east", "south", "west", "up", "down"]


def noise(w, h, cell, rng):
    """smooth noise 0..1"""
    gw, gh = int(w / cell) + 2, int(h / cell) + 2
    g = rng.random((gh, gw))
    y, x = np.mgrid[0:h, 0:w] / cell
    xi, yi = x.astype(int), y.astype(int); fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (g[yi, xi] * (1 - fx) + g[yi, xi + 1] * fx) * (1 - fy) + (g[yi + 1, xi] * (1 - fx) + g[yi + 1, xi + 1] * fx) * fy


def shades(v, colors):
    """0..1 -> one of a few colours: painted, not photographed"""
    i = np.clip((v * len(colors)).astype(int), 0, len(colors) - 1)
    return np.array(colors, float)[i]


def full(rgb):
    a = np.zeros(rgb.shape[:2] + (4,)); a[..., :3] = rgb; a[..., 3] = 255
    return a


MOSS = [(58, 92, 34), (76, 118, 40), (98, 142, 46), (128, 168, 58)]


def stone(tone=0, moss=0.6, cracks=1):
    base = [[(88, 92, 104), (108, 112, 122), (126, 129, 136), (146, 148, 152)], [(98, 92, 88), (120, 113, 106), (139, 131, 121), (160, 151, 138)], [(74, 78, 92), (92, 97, 110), (108, 113, 124), (124, 129, 138)]][tone]

    def paint(side, w, h, rng):
        v = noise(w, h, 5, rng) * 0.6 + noise(w, h, 2.2, rng) * 0.4
        v = (v - v.min()) / max(1e-6, v.max() - v.min())
        c = shades(v * 0.95, base)
        for _ in range(int(cracks * (1 + w * h / 260))):
            x, y = rng.integers(0, w), rng.integers(0, h); dx = rng.choice([-1, 1])
            for _i in range(int(rng.integers(3, 9))):
                if 0 <= x < w and 0 <= y < h:
                    c[y, x] = np.array(base[0]) * 0.72
                    if y + 1 < h: c[y + 1, x] = np.minimum(255, c[y + 1, x] * 1.08)
                if rng.random() < 0.6: y += 1
                if rng.random() < 0.7: x += dx
        if side in ("north", "east", "south", "west"):
            c[0] *= 1.16; c[-1] *= 0.80; c[:, 0] *= 1.05; c[:, -1] *= 0.90
            if moss:
                deep = noise(w, 1, 3, rng)[0] * h * 0.55 * moss + rng.random(w) * 2
                for x in range(w):
                    for y in range(min(h, int(deep[x]))):
                        c[y, x] = MOSS[min(3, max(0, int(3.2 - y / max(1, deep[x]) * 2.4 + rng.random() * 0.9)))]
                    y = int(deep[x])
                    if 0 < y < h: c[y, x] *= 0.72
        elif side == "up":
            m = noise(w, h, 4, rng) * 0.7 + noise(w, h, 1.7, rng) * 0.3
            g = shades(noise(w, h, 2.4, rng) * 0.6 + rng.random((h, w)) * 0.4, MOSS)
            k = m < moss * 0.95 + 0.05 if moss else np.zeros((h, w), bool)
            c[k] = g[k]
        else: c *= 0.7
        return full(np.clip(c, 0, 255))
    return paint


def flat(colors, cell=2.5, edge=True):
    def paint(side, w, h, rng):
        c = shades(noise(w, h, cell, rng) * 0.7 + rng.random((h, w)) * 0.3, colors)
        if edge and side in ("north", "east", "south", "west"): c[0] *= 1.08; c[-1] *= 0.84
        return full(np.clip(c, 0, 255))
    return paint


def bark(side, w, h, rng):
    if side in ("up", "down"): return full(shades(np.hypot(*(np.mgrid[0:h, 0:w] - np.array([h / 2, w / 2])[:, None, None])) % 2.4 / 2.4, [(150, 112, 70), (178, 138, 88)]))
    v = np.repeat(rng.random((1, w)), h, 0) * 0.7 + noise(w, h, 2, rng) * 0.4
    return full(shades(v * 0.92, [(72, 50, 36), (92, 65, 45), (112, 80, 55), (134, 99, 68)]))


def leaves(colors):
    def paint(side, w, h, rng):
        v = noise(w, h, 3, rng) * 0.5 + rng.random((h, w)) * 0.5
        a = full(shades(np.clip(v + (0.16 if side == "up" else (-0.18 if side == "down" else 0)), 0, 0.999), colors))
        a[..., 3] = np.where(rng.random((h, w)) < 0.07, 0, 255)     # small holes
        for e in (a[0], a[-1], a[:, 0], a[:, -1]): e[:, 3] = np.where(rng.random(len(e)) < 0.42, 0, 255)
        return a
    return paint


def picture(rows, colors):
    """a drawing: one letter for each pixel"""
    def paint(side, w, h, rng):
        a = np.zeros((h, w, 4))
        for y in range(h):
            for x in range(w):
                ch = rows[y][x] if y < len(rows) and x < len(rows[y]) else "."
                if ch != ".": a[y, x] = list(colors[ch]) + [255]
        return a
    return paint


def blades(height, colors, tips=None):
    def paint(side, w, h, rng):
        a = np.zeros((h, w, 4))
        for x0 in range(w):
            if rng.random() < 0.25: continue
            t, x, d = int(height * h * (0.45 + 0.55 * rng.random())), float(x0), rng.choice([-0.22, 0, 0.22])
            for i in range(t):
                xi = int(x)
                if 0 <= xi < w:
                    k = i / max(1, h)
                    a[h - 1 - i, xi] = list(np.array(colors[min(len(colors) - 1, int(k * len(colors)))]) * (0.92 + 0.16 * rng.random())) + [255]
                x += d
        if tips:
            for _ in range(3):
                x, y = rng.integers(1, w - 2), rng.integers(0, int(h * 0.45)); c = tips[rng.integers(0, len(tips))]
                a[y:y + 3, x] = [70, 120, 40, 255]
                for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (-1, 1), (0, -1), (1, -1)):
                    if 0 <= x + dx < w and 0 <= y + dy < h: a[y + dy, x + dx] = list(np.array(c) * (1.0 if dy < 1 else 0.86)) + [255]
                a[y, x] = [250, 215, 90, 255]
        return a
    return paint


def glow(color, core=(255, 255, 235)):
    def paint(side, w, h, rng):
        y, x = np.mgrid[0:h, 0:w]; d = np.maximum(abs(x - (w - 1) / 2) / max(1, w / 2), abs(y - (h - 1) / 2) / max(1, h / 2))
        return full(np.array(core, float) * (1 - d[..., None]) + np.array(color, float) * d[..., None])
    return paint


class Model:
    def __init__(self, name, size, seed, glowing=False):
        self.name, self.size, self.rng = name, size, np.random.default_rng(seed)
        self.ids = random.Random(seed)
        self.sheet = [np.zeros((size, size, 4)), np.zeros((128, 128, 4))]
        self.shelf = [[1, 1, 0], [1, 1, 0]]
        self.elements, self.groups, self.tree, self.anims, self.glowing, self.index = [], {}, [], [], glowing, {}

    def id(self): return str(uuid.UUID(int=self.ids.getrandbits(128), version=4))

    def patch(self, sheet, a):
        h, w = a.shape[:2]; s = self.shelf[sheet]; size = len(self.sheet[sheet])
        if s[0] + w + 1 > size: s[0], s[1], s[2] = 1, s[1] + s[2] + 2, 0
        x, y = s[0], s[1]
        if y + h + 1 > size: raise SystemExit("%s: the picture is full" % self.name)
        self.sheet[sheet][y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(a, ((1, 1), (1, 1), (0, 0)), "edge")
        s[0] += w + 2; s[2] = max(s[2], h)
        return [x, y, x + w, y + h]

    def group(self, name, origin, parent=None, rotation=(0, 0, 0)):
        g = dict(name=name, uuid=self.id(), origin=list(origin), rotation=list(rotation), color=0, export=True, visibility=True, isOpen=True, children=[])
        self.groups[name] = g
        (self.groups[parent]["children"] if parent else self.tree).append(g)
        return name

    def add(self, group, e):
        e.update(uuid=self.id(), color=0, export=True, visibility=True)
        self.elements.append(e)
        (self.groups[group]["children"] if group else self.tree).append(e["uuid"])

    def cube(self, group, size, at, paint, rotation=(0, 0, 0), sheet=0, name="cube", skip=(), inflate=0, density=1, light=0):
        """at: the middle of the cube"""
        lo = [at[i] - size[i] / 2 for i in range(3)]; hi = [at[i] + size[i] / 2 for i in range(3)]
        faces = {}
        for f in FACES:
            w, h = dict(north=(0, 1), south=(0, 1), east=(2, 1), west=(2, 1), up=(0, 2), down=(0, 2))[f]
            w, h = max(1, round(size[w] * density)), max(1, round(size[h] * density))
            thin = size[dict(north=2, south=2, east=0, west=0, up=1, down=1)[f]]
            edge = [size[i] for i in range(3)].count(0) and thin != 0      # the thin sides of a flat one
            if f in skip or edge: faces[f] = dict(uv=[0, 0, 0, 0], texture=None); continue
            faces[f] = dict(uv=self.patch(sheet, paint(f, w, h, self.rng)), texture=sheet)
        e = dict(name=name, box_uv=False, rescale=False, locked=False, light_emission=light, render_order="default", allow_mirror_modeling=True, **{"from": lo}, to=hi, autouv=0, origin=list(at), rotation=list(rotation), faces=faces, type="cube")
        if inflate: e["inflate"] = inflate
        self.add(group, e)

    def cross(self, group, w, h, at, paint, turn=45, name="plant"):
        """two flat ones through each other; the same picture on both"""
        for a in (turn, turn + 90):
            self.cube(group, (w, h, 0), (at[0], at[1] + h / 2, at[2]), paint, (0, a, 0), name=name)

    def spike(self, group, at, r, h, paint, rotation=(0, 0, 0), sides=5, sheet=0, name="crystal", waist=0.0):
        """a mesh: a many-sided needle, with a waist two points long"""
        v, faces = {}, {}
        ring = lambda k, y, rr: [v.setdefault("%s%d" % (k, i), [rr * math.cos(2 * math.pi * i / sides), y, rr * math.sin(2 * math.pi * i / sides)]) for i in range(sides)]
        ring("a", 0, r); ring("b", h * 0.68, r * (0.86 + waist)); v["t"] = [0, h, 0]; v["o"] = [0, -r * 0.5, 0]
        for i in range(sides):
            j = (i + 1) % sides
            p = self.patch(sheet, paint("north", max(2, round(r * 1.2)), max(3, round(h * 0.7)), self.rng))
            A, B, C, D = "a%d" % i, "a%d" % j, "b%d" % j, "b%d" % i
            faces["s%d" % i] = dict(vertices=[D, C, B, A], uv={A: [p[0], p[3]], B: [p[2], p[3]], C: [p[2], p[1]], D: [p[0], p[1]]}, texture=sheet)
            faces["t%d" % i] = dict(vertices=["t", C, D], uv={D: [p[0], p[3]], C: [p[2], p[3]], "t": [(p[0] + p[2]) / 2, p[1]]}, texture=sheet)
            faces["o%d" % i] = dict(vertices=["o", A, B], uv={A: [p[0], p[1]], B: [p[2], p[1]], "o": [(p[0] + p[2]) / 2, p[3]]}, texture=sheet)
        self.add(group, dict(name=name, type="mesh", origin=list(at), rotation=list(rotation), vertices=v, faces=faces, shading="flat", locked=False))

    def animation(self, name, length, loop, tracks, sounds=()):
        """tracks: {(group, channel): [(time, x, y, z[, kind])]}"""
        an = {}
        for (g, ch), keys in tracks.items():
            a = an.setdefault(self.groups[g]["uuid"], dict(name=g, type="bone", keyframes=[]))
            for k in keys:
                a["keyframes"].append(dict(channel=ch, data_points=[dict(x=str(round(k[1], 3)) if not isinstance(k[1], str) else k[1], y=str(round(k[2], 3)) if not isinstance(k[2], str) else k[2], z=str(round(k[3], 3)) if not isinstance(k[3], str) else k[3])], uuid=self.id(), time=round(k[0], 4), color=-1, interpolation=k[4] if len(k) > 4 else "catmullrom", **({"uniform": False} if ch == "scale" else {})))
        if sounds: an["effects"] = dict(name="Effects", type="effect", keyframes=[dict(channel="sound", data_points=[dict(effect=s, file="")], uuid=self.id(), time=t, color=-1, interpolation="linear") for t, s in sounds])
        self.anims.append(dict(uuid=self.id(), name=name, loop=loop, override=False, length=length, snapping=24, selected=False, anim_time_update="", blend_weight="", start_delay="", loop_delay="", animators=an))

    def save(self):
        tex = []
        for i, a in enumerate(self.sheet[:2 if self.glowing else 1]):
            n = len(a); b = io.BytesIO(); Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(b, "PNG", optimize=True)
            tex.append(dict(name=self.name + ("_glow" if i else "") + ".png", id=str(i), uuid=self.id(), width=n, height=n, uv_width=n, uv_height=n, particle=False, render_mode="emissive" if i else "default", render_sides="auto", wrap_mode="limited", frame_time=1, visible=True, internal=True, saved=False, relative_path="", source="data:image/png;base64," + base64.b64encode(b.getvalue()).decode()))
        groups = []
        def walk(g):
            groups.append({k: g[k] for k in ("name", "uuid", "origin", "rotation", "color", "export", "visibility")})
            return dict(uuid=g["uuid"], isOpen=True, children=[walk(c) if isinstance(c, dict) else c for c in g["children"]])
        tree = [walk(g) if isinstance(g, dict) else g for g in self.tree]
        d = dict(meta=dict(format_version="5.0", model_format="free", box_uv=False), name=self.name, model_identifier="", visible_box=[1, 1, 0], variable_placeholders="", variable_placeholder_buttons=[], timeline_setups=[], unhandled_root_fields={},
                 resolution=dict(width=self.size, height=self.size), elements=self.elements, groups=groups, outliner=tree, textures=tex, animations=self.anims)
        p = os.path.join(OUT, self.name + ".bbmodel")
        with open(p, "w", newline="\n") as f: json.dump(d, f, separators=(",", ":"))
        print(self.name, os.path.getsize(p), "bytes,", len(self.elements), "elements,", len(self.anims), "animations")


# ------------------------------------------------------------------------------------------------------- the golem
def leg_angles(hip, ankle, up, low):
    """thigh and shin turns (about x, degrees) that bring the ankle to a place. Places: (z, y); the front is -z"""
    dz, dy = ankle[0] - hip[0], ankle[1] - hip[1]
    d = min(math.hypot(dz, dy), up + low - 0.05)
    a = math.degrees(math.atan2(-dz, -dy))                       # 0 = straight down, + = to the front
    k = math.degrees(math.acos(max(-1, min(1, (up * up + d * d - low * low) / (2 * up * d)))))
    n = 180 - math.degrees(math.acos(max(-1, min(1, (up * up + low * low - d * d) / (2 * up * low)))))
    return a + k, -n                                             # + turns a leg that hangs down to the front


def golem():
    m = Model("golem", 512, 11, True)
    G, W, D = stone(0), stone(1, 0.5), stone(2, 0.35)
    bare = stone(2, 0)
    rune = glow((40, 215, 235))
    m.group("root", (0, 0, 0)); m.group("hips", (0, 27, 0), "root")
    m.cube("hips", (26, 11, 19), (0, 28, 1), stone(2, 0.2)); m.cube("hips", (17, 8, 21), (0, 24, 0), bare)
    m.group("chest", (0, 33, 1), "hips")
    m.cube("chest", (44, 26, 27), (0, 47, 1), G, name="chest"); m.cube("chest", (36, 9, 23), (0, 63, 3), stone(0, 1.0), (4, 0, 0), name="back")
    m.cube("chest", (30, 9, 24), (0, 35, 0), D, name="belly"); m.cube("chest", (13, 10, 12), (-14, 63, 7), stone(1, 0.9), (12, 25, -8)); m.cube("chest", (10, 9, 10), (13, 65, 9), stone(2, 0.9), (-8, 38, 10))
    m.cube("chest", (12, 12, 2), (0, 46, -13.2), bare, (0, 0, 45), name="shield"); m.cube("chest", (6, 6, 1), (0, 46, -14.2), rune, (0, 0, 45), 1, name="heart", skip=("south",))
    for s in (-1, 1): m.cube("chest", (2, 9, 1), (s * 13, 45, -12.4), rune, (0, 0, s * 24), 1, name="rune", skip=("south",))
    grass, bloom = blades(1.0, [(56, 96, 34), (84, 132, 44), (124, 170, 60)]), blades(1.0, [(56, 96, 34), (84, 132, 44), (124, 170, 60)], [(240, 120, 150), (250, 250, 245), (245, 200, 70)])
    for x, z, p, w in ((-12, 0, grass, 14), (3, 4, bloom, 15), (12, -2, grass, 12), (-3, -4, bloom, 13), (-15, 8, bloom, 12)): m.cross("chest", w, 10, (x, 66.5, z), p, 30 + x * 3)
    # a small tree on its back
    m.group("sapling", (8, 67, 6), "chest"); m.cube("sapling", (3, 14, 3), (8, 74, 6), bark, (0, 20, 0)); lv = leaves([(70, 124, 46), (92, 152, 54), (122, 180, 66), (156, 206, 84)])
    m.cube("sapling", (15, 9, 15), (8, 83, 6), lv, (0, 15, 0)); m.cube("sapling", (10, 6, 10), (8, 90, 6), lv, (0, 50, 0)); m.cube("sapling", (8, 6, 8), (15, 79, 9), lv, (0, 35, 0))

    m.group("head", (0, 57, -11), "chest")
    m.cube("head", (21, 17, 17), (0, 59, -19), stone(1, 0.7), name="skull"); m.cube("head", (23, 5, 5), (0, 62.5, -27), stone(0, 0.8), (6, 0, 0), name="brow"); m.cube("head", (5, 6, 4), (0, 56.5, -28.5), stone(1, 0), name="nose")
    m.cube("head", (4, 4, 0.8), (-5.5, 57.5, -27.7), flat([(20, 24, 30), (28, 32, 38)])); m.cube("head", (4, 4, 0.8), (5.5, 57.5, -27.7), flat([(20, 24, 30), (28, 32, 38)]))
    m.group("eyes", (0, 57.5, -28), "head")
    for s in (-1, 1): m.cube("eyes", (4, 4, 0.6), (s * 5.5, 57.5, -28.1), rune, sheet=1, name="eye", skip=("south",))
    m.group("jaw", (0, 53, -16), "head"); m.cube("jaw", (19, 6, 16), (0, 50, -19.5), stone(2, 0.15), name="jaw")
    m.cross("head", 12, 9, (-3, 67, -20), bloom, 20); m.cross("head", 10, 7, (6, 67, -16), grass, 60)
    for s, n in ((-1, "l"), (1, "r")):
        m.spike("head", (s * 11, 61, -17), 2.6, 10, stone(2, 0), (0, 0, -s * 62), name="horn")
        m.group("arm_" + n, (s * 25, 57, 0), "chest"); m.cube("arm_" + n, (17, 15, 18), (s * 27, 57, 0), stone(1, 0.95), (0, s * 8, s * -8), name="shoulder"); m.cube("arm_" + n, (12, 20, 12), (s * 28, 44, 0), D)
        m.spike("arm_" + n, (s * 31, 62, 3), 3, 11, glow((60, 190, 235), (190, 255, 255)), (10, 0, s * -28), sheet=1); m.spike("arm_" + n, (s * 27, 63, -3), 2, 7, glow((60, 190, 235), (190, 255, 255)), (-14, 0, s * -12), sheet=1)
        m.group("fore_" + n, (s * 28, 36, 0), "arm_" + n); m.cube("fore_" + n, (17, 20, 18), (s * 28.5, 25, 0), stone(0, 0.6), name="forearm")
        for i in range(2): m.cube("fore_" + n, (1, 2, 11), (s * 37.4, 22 + i * 6, 0), rune, sheet=1, name="band", skip=("east" if s < 0 else "west",))
        m.group("hand_" + n, (s * 28, 15, 0), "fore_" + n); m.cube("hand_" + n, (15, 9, 15), (s * 28.5, 10.5, 0), D, name="palm")
        for i in range(3): m.cube("hand_" + n, (4.4, 8, 5), (s * 28.5 - 5 + i * 5, 4.5, -5), stone(1, 0), name="finger")
        m.cube("hand_" + n, (4.4, 7, 5), (s * 22, 6, 4), stone(1, 0), name="thumb")
        m.group("leg_" + n, (s * 9.5, 25, 0), "hips"); m.cube("leg_" + n, (14, 14, 15), (s * 10, 19, 0), D, name="thigh")
        m.group("shin_" + n, (s * 9.5, 14, 0), "leg_" + n); m.cube("shin_" + n, (15, 11, 16), (s * 10, 9, 0), stone(0, 0.4), name="shin")
        m.group("foot_" + n, (s * 9.5, 5, 0), "shin_" + n); m.cube("foot_" + n, (17, 6, 23), (s * 10, 3, -3), stone(2, 0.3), name="foot")
        for i in range(3): m.cube("foot_" + n, (4.6, 4, 4), (s * 10 - 5.4 + i * 5.4, 2, -16), stone(1, 0), name="toe")

    # asleep: sitting, knees up, arms around them, head down. Everything is told against the standing pose
    sit = {("hips", "position"): (0, -17, 6), ("hips", "rotation"): (6, 0, 0), ("chest", "rotation"): (-26, 0, 3), ("head", "rotation"): (-34, 0, 10), ("eyes", "scale"): (1, 0.01, 1), ("jaw", "rotation"): (0, 0, 0)}
    for s, n in ((-1, "l"), (1, "r")):
        sit.update({("leg_" + n, "rotation"): (92, s * -14, 0), ("shin_" + n, "rotation"): (-112, 0, 0), ("foot_" + n, "rotation"): (20, 0, 0),
                    ("arm_" + n, "rotation"): (58, 0, s * -6), ("fore_" + n, "rotation"): (30, s * 58, 0), ("hand_" + n, "rotation"): (10, s * 20, 0)})
    def held(v): return [(0,) + tuple(v), (4,) + tuple(v)]
    sleep = {k: held(v) for k, v in sit.items()}
    c, h, p = sit["chest", "rotation"], sit["head", "rotation"], sit["hips", "position"]
    sleep["chest", "rotation"] = [(0, *c), (2, c[0] + 2.4, c[1], c[2]), (4, *c)]
    sleep["head", "rotation"] = [(0, *h), (2.2, h[0] + 3.5, h[1], h[2] - 1), (4, *h)]
    sleep["chest", "scale"] = [(0, 1, 1, 1), (2, 1.012, 1.02, 1.03), (4, 1, 1, 1)]
    m.animation("sleep", 4, "loop", sleep)

    # waking up: the eyes, a look around, then up on its feet
    stand = {k: ((1, 1, 1) if k[1] == "scale" else (0, 0, 0)) for k in sit}
    wake = {}
    for k, v in sit.items(): wake[k] = [(0, *v), (1.3, *v), (2.2, *v)]
    wake["eyes", "scale"] = [(0, 1, 0.01, 1, "linear"), (0.5, 1, 0.01, 1, "linear"), (0.62, 1, 0.45, 1, "linear"), (0.8, 1, 0.4, 1, "linear"), (0.9, 1, 0.02, 1, "linear"), (1.0, 1, 0.02, 1, "linear"), (1.15, 1, 1, 1, "linear"), (5, 1, 1, 1, "linear")]
    wake["head", "rotation"] = [(0, *h), (0.5, *h), (1.3, 14, 0, 0), (1.8, 12, 30, 4), (2.3, 12, 30, 4), (2.9, 10, -28, -4), (3.3, 6, -20, 0), (4.2, 8, 0, 0), (5, 0, 0, 0)]
    wake["chest", "rotation"] = [(0, *c), (0.5, *c), (1.3, -16, 0, 0), (2.4, -16, 4, 0), (3.1, -38, 0, 0), (3.8, -30, 0, 0), (4.4, 7, 0, 0), (5, 0, 0, 0)]
    # hands on the ground first, then the legs push. The feet stay where they are
    feet = 6 - 11.0
    hips = [(0, *p), (2.4, *p), (2.9, 0, -17.5, 7), (3.5, 0, -11, -1), (4.1, 0, -2.5, -3), (4.6, 0, 0.0, -0.5), (5, 0, 0, 0)]
    wake["hips", "position"] = hips
    wake["hips", "rotation"] = [(0, 6, 0, 0), (2.4, 6, 0, 0), (3.1, -12, 0, 0), (4.0, -8, 0, 0), (4.6, 2, 0, 0), (5, 0, 0, 0)]
    for s, n in ((-1, "l"), (1, "r")):
        leg, shin, foot = [(0, *sit["leg_" + n, "rotation"]), (2.4, *sit["leg_" + n, "rotation"])], [(0, *sit["shin_" + n, "rotation"]), (2.4, *sit["shin_" + n, "rotation"])], [(0, *sit["foot_" + n, "rotation"]), (2.4, *sit["foot_" + n, "rotation"])]
        for t, _x, y, z in hips[2:]:
            tilt = np.interp(t, [2.4, 3.1, 4.0, 4.6, 5], [6, -12, -8, 2, 0])
            ank = -7 + 7 * max(0, (t - 3.5) / 1.5)
            a, b = leg_angles((z, 25 + y), (ank, 5), 11, 9)
            leg.append((t, a - tilt, 0, 0)); shin.append((t, b, 0, 0)); foot.append((t, -a - b, 0, 0))
        wake["leg_" + n, "rotation"], wake["shin_" + n, "rotation"], wake["foot_" + n, "rotation"] = leg, shin, foot
        wake["arm_" + n, "rotation"] = [(0, *sit["arm_" + n, "rotation"]), (1.6, *sit["arm_" + n, "rotation"]), (2.5, 34, 0, s * 18), (3.1, 34, 0, s * 20), (3.8, 26, 0, s * 14), (4.5, -10, 0, s * 9), (5, 0, 0, s * 3)]
        wake["fore_" + n, "rotation"] = [(0, *sit["fore_" + n, "rotation"]), (1.6, *sit["fore_" + n, "rotation"]), (2.5, 24, 0, 0), (3.1, 44, 0, 0), (3.8, 22, 0, 0), (4.5, 24, 0, 0), (5, 8, 0, 0)]
        wake["hand_" + n, "rotation"] = [(0, *sit["hand_" + n, "rotation"]), (2.5, -20, 0, 0), (3.1, -40, 0, 0), (3.8, -20, 0, 0), (5, 0, 0, 0)]
    m.animation("wake", 5, "hold", wake, [(0.6, "eyes"), (2.9, "rumble"), (4.6, "step")])

    # walking: the feet are led along the ground, the legs follow. One round is 1.6 s and STRIDE long
    n_keys, period, stride, lift = 16, 1.6, 30.0, 6.0
    walk = {k: [] for k in [("hips", "position"), ("hips", "rotation"), ("chest", "rotation"), ("head", "rotation"), ("eyes", "scale")]}
    for i in range(n_keys + 1):
        u = i / n_keys; t = u * period; w = 2 * math.pi * u
        y = -2.2 + 1.2 * math.cos(2 * w + 0.5); x = 2.6 * math.sin(w); tilt = -5
        walk["hips", "position"].append((t, x, y, 0)); walk["hips", "rotation"].append((t, tilt, 7 * math.sin(w + 0.4), 3 * math.sin(w)))
        walk["chest", "rotation"].append((t, -3 + 2 * math.cos(2 * w), -12 * math.sin(w + 0.4), -4 * math.sin(w))); walk["head", "rotation"].append((t, 8 - 3 * math.cos(2 * w - 0.6), 6 * math.sin(w + 0.4), 0)); walk["eyes", "scale"].append((t, 1, 1, 1))
        for s, n in ((-1, "l"), (1, "r")):
            q = (u + (0.5 if s > 0 else 0)) % 1
            down = 0.6
            if q < down: fz, fy, toe = -stride * down / 2 + stride * q, 5, 0       # on the ground: back with the ground
            else:
                k = (q - down) / (1 - down); e = k * k * (3 - 2 * k)
                fz, fy, toe = stride * down / 2 - stride * down * e, 5 + lift * math.sin(math.pi * k) ** 1.0, -22 * math.sin(math.pi * min(1, k * 1.4)) + 12 * max(0, k - 0.6)
            a, b = leg_angles((0, 25 + y), (fz, fy), 11, 9)
            for nm, v in (("leg_", (a - tilt, -7 * math.sin(w + 0.4), -3 * math.sin(w))), ("shin_", (b, 0, 0)), ("foot_", (-a - b + toe, 0, 0))): walk.setdefault((nm + n, "rotation"), []).append((t, *v))
            sw = math.cos(2 * math.pi * (q + 0.0))
            walk.setdefault(("arm_" + n, "rotation"), []).append((t, 6 - 17 * sw, 0, s * 4)); walk.setdefault(("fore_" + n, "rotation"), []).append((t, 16 - 8 * sw, 0, 0)); walk.setdefault(("hand_" + n, "rotation"), []).append((t, 6 * -sw, 0, 0))
    walk = {k: [(*v, "linear") for v in vs] for k, vs in walk.items()}
    m.animation("walk", period, "loop", walk, [(0.02, "step"), (0.8, "step")])
    look = {("hips", "position"): [(0, 0, 0, 0), (1.5, 0, -0.6, 0), (3, 0, 0, 0)], ("chest", "rotation"): [(0, 0, 0, 0), (1.5, 1.6, 0, 0), (3, 0, 0, 0)], ("head", "rotation"): [(0, 0, 0, 0), (0.6, 4, -38, 12), (2.2, 4, -40, 16), (3, 0, 0, 0)], ("eyes", "scale"): [(0, 1, 1, 1, "linear"), (1.2, 1, 1, 1, "linear"), (1.28, 1, 0.05, 1, "linear"), (1.38, 1, 1, 1, "linear"), (3, 1, 1, 1, "linear")]}
    for s, n in ((-1, "l"), (1, "r")): look["arm_" + n, "rotation"] = [(0, 0, 0, s * 3), (1.5, 3, 0, s * 4), (3, 0, 0, s * 3)]; look["fore_" + n, "rotation"] = [(0, 8, 0, 0), (1.5, 11, 0, 0), (3, 8, 0, 0)]
    m.animation("look", 3, "loop", look)
    m.save()


def chick():
    m = Model("chick", 64, 5)
    Y = flat([(238, 186, 52), (248, 204, 74), (255, 220, 104)]); B = flat([(224, 112, 34), (240, 134, 46)])
    m.group("body", (0, 4, 0)); m.cube("body", (8, 7, 9), (0, 6, 0.5), Y); m.cube("body", (4, 3, 3), (0, 8, 5.5), Y, (28, 0, 0), name="tail")
    m.group("head", (0, 9, -3), "body")
    def face(side, w, h, rng):
        a = Y(side, w, h, rng)
        if side == "north":
            for x in (0, 5): a[2:4, x] = [34, 28, 30, 255]; a[2, x] = [250, 250, 250, 255]
            a[4, 0] = a[4, 5] = [250, 160, 110, 255]
        return a
    m.cube("head", (6, 6, 6), (0, 11.5, -4), face); m.spike("head", (0, 10.8, -7), 1.5, 3, B, (-90, 0, 0), 4, name="beak"); m.cube("head", (1, 2.4, 1), (0, 15, -3.6), Y, (20, 0, 0), name="crest")
    for s, n in ((-1, "l"), (1, "r")):
        m.group("wing_" + n, (s * 4, 8.5, -1), "body"); m.cube("wing_" + n, (1, 5, 6), (s * 4.5, 6.5, 0.8), flat([(226, 168, 44), (240, 190, 62)]))
        m.group("leg_" + n, (s * 2, 3, 0.5)); m.cube("leg_" + n, (1, 3, 1), (s * 2, 1.5, 0.5), B); m.cube("leg_" + n, (3, 0.6, 3.4), (s * 2, 0.3, -0.5), B, name="foot")
    walk = {("body", "position"): [(0, 0, 0, 0), (0.1, 0, 0.9, 0), (0.2, 0, 0, 0), (0.3, 0, 0.9, 0), (0.4, 0, 0, 0)], ("body", "rotation"): [(0, 0, 0, 0), (0.1, 0, 0, 9), (0.3, 0, 0, -9), (0.4, 0, 0, 0)], ("head", "rotation"): [(0, 6, 0, 0), (0.1, -6, 0, -5), (0.2, 6, 0, 0), (0.3, -6, 0, 5), (0.4, 6, 0, 0)],
            ("leg_l", "rotation"): [(0, 38, 0, 0), (0.2, -38, 0, 0), (0.4, 38, 0, 0)], ("leg_r", "rotation"): [(0, -38, 0, 0), (0.2, 38, 0, 0), (0.4, -38, 0, 0)]}
    m.animation("walk", 0.4, "loop", walk)
    m.animation("peck", 2.4, "loop", {("body", "rotation"): [(0, 0, 0, 0), (0.4, 0, 0, 0), (0.6, -34, 0, 0), (0.75, -26, 0, 0), (0.9, -36, 0, 0), (1.15, 0, 0, 0), (2.4, 0, 0, 0)], ("head", "rotation"): [(0, 0, 0, 0), (0.4, 0, 0, 0), (0.6, -38, 0, 0), (0.75, -20, 0, 0), (0.9, -40, 0, 0), (1.2, 0, 0, 0), (1.5, 0, 34, 8), (1.9, 0, 34, 8), (2.1, 0, -20, 0), (2.4, 0, 0, 0)]})
    m.animation("startle", 0.8, "once", {("body", "position"): [(0, 0, 0, 0), (0.1, 0, -1.5, 0), (0.32, 0, 13, 0), (0.6, 0, 0, 0), (0.68, 0, -1, 0), (0.8, 0, 0, 0)], ("leg_l", "position"): [(0, 0, 0, 0), (0.1, 0, 0, 0), (0.32, 0, 11, 0), (0.6, 0, 0, 0), (0.8, 0, 0, 0)], ("leg_r", "position"): [(0, 0, 0, 0), (0.1, 0, 0, 0), (0.32, 0, 11, 0), (0.6, 0, 0, 0), (0.8, 0, 0, 0)],
                 ("wing_l", "rotation"): [(0, 0, 0, 0), (0.12, 0, 0, -110), (0.2, 0, 0, -20), (0.28, 0, 0, -120), (0.36, 0, 0, -30), (0.44, 0, 0, -115), (0.6, 0, 0, 0), (0.8, 0, 0, 0)], ("wing_r", "rotation"): [(0, 0, 0, 0), (0.12, 0, 0, 110), (0.2, 0, 0, 20), (0.28, 0, 0, 120), (0.36, 0, 0, 30), (0.44, 0, 0, 115), (0.6, 0, 0, 0), (0.8, 0, 0, 0)]})
    m.animation("doze", 3, "loop", {("body", "position"): [(0, 0, -2.4, 0), (1.5, 0, -2.0, 0), (3, 0, -2.4, 0)], ("head", "rotation"): [(0, -14, 24, 0), (1.5, -10, 24, 0), (3, -14, 24, 0)], ("body", "scale"): [(0, 1, 1, 1), (1.5, 1.03, 1.05, 1.03), (3, 1, 1, 1)]})
    m.save()


def butterfly():
    m = Model("butterfly", 32, 8)
    m.group("body", (0, 0, 0)); m.cube("body", (1, 1, 6), (0, 0, 0), flat([(50, 38, 36), (70, 54, 46)]))
    wing = picture(["..aaa...", ".abbba..", "abwbbba.", "abbbbba.", ".abbba..", "..abbba.", "..abwba.", "...aaa.."], dict(a=(60, 40, 52), b=(255, 255, 255), w=(255, 255, 255)))
    for s, n in ((-1, "l"), (1, "r")):
        m.group("wing_" + n, (s * 0.5, 0.2, 0), "body"); m.cube("wing_" + n, (8, 0, 8), (s * 4.5, 0.2, 0), (lambda side, w, h, rng: wing(side, w, h, rng)) if s > 0 else (lambda side, w, h, rng: wing(side, w, h, rng)[:, ::-1]))
    # its wings are one line of text each: a wave of the time
    m.animation("fly", 0.5, "loop", {("wing_l", "rotation"): [(0, 0, 0, "-20 - math.sin(query.anim_time * 720) * 55", "linear")], ("wing_r", "rotation"): [(0, 0, 0, "20 + math.sin(query.anim_time * 720) * 55", "linear")], ("body", "position"): [(0, 0, "math.cos(query.anim_time * 720) * 1.2", 0, "linear")]})
    m.save()


def kit():
    m = Model("meadow", 512, 3)
    green = [[(50, 104, 46), (68, 128, 50), (92, 154, 58), (126, 182, 74)], [(74, 122, 40), (102, 150, 46), (138, 178, 58), (178, 206, 84)], [(178, 92, 116), (206, 122, 144), (230, 154, 172), (248, 190, 200)]]
    for i, g in enumerate(green):
        n = m.group("tree_%d" % i, (0, 0, 0)); h = (46, 34, 38)[i]
        m.cube(n, (9, h, 9), (0, h / 2, 0), bark, (0, 12, 0)); m.cube(n, (13, 5, 13), (0, 2.5, 0), bark, (0, 40, 0)); lv = leaves(g)
        for w, hh, x, y, z, a in ((44, 20, 0, h + 4, 0, 10), (32, 16, 3, h + 20, -2, 40), (18, 12, -1, h + 33, 1, 66), (22, 14, 20, h - 2, 8, 24), (20, 13, -19, h + 2, -9, 55)): m.cube(n, (w, hh, w), (x, y, z), lv, (0, a, 0), density=0.75)
    GR = [(54, 98, 36), (78, 130, 44), (112, 164, 56), (148, 194, 74)]
    for i in range(3): n = m.group("grass_%d" % i, (0, 0, 0)); m.cross(n, 14, (8, 11, 6)[i], (0, 0, 0), blades(1.0, GR), 45)
    for i, c in enumerate(([(238, 92, 86), (250, 140, 110)], [(250, 206, 72), (255, 232, 130)], [(250, 250, 248), (226, 232, 250)], [(160, 120, 226), (196, 160, 246)])): n = m.group("flower_%d" % i, (0, 0, 0)); m.cross(n, 13, 11, (0, 0, 0), blades(0.7, GR[:3], c), 45)
    for i, (w, hh, d) in enumerate(((22, 13, 18), (12, 8, 11), (34, 20, 26))): n = m.group("rock_%d" % i, (0, 0, 0)); m.cube(n, (w, hh, d), (0, hh / 2 - 1, 0), stone(i % 2, 0.7), (4, 20, -5)); m.cube(n, (w * 0.6, hh * 0.7, d * 0.7), (w * 0.4, hh * 0.3, d * 0.2), stone(2, 0.6), (-6, 50, 8))
    n = m.group("mushroom", (0, 0, 0)); cap = lambda side, w, h, rng: (lambda a: (a.__setitem__((rng.random((h, w)) < 0.16,), [250, 244, 232, 255]), a)[1])(flat([(188, 44, 40), (214, 62, 50)])(side, w, h, rng)) if side != "down" else flat([(232, 214, 186), (214, 194, 164)])(side, w, h, rng)
    for x, z, s in ((0, 0, 1.0), (6, 3, 0.65), (-4, 5, 0.5)): m.cube(n, (3 * s, 7 * s, 3 * s), (x, 3.5 * s, z), flat([(236, 222, 198), (222, 204, 176)])); m.cube(n, (10 * s, 4 * s, 10 * s), (x, 8 * s, z), cap, (0, 20 * s, 0)); m.cube(n, (6 * s, 2 * s, 6 * s), (x, 11 * s, z), cap, (0, 20 * s, 0))
    n = m.group("log", (0, 5, 0), rotation=(0, 24, 0)); m.cube(n, (40, 10, 10), (0, 5, 0), bark); m.cube(n, (5, 9, 5), (9, 12, 0), bark, (0, 0, -24)); m.cross(n, 10, 7, (-8, 10, 0), blades(1.0, GR), 30)
    n = m.group("ground", (0, 0, 0))    # not to be placed: its sides are the tiles of the hills
    m.cube(n, (32, 1, 32), (0, 0, 0), lambda side, w, h, rng: full(shades(noise(w, h, 5, rng) * 0.55 + rng.random((h, w)) * 0.45, [(84, 132, 46), (94, 144, 50), (106, 156, 55), (120, 170, 62)])), skip=("north", "south", "east", "west", "down"), name="grass")
    def soil(side, w, h, rng):
        a = shades(noise(w, h, 3, rng) * 0.6 + rng.random((h, w)) * 0.4, [(96, 70, 48), (112, 82, 56), (128, 95, 66), (146, 112, 80)])
        for x in range(w):
            for y in range(int(2 + rng.integers(0, 3))): a[y, x] = GR[int(rng.integers(1, 3))]
        return full(a)
    m.cube(n, (32, 8, 1), (0, 4, 20), soil, skip=("north", "up", "down", "east", "west"), name="soil")
    m.save()


if __name__ == "__main__":
    golem(); chick(); butterfly(); kit()
