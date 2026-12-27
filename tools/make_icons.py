"""Icon ung dung va hinh mo dau, tu chan dung An, bua doi trong va logo: python tools/make_icons.py"""
import os
from PIL import Image, ImageDraw, ImageFilter
U = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui")
at = lambda n: Image.open(os.path.join(U, n)).convert("RGBA")


def cut(im, w):
    im = im.crop(im.getchannel("A").getbbox())
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


def back(n):
    """Nen: quang lua cam toa ra tu giua, vien toi."""
    im = Image.new("RGBA", (n, n), (22, 30, 44, 255))
    glow = Image.new("RGBA", (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(glow)
    for r, c in ((.50, (24, 84, 96, 255)), (.38, (214, 110, 26, 255)), (.24, (255, 188, 70, 255))):
        d.ellipse([n * (.5 - r), n * (.5 - r), n * (.5 + r), n * (.5 + r)], fill=c)
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(n * .075)))
    return im


def shade(im, r):
    """Vien toi quanh hinh de tach khoi nen."""
    a = im.getchannel("A").filter(ImageFilter.MaxFilter(r)).filter(ImageFilter.GaussianBlur(2))
    out = Image.new("RGBA", im.size, (18, 14, 18, 255)); out.putalpha(a); out.alpha_composite(im)
    return out


def hammer():
    """Rieng cay bua va doan xich cua logo, bo chu o duoi."""
    im = at("logo.png"); w, h = im.size
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon([(w * x, h * y) for x, y in ((.36, .33), (.36, .0), (.90, 0), (.92, .30), (.905, .36), (.84, .425), (.74, .445), (.69, .385), (.655, .33), (.655, .22), (.50, .33))], fill=255)
    a = Image.composite(im.getchannel("A"), Image.new("L", im.size, 0), mask); im.putalpha(a)
    return im


def front(n, k):
    """An va cay bua quang qua dau, nam gon trong phan k cua khung (Android cat vien icon thanh hinh tron)."""
    im = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    arm = shade(cut(hammer(), 720), 9)
    im.alpha_composite(arm, (930 - arm.width, 128))
    who = shade(cut(at("hero/an.png"), 840), 13)
    im.alpha_composite(who, (-10, 1024 - who.height + 70))
    m = round(n * k); out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    out.alpha_composite(im.resize((m, m), Image.LANCZOS), ((n - m) // 2, n - m if k > .9 else (n - m) // 2))
    return out


big = back(512); big.alpha_composite(front(512, 1.0)); big.convert("RGB").save(os.path.join(U, "app_icon.jpg"), quality=93)
big.resize((192, 192), Image.LANCZOS).save(os.path.join(U, "launcher_192.png"))
back(432).save(os.path.join(U, "launcher_bg.png")); front(432, .70).save(os.path.join(U, "launcher_fg.png"))
logo = cut(at("logo.png"), 760)
s = Image.new("RGBA", (1080, 1080), (27, 23, 26, 255)); s.alpha_composite(logo, ((1080 - logo.width) // 2, (1080 - logo.height) // 2)); s.convert("RGB").save(os.path.join(U, "splash.png"))
