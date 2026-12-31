#!/usr/bin/env python3
"""Writes Kartuli/letter_strokes.json: a pen path through the middle of each of the 33 letters.

The name card (NameCardScene.swift) draws a letter as if it were being written: it uncovers the font's own outline
along these paths. They are computed from Kartuli/Fonts/NotoSerifGeorgian.ttf at weight 700 (the weight Typo.georgian
uses), by thinning the filled glyph to its centre line and walking it from the top left. The order is a drawing order
that looks natural, NOT a taught stroke order: a native speaker has not checked it, so the app must not call it one.

Units: 1000 per em, y up, from the glyph's origin. Each stroke is a flat list [x, y, r, x, y, r, ...], r being the
half width of the letter at that point.

Usage: pip install cairocffi scikit-image scipy numpy fonttools; python3 scripts/build_letter_strokes.py [preview.png]
"""
import json
import math
import os
import sys

import cairocffi as cairo
import numpy as np
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from scipy.ndimage import convolve, distance_transform_edt, gaussian_filter1d
from skimage.morphology import skeletonize

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LETTERS = "აბგდევზთიკლმნოპჟრსტუფქღყშჩცძწჭხჯჰ"
SCALE = 0.5  # pixels per font unit
PAD, W, H = 200, 1500, 1700  # font units

font = TTFont(os.path.join(ROOT, "Kartuli/Fonts/NotoSerifGeorgian.ttf"))
axes = {a.axisTag: a.defaultValue for a in font["fvar"].axes}
axes["wght"] = 700
font = instantiateVariableFont(font, axes)
glyphset, cmap, upem = font.getGlyphSet(), font.getBestCmap(), font["head"].unitsPerEm
unit = 1000 / upem


def outline(ctx, char):
    pen = DecomposingRecordingPen(glyphset)
    glyphset[cmap[ord(char)]].draw(pen)
    at = (0, 0)
    for op, args in pen.value:
        if op == "moveTo":
            at = args[0]; ctx.move_to(*at)
        elif op == "lineTo":
            at = args[0]; ctx.line_to(*at)
        elif op == "curveTo":
            ctx.curve_to(*args[0], *args[1], *args[2]); at = args[2]
        elif op == "qCurveTo":
            offs, end = list(args[:-1]), args[-1]
            for i, c in enumerate(offs):
                e = end if i == len(offs) - 1 else ((c[0] + offs[i + 1][0]) / 2, (c[1] + offs[i + 1][1]) / 2)
                ctx.curve_to(at[0] + 2 / 3 * (c[0] - at[0]), at[1] + 2 / 3 * (c[1] - at[1]),
                             e[0] + 2 / 3 * (c[0] - e[0]), e[1] + 2 / 3 * (c[1] - e[1]), *e)
                at = e
        elif op == "closePath":
            ctx.close_path()


def raster(char):
    w, h = int(W * SCALE), int(H * SCALE)
    surface = cairo.ImageSurface(cairo.FORMAT_A8, w, h)
    ctx = cairo.Context(surface)
    ctx.translate(PAD * SCALE, (H - 500) * SCALE)
    ctx.scale(SCALE * unit, -SCALE * unit)
    outline(ctx, char)
    ctx.fill()
    buf = np.frombuffer(surface.get_data(), np.uint8).reshape(h, surface.get_stride())[:, :w]
    return buf > 127


def to_units(p):
    return (p[1] + 0.5) / SCALE - PAD, (H - 500) - (p[0] + 0.5) / SCALE


def graph(sk):
    """Edges between ends and junctions of a one-pixel skeleton: [(nodeA, nodeB, [pixels])], plus node centres."""
    pix = set(map(tuple, np.argwhere(sk)))
    nb = lambda p: [(p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if (a or b) and (p[0] + a, p[1] + b) in pix]
    special = {p for p in pix if len(nb(p)) != 2}
    node, centres = {}, []
    for p in special:
        if p in node:
            continue
        group, todo = [], [p]
        node[p] = len(centres)
        while todo:
            q = todo.pop(); group.append(q)
            for r in nb(q):
                if r in special and r not in node:
                    node[r] = len(centres); todo.append(r)
        centres.append(tuple(np.mean(group, axis=0)))
    edges, used = [], set()
    for p in special:
        for q in nb(p):
            if q in special or q in used:
                continue
            path, prev, cur = [p], p, q
            while cur not in special:
                path.append(cur); used.add(cur)
                nxt = [r for r in nb(cur) if r != prev and r not in used]
                if not nxt:
                    break
                near = [r for r in nxt if r in special]
                prev, cur = cur, (near or nxt)[0]
            if cur in special:
                path.append(cur)
                edges.append([node[p], node[cur], path])
    rest = pix - special - used
    while rest:  # a closed ring with no junction
        start = min(rest); path, cur = [start], start; rest.discard(start)
        while True:
            nxt = [r for r in nb(cur) if r in rest]
            if not nxt:
                break
            cur = nxt[0]; path.append(cur); rest.discard(cur)
        path.append(start)
        centres.append(start); edges.append([len(centres) - 1] * 2 + [path])
    return edges, centres


def length(path):
    a = np.array(path, float)
    return np.hypot(*np.diff(a, axis=0).T).sum() if len(a) > 1 else 0


def prune(sk, dist):
    """Drop whiskers: dead-end edges barely longer than the letter is thick there."""
    while True:
        edges, centres = graph(sk)
        degree = np.zeros(len(centres), int)
        for a, b, _ in edges:
            degree[a] += 1; degree[b] += 1
        worst = None
        for a, b, path in edges:
            if a == b or (degree[a] > 1) == (degree[b] > 1):
                continue
            joint = path[0] if degree[a] > 1 else path[-1]
            j = tuple(int(round(v)) for v in joint)
            if length(path) < 1.35 * dist[j] + 6 and (worst is None or length(path) < length(worst[2])):
                worst = (a, b, path)
        if worst is None:
            return edges, centres
        a, b, path = worst
        for p in (path[1:] if degree[a] > 1 else path[:-1]):
            sk[p] = False
        end = path[-1] if degree[a] > 1 else path[0]
        sk[end] = False
        sk[:] = skeletonize(sk)


def heading(path, at_end, reach=22):
    a = np.array(path, float)
    a = a if not at_end else a[::-1]
    k = min(reach, len(a) - 1)
    v = a[k] - a[0]
    return v / (np.hypot(*v) or 1)


def walk(edges, centres):
    left = list(range(len(edges)))
    degree = {}
    for a, b, _ in edges:
        degree[a] = degree.get(a, 0) + 1; degree[b] = degree.get(b, 0) + 1
    strokes, seen = [], set()
    while left:
        nodes = {n for i in left for n in edges[i][:2]}
        deg = {n: sum((edges[i][0] == n) + (edges[i][1] == n) for i in left) for n in nodes}
        joined = [n for n in nodes if n in seen]
        ends = [n for n in nodes if deg[n] % 2 == 1]
        pool = joined or ends or list(nodes)
        # The first stroke starts at the top left; later ones branch off what is already there.
        node = min(pool, key=lambda n: centres[n][0] * 1.0 + centres[n][1] * 0.75)
        stroke, direction = [], None
        while True:
            options = [(i, e) for i in left for e in (0, 1) if edges[i][e] == node]
            if not options:
                break
            if direction is None:
                pick = min(options, key=lambda o: heading(edges[o[0]][2], o[1] == 1)[1] * 0.6 + heading(edges[o[0]][2], o[1] == 1)[0])
            else:
                pick = max(options, key=lambda o: float(np.dot(direction, heading(edges[o[0]][2], o[1] == 1))))
                # A pen does not double back on itself: lift it and start the branch afresh.
                if float(np.dot(direction, heading(edges[pick[0]][2], pick[1] == 1))) < -0.55:
                    break
            i, e = pick
            path = edges[i][2] if e == 0 else edges[i][2][::-1]
            stroke += path if not stroke else path[1:]
            left.remove(i); seen.add(node)
            node = edges[i][1 - e]; seen.add(node)
            direction = -heading(edges[i][2], e == 0)
        strokes.append(stroke)
    return strokes


def smooth(stroke, dist):
    a = np.array(stroke, float)
    closed = len(a) > 20 and np.hypot(*(a[0] - a[-1])) < 3
    r = np.array([dist[int(p[0]), int(p[1])] for p in stroke], float)
    if len(a) > 8:
        ends = a[0].copy(), a[-1].copy()
        mode = "wrap" if closed else "nearest"
        a = gaussian_filter1d(a, 5, axis=0, mode=mode)
        r = gaussian_filter1d(r, 4, mode=mode)
        if not closed:
            a[0], a[-1] = ends
    # Even steps of about 14 font units.
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(a, axis=0).T))])
    n = max(2, int(round(d[-1] / (14 * SCALE))) + 1)
    t = np.linspace(0, d[-1], n)
    return [(np.interp(x, d, a[:, 0]), np.interp(x, d, a[:, 1]), np.interp(x, d, r)) for x in t]


def build(char):
    mask = raster(char)
    dist = distance_transform_edt(mask)
    edges, centres = prune(skeletonize(mask), dist)
    out = []
    for stroke in walk(edges, centres):
        flat = []
        for y, x, r in smooth(stroke, dist):
            ux, uy = to_units((y, x))
            flat += [round(ux), round(uy), round(r / SCALE)]
        out.append(flat)
    return out, mask


def preview(data, masks, path):
    cell = 330
    cols = 9
    rows = math.ceil(len(data) / cols)
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, cols * cell, rows * cell)
    c = cairo.Context(s); c.set_source_rgb(1, 1, 1); c.paint()
    colours = [(0.8, 0.1, 0.2), (0.1, 0.4, 0.9), (0.1, 0.6, 0.3), (0.7, 0.4, 0)]
    for k, (char, strokes) in enumerate(data.items()):
        c.save(); c.translate((k % cols) * cell + 30, (k // cols) * cell + 215); c.scale(0.26, -0.26)
        c.save(); c.scale(unit, unit); outline(c, char); c.restore()
        c.set_source_rgb(0.82, 0.8, 0.84); c.fill()
        for j, f in enumerate(strokes):
            pts = [(f[i], f[i + 1]) for i in range(0, len(f), 3)]
            c.set_source_rgb(*colours[j % 4]); c.set_line_width(14)
            c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]; c.stroke()
            c.arc(*pts[0], 30, 0, 7); c.fill()
        c.restore()
    s.write_to_png(path)


if __name__ == "__main__":
    data, masks = {}, {}
    for char in LETTERS:
        data[char], masks[char] = build(char)
    with open(os.path.join(ROOT, "Kartuli", "letter_strokes.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")
    # Every part of every letter must be reached, or a piece would pop in at the end.
    for char, strokes in data.items():
        yy, xx = np.nonzero(masks[char])
        hit = np.zeros(len(yy), bool)
        for f_ in strokes:
            for i in range(0, len(f_), 3):
                px, py = (f_[i] + PAD) * SCALE, (H - 500 - f_[i + 1]) * SCALE
                hit |= (xx - px) ** 2 + (yy - py) ** 2 <= (f_[i + 2] * SCALE * 1.35 + 8) ** 2
        print(char, len(strokes), "strokes, covered", f"{hit.mean():.3f}")
    if len(sys.argv) > 1:
        preview(data, masks, sys.argv[1])
