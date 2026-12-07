"""Compose 480x270 pixel-art mockup scenes from rendered sprites + procedural tiles.
Run inside Blender (for numpy + PNG io):
  blender -b --factory-startup -P scenes.py -- <sprite_dir> <out_dir>
"""
import bpy, sys, os
import numpy as np

argv = sys.argv[sys.argv.index('--') + 1:]
SP, OUT = argv[0], argv[1]
W, H = 480, 270
rng = np.random.default_rng(7)


def hexc(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def load(name):
    im = bpy.data.images.load(os.path.join(SP, name + '.png'))
    w, h = im.size
    a = np.array(im.pixels[:], np.float32).reshape(h, w, 4)[::-1].copy()
    bpy.data.images.remove(im)
    return a


def save(arr, name, scale=2):
    a = np.repeat(np.repeat(arr, scale, 0), scale, 1)
    h, w = a.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = a[::-1].ravel().tolist()
    img.filepath_raw = os.path.join(OUT, name + '.png')
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def canvas(col):
    c = np.zeros((H, W, 4), np.float32)
    c[..., :3] = hexc(col)
    c[..., 3] = 1
    return c


def blit(c, spr, x, y, anchor='bottom', flip=False, dim=1.0):
    """anchor bottom: (x, y) is the sprite's bottom-centre."""
    s = spr[:, ::-1] if flip else spr
    h, w = s.shape[:2]
    if anchor == 'bottom':
        x, y = x - w // 2, y - h
    x0, y0 = max(x, 0), max(y, 0)
    x1, y1 = min(x + w, W), min(y + h, H)
    if x1 <= x0 or y1 <= y0:
        return
    part = s[y0 - y:y1 - y, x0 - x:x1 - x]
    al = part[..., 3:4]
    c[y0:y1, x0:x1, :3] = part[..., :3] * dim * al + c[y0:y1, x0:x1, :3] * (1 - al)


def shadow(c, x, y, rx, ry, strength=0.25):
    yy, xx = np.mgrid[0:H, 0:W]
    m = ((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2 <= 1
    c[m, :3] *= (1 - strength)


def rect(c, x, y, w, h, col):
    c[max(y, 0):y + h, max(x, 0):x + w, :3] = hexc(col)


def ellipse(c, cx, cy, rx, ry, col, outline=None, rim=None):
    yy, xx = np.mgrid[0:H, 0:W]
    d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
    if outline:
        d2 = ((xx - cx) / (rx + 1)) ** 2 + ((yy - cy) / (ry + 1)) ** 2
        c[d2 <= 1, :3] = hexc(outline)
    c[d <= 1, :3] = hexc(col)
    if rim:
        top = (d <= 1) & (((xx - cx) / rx) ** 2 + ((yy - cy + 2) / ry) ** 2 > 1)
        c[top, :3] = hexc(rim)


def tile_fill(c, tile, x, y, w, h):
    th, tw = tile.shape[:2]
    for ty in range(y, y + h, th):
        for tx in range(x, x + w, tw):
            hh, ww = min(th, y + h - ty, H - ty), min(tw, x + w - tx, W - tx)
            if hh > 0 and ww > 0:
                c[ty:ty + hh, tx:tx + ww, :3] = tile[:hh, :ww, :3]


# ------------------------------------------------------------ tiles (32px)
def t_grass(seed=1):
    r = np.random.default_rng(seed)
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#7cc25a')
    for _ in range(7):
        x, y = r.integers(1, 30), r.integers(2, 30)
        t[y, x] = hexc('#5fa846'); t[y - 1, x - 1] = hexc('#5fa846'); t[y - 1, x + 1] = hexc('#5fa846')
    for _ in range(5):
        x, y = r.integers(0, 32), r.integers(0, 32)
        t[y, x] = hexc('#9ad670')
    return t


def t_tall():
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#4f9a3e')
    for bx in range(0, 32, 8):
        for by in (4, 20):
            ox = bx + (4 if by == 20 else 0)
            for k, hgt in enumerate((9, 12, 8)):
                x = (ox + k * 2) % 32
                for i in range(hgt):
                    t[(by + 12 - i) % 32, x] = hexc('#2f6e2c') if i < 3 else hexc('#3c8a37')
                t[(by + 12 - hgt) % 32, x] = hexc('#9fdc74')
    t[[15, 31], :] = hexc('#3f8a35')
    return t


def t_path():
    r = np.random.default_rng(3)
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#e6cb92')
    for _ in range(6):
        x, y = r.integers(1, 30), r.integers(1, 30)
        t[y, x:x + 2] = hexc('#cdb07a'); t[y + 1, x:x + 2] = hexc('#f4e2b8')
    return t


def t_water(phase=0):
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#3a9fd4')
    t[16:] = hexc('#3496cb')
    for (x, y) in ((3 + phase, 6), (18 + phase, 14), (8 + phase, 24)):
        t[y, x % 32:(x % 32) + 6] = hexc('#8fd6f2')
    return t


def t_cave(seed=2):
    r = np.random.default_rng(seed)
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#4a4558')
    for _ in range(5):
        x, y = r.integers(1, 28), r.integers(1, 30)
        t[y, x:x + 3] = hexc('#3b3748'); t[y - 1, x:x + 3] = hexc('#5a5470')
    return t


def t_cavewall():
    t = np.zeros((32, 32, 3), np.float32)
    t[:] = hexc('#2b2736')
    for (x, y, w) in ((2, 4, 12), (18, 10, 10), (6, 18, 14), (20, 26, 9)):
        t[y:y + 5, x:x + w] = hexc('#3a3548'); t[y, x:x + w] = hexc('#4d4762')
    return t


SPR = {n[:-4]: load(n[:-4]) for n in os.listdir(SP) if n.endswith('.png') and not n.startswith('_')}


# ------------------------------------------------------------ overworld
def overworld():
    c = canvas('#7cc25a')
    g = [t_grass(i) for i in range(3)]
    for ty in range(0, H, 32):
        for tx in range(0, W, 32):
            gg = g[(tx * 7 + ty * 3) // 32 % 3]
            hh, ww = min(32, H - ty), 32
            c[ty:ty + hh, tx:tx + ww, :3] = gg[:hh]
    tile_fill(c, t_path(), 224, 0, 32, H)
    tile_fill(c, t_path(), 0, 160, W, 32)
    c[160, :, :3] = hexc('#c9ad74'); c[191, :, :3] = hexc('#c9ad74')
    c[:, 224, :3] = hexc('#c9ad74'); c[:, 255, :3] = hexc('#c9ad74')
    tile_fill(c, t_path(), 224, 160, 32, 32)
    tile_fill(c, t_tall(), 352, 200, 128, 70)
    c[199, 352:, :3] = hexc('#2f6e2c'); c[199:, 351, :3] = hexc('#2f6e2c')
    tile_fill(c, t_water(), 0, 212, 160, 58)
    c[210:212, 0:162, :3] = hexc('#f0dfb0'); c[212:214, 0:160, :3] = hexc('#2b86b4')
    for (x, y) in ((40, 120), (130, 130), (300, 140), (420, 128), (190, 232), (280, 236), (300, 110)):
        c[y, x, :3] = hexc('#ff7aa8'); c[y + 2, x + 3, :3] = hexc('#ffd84d'); c[y + 1, x - 2, :3] = hexc('#ffffff')
    for (x, y) in ((22, 74), (196, 70), (460, 78), (452, 196), (190, 270), (330, 226), (20, 210)):
        shadow(c, x, y - 2, 18, 5)
        blit(c, SPR['tree'], x, y)
    shadow(c, 96, 138, 54, 6, 0.18)
    blit(c, SPR['house'], 96, 140)
    shadow(c, 352, 138, 48, 6, 0.18)
    blit(c, SPR['shrine'], 352, 140)
    for (spr, x, y) in (('cindrel_small', 214, 190), ('player_front', 240, 184), ('elder_front', 276, 178)):
        shadow(c, x, y - 1, 9, 3, 0.3)
        blit(c, SPR[spr], x, y)
    save(c, 'scene_overworld')


# ------------------------------------------------------------ battle
def sky(c, top, bottom, y1):
    bands = 6
    a, b = hexc(top), hexc(bottom)
    for i in range(bands):
        t = i / (bands - 1)
        c[i * y1 // bands:(i + 1) * y1 // bands, :, :3] = a * (1 - t) + b * t


def hills(c, base, col, amp, freq, phase, outline):
    xs = np.arange(W)
    top = (base - amp * (0.6 * np.sin(xs * freq + phase) + 0.4 * np.sin(xs * freq * 2.3 + phase * 2))).astype(int)
    for x in xs:
        c[top[x]:, x, :3] = hexc(col)
        c[top[x], x, :3] = hexc(outline)


def battle_bg(night=False):
    c = canvas('#bfe6a8')
    if night:
        sky(c, '#2a2350', '#5a4a92', 150)
    else:
        sky(c, '#8fd3f0', '#d8f0f7', 150)
        for (x, y) in ((60, 26), (300, 16), (400, 52)):
            rect(c, x, y + 6, 46, 8, '#ffffff'); rect(c, x + 8, y, 24, 8, '#ffffff'); rect(c, x, y + 13, 46, 1, '#d6ebf2')
    hills(c, 112, '#6fb07a' if not night else '#3d3a6e', 10, 0.02, 1.0, '#4f8f5a' if not night else '#2e2b55')
    hills(c, 132, '#a6d48c' if not night else '#4a4580', 6, 0.015, 3.0, '#86b870' if not night else '#3a366a')
    c[150:, :, :3] = hexc('#bfe6a8' if not night else '#4a3c7e')
    for (x, y) in ((40, 170), (150, 240), (420, 230), (300, 180), (260, 255)):
        c[y, x:x + 6, :3] = hexc('#a6d48c' if not night else '#5a4a92')
    ellipse(c, 345, 132, 74, 15, '#93c977' if not night else '#5a4a92', outline='#6ea85a' if not night else '#3e3270', rim='#b2df98' if not night else '#6e5eaa')
    ellipse(c, 125, 196, 96, 20, '#93c977' if not night else '#5a4a92', outline='#6ea85a' if not night else '#3e3270', rim='#b2df98' if not night else '#6e5eaa')
    return c


def battle():
    c = battle_bg()
    blit(c, SPR['mossback_front'], 345, 140)
    blit(c, SPR['cindrel_back'], 125, 212)
    save(c, 'scene_battle')


def bond():
    c = battle_bg(night=True)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.sqrt((xx - 348) ** 2 + ((yy - 92) * 1.1) ** 2)
    for r, k in ((70, 0.10), (50, 0.12), (32, 0.15)):
        m = d < r
        c[m, :3] = c[m, :3] * (1 - k) + hexc('#ffe39a') * k
    blit(c, SPR['charm'], 348, 124)
    for (x, y, s) in ((300, 60, 3), (398, 70, 4), (318, 130, 2), (382, 120, 3), (350, 34, 2), (276, 98, 2), (420, 100, 2)):
        for i in range(-s, s + 1):
            c[y, x + i, :3] = hexc('#fff4c2'); c[y + i, x, :3] = hexc('#fff4c2')
    blit(c, SPR['cindrel_back'], 125, 212)
    save(c, 'scene_bond')


def title():
    c = canvas('#ffd9a0')
    sky(c, '#ffb877', '#ffe7b0', 190)
    ellipse(c, 380, 70, 26, 26, '#fff1c1')
    for (x, y) in ((40, 40), (250, 26), (180, 80)):
        rect(c, x, y + 6, 52, 8, '#fff6e6'); rect(c, x + 10, y, 26, 8, '#fff6e6')
    hills(c, 168, '#8fbf6a', 16, 0.012, 0.5, '#76a856')
    hills(c, 198, '#5f9e47', 14, 0.018, 2.0, '#4b8a38')
    hills(c, 232, '#3f7a35', 10, 0.022, 4.0, '#33682c')
    for (spr, x, y) in (('sproutle_title', 420, 254), ('drizzlet_title', 350, 246), ('cindrel_title', 276, 256), ('player_title', 190, 262)):
        shadow(c, x, y - 1, 28, 5, 0.25)
        blit(c, SPR[spr], x, y)
    save(c, 'scene_title')


def cave():
    c = canvas('#4a4558')
    for ty in range(0, H, 32):
        for tx in range(0, W, 32):
            t = t_cave((tx + ty) // 32 % 4)
            hh = min(32, H - ty)
            c[ty:ty + hh, tx:tx + 32, :3] = t[:hh]
    tile_fill(c, t_cavewall(), 0, 0, W, 48)
    tile_fill(c, t_cavewall(), 0, 236, W, 34)
    c[48, :, :3] = hexc('#1c1926'); c[235, :, :3] = hexc('#1c1926')
    for (x, y) in ((40, 72), (130, 66), (410, 70), (90, 234), (380, 234), (300, 120), (160, 170)):
        blit(c, SPR['rock'], x, y)
    for (x, y) in ((70, 70), (330, 122), (420, 232), (196, 232), (250, 66)):
        blit(c, SPR['crystal'], x, y)
    blit(c, SPR['murkling_icon'], 318, 176, dim=0.75)
    shadow(c, 240, 160, 9, 3, 0.3)
    blit(c, SPR['player_back'], 240, 160)
    blit(c, SPR['cindrel_small'], 240, 196)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.sqrt((xx - 240) ** 2 + ((yy - 150) * 1.3) ** 2)
    light = np.where(d < 90, 1.0, np.where(d < 140, 0.78, np.where(d < 200, 0.58, 0.42)))
    c[..., :3] *= light[..., None]
    for (x, y) in ((70, 66), (330, 118), (250, 62)):
        c[y - 1:y + 2, x - 1:x + 2, :3] = np.maximum(c[y - 1:y + 2, x - 1:x + 2, :3], hexc('#9feaff'))
    save(c, 'scene_cave')


for f in (overworld, battle, bond, title, cave):
    f()
    print('SCENE', f.__name__)
