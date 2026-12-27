# The people of Meridian, built with MPFB (MakeHuman for Blender) from the CC0 MakeHuman system assets.
# Run: BLENDER_USER_RESOURCES=<folder with mpfb installed> Blender -b --python art/blender/humans.py -- <unpacked system assets> <out folder> [names]
import bpy, os, sys, importlib, numpy as np
A, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
ONLY = sys.argv[sys.argv.index("--") + 3:]
P = "bl_ext.user_default.mpfb.services."
Human = importlib.import_module(P + "humanservice").HumanService
Target = importlib.import_module(P + "targetservice").TargetService
# name: gender (1 man), age (0.5 = 25, 1 = 90), muscle, weight, height, race, skin, clothes, hair, eyebrows
WHO = {
    "walt": (1, .82, .45, .62, .50, "caucasian", "old_caucasian_male", ["male_worksuit01", "shoes03"], "short04", 3),
    "june": (0, .62, .50, .55, .48, "african", "middleage_african_female", ["male_worksuit01", "shoes01"], "braid01", 6),
    "omar": (1, .60, .62, .60, .56, "african", "middleage_african_male", ["male_worksuit01", "shoes03"], "short02", 2),
    "mina": (0, .50, .45, .45, .45, "asian", "young_asian_female", ["female_casualsuit02", "shoes01"], "ponytail01", 8),
    "gus": (1, .70, .40, .85, .46, "caucasian", "middleage_caucasian_male", ["male_casualsuit02", "shoes03"], "short01", 1),
    "theo": (1, .50, .50, .45, .50, "african", "young_african_male", ["male_elegantsuit01", "shoes04"], "afro01", 4),
    "vera": (0, .72, .40, .50, .52, "caucasian", "middleage_caucasian_female", ["female_elegantsuit01", "shoes06"], "bob02", 9),
    "kenji": (1, .55, .50, .48, .48, "asian", "young_asian_male", ["male_casualsuit04", "shoes01"], "short03", 5),
    "rosa": (0, .56, .45, .62, .44, "caucasian", "young_caucasian_female2", ["female_casualsuit01", "shoes01"], "long01", 10),
    "li": (1, .85, .35, .50, .46, "asian", "old_asian_male", ["male_elegantsuit01", "shoes04"], "short04", 7),
}

def texture(mhmat):
    out = {}
    for line in open(mhmat, errors="ignore"):
        q = line.split()
        if len(q) > 1 and q[0] in ("diffuseTexture", "normalmapTexture"):
            f = os.path.join(os.path.dirname(mhmat), " ".join(q[1:]))
            if os.path.exists(f): out[q[0]] = f
    return out

def picture(path, size, alpha):
    im = bpy.data.images.load(path)
    if im.size[0] > size: im.scale(size, max(1, int(im.size[1] * size / im.size[0])))
    name = os.path.splitext(os.path.basename(path))[0]
    to = os.path.join(OUT, name + (".png" if alpha else ".jpg"))
    if not os.path.exists(to):
        im.file_format = "PNG" if alpha else "JPEG"
        im.save(filepath=to, quality=88)
    bpy.data.images.remove(im)
    return bpy.data.images.load(to, check_existing=True)

def paint(o, kind, mhmat, size, alpha=False):
    t = texture(mhmat)
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    n = m.node_tree
    b = next(x for x in n.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = {"skin": 0.55, "eyes": 0.15, "hair": 0.7}.get(kind, 0.85)
    i = n.nodes.new("ShaderNodeTexImage")
    i.image = picture(t["diffuseTexture"], size, alpha)
    n.links.new(i.outputs[0], b.inputs["Base Color"])
    if alpha: n.links.new(i.outputs[1], b.inputs["Alpha"])
    if "normalmapTexture" in t and kind not in ("skin", "hair"):
        j = n.nodes.new("ShaderNodeTexImage")
        j.image = picture(t["normalmapTexture"], 512, False)
        j.image.colorspace_settings.name = "Non-Color"
        k = n.nodes.new("ShaderNodeNormalMap")
        n.links.new(j.outputs[0], k.inputs[1])
        n.links.new(k.outputs[0], b.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(m)
    for f in o.data.polygons: f.material_index = 0

def find(folder, ext):
    return next(os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.endswith(ext))

for name, (sex, age, muscle, weight, height, race, skin, clothes, hair, brow) in WHO.items():
    if ONLY and name not in ONLY: continue
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=False)
    d = Target.get_default_macro_info_dict()
    d.update(gender=float(sex), age=age, muscle=muscle, weight=weight, height=height, proportions=0.7)
    d["race"] = {k: 0.86 if k == race else 0.07 for k in ("asian", "caucasian", "african")}
    body = Human.create_human(macro_detail_dict=d)
    rig = Human.add_builtin_rig(body, "game_engine")
    parts = [(body, "skin", f"{A}/skins/{skin}/{skin}.mhmat", 1024, False)]
    def wear(kind, folder, size, alpha=False, mat=None):
        o = Human.add_mhclo_asset(find(folder, ".mhclo"), body, asset_type=kind.capitalize(), subdiv_levels=0, material_type="NONE")
        parts.append((o, kind, mat or find(folder, ".mhmat"), size, alpha))
    for k, c in enumerate(clothes): wear("cloth" if k == 0 else "shoes", f"{A}/clothes/{c}", 1024 if k == 0 else 256)
    wear("hair", f"{A}/hair/{hair}", 512, True)
    wear("eyes", f"{A}/eyes/low-poly", 256, False, find(f"{A}/eyes/materials", "brown.mhmat"))
    wear("brows", f"{A}/eyebrows/eyebrow{brow:03d}", 256, True)
    Target.bake_targets(body)
    for o, *how in parts:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            if m.type == "MASK": bpy.ops.object.modifier_apply(modifier=m.name)
            elif m.type != "ARMATURE": o.modifiers.remove(m)
        paint(o, *how)
        for g in [g for g in o.vertex_groups if g.name not in rig.data.bones]: o.vertex_groups.remove(g)
    bpy.ops.object.select_all(action="DESELECT")
    for o, *_ in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = body.data.name = "person"
    for f in body.data.polygons: f.use_smooth = True
    high = max(v.co.z for v in body.data.vertices)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True); body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.gltf", export_format="GLTF_SEPARATE", use_selection=True, export_apply=False, export_animations=False, export_yup=True, export_keep_originals=True, export_tangents=False)
    print("PERSON", name, "%.2f m" % high, len(body.data.vertices), "verts", [m.name for m in body.data.materials], len(rig.data.bones), "bones")
