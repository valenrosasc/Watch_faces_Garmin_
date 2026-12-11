"""Genera los numeros con degradado para cada resolucion de pantalla
y una vista previa aproximada de la esfera.

Uso:  python3 tools/design.py RUTA_FUENTE.ttf
(se uso la fuente Fredoka Bold, licencia OFL, de Google Fonts)
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = sys.argv[1] if len(sys.argv) > 1 else "Fredoka-Bold.ttf"

ORANGE = (255, 170, 80)
PINK = (240, 64, 122)
DIGIT_H = 0.50        # alto de los numeros, relativo al radio (igual que en el codigo)

# Resoluciones de los Forerunner del manifest
SIZES = [208, 218, 240, 260, 360, 390, 416, 454]


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def digit_image(ch, height, t0, t1):
    big = 600
    f = ImageFont.truetype(FONT, big)
    m = Image.new("L", (big * 2, big * 2), 0)
    ImageDraw.Draw(m).text((big // 2, big // 2), ch, fill=255, font=f)
    m = m.crop(m.getbbox())
    # todos los digitos con el mismo alto: escala segun el alto del "0"
    m0 = Image.new("L", (big * 2, big * 2), 0)
    ImageDraw.Draw(m0).text((big // 2, big // 2), "0", fill=255, font=f)
    h0 = m0.getbbox()[3] - m0.getbbox()[1]
    k = height / h0
    m = m.resize((max(1, round(m.width * k)), max(1, round(m.height * k))), Image.LANCZOS)
    grad = Image.new("RGB", m.size)
    px = grad.load()
    w, h = m.size
    for x in range(w):
        for y in range(h):
            t = t0 + (t1 - t0) * (0.75 * x / max(1, w - 1) + 0.25 * y / max(1, h - 1))
            px[x, y] = lerp(ORANGE, PINK, t)
    out = Image.new("RGB", m.size, (0, 0, 0))
    out.paste(grad, (0, 0), m)
    return out


def generate():
    for s in SIZES:
        r = s / 2
        h = round(DIGIT_H * r)
        folder = os.path.join(ROOT, f"resources-round-{s}x{s}", "drawables")
        os.makedirs(folder, exist_ok=True)
        lines = ["<drawables>"]
        for side, (t0, t1) in (("L", (0.0, 0.55)), ("R", (0.45, 1.0))):
            for dgt in "0123456789":
                name = f"d{dgt}{side}.png"
                digit_image(dgt, h, t0, t1).save(os.path.join(folder, name))
                lines.append(f'    <bitmap id="D{dgt}{side}" filename="{name}" dithering="none"/>')
        lines.append("</drawables>")
        with open(os.path.join(folder, "digits.xml"), "w") as fh:
            fh.write("\n".join(lines) + "\n")


# ---------------------------------------------------------------- vista previa
def preview(S=390, out="docs/preview.png", hour="06", minute="23"):
    sc = 3
    W = S * sc
    img = Image.new("RGB", (W, W), "black")
    d = ImageDraw.Draw(img)
    cx = cy = W / 2
    r = W / 2

    def P(x, y):
        return (cx + x * r, cy + y * r)

    # marcas
    for i in range(60):
        a = math.pi * i / 30
        x, y = cx + 0.955 * r * math.cos(a), cy - 0.955 * r * math.sin(a)
        dr = r * (0.014 if i % 5 == 0 else 0.008)
        d.ellipse([x - dr, y - dr, x + dr, y + dr], fill="#777777" if i % 5 == 0 else "#3A3A3A")

    def ring(x, y, rad, pen, pct, icon):
        X, Y = P(x, y)
        R = rad * r
        pw = pen * r
        box = [X - R - pw / 2, Y - R - pw / 2, X + R + pw / 2, Y + R + pw / 2]
        d.arc(box, 0, 360, fill="#222222", width=int(pw))
        sweep = 360 * pct
        steps = max(1, int(sweep / 4))
        for i in range(steps):
            a0 = -90 + sweep * i / steps
            a1 = -90 + sweep * (i + 1) / steps + 1
            d.arc(box, a0, a1, fill=lerp(ORANGE, PINK, i / steps), width=int(pw))
        ae = math.radians(-90 + sweep)
        kx, ky = X + R * math.cos(ae), Y + R * math.sin(ae)
        kr = pw * 1.1
        d.ellipse([kx - kr, ky - kr, kx + kr, ky + kr], fill=PINK)
        icon(X, Y, R * 0.42)

    def feet(x, y, s):
        for fx, fy in ((-0.42, 0.15), (0.42, -0.25)):
            X, Y = x + fx * s, y + fy * s
            d.ellipse([X - s * .28, Y - s * .7, X + s * .28, Y + s * .2], fill="white")
            d.ellipse([X - s * .2, Y + s * .3, X + s * .2, Y + s * .7], fill="white")

    def batt(x, y, s):
        w, h = s * 1.0, s * 1.6
        d.rounded_rectangle([x - w / 2, y - h / 2, x + w / 2, y + h / 2], radius=s * .15, outline="white", width=max(1, int(s * .15)))
        d.rectangle([x - w * .2, y - h / 2 - s * .2, x + w * .2, y - h / 2], fill="white")
        d.rectangle([x - w / 2 + s * .25, y + h / 2 - s * .25 - h * .45, x + w / 2 - s * .25, y + h / 2 - s * .25], fill="white")

    def bolt(x, y, s):
        d.polygon([(x + s * .3, y - s), (x - s * .6, y + s * .15), (x - s * .05, y + s * .15),
                   (x - s * .3, y + s), (x + s * .6, y - s * .15), (x + s * .05, y - s * .15)], fill="white")

    ring(-0.36, -0.50, 0.10, 0.035, 0.55, bolt)
    ring(-0.50, -0.02, 0.21, 0.045, 0.72, feet)
    ring(-0.36, 0.44, 0.15, 0.040, 0.80, batt)

    # numeros
    h = DIGIT_H * r
    for row, (txt, yc) in enumerate(((hour, -0.30), (minute, 0.24))):
        a = digit_image(txt[0], int(h), 0.0, 0.55)
        b = digit_image(txt[1], int(h), 0.45, 1.0)
        sp = 0.03 * r
        tw = a.width + b.width + sp
        x0 = cx + 0.22 * r - tw / 2
        y0 = cy + yc * r - a.height / 2
        img.paste(a, (int(x0), int(y0)))
        img.paste(b, (int(x0 + a.width + sp), int(y0)))

    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", int(r * 0.12))
    d.text(P(0.22, 0.64), "SAT 16", fill="white", font=f, anchor="mm")
    # ritmo cardiaco arriba
    hx, hy = P(0.12, -0.72)
    s = r * 0.045
    for dx in (-.45, .45):
        d.ellipse([hx + dx * s - s * .5, hy - s * .3 - s * .5, hx + dx * s + s * .5, hy - s * .3 + s * .5], fill=PINK)
    d.polygon([(hx - s * .93, hy - s * .15), (hx + s * .93, hy - s * .15), (hx, hy + s * .95)], fill=PINK)
    d.text(P(0.20, -0.72), "61", fill="white", font=f, anchor="lm")

    img = img.resize((S, S), Image.LANCZOS)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, S - 1, S - 1], fill=255)
    bg = Image.new("RGB", (S, S), "#3a3a3a")
    bg.paste(img, (0, 0), mask)
    bg.save(os.path.join(ROOT, out))


if __name__ == "__main__":
    generate()
    preview()
