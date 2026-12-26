"""Zkouška stylu: figurky ze společných dílů, jedna paleta, jedno světlo.

Spuštění: blender.exe -b --factory-startup -P tools/blender/lineup_test.py -- <výstup.png>
"""
import math
import random
import sys

import bpy
from mathutils import Vector

PALETTE = {
    "skin": "#c99a7a", "steel": "#8b929c", "steel_dark": "#4a505b", "leather": "#5a3d2b",
    "wood": "#6e4a30", "red": "#8e2f2c", "green": "#3f5a41", "blue": "#34467a",
    "purple": "#4d3566", "cream": "#cfc4a8", "gold": "#b8913f", "bone": "#cdc3a5",
    "rust": "#7d4a33", "black": "#17161b", "stone": "#56545c", "stone_dark": "#3c3b43",
    "team": "#3d7bc4", "enemy": "#b4383a", "arcane": "#8fd8ff", "eye": "#ff5a2a",
}
GLOW = {"arcane": 6.0, "eye": 8.0}
METAL = {"steel", "steel_dark", "gold", "rust"}
MATERIALS: dict[str, bpy.types.Material] = {}
# Kost, ke které patří právě vytvářené díly (využívá animate_test.py).
BONE = "chest"


def bone(name: str):
    global BONE
    BONE = name


def side(s: int) -> str:
    # Figurka kouká k -Y, takže její pravá strana je na -X.
    return "R" if s < 0 else "L"


def linear(hex_color: str) -> tuple:
    def channel(i: int) -> float:
        c = int(hex_color[i:i + 2], 16) / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (channel(1), channel(3), channel(5), 1.0)


def mat(name: str) -> bpy.types.Material:
    if name not in MATERIALS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = linear(PALETTE[name])
        bsdf.inputs["Roughness"].default_value = 0.45 if name in METAL else 0.8
        bsdf.inputs["Metallic"].default_value = 0.6 if name in METAL else 0.0
        if name in GLOW:
            bsdf.inputs["Emission Color"].default_value = linear(PALETTE[name])
            bsdf.inputs["Emission Strength"].default_value = GLOW[name]
        MATERIALS[name] = m
    return MATERIALS[name]


def finish(obj, material: str, bevel: float, parent):
    obj.data.materials.append(mat(material))
    obj["bone"] = BONE
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    for poly in obj.data.polygons:
        poly.use_smooth = False
    if parent:
        obj.parent = parent
    return obj


def box(loc, size, material, bevel=0.04, parent=None, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.data.transform(__import__("mathutils").Matrix.Diagonal((*size, 1)))
    return finish(obj, material, bevel, parent)


def cyl(loc, r1, r2, depth, material, parent=None, rot=(0, 0, 0), verts=12, bevel=0.02):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth,
                                    location=loc, rotation=rot)
    return finish(bpy.context.object, material, bevel, parent)


def ball(loc, radius, material, parent=None, scale=(1, 1, 1), sub=3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=radius, location=loc)
    obj = bpy.context.object
    obj.data.transform(__import__("mathutils").Matrix.Diagonal((*scale, 1)))
    return finish(obj, material, 0, parent)


def limb(a, b, radius, material, parent):
    """Zkosený válec z bodu a do bodu b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = d.to_track_quat("Z", "Y").to_euler()
    cyl((a + b) / 2, radius, radius * 0.8, d.length, material, parent, rot, 10)
    ball(b, radius * 1.15, material, parent, sub=2)


# Společné proporce všech humanoidů (čelem k -Y, výška cca 1,9).
def body(root, torso: str, legs: str, arms: str, boots: str, thin: bool = False):
    k = 0.55 if thin else 1.0
    for x in (-1, 1):
        hip, knee, ankle = (x * 0.14, 0, 0.62), (x * 0.155, 0, 0.42), (x * 0.17, 0, 0.22)
        shoulder, elbow, wrist = (x * 0.33, 0, 1.04), (x * 0.39, -0.035, 0.88), (x * 0.45, -0.07, 0.72)
        bone("thigh." + side(x))
        limb(hip, knee, 0.11 * k, legs, root)
        bone("shin." + side(x))
        limb(knee, ankle, 0.1 * k, legs, root)
        box((x * 0.18, -0.05, 0.17), (0.2 * max(k, 0.8), 0.3, 0.16), boots, 0.06, root)
        bone("upperarm." + side(x))
        limb(shoulder, elbow, 0.095 * k, arms, root)
        bone("forearm." + side(x))
        limb(elbow, wrist, 0.085 * k, arms, root)
    bone("chest")
    if thin:
        cyl((0, 0, 0.85), 0.05, 0.05, 0.5, torso, root)
        for i, w in enumerate((0.34, 0.42, 0.46)):
            box((0, -0.01, 0.82 + i * 0.12), (w, 0.26, 0.065), torso, 0.025, root)
        box((0, 0, 0.64), (0.34, 0.2, 0.12), torso, 0.04, root)
    else:
        cyl((0, 0, 0.87), 0.25, 0.32, 0.52, torso, root, verts=10, bevel=0.07)


def face(root, skin="skin"):
    bone("head")
    ball((0, 0, 1.44), 0.33, skin, root)
    for s in (-1, 1):
        box((s * 0.11, -0.31, 1.45), (0.06, 0.04, 0.09), "black", 0.015, root)


def sword(root, hand, blade="steel"):
    x, y, z = hand
    bone("hand.R")
    box((x, y - 0.04, z + 0.46), (0.1, 0.04, 0.68), blade, 0.018, root)
    box((x, y - 0.04, z + 0.1), (0.28, 0.09, 0.07), "gold", 0.02, root)
    cyl((x, y - 0.04, z - 0.02), 0.035, 0.035, 0.2, "leather", root)


def shield(root, hand, face_color, trim, emblem):
    x, y, z = hand
    bone("forearm.L")
    cyl((x, y - 0.12, z + 0.06), 0.3, 0.3, 0.07, trim, root, (math.pi / 2, 0, 0), 8)
    cyl((x, y - 0.16, z + 0.06), 0.24, 0.24, 0.05, face_color, root, (math.pi / 2, 0, 0), 8)
    ball((x, y - 0.19, z + 0.06), 0.085, emblem, root, (1, 0.5, 1), 2)


def fighter(root):
    body(root, "steel", "steel_dark", "steel_dark", "leather")
    box((0, -0.25, 0.82), (0.26, 0.08, 0.46), "red", 0.02, root)
    bone("hips")
    cyl((0, 0, 0.66), 0.28, 0.27, 0.09, "leather", root)
    for s in (-1, 1):
        bone("upperarm." + side(s))
        ball((s * 0.34, 0, 1.08), 0.16, "steel", root, (1, 1, 0.85), 2)
    face(root)
    ball((0, 0.03, 1.55), 0.355, "steel", root, (1, 1, 0.82), 2)
    box((0, -0.3, 1.5), (0.07, 0.09, 0.24), "steel_dark", 0.02, root)
    box((0, 0.05, 1.88), (0.09, 0.42, 0.18), "red", 0.05, root)
    sword(root, (-0.47, -0.1, 0.72))
    shield(root, (0.47, -0.08, 0.72), "red", "steel", "gold")


def rogue(root):
    body(root, "leather", "black", "green", "black")
    cyl((0, 0, 0.66), 0.28, 0.27, 0.08, "black", root)
    box((0.12, -0.27, 0.68), (0.13, 0.08, 0.14), "wood", 0.03, root)
    face(root)
    ball((0, 0.09, 1.51), 0.38, "green", root, (1.02, 1, 1.02), 2)
    cyl((0, 0.36, 1.66), 0.2, 0.0, 0.4, "green", root, (math.radians(-60), 0, 0), 8)
    cyl((0, 0, 1.13), 0.34, 0.2, 0.22, "green", root, verts=10)
    box((0, -0.29, 1.32), (0.4, 0.1, 0.14), "black", 0.04, root)
    box((0, 0.28, 0.76), (0.56, 0.08, 0.76), "green", 0.04, root)
    for s in (-1, 1):
        x = s * 0.47
        box((x, -0.14, 0.98), (0.08, 0.035, 0.36), "steel", 0.015, root)
        box((x, -0.14, 0.78), (0.18, 0.07, 0.05), "steel_dark", 0.015, root)
        cyl((x, -0.14, 0.7), 0.032, 0.032, 0.14, "leather", root)


def cleric(root):
    body(root, "cream", "steel_dark", "cream", "leather")
    cyl((0, 0, 0.5), 0.36, 0.27, 0.42, "cream", root, verts=10)
    box((0, -0.3, 0.72), (0.2, 0.07, 0.68), "gold", 0.02, root)
    cyl((0, 0, 1.12), 0.34, 0.24, 0.14, "gold", root, verts=10)
    face(root)
    ball((0, 0.06, 1.57), 0.35, "cream", root, (1, 1, 0.85), 2)
    cyl((0, -0.02, 1.73), 0.345, 0.345, 0.07, "gold", root, verts=10)
    cyl((-0.47, -0.1, 0.94), 0.035, 0.035, 0.58, "wood", root)
    ball((-0.47, -0.1, 1.28), 0.14, "steel", root, sub=1)
    shield(root, (0.47, -0.08, 0.72), "cream", "gold", "gold")


def wizard(root):
    body(root, "blue", "black", "blue", "leather")
    cyl((0, 0, 0.55), 0.45, 0.26, 0.72, "blue", root, verts=10)
    cyl((0, 0, 0.23), 0.47, 0.45, 0.09, "gold", root, verts=10)
    cyl((0, 0, 0.78), 0.3, 0.29, 0.09, "leather", root)
    face(root)
    cyl((0, -0.24, 1.18), 0.0, 0.2, 0.44, "cream", root, verts=8)
    cyl((0, 0, 1.68), 0.55, 0.52, 0.06, "purple", root, verts=12)
    cyl((0, 0.02, 1.95), 0.33, 0.1, 0.52, "purple", root)
    cyl((0, 0.12, 2.28), 0.11, 0.0, 0.28, "purple", root, (math.radians(-40), 0, 0))
    cyl((0, 0, 1.75), 0.345, 0.32, 0.09, "gold", root)
    cyl((-0.49, -0.1, 0.9), 0.04, 0.04, 1.5, "wood", root)
    ball((-0.49, -0.1, 1.76), 0.12, "arcane", root, sub=1)
    box((0.47, -0.14, 0.74), (0.22, 0.1, 0.28), "red", 0.025, root)


def skeleton(root):
    body(root, "bone", "bone", "bone", "bone", thin=True)
    ball((0, 0, 1.43), 0.31, "bone", root, sub=2)
    box((0, -0.08, 1.19), (0.3, 0.3, 0.14), "bone", 0.05, root)
    for s in (-1, 1):
        ball((s * 0.11, -0.27, 1.43), 0.08, "black", root, (1, 0.6, 1), 2)
        ball((s * 0.11, -0.325, 1.43), 0.028, "eye", root, sub=1)
    box((0, -0.3, 1.31), (0.05, 0.03, 0.07), "black", 0.01, root)
    box((0, 0.2, 0.8), (0.4, 0.05, 0.5), "purple", 0.02, root)
    sword(root, (-0.47, -0.1, 0.72), "rust")
    shield(root, (0.47, -0.08, 0.72), "wood", "rust", "rust")


def scene_setup(output: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATERIALS.clear()
    rng = random.Random(7)
    for ix in range(-4, 5):
        for iy in range(-2, 3):
            box((ix * 1.3, iy * 1.3, -0.1 + rng.uniform(-0.015, 0.015)), (1.26, 1.26, 0.2),
                "stone" if (ix + iy) % 2 else "stone_dark", 0.04)
    for ix in range(-9, 10):
        for iz in range(3):
            x = ix * 0.65 + (0.32 if iz % 2 else 0)
            if iz == 2 and rng.random() < 0.35:
                continue
            box((x, 2.9, 0.18 + iz * 0.36), (0.62, 0.55, 0.34), "stone_dark", 0.05)

    figures = [fighter, rogue, cleric, wizard, skeleton]
    for i, build in enumerate(figures):
        root = bpy.data.objects.new(build.__name__, None)
        bpy.context.collection.objects.link(root)
        bone("chest")
        build(root)
        root.location = ((i - 2) * 1.45 + (0.35 if i == 4 else 0), 0, 0.1)
        root.rotation_euler.z = math.radians(12)
        cyl((root.location.x, 0, 0.04), 0.55, 0.52, 0.08,
            "enemy" if build is skeleton else "team", verts=24)

    scene = bpy.context.scene
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = 8.4
    camera = bpy.data.objects.new("cam", cam)
    scene.collection.objects.link(camera)
    pitch, yaw = math.radians(30), math.radians(12)
    target = Vector((0.15, 0.3, 0.95))
    camera.location = target + Vector((math.sin(yaw) * math.cos(pitch),
                                       -math.cos(yaw) * math.cos(pitch),
                                       math.sin(pitch))) * 20
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera

    for name, color, energy, angles in (
        ("key", (1.0, 0.82, 0.62), 3.2, (50, 0, -35)),
        ("fill", (0.45, 0.6, 1.0), 0.9, (65, 0, 60)),
        ("rim", (0.55, 0.7, 1.0), 2.5, (-55, 0, 20)),
    ):
        light = bpy.data.lights.new(name, "SUN")
        light.color, light.energy, light.angle = color, energy, math.radians(8)
        obj = bpy.data.objects.new(name, light)
        obj.rotation_euler = [math.radians(a) for a in angles]
        scene.collection.objects.link(obj)

    world = bpy.data.worlds.new("world")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = linear("#20222e")
    bg.inputs["Strength"].default_value = 1.0

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 96
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1600, 800
    scene.render.filepath = output


if __name__ == "__main__":
    scene_setup(sys.argv[sys.argv.index("--") + 1])
    bpy.ops.render.render(write_still=True)
