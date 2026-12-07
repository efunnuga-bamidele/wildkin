"""Render Wildkin overworld character atlases with Blender.

flatpak run org.blender.Blender -b -t 4 --factory-startup \
    --python art/blender/walk_sprites.py -- game/assets/walk
"""
import math
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector


CELL = 192
FRAMES = 9
LOOKS = {
    # Skin, hair, outfit, accent, hairstyle.
    "player_a": ("ba774c", "3f2a28", "ce4939", "eab577", "curls"),
    "player_b": ("db9d72", "813c2e", "227b7b", "e3ab54", "pony"),
    "player_c": ("ac6944", "25232b", "cc981f", "f4ce60", "bob"),
    "player_avatar": ("ad6b43", "422b27", "344b70", "58b6ab", "glasses"),
    "parent": ("ad7150", "49282a", "697a50", "e5c192", "bun"),
    "elder_maren": ("be8668", "d8d4cb", "5a487c", "d4b070", "bun"),
    "shopkeeper": ("c08559", "5e392e", "746549", "efb367", "bob"),
    "juno": ("ba7548", "3e2b32", "346f82", "dfa558", "pony"),
    "order_grunt": ("91715d", "423946", "403c55", "7375a9", "hood"),
}


def color(hex_color):
    return tuple(int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)


def oval(name, parent, position, size, tint):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.location = position
    obj.scale = size
    obj.color = color(tint)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def pivot(name, parent, position):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.location = position
    return obj


def character(name, look):
    skin, hair, coat, accent, style = look
    pants, boot = "373643", "2a262b"
    root = pivot(name, None, (0, 0, 0))
    upper = pivot("Upper body", root, (0, 0, .65))
    oval("Coat", upper, (0, 0, .22), (.33, .225, .37), coat)
    oval("Collar", upper, (0, -.015, .475), (.245, .215, .092), coat)
    oval("Zip", upper, (0, -.228, .23), (.015, .025, .226), "bd9874")
    oval("Zip pull", upper, (0, -.247, .36), (.035, .021, .045), "f2ca87")
    oval("Coat hem", upper, (0, 0, -.005), (.298, .199, .091), coat)
    if name.startswith("player") and name != "player_avatar":
        oval("Satchel", upper, (.08, .19, .25), (.26, .19, .28), "865830")
        oval("Satchel flap", upper, (.08, .304, .35), (.241, .091, .135), "b27949")
        oval("Satchel clasp", upper, (.08, .382, .29), (.048, .025, .06), "ecc17a")
    head = pivot("Head", upper, (0, 0, .84))
    oval("Hair silhouette", head, (0, .035, .10), (.405, .355, .38), hair)
    oval("Face", head, (0, -.073, -.015), (.365, .302, .315), skin)
    oval("Hairline", head, (0, -.06, .23), (.382, .295, .17), hair)
    if style in ("curls", "glasses"):
        for index in range(12):
            angle = math.tau * index / 12
            oval("Curl", head, (.30 * math.cos(angle), .24 * math.sin(angle), .233),
                 (.105, .108, .105), hair)
        for x in (-.16, 0, .16):
            oval("Crown curls", head, (x, -.025, .37), (.115, .13, .096), hair)
    if style in ("bun", "pony"):
        oval("Tied hair", head, (0, .33, .15 if style == "bun" else -.09),
             (.20, .18, .18 if style == "bun" else .28), hair)
    if style == "hood":
        oval("Hood", head, (0, .105, .105), (.43, .37, .405), coat)
    arms, legs = [], []
    for side in (-1, 1):
        oval("Ear", head, (side * .351, -.06, -.052), (.076, .071, .094), skin)
        if style == "bob":
            oval("Hair lock", head, (side * .32, -.012, -.05), (.105, .23, .27), hair)
        eye_x = side * .138
        front = -.388 if style == "glasses" else -.369
        if style == "glasses":
            oval("Glasses frame", head, (eye_x, -.348, -.017), (.126, .043, .107), "292831")
            oval("Face inside frame", head, (eye_x, -.373, -.017), (.100, .027, .082), skin)
        oval("Upper eyelid", head, (eye_x, front, -.012), (.066, .023, .074), "554038")
        oval("Eye white", head, (eye_x, front - .014, -.017), (.055, .020, .059), "f9e2c4")
        oval("Iris", head, (eye_x, front - .033, -.017), (.047, .013, .054), "6a432f")
        oval("Pupil", head, (eye_x, front - .044, -.016), (.029, .009, .040), "282430")
        oval("Eye catchlight", head, (eye_x - .014, front - .052, .001),
             (.013, .007, .016), "fff4df")
        brow = oval("Brow", head, (eye_x, -.341, .095), (.072, .028, .024), hair)
        brow.rotation_euler.y = side * -.12
        pocket = oval("Pocket trim", upper, (side * .157, -.192, .138), (.022, .026, .075), accent)
        pocket.rotation_euler.y = side * -.32
        arm = pivot("Shoulder", upper, (side * .306, 0, .35))
        oval("Sleeve", arm, (side * .033, 0, -.155), (.108, .104, .209), coat)
        oval("Shoulder trim", arm, (side * .071, -.056, -.064), (.042, .065, .081), accent)
        oval("Cuff", arm, (side * .045, 0, -.291), (.086, .085, .050), coat)
        oval("Hand", arm, (side * .046, 0, -.343), (.073, .072, .088), skin)
        arms.append(arm)
        leg = pivot("Hip", root, (side * .145, 0, .65))
        oval("Trouser leg", leg, (0, 0, -.255), (.121, .134, .300), pants)
        oval("Boot", leg, (0, -.065, -.538), (.129, .187, .112), boot)
        oval("Sole", leg, (0, -.072, -.610), (.129, .189, .041), "54464a")
        oval("Boot tab", leg, (0, -.141, -.474), (.033, .048, .023), "997b64")
        legs.append(leg)
    if style == "glasses":
        oval("Glasses bridge", head, (0, -.378, 0), (.065, .024, .019), "252630")
    oval("Nose", head, (0, -.366, -.071), (.047, .039, .033), skin)
    oval("Smile", head, (0, -.340, -.141), (.055, .019, .014), "563439")
    return root, upper, arms, legs


def animate(rig, yaw, frame):
    root, upper, arms, legs = rig
    root.rotation_euler.z = yaw
    swing = math.sin(math.tau * (frame - 1) / (FRAMES - 1)) if frame else 0
    root.location.z = .045 * abs(swing)
    upper.rotation_euler.x = -.075 if frame else 0
    upper.rotation_euler.y = .055 * swing
    for side, arm, leg in zip((-1, 1), arms, legs):
        arm.rotation_euler.x = -.57 * side * swing
        leg.rotation_euler.x = .69 * side * swing


def render(out, names):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = CELL
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.studio_light = "outdoor.sl"
    shading.color_type = "OBJECT"
    shading.show_shadows = True
    shading.show_cavity = True
    shading.cavity_type = "WORLD"
    shading.cavity_ridge_factor = .85
    shading.cavity_valley_factor = .45
    shading.show_specular_highlight = False
    scene.display.render_aa = "8"
    bpy.ops.object.camera_add(location=(0, -8, 5.9))
    camera = bpy.context.object
    camera.rotation_euler = (Vector((0, 0, 1)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 2.70
    scene.camera = camera
    out.mkdir(parents=True, exist_ok=True)
    temp = out / ".frame.png"
    for name in names:
        rig = character(name, LOOKS[name])
        objects = [rig[0], *rig[0].children_recursive]
        pixels = np.zeros((4 * CELL, FRAMES * CELL, 4), np.float32)
        for row, yaw in enumerate((0, -math.pi / 2, math.pi, math.pi / 2)):
            y = (3 - row) * CELL
            for frame in range(FRAMES):
                animate(rig, yaw, frame)
                scene.render.filepath = str(temp)
                bpy.ops.render.render(write_still=True)
                rendered = bpy.data.images.load(str(temp), check_existing=False)
                buf = np.empty(CELL * CELL * 4, np.float32)
                rendered.pixels.foreach_get(buf)
                pixels[y:y + CELL, frame * CELL:(frame + 1) * CELL] = buf.reshape(CELL, CELL, 4)
                bpy.data.images.remove(rendered)
        atlas = bpy.data.images.new(name, width=FRAMES * CELL, height=4 * CELL, alpha=True)
        atlas.pixels.foreach_set(pixels.reshape(-1))
        atlas.filepath_raw = str(out / f"{name}.png")
        atlas.file_format = "PNG"
        atlas.save()
        bpy.data.images.remove(atlas)
        for obj in reversed(objects):
            bpy.data.objects.remove(obj, do_unlink=True)
    temp.unlink(missing_ok=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    render(Path(args[0]).resolve(), args[1:] or LOOKS)
