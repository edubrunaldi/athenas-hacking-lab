#!/usr/bin/env python3
# Makes assets/banner.png: 1920x1152, block letters and Athena's owl on a CRT.
# Needs rsvg-convert and the Inter and DejaVu Sans Mono fonts:
#   python3 assets/banner.py
"""Generates the athenas-hacking-lab banner: 1920x1152 pixel art, SVG -> PNG."""
import math, os, subprocess, sys, tempfile

W, H = 1920, 1152
BG = "#070709"
WHITE, SOFT, FAINT = "#F0F0F5", "#B2B2C0", "#868698"
BLUE, VIOLET, PINK, ORANGE = "#268BFF", "#7C54FF", "#E246C8", "#FF7A46"
GREEN, GOLD = "#40CEA0", "#F0A93C"
INK = "#0B0B10"

FONT = {
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".####", "#....", "#....", "#....", "#....", "#....", ".####"],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "G": [".####", "#....", "#....", "#..##", "#...#", "#...#", ".####"],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####"],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
    "N": ["#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#"],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
    " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}

def bitmap_rects(text, x0, y0, cell, gap=1):
    """[(x, y, w, h)] for text in the 5x7 font, one rect per on pixel."""
    out = []
    cx = x0
    for ch in text:
        g = FONT[ch]
        for r, row in enumerate(g):
            for c, v in enumerate(row):
                if v == "#":
                    out.append((cx + c * cell, y0 + r * cell, cell, cell))
        cx += (5 + gap) * cell
    return out

def rects_svg(rects, fill, extra=""):
    return "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"{extra}/>' for x, y, w, h in rects)

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def grad_at(pal, t):
    t = min(max(t, 0), 1) * (len(pal) - 1)
    i = min(int(t), len(pal) - 2)
    return lerp(pal[i], pal[i + 1], t - i)

def hexc(c):
    return "#%02X%02X%02X" % c

def text_width(s, size, spacing=0):
    return len(s) * size * 0.56 + max(0, len(s) - 1) * spacing

def grain_text(s, x, y, size, fill, weight="bold", anchor="start", family="Inter", ls=0):
    return (f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" font-weight="{weight}" '
            f'fill="{fill}" text-anchor="{anchor}" letter-spacing="{ls}">{s}</text>')

def owl_cells():
    """Athena's owl, rasterised on a grid inside the screen. Returns [(col, row, colour)]."""
    cols, rows = 52, 30
    g = [[None] * cols for _ in range(rows)]
    def put(c, r, col):
        if 0 <= c < cols and 0 <= r < rows: g[r][c] = col
    def ellipse(cx, cy, rx, ry, col):
        for r in range(rows):
            for c in range(cols):
                if ((c - cx) / rx) ** 2 + ((r - cy) / ry) ** 2 <= 1.0: put(c, r, col)
    def tri(x0, y0, x1, y1, x2, y2, col):
        def sign(px, py, ax, ay, bx, by): return (px - bx) * (ay - by) - (ax - bx) * (py - by)
        for r in range(rows):
            for c in range(cols):
                d1 = sign(c, r, x0, y0, x1, y1); d2 = sign(c, r, x1, y1, x2, y2); d3 = sign(c, r, x2, y2, x0, y0)
                if (d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0): continue
                put(c, r, col)
    cx = cols / 2
    # the night disc with a gold ring
    ellipse(cx, 13.5, 15.0, 13.4, "#B8862B")
    ellipse(cx, 13.5, 14.2, 12.6, "#1B1630")
    # body, then head
    ellipse(cx, 21.5, 7.4, 7.0, WHITE)
    ellipse(cx, 13.0, 9.0, 8.4, WHITE)
    # ear tufts
    tri(cx - 9.5, 9.0, cx - 8.5, 2.0, cx - 4.0, 7.0, WHITE)
    tri(cx + 9.5, 9.0, cx + 8.5, 2.0, cx + 4.0, 7.0, WHITE)
    # eyes
    for ex in (cx - 4.4, cx + 4.4):
        ellipse(ex, 13.0, 3.9, 3.9, "#0C0C14")
        ellipse(ex, 13.0, 3.0, 3.0, GOLD)
        ellipse(ex, 13.0, 1.5, 1.5, "#0C0C14")
        put(int(round(ex)) - 1, 11, WHITE); put(int(round(ex)), 11, WHITE)
    # beak
    tri(cx - 1.7, 16.0, cx + 1.7, 16.0, cx, 20.0, ORANGE)
    # belly feathers
    for r in (23, 25):
        for c in range(int(cx) - 3, int(cx) + 4, 2): put(c, r, "#9C9CB0")
    # feet and branch
    for fc in (int(cx) - 3, int(cx) + 2):
        put(fc, 27, ORANGE); put(fc + 1, 27, ORANGE); put(fc, 28, ORANGE); put(fc + 1, 28, ORANGE)
    for c in range(11, 42): put(c, 29, "#6B5236")
    return [(c, r, col) for r, row in enumerate(g) for c, col in enumerate(row) if col]

def monitor_svg(x0, y0):
    cell = 10; cols, rows = 64, 46
    s = []
    bez, bez_d, bez_l = "#C9C9D6", "#8E8E9E", "#EDEDF4"
    # bezel
    s.append(f'<rect x="{x0}" y="{y0}" width="{cols*cell}" height="{rows*cell}" fill="{bez}" rx="4"/>')
    s.append(f'<rect x="{x0}" y="{y0}" width="{cols*cell}" height="{cell}" fill="{bez_l}"/>')
    s.append(f'<rect x="{x0}" y="{y0 + (rows-1)*cell}" width="{cols*cell}" height="{cell}" fill="{bez_d}"/>')
    s.append(f'<rect x="{x0}" y="{y0}" width="{cell}" height="{rows*cell}" fill="{bez_l}"/>')
    s.append(f'<rect x="{x0 + (cols-1)*cell}" y="{y0}" width="{cell}" height="{rows*cell}" fill="{bez_d}"/>')
    # screen
    sx, sy, sc, sr = x0 + 4 * cell, y0 + 4 * cell, 56, 32
    s.append(f'<rect x="{sx}" y="{sy}" width="{sc*cell}" height="{sr*cell}" fill="{INK}"/>')
    s.append(f'<rect x="{sx}" y="{sy}" width="{sc*cell}" height="{sr*cell}" fill="url(#screenbg)"/>')
    # owl, one rect per cell
    for c, r, col in owl_cells():
        s.append(f'<rect x="{sx + (c + 2) * cell}" y="{sy + (r + 1) * cell}" width="{cell}" height="{cell}" fill="{col}"/>')
    # scanlines over the screen
    for r in range(sr):
        s.append(f'<rect x="{sx}" y="{sy + r * cell}" width="{sc*cell}" height="3" fill="#000" opacity="0.22"/>')
    # glare
    s.append(f'<polygon points="{sx},{sy} {sx + 210},{sy} {sx},{sy + 120}" fill="#FFFFFF" opacity="0.05"/>')
    s.append(f'<polygon points="{sx + 300},{sy} {sx + 380},{sy} {sx},{sy + 190} {sx},{sy + 150}" fill="#FFFFFF" opacity="0.035"/>')
    # brand on the bottom bezel, and the power light
    by = y0 + (rows - 4) * cell + 8
    s.append(f'<text x="{x0 + 26}" y="{by + 16}" font-family="Inter" font-weight="700" font-size="22" letter-spacing="5" fill="#5D5D70">ATHENA OS</text>')
    s.append(f'<circle cx="{x0 + (cols - 6) * cell}" cy="{by + 10}" r="6" fill="{GREEN}"/>')
    s.append(f'<rect x="{x0 + 18}" y="{y0 + (rows - 1) * cell - 10}" width="160" height="4" fill="#A6A6B6"/>')
    s.append(f'<rect x="{x0 + cols * cell - 190}" y="{y0 + (rows - 1) * cell - 10}" width="160" height="4" fill="#A6A6B6"/>')
    return "".join(s)

def hatch(x0, y0, w, h, color="#2E2E44", step=14):
    lines = []
    t = 0
    while t < w + h:
        lines.append(f"M{x0 + t},{y0} L{x0 + t - h},{y0 + h}")
        t += step
    return (f'<clipPath id="hc{x0}"><rect x="{x0}" y="{y0}" width="{w}" height="{h}"/></clipPath>'
            f'<g clip-path="url(#hc{x0})"><path d="{" ".join(lines)}" stroke="{color}" stroke-width="2" fill="none"/></g>')

def wave_svg():
    """The setup screen's dot wave, in colour, across the bottom."""
    pal = [(38, 139, 255), (124, 84, 255), (226, 70, 200), (255, 122, 70)]
    out = []
    y0, hb = 902, 148
    for line in range(7):
        depth = line / 6
        top = y0 + hb * (0.30 + 0.62 * depth)
        size = hb * (0.13 + 0.13 * depth)
        for x in range(0, W + 1, 9):
            xp = x * 0.104
            y = int(top + size * (math.sin(xp * 0.045 + line * 0.55 + 1.5) + 0.5 * math.sin(xp * 0.021 - 1.05 + line)))
            out.append(f'<circle cx="{x}" cy="{y}" r="2.1" fill="{hexc(grad_at(pal, x / W))}" opacity="0.55"/>')
    return "".join(out)

def build():
    pal_title = [(56, 189, 255), (38, 139, 255), (124, 84, 255), (226, 70, 200)]
    pal_sub = [(226, 70, 200), (255, 122, 70), (240, 169, 60)]
    parts = []
    parts.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
    parts.append(f'''<defs>
<linearGradient id="title" gradientUnits="userSpaceOnUse" x1="150" y1="0" x2="{W-150}" y2="0">
  <stop offset="0" stop-color="{hexc(pal_title[0])}"/><stop offset="0.38" stop-color="{hexc(pal_title[1])}"/>
  <stop offset="0.72" stop-color="{hexc(pal_title[2])}"/><stop offset="1" stop-color="{hexc(pal_title[3])}"/>
</linearGradient>
<linearGradient id="sub" gradientUnits="userSpaceOnUse" x1="80" y1="0" x2="1180" y2="0">
  <stop offset="0" stop-color="{hexc(pal_sub[0])}"/><stop offset="0.55" stop-color="{hexc(pal_sub[1])}"/>
  <stop offset="1" stop-color="{hexc(pal_sub[2])}"/>
</linearGradient>
<linearGradient id="screenbg" gradientUnits="userSpaceOnUse" x1="0" y1="440" x2="0" y2="900">
  <stop offset="0" stop-color="#101018"/><stop offset="1" stop-color="#07070C"/>
</linearGradient>
<filter id="glow" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation="10"/></filter>
</defs>''')
    # background, dot grid
    parts.append(f'<rect width="{W}" height="{H}" fill="{BG}"/>')
    dots = "".join(f'M{x},{y}h0' for y in range(24, H, 36) for x in range(24, W, 36))
    parts.append(f'<path d="{dots}" stroke="#16161F" stroke-width="3" stroke-linecap="round"/>')

    # top bar with hatch corners
    parts.append(hatch(0, 14, 70, 34)); parts.append(hatch(W - 70, 14, 70, 34))
    parts.append(grain_text("athenas-hacking-lab", 96, 50, 34, "#9EE7FF", "700"))
    parts.append(grain_text("arch linux + blackarch", W - 96, 50, 34, "#F0C987", "700", "end"))
    parts.append(f'<line x1="96" y1="66" x2="{W-96}" y2="66" stroke="#22222F" stroke-width="2"/>')

    # title: ATHENA
    cell = 44
    t_rects = bitmap_rects("ATHENA", 0, 108, cell)
    tw = len("ATHENA") * 6 * cell - cell
    dx = (W - tw) // 2
    t_rects = [(x + dx, y, w, h) for x, y, w, h in t_rects]
    parts.append(f'<g filter="url(#glow)" opacity="0.55">{rects_svg(t_rects, "url(#title)")}</g>')
    parts.append(rects_svg(t_rects, "url(#title)"))
    # scanlines on the letters, every other row dark
    scan = []
    for y in range(108, 108 + 7 * cell, cell):
        scan.append(f'<rect x="0" y="{y + int(cell*0.62)}" width="{W}" height="{int(cell*0.30)}" fill="#000" opacity="0.22"/>')
    clip = "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}"/>' for x, y, w, h in t_rects)
    parts.append(f'<clipPath id="tclip">{clip}</clipPath><g clip-path="url(#tclip)">{"".join(scan)}</g>')

    # second line: HACKING / LAB, left
    c2 = 26
    r1 = bitmap_rects("HACKING", 90, 452, c2)
    r2 = bitmap_rects("LAB", 90, 664, c2)
    both = r1 + r2
    parts.append(f'<g filter="url(#glow)" opacity="0.5">{rects_svg(both, "url(#sub)")}</g>')
    parts.append(rects_svg(both, "url(#sub)"))
    scan2 = []
    for y in sorted(set(y for _, y, _, _ in both)):
        scan2.append(f'<rect x="0" y="{y + int(c2*0.62)}" width="{W}" height="{int(c2*0.30)}" fill="#000" opacity="0.22"/>')
    clip2 = "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}"/>' for x, y, w, h in both)
    parts.append(f'<clipPath id="sclip">{clip2}</clipPath><g clip-path="url(#sclip)">{"".join(scan2)}</g>')

    # monitor with the owl, right
    parts.append(monitor_svg(1216, 436))

    # prompt line
    py = 880
    parts.append(f'<text x="90" y="{py}" font-family="DejaVu Sans Mono" font-size="33" fill="{GREEN}">[lab@athena ~]$</text>')
    parts.append(f'<text x="404" y="{py}" font-family="DejaVu Sans Mono" font-size="33" fill="{WHITE}">sudo pacman -S blackarch</text>')

    # the wave, then the bottom bar
    parts.append(wave_svg())
    parts.append(f'<line x1="96" y1="1084" x2="{W-96}" y2="1084" stroke="#22222F" stroke-width="2"/>')
    parts.append(hatch(0, 1098, 70, 34)); parts.append(hatch(W - 70, 1098, 70, 34))
    parts.append(grain_text("bug bounty  ·  pentesting  ·  red teaming  ·  hack the box  ·  smart contracts  ·  reversing  ·  cloud",
                             W // 2, 1132, 30, WHITE, "600", "middle", ls=0))
    parts.append("</svg>")
    return "".join(parts)

svg = build()
here = os.path.dirname(os.path.abspath(__file__))
svg_path = os.path.join(tempfile.gettempdir(), "athena-lab-banner.svg")
open(svg_path, "w").write(svg)
subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), "-o", os.path.join(here, "banner.png"), svg_path], check=True)
print("ok")
