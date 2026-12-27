"""Tong hop tieng dong cho ban thu: python tools/make_sfx.py  -> assets/audio/*.wav (tu tao, khong dung am thanh cua ai)."""
import os, wave
import numpy as np
R = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(7)
t = lambda d: np.arange(int(R * d)) / R
noise = lambda d: rng.uniform(-1, 1, int(R * d))
def low(x, k):
    c = np.ones(k) / k
    return np.convolve(x, c, "same")
def metal(d, f, dec, parts=((1, 1), (2.76, .6), (5.4, .35), (8.9, .2))):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-x * dec * (1 + .4 * m)) for m, a in parts)
def thump(d, f0, f1, dec):
    x = t(d); f = f1 + (f0 - f1) * np.exp(-x * 18); return np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x * dec)
def mix(d, *layers):
    o = np.zeros(int(R * d))
    for at, x in layers:
        i = int(at * R); n = min(len(x), len(o) - i); o[i:i + n] += x[:n]
    return o
def body(x, drive=3.0):
    """Bop meo nhe tieng tram de sinh hoa am: loa dien thoai khong phat duoc duoi ~350 Hz."""
    return np.tanh(x * drive) / np.tanh(drive)
def crack(d, dec, k=2):
    """Tieng nut khoang 0,5-4 kHz: on trang tru di phan tram cua no."""
    x = noise(d); x = low(x, k); return (x - low(x, 40)) * np.exp(-t(d) * dec)
def save(name, x, vol=.8):
    x = x / np.abs(x).max() * vol; n = int(R * .008); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
os.makedirs(OUT, exist_ok=True)
save("ready", mix(.5, (0, .5 * metal(.12, 900, 30)), (.07, metal(.42, 620, 9)), (.07, .4 * noise(.02))), .9)
save("drop", mix(.3, *[(i * .035, .6 * metal(.08, 700 + 90 * (i % 3), 40)) for i in range(6)]), .4)
save("strike", body(mix(.9, (0, 1.1 * thump(.9, 165, 48, 6)), (0, 1.3 * crack(.3, 15)), (0, .9 * thump(.16, 900, 420, 22)), (.01, .55 * metal(.8, 430, 6)), (.012, .3 * metal(.5, 655, 9))), 1.6), .78)
save("miss", body(mix(.5, (0, .7 * thump(.5, 130, 60, 9)), (0, .9 * crack(.3, 13, 4)), (0, .5 * thump(.14, 620, 300, 20))), 1.5), .6)
save("hurt", mix(.3, (0, .7 * metal(.25, 430, 18)), (0, .6 * low(noise(.12), 4) * np.exp(-t(.12) * 30))), .62)
save("creak", low(np.sign(np.sin(2 * np.pi * np.cumsum(70 + 25 * np.sin(2 * np.pi * 2.3 * t(.6))) / R)) * noise(.6), 5) * np.sin(np.pi * t(.6) / .6) + .15 * metal(.6, 310, 5), .5)
save("snap", mix(.8, (0, noise(.03)), (.01, metal(.6, 1150, 8)), (.1, .5 * metal(.3, 760, 14)), (.2, .5 * metal(.3, 560, 14)), (.05, .7 * thump(.6, 200, 60, 9))), .9)
save("repair", mix(.6, (0, .7 * metal(.15, 820, 22)), (.17, .7 * metal(.15, 900, 22)), (.34, metal(.25, 1080, 14))), .6)
save("gate", body(mix(.8, (0, thump(.8, 125, 46, 7)), (0, 1.0 * crack(.35, 11, 4)), (0, .8 * thump(.3, 520, 260, 13)), (.09, .5 * thump(.3, 430, 240, 12)), (.01, .3 * metal(.6, 350, 7))), 1.7), .8)
save("brake", mix(.16, (0, .6 * metal(.14, 380, 32)), (0, .5 * low(noise(.05), 5))), .55)
save("deny", mix(.22, (0, .7 * np.sign(np.sin(2 * np.pi * 330 * t(.07))) * np.exp(-t(.07) * 22)), (.09, .7 * np.sign(np.sin(2 * np.pi * 247 * t(.11))) * np.exp(-t(.11) * 18)), (0, .5 * crack(.05, 60))), .42)
save("tap", .6 * metal(.07, 760, 60), .42)
horn = lambda f, d: sum(np.sin(2 * np.pi * f * k * t(d)) / k ** 1.3 for k in range(1, 6)) * np.minimum(1, t(d) * 14) * np.minimum(1, (d - t(d)) * 8)
save("wave", mix(.95, (0, horn(147, .4)), (.36, horn(196, .58))), .5)
save("win", mix(1.7, (0, horn(196, .28)), (.24, horn(247, .28)), (.48, horn(294, .3)), (.74, horn(392, .9))), .55)
save("lose", mix(1.7, (0, horn(196, .45)), (.42, horn(156, .45)), (.84, horn(117, .85))), .55)
# bay moi, trum, canh bao, the
save("stab", mix(.5, *[(i * .018, .7 * metal(.3, 980 + 130 * i, 16)) for i in range(4)], (0, .6 * low(noise(.15), 3) * np.exp(-t(.15) * 26)), (0, .8 * thump(.3, 170, 70, 14))), .8)
save("fling", body(mix(.8, (0, .8 * thump(.6, 90, 170, 7)), (0, 2.2 * (lambda q: q - low(q, 40))(low(noise(.5), 5)) * np.sin(np.pi * t(.5) / .5) ** 2), (.03, .5 * metal(.5, 480, 9))), 1.4), .5)
save("bolt", mix(.7, (0, np.sin(2 * np.pi * np.cumsum(420 * np.exp(-t(.35) * 7) + 90) / R) * np.exp(-t(.35) * 9)), (0, .6 * low(noise(.3), 2) * np.exp(-t(.3) * 20)), (.12, .6 * thump(.4, 220, 80, 12))), .85)
gr = lambda d, f: low(sum(np.sign(np.sin(2 * np.pi * np.cumsum(f * m * (1 + .12 * np.sin(2 * np.pi * 7 * t(d)))) / R)) / m for m in (1, 1.5, 2.02)), 9)
save("roar", (1.0 * gr(1.1, 62 - 14 * t(1.1)) + .5 * gr(1.1, 205 - 45 * t(1.1)) + 1.1 * low(noise(1.1), 5)) * np.minimum(1, t(1.1) * 9) * np.exp(-t(1.1) * 2.6), .85)
save("warn", mix(.9, *[(i * .28, horn(233 if i % 2 == 0 else 220, .24)) for i in range(3)]), .5)
save("card", mix(.7, (0, metal(.4, 520, 9)), (.09, metal(.4, 660, 9)), (.18, metal(.5, 780, 8))), .45)
save("coin", mix(.5, (0, metal(.2, 1500, 18)), (.07, metal(.4, 2000, 12))), .4)


# --- nhac nen: ba vong lap ngan, tong hop tu trong, day tram, kim loai. Bat dau va ket thuc cung mot nhip nen lap khong ho.
def music(name, bpm, bars, chords, drums, lead, tone):
    beat = 60 / bpm; n = int(R * beat * 4 * bars); o = np.zeros(n)
    def put(at, x, v):
        i = int(at * beat * R) % n; idx = (i + np.arange(len(x))) % n; np.add.at(o, idx, x * v)
    hz = lambda k: 55 * 2 ** (k / 12)
    def string(f, d, a=.12):
        x = t(d); w = sum(np.sin(2 * np.pi * f * h * x * (1 + .0008 * h)) / h ** tone for h in range(1, 7)); return w * np.minimum(1, x / a) * np.minimum(1, (d - x) / .25)
    def pluck(f, d=.9):
        x = t(d); return sum(np.sin(2 * np.pi * f * h * x) * np.exp(-x * (3 + 1.1 * h)) / h ** .55 for h in range(1, 9)) * .8
    for b in range(bars):
        root, kind = chords[b % len(chords)]
        for k in (0, 7, 12, 12 + kind):
            put(b * 4, string(hz(root + 12 + k), beat * 4 + .2), .055)
        for q in range(4):
            put(b * 4 + q, pluck(hz(root), 1.0), .30 if q % 2 == 0 else .18)
            put(b * 4 + q + .5, pluck(hz(root + (7 if q % 2 else 12)), .6), .12)
        for at, kind2 in drums:
            if kind2 == "k": put(b * 4 + at, thump(.4, 120, 45, 10), .55)
            if kind2 == "s": put(b * 4 + at, low(noise(.18), 3) * np.exp(-t(.18) * 22), .22)
            if kind2 == "a": put(b * 4 + at, metal(.5, 520, 9), .10)
            if kind2 == "h": put(b * 4 + at, noise(.04) * np.exp(-t(.04) * 90), .06)
        for at, k in lead[b % len(lead)]:
            put(b * 4 + at, pluck(hz(root + 24 + k), 1.4), .24)
            put(b * 4 + at, pluck(hz(root + 36 + k), .9), .09)
    o = np.tanh(o * 1.3); o = o / np.abs(o).max() * .6
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((o * 32767).astype("<i2").tobytes())
Am, F, G, Dm, E_ = (0, 3), (-4, 4), (-2, 4), (5, 3), (7, 4)
music("music_menu", 76, 8, [Am, F, G, Am, Dm, Am, E_, Am], [(0, "k"), (2, "a")], [[(0, 0), (1.5, 3), (3, 7)], [(0, 12), (2, 7)], [(1, 4), (2.5, 7)], [(0, 7), (2, 3)]], 1.7)
music("music_battle", 112, 12, [Am, Am, F, G, Am, Am, Dm, E_], [(0, "k"), (1, "s"), (1.5, "k"), (2, "k"), (3, "s"), (3.5, "a"), (.5, "h"), (2.5, "h")], [[(0, 0), (.75, 3), (1.5, 7), (3, 3)], [(0, 7), (1.5, 5), (2.5, 3)], [], [(0, 4), (1, 7), (2, 12)]], 1.4)
music("music_boss", 132, 12, [Am, (1, 4), Am, G, Am, (1, 4), Dm, E_], [(0, "k"), (.5, "k"), (1, "s"), (1.75, "k"), (2, "k"), (2.5, "a"), (3, "s"), (3.5, "s"), (.25, "h"), (1.25, "h"), (2.25, "h"), (3.25, "h")], [[(0, 0), (.5, 1), (1, 0), (2, 7)], [(0, 7), (1, 4), (2, 0), (3, 4)], [(0, 12), (1.5, 8), (3, 7)], [(0, 7), (.5, 5), (1, 3), (1.5, 1)]], 1.1)
print(len([f for f in os.listdir(OUT) if f.endswith(".wav")]), "tep")
