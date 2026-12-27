"""Vyexportuje figurky z lineup_test.py jako GLB (bez animací) pro srovnávací scénu v Godotu.

Spuštění: blender.exe -b --factory-startup -P tools/blender/export_lineup.py -- <složka>
"""
import os
import sys

import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import lineup_test as lt

out = sys.argv[sys.argv.index("--") + 1]
for name in ("fighter", "rogue", "cleric", "wizard", "skeleton"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    lt.MATERIALS.clear()
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    getattr(lt, name)(root)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB",
                              export_apply=True, export_yup=True)
