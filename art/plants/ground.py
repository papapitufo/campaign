# Low plants from Poly Haven (CC0), gathered into clumps light enough for a game. Run: Blender -b --python ground.py -- <folder with the gltf models> <out glb>
import bpy, sys, math, random
SRC, OUT = sys.argv[sys.argv.index("--") + 1:]; random.seed(3); bpy.ops.wm.read_factory_settings(use_empty=True)
SETS = {"fern": ("fern_02", [("fern_02_b", 0, 0, 1.0), ("fern_02_a", .32, .22, .9)], 2200), "periwinkle": ("periwinkle_plant", [("periwinkle_plant_02_LOD0", 0, 0, 1.0), ("periwinkle_plant_04_LOD0", .13, .05, 1.1), ("periwinkle_plant_05_LOD0", -.12, .08, 1.2), ("periwinkle_plant_03_LOD0", .02, -.13, 1.0)], 2600),
        "daisy": ("flower_gazania", [("flower_gazania_g_LOD0", 0, 0, 1.0), ("flower_gazania_h_LOD0", .16, .06, 1.0), ("flower_gazania_e_LOD0", -.10, .13, 1.1)], 2400)}
keep = []
for name, (src, parts, most) in SETS.items():
    was = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{src}/{src}.gltf"); new = set(bpy.data.objects) - was; got = []
    for p, x, y, k in parts:
        o = next(q for q in new if q.name.startswith(p)).copy(); o.data = o.data.copy(); bpy.context.scene.collection.objects.link(o); o.location = (x, y, 0); o.scale = o.scale * k; o.rotation_mode = "XYZ"; o.rotation_euler = (0, 0, random.uniform(0, 6)); got.append(o)
    for q in new: bpy.data.objects.remove(q)
    bpy.ops.object.select_all(action="DESELECT")
    for o in got: o.select_set(True)
    bpy.context.view_layer.objects.active = got[0]; bpy.ops.object.join(); o = got[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.name = o.data.name = name
    if len(o.data.polygons) > most: m = o.modifiers.new("d", "DECIMATE"); m.ratio = most / len(o.data.polygons); bpy.ops.object.modifier_apply(modifier="d")
    print("GROUND", name, len(o.data.polygons), [round(v, 2) for v in o.dimensions]); keep.append(o)
for i in bpy.data.images:
    if i.size[0] > 512 and "nor" not in i.name and "rough" not in i.name: pass
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True)
