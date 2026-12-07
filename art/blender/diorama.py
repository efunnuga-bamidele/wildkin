"""Test render: the Brookhollow crossroads as a lit 3D diorama (the '3D' art option).
blender -b --factory-startup -P diorama.py -- <out.png>
"""
import bpy, sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
import kinkit as K
from mathutils import Vector

OUT = sys.argv[sys.argv.index('--') + 1]
random.seed(4)


def pbr(hexcol, rough=0.7, emit=False, **_):
    m = bpy.data.materials.new('p' + hexcol)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*K.srgb_to_lin(K.hexc(hexcol)), 1)
    b.inputs['Roughness'].default_value = rough
    if emit:
        b.inputs['Emission Color'].default_value = (*K.srgb_to_lin(K.hexc(hexcol)), 1)
        b.inputs['Emission Strength'].default_value = 2.0
    return m


K.toon_mat = lambda col, emissive=False: pbr(col, emit=emissive)

sc = K.reset()
sc.view_settings.view_transform = 'AgX'
sc.view_settings.look = 'AgX - Punchy'
sun = bpy.data.objects['sun']
sun.data.use_shadow = True
sun.data.energy = 4.5
sun.data.angle = math.radians(4)
sun.data.color = (1.0, 0.93, 0.82)
sun.rotation_euler = (math.radians(48), math.radians(-18), math.radians(-30))
sc.world.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1)
sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0.8
sc.render.film_transparent = False
sc.render.resolution_x, sc.render.resolution_y = 1600, 900
try:
    sc.eevee.taa_render_samples = 64
    sc.eevee.use_shadows = True
    sc.eevee.use_raytracing = True
    sc.eevee.ray_tracing_options.resolution_scale = '1'
    sc.eevee.use_fast_gi = True
except Exception as e:
    print('eevee opt', e)


def place(builder, loc, scale=1.0, rotz=0, **kw):
    before = set(bpy.data.objects)
    K.PARTS.clear()
    builder(**kw)
    new = [o for o in bpy.data.objects if o not in before]
    empty = bpy.data.objects.new('grp', None)
    sc.collection.objects.link(empty)
    for o in new:
        o.parent = empty
    empty.location = loc
    empty.scale = (scale,) * 3
    empty.rotation_euler = (0, 0, math.radians(rotz))
    return empty


def ground():
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    g = bpy.context.active_object
    m = bpy.data.materials.new('ground')
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.9
    noise = nt.nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 1.2
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (*K.srgb_to_lin(K.hexc('#5f9e3a')), 1)
    ramp.color_ramp.elements[1].color = (*K.srgb_to_lin(K.hexc('#8cc84b')), 1)
    nt.links.new(noise.outputs['Fac'], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], b.inputs['Base Color'])
    g.data.materials.append(m)


def path(x, y, w, l, rot=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, 0.01))
    o = bpy.context.active_object
    o.scale = (w, l, 0.02)
    o.rotation_euler = (0, 0, math.radians(rot))
    bpy.ops.object.modifier_add(type='BEVEL')
    o.modifiers[-1].width = 0.3
    o.modifiers[-1].segments = 4
    o.data.materials.append(pbr('#d9b377', 0.95))


ground()
path(0, 0, 1.8, 40)
path(0, -1.0, 40, 1.8)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=4.2, depth=0.05, location=(-7.5, -6.5, 0.02))
pond = bpy.context.active_object
pond.scale = (1.3, 0.8, 1)
pond.data.materials.append(pbr('#2f8fc8', 0.08))
for i in range(22):
    a = i / 22 * math.tau
    x, y = -7.5 + math.cos(a) * 5.6, -6.5 + math.sin(a) * 3.5
    place(K.rock, (x, y, 0), scale=random.uniform(0.35, 0.6), rotz=random.uniform(0, 360))
place(K.house, (-6, 4.2, 0), scale=1.5)
place(K.house, (6, 4.2, 0), scale=1.4, roof='#3f6fd6', wall='#f4ead2')
for (x, y, s) in ((-11, 8, 1.6), (-2.6, 9, 1.4), (3, 9.5, 1.5), (11, 7, 1.7), (-11, -1, 1.3), (11, -2, 1.4), (4.5, -6, 1.3), (-2.8, -9, 1.2), (13, 3, 1.5)):
    place(K.tree, (x, y, 0), scale=s * random.uniform(1.1, 1.4), rotz=random.uniform(0, 360))
# tall grass patch
for i in range(260):
    x, y = random.uniform(5.5, 14), random.uniform(-10, -4)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.08, depth=random.uniform(0.5, 0.9), location=(x, y, 0.3))
    o = bpy.context.active_object
    o.rotation_euler = (random.uniform(-0.2, 0.2), random.uniform(-0.2, 0.2), random.uniform(0, 3))
    o.data.materials.append(pbr(random.choice(['#4f9a3e', '#5aa844', '#3f8a35'])))
# flowers
for i in range(90):
    x, y = random.uniform(-14, 14), random.uniform(-10, 10)
    if abs(x) < 1.4 or abs(y + 1) < 1.4:
        continue
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(x, y, 0.08))
    bpy.context.active_object.data.materials.append(pbr(random.choice(['#ffffff', '#ffd84d', '#ff9bbd', '#b9a3e3']), emit=False))
place(K.keeper, (0.3, -1.0, 0), scale=0.75, rotz=10)
place(K.keeper, (1.6, -0.7, 0), scale=0.72, rotz=-30, jacket='#7a5ca8', hair='#d8d8e0', skin='#e3b48c', elder=True)
place(K.cindrel, (-0.9, -1.4, 0), scale=0.45, rotz=30)

cam = bpy.data.cameras.new('cam')
cam.lens = 50
co = bpy.data.objects.new('cam', cam)
sc.collection.objects.link(co)
co.location = (0, -21, 19)
co.rotation_euler = (math.radians(45), 0, 0)
sc.camera = co
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print('DONE')
