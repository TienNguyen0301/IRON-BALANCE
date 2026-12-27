"""Buoc 2b (Python he thong, can numpy + scipy + scikit-image): gop cac khoi da nan thanh khoi lien, min, roi keo tung dinh cho khop concept.

python tools/modelgen/sculpt.py THU_MUC_CU THU_MUC_MOI ten ...
Vao: <ten>.npz, <ten>_fit.npz, <ten>_w.npz (trong so xuong, tu remesh.py --dump). Ra: <ten>_raw.npz (dinh, mat, vat lieu, trong so) cho remesh.py.
Moi vung co the (dau, than, tung tay, tung chan) la mot khoi rieng cam vao nhau o khop, de khi cu dong khong dinh vao nhau.
"""
import json
import os
import sys

import numpy as np
import scipy.sparse as sp
from scipy import ndimage as nd
from scipy.sparse.linalg import cg
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

import paint
from paint import Paint, View, demons, feats, samp

GROUPS = {"head": ("Head",), "armL": ("LeftUpperArm", "LeftLowerArm", "LeftHand"), "armR": ("RightUpperArm", "RightLowerArm", "RightHand"),
          "legL": ("LeftUpperLeg", "LeftLowerLeg", "LeftFoot"), "legR": ("RightUpperLeg", "RightLowerLeg", "RightFoot")}
RES = 235                               # so o theo chieu dai nhat (nguoi to thi o to hon, giu khoang 100 nghin dinh)
ONE_SIDE = {}


def sample(V, T, h):
    """Diem rai deu tren mat (khoang cach ~h) kem phap tuyen va so tam giac."""
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    n = np.cross(b - a, c - a); ar = np.linalg.norm(n, axis=1); ok = ar > 1e-10
    n = n / np.maximum(ar, 1e-12)[:, None]
    k = np.maximum(1, np.ceil(ar / 2 / (h * h) * 2.5)).astype(int); k[~ok] = 0
    i = np.repeat(np.arange(len(T)), k); rng = np.random.default_rng(0)
    u, v = rng.random((2, len(i))); f = u + v > 1; u[f], v[f] = 1 - u[f], 1 - v[f]
    return a[i] + (b - a)[i] * u[:, None] + (c - a)[i] * v[:, None], n[i], i


def volume(V, T, pid, prims, h):
    P = V[np.isin(pid, prims)]; lo = P.min(0) - 5 * h; dim = np.ceil((P.max(0) + 5 * h - lo) / h).astype(int) + 1
    F = np.full(dim, -4 * h, np.float32); tp = pid[T[:, 0]]; r = 1.3 * h
    for k in prims:
        t = T[tp == k]
        if not len(t):
            continue
        Q, N, _ = sample(V, t, h * .7)
        if not len(Q):
            continue
        a = np.maximum(((Q.min(0) - lo) / h - 4).astype(int), 0); b = np.minimum(((Q.max(0) - lo) / h + 5).astype(int), dim)
        g = np.stack(np.meshgrid(*[np.arange(x, y) for x, y in zip(a, b)], indexing="ij"), -1).reshape(-1, 3) * h + lo
        d, j = cKDTree(Q).query(g, k=min(6, len(Q)), workers=-1)
        if d.ndim == 1:
            d, j = d[:, None], j[:, None]
        w = 1 / (d + .15 * h) ** 2
        s = (((g[:, None] - Q[j]) * N[j]).sum(-1) * w).sum(1)
        f = np.where(s < 0, d[:, 0], -d[:, 0]).reshape(b - a)
        sl = tuple(slice(x, y) for x, y in zip(a, b)); o = F[sl]
        m = np.clip(.5 + .5 * (f - o) / r, 0, 1); F[sl] = np.maximum(o + (f - o) * m + r * m * (1 - m) * .5, -4 * h)      # hop muot
    return nd.gaussian_filter(np.clip(F, -4 * h, 4 * h), .75), lo


def laplace(n, T):
    e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
    A = sp.csr_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)); A.data[:] = 1
    return sp.diags(np.asarray(A.sum(1)).ravel()) - A, A


def taubin(V, A, it=6):
    d = sp.diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A
    for _ in range(it):
        V = V + .5 * (d @ V - V); V = V - .52 * (d @ V - V)
    return V


class Sculpt:
    def __init__(s, src, name):
        s.p = p = Paint(src, name); f = np.load(os.path.join(src, name + "_fit.npz")); p.V = f["v"].copy(); s.fit = json.loads(str(f["meta"]))
        w = np.load(os.path.join(src, name + "_w.npz")); s.names = [str(x) for x in w["names"]]; W0 = w["w"]
        d, T, pid = p.d, p.tri, p.d["pid"]; H = np.ptp(p.V, 0).max(); t = p.V[T]; h = max(H / RES, np.sqrt(np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1).sum() / 2 / 150000))
        own = {}
        for k in range(pid.max() + 1):
            i = pid == k
            if i.any():
                b = s.names[int(W0[i].sum(0).argmax())]; own[k] = next((g for g, q in GROUPS.items() if b in q), "body")
        VV, TT, GG, off = [], [], [], 0
        s.gn = []
        for g in ("body", *GROUPS):
            pr = [k for k in own if own[k] == g]
            if not pr:
                continue
            F, lo = volume(p.V, T, pid, pr, h)
            v, t, _, _ = marching_cubes(F, 0, spacing=(h,) * 3); v = v + lo; t = t[:, ::-1]
            lb = sp.csgraph.connected_components(laplace(len(v), t)[1])[1]; cnt = np.bincount(lb); keep = cnt[lb] > 220      # bo vun
            ix = np.cumsum(keep) - 1; t = ix[t[keep[t].all(1)]]; v = v[keep]
            c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
            if (c * v[t[:, 0]]).sum() < 0:
                t = t[:, ::-1]
            VV.append(v); TT.append(t + off); GG.append(np.full(len(v), len(s.gn))); s.gn.append(g); off += len(v)
        s.V, s.T, s.G = np.concatenate(VV), np.concatenate(TT), np.concatenate(GG)
        s.L, s.A = laplace(len(s.V), s.T); s.V = taubin(s.V, s.A)
        # vat lieu / co theo mat cu gan nhat trong cung vung; trong so theo dinh cu gan nhat
        Q, N, ti = sample(p.V, T, h); og = np.array([s.gn.index(own[k]) for k in pid[T[:, 0]]])[ti]
        c = s.V[s.T].mean(1); n = np.cross(s.V[s.T][:, 1] - s.V[s.T][:, 0], s.V[s.T][:, 2] - s.V[s.T][:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
        far = 9 * H
        _, j = cKDTree(np.hstack([Q / H, og[:, None] * far, N * .012])).query(np.hstack([c / H, s.G[s.T[:, :1]] * far, n * .012]), workers=-1)
        s.mat, s.col, s.fr = d["mat"][ti[j]], d["col"][ti[j]], d["fr"][T[ti[j], 0]]
        vg = np.array([s.gn.index(own[k]) for k in pid])
        dd, j = cKDTree(np.hstack([p.V / H, vg[:, None] * far])).query(np.hstack([s.V / H, s.G[:, None] * far]), k=6, workers=-1)
        w = 1 / (dd + .004) ** 2; s.W = (W0[j] * w[..., None]).sum(1); s.W /= s.W.sum(1, keepdims=True) + 1e-9
        D = sp.diags(1 / np.maximum(np.asarray(s.A.sum(1)).ravel(), 1)) @ s.A
        for _ in range(12):
            s.W = .5 * s.W + .5 * (D @ s.W)
        s.piv = np.array([s.fit["pivots"][k] for k in p.meta["parts"]], float); s.bk = list(s.fit["bones"]); s.bn = np.array([s.fit["bones"][k] for k in s.bk], float).reshape(-1, 3)
        p.tri = s.T; p.face = paint.RGB[s.mat] * np.clip(s.col / np.maximum(s.col.max(1, keepdims=True), 1e-6), 0, 1) ** .5
        s.name = name

    def look(s, name, mir=False):
        p = s.p
        return View(s.V * ([-1, 1, 1] if mir else 1), s.T, p.yaw(name), 0, p.px)

    def push(s, names, mask, sig, lam):
        """Moi dinh nhin thay trong anh duoc keo toi cho cua no tren tranh; dinh khuat di theo hang xom."""
        p = s.p; p.V = s.V; n = len(s.V); obs, wt = np.zeros((n, 3)), np.zeros(n)
        vn = np.zeros((n, 3)); T3 = s.V[s.T]; fn = np.cross(T3[:, 1] - T3[:, 0], T3[:, 2] - T3[:, 0])
        for i in range(3):
            np.add.at(vn, s.T[:, i], fn)
        vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-12
        for name in names:
            v = s.look(name); m, img = p.mine(v); t, ti, _ = p.target(name, m, "h")
            u = demons(feats(m, img), feats(t, ti), paint.WT, sig * 2, None, ((8, 40), (4, 40)))
            u = demons(feats(m, img, 1.0), feats(t, ti, 1.0), paint.WT, sig, u, ((4, 30), (2, 30)))
            tw = samp(t.astype(float), paint.GX + u[..., 0], paint.GY + u[..., 1]) > .5
            s.p.log["%s_%d" % (name, sig)] = round(float((m & tw).sum() / (m | tw).sum()), 3)
            for mir in ((0, 1) if name == "side" else (0,)):
                fl = np.array([-1, 1, 1]) if mir else 1
                if mir:
                    w = s.look(name, True); w.draw()
                else:
                    w = v
                P = s.V * fl; q = w.uv(P); ix = np.clip(q.astype(int), 0, paint.N - 1)
                vis = (w.depth[ix[:, 1], ix[:, 0]] - P @ w.d) < .012 * np.ptp(s.V[:, 1]); face = np.clip((vn * fl) @ w.d + .15, 0, 1)
                d = np.stack([samp(u[..., i], q[:, 0] - .5, q[:, 1] - .5) for i in (0, 1)], -1) / w.px
                D = (d[:, :1] * w.r - d[:, 1:] * w.u) * fl; k = vis * face * (.6 if mir else 1.0)
                obs += D * k[:, None]; wt += k
        b = obs / np.maximum(wt, 1e-6)[:, None]; k = np.minimum(wt, 1)
        M = sp.diags(k + 1e-5) + lam * s.L; out = np.zeros((n, 3))
        for i in range(3):
            if mask[i]:
                out[:, i] = cg(M, b[:, i] * k, rtol=1e-4, maxiter=250)[0]
        s.V = s.V + out
        kd = cKDTree(s.V)
        for a in ("piv", "bn"):                  # khop xuong di theo khoi quanh no
            X = getattr(s, a); dd, j = kd.query(X, k=400); w = 1 / (dd + .03) ** 2
            setattr(s, a, X + (out[j] * w[..., None]).sum(1) / w.sum(1)[:, None])

    def run(s):
        for sig, lam in ((14, 40), (9, 12), (6, 5)):
            s.push(("front", "back"), (1, 1, 0), sig, lam); s.push(("side",), (0, 0, 1), sig, lam)
        s.V = taubin(s.V, s.A, 8)
        s.V[:, 1] -= s.V[:, 1].min()
        s.p.V = s.V

    def save(s, out):
        os.makedirs(out, exist_ok=True)
        np.savez(os.path.join(out, s.name + "_raw.npz"), v=s.V, tri=s.T, g=s.G, mat=s.mat, col=s.col, fr=s.fr, w=s.W, names=s.names,
                 meta=json.dumps(dict(cat=s.p.meta["cat"], parts=s.p.meta["parts"], parents=s.p.meta["parents"], pivots={k: tuple(s.piv[i]) for i, k in enumerate(s.p.meta["parts"])},
                                      bones={k: (tuple(s.bn[2 * i]), tuple(s.bn[2 * i + 1])) for i, k in enumerate(s.bk)})))


if __name__ == "__main__":
    for n in sys.argv[3:]:
        x = Sculpt(sys.argv[1], n); x.run(); x.save(sys.argv[2])
        x.p.stage = sys.argv[2]; x.p.d = dict(x.p.d, mat=x.mat); x.p.overlay(x.V, "_sculpt")
        print("SCULPT", n, len(x.V), len(x.T), json.dumps(x.p.log, default=float), flush=True)
