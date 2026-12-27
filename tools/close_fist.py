"""Nan ban tay khum trong model nguoi choi thanh nam tay om quanh chuoi bua (model khong co xuong ngon).
Sua thang vi tri va phap tuyen trong tep .glb, khong doi luoi, mau hay xuong. Chay lai khong nan hai lan (co dau "fist").
Huong ban tay luc nghi: ngon chi xuong (-y), long ban tay quay vao nguoi, chuoi nam doc truc z.
    python tools/close_fist.py            sua tat ca, in tam long nam de chep vao wielder.gd
"""
import json, struct, sys
import numpy as np

# ban kinh chuoi trong game, theo co tay (wielder.gd lay cung so nay)
RADIUS = {"an": 0.046, "linh": 0.034, "thiet": 0.056, "loi": 0.042, "da": 0.034, "an_dongson": 0.044, "linh_aodai": 0.032}
SCALE = {"an": 1.12, "linh": 1.12, "thiet": 1.0, "loi": 1.12, "da": 1.12, "an_dongson": 1.10, "linh_aodai": 1.12}
KIND = {5126: "f4", 5123: "u2", 5121: "u1", 5125: "u4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def view(j, blob, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    assert not v.get("byteStride") or v["byteStride"] == WIDE[a["type"]] * np.dtype(KIND[a["componentType"]]).itemsize
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(blob, KIND[a["componentType"]], a["count"] * WIDE[a["type"]], at).reshape(a["count"], -1)


def pieces(P, tri):
    """Cac manh roi nhau cua ban tay (gop dinh trung cho): tra ve so manh cua tung dinh."""
    _, same = np.unique(np.round(P, 4), axis=0, return_inverse=True); same = same.ravel()
    root = np.arange(same.max() + 1)
    def top(i):
        while root[i] != i:
            root[i] = root[root[i]]; i = root[i]
        return i
    for a, b, c in same[tri]:
        root[top(a)] = top(b); root[top(c)] = top(b)
    return np.array([top(i) for i in same])


def bend(P, tri, r):
    """P: diem so voi goc xuong ban tay, da lat cho long ban tay quay ve +x. Tra ve diem moi va tam long nam."""
    s, n, z = -P[:, 1], P[:, 0], P[:, 2]
    long = s.max()
    knuckle = 0.37 * long                        # tu day tro di la phan cuon lai
    # ngon cai: nam lech ve phia long ban tay, o dau truoc
    line = lambda q: np.interp(q, grid, mid)
    grid = np.linspace(knuckle, long, 9)
    core = (z < np.quantile(z, 0.62))            # bo dau truoc, noi co ngon cai
    mid = np.array([np.mean(n[core & (abs(s - g) < 0.09 * long)]) for g in grid])
    inner = np.array([np.quantile(n[core & (abs(s - g) < 0.09 * long)], 0.95) for g in grid])
    half = float(np.mean(inner[2:-1] - mid[2:-1]))
    thumb = (n > np.interp(s, grid, inner) + 0.10 * half) & (z > np.quantile(z, 0.55)) & (s < 0.72 * long) & (s > 0.10 * long)
    part = pieces(P, tri)
    for q in np.unique(part):                    # tay ghep tu nhieu manh: ngon cai la mot manh rieng
        m = part == q
        if m.sum() < 0.5 * len(P) and z[m].mean() > np.quantile(z, 0.6) and s[m].min() < 0.25 * long and s[m].max() < 0.8 * long and n[m].mean() > np.median(n):
            thumb = m
    c_n = mid[0] + half + r                      # tam chuoi, tinh theo phuong long ban tay
    rho = half + r
    out = P.copy()
    finger = (s > knuckle) & ~thumb
    flat = n - np.where(finger, line(s) - mid[0], 0.0)      # duoi thang ngon ra roi moi cuon
    slope = np.gradient(mid, grid)
    arc = np.concatenate([[0], np.cumsum(np.sqrt(1 + ((slope[1:] + slope[:-1]) / 2) ** 2) * np.diff(grid))])
    turn = np.where(finger, np.interp(s, grid, arc) / rho, 0.0)
    turn = np.minimum(turn, 4.3)
    reach = np.maximum(c_n - flat, r * 1.0)      # khong lan vao trong chuoi
    out[finger, 0] = (c_n - reach * np.cos(turn))[finger]
    out[finger, 1] = -(knuckle + reach * np.sin(turn))[finger]
    old = np.where(finger, -np.arctan(np.interp(s, grid, slope)), 0.0)
    spin = turn + old
    # ngon cai: vong qua phia tren chuoi roi ap xuong mat ngoai, dau ngon gap cac ngon kia
    if thumb.any():
        s0, s1 = s[thumb].min(), s[thumb].max()
        g = np.linspace(s0, s1, 7)
        near = [thumb & (abs(s - q) < 0.16 * (s1 - s0)) for q in g]
        axis = np.array([(n[m].max() + n[m].min()) / 2 if m.any() else np.nan for m in near])
        axis = np.interp(g, g[~np.isnan(axis)], axis[~np.isnan(axis)])
        fat = np.nanmedian([(n[m].max() - n[m].min()) / 2 if m.any() else np.nan for m in near[2:5]])
        ring = r + fat
        a0 = np.arctan2(-s0 + knuckle, axis[0] - c_n)
        a1 = min(a0 - 0.9, -0.35)                # dung o mat ngoai, hoi thap hon tam
        t = np.clip((s - s0) / (s1 - s0), 0, 1)
        a = a0 + (a1 - a0) * t
        d = ring + np.clip(n - np.interp(s, g, axis), -fat, fat)
        k = np.clip(t / 0.45, 0, 1); k = k * k * (3 - 2 * k)
        out[thumb, 0] = (n * (1 - k) + (c_n + d * np.cos(a)) * k)[thumb]
        out[thumb, 1] = (P[:, 1] * (1 - k) + (-knuckle + d * np.sin(a)) * k)[thumb]
        spin = np.where(thumb, a * k, spin)
    # khong dinh nao duoc nam trong chuoi
    gap = out[:, :2] - [c_n, -knuckle]; far = np.hypot(gap[:, 0], gap[:, 1]); far = np.maximum(far, 1e-5)
    push = np.maximum(1.0, r * 1.02 / far)
    out[:, :2] = [c_n, -knuckle] + gap * push[:, None]
    return out, spin, np.array([c_n, -knuckle, float(np.mean(z[finger]))])


def run(name):
    path = f"assets/models/characters/{name}.glb"
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    if j["asset"].get("extras", {}).get("fist"):
        print(name, "da nan roi", j["asset"]["extras"]["fist"]); return
    head = 20 + n + 8
    blob = bytearray(raw[head:])
    prim = j["meshes"][0]["primitives"][0]["attributes"]
    V = view(j, blob, prim["POSITION"]).copy(); N = view(j, blob, prim["NORMAL"]).copy()
    J = view(j, blob, prim["JOINTS_0"]); W = view(j, blob, prim["WEIGHTS_0"])
    skin = j["skins"][0]; IB = view(j, blob, skin["inverseBindMatrices"])
    found = {}
    for side, sx in (("Right", 1.0), ("Left", -1.0)):
        b = [j["nodes"][q]["name"] for q in skin["joints"]].index(side + "Hand")
        bind = np.linalg.inv(IB[b].reshape(4, 4).T)
        on = (W * (J == b)).sum(1) > 0.5
        P = (V[on] - bind[:3, 3]) * [sx, 1, 1]
        order = np.full(len(V), -1); order[on] = np.arange(on.sum())
        T = view(j, blob, j["meshes"][0]["primitives"][0]["indices"]).reshape(-1, 3)
        Q, spin, c = bend(P, order[T[on[T].all(1)]], RADIUS[name] / SCALE[name])
        V[on] = Q * [sx, 1, 1] + bind[:3, 3]
        M = N[on] * [sx, 1, 1]; k, l = np.cos(spin), np.sin(spin)
        M = np.stack([M[:, 0] * k - M[:, 1] * l, M[:, 0] * l + M[:, 1] * k, M[:, 2]], 1)
        N[on] = M * [sx, 1, 1]
        found[side] = [round(float(x), 4) for x in c * [sx, 1, 1]]
    for key, data in (("POSITION", V), ("NORMAL", N)):
        a = j["accessors"][prim[key]]; at = j["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
        blob[at:at + data.nbytes] = data.astype("f4").tobytes()
        if "min" in a: a["min"], a["max"] = data.min(0).tolist(), data.max(0).tolist()
    j["asset"].setdefault("extras", {})["fist"] = found
    text = json.dumps(j, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
    open(path, "wb").write(raw[:4] + struct.pack("<II", 2, 20 + len(text) + 8 + len(blob)) + struct.pack("<I", len(text)) + b"JSON" + text + raw[head - 8:head] + bytes(blob))
    print(name, found)


if __name__ == "__main__":
    for who in sys.argv[1:] or SCALE:
        run(who)
