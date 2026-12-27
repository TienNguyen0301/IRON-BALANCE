"""Nen sanh: canh quang truong lam mo va toi di, giua sang nhe, de nhan vat dung truoc noi bat."""
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

src = Image.open("assets/ui/bg_market.jpg").convert("RGB")
w, h = src.size
im = src.filter(ImageFilter.GaussianBlur(9))
im = ImageEnhance.Color(im).enhance(0.75)
im = ImageEnhance.Brightness(im).enhance(0.62)
im = ImageChops.multiply(im, Image.new("RGB", (w, h), (190, 205, 255)))      # nga xanh dem, de mau am cua nguoi tach ra
glow = Image.new("L", (w, h), 0)
d = ImageDraw.Draw(glow)
d.ellipse((w * 0.14, h * 0.34, w * 0.86, h * 0.82), fill=150)                # quang sang sau lung
glow = glow.filter(ImageFilter.GaussianBlur(150))
im = ImageChops.add(im, Image.composite(Image.new("RGB", (w, h), (62, 104, 122)), Image.new("RGB", (w, h)), glow))
edge = Image.new("L", (w, h), 90)
ImageDraw.Draw(edge).ellipse((-w * 0.10, h * 0.10, w * 1.10, h * 0.95), fill=255)
edge = edge.filter(ImageFilter.GaussianBlur(170))
im = ImageChops.multiply(im, Image.merge("RGB", (edge,) * 3))
im.save("assets/ui/bg_lobby.jpg", quality=90)
