"""Dat cach nap cho tung nhom hinh: python tools/tune_images.py [thu_muc_du_an]  roi chay --import.
Hinh dung trong canh 3D (san, hieu ung, bang mau chung): nen ASTC tren may, co ban thu nho -> nhe bon lan, khong lap lanh khi nhin xa.
Hinh nho cua giao dien (bieu tuong, chan dung, phan thuong): nen WebP 0,92, them ban thu nho -> khong rang cua khi ve o nho.
Khung va nut: nen WebP 0,92, khong can ban thu nho (ve gan dung co that)."""
import glob, os, re, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SOLID = {"compress/mode": "2", "compress/high_quality": "true", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
WEBP = {"compress/mode": "1", "compress/lossy_quality": "0.92", "detect_3d/compress_to": "0"}      # nhe bang mot phan tu, mat thuong khong thay khac
SMALL = {**WEBP, "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
RULES = [
    ("assets/ui/*.png", WEBP), ("assets/ui/kit/*.png", WEBP),
    ("assets/textures/land/floor_*.jpg", SOLID),
    ("assets/textures/land/noise.png", {"mipmaps/generate": "true", "detect_3d/compress_to": "0"}),
    ("assets/textures/vfx/*.png", SOLID),
    ("assets/textures/ib_atlas_albedo.png", SOLID),
    ("assets/ui/hero/*.png", SMALL), ("assets/ui/relic/*.png", SMALL), ("assets/ui/arena/*.png", SMALL), ("assets/ui/shop/*.png", SMALL), ("assets/ui/skill/*.png", SMALL), ("assets/ui/up/*.png", SMALL), ("assets/ui/icons/*.png", SMALL),
    ("assets/ui/icon_*.png", SMALL), ("assets/ui/face_*.png", SMALL), ("assets/ui/heart.png", SMALL),
    ("assets/ui/kit/arm_*.png", SMALL), ("assets/ui/kit/sym_*.png", SMALL), ("assets/ui/kit/node_*.png", SMALL), ("assets/ui/kit/foe_*.png", SMALL),
]
done = 0
for pattern, want in RULES:
    for path in glob.glob(os.path.join(ROOT, pattern + ".import")):
        raw = open(path, "rb").read(); text = raw.decode("utf8")
        new = text
        for key, value in want.items():
            new = re.sub(r"(?m)^" + re.escape(key) + r"=[^\r\n]*", key + "=" + value, new)
        if new != text:
            open(path, "wb").write(new.encode("utf8")); done += 1
print("da doi", done, "tep")
