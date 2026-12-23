"""Geometria procedural leve (numpy) e escritor de .glb, sem dependências externas."""
import json, struct
import numpy as np

class Part:
    """Conjunto de malhas agrupadas por 'slot' de material."""
    def __init__(self):
        self.slots = {}
    def add(self, slot, V, F):
        V = np.asarray(V, dtype=np.float64); F = np.asarray(F, dtype=np.int64)
        if len(F) == 0: return self
        self.slots.setdefault(slot, []).append((V, F))
        return self
    def merge(self, other):
        for s, lst in other.slots.items():
            self.slots.setdefault(s, []).extend(lst)
        return self

def rot_matrix(rx=0.0, ry=0.0, rz=0.0):
    cx, sx = np.cos(rx), np.sin(rx); cy, sy = np.cos(ry), np.sin(ry); cz, sz = np.cos(rz), np.sin(rz)
    Rx = np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])
    Ry = np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])
    Rz = np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
    return Rz @ Ry @ Rx

def _orient(V, F, centers):
    """Garante que as normais das faces apontem para longe de `centers` (um por face)."""
    a, b, c = V[F[:,0]], V[F[:,1]], V[F[:,2]]
    n = np.cross(b - a, c - a)
    cen = (a + b + c) / 3.0
    flip = np.einsum("ij,ij->i", n, cen - centers) < 0
    F = F.copy()
    F[flip] = F[flip][:, [0, 2, 1]]
    return F

def ellipsoid(c, r, seg=10, rings=6, rot=(0,0,0)):
    c = np.asarray(c, float); r = np.asarray(r, float)
    verts = [[0, 1, 0]]
    for i in range(1, rings):
        phi = np.pi * i / rings
        for j in range(seg):
            th = 2*np.pi * j / seg
            verts.append([np.sin(phi)*np.sin(th), np.cos(phi), np.sin(phi)*np.cos(th)])
    verts.append([0, -1, 0])
    verts = np.array(verts)
    faces = []
    for j in range(seg):
        faces.append([0, 1 + j, 1 + (j+1) % seg])
    for i in range(rings - 2):
        for j in range(seg):
            a = 1 + i*seg + j; b = 1 + i*seg + (j+1) % seg
            c2 = 1 + (i+1)*seg + j; d = 1 + (i+1)*seg + (j+1) % seg
            faces += [[a, c2, b], [b, c2, d]]
    last = len(verts) - 1
    for j in range(seg):
        faces.append([last, 1 + (rings-2)*seg + (j+1) % seg, 1 + (rings-2)*seg + j])
    V = verts * r
    V = V @ rot_matrix(*rot).T + c
    F = np.array(faces)
    cen = np.tile(c, (len(F), 1))
    return V, _orient(V, F, cen)

def loft(path, sections, sides=8, u0=(1,0,0), caps=True, center_offsets=None):
    """Tubo ao longo de `path` (Kx3) com seções elípticas (rx, rz) por ponto."""
    path = np.asarray(path, float); K = len(path)
    sections = np.asarray(sections, float)
    T = np.zeros_like(path)
    for k in range(K):
        a = path[max(k-1, 0)]; b = path[min(k+1, K-1)]
        d = b - a; T[k] = d / (np.linalg.norm(d) + 1e-12)
    u = np.asarray(u0, float)
    rings = []
    for k in range(K):
        uk = u - np.dot(u, T[k]) * T[k]
        if np.linalg.norm(uk) < 1e-6:
            uk = np.cross(T[k], [0,0,1.0])
        uk /= np.linalg.norm(uk); u = uk
        w = np.cross(T[k], uk)
        rx, rz = sections[k]
        ring = []
        for s in range(sides):
            a = 2*np.pi * s / sides
            ring.append(path[k] + uk * rx * np.cos(a) + w * rz * np.sin(a))
        rings.append(ring)
    V = np.array(rings).reshape(-1, 3)
    F = []; C = []
    for k in range(K-1):
        for s in range(sides):
            a = k*sides + s; b = k*sides + (s+1) % sides
            c = (k+1)*sides + s; d = (k+1)*sides + (s+1) % sides
            F += [[a, c, b], [b, c, d]]
            C += [(path[k] + path[k+1]) / 2] * 2
    if caps:
        extra = []
        for kk in (0, K-1):
            idx = len(V) + len(extra); extra.append(path[kk])
            for s in range(sides):
                a = kk*sides + s; b = kk*sides + (s+1) % sides
                F.append([idx, a, b]); C.append(path[kk] + (path[K-1-kk] - path[kk]) * 0.5)
        V = np.vstack([V, extra])
    F = np.array(F)
    return V, _orient(V, F, np.array(C))

def box(c, size, rot=(0,0,0)):
    sx, sy, sz = np.asarray(size, float) / 2
    V = np.array([[x*sx, y*sy, z*sz] for x in (-1,1) for y in (-1,1) for z in (-1,1)])
    F = [[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]]
    V = V @ rot_matrix(*rot).T + np.asarray(c, float)
    F = np.array(F)
    return V, _orient(V, F, np.tile(np.asarray(c, float), (len(F), 1)))

def ring_y(y, rx, rz, thick, sides=14, zc=0.0, xc=0.0):
    """Anel horizontal (cinto, barra, gola)."""
    path = [[xc, y - thick/2, zc], [xc, y + thick/2, zc]]
    return loft(path, [(rx, rz), (rx, rz)], sides=sides, caps=False)

def transform(V, R=None, t=(0,0,0)):
    V = np.asarray(V, float)
    if R is not None: V = V @ R.T
    return V + np.asarray(t, float)

# ------------------------------------------------------------------ GLB
def write_glb(path, nodes, slot_colors):
    """nodes: {nome: Part}. Cada slot vira uma primitiva com material de mesmo nome. Sombreamento chapado."""
    bin_data = bytearray(); buffer_views = []; accessors = []; meshes = []; gltf_nodes = []
    slot_names = sorted({s for p in nodes.values() for s in p.slots})
    materials = []
    for s in slot_names:
        col = slot_colors.get(s, (0.8, 0.8, 0.8))
        materials.append({"name": s, "pbrMetallicRoughness": {"baseColorFactor": [col[0], col[1], col[2], 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
    def push(arr, target):
        nonlocal bin_data
        while len(bin_data) % 4: bin_data.append(0)
        off = len(bin_data); bin_data += arr.tobytes()
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": arr.nbytes, "target": target})
        return len(buffer_views) - 1
    for name, part in nodes.items():
        prims = []
        for slot, lst in part.slots.items():
            Vs = []; Ns = []; 
            for V, F in lst:
                tri = V[F]                                      # (M,3,3)
                n = np.cross(tri[:,1]-tri[:,0], tri[:,2]-tri[:,0])
                n /= (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
                Vs.append(tri.reshape(-1, 3)); Ns.append(np.repeat(n, 3, axis=0))
            P = np.vstack(Vs).astype(np.float32); N = np.vstack(Ns).astype(np.float32)
            idx = np.arange(len(P), dtype=np.uint32)
            bv_p = push(P, 34962); bv_n = push(N, 34962); bv_i = push(idx, 34963)
            accessors.append({"bufferView": bv_p, "componentType": 5126, "count": len(P), "type": "VEC3",
                              "min": P.min(0).tolist(), "max": P.max(0).tolist()})
            a_p = len(accessors) - 1
            accessors.append({"bufferView": bv_n, "componentType": 5126, "count": len(N), "type": "VEC3"}); a_n = len(accessors) - 1
            accessors.append({"bufferView": bv_i, "componentType": 5125, "count": len(idx), "type": "SCALAR"}); a_i = len(accessors) - 1
            prims.append({"attributes": {"POSITION": a_p, "NORMAL": a_n}, "indices": a_i, "material": slot_names.index(slot)})
        meshes.append({"name": name, "primitives": prims})
        gltf_nodes.append({"name": name, "mesh": len(meshes) - 1})
    gltf = {"asset": {"version": "2.0", "generator": "lovequest-modelgen"},
            "scene": 0, "scenes": [{"nodes": list(range(len(gltf_nodes)))}],
            "nodes": gltf_nodes, "meshes": meshes, "materials": materials,
            "accessors": accessors, "bufferViews": buffer_views, "buffers": [{"byteLength": len(bin_data)}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    while len(js) % 4: js += b" "
    while len(bin_data) % 4: bin_data.append(0)
    total = 12 + 8 + len(js) + 8 + len(bin_data)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(bin_data), 0x004E4942)); f.write(bytes(bin_data))
