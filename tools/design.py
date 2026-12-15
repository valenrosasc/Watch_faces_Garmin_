"""Genera las fuentes de numeros (normal y contorno) para cada resolucion,
la vista previa y las imagenes promocionales para la tienda.

Uso:  python3 tools/design.py RUTA/Fredoka-Bold.ttf
(fuente Fredoka Bold, licencia libre OFL, de Google Fonts)
"""
import glob, math, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = sys.argv[1] if len(sys.argv) > 1 else "Fredoka-Bold.ttf"
UI_FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

DIGIT_H = 0.50   # alto de los numeros relativo al radio (igual que en el codigo)

# Resoluciones de todos los relojes del manifest
SIZES = [208, 218, 240, 260, 280, 360, 390, 416, 454]

# Temas: (nombre, color inicial, color final) -- mismo orden que en el codigo
THEMES = [
    ("Sunset", (255, 170, 80), (240, 64, 122)),
    ("Ocean", (64, 224, 255), (48, 96, 255)),
    ("Lime", (212, 255, 58), (32, 201, 151)),
    ("Fire", (255, 224, 74), (255, 59, 47)),
    ("Violet", (199, 125, 255), (255, 79, 216)),
    ("Ice", (255, 255, 255), (127, 216, 255)),
]


def lerp(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# ------------------------------------------------------------------ fuentes
def glyph_masks(height, outline=False):
    """Devuelve {digito: mascara L} con todos los digitos del mismo alto."""
    big = 600
    f = ImageFont.truetype(FONT, big)

    def raw(ch):
        m = Image.new("L", (big * 2, big * 2), 0)
        ImageDraw.Draw(m).text((big // 2, big // 2), ch, fill=255, font=f)
        return m

    zero_box = raw("0").getbbox()
    top, h0 = zero_box[1], zero_box[3] - zero_box[1]
    k = height / h0
    masks = {}
    for ch in "0123456789":
        m = raw(ch)
        bb = m.getbbox()
        m = m.crop((bb[0], top, bb[2], top + h0))
        if outline:
            stroke = max(3, int(big * 0.035))
            inner = m.filter(ImageFilter.MinFilter(stroke * 2 + 1))
            m = Image.eval(Image.merge("L", [m]), lambda v: v)
            m = Image.composite(Image.new("L", m.size, 0), m, inner)
        m = m.resize((max(1, round(m.width * k)), max(1, height)), Image.LANCZOS)
        masks[ch] = m
    return masks


def write_bmfont(folder, name, masks, height):
    """Escribe una fuente BMFont (.fnt + .png) que entiende el compilador de Garmin."""
    pad = 2
    spacing = max(1, round(height * 0.04))
    width = sum(m.width + pad for m in masks.values()) + pad
    sheet = Image.new("RGBA", (width, height + 2 * pad), (0, 0, 0, 0))
    lines = [
        f'info face="{name}" size={height} bold=0 italic=0 charset="" unicode=0 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1',
        f"common lineHeight={height} base={height} scaleW={sheet.width} scaleH={sheet.height} pages=1 packed=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(masks)}",
    ]
    x = pad
    for ch, m in masks.items():
        # Alfa binario: el reloj ya suaviza el borde al dibujar la fuente; si el
        # PNG trae alfa intermedio, se cuantiza y aparece un contorno oscuro.
        m = m.point(lambda v: 255 if v >= 128 else 0)
        white = Image.new("RGBA", m.size, (255, 255, 255, 0))
        white.putalpha(m)
        sheet.paste(white, (x, pad))
        lines.append(
            f"char id={ord(ch)} x={x} y={pad} width={m.width} height={m.height} "
            f"xoffset=0 yoffset=0 xadvance={m.width + spacing} page=0 chnl=15"
        )
        x += m.width + pad
    sheet.save(os.path.join(folder, f"{name}.png"))
    with open(os.path.join(folder, f"{name}.fnt"), "w") as fh:
        fh.write("\n".join(lines) + "\n")


def generate_fonts():
    for old in glob.glob(os.path.join(ROOT, "resources-round-*")):
        for f in glob.glob(os.path.join(old, "drawables", "*")):
            os.remove(f)
        if os.path.isdir(os.path.join(old, "drawables")):
            os.rmdir(os.path.join(old, "drawables"))
    for s in SIZES:
        h = round(DIGIT_H * s / 2)
        folder = os.path.join(ROOT, f"resources-round-{s}x{s}", "fonts")
        os.makedirs(folder, exist_ok=True)
        write_bmfont(folder, "digits", glyph_masks(h), h)
        write_bmfont(folder, "digits_outline", glyph_masks(h, outline=True), h)
        with open(os.path.join(folder, "fonts.xml"), "w") as fh:
            fh.write(
                "<fonts>\n"
                '    <font id="Digits" filename="digits.fnt" antialias="true" filter="0123456789"/>\n'
                '    <font id="DigitsOutline" filename="digits_outline.fnt" antialias="true" filter="0123456789"/>\n'
                "</fonts>\n"
            )


# ------------------------------------------------------------ vista previa
def render(theme=0, S=390, hour="06", minute="23", aod=False, values=True):
    _, c1, c2 = THEMES[theme]
    sc = 3
    W = S * sc
    img = Image.new("RGB", (W, W), "black")
    d = ImageDraw.Draw(img)
    cx = cy = W / 2
    r = W / 2
    ui = lambda k: ImageFont.truetype(UI_FONT, int(r * k))

    def P(x, y):
        return (cx + x * r, cy + y * r)

    def gradient_text(txt, yc, t0, t1, outline=False):
        h = int(DIGIT_H * r)
        masks = glyph_masks(h, outline)
        sp = round(h * 0.04)
        tw = sum(masks[c].width for c in txt) + sp * (len(txt) - 1)
        x0 = cx + (0 if aod else 0.22) * r - tw / 2
        y0 = cy + yc * r - h / 2
        x = x0
        for c in txt:
            m = masks[c]
            g = Image.new("RGB", m.size)
            gp = g.load()
            for xx in range(m.width):
                col = lerp(c1, c2, t0 + (t1 - t0) * (x - x0 + xx) / tw)
                if aod:
                    col = tuple(int(v * 0.55) for v in col)
                for yy in range(m.height):
                    gp[xx, yy] = col
            img.paste(g, (int(x), int(y0)), m)
            x += m.width + sp

    if aod:
        gradient_text(hour, -0.27, 0.0, 0.75, True)
        gradient_text(minute, 0.27, 0.25, 1.0, True)
    else:
        for i in range(60):
            a = math.pi * i / 30
            x, y = cx + 0.955 * r * math.cos(a), cy - 0.955 * r * math.sin(a)
            dr = r * (0.014 if i % 5 == 0 else 0.008)
            d.ellipse([x - dr, y - dr, x + dr, y + dr], fill="#777777" if i % 5 == 0 else "#3A3A3A")

        def ring(x, y, rad, pen, pct, icon, value=None):
            X, Y = P(x, y)
            R, pw = rad * r, pen * r
            box = [X - R - pw / 2, Y - R - pw / 2, X + R + pw / 2, Y + R + pw / 2]
            d.arc(box, 0, 360, fill="#222222", width=int(pw))
            sweep = 360 * pct
            n = max(1, int(sweep / 6))
            for i in range(n):
                d.arc(box, -90 + sweep * i / n, -90 + sweep * (i + 1) / n + 1, fill=lerp(c1, c2, i / n), width=int(pw))
            ae = math.radians(-90 + sweep)
            kx, ky = X + R * math.cos(ae), Y + R * math.sin(ae)
            kr = pw * 1.1
            d.ellipse([kx - kr, ky - kr, kx + kr, ky + kr], fill=c2)
            if value:
                icon(X, Y - r * 0.07, R * 0.30)
                d.text((X, Y + r * 0.075), value, fill="white", font=ui(0.11), anchor="mm")
            else:
                icon(X, Y, R * 0.42)

        def feet(x, y, s):
            for fx, fy in ((-0.42, 0.15), (0.42, -0.25)):
                X, Y = x + fx * s, y + fy * s
                d.ellipse([X - s * .28, Y - s * .7, X + s * .28, Y + s * .2], fill="white")
                d.ellipse([X - s * .2, Y + s * .3, X + s * .2, Y + s * .7], fill="white")

        def batt(x, y, s):
            w, h = s * 1.0, s * 1.6
            d.rounded_rectangle([x - w / 2, y - h / 2, x + w / 2, y + h / 2], radius=s * .15, outline="white", width=max(1, int(s * .15)))
            d.rectangle([x - w * .2, y - h / 2 - s * .22, x + w * .2, y - h / 2], fill="white")
            d.rectangle([x - w / 2 + s * .25, y + h / 2 - s * .25 - h * .45, x + w / 2 - s * .25, y + h / 2 - s * .25], fill="white")

        def bolt(x, y, s):
            d.polygon([(x + s * .3, y - s), (x - s * .6, y + s * .15), (x - s * .05, y + s * .15),
                       (x - s * .3, y + s), (x + s * .6, y - s * .15), (x + s * .05, y - s * .15)], fill="white")

        ring(-0.36, -0.50, 0.10, 0.035, 0.55, bolt)
        ring(-0.50, -0.02, 0.21, 0.045, 0.72, feet, "7.2K" if values else None)
        ring(-0.36, 0.44, 0.15, 0.040, 0.80, batt)

        gradient_text(hour, -0.30, 0.0, 0.75)
        gradient_text(minute, 0.24, 0.25, 1.0)
        d.text(P(0.22, 0.64), "SAT 16", fill="white", font=ui(0.12), anchor="mm")
        hx, hy = P(0.12, -0.72)
        s = r * 0.045
        for dx in (-.45, .45):
            d.ellipse([hx + dx * s - s * .5, hy - s * .8, hx + dx * s + s * .5, hy + s * .2], fill=c2)
        d.polygon([(hx - s * .93, hy - s * .15), (hx + s * .93, hy - s * .15), (hx, hy + s * .95)], fill=c2)
        d.text(P(0.20, -0.72), "61", fill="white", font=ui(0.12), anchor="lm")

    img = img.resize((S, S), Image.LANCZOS)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, S - 1, S - 1], fill=255)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def promo():
    docs = os.path.join(ROOT, "docs")
    store = os.path.join(docs, "store")
    os.makedirs(store, exist_ok=True)
    # captura principal y una por tema (para la tienda)
    render(0).save(os.path.join(docs, "preview.png"))
    for i, (name, _, _) in enumerate(THEMES):
        render(i).save(os.path.join(store, f"screenshot_{i + 1}_{name.lower()}.png"))
    render(0, aod=True).save(os.path.join(store, "screenshot_aod.png"))

    # banner con todos los temas
    S, pad = 300, 40
    W = 3 * S + 4 * pad
    H = 2 * S + 3 * pad + 140
    bg = Image.new("RGB", (W, H), (14, 14, 18))
    d = ImageDraw.Draw(bg)
    d.text((W / 2, 60), "RUNNER GLOW", fill="white", font=ImageFont.truetype(FONT, 64), anchor="mm")
    d.text((W / 2, 115), "6 themes  ·  custom rings  ·  always-on mode", fill=(170, 170, 180),
           font=ImageFont.truetype(UI_FONT, 26), anchor="mm")
    times = [("06", "23"), ("10", "08"), ("07", "45"), ("18", "30"), ("21", "17"), ("09", "52")]
    for i in range(6):
        x = pad + (i % 3) * (S + pad)
        y = 140 + pad + (i // 3) * (S + pad)
        face = render(i, S=S, hour=times[i][0], minute=times[i][1])
        bg.paste(face, (x, y), face)
    bg.save(os.path.join(store, "hero_themes.png"))


if __name__ == "__main__":
    generate_fonts()
    promo()
