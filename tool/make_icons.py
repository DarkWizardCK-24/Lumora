"""Draws the Lumora logo and writes the launcher icons of every platform.

The mark: an open book (learning), a progress ring rising from it like a sun
(the daily goal) and a tick inside the ring (learning that is done).

Usage: python tool/make_icons.py   (needs Pillow)
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TOP, BOTTOM = (109, 76, 255), (45, 27, 130)
MINT, MINT_DEEP, AMBER = (110, 243, 190), (38, 208, 150), (255, 201, 92)
WHITE, PAGE = (255, 255, 255), (221, 214, 255)
GRID = 1024
WORK = 2048  # drawn large, then scaled down for smooth edges


def px(value):
    return value * WORK / GRID


def blend(a, b, t):
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


def gradient(a, b):
    """Diagonal, from the top left to the bottom right."""
    small = Image.new("RGB", (128, 128))
    small.putdata([blend(a, b, (x * 0.4 + y * 0.6) / 127) for y in range(128) for x in range(128)])
    return small.resize((WORK, WORK), Image.BICUBIC).convert("RGBA")


def bezier(p0, p1, p2, p3, steps=40):
    for i in range(steps + 1):
        t, u = i / steps, 1 - i / steps
        yield tuple(px(u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d) for a, b, c, d in zip(p0, p1, p2, p3))


def stroke(draw, points, width, fill):
    """A polyline with round ends and corners."""
    points = [(px(x), px(y)) for x, y in points]
    draw.line(points, fill=fill, width=round(px(width)), joint="curve")
    r = px(width) / 2
    for x, y in points:
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def book(draw, left, right):
    """Two curved pages that meet at the spine."""
    page = [
        *bezier((498, 716), (430, 652), (320, 634), (206, 646)),
        *bezier((206, 646), (190, 648), (182, 658), (182, 672)),
        *bezier((182, 672), (182, 720), (182, 760), (182, 800)),
        *bezier((182, 800), (182, 818), (192, 826), (208, 825)),
        *bezier((208, 825), (320, 816), (424, 834), (498, 890)),
    ]
    draw.polygon(page, fill=left)
    draw.polygon([(WORK - x, y) for x, y in page], fill=right)


def mark(mono=False, small=False):
    """The mark on a transparent square. `small` drops detail for tiny icons."""
    layer = Image.new("RGBA", (WORK, WORK))
    draw = ImageDraw.Draw(layer)
    cx, cy, radius, width = 512, 392, 208, 76 if small else 62
    box = [px(cx - radius), px(cy - radius), px(cx + radius), px(cy + radius)]

    def dot(angle_x, angle_y, r, fill):
        draw.ellipse([px(angle_x - r), px(angle_y - r), px(angle_x + r), px(angle_y + r)], fill=fill)

    if not small:
        draw.arc(box, 0, 360, fill=(255, 255, 255, 110 if mono else 52), width=round(px(width)))
    ring = Image.new("L", (WORK, WORK))
    ring_draw = ImageDraw.Draw(ring)
    ring_draw.arc(box, -90, 270 if small else 180, fill=255, width=round(px(width)))
    middle, half = radius - width / 2, width / 2
    if not small:
        ring_draw.ellipse([px(cx - half), px(cy - middle - half), px(cx + half), px(cy - middle + half)], fill=255)
    layer.paste(Image.new("RGBA", layer.size, WHITE) if mono else gradient(MINT, MINT_DEEP), mask=ring)
    if not small:
        dot(cx - middle, cy, 52, WHITE if mono else AMBER)

    stroke(draw, [(428, 396), (488, 456), (592, 342)], 68 if small else 56, WHITE)
    book(draw, WHITE, (255, 255, 255, 190) if mono else PAGE)
    return layer


def rounded_mask(radius):
    mask = Image.new("L", (WORK, WORK))
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, WORK - 1, WORK - 1], px(radius), fill=255)
    return mask


def tile(small=False):
    """The mark on its background, filling the whole square."""
    base = gradient(TOP, BOTTOM)
    glow = Image.new("RGBA", base.size, (*AMBER, 0))
    spot = Image.new("L", base.size)
    ImageDraw.Draw(spot).ellipse([px(252), px(132), px(772), px(652)], fill=50)
    glow.putalpha(spot.filter(ImageFilter.GaussianBlur(px(90))))
    base.alpha_composite(glow)
    symbol = mark(small=small)
    shadow = Image.new("RGBA", base.size, (20, 8, 70, 0))
    shade = symbol.getchannel("A").point(lambda a: a * 0.38).filter(ImageFilter.GaussianBlur(px(16)))
    shadow.putalpha(ImageChops.offset(shade, 0, round(px(14))))
    base.alpha_composite(shadow)
    base.alpha_composite(symbol)
    return base


def scaled(image, size):
    return image.resize((size, size), Image.LANCZOS)


def padded(image, share):
    """Shrinks the image to a share of the square and centres it."""
    inner = scaled(image, round(WORK * share))
    out = Image.new("RGBA", (WORK, WORK))
    out.paste(inner, ((WORK - inner.width) // 2,) * 2)
    return out


def save(image, path, size):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    scaled(image, size).save(target, optimize=True)


def write_text(path, text):
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text('<?xml version="1.0" encoding="utf-8"?>\n' + text, encoding="utf-8", newline="\n")


def android(logo, full):
    res = "android/app/src/main/res"
    # Launchers crop adaptive icons to the middle two thirds.
    foreground, mono = padded(mark(), 0.72), padded(mark(mono=True), 0.72)
    background = gradient(TOP, BOTTOM)
    for name, factor in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
        folder = f"{res}/mipmap-{name}"
        save(logo, f"{folder}/ic_launcher.png", round(48 * factor))
        for layer, image in (("foreground", foreground), ("background", background), ("monochrome", mono)):
            save(image, f"{folder}/ic_launcher_{layer}.png", round(108 * factor))
        save(logo, f"{res}/drawable-{name}/launch_logo.png", round(96 * factor))
    layers = "".join(
        f'    <{n} android:drawable="@mipmap/ic_launcher_{n}"/>\n' for n in ("background", "foreground", "monochrome")
    )
    write_text(
        f"{res}/mipmap-anydpi-v26/ic_launcher.xml",
        f'<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n{layers}</adaptive-icon>\n',
    )
    write_text(f"{res}/values/colors.xml", '<resources>\n    <color name="launch_background">#F5F5FB</color>\n</resources>\n')
    write_text(f"{res}/values-night/colors.xml", '<resources>\n    <color name="launch_background">#12121F</color>\n</resources>\n')
    for folder in ("drawable", "drawable-v21"):
        write_text(
            f"{res}/{folder}/launch_background.xml",
            '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <item android:drawable="@color/launch_background"/>\n'
            '    <item>\n        <bitmap android:gravity="center" android:src="@drawable/launch_logo"/>\n    </item>\n'
            "</layer-list>\n",
        )
    save(full, "docs/branding/play-store-icon.png", 512)


def apple(logo, full, tiny, tiny_logo):
    for path in (ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"):
        size = Image.open(path).width
        # The App Store refuses icons with transparency.
        scaled(tiny if size <= 40 else full, size).convert("RGB").save(path, optimize=True)
    for suffix, size in (("", 120), ("@2x", 240), ("@3x", 360)):
        save(logo, f"ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{suffix}.png", size)
    for path in (ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"):
        size = Image.open(path).width
        # macOS icons sit on an 824 of 1024 grid.
        icon = tiny_logo if size <= 32 else padded(logo, 824 / 1024)
        scaled(icon, size).save(path, optimize=True)


def windows(logo, tiny_logo):
    sizes = (16, 20, 24, 32, 40, 48, 64, 128, 256)
    frames = [scaled(tiny_logo if n <= 32 else logo, n) for n in sizes]
    frames[-1].save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(n, n) for n in sizes],
        append_images=frames[:-1],
    )


def web(logo, full, tiny_logo):
    for size in (192, 512):
        save(logo, f"web/icons/Icon-{size}.png", size)
        save(padded_tile(), f"web/icons/Icon-maskable-{size}.png", size)
    save(tiny_logo, "web/favicon.png", 32)


def padded_tile():
    """Full background with a smaller mark, safe for any mask."""
    base = gradient(TOP, BOTTOM)
    base.alpha_composite(padded(mark(), 0.84))
    return base


def banner(logo):
    """The wide logo image for the README and store pages."""
    width, height = 1600, 520
    canvas = gradient(TOP, BOTTOM).resize((width, height), Image.LANCZOS)
    rings = Image.new("RGBA", canvas.size)
    draw = ImageDraw.Draw(rings)
    for x, y, r, end in ((1480, 60, 250, 120), (60, 560, 200, 20)):
        draw.arc([x - r, y - r, x + r, y + r], 0, 360, fill=(255, 255, 255, 16), width=44)
        draw.arc([x - r, y - r, x + r, y + r], -90, end, fill=(*MINT, 46), width=44)
    canvas.alpha_composite(rings)
    symbol = mark().crop((round(px(150)), round(px(150)), round(px(874)), round(px(910))))
    symbol = symbol.resize((324, round(324 * symbol.height / symbol.width)), Image.LANCZOS)
    canvas.alpha_composite(symbol, (250, (height - symbol.height) // 2))
    draw = ImageDraw.Draw(canvas)
    fonts = ROOT / "assets/fonts"
    draw.text((650, 232), "Lumora", font=ImageFont.truetype(str(fonts / "Lexend-SemiBold.ttf"), 158), fill=WHITE, anchor="lm")
    draw.text((656, 352), "Plan it. Learn it. Tick it off.", font=ImageFont.truetype(str(fonts / "Lexend-Regular.ttf"), 42), fill=PAGE, anchor="lm")
    canvas.convert("RGB").save(ROOT / "docs/branding/banner.png", optimize=True)


def main():
    full, tiny, mask = tile(), tile(small=True), rounded_mask(230)
    logo, tiny_logo = full.copy(), tiny.copy()
    logo.putalpha(mask)
    tiny_logo.putalpha(mask)
    save(logo, "assets/branding/logo.png", 256)
    save(logo, "docs/branding/logo.png", 1024)
    android(logo, full)
    apple(logo, full, tiny, tiny_logo)
    windows(logo, tiny_logo)
    web(logo, full, tiny_logo)
    banner(logo)


if __name__ == "__main__":
    main()
