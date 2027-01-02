"""Builds device mock-ups and thumbnails from docs/screenshots.

Usage: python tool/make_mockups.py   (needs Pillow; run screenshots first)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOTS, MOCKUPS, THUMBS = (ROOT / "docs" / n for n in ("screenshots", "mockups", "thumbnails"))
INDIGO, VIOLET, GREEN = ((79, 70, 229), (39, 35, 103)), ((147, 51, 234), (66, 26, 102)), ((5, 150, 105), (12, 67, 55))
MINT, WHITE, SOFT = (94, 234, 181), (255, 255, 255), (214, 211, 240)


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


def phone(name, width=360):
    """A phone with a status bar."""
    bezel = round(width * 0.03)
    screen = to_width(shot(name), width - 2 * bezel)
    draw = ImageDraw.Draw(screen)
    ink = WHITE if name.endswith("dark") else (27, 26, 58)
    u = screen.width / 390
    draw.text((28 * u, 13 * u), "10:20", font=font(round(14 * u)), fill=ink)
    draw.rounded_rectangle([145 * u, 11 * u, 245 * u, 33 * u], 11 * u, fill=(12, 12, 20))
    draw.rounded_rectangle([336 * u, 17 * u, 360 * u, 28 * u], 3 * u, outline=ink, width=max(1, round(u)))
    draw.rectangle([338.5 * u, 19.5 * u, 353 * u, 25.5 * u], fill=ink)
    body = Image.new("RGBA", (width, screen.height + 2 * bezel), (17, 16, 32, 255))
    body.alpha_composite(rounded(screen, round(width * 0.11)), (bezel, bezel))
    return rounded(body, round(width * 0.135))


def laptop(name, width=1100):
    """A laptop: screen, bezel and base."""
    bezel = round(width * 0.014)
    screen = to_width(shot(name), width - 2 * bezel)
    lid = Image.new("RGBA", (width, screen.height + 2 * bezel), (17, 16, 32, 255))
    lid.alpha_composite(rounded(screen, 8), (bezel, bezel))
    lid = rounded(lid, round(width * 0.018))
    over, base_height = round(width * 0.07), round(width * 0.02)
    out = Image.new("RGBA", (width + 2 * over, lid.height + base_height))
    out.alpha_composite(lid, (over, 0))
    draw = ImageDraw.Draw(out)
    top = lid.height
    draw.rounded_rectangle([0, top, out.width - 1, out.height - 1], base_height * 0.7, fill=(200, 200, 218))
    draw.rectangle([0, top, out.width - 1, top + base_height // 3], fill=(226, 226, 238))
    draw.rounded_rectangle([out.width * 0.43, top, out.width * 0.57, top + base_height // 3], 4, fill=(184, 184, 204))
    return out


def background(size, colours):
    """A diagonal gradient with faint progress rings."""
    (a, b), (w, h) = colours, size
    small = Image.new("RGB", (64, 64))
    small.putdata([tuple(round(p + (q - p) * (x + y) / 126) for p, q in zip(a, b)) for y in range(64) for x in range(64)])
    canvas = small.resize(size, Image.BICUBIC).convert("RGBA")
    layer = Image.new("RGBA", size)
    draw = ImageDraw.Draw(layer)
    for cx, cy, r, sweep in ((0.97, 0.08, 0.34, 210), (0.02, 1.0, 0.3, 150)):
        box = [w * cx - h * r, h * cy - h * r, w * cx + h * r, h * cy + h * r]
        draw.arc(box, 0, 360, fill=(255, 255, 255, 14), width=round(h * 0.05))
        draw.arc(box, -90, sweep - 90, fill=(*MINT, 40), width=round(h * 0.05))
    canvas.alpha_composite(layer)
    return canvas


def place(canvas, item, x, y):
    """Pastes with a soft shadow."""
    pad = 60
    shadow = Image.new("RGBA", (item.width + 2 * pad, item.height + 2 * pad))
    shadow.paste((8, 6, 30, 130), (pad, pad), item.getchannel("A"))
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    layer = Image.new("RGBA", canvas.size)
    layer.paste(shadow, (round(x) - pad, round(y) - pad + 22))
    canvas.alpha_composite(layer)
    layer = Image.new("RGBA", canvas.size)
    layer.paste(item, (round(x), round(y)))
    canvas.alpha_composite(layer)


def brand(canvas, x, y, size):
    logo = Image.open(ROOT / "docs/branding/logo.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    canvas.alpha_composite(logo, (x, y))
    ImageDraw.Draw(canvas).text((x + size * 1.25, y + size / 2), "Lumora", font=font(round(size * 0.62)), fill=WHITE, anchor="lm")


def heading(canvas, x, y, lines, sub, size):
    draw = ImageDraw.Draw(canvas)
    for line in lines:
        draw.text((x, y), line, font=font(size), fill=WHITE)
        y += size * 1.2
    y += size * 0.3
    for line in sub:
        draw.text((x, y), line, font=font(round(size * 0.42), "Regular"), fill=SOFT)
        y += size * 0.62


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
    phone_row(["mobile-today", "mobile-calendar", "mobile-target-detail", "mobile-tasks"], INDIGO, "phones-plan")
    phone_row(["mobile-notes", "mobile-progress", "mobile-coding", "mobile-today-dark"], VIOLET, "phones-learn")
    for name, colours in (("today", INDIGO), ("calendar", GREEN), ("progress", VIOLET)):
        canvas = background((1800, 1160), colours)
        item = laptop(f"desktop-{name}", 1400)
        place(canvas, item, (1800 - item.width) / 2, 100)
        save(canvas, MOCKUPS, f"laptop-{name}")

    hero = background((1920, 1080), INDIGO)
    brand(hero, 90, 90, 84)
    heading(hero, 90, 330, ["Plan it.", "Learn it.", "Tick it off."], ["An offline learning planner", "for phone, desktop and web"], 74)
    place(hero, laptop("desktop-today", 1180), 690, 130)
    place(hero, phone("mobile-today", 310), 600, 372)
    save(hero, THUMBS, "lumora-hero")

    thumb = background((1280, 720), GREEN)
    brand(thumb, 60, 60, 60)
    heading(thumb, 60, 220, ["Every day", "turns green"], ["A calendar that shows", "what you really did"], 58)
    place(thumb, laptop("desktop-calendar", 800), 500, 120)
    save(thumb, THUMBS, "lumora-calendar")

    thumb = background((1280, 720), VIOLET)
    brand(thumb, 60, 60, 60)
    heading(thumb, 60, 220, ["Goals with", "a forecast"], ["Milestones, checklists", "and a finish date"], 58)
    place(thumb, phone("mobile-target-detail", 290), 640, 60)
    place(thumb, phone("mobile-progress", 290), 950, 100)
    save(thumb, THUMBS, "lumora-goals")

    square = background((1080, 1080), INDIGO)
    brand(square, 70, 70, 72)
    heading(square, 70, 180, ["Learn a little every day"], ["Private, offline and easy to use"], 56)
    for i, name in enumerate(("mobile-calendar", "mobile-today", "mobile-tasks")):
        place(square, phone(name, 320), 40 + i * 340, 400 if i == 1 else 450)
    save(square, THUMBS, "lumora-square")


if __name__ == "__main__":
    main()
