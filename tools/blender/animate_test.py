"""Zkouška animace: Fighter s kostrou a akcemi idle, walk, attack, death do .glb.

Spuštění: blender.exe -b --factory-startup -P tools/blender/animate_test.py -- <výstup.glb>
"""
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import lineup_test as parts  # noqa: E402

# název: (hlava kosti, konec kosti, rodič); pravá strana je na -X
BONES = {
    "root": ((0, 0, 0), (0, 0, 0.2), None),
    "hips": ((0, 0, 0.62), (0, 0, 0.75), "root"),
    "chest": ((0, 0, 0.75), (0, 0, 1.14), "hips"),
    "head": ((0, 0, 1.14), (0, 0, 1.75), "chest"),
}
for _s, _n in ((-1, "R"), (1, "L")):
    BONES["thigh." + _n] = ((_s * 0.14, 0, 0.62), (_s * 0.155, 0, 0.42), "hips")
    BONES["shin." + _n] = ((_s * 0.155, 0, 0.42), (_s * 0.17, 0, 0.22), "thigh." + _n)
    BONES["upperarm." + _n] = ((_s * 0.33, 0, 1.04), (_s * 0.39, -0.035, 0.88), "chest")
    BONES["forearm." + _n] = ((_s * 0.39, -0.035, 0.88), (_s * 0.45, -0.07, 0.72), "upperarm." + _n)
    BONES["hand." + _n] = ((_s * 0.45, -0.07, 0.72), (_s * 0.47, -0.1, 0.62), "forearm." + _n)

# Pózy: kost -> úhly (X, Y, Z) ve stupních v osách modelu. Záporné X = švih dopředu.
# "move" posouvá kost "hips" nebo "root".
READY = {"upperarm.R": (-10, 0, 0), "forearm.R": (-25, 0, 0), "hand.R": (45, 0, 0),
         "upperarm.L": (-15, 0, 0), "forearm.L": (-30, 0, 0)}


def pose(**changes) -> dict:
    result = dict(READY)
    result.update({k.replace("_", "."): v for k, v in changes.items()})
    return result


def stride(s: int) -> dict:
    lead, back = ("R", "L") if s > 0 else ("L", "R")
    result = pose(chest=(6, 0, s * 6), head=(-3, 0, -s * 4))
    result.update({
        "thigh." + lead: (-32, 0, 0), "shin." + lead: (8, 0, 0),
        "thigh." + back: (26, 0, 0), "shin." + back: (22, 0, 0),
        "upperarm.R": (-10 + s * 22, 0, 0), "upperarm.L": (-15 - s * 22, 0, 0),
    })
    return result


def passing(leg: str) -> dict:
    result = pose(chest=(6, 0, 0))
    result.update({"thigh." + leg: (-12, 0, 0), "shin." + leg: (55, 0, 0),
                   "move": {"hips": (0, 0, 0.05)}})
    return result


# akce: seznam (snímek, póza), 24 snímků za sekundu
ACTIONS = {
    "idle": [
        (1, pose()),
        (25, pose(chest=(3, 0, 0), head=(-2, 0, 6), upperarm_R=(-13, 0, 0),
                  upperarm_L=(-18, 0, 0), move={"hips": (0, 0, -0.025)})),
        (49, pose()),
    ],
    "walk": [(1, stride(1)), (7, passing("L")), (13, stride(-1)), (19, passing("R")), (25, stride(1))],
    "attack": [
        (1, pose()),
        (10, pose(chest=(-10, 0, -30), head=(5, 0, 20), upperarm_R=(-150, 0, 0),
                  forearm_R=(-30, 0, 0), hand_R=(130, 0, 0), thigh_L=(-20, 0, 0),
                  shin_L=(15, 0, 0))),
        (14, pose(chest=(18, 0, 25), head=(-10, 0, -15), upperarm_R=(-70, 0, 0),
                  forearm_R=(-10, 0, 0), hand_R=(165, 0, 0), thigh_L=(-35, 0, 0),
                  shin_L=(30, 0, 0), thigh_R=(18, 0, 0), move={"root": (0, -0.3, 0)})),
        (19, pose(chest=(20, 0, 30), head=(-10, 0, -18), upperarm_R=(-55, 0, 0),
                  forearm_R=(-10, 0, 0), hand_R=(165, 0, 0), thigh_L=(-35, 0, 0),
                  shin_L=(30, 0, 0), thigh_R=(18, 0, 0), move={"root": (0, -0.3, 0)})),
        (30, pose()),
    ],
    "death": [
        (1, pose()),
        (7, pose(chest=(-22, 0, 8), head=(-25, 0, 0), upperarm_R=(-60, 30, 0),
                 upperarm_L=(-60, -30, 0), thigh_R=(-15, 0, 0), shin_R=(35, 0, 0),
                 shin_L=(30, 0, 0), move={"hips": (0, 0.08, -0.06)})),
        (18, pose(root=(-93, 0, 0), head=(12, 0, 0), upperarm_R=(-25, 60, 0),
                  upperarm_L=(-25, -60, 0), move={"root": (0, 0.1, 0.3)})),
        (22, pose(root=(-82, 0, 0), head=(-8, 0, 0), upperarm_R=(-20, 65, 0),
                  upperarm_L=(-20, -65, 0), move={"root": (0, 0.1, 0.34)})),
        (27, pose(root=(-90, 0, 0), head=(5, 0, 20), upperarm_R=(0, 70, 0),
                  upperarm_L=(0, -70, 0), thigh_R=(-6, 8, 0), thigh_L=(-6, -8, 0),
                  forearm_R=(0, 0, 0), move={"root": (0, 0.1, 0.3)})),
    ],
}


def build_mesh():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.MATERIALS.clear()
    parts.bone("chest")
    parts.fighter(None)
    meshes = list(bpy.context.scene.collection.all_objects)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        group = obj.vertex_groups.new(name=obj["bone"])
        group.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.convert(target="MESH")  # zapeče bevel
    bpy.ops.object.join()
    joined = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    joined.name = "FighterMesh"
    return joined


def build_armature(mesh):
    data = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("Fighter", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in BONES.items():
        edit_bone = data.edit_bones.new(name)
        edit_bone.head, edit_bone.tail = head, tail
        if parent:
            edit_bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.parent = rig
    mesh.modifiers.new("rig", "ARMATURE").object = rig
    return rig


def animate(rig):
    bpy.context.scene.render.fps = 24
    rig.animation_data_create()
    for action_name, keys in ACTIONS.items():
        action = bpy.data.actions.new(action_name)
        rig.animation_data.action = action
        for frame, angles in keys:
            moves = angles.get("move", {})
            for pose_bone in rig.pose.bones:
                rest = pose_bone.bone.matrix_local.to_quaternion()
                euler = Euler([math.radians(a) for a in angles.get(pose_bone.name, (0, 0, 0))])
                pose_bone.rotation_mode = "QUATERNION"
                pose_bone.rotation_quaternion = rest.inverted() @ euler.to_quaternion() @ rest
                pose_bone.location = rest.inverted() @ Vector(moves.get(pose_bone.name, (0, 0, 0)))
                pose_bone.keyframe_insert("rotation_quaternion", frame=frame)
                pose_bone.keyframe_insert("location", frame=frame)
        rig.animation_data.action = None
        track = rig.animation_data.nla_tracks.new()
        track.name = action_name
        track.strips.new(action_name, 1, action)
        track.mute = True


if __name__ == "__main__":
    output = sys.argv[sys.argv.index("--") + 1]
    animate(build_armature(build_mesh()))
    for track in bpy.context.object.animation_data.nla_tracks:
        track.mute = False
    bpy.ops.export_scene.gltf(filepath=output, export_format="GLB",
                              export_animation_mode="NLA_TRACKS", export_yup=True)
