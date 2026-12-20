from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent / "assets" / "icons"
OUT.mkdir(parents=True, exist_ok=True)

SIZE = 256
S = 4  # 4x supersampling for razor-sharp anti-aliasing
W = SIZE * S


def make_badge(name, bg_hex, fg_hex, draw_fn):
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pad = 12 * S
    d.ellipse([pad, pad, W - pad, W - pad], fill=bg_hex)
    draw_fn(d, fg_hex)
    img = img.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    img.save(OUT / f"{name}.png")


def sw(n):
    return int(n * S)


def draw_user(d, c):
    # Head
    d.ellipse([sw(96), sw(66), sw(160), sw(130)], outline=c, width=sw(14))
    # Shoulders arc
    d.arc([sw(64), sw(136), sw(192), sw(226)], start=195, end=345, fill=c, width=sw(14))


def draw_shield(d, c):
    pts = [(sw(128), sw(58)), (sw(182), sw(78)), (sw(176), sw(138)), (sw(128), sw(196)), (sw(80), sw(138)), (sw(74), sw(78))]
    d.polygon(pts, outline=c, width=sw(13))
    # Checkmark inside
    d.line([(sw(102), sw(126)), (sw(122), sw(146)), (sw(156), sw(106))], fill=c, width=sw(13), joint="curve")


def draw_clipboard(d, c):
    d.rounded_rectangle([sw(76), sw(72), sw(180), sw(192)], radius=sw(14), outline=c, width=sw(13))
    d.rounded_rectangle([sw(102), sw(56), sw(154), sw(82)], radius=sw(8), fill=c)
    d.line([(sw(98), sw(116)), (sw(158), sw(116))], fill=c, width=sw(11))
    d.line([(sw(98), sw(144)), (sw(158), sw(144))], fill=c, width=sw(11))
    d.line([(sw(98), sw(170)), (sw(136), sw(170))], fill=c, width=sw(11))


def draw_wrench(d, c):
    # Stylized tool / repair icon
    d.line([(sw(82), sw(174)), (sw(152), sw(104))], fill=c, width=sw(18))
    d.ellipse([sw(134), sw(64), sw(192), sw(122)], outline=c, width=sw(14))
    d.ellipse([sw(66), sw(158), sw(100), sw(192)], fill=c)


def draw_chart(d, c):
    # 3 ascending bars
    d.rounded_rectangle([sw(72), sw(138), sw(100), sw(188)], radius=sw(6), fill=c)
    d.rounded_rectangle([sw(114), sw(106), sw(142), sw(188)], radius=sw(6), fill=c)
    d.rounded_rectangle([sw(156), sw(72), sw(184), sw(188)], radius=sw(6), fill=c)


def draw_pin(d, c):
    # Map pin
    d.ellipse([sw(82), sw(58), sw(174), sw(150)], outline=c, width=sw(14))
    d.line([(sw(92), sw(134)), (sw(128), sw(196)), (sw(164), sw(134))], fill=c, width=sw(14), joint="curve")
    d.ellipse([sw(112), sw(88), sw(144), sw(120)], fill=c)


def draw_database(d, c):
    d.ellipse([sw(72), sw(64), sw(184), sw(102)], outline=c, width=sw(13))
    d.line([(sw(72), sw(83)), (sw(72), sw(172))], fill=c, width=sw(13))
    d.line([(sw(184), sw(83)), (sw(184), sw(172))], fill=c, width=sw(13))
    d.arc([sw(72), sw(110), sw(184), sw(148)], start=0, end=180, fill=c, width=sw(13))
    d.arc([sw(72), sw(152), sw(184), sw(190)], start=0, end=180, fill=c, width=sw(13))


def draw_server(d, c):
    d.rounded_rectangle([sw(68), sw(68), sw(188), sw(116)], radius=sw(12), outline=c, width=sw(13))
    d.rounded_rectangle([sw(68), sw(136), sw(188), sw(184)], radius=sw(12), outline=c, width=sw(13))
    d.ellipse([sw(88), sw(84), sw(104), sw(100)], fill=c)
    d.ellipse([sw(88), sw(152), sw(104), sw(168)], fill=c)
    d.line([(sw(120), sw(92)), (sw(168), sw(92))], fill=c, width=sw(11))
    d.line([(sw(120), sw(160)), (sw(168), sw(160))], fill=c, width=sw(11))


def draw_mobile(d, c):
    d.rounded_rectangle([sw(84), sw(54), sw(172), sw(202)], radius=sw(18), outline=c, width=sw(13))
    d.line([(sw(114), sw(74)), (sw(142), sw(74))], fill=c, width=sw(9))
    d.ellipse([sw(120), sw(174), sw(136), sw(190)], fill=c)


def draw_map(d, c):
    pts = [(sw(64), sw(82)), (sw(106), sw(66)), (sw(150), sw(82)), (sw(192), sw(66)),
           (sw(192), sw(174)), (sw(150), sw(190)), (sw(106), sw(174)), (sw(64), sw(190))]
    d.polygon(pts, outline=c, width=sw(12))
    d.line([(sw(106), sw(66)), (sw(106), sw(174))], fill=c, width=sw(10))
    d.line([(sw(150), sw(82)), (sw(150), sw(190))], fill=c, width=sw(10))


def draw_gauge(d, c):
    d.arc([sw(64), sw(76), sw(192), sw(204)], start=180, end=360, fill=c, width=sw(14))
    d.line([(sw(128), sw(156)), (sw(166), sw(106))], fill=c, width=sw(13))
    d.ellipse([sw(116), sw(144), sw(140), sw(168)], fill=c)


def draw_check(d, c):
    d.ellipse([sw(66), sw(66), sw(190), sw(190)], outline=c, width=sw(13))
    d.line([(sw(98), sw(130)), (sw(120), sw(152)), (sw(162), sw(104))], fill=c, width=sw(14), joint="curve")


def draw_lock(d, c):
    d.rounded_rectangle([sw(76), sw(116), sw(180), sw(190)], radius=sw(14), outline=c, width=sw(13))
    d.arc([sw(94), sw(64), sw(162), sw(144)], start=180, end=360, fill=c, width=sw(13))
    d.ellipse([sw(120), sw(144), sw(136), sw(160)], fill=c)


def draw_alert(d, c):
    pts = [(sw(128), sw(62)), (sw(192), sw(182)), (sw(64), sw(182))]
    d.polygon(pts, outline=c, width=sw(13))
    d.line([(sw(128), sw(104)), (sw(128), sw(144))], fill=c, width=sw(13))
    d.ellipse([sw(121), sw(156), sw(135), sw(170)], fill=c)


ICONS = [
    ("user_amber", "#FEF3C7", "#B45309", draw_user),
    ("shield_blue", "#DBEAFE", "#1D4ED8", draw_shield),
    ("clipboard_crimson", "#FEE2E2", "#B91C1C", draw_clipboard),
    ("wrench_emerald", "#D1FAE5", "#047857", draw_wrench),
    ("chart_dark", "#E2E8F0", "#1E293B", draw_chart),
    ("pin_amber", "#FEF3C7", "#B45309", draw_pin),
    ("database_amber", "#FEF3C7", "#B45309", draw_database),
    ("database_blue", "#DBEAFE", "#1D4ED8", draw_database),
    ("server_dark", "#E2E8F0", "#1E293B", draw_server),
    ("mobile_amber", "#FEF3C7", "#B45309", draw_mobile),
    ("map_emerald", "#D1FAE5", "#047857", draw_map),
    ("gauge_crimson", "#FEE2E2", "#B91C1C", draw_gauge),
    ("check_emerald", "#D1FAE5", "#047857", draw_check),
    ("lock_dark", "#E2E8F0", "#1E293B", draw_lock),
    ("alert_crimson", "#FEE2E2", "#B91C1C", draw_alert),
]

for name, bg, fg, fn in ICONS:
    make_badge(name, bg, fg, fn)

print(f"Generated {len(ICONS)} crisp icons in {OUT}")
