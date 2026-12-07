"""Build an image-projected Blender mesh and walk rig from the Wildkin turnaround.

blender -b --python art/blender/build_avatar_rig.py -- \
    game/assets/animation/player_avatar_turnaround.png path/to/Avatar.blend \
    path/to/Avatar.glb --projected

Omit the GLB arguments for a Blender-only rig. Omit --projected for a
portable GLB with baked materials. Godot uses the projected version.
"""
from collections import deque
from math import pi, sin
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector

CELL = 0.027
HEIGHT = 2.0
NX, NY, NZ = 50, 44, 75
ORIGIN = np.array((-NX * CELL / 2, -NY * CELL / 2, 0.0))
FACES = (
    ((1, 0, 0), ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1))),
    ((-1, 0, 0), ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0))),
    ((0, 1, 0), ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0))),
    ((0, -1, 0), ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1))),
    ((0, 0, 1), ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1))),
    ((0, 0, -1), ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0))),
)


class Projection:
    def __init__(self, alpha, index, mirrored=False):
        height, width = alpha.shape
        start, end = index * width // 3, (index + 1) * width // 3
        self.image = alpha
        self.direction = -1 if mirrored else 1
        yy, xx = np.nonzero(alpha[:, start:end] > .55)
        self.bottom, self.top = yy.min(), yy.max()
        self.center = start + (xx.min() + xx.max()) / 2
        self.scale = (self.top - self.bottom) / HEIGHT
        self.start, self.end = start, end
        self.width, self.height = width, height

    def coordinates(self, horizontal, vertical):
        return self.center + horizontal * self.scale * self.direction, self.bottom + vertical * self.scale

    def opaque(self, horizontal, vertical):
        x, y = self.coordinates(horizontal, vertical)
        ix, iy = np.rint(x).astype(int), np.rint(y).astype(int)
        inside = (ix >= self.start) & (ix < self.end) & (iy >= 0) & (iy < self.height)
        return inside & (self.image[iy.clip(0, self.height - 1), ix.clip(self.start, self.end - 1)] > .55)

    def uv(self, horizontal, vertical):
        x, y = self.coordinates(horizontal, vertical)
        iy = max(0, min(self.height - 1, round(y)))
        row = np.flatnonzero(self.image[iy, self.start:self.end] > .55) + self.start
        if row.size and self.image[iy, max(self.start, min(self.end - 1, round(x)))] < .55:
            x = row[np.argmin(np.abs(row - x))]
        return (x + .5) / self.width, (y + .5) / self.height


def main_component(volume):
    filled = set(map(tuple, np.argwhere(volume)))
    largest = []
    while filled:
        pending = deque([filled.pop()])
        component = []
        while pending:
            x, y, z = point = pending.popleft()
            component.append(point)
            for (dx, dy, dz), _ in FACES:
                neighbor = x + dx, y + dy, z + dz
                if neighbor in filled:
                    filled.remove(neighbor)
                    pending.append(neighbor)
        if len(component) > len(largest):
            largest = component
    return set(largest)


def character(image, look):
    width, height = image.size
    rgba = np.empty(width * height * 4, np.float32)
    image.pixels.foreach_get(rgba)
    alpha = rgba.reshape(height, width, 4)[:, :, 3]
    front, side, back = projections = [Projection(alpha, i, i == 1 and look == "player_b") for i in range(3)]
    x, y, z = np.meshgrid(*[ORIGIN[i] + (np.arange(n) + .5) * CELL
                           for i, n in enumerate((NX, NY, NZ))], indexing="ij")
    occupied = (front.opaque(x, z) | back.opaque(-x, z)) & side.opaque(y, z)
    # Round the silhouette intersections so the head and torso have volume.
    for layer in range(NZ):
        px, py = np.nonzero(occupied[:, :, layer])
        if px.size > 1:
            xc, yc = (px.min() + px.max()) * .5, (py.min() + py.max()) * .5
            rx, ry = max(1, (px.max() - px.min()) * .5), max(1, (py.max() - py.min()) * .5)
            if z[0, 0, layer] > .75:
                for ix, iy in zip(px, py):
                    if ((ix - xc) / rx) ** 2 + ((iy - yc) / ry) ** 2 > 1.24:
                        occupied[ix, iy, layer] = False
    solid = main_component(occupied)
    vertices, faces, lookup = [], [], {}
    for x, y, z in sorted(solid):
        for (dx, dy, dz), corners in FACES:
            if (x + dx, y + dy, z + dz) in solid:
                continue
            face = []
            for a, b, c in corners:
                key = x + a, y + b, z + c
                if key not in lookup:
                    lookup[key] = len(vertices)
                    vertices.append(ORIGIN + np.asarray(key) * CELL)
                face.append(lookup[key])
            faces.append(face)
    mesh = bpy.data.meshes.new("Turnaround volume")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("Wildkin avatar", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    smooth = obj.modifiers.new("Soften the reconstructed surface", "SMOOTH")
    smooth.factor = .85
    smooth.iterations = 6
    bpy.ops.object.modifier_apply(modifier=smooth.name)

    mat = bpy.data.materials.new("Original turnaround projection")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    links = mat.node_tree.links
    views = []
    for name in ("Front", "Profile", "Rear"):
        layer = mesh.uv_layers.new(name=name)
        sample = nodes.new("ShaderNodeTexImage")
        sample.image = image
        uv_input = nodes.new("ShaderNodeUVMap")
        uv_input.uv_map = name
        links.new(uv_input.outputs["UV"], sample.inputs["Vector"])
        views.append((layer, sample.outputs["Color"]))

    weights = mesh.color_attributes.new(name="ProjectionBlend", type="FLOAT_COLOR", domain="POINT")
    for vertex in mesh.vertices:
        nx, ny, _ = vertex.normal
        side_amount = abs(nx) / max(.001, abs(nx) + abs(ny))
        side_amount = min(1.0, max(0.0, (side_amount - .4) / .56))
        rear_amount = min(1.0, max(0.0, .5 + vertex.co.y * 6.0))
        weights.data[vertex.index].color = (rear_amount, side_amount, 0, 1)
    attr = nodes.new("ShaderNodeVertexColor")
    attr.layer_name = weights.name
    channels = nodes.new("ShaderNodeSeparateColor")
    links.new(attr.outputs["Color"], channels.inputs[0])
    front_rear = nodes.new("ShaderNodeMixRGB")
    links.new(channels.outputs[0], front_rear.inputs[0])
    links.new(views[0][1], front_rear.inputs[1])
    links.new(views[2][1], front_rear.inputs[2])
    blend = nodes.new("ShaderNodeMixRGB")
    links.new(channels.outputs[1], blend.inputs[0])
    links.new(front_rear.outputs[0], blend.inputs[1])
    links.new(views[1][1], blend.inputs[2])
    emit = nodes.new("ShaderNodeEmission")
    output = nodes.new("ShaderNodeOutputMaterial")
    links.new(blend.outputs[0], emit.inputs["Color"])
    links.new(emit.outputs[0], output.inputs["Surface"])
    mesh.materials.append(mat)
    for poly in mesh.polygons:
        for index in poly.loop_indices:
            vx, vy, vz = mesh.vertices[mesh.loops[index].vertex_index].co
            for projection, view, point in zip(projections, views, (vx, vy, -vx)):
                view[0].data[index].uv = projection.uv(point, vz)
        poly.use_smooth = True
    return obj


def bind_rig(obj, look):
    # Joint heights measured on each character's neutral turnaround.
    waist, neck = {
        "player_avatar": (.67, 1.18), "player_a": (.74, 1.29),
        "player_b": (.82, 1.41), "player_c": (.69, 1.31),
        "parent": (.76, 1.33), "elder_maren": (.71, 1.27),
        "shopkeeper": (.74, 1.3), "juno": (.77, 1.32),
        "order_grunt": (.7, 1.29),
    }[look]
    knees = waist * .53
    sternum = (waist + neck) / 2
    elbow = (waist + sternum) / 2
    arm = bpy.data.armatures.new("Wildkin biped")
    rig = bpy.data.objects.new("Wildkin biped", arm)
    bpy.context.collection.objects.link(rig)
    rig.show_in_front = True
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    joints = {}

    def bone(name, head, tail, parent=None):
        joint = joints[name] = arm.edit_bones.new(name)
        joint.head, joint.tail = head, tail
        if parent:
            joint.parent = joints[parent]

    bone("hips", (0, 0, waist), (0, 0, sternum))
    bone("chest", (0, 0, sternum), (0, 0, neck), "hips")
    bone("head", (0, 0, neck), (0, 0, 1.86), "chest")
    for sign, side in ((-1, "L"), (1, "R")):
        bone("arm." + side, (sign * .23, 0, neck - .07), (sign * .33, 0, elbow), "chest")
        bone("forearm." + side, (sign * .33, 0, elbow), (sign * .34, 0, waist - .10), "arm." + side)
        bone("thigh." + side, (sign * .14, 0, waist), (sign * .15, 0, knees), "hips")
        bone("shin." + side, (sign * .15, 0, knees), (sign * .16, 0, .10), "thigh." + side)
        bone("foot." + side, (sign * .16, 0, .10), (sign * .16, -.13, .06), "shin." + side)
    bpy.ops.object.mode_set(mode="OBJECT")

    groups = {b.name: obj.vertex_groups.new(name=b.name) for b in arm.bones}

    def blend(vertex, lower, upper, fraction):
        if fraction < 1.0:
            groups[lower].add([vertex], 1.0 - fraction, "REPLACE")
        if fraction > 0.0:
            groups[upper].add([vertex], fraction, "REPLACE")

    def clamp(value):
        return min(1.0, max(0.0, value))

    for vertex in obj.data.vertices:
        x, _, z = vertex.co
        side = ".L" if x < 0 else ".R"
        if z > neck - .05:
            blend(vertex.index, "chest", "head", clamp((z - neck + .05) / .14))
        elif abs(x) > .265 and z > waist - .21:
            blend(vertex.index, "forearm" + side, "arm" + side, clamp((z - elbow + .07) / .14))
        elif z > waist:
            blend(vertex.index, "hips", "chest", clamp((z - waist) / (sternum - waist)))
        elif z > knees + .07:
            blend(vertex.index, "thigh" + side, "hips", clamp((z - waist + .14) / .14))
        elif z > knees - .07:
            blend(vertex.index, "shin" + side, "thigh" + side, clamp((z - knees + .07) / .14))
        else:
            blend(vertex.index, "foot" + side, "shin" + side, clamp((z - .06) / .15))
    modifier = obj.modifiers.new("Biped skin", "ARMATURE")
    modifier.object = rig
    modifier.use_deform_preserve_volume = True
    obj.parent = rig
    for frame in range(1, 26, 3):
        t = (frame - 1) / 24 * 2 * pi
        for direction, side in ((-1, ".L"), (1, ".R")):
            stride = direction * sin(t)
            for name, angle in (("thigh", .37 * stride), ("shin", -.35 * max(0.0, -stride)),
                                ("foot", .10 * stride), ("arm", -.25 * stride), ("forearm", -.13 * abs(stride))):
                pose = rig.pose.bones[name + side]
                pose.rotation_mode = "XYZ"
                pose.rotation_euler.x = angle
                pose.keyframe_insert("rotation_euler", frame=frame)
        hips = rig.pose.bones["hips"]
        hips.location.y = .025 * abs(sin(t))
        hips.keyframe_insert("location", frame=frame)
    rig.animation_data.action.name = "Walk"
    return rig



def export_projected_model(obj, rig, destination):
    """Preserve projection coordinates for the real-time Godot material."""
    mesh = obj.data
    weights = mesh.color_attributes["ProjectionBlend"]
    rear_uv = mesh.uv_layers["Rear"]
    packed = mesh.color_attributes.new(name="GameProjection", type="FLOAT_COLOR", domain="POINT")
    for loop in mesh.loops:
        index = loop.vertex_index
        u, v = rear_uv.data[loop.index].uv
        rear, side = weights.data[index].color[:2]
        packed.data[index].color = (u, 1.0 - v, rear, side)
    mesh.color_attributes.remove(weights)
    mesh.color_attributes.active_color = mesh.color_attributes["GameProjection"]
    mesh.uv_layers.remove(rear_uv)
    mesh.uv_layers.active = mesh.uv_layers["Front"]
    mesh.uv_layers["Front"].active_render = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(Path(destination).resolve()), export_format="GLB",
                             use_selection=True, export_animations=True, export_yup=True,
                             export_materials="NONE", export_vertex_color="ACTIVE")


def export_game_model(obj, rig, destination):
    """Bake the projected artwork into one portable texture for Godot."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    layers = obj.data.uv_layers
    baked_uv = layers.new(name="Baked")
    layers.active = baked_uv
    baked_uv.active_render = True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=pi / 3, island_margin=.008)
    bpy.ops.object.mode_set(mode="OBJECT")
    mat = obj.data.materials[0]
    image = bpy.data.images.new("Avatar albedo", width=2048, height=2048, alpha=False)
    target = mat.node_tree.nodes.new("ShaderNodeTexImage")
    target.image = image
    mat.node_tree.nodes.active = target
    bpy.ops.object.bake(type="EMIT", margin=5, uv_layer="Baked")
    image.pack()
    for name in list(layers.keys()):
        if name != "Baked":
            layers.remove(layers[name])
    mat.node_tree.nodes.clear()
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    shader = mat.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    shader.inputs["Roughness"].default_value = .88
    shader.inputs["Emission Strength"].default_value = .40
    material_output = mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Emission Color"])
    mat.node_tree.links.new(shader.outputs[0], material_output.inputs["Surface"])
    rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(Path(destination).resolve()), export_format="GLB",
                             use_selection=True, export_animations=True, export_yup=True)


if __name__ == "__main__":
    source, destination, *exports = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    texture = bpy.data.images.load(str(Path(source).resolve()))
    texture.pack()
    look = Path(source).stem.removesuffix("_turnaround")
    mesh = character(texture, look)
    rig = bind_rig(mesh, look)
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, 24
    scene.render.fps = 24
    scene.frame_set(4)
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    bpy.ops.object.camera_add(location=(1.7, -5.8, 3.1))
    camera = bpy.context.object
    camera.rotation_euler = (Vector((0, 0, 1.0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2.65
    scene.camera = camera
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(destination).resolve()))
    scene.render.filepath = str(Path(destination).resolve().with_suffix(".png"))
    if len(exports) != 2:
        bpy.ops.render.render(write_still=True)
    if exports:
        exporter = export_projected_model if len(exports) == 2 and exports[1] == "--projected" else export_game_model
        exporter(mesh, rig, exports[0])
