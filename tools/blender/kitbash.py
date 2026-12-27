"""Nové postavy z dílů KayKit (CC0): přebarvení palety, vlastní doplňky na stejné kostře.
Animace zůstávají z předlohy.

blender -b --factory-startup -P tools/blender/kitbash.py -- <složka s předlohami> <výstup>
"""
import colorsys
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

SRC, OUT = sys.argv[sys.argv.index("--") + 1:]


def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    return rig


def keep(rig, wanted):
    """Ponechá tělo a vyjmenované doplňky zavěšené na kostech."""
    for obj in list(bpy.data.objects):
        if obj.type == "MESH" and obj.parent_type == "BONE" and obj.name not in wanted:
            bpy.data.objects.remove(obj)


def recolor(rules):
    """rules: [(test(h, s, v) -> maska, fce(h, s, v) -> (h, s, v))] nad texturou."""
    for image in bpy.data.images:
        if image.size[0] == 0:
            continue
        pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        rgb = pixels.reshape(-1, 4)[:, :3]
        high, low = rgb.max(1), rgb.min(1)
        span = np.where(high > low, high - low, 1)
        r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
        h = np.where(high == r, (g - b) / span % 6, np.where(high == g, (b - r) / span + 2,
                                                             (r - g) / span + 4)) / 6
        s = np.where(high > 0, (high - low) / np.where(high > 0, high, 1), 0)
        v = high
        new = [h.copy(), s.copy(), v.copy()]
        for test, change in rules:
            mask = test(h, s, v)
            for i, value in enumerate(change(h[mask], s[mask], v[mask])):
                new[i][mask] = value
        h, s, v = new
        i = (h * 6).astype(int) % 6
        f = h * 6 - np.floor(h * 6)
        p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
        for channel, table in enumerate(((v, q, p, p, t, v), (t, v, v, q, p, p), (p, p, t, v, v, q))):
            rgb[:, channel] = np.choose(i, table)
        image.pixels.foreach_set(pixels)
        image.pack()


def skin(h, s, v):
    return (h > 0.03) & (h < 0.11) & (s > 0.2) & (s < 0.52) & (v > 0.82)


def cloth(h, s, v):
    """Syté barvy oblečení (ne kůže a ne hnědé)."""
    return (s > 0.45) & ((h < 0.02) | (h > 0.12))


def material(color, glow=0.0, metal=0.0):
    m = bpy.data.materials.new("extra")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    linear = [(int(color[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)] + [1]
    bsdf.inputs["Base Color"].default_value = linear
    bsdf.inputs["Roughness"].default_value = 0.6
    bsdf.inputs["Metallic"].default_value = metal
    if glow:
        bsdf.inputs["Emission Color"].default_value = linear
        bsdf.inputs["Emission Strength"].default_value = glow
    return m


def attach(obj, rig, bone, mat):
    """Zavěsí objekt na kost a nechá ho tam, kde je."""
    obj.data.materials.append(mat)
    world = obj.matrix_world.copy()
    obj.parent, obj.parent_type, obj.parent_bone = rig, "BONE", bone
    bpy.context.view_layer.update()
    obj.matrix_world = world


def bounds(part):
    obj = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith(part))
    points = [obj.matrix_world @ v.co for v in obj.data.vertices]
    low = Vector([min(p[i] for p in points) for i in range(3)])
    high = Vector([max(p[i] for p in points) for i in range(3)])
    return low, high


def eyes(rig, color, part="_Head"):
    # Modely koukají k -Y.
    low, high = bounds(part)
    z = low.z + (high.z - low.z) * 0.42
    for side in (-1, 1):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.065,
                                              location=(side * 0.17, low.y + 0.03, z))
        attach(bpy.context.object, rig, "head", material(color, 6.0))


def save(name):
    for rig in (o for o in bpy.data.objects if o.type == "ARMATURE"):
        rig.data.pose_position = "POSE"
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB")


# Wight: Knight bez přilby, mrtvolná kůže, vybledlá a ztmavlá zbroj, svítící oči.
rig = load("Knight")
keep(rig, {"1H_Sword", "Knight_Cape"})
recolor([
    (skin, lambda h, s, v: (np.full_like(h, 0.36), np.full_like(s, 0.16), v * 0.66)),
    (lambda h, s, v: cloth(h, s, v), lambda h, s, v: (np.full_like(h, 0.45), s * 0.6, v * 0.42)),
    (lambda h, s, v: (s <= 0.2) & (v > 0.2), lambda h, s, v: (np.full_like(h, 0.42), s + 0.1, v * 0.55)),
])
eyes(rig, "#7dffc8")
save("wight")

# Goblin: Rogue bez kapuce, zelená kůže, velké uši, menší.
rig = load("Rogue")
keep(rig, {"Knife", "Knife_Offhand"})
recolor([
    (skin, lambda h, s, v: (np.full_like(h, 0.24), np.full_like(s, 0.55), v * 0.68)),
    (lambda h, s, v: cloth(h, s, v), lambda h, s, v: (np.full_like(h, 0.07), s * 0.7, v * 0.55)),
])
low, high = bounds("_Head")
for side in (-1, 1):
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.16, radius2=0.0, depth=0.75,
                                    location=(side * (high.x * 0.95), 0.05, low.z + (high.z - low.z) * 0.45))
    ear = bpy.context.object
    ear.rotation_euler = (0, math.radians(side * 68), 0)
    ear.data.transform(Matrix.Diagonal((1, 0.45, 1, 1)))
    attach(ear, rig, "head", material("#6f9c3c"))
eyes(rig, "#ffd23a")
rig.scale = (0.78, 0.78, 0.78)
save("goblin")

# Trpasličí Cleric: Barbarian bez čepice, bílozlaté roucho, palcát, nižší a širší.
rig = load("Barbarian")
keep(rig, {"Barbarian_Round_Shield", "Barbarian_Cape", "1H_Axe"})
recolor([
    # Modré části roucha na smetanové, ostatní syté na zlaté.
    (lambda h, s, v: (h > 0.45) & (h < 0.7) & (s > 0.15),
     lambda h, s, v: (np.full_like(h, 0.11), np.full_like(s, 0.16), np.minimum(v * 1.7, 0.95))),
    (cloth, lambda h, s, v: (np.full_like(h, 0.12), s * 0.75, np.minimum(v * 1.25, 1))),
])
low, high = bounds("1H_Axe")
axe = bpy.data.objects["1H_Axe"]
grip = axe.matrix_world.translation.copy()
top = max((axe.matrix_world @ v.co for v in axe.data.vertices), key=lambda p: (p - grip).length)
axis = (top - grip).normalized()
bpy.data.objects.remove(axe)
for offset, radius, depth, color, metal in (
        (0.25, 0.05, 0.8, "#6e4a30", 0.0), (0.72, 0.17, 0.26, "#d9ad45", 0.7)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=radius, depth=depth, location=grip + axis * offset)
    part = bpy.context.object
    part.rotation_euler = axis.to_track_quat("Z", "Y").to_euler()
    bpy.context.view_layer.update()
    attach(part, rig, "handslot.r", material(color, metal=metal))
rig.scale = (1.06, 1.06, 0.84)
save("dwarf_cleric")
