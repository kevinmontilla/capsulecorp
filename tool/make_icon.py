"""Dibuja el icono de la app y lo reparte en Android, iOS, macOS, Windows y web.

Uso:  python tool/make_icon.py      (necesita Pillow)
"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
N = 2048  # se dibuja grande y se reduce
TURN = 38  # inclinación; la C se compensa para quedar derecha

ORANGE, ORANGE_LOW = '#F39A2B', '#E58A1C'
NAVY, NAVY_LOW = '#1C2B5A', '#131E42'
SHELL, SHELL_LOW = '#F6F7F5', '#CBD0D4'
METAL, METAL_LOW, RIB = '#C9D0D6', '#98A4B2', '#66738A'
INK = '#10192B'


def blank():
    return Image.new('RGBA', (N, N), (0, 0, 0, 0))


def solid(shape, face, low, drop):
    """Color liso con la sombra propia abajo, como las cápsulas de la app."""
    out = blank()
    out.paste(low, (0, 0), shape)
    lit = ImageChops.multiply(shape, ImageChops.offset(shape, 0, -drop))
    out.paste(face, (0, 0), lit)
    return out


def mask(draw_fn):
    m = Image.new('L', (N, N), 0)
    draw_fn(ImageDraw.Draw(m))
    return m


# Medidas de la cápsula tumbada.
CY, H = N // 2, 700
X0, X1, JOINT = 300, 1580, 960
TOP, BOT = CY - H // 2, CY + H // 2
PORT = (X0 + H // 2 + 10, CY - 20)


def pill(d):
    d.rounded_rectangle((X0, TOP, X1, BOT), H // 2, fill=255)


def button(d):
    d.rounded_rectangle((X1 + 4, CY - 215, X1 + 134, CY + 215), 54, fill=255)


def ring_c(d, center, r, width, fill):
    x, y = center
    d.arc((x - r, y - r, x + r, y + r), 43 + TURN, 317 + TURN, fill=fill, width=width)


def capsule():
    img = blank()
    d = ImageDraw.Draw(img)
    d.rectangle((X1 - 60, CY - 165, X1 + 60, CY + 165), fill=RIB)
    img.alpha_composite(solid(mask(button), METAL, METAL_LOW, 50))
    for x in (X1 + 42, X1 + 80):
        d.rounded_rectangle((x, CY - 150, x + 16, CY + 125), 8, fill=RIB)
    body = mask(pill)
    img.alpha_composite(solid(body, SHELL, SHELL_LOW, 88))
    cap = body.copy()
    ImageDraw.Draw(cap).rectangle((JOINT, 0, N, N), fill=0)
    capped = solid(body, NAVY, NAVY_LOW, 88)
    img.paste(capped, (0, 0), cap)
    d.rectangle((JOINT, TOP + 2, JOINT + 26, BOT - 2), fill=INK)
    # Mirilla con la C.
    x, y = PORT
    d.ellipse((x - 232, y - 232, x + 232, y + 232), fill=SHELL)
    ring_c(d, PORT, 142, 74, NAVY)
    # Filo de luz.
    r = H // 2 - 44
    cx = X0 + H // 2
    d.arc((cx - r, CY - r, cx + r, CY + r), 205, 248, fill='#8FA0D8', width=26)
    return img


def silhouette():
    """Versión de un color para los iconos temáticos de Android."""
    m = mask(lambda d: (pill(d), button(d), d.rectangle((X1 - 60, CY - 95, X1 + 60, CY + 95), fill=255)))
    d = ImageDraw.Draw(m)
    d.rectangle((JOINT, 0, JOINT + 46, N), fill=0)
    x, y = PORT[0], CY
    d.ellipse((x - 232, y - 232, x + 232, y + 232), fill=0)
    ring_c(d, (x, y), 160, 90, 255)
    out = blank()
    out.paste('#FFFFFF', (0, 0), m)
    return out


def place(art, scale):
    """Centra el dibujo inclinado; [scale] es su largo respecto al lienzo."""
    art = art.crop(art.getbbox())
    k = N * scale / art.width
    art = art.resize((round(art.width * k), round(art.height * k)), Image.LANCZOS)
    art = art.rotate(TURN, Image.BICUBIC, expand=True)
    art = art.crop(art.getbbox())
    out = blank()
    out.alpha_composite(art, ((N - art.width) // 2, (N - art.height) // 2))
    return out


def with_ground(art):
    """Sombra corta y maciza bajo la cápsula."""
    out = blank()
    shade = blank()
    shade.paste(ORANGE_LOW, (0, 0), art.getchannel('A'))
    out.alpha_composite(ImageChops.offset(shade, 0, round(N * 0.035)))
    out.alpha_composite(art)
    return out


def main():
    cap = capsule()
    full = Image.new('RGBA', (N, N), ORANGE)
    full.alpha_composite(with_ground(place(cap, 0.88)))
    masked = Image.new('RGBA', (N, N), ORANGE)
    masked.alpha_composite(with_ground(place(cap, 0.74)))
    rounded = full.copy()
    rounded.putalpha(mask(lambda d: d.rounded_rectangle((0, 0, N - 1, N - 1), N * 22 // 100, fill=255)))

    def save(img, path, size, rgb=False):
        path = ROOT / path
        path.parent.mkdir(parents=True, exist_ok=True)
        img = img.resize((size, size), Image.LANCZOS)
        (img.convert('RGB') if rgb else img).save(path, optimize=True)

    res = 'android/app/src/main/res'
    front, mono = with_ground(place(cap, 0.57)), place(silhouette(), 0.57)
    for name, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
        save(rounded, f'{res}/mipmap-{name}/ic_launcher.png', round(48 * k))
        save(front, f'{res}/mipmap-{name}/ic_launcher_foreground.png', round(108 * k))
        save(mono, f'{res}/mipmap-{name}/ic_launcher_monochrome.png', round(108 * k))

    # Notificación de fin de descanso: 24 dp y un solo color.
    small = place(silhouette(), 1.0)
    for name, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
        save(small, f'{res}/drawable-{name}/ic_rest.png', round(24 * k))

    for size in (192, 512):
        save(rounded, f'web/icons/Icon-{size}.png', size)
        save(masked, f'web/icons/Icon-maskable-{size}.png', size, rgb=True)
    save(full, 'web/icons/apple-touch-icon.png', 180, rgb=True)
    save(rounded, 'web/favicon.png', 48)

    # iOS y macOS: cada archivo conserva el tamaño que ya tenía.
    for folder, img, rgb in (('ios', full, True), ('macos', rounded, False)):
        for f in (ROOT / folder / 'Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png'):
            save(img, f.relative_to(ROOT), Image.open(f).width, rgb)
    rounded.resize((256, 256), Image.LANCZOS).save(
        ROOT / 'windows/runner/resources/app_icon.ico',
        sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])


if __name__ == '__main__':
    main()
