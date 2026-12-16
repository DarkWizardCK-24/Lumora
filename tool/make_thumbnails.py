"""Builds the three promo thumbnails in docs/thumbnails from the screenshots in docs/screenshots.
Run after tool/capture_screenshots.ps1:  python tool/make_thumbnails.py   (needs Pillow)"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOTS, OUT, FONTS = ROOT / 'docs/screenshots', ROOT / 'docs/thumbnails', ROOT / 'assets/fonts'
W, H = 1920, 1080
INDIGO, ROYAL, INK, MUTED = (79, 70, 229), (65, 105, 225), (17, 26, 62), (100, 112, 154)


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f'Manrope-{weight}.ttf'), size)


def background():
    img = Image.new('RGB', (W, H))
    px = img.load()
    for y in range(H):
        for x in range(W):
            t = (x / W * 0.6 + y / H * 0.4)
            px[x, y] = tuple(int(a + (b - a) * t) for a, b in zip((244, 246, 255), (205, 214, 252)))
    d = ImageDraw.Draw(img)
    for gx in range(40, W, 48):          # faint dot grid
        for gy in range(40, H, 48):
            d.ellipse((gx, gy, gx + 3, gy + 3), fill=(214, 220, 245))
    return img


def screen(name, crop_title=True):
    im = Image.open(SHOTS / f'{name}.png').convert('RGB')
    w, h = im.size
    return im.crop((2, 39 if crop_title else 0, w - 2, h - 2))


def rounded(im, radius):
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *im.size), radius, fill=255)
    out = im.convert('RGBA')
    out.putalpha(mask)
    return out


def shadow(canvas, box, radius, blur=40, offset=(0, 24), alpha=70):
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(layer).rounded_rectangle((x0 + offset[0], y0 + offset[1], x1 + offset[0], y1 + offset[1]), radius, fill=(40, 40, 120, alpha))
    canvas.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))


def laptop(canvas, name, x, y, width):
    scr = screen(name)
    sw = width - 44
    scr = scr.resize((sw, int(sw * scr.height / scr.width)), Image.LANCZOS)
    bez = 22
    box = (x, y, x + width, y + scr.height + bez * 2)
    shadow(canvas, box, 34)
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle(box, 34, fill=(24, 28, 52))
    canvas.alpha_composite(rounded(scr, 14), (x + bez, y + bez))
    base = (x - 40, box[3], x + width + 40, box[3] + 20)
    d.rounded_rectangle(base, 10, fill=(196, 202, 228))
    return box[3] + 20


def phone(canvas, name, x, y, height):
    scr = screen(name)
    sh = height - 36
    scr = scr.resize((int(sh * scr.width / scr.height), sh), Image.LANCZOS)
    box = (x, y, x + scr.width + 36, y + height)
    shadow(canvas, box, 52, blur=34)
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle(box, 52, fill=(20, 24, 46))
    canvas.alpha_composite(rounded(scr, 36), (x + 18, y + 18))
    d.rounded_rectangle((x + box[2] - box[0] - 18 - 70 - 36, y + 10, x + box[2] - box[0] - 18 - 36 - 0, y + 10), 1, fill=None)
    return box


def pill(canvas, text, x, y, fill=(255, 255, 255), color=INDIGO, size=26):
    f = font(600, size)
    d = ImageDraw.Draw(canvas)
    tw = d.textlength(text, font=f)
    box = (x, y, x + tw + 44, y + size + 28)
    d.rounded_rectangle(box, (size + 28) // 2, fill=fill, outline=(205, 212, 245), width=2)
    d.text((x + 22, y + 12), text, font=f, fill=color)
    return box[2]


def logo(canvas, x, y, size):
    lg = Image.open(ROOT / 'assets/branding/icon_square.png').convert('RGBA').resize((size, size), Image.LANCZOS)
    canvas.alpha_composite(rounded(lg, size // 4), (x, y))


def kpi_chip(canvas, x, y, label, value, c1, c2):
    w, h = 250, 120
    grad = Image.new('RGB', (w, h))
    gp = grad.load()
    for i in range(w):
        for j in range(h):
            t = (i / w + j / h) / 2
            gp[i, j] = tuple(int(a + (b - a) * t) for a, b in zip(c1, c2))
    shadow(canvas, (x, y, x + w, y + h), 24, blur=18, offset=(0, 10), alpha=60)
    canvas.alpha_composite(rounded(grad, 24), (x, y))
    d = ImageDraw.Draw(canvas)
    d.text((x + 22, y + 16), label, font=font(600, 22), fill=(255, 255, 255, 220))
    d.text((x + 22, y + 48), value, font=font(700, 44), fill=(255, 255, 255))


def save(img, name):
    img.convert('RGB').save(OUT / name, optimize=True)
    print('wrote', name)


def thumb_hero():
    c = background().convert('RGBA')
    logo(c, 110, 150, 120)
    d = ImageDraw.Draw(c)
    d.text((110, 300), 'Lumora', font=font(700, 150), fill=INK)
    d.text((110, 470), 'Plan it. Book it. Tick it off.', font=font(600, 52), fill=INDIGO)
    d.text((110, 550), 'A simple learning planner: set a target,\nbook learning on the calendar and see\neach day turn green.', font=font(400, 32), fill=MUTED, spacing=10)
    kpi_chip(c, 110, 760, 'Today', '50 min', (79, 70, 229), (65, 105, 225))
    kpi_chip(c, 380, 760, 'This week', '3.5 h', (16, 185, 129), (5, 150, 105))
    kpi_chip(c, 650, 760, 'Streak', '18 days', (249, 115, 22), (234, 88, 12))
    laptop(c, 'desktop-today', 960, 250, 880)
    save(c, 'lumora-thumb-1-hero.png')


def thumb_devices():
    c = background().convert('RGBA')
    logo(c, 100, 150, 100)
    d = ImageDraw.Draw(c)
    d.text((100, 290), 'Lumora', font=font(700, 120), fill=INK)
    d.text((100, 440), 'Calendar-first learning planner', font=font(600, 36), fill=INDIGO)
    d.text((100, 510), 'Book your learning, tick it off, and see\nwhich days were done or missed.', font=font(400, 28), fill=MUTED, spacing=10)
    x = 100
    for t in ['Calendar', 'Targets', 'Checklists']:
        x = pill(c, t, x, 640, size=24) + 12
    x = 100
    for t in ['Notes & code', 'Offline-first']:
        x = pill(c, t, x, 722, size=24) + 12
    x = 100
    pill(c, 'Windows · Android', x, 804, fill=(236, 239, 255), size=24)
    laptop(c, 'desktop-calendar', 880, 200, 760)
    phone(c, 'mobile-today', 1520, 360, 600)
    save(c, 'lumora-thumb-2-devices.png')


def thumb_gallery():
    c = background().convert('RGBA')
    d = ImageDraw.Draw(c)
    d.text((W // 2, 80), 'Everything you need, nothing you don\'t', font=font(700, 64), fill=INK, anchor='mt')
    items = [('desktop-today', 'Today'), ('desktop-calendar', 'Calendar'), ('desktop-targets', 'Targets'), ('desktop-notes', 'Notes')]
    cw, ch, gap = 780, 330, 40
    x0, y0 = (W - 2 * cw - gap) // 2, 190
    for i, (name, label) in enumerate(items):
        x, y = x0 + (i % 2) * (cw + gap), y0 + (i // 2) * (ch + 100)
        im = screen(name)
        im = im.resize((cw, int(cw * im.height / im.width)), Image.LANCZOS).crop((0, 0, cw, ch))
        shadow(c, (x, y, x + cw, y + ch), 22, blur=26, offset=(0, 14), alpha=55)
        c.alpha_composite(rounded(im, 22), (x, y))
        ImageDraw.Draw(c).text((x + 6, y + ch + 18), label, font=font(700, 32), fill=INDIGO)
    save(c, 'lumora-thumb-3-gallery.png')


if __name__ == '__main__':
    thumb_hero()
    thumb_devices()
    thumb_gallery()
