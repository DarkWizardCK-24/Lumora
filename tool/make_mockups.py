"""Builds device mock-ups and thumbnails from docs/screenshots.

Usage: python tool/make_mockups.py   (needs Pillow; run screenshots first)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOTS, MOCKUPS, THUMBS = (ROOT / "docs" / n for n in ("screenshots", "mockups", "thumbnails"))
SNOW, LAVENDER, MINT = ((255, 255, 255), (222, 221, 255)), ((246, 246, 255), (199, 196, 255)), ((250, 255, 253), (190, 236, 217))
NIGHT = (40, 38, 78), (14, 14, 28)
PALE, MIST = (244, 243, 255), (181, 180, 214)
WHITE, INK, SOFT = (255, 255, 255), (30, 27, 58), (84, 86, 116)
AMBER, GREEN = (251, 191, 36), (16, 150, 108)
DEVICE = (22, 21, 38, 255)


def font(size, weight="SemiBold"):
    return ImageFont.truetype(str(ROOT / f"assets/fonts/Lexend-{weight}.ttf"), size)


def shot(name):
    return Image.open(SHOTS / f"{name}.png").convert("RGBA")


def to_width(image, width):
    return image.resize((width, round(image.height * width / image.width)), Image.LANCZOS)


def rounded(image, radius):
    mask = Image.new("L", (image.width * 2, image.height * 2))
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, mask.width - 1, mask.height - 1], radius * 2, fill=255)
    out = Image.new("RGBA", image.size)
    out.paste(image, mask=mask.resize(image.size, Image.LANCZOS))
    return out


def rim(image, radius):
    """A thin metal edge, so dark devices stand out on dark backgrounds."""
    ImageDraw.Draw(image).rounded_rectangle([0, 0, image.width - 1, image.height - 1], radius, outline=(122, 121, 150, 255), width=2)
    return image


def phone(name, width=360):
    """A phone with a status bar."""
    bezel = round(width * 0.03)
    screen = to_width(shot(name), width - 2 * bezel)
    draw = ImageDraw.Draw(screen)
    ink = WHITE if name.endswith("dark") else INK
    u = screen.width / 390
    draw.text((28 * u, 13 * u), "10:20", font=font(round(14 * u)), fill=ink)
    draw.rounded_rectangle([145 * u, 11 * u, 245 * u, 33 * u], 11 * u, fill=(12, 12, 20))
    draw.rounded_rectangle([336 * u, 17 * u, 360 * u, 28 * u], 3 * u, outline=ink, width=max(1, round(u)))
    draw.rectangle([338.5 * u, 19.5 * u, 353 * u, 25.5 * u], fill=ink)
    body = Image.new("RGBA", (width, screen.height + 2 * bezel), DEVICE)
    body.alpha_composite(rounded(screen, round(width * 0.11)), (bezel, bezel))
    return rim(rounded(body, round(width * 0.135)), round(width * 0.135))


def laptop(name, width=1100):
    """A laptop: screen, bezel and base."""
    bezel = round(width * 0.014)
    screen = to_width(shot(name), width - 2 * bezel)
    lid = Image.new("RGBA", (width, screen.height + 2 * bezel), DEVICE)
    lid.alpha_composite(rounded(screen, 8), (bezel, bezel))
    lid = rim(rounded(lid, round(width * 0.018)), round(width * 0.018))
    over, base_height = round(width * 0.07), round(width * 0.02)
    out = Image.new("RGBA", (width + 2 * over, lid.height + base_height))
    out.alpha_composite(lid, (over, 0))
    draw = ImageDraw.Draw(out)
    top = lid.height
    draw.rounded_rectangle([0, top, out.width - 1, out.height - 1], base_height * 0.7, fill=(200, 201, 214))
    draw.rectangle([0, top, out.width - 1, top + base_height // 3], fill=(232, 233, 242))
    draw.rounded_rectangle([out.width * 0.43, top, out.width * 0.57, top + base_height // 3], 4, fill=(180, 181, 198))
    return out


def background(size, colours, rings=70):
    """A diagonal gradient with faint progress rings."""
    (a, b), (w, h) = colours, size
    small = Image.new("RGB", (64, 64))
    small.putdata([tuple(round(p + (q - p) * (x + y) / 126) for p, q in zip(a, b)) for y in range(64) for x in range(64)])
    canvas = small.resize(size, Image.BICUBIC).convert("RGBA")
    layer = Image.new("RGBA", size)
    draw = ImageDraw.Draw(layer)
    for cx, cy, r, sweep in ((0.97, 0.08, 0.34, 210), (0.02, 1.0, 0.3, 150)):
        box = [w * cx - h * r, h * cy - h * r, w * cx + h * r, h * cy + h * r]
        draw.arc(box, 0, 360, fill=(255, 255, 255, rings), width=round(h * 0.05))
        draw.arc(box, -90, sweep - 90, fill=(255, 255, 255, round(rings * 1.7)), width=round(h * 0.05))
    canvas.alpha_composite(layer)
    return canvas


def place(canvas, item, x, y):
    """Pastes with a soft shadow."""
    pad = 60
    shadow = Image.new("RGBA", (item.width + 2 * pad, item.height + 2 * pad))
    shadow.paste((38, 34, 96, 95), (pad, pad), item.getchannel("A"))
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    layer = Image.new("RGBA", canvas.size)
    layer.paste(shadow, (round(x) - pad, round(y) - pad + 22))
    canvas.alpha_composite(layer)
    layer = Image.new("RGBA", canvas.size)
    layer.paste(item, (round(x), round(y)))
    canvas.alpha_composite(layer)


def brand(canvas, x, y, size, ink=INK):
    logo = Image.open(ROOT / "docs/branding/logo.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    canvas.alpha_composite(logo, (x, y))
    ImageDraw.Draw(canvas).text((x + size * 1.25, y + size / 2), "Lumora", font=font(round(size * 0.62)), fill=ink, anchor="lm")


def heading(canvas, x, y, lines, sub, size, ink=INK, soft=SOFT):
    """A big title with smaller lines below. Returns where it ends."""
    draw = ImageDraw.Draw(canvas)
    for line in lines:
        draw.text((x, y), line, font=font(size), fill=ink)
        y += size * 1.18
    y += size * 0.3
    for line in sub:
        draw.text((x, y), line, font=font(round(size * 0.4), "Regular"), fill=soft)
        y += size * 0.58
    return y


def chips(canvas, x, y, labels, dark=False):
    """Small rounded labels, one below the other."""
    draw, face = ImageDraw.Draw(canvas), font(25, "Medium")
    for label in labels:
        width = draw.textlength(label, font=face)
        layer = Image.new("RGBA", canvas.size)
        box = [x, y, x + width + 72, y + 52]
        pen = ImageDraw.Draw(layer)
        pen.rounded_rectangle(box, 26, fill=(255, 255, 255, 26 if dark else 190))
        pen.ellipse([x + 20, y + 19, x + 34, y + 33], fill=AMBER if dark else GREEN)
        canvas.alpha_composite(layer)
        draw.text((x + 48, y + 26), label, font=face, fill=PALE if dark else INK, anchor="lm")
        y += 66


def scene(out, colours, title, sub, labels, desktop, phones, dark=False):
    """A 16:9 thumbnail: words on the left, a whole laptop and phones on the right."""
    canvas = background((1920, 1080), colours, 10 if dark else 70)
    ink, soft = (PALE, MIST) if dark else (INK, SOFT)
    brand(canvas, 90, 84, 84, ink)
    end = heading(canvas, 90, 268, title, sub, 76, ink, soft)
    chips(canvas, 90, round(end + 34), labels, dark)
    lid = laptop(desktop, 1060)
    left = 1920 - 50 - lid.width
    place(canvas, lid, left, 110)
    # One phone stands at the left corner of the laptop, a second at the right.
    spots = [(left - 12, 400), (1920 - 50 - 262, 452)]
    for name, (x, y) in zip(phones, spots):
        place(canvas, phone(name, 262), x, y)
    save(canvas, THUMBS, out)


def save(canvas, folder, name):
    folder.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(folder / f"{name}.png", optimize=True)


def phone_row(names, colours, out):
    canvas = background((1800, 1000), colours)
    width, gap = 370, 50
    x = (1800 - len(names) * width - (len(names) - 1) * gap) / 2
    for i, name in enumerate(names):
        place(canvas, phone(name, width), x + i * (width + gap), 70 + (i % 2) * 40)
    save(canvas, MOCKUPS, out)


def main():
    phone_row(["mobile-today", "mobile-calendar", "mobile-target-detail", "mobile-topic"], SNOW, "phones-plan")
    phone_row(["mobile-notes", "mobile-progress", "mobile-coding", "mobile-today-dark"], LAVENDER, "phones-learn")
    for name, colours in (("today", SNOW), ("topic", LAVENDER), ("calendar", MINT), ("progress", LAVENDER)):
        canvas = background((1800, 1160), colours)
        item = laptop(f"desktop-{name}", 1400)
        place(canvas, item, (1800 - item.width) / 2, 100)
        save(canvas, MOCKUPS, f"laptop-{name}")

    scene("lumora-hero", SNOW, ["Plan it.", "Learn it.", "Tick it off."], ["An offline learning planner", "for phone, desktop and web"],
          ["A topic or two a day", "Notes, code and files", "Private and encrypted"], "desktop-today", ["mobile-today", "mobile-calendar"])
    scene("lumora-calendar", MINT, ["Every day", "turns green"], ["A calendar that shows", "what you really did"],
          ["Book your learning", "See running targets", "Notes for every day"], "desktop-calendar", ["mobile-calendar", "mobile-tasks"])
    scene("lumora-goals", LAVENDER, ["Big goals,", "small topics"], ["Lumora plans them until", "your finish date"],
          ["One or two a day", "Plan again any time", "On track or late"], "desktop-target-detail", ["mobile-target-detail", "mobile-targets"])
    scene("lumora-topic", SNOW, ["Keep it all", "in one place"], ["Every topic holds", "what you learned"],
          ["Written notes", "Code and files", "Checklist"], "desktop-topic", ["mobile-topic", "mobile-new-target"])
    scene("lumora-progress", MINT, ["Watch your", "progress"], ["Hours, streaks and", "a weekly review"],
          ["Activity map", "Time per target", "Flashcards and coding"], "desktop-progress", ["mobile-progress", "mobile-flashcards"])
    scene("lumora-dark", NIGHT, ["Light or dark,", "you choose"], ["Every page looks good", "by day and by night"],
          ["Dark mode", "Four colour themes", "Follows your device"], "desktop-today-dark", ["mobile-today-dark", "mobile-today"], dark=True)

    square = background((1080, 1080), LAVENDER)
    brand(square, 64, 56, 72)
    heading(square, 64, 158, ["Learn a little every day"], ["Private, offline and easy to use"], 62)
    lid = laptop("desktop-today", 840)
    place(square, lid, (1080 - lid.width) / 2, 352)
    place(square, phone("mobile-today", 232), 64, 530)
    place(square, phone("mobile-calendar", 232), 1080 - 64 - 232, 530)
    save(square, THUMBS, "lumora-square")


if __name__ == "__main__":
    main()
