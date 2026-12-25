"""Генерирует звуки и иконки приложения «Тихое дыхание».

Запуск из корня проекта:  python tool/generate_assets.py
Нужен Python 3.10+ и Pillow (pip install pillow). Результат уже лежит
в репозитории, поэтому для обычной сборки скрипт запускать не нужно.
"""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SR = 44100

# ----------------------------------------------------------------- звуки


def bell(freq: float, dur: float, amp: float, decay: float, start: float = 0.0):
    """Мягкий «колокольчик»: основной тон + слабые обертоны, плавная атака."""
    n = int(SR * (start + dur))
    out = [0.0] * n
    attack = 0.025
    partials = [(1.0, 1.0), (2.0, 0.16), (3.0, 0.05), (1.003, 0.35)]
    for i in range(int(SR * start), n):
        t = i / SR - start
        env = min(1.0, t / attack) * math.exp(-t / decay)
        s = sum(a * math.sin(2 * math.pi * freq * m * t) for m, a in partials)
        out[i] = amp * env * s / 1.56
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    return [sum(t[i] for t in tracks if i < len(t)) for i in range(n)]


def write_wav(path: Path, samples):
    # Плавное затухание к нулю в конце, чтобы не было щелчка.
    fade = int(SR * 0.08)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


def make_sounds():
    d = ROOT / "assets" / "sounds"
    # Вдох — восходящая пара нот, выдох — нисходящая, задержка — тихий тон.
    write_wav(d / "inhale.wav", mix(bell(523.25, 1.2, 0.30, 0.45),
                                    bell(659.25, 1.1, 0.22, 0.45, start=0.09)))
    write_wav(d / "exhale.wav", mix(bell(587.33, 1.2, 0.26, 0.5),
                                    bell(440.00, 1.2, 0.24, 0.55, start=0.09)))
    write_wav(d / "hold.wav", bell(523.25, 0.7, 0.14, 0.22))
    write_wav(d / "finish.wav", mix(bell(440.00, 1.8, 0.20, 0.7),
                                    bell(554.37, 1.7, 0.17, 0.7, start=0.15),
                                    bell(659.25, 1.6, 0.15, 0.7, start=0.30)))

# ---------------------------------------------------------------- иконки
# Та же геометрия, что в lib/src/ui/session/breath_geometry.dart.


def diaphragm_y(x, b):
    y_e = 0.87 + 0.02 * b
    apex = 0.73 + 0.10 * b
    cy = 2 * apex - y_e
    t = max(0.0, min(1.0, (x - 0.12) / 0.76))
    return y_e + 2 * t * (1 - t) * (cy - y_e)


def cubic(p0, p1, p2, p3, n=24):
    pts = []
    for i in range(1, n + 1):
        t = i / n
        mt = 1 - t
        pts.append((
            mt**3 * p0[0] + 3 * mt * mt * t * p1[0] + 3 * mt * t * t * p2[0] + t**3 * p3[0],
            mt**3 * p0[1] + 3 * mt * mt * t * p1[1] + 3 * mt * t * t * p2[1] + t**3 * p3[1],
        ))
    return pts


def quad(p0, p1, p2, n=10):
    pts = []
    for i in range(1, n + 1):
        t = i / n
        mt = 1 - t
        pts.append((mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0],
                    mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1]))
    return pts


def lung_points(b, left=True):
    w = 0.018 * b
    apex = (0.38, 0.16)
    outer_mid = (0.155 - w, 0.50 + 0.02 * b)
    ox = 0.17 - w
    oy = diaphragm_y(ox, b) - 0.012
    ix = 0.46
    iy = diaphragm_y(ix, b) - 0.012
    pts = [apex]
    pts += cubic(apex, (0.28, 0.16), (0.185 - w, 0.29), outer_mid)
    rc = 0.045
    p1 = (ox + 0.002, oy - rc)
    pts += cubic(outer_mid, (0.135 - w, 0.62 + 0.02 * b), (0.145 - w, oy - 0.10), p1)
    bx0, bx1 = ox + rc, ix - rc
    pts += quad(p1, (ox, oy), (bx0, diaphragm_y(bx0, b) - 0.012))
    for i in range(1, 17):
        x = bx0 + (bx1 - bx0) * i / 16
        pts.append((x, diaphragm_y(x, b) - 0.012))
    p2 = (ix + 0.002, iy - rc)
    pts += quad(pts[-1], (ix, iy), p2)
    pts += cubic(p2, (0.468, iy - 0.09), (0.425, 0.60), (0.42, 0.53))
    pts += cubic((0.42, 0.53), (0.415, 0.46), (0.452, 0.42), (0.45, 0.33))
    pts += cubic((0.45, 0.33), (0.448, 0.24), (0.43, 0.165), apex)
    if not left:
        pts = [(1 - x, y) for x, y in pts]
    return pts


SKY_TOP = (150, 220, 255)      # светлое небо
LAV_BOTTOM = (205, 190, 255)   # нежная лаванда
OUTLINE = (47, 134, 204, 255)  # #2F86CC
SKY = (115, 207, 255, 255)     # #73CFFF
SKY_DEEP = (56, 178, 242, 255)
BASE = (234, 247, 255, 255)
PEACH = (255, 179, 138, 255)   # #FFB38A
PEACH_EDGE = (229, 138, 92, 255)
SUN = (255, 209, 102, 255)     # #FFD166


def draw_scene(size, inset, bg, rounded, mono=False):
    """Рисует иконку в 4× разрешении и уменьшает для сглаживания."""
    k = 4
    S = size * k
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    if bg:
        grad = Image.new("RGBA", (1, S))
        for y in range(S):
            t = y / (S - 1)
            c = tuple(int(SKY_TOP[i] * (1 - t) + LAV_BOTTOM[i] * t) for i in range(3))
            grad.putpixel((0, y), c + (255,))
        img = grad.resize((S, S))
        # Солнышко.
        cx, cy, r = S * 0.80, S * 0.20, S * 0.11
        ImageDraw.Draw(img).ellipse([cx - r, cy - r, cx + r, cy + r], fill=SUN)
        if rounded:
            mask = Image.new("L", (S, S), 0)
            ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1],
                                                   radius=int(S * 0.22), fill=255)
            img.putalpha(mask)
    d = ImageDraw.Draw(img)

    span = S * (1 - 2 * inset)
    ox = S * inset
    oy = S * inset + span * 0.02

    def P(x, y):
        return (ox + x * span, oy + y * span)

    b = 0.65
    white = (255, 255, 255, 255)
    line_w = max(2, int(span * 0.04))
    outline = white if mono else OUTLINE

    for left in (True, False):
        pts = [P(*p) for p in lung_points(b, left)]
        if mono:
            d.polygon(pts, fill=white)
            continue
        d.polygon(pts, fill=BASE)
        # Нижняя часть заливки — ярко-голубая.
        layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon(pts, fill=SKY)
        cut = Image.new("L", (S, S), 0)
        ImageDraw.Draw(cut).rectangle([0, P(0, 0.40)[1], S, S], fill=255)
        layer.putalpha(Image.composite(layer.getchannel("A"), cut, cut))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)
        d.line(pts + [pts[0]], fill=outline, width=line_w, joint="curve")
        # Блик.
        bx = P(0.30 if left else 0.70, 0.27)
        rr = span * 0.035
        d.ellipse([bx[0] - rr * 1.6, bx[1] - rr, bx[0] + rr * 1.6, bx[1] + rr],
                  fill=(255, 255, 255, 200))

    # Трахея.
    tw = span * 0.06
    x0, y0 = P(0.5, 0.05)
    _, y1 = P(0.5, 0.33)
    d.rounded_rectangle([x0 - tw / 2, y0, x0 + tw / 2, y1], radius=tw / 2,
                        fill=white if mono else BASE, outline=outline, width=max(1, line_w // 2))
    for left in (True, False):
        sx = 1 if left else -1
        d.line([P(0.5, 0.32), P(0.5 - sx * 0.075, 0.38)], fill=outline,
               width=int(span * 0.035))

    # Диафрагма — тёплая персиковая дуга.
    arc = [P(0.12 + 0.76 * i / 40, diaphragm_y(0.12 + 0.76 * i / 40, b)) for i in range(41)]
    for color, w in ((white if mono else PEACH_EDGE, 0.06), (white if mono else PEACH, 0.042)):
        d.line(arc, fill=color, width=int(span * w), joint="curve")
        for end in (arc[0], arc[-1]):
            r = span * w / 2
            d.ellipse([end[0] - r, end[1] - r, end[0] + r, end[1] + r], fill=color)

    return img.resize((size, size), Image.LANCZOS)


BG = True


def make_icons():
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in densities.items():
        folder = res / f"mipmap-{name}"
        folder.mkdir(parents=True, exist_ok=True)
        draw_scene(int(48 * f), 0.14, BG, rounded=True).save(folder / "ic_launcher.png")
        # Адаптивная иконка: 108dp, безопасная зона — центральные 66dp.
        draw_scene(int(108 * f), 0.26, False, rounded=False).save(
            folder / "ic_launcher_foreground.png")
        draw_scene(int(108 * f), 0.26, False, rounded=False, mono=True).save(
            folder / "ic_launcher_monochrome.png")

    web = ROOT / "web"
    draw_scene(192, 0.12, BG, rounded=True).save(web / "icons" / "Icon-192.png")
    draw_scene(512, 0.12, BG, rounded=True).save(web / "icons" / "Icon-512.png")
    # Maskable: фон на всю площадь, рисунок в безопасной зоне (80%).
    draw_scene(192, 0.2, BG, rounded=False).save(web / "icons" / "Icon-maskable-192.png")
    draw_scene(512, 0.2, BG, rounded=False).save(web / "icons" / "Icon-maskable-512.png")
    draw_scene(64, 0.08, BG, rounded=True).save(web / "favicon.png")


if __name__ == "__main__":
    make_sounds()
    make_icons()
    print("Готово: assets/sounds, android/.../mipmap-*, web/icons")
