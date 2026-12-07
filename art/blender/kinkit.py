"""Wildkin sprite kit: builds chibi models from primitives, renders them with
cel shading in Blender, then turns the render into clean pixel art
(nearest-sampled, 1px coloured outline, part lines).

Run: flatpak run --filesystem=<repo> org.blender.Blender -b --factory-startup -P kinkit.py -- <out_dir> [names...]
"""
import bpy, math, sys, os
import numpy as np
from mathutils import Vector

SS = 4  # supersampling factor before pixelation


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def srgb_to_lin(c):
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)


# ---------------------------------------------------------------- scene
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.film_transparent = True
    sc.render.dither_intensity = 0.0
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    try:
        sc.eevee.taa_render_samples = 4
    except Exception:
        pass
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1)
    sc.world = w
    sun = bpy.data.lights.new('sun', 'SUN')
    sun.energy = 3.2
    sun.angle = 0.05
    sun.use_shadow = False
    so = bpy.data.objects.new('sun', sun)
    so.rotation_euler = (math.radians(40), math.radians(-30), math.radians(-25))
    sc.collection.objects.link(so)
    return sc


PARTS = []  # (obj, colour hex, line flag)


def toon_mat(hexcol, emissive=False):
    base = Vector(hexc(hexcol))
    shadow = Vector((base.x * 0.62 + 0.02, base.y * 0.55 + 0.01, base.z * 0.72 + 0.06))
    light = Vector([min(1, v * 1.12 + 0.04) for v in base])
    m = bpy.data.materials.new('t_' + hexcol)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    em = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(em.outputs[0], out.inputs[0])
    if emissive:
        em.inputs[0].default_value = (*srgb_to_lin(tuple(base)), 1)
        return m
    dif = nt.nodes.new('ShaderNodeBsdfDiffuse')
    s2r = nt.nodes.new('ShaderNodeShaderToRGB')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(dif.outputs[0], s2r.inputs[0])
    nt.links.new(s2r.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], em.inputs[0])
    cr = ramp.color_ramp
    cr.interpolation = 'CONSTANT'
    cr.elements[0].position = 0.0
    cr.elements[0].color = (*srgb_to_lin(tuple(shadow)), 1)
    cr.elements[1].position = 0.16
    cr.elements[1].color = (*srgb_to_lin(tuple(base)), 1)
    e = cr.elements.new(0.72)
    e.color = (*srgb_to_lin(tuple(light)), 1)
    return m


def _finish(o, col, line=True, emissive=False, smooth=True):
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
    o.data.materials.append(toon_mat(col, emissive))
    PARTS.append((o, col, line))
    return o


def sphere(loc, scale, col, rot=(0, 0, 0), line=True, emissive=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, location=loc)
    o = bpy.context.active_object
    o.scale = scale if isinstance(scale, (tuple, list)) else (scale,) * 3
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, col, line, emissive)


def cone(loc, r1, r2, depth, col, rot=(0, 0, 0), line=True, verts=24, emissive=False):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    o = bpy.context.active_object
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, col, line, emissive, smooth=verts > 6)


def cyl(loc, r, depth, col, rot=(0, 0, 0), line=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=r, depth=depth, location=loc)
    o = bpy.context.active_object
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, col, line)


def box(loc, scale, col, rot=(0, 0, 0), line=True):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object
    o.scale = scale
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, col, line, smooth=False)


def face_y(head, sc, x, z, out=0.0):
    """y of the front surface of an ellipsoid head (centre head, radii sc) at x, z."""
    cx, cy, cz = head
    rx, ry, rz = sc if isinstance(sc, (tuple, list)) else (sc,) * 3
    k = 1 - (x / rx) ** 2 - ((z - cz) / rz) ** 2
    return cy - ry * math.sqrt(max(k, 0.0)) - out


def eyes(x, y, z, r=0.1, sy=0.55, col='#1d1424', glow=False, head=None, hs=None):
    if head is not None:
        y = face_y(head, hs, x, z, out=-r * sy * 0.3)
    for s in (-1, 1):
        sphere((s * x, y, z), (r, r * sy, r * 1.25), col, line=False, emissive=glow)
        if not glow:
            sphere((s * x - 0.03 * s + 0.02, y - r * sy * 0.8, z + r * 0.45), r * 0.38, '#ffffff', line=False, emissive=True)


# ---------------------------------------------------------------- render + pixelate
def render_pass(sc, path, idpass):
    mats = {}
    if idpass:
        for i, (o, col, line) in enumerate(PARTS):
            mats[o.name] = o.data.materials[0]
            m = bpy.data.materials.new('id%d' % i)
            m.use_nodes = True
            nt = m.node_tree
            nt.nodes.clear()
            out = nt.nodes.new('ShaderNodeOutputMaterial')
            em = nt.nodes.new('ShaderNodeEmission')
            v = srgb_to_lin(((i + 1) * 8 / 255.0,) * 3)[0]
            em.inputs[0].default_value = (v, 0, 0, 1)
            nt.links.new(em.outputs[0], out.inputs[0])
            o.data.materials[0] = m
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    if idpass:
        for o, col, line in PARTS:
            o.data.materials[0] = mats[o.name]
    img = bpy.data.images.load(path)
    w, h = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(img)
    return a


def setup_camera(sc, n, elev, azim, pad=1.08):
    pts = []
    for o, _, _ in PARTS:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    ctr = (lo + hi) / 2
    rad = max((p - ctr).length for p in pts)
    cam = bpy.data.cameras.new('cam')
    cam.type = 'ORTHO'
    cam.ortho_scale = rad * 2 * pad
    co = bpy.data.objects.new('cam', cam)
    sc.collection.objects.link(co)
    e, a = math.radians(elev), math.radians(azim)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    co.location = ctr + d * (rad * 4)
    co.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = co
    sc.render.resolution_x = sc.render.resolution_y = n * SS


def pixelate(col, ids, n, outline='#1c1228'):
    c = SS // 2
    rgb = col[c::SS, c::SS, :3].copy()
    alpha = col[:, :, 3].reshape(n, SS, n, SS).mean(axis=(1, 3)) > 0.5
    idm = np.rint(ids[c::SS, c::SS, 0] * 255 / 8).astype(int)
    idm[~alpha] = 0
    noline = {i + 1 for i, (_, _, line) in enumerate(PARTS) if not line}
    out = np.zeros((n, n, 4), np.float32)
    out[..., :3] = rgb
    out[..., 3] = alpha
    # part lines: darken a pixel whose left/top neighbour is a different, line-drawing part
    for dy, dx in ((0, -1), (-1, 0)):
        nb = np.roll(idm, (1 if dy else 0, 1 if dx else 0), axis=(0, 1))
        diff = alpha & (nb != idm) & (nb != 0)
        for k in noline:
            diff &= (idm != k) & (nb != k)
        out[diff, :3] *= 0.5
    # outer outline on transparent neighbours
    ol = np.array(hexc(outline), np.float32)
    grow = np.zeros_like(alpha)
    for sh in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        grow |= np.roll(alpha, sh, axis=(0, 1))
    edge = grow & ~alpha
    out[edge, :3] = ol
    out[edge, 3] = 1
    # crop
    ys, xs = np.where(out[..., 3] > 0)
    return out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def save_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.pixels = arr[::-1].ravel().tolist()
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def make_sprite(builder, n, elev, azim, path, tmp, **kw):
    sc = reset()
    PARTS.clear()
    builder(**kw)
    setup_camera(sc, n, elev, azim)
    col = render_pass(sc, tmp + '_c.png', False)
    ids = render_pass(sc, tmp + '_i.png', True)
    save_png(pixelate(col, ids, n), path)


# ---------------------------------------------------------------- models
def keeper(skin='#c98a5e', hair='#2b1d1a', jacket='#d2483a', pants='#2e3a5e', pack='#e8b33a', elder=False):
    for s in (-1, 1):
        sphere((s * 0.16, 0, 0.1), (0.13, 0.17, 0.09), '#3a2a22')
        cyl((s * 0.15, 0, 0.3), 0.11, 0.32, pants)
    if elder:
        cone((0, 0, 0.62), 0.42, 0.26, 0.75, jacket)
    else:
        sphere((0, 0, 0.7), (0.38, 0.3, 0.38), jacket)
        box((0, -0.27, 0.66), (0.06, 0.02, 0.5), '#f2e6cc', line=False)
        box((0, 0.32, 0.75), (0.42, 0.18, 0.42), pack)
    for s in (-1, 1):
        sphere((s * 0.42, 0, 0.72), (0.12, 0.12, 0.26), jacket, rot=(0, s * 14, 0))
        sphere((s * 0.47, -0.02, 0.48), 0.09, skin)
    sphere((0, 0, 1.38), (0.56, 0.52, 0.52), skin)
    sphere((0, 0.08, 1.52), (0.6, 0.56, 0.46), hair)
    sphere((0, -0.3, 1.66), (0.42, 0.26, 0.16), hair)
    for s in (-1, 1):
        sphere((s * 0.55, 0, 1.36), 0.09, skin)
    eyes(0.2, 0, 1.36, r=0.1, head=(0, 0, 1.38), hs=(0.56, 0.52, 0.52))
    sphere((0, -0.5, 1.2), (0.06, 0.02, 0.025), '#7a3b2e', line=False)
    if elder:
        sphere((0, -0.3, 1.12), (0.3, 0.2, 0.22), '#e8e8e8')


def cindrel():
    sphere((0, 0.15, 0.38), (0.42, 0.5, 0.36), '#ff7a3d')
    sphere((0, -0.12, 0.34), (0.26, 0.2, 0.24), '#ffe1c2')
    for x in (-0.24, 0.24):
        for y in (-0.15, 0.42):
            sphere((x, y, 0.08), (0.11, 0.12, 0.1), '#d4581f')
    sphere((0.08, 0.8, 0.82), (0.32, 0.32, 0.58), '#ff7a3d', rot=(-30, 12, 0))
    sphere((0.14, 1.04, 1.28), 0.3, '#ffcf4d')
    cone((0.16, 1.08, 1.62), 0.2, 0.0, 0.42, '#ffe36a', rot=(-12, 8, 0))
    sphere((0, -0.05, 0.92), 0.5, '#ff8a4a')
    sphere((0, -0.4, 0.8), (0.24, 0.18, 0.16), '#ffe1c2')
    sphere((0, -0.6, 0.84), 0.05, '#1d1424', line=False)
    for s in (-1, 1):
        cone((s * 0.3, 0.02, 1.36), 0.17, 0.0, 0.42, '#ff7a3d', rot=(0, s * 22, 0), verts=24)
        cone((s * 0.3, -0.06, 1.33), 0.09, 0.0, 0.3, '#ffd84d', rot=(0, s * 22, 0), line=False)
    eyes(0.19, 0, 0.98, r=0.12, head=(0, -0.05, 0.92), hs=0.5)


def drizzlet():
    sphere((0, 0.4, 0.22), (0.18, 0.4, 0.07), '#2f86c0', rot=(20, 0, 0))
    sphere((0, 0.05, 0.42), (0.42, 0.4, 0.42), '#4aa8e0')
    sphere((0, -0.2, 0.38), (0.25, 0.18, 0.28), '#e2f5ff')
    for s in (-1, 1):
        sphere((s * 0.22, -0.2, 0.08), (0.12, 0.14, 0.08), '#2f86c0')
        sphere((s * 0.36, -0.18, 0.46), (0.09, 0.1, 0.16), '#4aa8e0', rot=(0, s * 20, 0))
        sphere((s * 0.38, 0, 1.22), 0.1, '#2f86c0')
    sphere((0, 0, 0.98), 0.46, '#4aa8e0')
    sphere((0, -0.34, 0.86), (0.2, 0.16, 0.13), '#e2f5ff')
    sphere((0, -0.48, 0.9), 0.045, '#1d1424', line=False)
    cone((0, 0.05, 1.5), 0.14, 0.0, 0.32, '#8fdcff')
    sphere((0, 0.05, 1.42), 0.14, '#8fdcff')
    eyes(0.18, 0, 1.04, r=0.12, head=(0, 0, 0.98), hs=0.46)


def sproutle():
    for s in (-1, 1):
        sphere((s * 0.24, -0.1, 0.08), (0.14, 0.16, 0.09), '#3e8f39')
    sphere((0, 0, 0.55), (0.56, 0.52, 0.52), '#5cbf4e')
    sphere((0, -0.3, 0.45), (0.32, 0.22, 0.28), '#d6f2b0')
    cyl((0, 0, 1.12), 0.04, 0.24, '#3e8f39')
    sphere((-0.2, 0, 1.3), (0.26, 0.1, 0.12), '#8ad864', rot=(0, 25, 0))
    sphere((0.22, 0, 1.34), (0.3, 0.11, 0.13), '#6fcf52', rot=(0, -30, 0))
    sphere((0.42, -0.4, 0.62), 0.07, '#ff9bbd', line=False)
    sphere((-0.42, -0.4, 0.62), 0.07, '#ff9bbd', line=False)
    eyes(0.2, 0, 0.68, r=0.12, head=(0, 0, 0.55), hs=(0.56, 0.52, 0.52))


def mossback():
    for x in (-0.38, 0.38):
        for y in (-0.25, 0.3):
            cyl((x, y, 0.14), 0.13, 0.28, '#a88a5a')
    sphere((0, 0.05, 0.36), (0.68, 0.62, 0.24), '#8a6a43')
    sphere((0, 0.05, 0.5), (0.62, 0.58, 0.4), '#3f8a3a')
    for (x, y, z, r) in ((-0.25, -0.1, 0.84, 0.13), (0.2, 0.2, 0.86, 0.11), (0.35, -0.2, 0.72, 0.09), (-0.4, 0.25, 0.72, 0.1)):
        sphere((x, y, z), r, '#7fcf5a')
    sphere((0.05, -0.05, 0.92), 0.06, '#ff7aa8', line=False)
    sphere((0, -0.66, 0.5), (0.24, 0.24, 0.22), '#b8925e')
    eyes(0.1, 0, 0.56, r=0.07, head=(0, -0.66, 0.5), hs=(0.24, 0.24, 0.22))


def glimmerfin():
    sphere((0, 0, 0.5), (0.55, 0.36, 0.38), '#3fa7d6')
    sphere((-0.05, -0.12, 0.42), (0.4, 0.25, 0.22), '#d9f2fb')
    cone((0.62, 0, 0.52), 0.32, 0.0, 0.4, '#ffd84d', rot=(0, 90, 0), verts=4)
    cone((0, 0.02, 0.9), 0.24, 0.0, 0.3, '#ffd84d', rot=(0, 0, 0), verts=3)
    for s in (-1, 1):
        sphere((0.05, s * 0.3, 0.32), (0.16, 0.05, 0.1), '#ffd84d', rot=(30 * s, 0, 0))
    sphere((-0.34, -0.28, 0.58), (0.09, 0.06, 0.11), '#1d1424', line=False)
    sphere((-0.36, -0.33, 0.62), 0.035, '#ffffff', line=False, emissive=True)
    for (x, z) in ((0.2, 0.7), (-0.1, 0.25), (0.35, 0.35)):
        sphere((x, -0.3, z), 0.03, '#fff6b0', line=False, emissive=True)


def pebbun():
    sphere((0, 0, 0.4), (0.48, 0.44, 0.42), '#9c8566')
    for s in (-1, 1):
        sphere((s * 0.22, -0.18, 0.06), (0.13, 0.13, 0.08), '#7d6a50')
        cone((s * 0.18, 0.05, 1.08), 0.13, 0.05, 0.62, '#9c8566', rot=(0, s * 14, 0), verts=6)
    sphere((0, -0.05, 0.86), (0.4, 0.38, 0.34), '#b19a78')
    cone((0, -0.32, 1.08), 0.07, 0.0, 0.18, '#7fe3ff', verts=4, rot=(-25, 0, 0))
    sphere((0, -0.38, 0.76), 0.04, '#5a3a3a', line=False)
    eyes(0.15, 0, 0.88, r=0.1, head=(0, -0.05, 0.86), hs=(0.4, 0.38, 0.34))


def ventail():
    sphere((0, 0, 0.55), (0.42, 0.4, 0.45), '#9ad7e8')
    sphere((0, -0.22, 0.48), (0.26, 0.2, 0.28), '#f0fbff')
    for s in (-1, 1):
        sphere((s * 0.48, 0.08, 0.6), (0.34, 0.1, 0.18), '#6fbad3', rot=(0, s * -28, 0))
        cone((s * 0.12, -0.05, 0.08), 0.06, 0.0, 0.18, '#ffb23d', rot=(180, 0, 0), verts=8)
    cone((0, 0.42, 0.5), 0.15, 0.0, 0.42, '#6fbad3', rot=(-70, 0, 0), verts=12)
    cone((0, 0.05, 1.08), 0.1, 0.0, 0.32, '#6fbad3', rot=(-20, 0, 0), verts=12)
    cone((0, -0.46, 0.7), 0.07, 0.0, 0.18, '#ffb23d', rot=(90, 0, 0), verts=12)
    eyes(0.16, 0, 0.74, r=0.1, head=(0, 0, 0.55), hs=(0.42, 0.4, 0.45))


def murkling():
    sphere((0, 0, 0.45), (0.46, 0.42, 0.45), '#6a4b9c')
    for s in (-1, 1):
        cone((s * 0.28, 0.05, 0.98), 0.14, 0.0, 0.42, '#6a4b9c', rot=(0, s * 28, 0))
        sphere((s * 0.3, -0.1, 0.08), (0.12, 0.13, 0.08), '#4b3374')
        sphere((s * 0.18, -0.38, 0.6), (0.09, 0.05, 0.06), '#ffd84d', line=False, emissive=True)
    sphere((0, -0.33, 0.38), (0.18, 0.1, 0.08), '#3a2560', line=False)
    for (x, z) in ((-0.5, 0.9), (0.55, 0.75)):
        sphere((x, 0.1, z), 0.06, '#b9a3e3', line=False, emissive=True)


def tree():
    cyl((0, 0, 0.35), 0.16, 0.7, '#7a4a2a')
    sphere((0, 0, 1.05), 0.62, '#2f7a3a')
    sphere((-0.28, -0.2, 1.2), 0.38, '#3f9a4a')
    sphere((0.25, -0.15, 1.35), 0.32, '#4fae55')


def house(roof='#d9603b', wall='#f3e6c8'):
    box((0, 0, 0.5), (2.0, 1.4, 1.0), wall)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=1.6, depth=0.9, location=(0, 0, 1.45))
    o = bpy.context.active_object
    o.scale = (1.0, 0.72, 1)
    o.rotation_euler = (0, 0, math.radians(45))
    _finish(o, roof, smooth=False)
    box((0, -0.71, 0.32), (0.36, 0.04, 0.64), '#7a4a2a')
    for x in (-0.6, 0.6):
        box((x, -0.71, 0.58), (0.34, 0.04, 0.28), '#8fd6f2')
    box((0.6, 0.2, 1.75), (0.22, 0.22, 0.5), '#9a6a4a')


def charm():
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.5, depth=0.2, location=(0, 0, 0.5), rotation=(math.radians(90), 0, 0))
    o = bpy.context.active_object
    _finish(o, '#e8a93a', smooth=False)
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.38, depth=0.24, location=(0, 0, 0.5), rotation=(math.radians(90), 0, 0))
    _finish(bpy.context.active_object, '#ffcc4d', smooth=False)
    sphere((0, -0.13, 0.5), (0.13, 0.04, 0.24), '#3f8a3a')
    bpy.ops.mesh.primitive_torus_add(major_radius=0.12, minor_radius=0.04, location=(0, 0, 1.08), rotation=(math.radians(90), 0, 0))
    _finish(bpy.context.active_object, '#c98a2a')


def rock():
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.6, location=(0, 0, 0.35))
    o = bpy.context.active_object
    o.scale = (1.2, 0.9, 0.75)
    _finish(o, '#7d7490', smooth=False)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.32, location=(0.55, -0.2, 0.2))
    _finish(bpy.context.active_object, '#8f87a3', smooth=False)


def crystal():
    for (x, h, r) in ((0, 0.9, 0.16), (0.2, 0.6, 0.12), (-0.18, 0.5, 0.1)):
        cone((x, 0, h / 2), r, 0.0, h, '#7fe3ff', verts=5, rot=(0, x * 60, 0))


SPRITES = {
    # name: (builder, size, elevation, azimuth, kwargs)
    'player_front':  (keeper, 48, 30, 15, {}),
    'player_back':   (keeper, 48, 30, 180 + 15, {}),
    'player_title':  (keeper, 120, 18, 22, {}),
    'elder_front':   (keeper, 48, 28, -18, {'jacket': '#7a5ca8', 'hair': '#d8d8e0', 'skin': '#e3b48c', 'elder': True}),
    'cindrel_front': (cindrel, 96, 20, 28, {}),
    'cindrel_back':  (cindrel, 184, 14, 180 + 60, {}),
    'cindrel_small': (cindrel, 34, 30, 30, {}),
    'drizzlet_front': (drizzlet, 96, 20, 24, {}),
    'sproutle_front': (sproutle, 96, 20, -24, {}),
    'mossback_front': (mossback, 150, 22, -32, {}),
    'glimmerfin_front': (glimmerfin, 96, 20, -15, {}),
    'pebbun_front':  (pebbun, 96, 20, 24, {}),
    'ventail_front': (ventail, 96, 20, 24, {}),
    'murkling_front': (murkling, 96, 20, 24, {}),
    'tree':          (tree, 64, 35, 0, {}),
    'rock':          (rock, 48, 35, 0, {}),
    'crystal':       (crystal, 26, 30, 0, {}),
    'charm':         (charm, 60, 15, 20, {}),
    'house':         (house, 132, 32, 0, {}),
    'shrine':        (house, 116, 32, 0, {'roof': '#3f8fd6', 'wall': '#fff7e0'}),
    'cindrel_icon': (cindrel, 44, 22, 22, {}),
    'mossback_icon': (mossback, 44, 22, 22, {}),
    'glimmerfin_icon': (glimmerfin, 44, 22, 22, {}),
    'pebbun_icon': (pebbun, 44, 22, 22, {}),
    'ventail_icon': (ventail, 44, 22, 22, {}),
    'murkling_icon': (murkling, 44, 22, 22, {}),
    'cindrel_title': (cindrel, 100, 18, 25, {}),
    'drizzlet_title': (drizzlet, 100, 18, 10, {}),
    'sproutle_title': (sproutle, 100, 18, -25, {}),
}

if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    out = argv[0] if argv else os.path.join(os.path.dirname(__file__), '..', 'out')
    names = argv[1:] or list(SPRITES)
    tmp = os.path.join(out, '_tmp')
    os.makedirs(tmp, exist_ok=True)
    for nm in names:
        b, n, el, az, kw = SPRITES[nm]
        make_sprite(b, n, el, az, os.path.join(out, nm + '.png'), os.path.join(tmp, nm), **kw)
        print('SPRITE', nm)
