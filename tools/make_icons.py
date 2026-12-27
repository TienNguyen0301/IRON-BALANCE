"""Icon thich ung cua Android va hinh mo dau, tu app_icon va logo: python tools/make_icons.py"""
import os
from PIL import Image, ImageDraw, ImageFilter
U = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ui")
icon = Image.open(os.path.join(U, "app_icon.jpg")).convert("RGB")
# Android chi chac chan hien vong tron 264 px o giua tam 432 px: hinh nam gon trong do, nen la chinh hinh do lam mo
size = 300; m = Image.new("L", (size, size), 0); ImageDraw.Draw(m).rounded_rectangle((6, 6, size - 7, size - 7), 70, fill=255); m = m.filter(ImageFilter.GaussianBlur(5))
fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0)); fg.paste(icon.resize((size, size), Image.LANCZOS), (66, 66), m); fg.save(os.path.join(U, "launcher_fg.png"))
bg = icon.resize((432, 432), Image.LANCZOS).filter(ImageFilter.GaussianBlur(40)).point(lambda v: int(v * .45)); bg.save(os.path.join(U, "launcher_bg.png"))
icon.resize((192, 192), Image.LANCZOS).save(os.path.join(U, "launcher_192.png"))
logo = Image.open(os.path.join(U, "logo.png")).convert("RGBA"); logo.thumbnail((760, 760), Image.LANCZOS)
s = Image.new("RGBA", (1080, 1080), (27, 23, 26, 255)); s.alpha_composite(logo, ((1080 - logo.width) // 2, (1080 - logo.height) // 2)); s.convert("RGB").save(os.path.join(U, "splash.png"))
