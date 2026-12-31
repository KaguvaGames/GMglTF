# Makes the VRM test character of GMglTF: "Vesper", a small keeper of the stars. Everything (shape, bones, pictures, expressions, dance) is made
# by this script, so it is our own work: CC0. python tools/make_vrm.py [preview]   needs numpy and Pillow
# Metres, y up, she looks at +z, her left hand is at +x (VRM 1.0). The 0.x file is the same turned round, as that version wants.
import json, math, struct, sys, os, io
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'source', 'GMglTF_gml', 'datafiles', 'vrm')
rnd = np.random.RandomState(5)
pi = math.pi

def curve(points, t):
    """a smooth line through points (x, y), without overshoot"""
    p = np.array(points, float); x, y = p[:, 0], p[:, 1]
    d = np.diff(y) / np.diff(x); m = np.zeros(len(x)); m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1): m[i] = 0 if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
    t = np.clip(np.asarray(t, float), x[0], x[-1]); i = np.clip(np.searchsorted(x, t) - 1, 0, len(x) - 2)
    h = x[i + 1] - x[i]; u = (t - x[i]) / h
    return (2*u**3 - 3*u**2 + 1) * y[i] + (u**3 - 2*u**2 + u) * h * m[i] + (3*u**2 - 2*u**3) * y[i + 1] + (u**3 - u**2) * h * m[i + 1]
def spline(points, n):
    p = np.array(points, float); t = np.linspace(0, 1, len(p)); s = np.linspace(0, 1, n)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); k = np.clip((s * (len(p) - 1)).astype(int), 0, len(p) - 2); u = (s * (len(p) - 1) - k)[:, None]
    a, b, c, d = q[k], q[k + 1], q[k + 2], q[k + 3]
    return 0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u**2 + (3 * b - a - 3 * c + d) * u**3)
def unit(v): return v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))

# ------------------------------------------------------------------ bones
bones = []   # name, parent, place
index = {}
def bone(name, parent, at): index[name] = len(bones); bones.append((name, index.get(parent, -1), np.array(at, float)))
bone('hips', None, (0, .535, 0)); bone('spine', 'hips', (0, .59, -.002)); bone('chest', 'spine', (0, .665, -.004)); bone('neck', 'chest', (0, .795, -.008)); bone('head', 'neck', (0, .838, -.004))
for s, n in ((1, 'left'), (-1, 'right')):
    bone(n + 'Eye', 'head', (s * .002, .955, -.020)) # far behind the eye, on the face's own normal: so the iris slides along the face and not into it
    bone(n + 'UpperLeg', 'hips', (s * .042, .505, 0)); bone(n + 'LowerLeg', n + 'UpperLeg', (s * .044, .285, .004)); bone(n + 'Foot', n + 'LowerLeg', (s * .045, .065, -.008)); bone(n + 'Toes', n + 'Foot', (s * .046, .018, .055))
    bone(n + 'Shoulder', 'chest', (s * .020, .765, -.006)); bone(n + 'UpperArm', n + 'Shoulder', (s * .068, .762, -.006)); bone(n + 'LowerArm', n + 'UpperArm', (s * .180, .762, -.006)); bone(n + 'Hand', n + 'LowerArm', (s * .288, .762, -.004))
    for f, z, y, l in (('Index', .015, .764, .020), ('Middle', .005, .765, .022), ('Ring', -.005, .764, .020), ('Little', -.0145, .762, .016)):
        x = .328
        for k, part in enumerate(('Proximal', 'Intermediate', 'Distal')): bone(n + f + part, n + 'Hand' if k == 0 else last, (s * x, y, z)); last = n + f + part; x += l * (.75 if k == 0 else .6)
    for k, (part, x, z) in enumerate((('Metacarpal', .298, .014), ('Proximal', .310, .025), ('Distal', .322, .032))): bone(n + 'Thumb' + part, n + 'Hand' if k == 0 else last, (s * x, .758, z)); last = n + 'Thumb' + part
springs = []  # name, bones, stiffness, gravity, drag, radius, collider groups
def chain(name, parent, points, **k):
    names = []
    for i, p in enumerate(points): bone(f'{name}_{i}', parent if i == 0 else names[-1], p); names.append(f'{name}_{i}')
    springs.append(dict(name=name, bones=names, **k)); return names

# ------------------------------------------------------------------ meshes
class Mesh:
    def __init__(s, name, material): s.name, s.material, s.v, s.n, s.uv, s.w, s.f, s.m, s.count = name, material, [], [], [], [], [], {}, 0
    def add(s, v, n, uv, w, faces, morphs=None):
        v = np.asarray(v, float); k = len(v)
        for name in set(s.m) | set(morphs or {}):
            s.m.setdefault(name, [np.zeros((len(a), 3)) for a in s.v]).append(np.asarray(morphs[name]) if morphs and name in morphs else np.zeros((k, 3)))
        s.v.append(v); s.n.append(np.asarray(n, float)); s.uv.append(np.asarray(uv, float)); s.w.append(w); s.f.append(np.asarray(faces) + s.count); s.count += k
    def done(s): return np.vstack(s.v), unit(np.vstack(s.n)), np.vstack(s.uv), np.vstack(s.w), np.vstack(s.f), {k: np.vstack(a) for k, a in s.m.items()}
meshes = []
def mesh(name, material): m = Mesh(name, material); meshes.append(m); return m
def weights(k, *pairs):
    w = np.zeros((k, len(all_bones)))
    for name, value in pairs: w[:, index[name]] += value
    return w / np.maximum(1e-9, w.sum(1, keepdims=True))
def normals(v, f):
    n = np.zeros_like(v); a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; t = np.cross(b - a, c - a)
    for i in range(3): np.add.at(n, f[:, i], t)
    return n
def sheet(p, closed=False, flip=False):
    """faces and smooth normals of a grid of points [rows, columns, 3]; closed: the last column lies on the first"""
    r, c = p.shape[:2]; v = p.reshape(-1, 3); i = np.arange(r * c).reshape(r, c); a, b, d, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
    f = np.vstack([np.stack([a, b, e], 1), np.stack([a, e, d], 1)])
    if flip: f = f[:, ::-1]
    n = normals(v, f).reshape(r, c, 3)
    if closed: n[:, 0] += n[:, -1]; n[:, -1] = n[:, 0]
    for row in (0, -1): # a row that is one point
        if np.ptp(p[row], axis=0).max() < 1e-7: n[row] = n[row].sum(0)
    return v, unit(n.reshape(-1, 3)), f
def grid_uv(r, c, rect): u, v = np.meshgrid(np.linspace(rect[0], rect[2], c), np.linspace(rect[1], rect[3], r)); return np.stack([u.ravel(), v.ravel()], 1)
def tube(m, line, rx, ry, side, rect, w, sides=12, power=2, ends=(0, 0), flip=False):
    """a tube along a line. rx along `side`, ry across; ends: closed with a point"""
    line = np.asarray(line, float); k = len(line); rx, ry = np.broadcast_to(rx, k), np.broadcast_to(ry, k); t = unit(np.gradient(line, axis=0)); side = np.broadcast_to(np.asarray(side, float), (k, 3))
    y = unit(np.cross(t, side)); x = np.cross(y, t); a = np.linspace(0, 2 * pi, sides + 1); ca, sa = np.cos(a), np.sin(a); ca, sa = np.sign(ca) * np.abs(ca)**(2/power), np.sign(sa) * np.abs(sa)**(2/power)
    p = line[:, None] + x[:, None] * (rx[:, None] * ca)[..., None] + y[:, None] * (ry[:, None] * sa)[..., None]; ww = np.repeat(w, sides + 1, 0); uv = grid_uv(k, sides + 1, rect)
    v, n, f = sheet(p, True, flip); m.add(v, n, uv, ww, f)
    for e, row in ((0, 0), (1, -1)):
        if ends[e]:
            c = line[row]; ring = p[row]; vv = np.vstack([ring, c + t[row] * (1 if e else -1) * ends[e]]); q = np.arange(sides); ff = np.stack([q, q + 1, np.full(sides, sides + 1)], 1)
            if (e == 0) != flip: ff = ff[:, ::-1]
            m.add(vv, normals(vv, ff), np.vstack([uv.reshape(k, sides + 1, 2)[row], uv.reshape(k, sides + 1, 2)[row].mean(0)]), np.vstack([ww.reshape(k, sides + 1, -1)[row], w[row]]), ff)
    return p

# ------------------------------------------------------------------ hair and scarf: chains of bones first
head_y0, head_h = .852, .240
HW, HF, HB = .101, .097, .104
def head_ring(t):
    return (HW * curve([(0,.12),(.03,.27),(.08,.43),(.16,.62),(.27,.80),(.40,.93),(.55,1),(.70,.985),(.83,.84),(.93,.57),(.98,.30),(1,.02)], t),
            HF * curve([(0,.66),(.03,.76),(.08,.82),(.16,.86),(.27,.90),(.40,.915),(.55,.94),(.70,.93),(.83,.79),(.93,.53),(.98,.28),(1,.02)], t),
            HB * curve([(0,-.15),(.05,.10),(.12,.36),(.27,.72),(.42,.96),(.60,1.05),(.78,.95),(.92,.62),(.98,.32),(1,.02)], t))
def head_at(a, t, scale=1.0, more=0.0):
    """a point on the head: a = 0 in front, + to her left; t = 0 chin, 1 top"""
    w, f, b = head_ring(t); s, c = np.sin(a), np.cos(a); p = 2.25; d = np.where(c >= 0, f, np.maximum(b, 0.0001)); r = (np.abs(s)**p + np.abs(c)**p)**(-1/p)
    mid = np.where(b < 0, -b, 0)
    y = head_y0 + head_h * t; cy = head_y0 + head_h * .55
    q = np.stack(np.broadcast_arrays(s * r * w * scale, cy + (y - cy) * scale, (c * r * d * scale) + np.where(c < 0, mid, 0)), -1)
    if np.any(np.asarray(more) != 0): q = q + unit(q - np.array([0, cy, 0])) * np.asarray(more)[..., None]
    return q
def face_z(x, y):
    w, f, b = head_ring((np.asarray(y) - head_y0) / head_h); u = np.clip(np.abs(x) / np.maximum(w, 1e-5), 0, .995)
    return f * (1 - u**2.25)**(1/2.25)

tails = {}
for s, n in ((1, 'l'), (-1, 'r')):
    line = spline([(s*.098, 1.020, -.030), (s*.150, 1.030, -.045), (s*.192, .955, -.050), (s*.205, .850, -.052), (s*.200, .735, -.058), (s*.186, .620, -.060), (s*.178, .540, -.056)], 40)
    tails[s] = line; chain('tail_' + n, 'head', line[[3, 10, 17, 24, 31, 38]], stiffness=.55, gravity=.22, drag=.32, radius=.022, groups=[0, 1])
    line = spline([(s*.094, .985, .040), (s*.103, .930, .046), (s*.099, .870, .048), (s*.090, .800, .052), (s*.086, .755, .056)], 24)
    tails[s * 2] = line; chain('lock_' + n, 'head', line[[4, 13, 22]], stiffness=.9, gravity=.15, drag=.4, radius=.010, groups=[1])
back = spline([(0, .97, -.107), (0, .90, -.112), (0, .84, -.105), (0, .775, -.095)], 12); chain('back', 'head', back[[2, 6, 11]], stiffness=1.2, gravity=.1, drag=.4, radius=.02, groups=[1])
wisp = spline([(0, 1.095, .005), (.006, 1.135, .012), (.020, 1.150, .030), (.034, 1.138, .046)], 12); chain('wisp', 'head', wisp[[0, 5, 11]], stiffness=1.6, gravity=0, drag=.25, radius=0, groups=[])
scarf = {}
for s, n in ((1, 'l'), (-1, 'r')):
    line = spline([(s*.018, .800, -.058), (s*.034, .765, -.098), (s*.046, .680, -.112), (s*.056, .580, -.122), (s*.064, .480, -.132), (s*.070, .385, -.142)], 40)
    scarf[s] = line; chain('scarf_' + n, 'chest', line[[4, 11, 18, 25, 32, 39]], stiffness=.25, gravity=.28, drag=.28, radius=.018, groups=[1, 2])
SKIRT = 10
def skirt_at(a, y, layer=0):
    """the skirt's cone without its folds"""
    u = (.600 - y) / .265; r = .064 + .148 * np.maximum(u, 0)**.82 + layer; return np.stack(np.broadcast_arrays(np.sin(a) * r, y, np.cos(a) * r * .92 - .003), -1)
for i in range(SKIRT):
    a = 2 * pi * (i + .5) / SKIRT; chain(f'skirt_{i}', 'hips', [skirt_at(a, y) for y in (.585, .500, .415, .335)], stiffness=.75, gravity=.20, drag=.42, radius=.016, groups=[2, 3])
all_bones = bones

# ------------------------------------------------------------------ pictures. All of them are painted here
S = 1024
SKIN, SKIN_D = (255, 226, 208), (244, 178, 160)
def canvas(w, h, c=(0, 0, 0, 0), k=2): im = Image.new('RGBA', (w * k, h * k), c); return im, ImageDraw.Draw(im)
def noise(h, w, cell, seed):
    r = np.random.RandomState(seed).rand(h // cell + 2, w // cell + 2); return np.asarray(Image.fromarray((r * 255).astype('u1')).resize((w, h), Image.BICUBIC), float) / 255
def star(d, x, y, r, c, turn=0, inner=.42, n=5): d.polygon([(x + math.sin(turn + pi * i / n) * r * (1 if i % 2 == 0 else inner), y - math.cos(turn + pi * i / n) * r * (1 if i % 2 == 0 else inner)) for i in range(2 * n)], fill=c)
def face_picture():
    K = 2; im = Image.new('RGBA', (S * K, S * K), SKIN + (0,)); P = lambda *a: [v * K for v in a]
    def part(x, y, w, h, back, paint):
        q = Image.new('RGBA', (w * K, h * K), back); d = ImageDraw.Draw(q); paint(q, d, w * K, h * K); im.paste(q, (x * K, y * K))
    # white of the eye: 0, 0, 256 x 256
    def white(q, d, w, h):
        d.ellipse((w*.06, h*.10, w*.94, h*.98), fill=(255, 252, 250, 255)); sh = Image.new('RGBA', q.size, (0, 0, 0, 0)); e = ImageDraw.Draw(sh); e.ellipse((w*.0, -h*.42, w*1.0, h*.36), fill=(158, 150, 196, 190)); sh = sh.filter(ImageFilter.GaussianBlur(w*.02))
        a = q.getchannel('A'); q.alpha_composite(sh); q.putalpha(a)
    part(0, 0, 256, 256, (255, 250, 248, 0), white)
    # iris: 256, 0
    def iris(q, d, w, h):
        y, x = np.mgrid[0:h, 0:w]; u, v = (x / w - .5) / .44, (y / h - .5) / .48; r = np.hypot(u, v); a = np.arctan2(v, u); t = np.clip((v + 1) / 2, 0, 1)[..., None]
        top, mid, low = np.array([28, 34, 96]), np.array([34, 124, 190]), np.array([120, 240, 226])
        c = np.where(t < .5, top + (mid - top) * t * 2, mid + (low - mid) * (t * 2 - 1)); c = c + (18 * np.sin(a * 23) * (r > .4) * (r < .85))[..., None]
        c = np.where((r > .86)[..., None], np.array([18, 20, 58]), c); pr = np.hypot(u / .40, (v + .05) / .46); c = np.where((pr < 1)[..., None], np.array([14, 14, 44]) + 26 * t, c)
        glow = np.exp(-((u / .55)**2 + ((v - .62) / .26)**2))[..., None]; c = c + glow * np.array([90, 60, 40])
        alpha = np.clip((1 - r) * w * .22, 0, 1) * 255; q.paste(Image.fromarray(np.dstack([np.clip(c, 0, 255), alpha]).astype('u1')))
        d = ImageDraw.Draw(q); d.ellipse((w*.20, h*.13, w*.47, h*.38), fill=(255, 255, 255, 255)); d.ellipse((w*.60, h*.62, w*.74, h*.76), fill=(236, 255, 255, 235)); star(d, w*.70, h*.30, w*.055, (255, 246, 200, 255), .2, .4, 4)
    part(256, 0, 256, 256, (28, 30, 80, 0), iris)
    # lashes: 512, 0. The upper fifth is the thick line
    def lash(q, d, w, h):
        dark = (46, 28, 62, 255); n = 60; up = [(w*(.03 + .94*i/n), h*(.30 - .235*math.sin(pi*(.06 + .90*i/n))**.75)) for i in range(n + 1)]
        th = [h * (.045 + .075 * math.sin(pi * (i / n)**.75)) for i in range(n + 1)]; d.polygon([(x, y - t*.45) for (x, y), t in zip(up, th)] + [(x, y + t*.75) for (x, y), t in reversed(list(zip(up, th)))], fill=dark)
        d.polygon([(w*.90, h*.13), (w*1.0, h*.10), (w*.965, h*.30), (w*.93, h*.36)], fill=dark); d.polygon([(w*.80, h*.07), (w*.93, h*.005), (w*.90, h*.17)], fill=dark)
        d.line([(w*(.20 + .62*i/n), h*(.965 - .05*(2*i/n - 1)**2)) for i in range(n + 1)], fill=(120, 66, 84, 255), width=int(h*.020)); d.line([(w*(.86 + .06*i/9), h*(.80 - .30*i/9)) for i in range(10)], fill=(86, 46, 72, 255), width=int(h*.022))
    part(512, 0, 256, 256, (46, 28, 62, 0), lash)
    # closed eye: a line of its own: 768, 0, 256 x 64
    part(768, 0, 256, 64, (52, 30, 62, 0), lambda q, d, w, h: d.polygon([(w*i/40, h*(.5 - .38*math.sin(pi*i/40)**.6)) for i in range(41)] + [(w*i/40, h*(.5 + .38*math.sin(pi*i/40)**.6)) for i in range(40, -1, -1)], fill=(52, 30, 62, 255)))
    # brow: 768, 64
    part(768, 64, 256, 64, (112, 84, 140, 0), lambda q, d, w, h: d.polygon([(w*i/40, h*(.5 - .30*math.sin(pi*min(1, .22 + .78*i/40))**.5)) for i in range(41)] + [(w*i/40, h*(.5 + .30*math.sin(pi*min(1, .22 + .78*i/40))**.5)) for i in range(40, -1, -1)], fill=(112, 84, 140, 255)))
    # mouth: 768, 128, 256 x 128. Its rim is the line of the closed mouth
    def mouth(q, d, w, h):
        d.rectangle((0, 0, w, h), fill=(150, 48, 62, 255)); d.rectangle((w*.04, h*.07, w*.96, h*.94), fill=(168, 44, 62, 255)); d.rounded_rectangle((w*.12, h*.02, w*.88, h*.22), h*.09, fill=(255, 250, 246, 255)); d.ellipse((w*.18, h*.55, w*.82, h*1.35), fill=(246, 128, 132, 255))
        d.rectangle((0, 0, w, h*.045), fill=(134, 46, 58, 255)); d.rectangle((0, h*.95, w, h), fill=(134, 46, 58, 255))
    part(768, 128, 256, 128, (150, 48, 62, 255), mouth)
    # blush: 0, 256, 256 x 128
    def blush(q, d, w, h):
        y, x = np.mgrid[0:h, 0:w]; r = np.hypot((x / w - .5) / .5, (y / h - .5) / .5); a = np.clip(1 - r, 0, 1)**1.2 * 210; q.paste(Image.fromarray(np.dstack([np.full((h, w), v) for v in (255, 122, 118)] + [a]).astype('u1')))
        d = ImageDraw.Draw(q)
        for i in range(3): d.line((w*(.36 + .12*i), h*.62, w*(.42 + .12*i), h*.38), fill=(240, 92, 96, 220), width=int(w*.014))
    part(0, 256, 256, 128, (255, 128, 120, 0), blush)
    # skin: the lower half, a little redder at one end
    y, x = np.mgrid[0:512 * K, 0:S * K]; t = np.clip((y / (512 * K) - .55) / .45, 0, 1)[..., None]; c = np.array(SKIN) * (1 - t) + np.array((255, 198, 184)) * t
    im.paste(Image.fromarray(np.dstack([c, np.full(c.shape[:2], 255)]).astype('u1')), (0, 512 * K))
    return im.resize((S, S), Image.LANCZOS)
def hair_picture():
    w, h = 256, 512; y, x = np.mgrid[0:h, 0:w]; t = y / h
    stops = [(0, (118, 104, 176)), (.25, (156, 142, 214)), (.6, (190, 172, 234)), (.82, (240, 178, 214)), (1, (255, 190, 196))]; c = np.stack([np.interp(t, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], -1)
    strand = noise(8, w, 8, 3)[0] * .5 + noise(8, w, 4, 4)[0] * .5; c = c * (.90 + .20 * strand)[None, :, None]
    ring = np.exp(-(((t - .30 - .035 * np.sin(x / w * 6 * pi) - .03 * (strand - .5)[None]) / .030)**2)); c = c + ring[..., None] * np.array([70, 74, 40]); ring = np.exp(-(((t - .37 - .04 * strand[None]) / .012)**2)); c = c + ring[..., None] * np.array([36, 40, 24])
    return Image.fromarray(np.clip(c, 0, 255).astype('u1')).convert('RGBA')
NAVY, NAVY2, GOLD, CREAM, CORAL = (44, 54, 112), (34, 40, 88), (250, 204, 104), (250, 244, 232), (238, 92, 84)
def cloth_picture():
    K = 2; im = Image.new('RGBA', (S * K, S * K), NAVY + (255,)); d = ImageDraw.Draw(im); k = K
    R = lambda x0, y0, x1, y1, c: d.rectangle((x0*k, y0*k, x1*k - 1, y1*k - 1), fill=c + (255,))
    # skirt: 0, 0, 1024 x 384, waist on top. A night sky that gets lighter, stars, hem
    y, x = np.mgrid[0:384*k, 0:S*k]; t = (y / (384 * k))[..., None]; c = np.array((38, 44, 98)) * (1 - t**1.6) + np.array((104, 92, 178)) * t**1.6; c = np.clip(c, 0, 255); im.paste(Image.fromarray(c.astype('u1')), (0, 0))
    r = np.random.RandomState(8)
    for i in range(170): px, py, s = r.rand() * S, 30 + r.rand()**.6 * 290, 1.2 + 2.2 * r.rand()**3; d.ellipse(((px - s)*k, (py - s)*k, (px + s)*k, (py + s)*k), fill=(255, 244, 206, 255))
    for i in range(20): star(d, (S / 20 * (i + .5))*k, (306 - 26 * (i % 2))*k, (15 if i % 2 else 11)*k, GOLD + (255,), .12 * (-1)**i)
    R(0, 344, 1024, 352, GOLD); R(0, 362, 1024, 384, GOLD); R(0, 352, 1024, 362, (70, 70, 150))
    # under skirt: 0, 384, 1024 x 96
    R(0, 384, 1024, 480, CREAM)
    for i in range(64): d.ellipse(((i*16 - 1)*k, 462*k, (i*16 + 17)*k, 482*k), fill=(255, 226, 214, 255)); d.ellipse(((i*16 + 5)*k, 466*k, (i*16 + 11)*k, 472*k), fill=(238, 170, 170, 255))
    # coat: 0, 480, 512 x 256: once round, front in the middle
    R(0, 480, 512, 736, NAVY); R(244, 480, 268, 736, NAVY2); R(241, 480, 244, 736, GOLD); R(268, 480, 271, 736, GOLD); R(0, 706, 512, 736, (112, 64, 60)); R(0, 703, 512, 706, GOLD); R(0, 733, 512, 736, GOLD); R(238, 700, 274, 736, GOLD); R(244, 707, 268, 729, (112, 64, 60))
    for i in range(3): star(d, 256*k, (560 + 48*i)*k, 11*k, GOLD + (255,))
    # sleeve: 512, 480, 512 x 192: shoulder on top
    R(512, 480, 1024, 672, NAVY); R(512, 622, 1024, 628, GOLD); R(512, 636, 1024, 672, (70, 70, 150)); R(512, 664, 1024, 672, GOLD)
    for i in range(8): star(d, (512 + 64*(i + .5))*k, 604*k, 8*k, GOLD + (255,))
    # scarf: 0, 736, 256 x 288 and a plain part beside
    R(0, 736, 384, 1024, CORAL)
    for yy in (900, 924, 948): R(0, yy, 256, yy + 10, (255, 214, 150))
    for i in range(32): R(i*8, 996, i*8 + 4, 1024, (255, 214, 150))
    for i in range(40): R(256 + (i % 8)*16, 736 + i//8*58, 256 + (i % 8)*16 + 3, 736 + i//8*58 + 58, (222, 78, 74))
    # boots 384, 736, 256 x 288; plain colours on the right
    R(384, 736, 640, 1024, (116, 70, 66)); R(384, 736, 640, 764, CREAM); R(384, 764, 640, 768, GOLD); R(384, 1000, 640, 1024, (70, 44, 52))
    for i in range(4): R(500, 790 + 30*i, 524, 796 + 30*i, CREAM)
    for i, c in enumerate((GOLD, CREAM, CORAL, NAVY2, (62, 58, 104), (96, 80, 160))): R(640 + 64*i, 736, 704 + 64*i, 800, c)
    return im.convert('RGB').resize((S, S), Image.LANCZOS).convert('RGBA')
def flat(i): x = (640 + 64 * i + 32) / S; return (x - .01, .745, x + .01, .755)
pictures = {'face': face_picture(), 'hair': hair_picture(), 'cloth': cloth_picture()}

# ------------------------------------------------------------------ head
R = lambda x, y, w, h: (x / S, y / S, (x + w) / S, (y + h) / S)
skin = mesh('skin', 'skin'); skin_rect = (.05, .55, .95, .74)
T = np.concatenate([[0, .012], np.linspace(.03, .97, 26), [.99, 1]]); A = np.linspace(-pi, pi, 41); p = np.stack([head_at(A, t) for t in T])
u, y = p[..., 0], p[..., 1]; nose = np.exp(-((u / .0065)**2 + ((y - .9135) / .0075)**2)) * .0062 * (p[..., 2] > 0); p[..., 2] += nose
v, n, f = sheet(p, True); c = np.array([0, .955, -.01]); n = unit(n * .45 + unit((v - c) * [1, .8, 1]) * .8)
skin.add(v, n, np.tile([.5, .62], (len(v), 1)), weights(len(v), ('head', 1)), f)
k = p[0]; vv = np.vstack([k, [[0, .846, .02]]]); q = np.arange(len(k) - 1); ff = np.stack([q, q + 1, np.full(len(q), len(k))], 1); skin.add(vv, np.tile([0, -1, .1], (len(vv), 1)), np.tile([.5, .62], (len(vv), 1)), weights(len(vv), ('head', 1)), ff[:, ::-1])
for s in (1, -1): # ears
    line = spline([(s*.094, .925, -.004), (s*.108, .945, -.010), (s*.110, .965, -.016), (s*.098, .972, -.012)], 8); tube(skin, line, [.006, .009, .011, .012, .012, .011, .009, .006], [.004]*8, (0, 0, 1), (.4, .60, .6, .66), weights(8, ('head', 1)), 8, ends=(.003, .003))
k = 10; line = np.stack([np.zeros(k), np.linspace(.770, .868, k), np.linspace(-.006, .004, k)], 1); t = np.linspace(0, 1, k); tube(skin, line, .025 + .004 * np.abs(t * 2 - 1), .024 + .003 * np.abs(t * 2 - 1), (1, 0, 0), (.1, .60, .9, .66), np.outer(1 - np.clip(t * 1.6 - .5, 0, 1), weights(1, ('neck', 1))[0]) + np.outer(np.clip(t * 1.6 - .5, 0, 1), weights(1, ('head', 1))[0]), 16)

# ------------------------------------------------------------------ face: thin patches in front of the skin, with their expressions
face = mesh('face', 'face'); iris = mesh('iris', 'iris')
def patch(m, shape, rect, off, w, cols=14, rows=8, **shapes):
    """shape(u, v) -> x, y: u 0..1 along, v 0 on top..1. shapes: the same for each expression"""
    U, V = np.meshgrid(np.linspace(0, 1, cols), np.linspace(0, 1, rows))
    def place(g):
        r = g(U, V); x, y = r[0], r[1]; o = off if len(r) < 3 else r[2]; x, y, o = [np.array(q, float) for q in np.broadcast_arrays(x, y, o, U)[:3]]; return np.stack([x, y, face_z(x, y) + o], -1).reshape(-1, 3)
    p = place(shape); c = np.array([0, .955, -.01]); i = np.arange(rows * cols).reshape(rows, cols); a, b, d, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); f = np.vstack([np.stack([a, d, e], 1), np.stack([a, e, b], 1)])
    if np.cross(p[f[0, 1]] - p[f[0, 0]], p[f[0, 2]] - p[f[0, 0]])[2] < 0: f = f[:, ::-1]
    m.add(p, unit((p - c) * [1, .8, 1]), grid_uv(rows, cols, rect), w, f, {n: place(g) - p for n, g in shapes.items()})
EX, EY, EW, EH = .0425, .9440, .0480, .0520
for s, name in ((1, 'Left'), (-1, 'Right')):
    X = lambda u, w=1.0: s * (EX + (u - .5) * EW * w)
    shut = lambda u: EY - .010 - .0065 * (1 - (2*u - 1)**2); joy = lambda u: EY - .012 + .0135 * (1 - (2*u - 1)**2)
    away = lambda u, v, g=shut, o=.002: (X(.5 + (u - .5) * .7), g(.5 + (u - .5) * .7), -o)
    hw = weights(1, ('head', 1)); W = lambda n: np.repeat(hw, n, 0)
    half = lambda u, v: (X(u), EY + (.5 - v) * EH * .74 - .005)
    for part, rect, off in (('white', R(0, 0, 256, 256), .0020), ('lash', R(512, 0, 256, 256), .0046)):
        wide = 1.0 if part == 'white' else 1.10
        base = lambda u, v, wide=wide: (X(u, wide), EY + (.5 - v) * EH * wide)
        kw = {'blink' + name: lambda u, v, o=off: away(u, v, shut, o), 'happy': lambda u, v, o=off: away(u, v, joy, o), 'relaxed': lambda u, v, wide=wide: (X(u, wide), EY - .006 + (.5 - v) * EH * wide * .66), 'surprised': lambda u, v, wide=wide: (X(u, wide), EY + .001 + (.5 - v) * EH * wide * 1.10), 'sad': lambda u, v, wide=wide: (X(u, wide), EY - .003 + (.5 - v) * EH * wide * .86 - .006 * u * (1 - v)), 'angry': lambda u, v, wide=wide: (X(u, wide), EY + (.5 - v) * EH * wide * .92 - .010 * (1 - u) * (1 - v))}
        patch(face, base, rect, off, W(14 * 8), **kw)
    # the line of a closed eye waits inside the head. Open and closed change places at one half: at no strength is there no eye
    line = lambda g, thick: (lambda u, v: (X(u, 1.08), g(u) + (.5 - v) * thick, .0036))
    patch(face, lambda u, v: (X(u, .9), shut(u) + (.5 - v) * .005, -.0036), R(768, 0, 256, 64), 0, W(16 * 3), 16, 3, **{'blink' + name: line(shut, .0060), 'happy': line(joy, .0066)})
    # iris: turned by the eye's bone
    ib = lambda u, v, k=1.0: (s * (EX - .001) + (u - .5) * .0345 * k, EY - .0015 + (.5 - v) * .0440 * k)
    m0 = len(iris.v); patch(iris, ib, R(256, 0, 256, 256), .0034, weights(10 * 10, (('left' if s > 0 else 'right') + 'Eye', 1)), 10, 10, **{'blink' + name: lambda u, v: (s * EX + (u - .5) * .02, EY - .016, -.0034), 'happy': lambda u, v: (s * EX + (u - .5) * .02, EY - .005, -.0034), 'surprised': lambda u, v: ib(u, v, .74), 'relaxed': lambda u, v: (ib(u, v)[0], EY - .0075 + (.5 - v) * .0335)})
    # brow
    brow = lambda up=0, inner=0, bend=1: (lambda u, v: (s * (EX - .020 + u * .042), .9795 + up + inner * (1 - u) + .0050 * bend * math.pi**0 * np.sin(pi * (.15 + .75 * u)) + (.5 - v) * .0062))
    patch(face, brow(), R(768, 64, 256, 64), .0022, W(12 * 3), 12, 3, happy=brow(.004), relaxed=brow(.001), surprised=brow(.0085, .001, 1.3), sad=brow(-.002, .0075, .3), angry=brow(-.003, -.0085, .4))
    # blush
    patch(mesh('blush', 'blush') if s > 0 else meshes[-1], lambda u, v: (s * (.0615 + (u - .5) * .040), .9130 + (.5 - v) * .022), R(0, 256, 256, 128), .0012, W(10 * 6), 10, 6)
MX = .8885
def lips(w, top, low, y=0, thin=0): return lambda u, v: ((u - .5) * w, MX + y + (1 - v) * top(2 * u - 1) + v * low(2 * u - 1))
arc = lambda a, b=0: (lambda q: a * (1 - q * q) + b); dome = lambda a, b=0: (lambda q: a * np.sqrt(np.maximum(0, 1 - q * q)) + b)
patch(face, lips(.0230, arc(-.0036, .0024), arc(-.0040, .0010)), R(768, 128, 256, 128), .0012, W(18 * 7), 18, 7,
    aa=lips(.0235, arc(.0010, .0016), dome(-.0160, .0006)), ih=lips(.0280, arc(.0004, .0014), arc(-.0052, .0002)), ou=lips(.0105, dome(.0034), dome(-.0050)), ee=lips(.0265, arc(.0002, .0020), dome(-.0085, .0008)), oh=lips(.0150, dome(.0040), dome(-.0110)),
    happy=lips(.0290, arc(-.0030, .0050), dome(-.0150, .0040)), angry=lips(.0200, arc(.0044, -.0024), arc(.0040, -.0040)), sad=lips(.0170, arc(.0036, -.0022), arc(.0034, -.0036)), relaxed=lips(.0250, arc(-.0050, .0038), arc(-.0056, .0024)), surprised=lips(.0120, dome(.0046), dome(-.0090)))

# ------------------------------------------------------------------ hair
hair = mesh('hair', 'hair')
def blend(names, line, n):
    """weights along a line for a chain of bones: each point between the two nearest"""
    at = np.array([bones[index[b]][2] for b in names]); w = np.zeros((n, len(bones))); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(at, axis=0), axis=1))]
    for i, q in enumerate(line):
        best, where = 1e9, 0
        for k in range(len(at) - 1): d = at[k + 1] - at[k]; u = np.clip(np.dot(q - at[k], d) / np.dot(d, d), 0, 1); e = np.linalg.norm(q - at[k] - u * d); best, where = (e, k + u) if e < best - 1e-9 else (best, where)
        x = np.clip(where - .5, 0, len(at) - 2.0001); k = int(x); u = x - k; u = u * u * (3 - 2 * u); w[i, index[names[k]]] += 1 - u; w[i, index[names[min(k + 1, len(at) - 2)]]] += u
    return w
def lock(line, width, thick, out, w=None, v=(0, 1), u=None, sides=8, root=.35, tip=0.0, bulge=.42):
    """a lock of hair: a lens that starts narrow, is widest at `bulge` and ends in a tip"""
    k = len(line); t = np.linspace(0, 1, k); shape = np.where(t < bulge, root + (1 - root) * np.sin(t / bulge * pi / 2), np.maximum(tip, np.maximum(0, np.cos(np.clip((t - bulge) / (1 - bulge), 0, 1) * pi / 2))**.8)); u = rnd.rand() * .69 if u is None else u
    d = unit(np.gradient(np.asarray(line, float), axis=0)); side = unit(np.cross(np.broadcast_to(out, (k, 3)), d)); tube(hair, line, width / 2 * shape, thick / 2 * np.maximum(shape, .12), side, (u, v[0], u + .30, v[1]), weights(k, ('head', 1)) if w is None else w, sides)
# the cap under the locks
A = np.linspace(-pi, pi, 46); low = np.interp(np.abs(A), [0, .5, .95, 1.25, 1.6, pi], [.80, .77, .66, .42, .24, .12]); rows = 14; p = np.stack([head_at(A, low + (1 - low) * k / (rows - 1), 1.055, .004) for k in range(rows)][::-1])
v, n, f = sheet(p, True); c = np.array([0, .97, -.01]); out = np.sum(n * (v - c), 1).mean() > 0; f = f if out else f[:, ::-1]; n = n if out else -n; hair.add(v, n, np.stack([np.tile(1 - np.abs(np.linspace(0, 3, 46) % 2 - 1), rows), np.repeat(np.linspace(0, .62, rows), 46)], 1), weights(len(v), ('head', 1)), f)
def over(a0, t0, a1, t1, lift, n=16, more=0.0, ease=1.0):
    q = np.linspace(0, 1, n); e = q**ease; a = a0 + (a1 - a0) * e; t = t0 + (t1 - t0) * q; return head_at(a, t, 1.06, lift * np.sin(pi * np.clip(q * .9 + .1, 0, 1)) + more * q**2 + .003)
# fringe: from a point left of the middle to both sides
fringe = [(-1.16, .47, .050, .014), (-.88, .515, .046, .016), (-.60, .535, .044, .018), (-.34, .525, .044, .020), (-.07, .445, .040, .021), (.15, .500, .036, .022), (.38, .540, .044, .020), (.64, .520, .046, .018), (.92, .520, .046, .016), (1.18, .46, .050, .014)]
for i, (a, t, w, l) in enumerate(fringe):
    line = over(.10 + a * .22, .985, a, t, l, 18, .004, .75); lock(line, w * 1.12, .012, unit(line - [0, .955, -.01]), v=(.06, .74), root=.30, bulge=.55)
for i, a in enumerate((-.97, -.45, -.22, .02, .25, .50, .76, 1.0)): line = over(.10 + a * .3, .97, a, .60 + .06 * (i % 2), .024, 14, .008, .75); lock(line, .020, .009, unit(line - [0, .955, -.01]), v=(.10, .66), root=.2, bulge=.5)
# over the ears and round the back
for i, a in enumerate(np.linspace(1.35, 2 * pi - 1.35, 15)):
    b = (a + pi) % (2 * pi) - pi; mid = abs(abs(b) - pi) < .9; line = over(b * .8 if abs(b) < 2.2 else b, .97, b, (.02 if mid else .16) - .05 * (i % 2), .012, 20, .010); line[:, 1] -= np.linspace(0, 1, 20)**2 * (.045 if mid else .015)
    ww = weights(20, ('head', 1)); q = np.clip(np.linspace(-1.1, 1, 20), 0, 1)[:, None]; ww = ww * (1 - q) + q * blend([f'back_{k}' for k in range(3)], np.stack([line[:, 0] * 0, line[:, 1], line[:, 0] * 0 - .1], 1), 20) if mid else ww
    lock(line, .056, .013, unit((line - [0, .955, -.01]) * [1, .3, 1]), ww, v=(.04, .80), root=.5, bulge=.5)
for s, n in ((1, 'l'), (-1, 'r')):
    L = tails[s * 2]
    for o, w in ((0, .030), (.010, .020)): line = L + np.array([s * -.004, 0, o]) * np.linspace(.2, 1, len(L))[:, None]; lock(line, w, .013, (s * .8, 0, .6), blend([f'lock_{n}_{k}' for k in range(3)], line, len(line)), v=(.08, .95), root=.5, bulge=.35)
    L = tails[s]; k = len(L); q = np.linspace(0, 1, k); ww = blend([f'tail_{n}_{j}' for j in range(6)], L, k)
    for i in range(11): # the tail: locks round its middle line, wide in the middle
        a = 2 * pi * i / 11 + .3; r = (.020 if i % 3 else .008) * np.sin(pi * np.clip(q * .93 + .05, 0, 1))**.7 * (1 + .75 * q); cut = 1 - .14 * (i % 4) / 3 - (.10 if i % 5 == 0 else 0); m = max(12, int(k * cut)); d = np.array([math.cos(a), 0, math.sin(a)]); wave = .006 * np.sin(q * 7 + i * 1.7) * q
        line = L + d * r[:, None] + np.array([1, 0, .6]) * wave[:, None]; lock(line[:m], .044 * (1 + .2 * (i % 2)), .017, d + [0, .02, 0], ww[:m], v=(.10, 1), root=.42, bulge=.45)
w = blend([f'wisp_{k}' for k in range(3)], wisp, 12); lock(wisp, .016, .007, (0, .4, 1), w, v=(.2, .9), root=.5, bulge=.4)

# ------------------------------------------------------------------ body and clothes
cloth = mesh('cloth', 'cloth'); C = (R(0, 480, 512, 256), R(512, 480, 512, 192), R(384, 736, 256, 288))
def mix(k, table):
    """weights by a number: [(number, bone), ...]"""
    w = np.zeros((len(k), len(bones))); x = [a for a, b in table]
    for i, q in enumerate(k):
        j = int(np.clip(np.searchsorted(x, q) - 1, 0, len(x) - 2)); u = np.clip((q - x[j]) / (x[j + 1] - x[j]), 0, 1); u = u * u * (3 - 2 * u); w[i, index[table[j][1]]] += 1 - u; w[i, index[table[j + 1][1]]] += u
    return w
y = np.concatenate([np.linspace(.500, .77, 16), [.783, .792, .800]]); rx = curve([(.50, .072), (.54, .078), (.60, .062), (.66, .066), (.72, .072), (.765, .066), (.783, .046), (.80, .030)], y); rz = curve([(.50, .058), (.54, .062), (.60, .051), (.67, .062), (.72, .060), (.765, .046), (.783, .038), (.80, .030)], y)
line = np.stack([y * 0, y, -.004 + 0 * y], 1)[::-1]; w = mix(y[::-1], [(.54, 'hips'), (.60, 'spine'), (.69, 'chest'), (.80, 'chest')]); r = C[0]; tube(cloth, line, rx[::-1], rz[::-1], (0, 0, -1), (r[0], r[1] - .02, r[2], r[3]), w, 28)
cloth.uv[-1][:, 1] = r[1] + (r[3] - r[1]) * np.clip((.80 - np.repeat(y[::-1], 29)) / (.80 - .575), 0, 1)
for s, n in ((1, 'left'), (-1, 'right')):
    x = np.concatenate([[.045], np.linspace(.060, .292, 18)]); t = np.clip((x - .045) / .247, 0, 1); rad = curve([(0, .030), (.12, .034), (.35, .029), (.55, .030), (.8, .040), (1, .056)], t); line = np.stack([s * x, .762 - .010 * t**3 , -.006 + 0 * x], 1)
    table = [(.045, n + 'Shoulder'), (.085, n + 'UpperArm'), (.155, n + 'UpperArm'), (.205, n + 'LowerArm'), (.30, n + 'LowerArm')]; w = mix(x, table); w[0] = weights(1, ('chest', .5), (n + 'Shoulder', .5))[0]
    tube(cloth, line, rad * .92, rad, (0, 0, 1), C[1], w, 18, ends=(.01, 0)); q = 10; tube(cloth, line[-q:][::-1], (rad[-q:] * .92 - .0025)[::-1], (rad[-q:] - .0025)[::-1], (0, 0, 1), flat(5), w[-q:][::-1], 18, flip=True) # and its inside
    tube(cloth, line[[-1, -1]] + [[0, 0, 0], [s * .0001, 0, 0]], [rad[-1] * .92, rad[-1] * .92 - .0025], [rad[-1], rad[-1] - .0025], (0, 0, 1), flat(0), w[[-1, -1]], 18)
    # hand
    x = np.array([.262, .280, .292, .304, .316, .328, .335]); line = np.stack([s * x, .7615 + 0 * x, 0 * x - .001], 1); tube(skin, line, [.0125, .0125, .014, .0185, .0205, .0195, .015], [.0115, .0110, .0108, .0112, .0108, .0092, .0065], (0, 0, 1), (.3, .60, .7, .66), mix(x, [(.275, n + 'LowerArm'), (.298, n + 'Hand'), (.34, n + 'Hand')]), 12, 2.4, ends=(0, .003))
    for fi in ('Index', 'Middle', 'Ring', 'Little'):
        b = [bones[index[n + fi + part]][2] for part in ('Proximal', 'Intermediate', 'Distal')]; e = b[2] + (b[2] - b[1]) * 1.05; pts = np.array([b[0] - [s * .008, 0, 0], b[0], (b[0] + b[1]) / 2, b[1], (b[1] + b[2]) / 2, b[2], (b[2] + e) / 2, e]); q = np.arange(8.)
        tube(skin, pts, np.array([.0052, .0054, .0052, .0051, .0049, .0047, .0043, .0028]), np.array([.0055, .0056, .0054, .0052, .0050, .0048, .0044, .0028]), (0, 0, 1), (.4, .60, .6, .72), mix(q, [(0, n + 'Hand'), (1.4, n + fi + 'Proximal'), (3, n + fi + 'Intermediate'), (5.2, n + fi + 'Distal'), (8, n + fi + 'Distal')]), 8, ends=(0, .002))
    b = [bones[index[n + 'Thumb' + part]][2] for part in ('Metacarpal', 'Proximal', 'Distal')]; e = b[2] + (b[2] - b[1]) * .9; pts = spline([b[0] - [s * .006, 0, .008], b[0], b[1], b[2], e], 9); tube(skin, pts, [.0075, .0078, .0076, .0070, .0064, .0060, .0055, .0046, .0028], [.0070, .0075, .0072, .0066, .0060, .0056, .0052, .0044, .0028], (0, 1, 0), (.4, .60, .6, .72), mix(np.arange(9.), [(0, n + 'Hand'), (2.5, n + 'ThumbMetacarpal'), (4.6, n + 'ThumbProximal'), (6.8, n + 'ThumbDistal'), (9, n + 'ThumbDistal')]), 8, ends=(0, .002))
    # leg: tights, then the boot
    y = np.linspace(.52, .16, 16); lx = s * curve([(.16, .0445), (.285, .044), (.40, .043), (.52, .040)], y); line = np.stack([lx, y, .0 + .004 * np.exp(-((y - .285) / .05)**2)], 1); rad = curve([(.16, .026), (.22, .029), (.285, .031), (.36, .037), (.45, .044), (.52, .046)], y); table = [(.10, n + 'LowerLeg'), (.255, n + 'LowerLeg'), (.315, n + 'UpperLeg'), (.47, n + 'UpperLeg'), (.55, 'hips')]
    tube(cloth, line, rad, rad, (1, 0, 0), flat(4), mix(y, table), 14)
    y = np.array([.212, .214, .206, .186, .184, .160, .130, .100, .075, .055]); line = np.stack([s * .0445 + 0 * y, y, -.004 - .004 * (y < .1)], 1); rad = np.array([.030, .036, .0385, .038, .0325, .0325, .031, .0295, .030, .031]); w = mix(-y, [(-.30, n + 'LowerLeg'), (-.10, n + 'LowerLeg'), (-.055, n + 'Foot'), (0, n + 'Foot')]); tube(cloth, line, rad, rad, (0, 0, -1), (C[2][0], C[2][1], C[2][2], C[2][3] - .06), w, 16)
    cloth.uv[-1][:, 1] = C[2][1] + np.repeat(np.array([0, .008, .02, .026, .03, .06, .10, .14, .18, .21]), 17)
    z = np.array([-.042, -.036, -.020, .005, .030, .055, .075, .088, .094]); h = np.array([.030, .056, .066, .066, .054, .045, .040, .030, .018]); wd = np.array([.018, .027, .031, .032, .034, .036, .034, .026, .014]); line = np.stack([s * (.0445 + .004 * np.clip(z / .09, 0, 1)), h / 2, z], 1)
    tube(cloth, line, wd, h / 2, (1, 0, 0), (C[2][0], C[2][3] - .15, C[2][2], C[2][3] - .05), mix(z, [(-.05, n + 'Foot'), (.040, n + 'Foot'), (.070, n + 'Toes'), (.1, n + 'Toes')]), 16, 2.7, ends=(.003, .003)); line = line.copy(); line[:, 1] = .006; tube(cloth, line, wd * 1.06, [.006] * 9, (1, 0, 0), (C[2][0], C[2][3] - .02, C[2][2], C[2][3]), mix(z, [(-.05, n + 'Foot'), (.040, n + 'Foot'), (.070, n + 'Toes'), (.1, n + 'Toes')]), 16, 3.5, ends=(.002, .002))
skirts = mesh('skirt', 'cloth')
# skirts: folds that grow downwards, weights of the two nearest chains
def skirt(top, low, folds, deep, rect, layer, cols=141, rows=13, inside=True):
    A = np.linspace(-pi, pi, cols); P, W = [], []
    for i in range(rows):
        t = i / (rows - 1); y = top + (low - top) * t; e = deep * t**.8; p = skirt_at(A, y, layer); wave = np.cos(A * folds); r = unit(p * [1, 0, 1]); p = p + r * (e * (np.sign(wave) * np.abs(wave)**.7))[:, None]; p[:, 1] += .004 * t * np.cos(A * folds + 1); P.append(p)
        w = np.zeros((cols, len(bones))); q = (A % (2 * pi)) / (2 * pi) * SKIRT - .5; a = np.floor(q).astype(int); u = q - a; ys = np.clip((.585 - y) / .085 - .35, 0, 1.999); k = int(ys); v = ys - k
        for j, share in ((a, 1 - u), (a + 1, u)):
            for c in range(cols): w[c, index[f'skirt_{j[c] % SKIRT}_{k}']] += share[c] * (1 - v); w[c, index[f'skirt_{j[c] % SKIRT}_{min(2, k + 1)}']] += share[c] * v
        hold = np.clip(1 - t * 5, 0, 1); w = w * (1 - hold); w[:, index['hips']] += hold; W.append(w)
    cloth = skirts; p = np.stack(P); v, n, f = sheet(p, True); W = np.vstack(W); out = np.sum(n * v * [1, 0, 1], 1).mean() > 0; f = f if out else f[:, ::-1]; n = n if out else -n; cloth.add(v, n, grid_uv(rows, cols, rect), W, f)
    if inside: cloth.add(v - n * .002, -n, grid_uv(rows, cols, flat(5)), W, f[:, ::-1])
skirt(.602, .335, 14, .016, (0, 4/S, 1, 383/S), 0); skirt(.560, .318, 14, .0145, (0, 386/S, 1, 479/S), -.0085, 141, 10, False)
# collar and scarf
a = np.linspace(0, 2 * pi, 33); 
for k, (y, r, h, tilt) in enumerate(((.796, .044, .0190, .009), (.822, .040, .0165, -.003))):
    line = np.stack([np.sin(a) * r * 1.05, y + tilt * np.cos(a) * -1 + .003 * np.sin(a * 3 + k), np.cos(a) * r - .006], 1); w = weights(33, ('chest', .55 - .3 * k), ('neck', .45 + .3 * k)); q = unit(np.stack([np.sin(a), 0 * a, np.cos(a)], 1)); tube(cloth, line, .0150 + .0015 * np.sin(a * 5), h, q, (257/S, .73, 380/S, .99), w, 12)
line = np.stack([[.0, .800, -.058], [.0, .800, -.070]]); tube(cloth, spline([(-.020, .802, -.056), (0, .806, -.064), (.020, .802, -.056)], 7), .014, .017, (0, 1, 0), (257/S, .73, 380/S, .8), weights(7, ('chest', 1)), 10, ends=(.006, .006))
for s, n in ((1, 'l'), (-1, 'r')):
    L = scarf[s]; k = len(L); q = np.linspace(0, 1, k); w = blend([f'scarf_{n}_{j}' for j in range(6)], L, k); wd = curve([(0, .014), (.2, .024), (.6, .031), (1, .037)], q); fold = np.linspace(-1, 1, 9); p = L[:, None] + np.array([1, 0, 0]) * (fold[None] * wd[:, None])[..., None] + np.array([0, 0, 1]) * (.005 * np.cos(fold * 5)[None] * (1 - .4 * q)[:, None])[..., None]
    v, nn, f = sheet(p); W = np.repeat(w, 9, 0); back_ = nn[:, 2].mean() > 0; f = f[:, ::-1] if back_ else f; nn = -nn if back_ else nn; uv = grid_uv(k, 9, R(2, 740, 252, 284)); cloth.add(v, nn, uv, W, f); cloth.add(v - nn * .003, -nn, uv, W, f[:, ::-1])
# bows at the tails, a star in the hair
for s, n in ((1, 'l'), (-1, 'r')):
    c = tails[s][2]; w = weights(1, ('head', 1)); d = unit(tails[s][4] - tails[s][0]); up = np.array([0, 1, 0]); tube(cloth, spline([c - d * .009, c, c + d * .009], 5), [.012, .0145, .015, .0145, .012], [.012, .0145, .015, .0145, .012], (0, 0, 1), flat(2), np.repeat(w, 5, 0), 12)
    for z in (1, -1):
        line = spline([c + [s*.004, .004, z*.010], c + [s*.004, .020, z*.030], c + [s*.002, .022, z*.052], c + [0, .004, z*.056], c + [s*.002, -.006, z*.034], c + [s*.003, -.002, z*.010]], 16); tube(cloth, line, .0105, .0028, (1, .2, 0), flat(2), np.repeat(w, 16, 0), 8)
        line = spline([c + [s*.006, -.004, z*.008], c + [s*.014, -.030, z*.020], c + [s*.012, -.060, z*.030]], 8); tube(cloth, line, np.linspace(.006, .013, 8), .0022, (1, 0, .3), flat(2), np.repeat(w, 8, 0), 8, ends=(0, .001))
def star3(at, out, r, deep, w):
    out = unit(np.array(out, float)); x = unit(np.cross([0, 1, 0], out)); y = np.cross(out, x); q = [at + (x * math.sin(.15 + pi * i / 5) + y * math.cos(.15 + pi * i / 5)) * r * (1 if i % 2 == 0 else .45) for i in range(10)]; v = []
    for i in range(10): v += [q[i], at + out * deep, q[(i + 1) % 10]]
    v = np.array(v); f = np.arange(30).reshape(-1, 3); n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); flip = np.dot(n[0], out) < 0; cloth.add(v, np.repeat(-n if flip else n, 3, 0), np.tile([flat(0)[0], .75], (30, 1)), np.repeat(w, 30, 0), f[:, ::-1] if flip else f)
q = head_at(np.array(-.80), np.array(.80), 1.06, np.array(.030)); star3(q, q - [0, .955, -.01], .021, .008, weights(1, ('head', 1))); star3(np.array([0, .790, .054]), (0, .1, 1), .013, .006, weights(1, ('chest', 1)))

# ------------------------------------------------------------------ the dance: poses from a few keys, legs and arms bent to reach their places
def rot(ax, deg):
    a = math.radians(deg); c, s_ = math.cos(a), math.sin(a); return np.array({'x': [[1, 0, 0], [0, c, -s_], [0, s_, c]], 'y': [[c, 0, s_], [0, 1, 0], [-s_, 0, c]], 'z': [[c, -s_, 0], [s_, c, 0], [0, 0, 1]]}[ax])
def frame(d, a): d = unit(np.asarray(d, float)); a = unit(a - d * np.dot(a, d)); return np.stack([d, a, np.cross(d, a)], 1)
at = lambda n: bones[index[n]][2]
def reach(root, goal, l1, l2, pole):
    """two bones from root to goal: directions of both and the axis of the bend; pole: where the joint in between goes"""
    d = goal - root; l = np.clip(np.linalg.norm(d), abs(l1 - l2) * 1.02 + 1e-4, (l1 + l2) * .9985); d = unit(d); ca = (l1 * l1 + l * l - l2 * l2) / (2 * l1 * l); side = unit(pole - d * np.dot(pole, d)); a = d * ca + side * math.sqrt(max(0, 1 - ca * ca)); mid = root + a * l1; return a, unit(root + d * l - mid), unit(np.cross(a, unit(root + d * l - mid)))
keys = {}
def key(t, **v):
    for k, x in v.items(): keys.setdefault(k, []).append((t, x))
def val(k, t):
    p = keys[k]; first = p[0][1]
    if isinstance(first, (int, float)): return float(curve([(a, b) for a, b in p], t)) if len(p) > 1 else first
    return np.array([float(curve([(a, b[i]) for a, b in p], t)) if len(p) > 1 else b0 for i, b0 in enumerate(first)])
# hands: their places from the chest (left: x > 0; the right hand is written mirrored); l_ and r_: hand, elbow's direction, palm roll, wrist, finger curl
def arms(t, l=None, r=None, both=None):
    for n, a in (('l', both or l), ('r', both or r)):
        if a: key(t, **{n + '_at': a[0], n + '_pole': a[1], n + '_roll': a[2], n + '_wrist': a[3], n + '_curl': a[4]})
def body(t, turn=0, x=0, y=0, z=0, tilt=0, lean=0, twist=0, head=(0, 0, 0)): key(t, turn=turn, hips=(x, y, z), tilt=tilt, lean=lean, twist=twist, head=head)
def feet(t, l=(.055, 0, 0), r=(.055, 0, 0), lp=0, rp=0, lo=8, ro=8): key(t, lf=l, rf=r, lp=lp, rp=rp, lo=lo, ro=ro)
FRONT = ((-.004, -.165, .125), (.8, -.5, -.3), 40, 10, .35); WING = ((.215, .035, .045), (.1, -1, -.2), 10, -18, .12); WINGUP = ((.205, .130, .030), (.7, -.5, -.3), 10, -24, .10); LOW = ((.170, -.165, .040), (.6, -.1, -.8), 0, -28, .15)
OPEN = ((.232, .020, .010), (0, -1, -.3), 0, -12, .08); CROSS = ((-.030, .010, .150), (.7, -.8, .1), 60, 0, .3); TOP = ((.150, .205, .015), (1, -.1, -.1), 0, 20, .15); SKIRT_ = ((.165, -.215, .050), (.7, .1, -.7), 60, 20, .55); CHEEK = ((.172, .098, .085), (.8, -1, -.1), 150, 0, 0); HEART = ((.030, .00, .118), (.8, -.8, 0), 70, 20, .5); HIPS = ((.105, -.170, .035), (1, .1, -.7), 60, 30, .5)
H = -.012 # the legs are never quite straight
for i in range(5): body(i * .8, x=.007 * (-1)**i, y=H - .001 * (i % 2), tilt=1.5 * (-1)**i, lean=1, head=(5 - i * 1.5, 0, 7 * (-1)**(i // 2)))
arms(0, both=FRONT); arms(2.9, both=FRONT); feet(0); feet(3.1)
body(3.6, y=H - .022, lean=3, head=(8, 0, 0)); arms(3.6, both=((.085, -.185, .095), (.8, -.3, -.6), 20, -10, .3)); body(4.0, y=.004, lean=-2, head=(-6, 0, 0)); arms(4.0, both=WINGUP); feet(3.6); feet(4.0, lp=22, rp=22)
for i in range(8): # from side to side, one beat each
    s = 1 if i % 2 == 0 else -1; t = 4.5 + i * .5; feet(t - .25, l=(.075, .035 if s > 0 else 0, .0), r=(.075, 0 if s > 0 else .035, 0), lp=20 if s > 0 else 0, rp=0 if s > 0 else 20); w = .105
    feet(t, l=(w if s > 0 else .070, 0, .0 if s > 0 else .012), r=(.070 if s > 0 else w, 0, .012 if s > 0 else 0), lp=0 if s > 0 else 24, rp=24 if s > 0 else 0, lo=14, ro=14)
    body(t - .25, x=0, y=H + .008, tilt=0, lean=0, twist=0, head=(-2, 0, 0)); body(t, x=.040 * s, y=H - .012, tilt=7 * s, lean=1, twist=16 * s, head=(2, 8 * s, -11 * s)); up, down = (WINGUP, LOW); arms(t, l=up if s > 0 else down, r=down if s > 0 else up)
body(8.35, turn=-28, y=H - .030, twist=-22, lean=4, head=(4, 0, 0)); arms(8.35, l=CROSS, r=OPEN); feet(8.35)
for i, t in enumerate((8.7, 9.1, 9.5, 9.9)): body(t, turn=90 + 180 * i, y=.006, lean=-2, twist=6, head=(-4, 0, 3)); arms(t, both=((.236, .055 + .012 * (i % 2), .006), (0, -1, -.3), 0, -16, .06)); feet(t, l=(.030, 0, 0), r=(.030, .055, .020), lp=30, rp=36)
body(10.35, turn=720, y=H - .020, twist=0, lean=3, head=(3, 0, 0)); arms(10.35, both=LOW); feet(10.35)
for i in range(5): # hops with the arms up, a foot goes back
    s = 1 if i % 2 == 0 else -1; t = 10.85 + i * .5; body(t - .22, turn=720 - 0 * i, x=0, y=H - .020, lean=3, tilt=0, twist=0, head=(3, 0, 0)); body(t, turn=720 + 16 * s, x=.012 * s, y=.022, tilt=5 * s, lean=-1, twist=8 * s, head=(-5, 0, -10 * s))
    feet(t - .22, l=(.05, 0, 0), r=(.05, 0, 0)); feet(t, l=(.045, .024 if s > 0 else .115, .0 if s > 0 else -.105), r=(.045, .115 if s > 0 else .024, -.105 if s > 0 else 0), lp=26 if s > 0 else 62, rp=62 if s > 0 else 26); arms(t - .22, both=((.175, .040, .080), (.8, -.6, 0), 20, 0, .25)); arms(t, both=TOP if i % 2 == 0 else ((.185, .165, .020), (1, -.2, -.1), 0, -20, .08))
body(13.25, turn=745, y=H - .028, twist=20, lean=3, head=(4, 0, 0)); arms(13.25, l=OPEN, r=CROSS); feet(13.25)
for i, t in enumerate((13.6, 14.0, 14.4)): body(t, turn=630 - 135 * i, y=.006, lean=-2, twist=-5, head=(-3, 0, -3)); arms(t, both=OPEN if i else WING); feet(t, l=(.030, .050, .018), r=(.030, 0, 0), lp=36, rp=30)
body(14.8, turn=360, y=H - .010, head=(0, 0, 0)); arms(14.8, both=LOW); feet(14.8)
body(15.5, turn=360, y=H - .050, lean=13, tilt=0, head=(16, 0, 0)); arms(15.5, both=SKIRT_); feet(15.5, l=(.040, 0, .030), r=(.040, .010, -.085), rp=34); body(16.1, turn=360, y=H - .046, lean=12, head=(12, 0, 3)); arms(16.0, both=SKIRT_); feet(16.1, l=(.040, 0, .030), r=(.040, .010, -.085), rp=34)
body(16.8, turn=360, y=H, lean=-1, head=(0, 0, 0)); arms(16.8, l=HIPS, r=((.135, .05, .11), (.8, -1, .1), 120, 0, 0)); feet(16.7)
for i, t in enumerate((17.3, 18.2, 19.1, 20.0)): body(t, turn=360 + 8, x=.022, y=H - .004 - .002 * (i % 2), tilt=6, lean=2, twist=6, head=(2, -10, 13 - (i % 2))); arms(t, l=HIPS, r=CHEEK); feet(t, r=(.062, 0, .020), rp=0, ro=16)
sign = [(0, 0), (16.4, 0), (17.0, 1), (20, 1)]
def pose(t):
    """the turn of every bone in its parent, and where the hips are"""
    W, L = {}, {}; turn = rot('y', val('turn', t)); hx, hy, hz = val('hips', t); tilt, lean, twist, (hp, hyaw, hr) = val('tilt', t), val('lean', t), val('twist', t), val('head', t); breathe = 1.2 * math.sin(t * 2.6)
    W['hips'] = turn @ rot('z', -tilt * .8) @ rot('x', lean * .35) @ rot('y', twist * -.25); L['spine'] = rot('z', tilt * .9) @ rot('x', lean * .4 + breathe * .3) @ rot('y', twist * .5); L['chest'] = rot('z', tilt * .5) @ rot('x', lean * .35 - breathe * .5) @ rot('y', twist * .55); L['neck'] = rot('x', hp * .35 - lean * .3) @ rot('y', hyaw * .4 - twist * .35) @ rot('z', -hr * .35 - tilt * .3); L['head'] = rot('x', hp * .65 - lean * .4) @ rot('y', hyaw * .6 - twist * .35) @ rot('z', -hr * .65 - tilt * .3)
    hips = turn @ np.array([hx, 0, hz]) + np.array([0, at('hips')[1] + hy, 0]); P = {'hips': hips}
    for n in ('spine', 'chest', 'neck', 'head'): u = bones[bones and index[n]][1]; u = bones[u][0]; W[n] = W[u] @ L[n]; P[n] = P[u] + W[u] @ (at(n) - at(u))
    fore = {}
    for s, n, k in ((1, 'left', 'l'), (-1, 'right', 'r')):
        m = np.array([s, 1, 1]); hand, pole, roll, wrist, curl = val(k + '_at', t) * m, val(k + '_pole', t) * m, val(k + '_roll', t), val(k + '_wrist', t), val(k + '_curl', t)
        C_ = W['chest']; base = P['chest'] + C_ @ (at(n + 'Shoulder') - at('chest')); lift = max(0, hand[1]) * 95; L[n + 'Shoulder'] = rot('z', s * lift); W[n + 'Shoulder'] = C_ @ L[n + 'Shoulder']; root = base + W[n + 'Shoulder'] @ (at(n + 'UpperArm') - at(n + 'Shoulder'))
        goal = P['chest'] + C_ @ (hand + np.array([0, .097, 0])); a, b, ax = reach(root, goal, abs(at(n + 'LowerArm')[0] - at(n + 'UpperArm')[0]), abs(at(n + 'Hand')[0] - at(n + 'LowerArm')[0]), C_ @ pole); rest = frame([s, 0, 0], np.array([0, -s, 0])) # an elbow bends forwards
        W[n + 'UpperArm'] = frame(a, ax) @ rest.T; W[n + 'LowerArm'] = frame(b, ax) @ rest.T @ rot('x', roll * .55); W[n + 'Hand'] = W[n + 'LowerArm'] @ rot('x', roll * .45) @ rot('z', -s * wrist)
        L[n + 'UpperArm'] = W[n + 'Shoulder'].T @ W[n + 'UpperArm']; L[n + 'LowerArm'] = W[n + 'UpperArm'].T @ W[n + 'LowerArm']; L[n + 'Hand'] = W[n + 'LowerArm'].T @ W[n + 'Hand']; v = float(curve(sign, t)) if s < 0 else 0
        for i, fi in enumerate(('Index', 'Middle', 'Ring', 'Little')):
            c = curl * (1 + .15 * i) + .06 * i; c = c * (1 - v) + v * (0.0 if i < 2 else 1.25); spread = (6, 1, -4, -9)[i] * (1 - curl) * .6 * (1 - v) + v * (11, -9, 0, 0)[i]
            for part, q in (('Proximal', 62), ('Intermediate', 78), ('Distal', 50)): L[n + fi + part] = (rot('y', -s * spread) if part == 'Proximal' else np.eye(3)) @ rot('z', -s * q * c)
        for part, q in (('Metacarpal', 14), ('Proximal', 16), ('Distal', 24)): L[n + 'Thumb' + part] = rot('y', s * q * (curl * .8 + v * 1.7)) @ rot('z', -s * q * v * 1.1)
        f, up, out = val(k + 'f', t), val(k + 'p', t), val(k + 'o', t); Rf = turn @ rot('y', s * out); hip = hips + W['hips'] @ (at(n + 'UpperLeg') - at('hips')); ank = at(n + 'Foot') - np.array([at(n + 'Toes')[0], 0, at(n + 'Toes')[2]]); foot = turn @ np.array([f[0] * s, f[1], f[2] + .055]) # the ball of the foot
        ankle = foot + Rf @ rot('x', up) @ (ank - np.array([0, at(n + 'Toes')[1], 0])) + np.array([0, at(n + 'Toes')[1], 0]); a, b, ax = reach(hip, ankle, .2205, .2205, Rf @ np.array([s * .10, 0, 1])); rest = frame([0, -1, 0], np.array([1, 0, 0])); W[n + 'UpperLeg'] = frame(a, ax) @ rest.T; W[n + 'LowerLeg'] = frame(b, ax) @ rest.T; W[n + 'Foot'] = Rf @ rot('x', up)
        L[n + 'UpperLeg'] = W['hips'].T @ W[n + 'UpperLeg']; L[n + 'LowerLeg'] = W[n + 'UpperLeg'].T @ W[n + 'LowerLeg']; L[n + 'Foot'] = W[n + 'LowerLeg'].T @ W[n + 'Foot']; L[n + 'Toes'] = rot('x', -min(up, 40) * (f[1] < .03))
    L['hips'] = W['hips']; return L, hips
def skin_matrices(t):
    L, hips = pose(t); M = []
    for i, (n, u, p_) in enumerate(bones):
        l = np.eye(4); l[:3, :3] = L.get(n, np.eye(3)); l[:3, 3] = hips if u < 0 else p_ - bones[u][2]; M.append(l if u < 0 else M[u] @ l)
    return np.stack([m @ np.block([[np.eye(3), -b[2][:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]) for m, b in zip(M, bones)])

# ------------------------------------------------------------------ files
moods = {'happy': [(0, 0), (2.1, 0), (2.7, .3), (4, .25), (9.6, .3), (9.9, 1), (11.0, 1), (11.3, .25), (13.4, .25), (14.9, .3), (15.2, 1), (16.3, 1), (16.6, .15), (20, .2)], 'blinkRight': [(0, 0), (17.35, 0), (17.5, 1), (18.9, 1), (19.1, 0), (20, 0)], 'aa': [(0, 0), (4.0, 0), (4.3, .5), (5, .15), (5.5, .55), (6.2, .1), (7, .5), (8, .1), (17.3, .1), (17.6, .75), (19.4, .6), (20, .4)],
         'blink': [(0, 1), (.7, 1), (.95, 0), (3.6, 0), (3.68, 1), (3.8, 0), (7.2, 0), (7.28, 1), (7.4, 0), (16.6, 0), (16.68, 1), (16.8, 0), (20, 0)]}
class Glb:
    def __init__(s): s.bin, s.views, s.acc = bytearray(), [], []
    def view(s, data, target=None):
        while len(s.bin) % 4: s.bin.append(0)
        v = dict(buffer=0, byteOffset=len(s.bin), byteLength=len(data)); v.update({'target': target} if target else {}); s.bin += data; s.views.append(v); return len(s.views) - 1
    def put(s, a, kind, target=None, box=False, normalized=False):
        a = np.ascontiguousarray(a); t = {'float32': 5126, 'uint16': 5123, 'uint8': 5121, 'uint32': 5125}[a.dtype.name]; d = dict(bufferView=s.view(a.tobytes(), target), componentType=t, count=len(a), type=kind)
        if box: b = a.reshape(len(a), -1); d.update(min=[float(x) for x in b.min(0)], max=[float(x) for x in b.max(0)])
        s.acc.append(d); return len(s.acc) - 1
    def save(s, path, doc):
        while len(s.bin) % 4: s.bin.append(0)
        doc.update(asset=dict(version='2.0', generator='GMglTF tools/make_vrm.py'), buffers=[dict(byteLength=len(s.bin))], bufferViews=s.views, accessors=s.acc); j = json.dumps(doc, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
        open(path, 'wb').write(struct.pack('<III', 0x46546c67, 2, 28 + len(j) + len(s.bin)) + struct.pack('<II', len(j), 0x4e4f534a) + j + struct.pack('<II', len(s.bin), 0x4e4942) + bytes(s.bin)); print(os.path.basename(path), os.path.getsize(path))
f32 = lambda a: np.asarray(a, np.float32)
HUMAN = [b[0] for b in bones if b[0] in ('hips', 'spine', 'chest', 'neck', 'head') or b[0].startswith(('left', 'right'))]
LOOKS = {  # base, shade, outline width and colour, rim colour, alpha
    'skin': ((1, 1, 1), (.93, .60, .58), .0011, (.30, .10, .12), (.16, .09, .08), 'OPAQUE'), 'face': ((1, 1, 1), (.90, .80, .86), 0, (0, 0, 0), (0, 0, 0), 'MASK'), 'iris': ((1, 1, 1), (.95, .95, 1), 0, (0, 0, 0), (0, 0, 0), 'MASK'), 'blush': ((1, 1, 1), (1, .85, .85), 0, (0, 0, 0), (0, 0, 0), 'BLEND'),
    'hair': ((1, 1, 1), (.46, .38, .72), .0012, (.13, .08, .28), (.16, .18, .34), 'OPAQUE'), 'cloth': ((1, 1, 1), (.40, .36, .62), .0012, (.05, .04, .12), (.10, .12, .24), 'OPAQUE')}
PIC = {'skin': 'face', 'face': 'face', 'iris': 'face', 'blush': 'face', 'hair': 'hair', 'cloth': 'cloth'}; pics, looks = ['face', 'hair', 'cloth'], list(LOOKS)
balls = [('head', (0, .115, -.004), None, .092), ('chest', (0, .035, .004), (0, .100, 0), .058), ('spine', (0, .0, 0), (0, .06, 0), .056), ('hips', (0, -.02, 0), None, .074)] + [(n + 'UpperLeg', (0, -.02, 0), (0, -.21, 0), .052) for n in ('left', 'right')] + [(n + 'LowerLeg', (0, 0, 0), (0, -.12, 0), .042) for n in ('left', 'right')] + [(n + 'UpperArm', (0, 0, 0), (s * .10, 0, 0), .034) for s, n in ((1, 'left'), (-1, 'right'))]
groups = [('head', [0]), ('body', [1, 2, 8, 9]), ('hips', [3]), ('legs', [4, 5, 6, 7])]
grey = lambda c: [round(max(0, x)**(1/2.2), 5) for x in c]
def character(path, old):
    g = Glb(); K = np.array([-1, 1, -1.]) if old else np.ones(3); nodes = []
    for n, u, p_ in bones: nodes.append(dict(name='J_' + n if old else n, translation=[round(float(x), 6) for x in (p_ - (bones[u][2] if u >= 0 else 0)) * K]))
    for i, (n, u, p_) in enumerate(bones):
        if u >= 0: nodes[u].setdefault('children', []).append(i)
    twist = len(nodes); nodes.append(dict(name='twist', translation=[.05 * K[0], 0, 0])); nodes[index['leftUpperArm']]['children'].append(twist)
    if not old: nodes[twist]['extensions'] = {'VRMC_node_constraint': {'specVersion': '1.0', 'constraint': {'roll': {'source': index['leftLowerArm'], 'rollAxis': 'X', 'weight': .5}}}}
    mesh_list, skins, roots, mesh_of = [], [], [0], {}
    for m in meshes:
        v, n, uv, w, f, mo = m.done(); used = np.nonzero(w.max(0) > 1e-4)[0]; w4 = w[:, used]; o = np.argsort(-w4, 1)[:, :4]
        if o.shape[1] < 4: o = np.pad(o, ((0, 0), (0, 4 - o.shape[1])))
        ww = np.take_along_axis(w4, o, 1); 
        if w4.shape[1] < 4: ww[:, w4.shape[1]:] = 0
        ww = ww / ww.sum(1, keepdims=True); o = np.where(ww > 0, o, 0); at_ = dict(POSITION=g.put(f32(v * K), 'VEC3', 34962, True), NORMAL=g.put(f32(n * K), 'VEC3', 34962), TEXCOORD_0=g.put(f32(uv), 'VEC2', 34962), JOINTS_0=g.put(o.astype(np.uint8), 'VEC4', 34962), WEIGHTS_0=g.put(f32(ww), 'VEC4', 34962))
        prim = dict(attributes=at_, indices=g.put(f.astype(np.uint16).ravel(), 'SCALAR', 34963), material=looks.index(m.material)); M = dict(name=m.name, primitives=[prim])
        if mo: names = sorted(mo); prim['targets'] = [dict(POSITION=g.put(f32(mo[k] * K), 'VEC3', 34962, True)) for k in names]; M['extras'] = dict(targetNames=names); M['weights'] = [0] * len(names)
        ib = np.zeros((len(used), 4, 4), np.float32)
        for i, b in enumerate(used): ib[i] = np.eye(4); ib[i, 3, :3] = -bones[b][2] * K
        skins.append(dict(joints=[int(b) for b in used], inverseBindMatrices=g.put(ib.reshape(-1, 16), 'MAT4'), skeleton=0)); mesh_of[m.name] = (len(mesh_list), len(nodes), sorted(mo)); mesh_list.append(M); roots.append(len(nodes)); nodes.append(dict(name=m.name, mesh=len(mesh_list) - 1, skin=len(skins) - 1))
    images = []
    for k in pics:
        b = io.BytesIO(); im = pictures[k]; im = im.quantize(255, Image.Quantize.FASTOCTREE, dither=0) if k == 'face' else im.convert('RGB').quantize(255, Image.Quantize.MEDIANCUT, dither=0); im.save(b, 'PNG', optimize=True); images.append(dict(name=k, mimeType='image/png', bufferView=g.view(b.getvalue())))
    thumb = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'vesper_thumbnail.png')
    if os.path.exists(thumb): images.append(dict(name='thumbnail', mimeType='image/png', bufferView=g.view(open(thumb, 'rb').read())))
    mats = []
    for k in looks:
        c, sh, ow, oc, rim, al = LOOKS[k]; tex = dict(index=pics.index(PIC[k])); a = .6 if k == 'blush' else 1; m = dict(name=k, alphaMode=al, pbrMetallicRoughness=dict(baseColorFactor=[*c, a], baseColorTexture=tex, metallicFactor=0, roughnessFactor=.9)); mats.append(m)
        if al == 'MASK': m['alphaCutoff'] = .5
        if k == 'iris': m['emissiveFactor'] = [.22, .22, .22]; m['emissiveTexture'] = tex
        if not old: m['extensions'] = {'VRMC_materials_mtoon': dict(specVersion='1.0', transparentWithZWrite=False, renderQueueOffsetNumber=0, shadeColorFactor=list(sh), shadeMultiplyTexture=tex, shadingShiftFactor=-.05, shadingToonyFactor=.9, giEqualizationFactor=.9, parametricRimColorFactor=list(rim), parametricRimFresnelPowerFactor=4, parametricRimLiftFactor=0, rimLightingMixFactor=1, outlineWidthMode='worldCoordinates' if ow else 'none', outlineWidthFactor=ow, outlineColorFactor=list(oc), outlineLightingMixFactor=.6)}
    doc = dict(scene=0, scenes=[dict(nodes=roots)], nodes=nodes, meshes=mesh_list, skins=skins, materials=mats, images=images, samplers=[dict(magFilter=9729, minFilter=9729, wrapS=10497, wrapT=10497)], textures=[dict(source=i, sampler=0) for i in range(len(images))])
    moods_ = ['aa', 'ih', 'ou', 'ee', 'oh', 'happy', 'angry', 'sad', 'relaxed', 'surprised']; binds = {k: [(n, mesh_of[n][2].index(k)) for n in mesh_of if k in mesh_of[n][2]] for k in moods_ + ['blinkLeft', 'blinkRight']}; binds['blink'] = binds['blinkLeft'] + binds['blinkRight']; binds['neutral'] = []
    if not old:
        ex = {k: dict(isBinary=False, overrideBlink='block' if k == 'happy' else 'none', overrideLookAt='none', overrideMouth='none', morphTargetBinds=[dict(node=mesh_of[n][1], index=i, weight=1) for n, i in b]) for k, b in binds.items()}; ex['happy']['materialColorBinds'] = [dict(material=looks.index('blush'), type='color', targetValue=[1, 1, 1, 1])]; ex['happy']['overrideBlink'] = 'blend'
        custom = {'starryEyes': dict(isBinary=True, overrideBlink='none', overrideLookAt='none', overrideMouth='none', materialColorBinds=[dict(material=looks.index('iris'), type='emissionColor', targetValue=[1.2, 1.1, .8, 1])])}
        meta = dict(name='Vesper', version='1.0', authors=['Kaguva'], copyrightInformation='CC0: no rights reserved', references=['https://creativecommons.org/publicdomain/zero/1.0/'], licenseUrl='https://vrm.dev/licenses/1.0/', otherLicenseUrl='https://creativecommons.org/publicdomain/zero/1.0/', avatarPermission='everyone', allowExcessivelyViolentUsage=False, allowExcessivelySexualUsage=False, commercialUsage='corporation', allowPoliticalOrReligiousUsage=False, allowAntisocialOrHateUsage=False, creditNotation='unnecessary', allowRedistribution=True, modification='allowModificationRedistribution')
        if len(images) > 3: meta['thumbnailImage'] = 3
        rng = lambda a, b: dict(inputMaxValue=a, outputScale=b)
        doc['extensions'] = {'VRMC_vrm': dict(specVersion='1.0', meta=meta, humanoid=dict(humanBones={n: dict(node=index[n]) for n in HUMAN}), firstPerson=dict(meshAnnotations=[dict(node=mesh_of[n][1], type='thirdPersonOnly') for n in ('face', 'iris', 'blush', 'hair')]), expressions=dict(preset=ex, custom=custom), lookAt=dict(type='bone', offsetFromHeadBone=[0, .11, .04], rangeMapHorizontalInner=rng(60, 3.2), rangeMapHorizontalOuter=rng(60, 4.1), rangeMapVerticalDown=rng(45, 2.4), rangeMapVerticalUp=rng(45, 2.4))),
            'VRMC_springBone': dict(specVersion='1.0', colliders=[dict(node=index[n], shape={'sphere': dict(offset=list(a), radius=r)} if b is None else {'capsule': dict(offset=list(a), tail=list(b), radius=r)}) for n, a, b, r in balls], colliderGroups=[dict(name=n, colliders=c) for n, c in groups], springs=[dict(name=s_['name'], colliderGroups=s_['groups'], joints=[dict(node=index[b], stiffness=s_['stiffness'], gravityPower=s_['gravity'], gravityDir=[0, -1, 0], dragForce=s_['drag'], hitRadius=s_['radius']) for b in s_['bones']]) for s_ in springs])}
        doc['extensionsUsed'] = ['VRMC_vrm', 'VRMC_springBone', 'VRMC_materials_mtoon', 'VRMC_node_constraint']
    else:
        names = dict(happy='joy', angry='angry', sad='sorrow', relaxed='fun', aa='a', ih='i', ou='u', ee='e', oh='o', blink='blink', blinkLeft='blink_l', blinkRight='blink_r', neutral='neutral', surprised='unknown'); hb = []
        for n in HUMAN:
            b = n.replace('ThumbProximal', 'ThumbIntermediate').replace('ThumbMetacarpal', 'ThumbProximal'); hb.append(dict(bone=b, node=index[n], useDefaultValues=True))
        gr = [dict(name=k if k != 'surprised' else 'Surprised', presetName=names[k], isBinary=False, binds=[dict(mesh=mesh_of[n][0], index=i, weight=100) for n, i in b], materialValues=[dict(materialName='blush', propertyName='_Color', targetValue=[1, 1, 1, 1])] if k == 'happy' else []) for k, b in binds.items()]; mp = []
        for k in looks:
            c, sh, ow, oc, rim, al = LOOKS[k]; t = pics.index(PIC[k]); mp.append(dict(name=k, shader='VRM/MToon', renderQueue=2000, floatProperties=dict(_Cutoff=.5, _ShadeShift=0, _ShadeToony=.9, _RimLightingMix=1, _RimFresnelPower=4, _RimLift=0, _OutlineWidth=ow * 100, _OutlineWidthMode=1 if ow else 0, _OutlineColorMode=1, _OutlineLightingMix=.6, _CullMode=2, _BlendMode={'OPAQUE': 0, 'MASK': 1, 'BLEND': 2}[al], _IndirectLightIntensity=.1),
                vectorProperties=dict(_Color=[*c, .6 if k == 'blush' else 1], _ShadeColor=[*grey(sh), 1], _RimColor=[*grey(rim), 1], _OutlineColor=[*grey(oc), 1], _EmissionColor=[.22 if k == 'iris' else 0] * 3 + [1], _MainTex=[0, 0, 1, 1]), textureProperties=dict(_MainTex=t, _ShadeTexture=t, **({'_EmissionMap': t} if k == 'iris' else {})), keywordMap={}, tagMap={}))
        vec = lambda a: dict(zip('xyz', [float(q) for q in a])); deg = lambda a, b: dict(curve=[0, 0, 0, 1, 1, 1, 1, 0], xRange=a, yRange=b); cg = []
        for n, c in groups:
            for b in c: # a group has one bone here, and only balls: a long shape becomes three
                nd, a, e, r = balls[b]; pts = [np.array(a)] if e is None else [np.array(a) + (np.array(e) - np.array(a)) * q for q in (0, .5, 1)]; cg.append((n, dict(node=index[nd], colliders=[dict(offset=vec(q * K * [1, 1, -1]), radius=r) for q in pts])))
        doc['extensions'] = {'VRM': dict(exporterVersion='GMglTF', specVersion='0.0', meta=dict(title='Vesper', version='1.0', author='Kaguva', contactInformation='', reference='', texture=3 if len(images) > 3 else -1, allowedUserName='Everyone', violentUssageName='Disallow', sexualUssageName='Disallow', commercialUssageName='Allow', otherPermissionUrl='', licenseName='CC0', otherLicenseUrl=''), humanoid=dict(humanBones=hb), firstPerson=dict(firstPersonBone=index['head'], firstPersonBoneOffset=vec([0, .11, .04]), meshAnnotations=[dict(mesh=mesh_of[n][0], firstPersonFlag='ThirdPersonOnly') for n in ('face', 'iris', 'blush', 'hair')], lookAtTypeName='Bone', lookAtHorizontalInner=deg(60, 3.2), lookAtHorizontalOuter=deg(60, 4.1), lookAtVerticalDown=deg(45, 2.4), lookAtVerticalUp=deg(45, 2.4)),
            blendShapeMaster=dict(blendShapeGroups=gr), secondaryAnimation=dict(boneGroups=[dict(comment=s_['name'], stiffiness=s_['stiffness'], gravityPower=s_['gravity'], gravityDir=vec([0, -1, 0]), dragForce=s_['drag'], center=-1, hitRadius=s_['radius'], bones=[index[s_['bones'][0]]], colliderGroups=[i for i, (n, _) in enumerate(cg) if n in [groups[q][0] for q in s_['groups']]]) for s_ in springs], colliderGroups=[c for _, c in cg]), materialProperties=mp)}; doc['extensionsUsed'] = ['VRM']
    g.save(path, doc)
def quat(m):
    w = math.sqrt(max(0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    if w > .1: return np.array([(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w])
    e, v = np.linalg.eigh((m + m.T) / 2); a = v[:, -1]; ang = math.acos(np.clip((np.trace(m) - 1) / 2, -1, 1)); s_ = np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1]]); a = a if a @ s_ >= 0 else -a; return np.r_[a * math.sin(ang / 2), math.cos(ang / 2)]
def dance(path, rate=20, length=20):
    g = Glb(); own = [b for b in HUMAN if 'Eye' not in b]; num = {b: i for i, b in enumerate(own)}; nodes = []; par = {b: bones[bones[index[b]][1]][0] if bones[index[b]][1] >= 0 else None for b in own}
    for b in own: nodes.append(dict(name=b, translation=[round(float(x), 6) for x in at(b) - (at(par[b]) if par[b] else 0)]))
    for b in own:
        if par[b]: nodes[num[par[b]]].setdefault('children', []).append(num[b])
    T = np.arange(int(rate * length) + 1) / rate; P = [pose(t) for t in T]; time = g.put(f32(T), 'SCALAR', None, True); ch, sm = [], []
    def track(node, path_, data, kind): sm.append(dict(input=time, output=g.put(f32(data), kind), interpolation='LINEAR')); ch.append(dict(sampler=len(sm) - 1, target=dict(node=node, path=path_)))
    track(0, 'translation', [p_[1] for p_ in P], 'VEC3')
    for b in own:
        q = np.array([quat(p_[0].get(b, np.eye(3))) for p_ in P])
        for i in range(1, len(q)): q[i] *= -1 if q[i] @ q[i - 1] < 0 else 1
        if np.abs(q - [0, 0, 0, 1]).max() > 1e-3: track(num[b], 'rotation', q, 'VEC4')
    ex = {}
    for k, v in moods.items(): ex[k] = dict(node=len(nodes)); nodes.append(dict(name='expression_' + k)); track(ex[k]['node'], 'translation', np.stack([curve(v, T), T * 0, T * 0], 1), 'VEC3')
    g.save(path, dict(scene=0, scenes=[dict(nodes=[0] + [e['node'] for e in ex.values()])], nodes=nodes, animations=[dict(name='dance', channels=ch, samplers=sm)], extensionsUsed=['VRMC_vrm_animation'], extensions={'VRMC_vrm_animation': dict(specVersion='1.0', humanoid=dict(humanBones={b: dict(node=num[b]) for b in own}), expressions=dict(preset=ex))}))
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); character(os.path.join(OUT, 'vesper.vrm'), False); character(os.path.join(OUT, 'vesper_0.vrm'), True); dance(os.path.join(OUT, 'dance.vrma'))
    # what the self-test compares with: places of bones at some times of the dance, worked out here and not by GMglTF. z up, as GameMaker's 3D
    out = {}
    for t in (0, 4.5, 9.1, 11.35, 15.5, 18.2):
        m = skin_matrices(t); out[str(t)] = {n: [round(float(q), 5) for q in (m[index[n]] @ np.r_[at(n), 1])[[0, 2, 1]]] for n in ('hips', 'head', 'leftHand', 'rightHand', 'leftFoot', 'rightFoot', 'rightIndexDistal', 'leftToes')}
    json.dump(dict(places=out, moods={str(t): {k: round(float(curve(v, t)), 5) for k, v in moods.items()} for t in (1, 4.5, 18.2)}, rest={n: [round(float(q), 5) for q in at(n)[[0, 2, 1]]] for n in ('hips', 'head', 'leftHand', 'rightFoot', 'tail_l_5')}), open(os.path.join(OUT, 'expected.json'), 'w'), separators=(',', ':'))
