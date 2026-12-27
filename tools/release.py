"""Phat hanh game cho dien thoai.
  python tools/release.py patch "ghi chu"   goi cap nhat nho, may da cai APK tu tai khi mo game
  python tools/release.py apk "ghi chu"     APK moi (tang BUILD trong game/boot/updater.gd truoc), nguoi choi cai de len ban cu
Them --built de day dung APK vua dung thu, khong dung lai. Them --dry de chi dung thu, khong day len GitHub. Tep nam o nhanh `release`, nhanh nay luon chi co mot commit.
Can: khoa ky va duong dan cong cu trong build/android.json (khong dua len git), xem docs/GAME.md.
"""
import hashlib, json, os, re, subprocess, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..")); os.chdir(ROOT)
REPO = "https://raw.githubusercontent.com/TienNguyen0301/IRON-BALANCE/release/"
APK = "Chainfall.apk"
OLD = "IronBalance.apk"                    # duong link cu, tro toi cung mot tep
LIMIT = 100 * 1024 * 1024                    # GitHub tu choi tep lon hon trong git
sys.stdout.reconfigure(encoding="utf-8")


def git(*a, data=None, check=True):
    r = subprocess.run(["git", *a], input=data, capture_output=True)
    if check and r.returncode:
        sys.exit("git %s: %s" % (a[0], r.stderr.decode(errors="replace")))
    return r.stdout.decode(errors="replace").strip()


def godot(*a, env=None):
    r = subprocess.run(["bash", "tools/godot.sh", "--headless", "--path", ".", *a], capture_output=True, env=env)
    out = (r.stdout + r.stderr).decode(errors="replace"); bad = [l for l in out.splitlines() if re.search(r"ERROR|SCRIPT", l) and "Storing" not in l]
    if r.returncode or bad:
        sys.exit("Godot loi:\n" + "\n".join([l for l in out[out.find("ERROR"):].splitlines() if l.strip() and "Storing" not in l][:20]))


def sha(b):
    return hashlib.sha256(b).hexdigest()


def frozen():
    """Nhung thu goi cap nhat khong thay duoc vi Godot doc truoc khi goi duoc gan."""
    classes = sorted(re.findall(r'"class": &"(\w+)".*?"path": "([^"]+)"', open(".godot/global_script_class_cache.cfg", encoding="utf-8").read(), re.S))
    text = lambda p: sha(open(p, "rb").read().replace(b"\r\n", b"\n"))
    return {"classes": [list(c) for c in classes], "project.godot": text("project.godot"), "updater.gd": text("game/boot/updater.gd")}


def publish(files, feed, note):
    """Gom tep thanh mot commit khong cha roi day de len nhanh release."""
    blobs = {n: git("hash-object", "-w", "--", p) if os.path.exists(p) else p for n, p in files.items()}
    blobs["update.json"] = git("hash-object", "-w", "--stdin", data=(json.dumps(feed, ensure_ascii=False, indent=1) + "\n").encode())
    tree = git("mktree", data="".join("100644 blob %s\t%s\n" % (h, n) for n, h in sorted(blobs.items())).encode())
    commit = git("commit-tree", tree, "-m", "release: %d.%d %s" % (feed["base"], feed["version"], note))
    if "--dry" in sys.argv:
        print("thu, chua day:", commit); return
    git("push", "origin", "+%s:refs/heads/release" % commit); git("fetch", "origin", "+refs/heads/release:refs/remotes/origin/release")
    print("da day nhanh release", commit[:7])


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args or args[0] not in ("apk", "patch"):
        sys.exit(__doc__)
    note = args[1] if len(args) > 1 else ""
    build = int(re.search(r"const BUILD := (\d+)", open("game/boot/updater.gd", encoding="utf-8").read())[1])
    base, info = "build/base_%d.pck" % build, "build/base_%d.json" % build
    os.makedirs("build", exist_ok=True); godot("--import")
    git("fetch", "origin", "+refs/heads/release:refs/remotes/origin/release", check=False)
    old = git("show", "origin/release:update.json", check=False); old = json.loads(old) if old else {}
    kept = dict(l.split("\t")[::-1] for l in git("ls-tree", "origin/release", check=False).splitlines()); kept = {n: v.split()[2] for n, v in kept.items()}
    if args[0] == "apk":
        if int(old.get("base", 0)) >= build:
            sys.exit("APK so %d da phat hanh: tang BUILD trong game/boot/updater.gd va version/code trong export_presets.cfg" % build)
        if "version/code=%d\n" % build not in open("export_presets.cfg").read():
            sys.exit("version/code trong export_presets.cfg phai bang BUILD = %d" % build)
        if "--built" not in sys.argv:
            godot("--export-pack", "Android", base); json.dump(frozen(), open(info, "w"))
            godot("--export-release", "Android", "build/" + APK, env=dict(os.environ, **json.load(open("build/android.json"))["env"]))
        size = os.path.getsize("build/" + APK); print("APK %.1f MB" % (size / 2**20))
        if size > LIMIT:
            sys.exit("APK qua 100 MB, GitHub khong nhan trong git")
        publish({APK: "build/" + APK, OLD: "build/" + APK}, {"base": build, "version": 0, "apk": REPO + APK, "note": note}, note)
        return
    if int(old.get("base", 0)) != build or not os.path.exists(base):
        sys.exit("Khong co goi goc cua APK so %d (%s)" % (build, base))
    was, now = json.load(open(info)), frozen(); diff = [k for k in now if now[k] != was[k]]
    if diff:
        sys.exit("Doi %s thi goi cap nhat khong du, phai xuat APK moi" % ", ".join(diff))
    v = int(old["version"]) + 1; name = "patch_%d_%d.pck" % (build, v); path = "build/" + name
    godot("--export-patch", "Android", path, "--patches", base)
    data = open(path, "rb").read(); print("goi %s: %.2f MB" % (name, len(data) / 2**20))
    files = {APK: kept[APK], OLD: kept[APK], name: path}
    before = "patch_%d_%d.pck" % (build, v - 1)            # giu ban truoc cho may dang doc update.json cu
    if before in kept:
        files[before] = kept[before]
    publish(files, {"base": build, "version": v, "url": REPO + name, "sha256": sha(data), "size": len(data), "apk": REPO + APK, "note": note}, note)


main()
