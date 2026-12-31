"""Logo, app icon and start picture. python draw_brand.py <rider outline png, black on white> <out dir>
The outline comes from the game: godot --path . -- shots <dir> golden brand"""
import sys, math, os, subprocess, tempfile, shutil
from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageFilter, ImageChops
SRC, OUT = sys.argv[1:3]
FONTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'fonts')
CREAM, INK, RED, DEEP = (244, 238, 224), (20, 21, 24), (200, 24, 30), (150, 14, 22)

def oswald(px):
    f = ImageFont.truetype(FONTS + '/Oswald.ttf', px); f.set_variation_by_axes([700]); return f

marker = lambda px: ImageFont.truetype(FONTS + '/PermanentMarker.ttf', px)

def rider(h, turn):
    """Alpha mask of the rider, turned nose up, cut to its edges."""
    a = ImageOps.invert(Image.open(SRC).convert('L')); a = a.crop(a.getbbox())
    a = ImageOps.expand(a, 300).rotate(turn, Image.BICUBIC); a = a.crop(a.getbbox())
    return a.resize((round(a.width * h / a.height), h), Image.LANCZOS)

def fill(im, mask, at, col):
    im.paste(Image.new('RGBA', mask.size, col + (255,)), at, mask)

def text_mask(t, font, track=0, turn=0):
    w = sum(font.getlength(c) for c in t) + track * (len(t) - 1); m = Image.new('L', (int(w) + 200, font.size * 2), 0)
    d = ImageDraw.Draw(m); x = 100
    for c in t: d.text((x, font.size * .3), c, 255, font); x += font.getlength(c) + track
    if turn: m = m.rotate(turn, Image.BICUBIC, expand=True)
    return m.crop(m.getbbox())

def grow(mask, px):
    m = ImageOps.expand(mask, px * 2)
    return m.filter(ImageFilter.GaussianBlur(px * .6)).point(lambda v: min(255, max(0, (v - 18) * 9)))

def logo():
    """A street nameplate with a tag across it. The rider goes along its top edge."""
    im = Image.new('RGBA', (3260, 2150), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = 60, 1010, 3140, 1850
    d.rounded_rectangle((x0, y0, x1, y1), 46, INK + (255,)); d.rounded_rectangle((x0 + 22, y0 + 22, x1 - 22, y1 - 22), 30, CREAM + (255,))
    d.rounded_rectangle((x0 + 58, y0 + 58, x1 - 58, y1 - 58), 12, outline=INK + (255,), width=12)
    for x in (x0 + 128, x1 - 128):
        for y in (y0 + 128, y1 - 128): d.ellipse((x - 21, y - 21, x + 21, y + 21), INK + (255,))
    t = text_mask('LONDON', oswald(700), 58); t = t.resize((2560, 560), Image.LANCZOS); fill(im, t, (320, y0 + 140), INK)
    tag = text_mask('Street Culture', marker(430), 0, 4.5); k = 2420 / tag.width; tag = tag.resize((2420, round(tag.height * k)), Image.LANCZOS)
    at = (640, 1520); g = grow(tag, 15); fill(im, g, (at[0] - 30, at[1] - 30), CREAM); fill(im, tag, at, RED)
    r = rider(860, 17); fill(im, r, (400, y0 - r.height + 12), CREAM)
    return im.crop(im.getbbox())

def icon():
    """The rider in front of a clock face."""
    N = 2048; im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); body = Image.new('RGBA', (N, N), RED + (255,)); d = ImageDraw.Draw(body)
    cx, cy, R = 1024, 960, 800
    d.ellipse((cx - R - 46, cy - R - 46, cx + R + 46, cy + R + 46), INK + (255,)); d.ellipse((cx - R, cy - R, cx + R, cy + R), CREAM + (255,))
    for i in range(60):
        if 24 < i < 40: continue      # the ground and the back wheel are here
        a = math.tau * i / 60; big = i % 5 == 0; r0 = R - (112 if big else 58); w = 26 if big else 9
        d.line([(cx + r * math.sin(a), cy - r * math.cos(a)) for r in (r0, R - 26)], INK + (255,), w)
    d.rectangle((0, 1716, N, N), INK + (255,)); d.rectangle((0, 1680, N, 1718), CREAM + (255,))
    r = rider(1390, 17); fill(body, r, (cx - r.width // 2 + 20, 1682 - r.height + 6), INK)
    # Apple's grid: the shape fills 824 of 1024 px
    m = Image.new('L', (N, N), 0); a = 200; n = 5.0; h = (N - 2 * a) / 2; pts = []
    for i in range(720):
        t = math.tau * i / 720; c, s = math.cos(t), math.sin(t)
        pts.append((N / 2 + h * math.copysign(abs(c) ** (2 / n), c), N / 2 + h * math.copysign(abs(s) ** (2 / n), s)))
    ImageDraw.Draw(m).polygon(pts, fill=255)
    sc = 2 * h / N; body = body.resize((int(2 * h), int(2 * h)), Image.LANCZOS); full = Image.new('RGBA', (N, N), RED + (255,)); e = ImageDraw.Draw(full)
    e.rectangle((0, a + 1680 * sc, N, N), CREAM + (255,)); e.rectangle((0, a + 1717 * sc, N, N), INK + (255,)); full.paste(body.crop((0, 0, body.width, body.height - 4)), (a, a))
    sh = Image.new('L', (N, N), 0); sh.paste(m.point(lambda v: v * 35 // 100), (0, 20)); sh = sh.filter(ImageFilter.GaussianBlur(20)); im.paste((0, 0, 0, 255), (0, 0), sh)
    im.paste(full, (0, 0), m)
    return im.resize((1024, 1024), Image.LANCZOS)

os.makedirs(OUT, exist_ok=True)
L = logo(); L.resize((1600, round(L.height * 1600 / L.width)), Image.LANCZOS).save(OUT + '/logo.png', optimize=True)
B = Image.new('RGBA', (1440, 900), (8, 8, 9, 255)); s = L.resize((620, round(L.height * 620 / L.width)), Image.LANCZOS); B.alpha_composite(s, ((1440 - s.width) // 2, (900 - s.height) // 2 - 20)); B.convert('RGB').save(OUT + '/start.png', optimize=True)
I = icon(); I.save(OUT + '/icon.png', optimize=True)
tmp = tempfile.mkdtemp(); st = tmp + '/i.iconset'; os.mkdir(st)
for p in (16, 32, 128, 256, 512):
    for k in (1, 2): I.resize((p * k, p * k), Image.LANCZOS).save(f'{st}/icon_{p}x{p}{"@2x" if k == 2 else ""}.png')
subprocess.run(['iconutil', '-c', 'icns', st, '-o', OUT + '/icon.icns'], check=True); shutil.rmtree(tmp)
