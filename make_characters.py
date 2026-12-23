import sys, math
sys.path.insert(0, "/home/claude/modelgen")
import numpy as np
from geom import *

rng = np.random.default_rng(2026)
HEAD_Y = 1.8
nodes = {}
def node(name):
    nodes[name] = Part(); return nodes[name]
def put(part, slot, VF): part.add(slot, *VF)
def mirror_x(V): 
    V = V.copy(); V[:,0] *= -1; return V
def put_lr(name, slot, make):
    """make(side) -> (V,F), side=-1 esquerda (x<0), +1 direita."""
    for side, suf in ((-1, "L"), (1, "R")):
        p = node(name + suf); V, F = make(side); p.add(slot, V, F)

# ============================================================ CORPO
# Quadril/pernas (pivô do quadril em y=0.85, x=±0.12)
pelvis = node("Pelvis")
put(pelvis, "pants", ellipsoid((0, 0.93, 0), (0.15, 0.10, 0.11), 12, 7))

def thigh(side):
    x = 0.12 * side
    path = [[x, 0.86, 0], [x, 0.64, 0.005], [x, 0.43, 0.012]]
    return loft(path, [(0.108, 0.105), (0.093, 0.09), (0.078, 0.078)], 9)
put_lr("Thigh", "pants", thigh)
def shin(side):
    x = 0.12 * side; kz = 0.012
    p1 = loft([[x, 0.43, kz], [x, 0.27, kz - 0.005], [x, 0.12, kz - 0.01]], [(0.075, 0.075), (0.062, 0.064), (0.056, 0.058)], 9)
    return p1
for side, suf in ((-1, "L"), (1, "R")):
    x = 0.12 * side; kz = 0.012
    p = node("Shin" + suf)
    put(p, "pants", ellipsoid((x, 0.43, kz), (0.078, 0.078, 0.078), 9, 5))             # joelho
    # bota: cano cheio até quase o joelho, bordinha de pelo e sola
    put(p, "boot", loft([[x, 0.36, kz], [x, 0.22, kz - 0.005], [x, 0.09, kz - 0.01]], [(0.082, 0.082), (0.07, 0.07), (0.068, 0.07)], 9))
    put(p, "trim", loft([[x, 0.385, kz], [x, 0.345, kz]], [(0.092, 0.092), (0.092, 0.092)], 9, caps=True))
    put(p, "pants", loft([[x, 0.43, kz], [x, 0.37, kz]], [(0.074, 0.074), (0.074, 0.074)], 9))
    put(p, "boot", ellipsoid((x, 0.055, kz + 0.07), (0.075, 0.055, 0.13), 10, 6))     # pé
    put(p, "sole", ellipsoid((x, 0.012, kz + 0.07), (0.08, 0.016, 0.14), 10, 4))

# Tronco
chest = node("Chest")
sec_y = [1.04, 1.16, 1.30, 1.43, 1.53, 1.60]
sec_r = [(0.145, 0.105), (0.15, 0.108), (0.172, 0.118), (0.19, 0.118), (0.185, 0.11), (0.09, 0.08)]
put(chest, "coat", loft([[0, y, 0] for y in sec_y], sec_r, 14))
neck = node("Neck")
put(neck, "skin", loft([[0, 1.56, 0.0], [0, 1.68, 0.012], [0, 1.78, 0.02]], [(0.052, 0.052), (0.046, 0.048), (0.046, 0.048)], 9))
belt = node("Belt")
put(belt, "belt", ring_y(1.06, 0.153, 0.112, 0.075, 14))
buckle = node("Buckle")
put(buckle, "buckle", box((0, 1.06, 0.115), (0.085, 0.075, 0.025)))
skirt = node("Skirt")
put(skirt, "coat", loft([[0, 1.04, 0], [0, 0.85, 0], [0, 0.64, 0]], [(0.165, 0.13), (0.23, 0.18), (0.33, 0.27)], 16))
hem = node("Hem")
put(hem, "trim", loft([[0, 0.665, 0], [0, 0.62, 0]], [(0.335, 0.275), (0.345, 0.285)], 16, caps=False))
scarf = node("Scarf")
put(scarf, "scarf", loft([[0, 1.585, 0.0], [0, 1.64, 0.0]], [(0.145, 0.125), (0.125, 0.11)], 14, caps=False))
put(scarf, "scarf", ellipsoid((0.0, 1.595, 0.0), (0.145, 0.055, 0.125), 14, 5))
scarf_tail = node("ScarfTail")
put(scarf_tail, "scarf", loft([[0.09, 1.57, 0.12], [0.1, 1.45, 0.15], [0.1, 1.32, 0.16]], [(0.05, 0.02), (0.052, 0.02), (0.045, 0.018)], 6))

# Ombros e braços
for side, suf in ((-1, "L"), (1, "R")):
    x = 0.3 * side
    sh = node("Shoulder" + suf)
    put(sh, "coat", ellipsoid((0.265 * side, 1.52, 0), (0.09, 0.085, 0.085), 9, 5))
    ua = node("UpperArm" + suf)
    put(ua, "coat", loft([[x, 1.52, 0], [x, 1.38, 0], [x, 1.22, 0]], [(0.068, 0.068), (0.06, 0.06), (0.056, 0.056)], 9))
    put(ua, "coat", ellipsoid((x, 1.22, 0), (0.058, 0.058, 0.058), 8, 5))               # cotovelo
    fc = node("ForearmCoat" + suf)
    put(fc, "coat", loft([[x, 1.22, 0], [x, 1.08, 0], [x, 0.975, 0]], [(0.056, 0.056), (0.058, 0.058), (0.06, 0.06)], 9))
    put(fc, "trim", loft([[x, 1.0, 0], [x, 0.955, 0]], [(0.066, 0.066), (0.066, 0.066)], 9, caps=True))
    fs = node("ForearmSkin" + suf)
    put(fs, "skin", loft([[x, 1.22, 0], [x, 1.08, 0], [x, 0.96, 0]], [(0.046, 0.046), (0.042, 0.042), (0.038, 0.038)], 8))
    hd = node("Hand" + suf)
    put(hd, "skin", ellipsoid((x, 0.905, 0.01), (0.048, 0.06, 0.036), 9, 5))
    put(hd, "skin", ellipsoid((x - 0.04 * side * 0.0 + (-0.038 * side), 0.925, 0.04), (0.02, 0.034, 0.02), 6, 4, rot=(0.5, 0, 0.3 * side)))
    mt = node("Mitten" + suf)
    put(mt, "trim", ellipsoid((x, 0.9, 0.01), (0.064, 0.074, 0.056), 9, 5))
    put(mt, "trim", loft([[x, 0.99, 0], [x, 0.94, 0]], [(0.07, 0.07), (0.07, 0.07)], 9, caps=False))

# ============================================================ CABEÇA
H = [  # y, rx, rz, zc  (coordenadas locais da cabeça, centro em y = 1.8)
    (-0.208, 0.030, 0.034, 0.040), (-0.190, 0.072, 0.074, 0.034), (-0.155, 0.108, 0.108, 0.026),
    (-0.105, 0.140, 0.138, 0.014), (-0.045, 0.164, 0.160, 0.004), (0.030, 0.175, 0.170, 0.000),
    (0.105, 0.172, 0.168, -0.006), (0.165, 0.148, 0.148, -0.010), (0.208, 0.090, 0.095, -0.012),
    (0.228, 0.020, 0.022, -0.012)]
Hy = np.array([h[0] for h in H]); Hrx = np.array([h[1] for h in H]); Hrz = np.array([h[2] for h in H]); Hzc = np.array([h[3] for h in H])
def head_surf(x, y):
    rx = np.interp(y, Hy, Hrx); rz = np.interp(y, Hy, Hrz); zc = np.interp(y, Hy, Hzc)
    t = min(abs(x) / rx, 0.999)
    return zc + rz * math.sqrt(1 - t * t)
head = node("Head")
hp = [[0, HEAD_Y + h[0], 0] for h in H]
put(head, "skin", loft(hp, [(h[1], h[2]) for h in H], 14, caps=False))
# o loft usa eixo em z=0; deslocar cada anel em zc
hv, hf = head.slots["skin"][0]
hv = hv.copy()
for k, h in enumerate(H):
    hv[k*14:(k+1)*14, 2] += h[3]
head.slots["skin"][0] = (hv, hf)
# fecha topo e queixo com os centros
def yw(y): return HEAD_Y + y

def at(x, y, dz=0.0):          # ponto na superfície do rosto
    return np.array([x, yw(y), head_surf(x, y) + dz])

# Olhos grandes e brilhantes
for sx in (-1, 1):
    ex, ey = 0.066 * sx, -0.004
    ez = head_surf(ex, ey) - 0.003
    yaw = -sx * 0.30
    R = rot_matrix(0, yaw, 0)
    def eye_part(slot, r, off, rot_extra=(0, 0, 0)):
        c = np.array([ex, yw(ey), ez]) + R @ np.asarray(off)
        V, F = ellipsoid((0, 0, 0), r, 10, 6, rot=rot_extra)
        V = V @ R.T + c
        head.add(slot, V, F)
    eye_part("eye_white", (0.045, 0.054, 0.020), (0, 0, 0.004))
    eye_part("iris", (0.037, 0.046, 0.014), (0, -0.002, 0.016))
    eye_part("pupil", (0.021, 0.029, 0.010), (0, -0.002, 0.025))
    eye_part("glint", (0.011, 0.013, 0.006), (0.013 * sx * -1, 0.017, 0.031))
    eye_part("glint", (0.006, 0.007, 0.004), (-0.012 * sx * -1, -0.017, 0.031))
    # cílios: linha da pálpebra e "asa" no canto externo
    eye_part("lash", (0.052, 0.0095, 0.017), (0, 0.047, 0.012), (0, 0, -0.12 * sx))
    eye_part("lash", (0.022, 0.0075, 0.012), (0.049 * sx, 0.036, 0.008), (0, 0, 0.55 * sx))
    eye_part("lash", (0.034, 0.005, 0.010), (0.0, -0.047, 0.010), (0, 0, 0.06 * sx))
    # sobrancelha grossa e arqueada
    pts = []; secs = []
    for t in np.linspace(0, 1, 6):
        bx = (0.028 + 0.09 * t) * sx
        by = 0.086 + 0.030 * math.sin(math.pi * min(t * 1.15, 1.0)) - 0.012 * t * t
        p = at(bx, by, 0.006); pts.append(p)
        secs.append((0.0125 * (1 - 0.35 * t), 0.0085))
    head.add("brow", *loft(pts, secs, 6, u0=(0, 1, 0), caps=True))
    # orelha + brinco de pérola
    head.add("skin", *ellipsoid((0.172 * sx, yw(-0.012), -0.004), (0.012, 0.037, 0.028), 8, 5))
    head.add("pearl", *ellipsoid((0.176 * sx, yw(-0.054), -0.004), (0.011, 0.011, 0.011), 6, 4))
    # blush
    bR = rot_matrix(0, -sx * 0.9, 0)
    bc = at(0.108 * sx, -0.056, -0.004)
    V, F = ellipsoid((0, 0, 0), (0.030, 0.019, 0.005), 8, 4)
    head.add("blush", V @ bR.T + bc, F)
# nariz, boca
head.add("skin", *ellipsoid(at(0, -0.047, 0.007), (0.017, 0.014, 0.019), 8, 5))
head.add("nostril", *ellipsoid(at(0, -0.062, 0.003), (0.013, 0.004, 0.006), 6, 3))
mp = []
for t in np.linspace(-1, 1, 7):
    x = 0.034 * t; y = -0.099 + 0.011 * t * t
    mp.append(at(x, y, 0.004))
head.add("lips", *loft(mp, [(0.0055, 0.0055)] * 3 + [(0.0065, 0.0065)] + [(0.0055, 0.0055)] * 3, 5, u0=(0, 1, 0), caps=True))
head.add("lips", *ellipsoid(at(0, -0.114, 0.004), (0.017, 0.0065, 0.008), 8, 4))

# ============================================================ CABELOS
def smooth(t): return t * t * (3 - 2 * t)
CEN = np.array([0.0, 0.025, -0.02]); A = np.array([0.19, 0.222, 0.206])

def scalp(theta, phi):
    return CEN + A * np.array([math.sin(phi) * math.sin(theta), math.cos(phi), math.sin(phi) * math.cos(theta)])

def strand(theta0, phi0, theta1, hang, y_end, w0, w1, thick, n=16, curl=None, scale=1.0, phi1=1.72):
    """Mecha: sobe do couro cabeludo, contorna a cabeça e cai. Coordenadas locais da cabeça."""
    pts = []
    n1 = 7
    P_end = None
    for i in range(n1):
        t = i / (n1 - 1)
        th = theta0 + (theta1 - theta0) * smooth(t)
        ph = phi0 + (phi1 - phi0) * t
        p = scalp(th, ph) * 1.025 + (CEN * -0.025)
        pts.append(p)
    P1 = pts[-1]
    hx, hz = hang
    for i in range(1, n - n1 + 1):
        t = i / (n - n1)
        h = smooth(min(t * 1.6, 1.0))
        x = P1[0] + (hx - P1[0]) * h
        z = P1[2] + (hz - P1[2]) * h
        y = P1[1] + (y_end - P1[1]) * t
        pts.append(np.array([x, y, z]))
    pts = np.array(pts)
    K = len(pts)
    secs = []
    for k in range(K):
        t = k / (K - 1)
        wk = w0 + (w1 - w0) * max(0.0, (t - 0.45) / 0.55)
        secs.append((wk, thick * (1 - 0.35 * t)))
    if curl is not None:
        amp, turns, phase = curl
        out = pts.copy()
        for k in range(K):
            t = k / (K - 1)
            ramp = smooth(min(max((t - 0.30) / 0.30, 0.0), 1.0))
            ang = phase + turns * 2 * math.pi * t
            tk = pts[min(k + 1, K - 1)] - pts[max(k - 1, 0)]; tk /= (np.linalg.norm(tk) + 1e-9)
            a1 = np.cross(tk, [0, 0, 1.0]);
            if np.linalg.norm(a1) < 1e-6: a1 = np.array([1.0, 0, 0])
            a1 /= np.linalg.norm(a1); a2 = np.cross(tk, a1)
            out[k] = pts[k] + (a1 * math.cos(ang) + a2 * math.sin(ang)) * amp * ramp * (0.7 + 0.5 * t)
        pts = out
    pts = pts + np.array([0, HEAD_Y, 0])
    return pts, secs

def hair_cap(part, slot="hair", y_cut=-0.035):
    V, F = ellipsoid(CEN, A, 16, 10)
    tri = V[F]
    inside = (tri[:, :, 2] > 0.03) & (tri[:, :, 1] < 0.118) & (np.abs(tri[:, :, 0]) < 0.12)
    face_open = inside.all(axis=1)
    cen = tri.mean(axis=1)
    keep = (~face_open) & (cen[:, 1] > y_cut)
    V = V + np.array([0, HEAD_Y, 0])
    part.add(slot, V, F[keep])

def add_strand(part, args, sides=6, u0=None, slot="hair"):
    pts, secs = strand(*args[:-1], curl=args[-1]) if isinstance(args[-1], (tuple, type(None))) and len(args) == 12 else strand(*args)
    part.add(slot, *loft(pts, secs, sides, u0=u0 if u0 is not None else (1, 0, 0), caps=True))

# ---- Vanessa: longo, liso, repartido ao meio
hv_ = node("HairVanessa")
hair_cap(hv_)
for side in (-1, 1):
    th_front = [10, 22, 36, 52, 68]
    for i, tdeg in enumerate(th_front):
        th0 = math.radians(tdeg) * side
        ph0 = math.radians(66 - i * 9)
        y_end = -0.40 - 0.07 * i - rng.uniform(0, 0.04)
        hang = (side * (0.095 + 0.028 * i), 0.125 - 0.012 * i)
        p, s_ = strand(th0, ph0, math.radians(98) * side, hang, y_end, 0.050, 0.014, 0.024, 18)
        hv_.add("hair", *loft(p, s_, 6, u0=(math.cos(th0), 0, -math.sin(th0)), caps=True))
    for i, tdeg in enumerate([80, 96, 112, 128, 146, 165]):
        th0 = math.radians(tdeg) * side
        ph0 = math.radians(60 + 5 * (i % 2))
        y_end = -0.78 + rng.uniform(-0.06, 0.04)
        hang = (side * (0.20 - 0.02 * i), -0.115 - 0.012 * i)
        p, s_ = strand(th0, ph0, th0, hang, y_end, 0.058, 0.016, 0.03, 20)
        hv_.add("hair", *loft(p, s_, 6, u0=(math.cos(th0), 0, -math.sin(th0)), caps=True))
# massa de trás
for i, x in enumerate(np.linspace(-0.13, 0.13, 6)):
    path = [[x, HEAD_Y - 0.02, -0.19], [x * 1.1, HEAD_Y - 0.22, -0.19], [x * 1.05, HEAD_Y - 0.55, -0.17], [x * 0.9, HEAD_Y - 0.80 + 0.03 * (i % 2), -0.14]]
    hv_.add("hair", *loft(path, [(0.05, 0.03), (0.055, 0.032), (0.052, 0.03), (0.016, 0.014)], 6, caps=True))

# ---- Days: cachos longos
hd_ = node("HairDays")
hair_cap(hd_)
count = 0
for side in (-1, 1):
    for i in range(14):
        tdeg = 8 + i * 12.5 if i < 13 else 170
        th0 = math.radians(tdeg + rng.uniform(-3, 3)) * side
        ph0 = math.radians(np.interp(tdeg, [8, 40, 90, 180], [66, 60, 55, 55]) + rng.uniform(-3, 4))
        if tdeg < 80:
            th1 = math.radians(100 + rng.uniform(-4, 6)) * side
            hang = (side * (0.10 + 0.14 * (tdeg / 80)), 0.11 - 0.04 * (tdeg / 80) + rng.uniform(-0.01, 0.02))
            y_end = -0.38 - 0.28 * (tdeg / 80) + rng.uniform(-0.05, 0.05)
        else:
            th1 = th0
            hang = (side * (0.20 - 0.10 * (tdeg - 80) / 100), -0.10 - 0.12 * (tdeg - 80) / 100 + rng.uniform(-0.02, 0.02))
            y_end = -0.72 + rng.uniform(-0.12, 0.05)
        curl = (0.032 + rng.uniform(-0.004, 0.008), rng.uniform(5.0, 6.5), rng.uniform(0, 6.28))
        p, s_ = strand(th0, ph0, th1, hang, y_end, 0.030, 0.020, 0.030, 40, curl=curl)
        hd_.add("hair", *loft(p, s_, 5, u0=(math.cos(th0), 0, -math.sin(th0)), caps=True))
# camada interna/volume atrás
for i in range(10):
    ang = math.radians(rng.uniform(100, 180)) * (1 if i % 2 else -1)
    hang = (0.14 * math.sin(abs(ang)) * (1 if ang > 0 else -1), -0.13 - 0.02 * rng.uniform(0, 1))
    curl = (0.036, rng.uniform(5.0, 6.0), rng.uniform(0, 6.28))
    p, s_ = strand(ang, math.radians(52), ang, hang, -0.74 + rng.uniform(-0.1, 0.05), 0.030, 0.020, 0.030, 40, curl=curl)
    hd_.add("hair", *loft(p, s_, 5, u0=(math.cos(ang), 0, -math.sin(ang)), caps=True))

def bangs(part, curly=False):
    for side in (-1, 1):
        for i in range(3):
            th0 = math.radians(4 + 9 * i) * side
            ph0 = math.radians(40 + 3 * i)
            th1 = math.radians(40 + 12 * i) * side
            pts = []
            for k in range(9):
                t = k / 8
                th = th0 + (th1 - th0) * t
                ph = ph0 + math.radians(32 + 6 * i) * t
                p = scalp(th, ph) * 1.03 + CEN * -0.03
                p[2] += 0.012 * math.sin(math.pi * t)
                pts.append(p + np.array([0, HEAD_Y, 0]))
            secs = [(0.045 - 0.028 * (k / 8), 0.02) for k in range(9)]
            part.add("hair", *loft(pts, secs, 6, u0=(math.cos(th0), 0, -math.sin(th0)), caps=True))
bangs(hv_); bangs(hd_)

COLORS = {
    "skin": (0.85, 0.62, 0.50), "coat": (0.72, 0.1, 0.15), "trim": (0.96, 0.92, 0.84), "pants": (0.16, 0.14, 0.20),
    "boot": (0.20, 0.13, 0.10), "sole": (0.10, 0.08, 0.07), "belt": (0.30, 0.18, 0.10), "buckle": (0.9, 0.75, 0.3),
    "scarf": (0.96, 0.92, 0.84), "hair": (0.03, 0.025, 0.035), "brow": (0.04, 0.03, 0.035),
    "eye_white": (0.97, 0.97, 0.98), "iris": (0.20, 0.10, 0.06), "pupil": (0.02, 0.015, 0.02), "glint": (1, 1, 1),
    "lash": (0.03, 0.02, 0.025), "lips": (0.70, 0.28, 0.30), "blush": (0.95, 0.55, 0.50), "pearl": (0.96, 0.94, 0.92),
    "nostril": (0.55, 0.32, 0.28),
}
out = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/preview/characters.glb"
write_glb(out, nodes, COLORS)
tris = sum(len(F) for p in nodes.values() for lst in p.slots.values() for _, F in lst)
print("ok", out, "triângulos:", tris, "nós:", len(nodes))
