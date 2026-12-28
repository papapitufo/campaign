# The people of Meridian, built with MPFB (MakeHuman for Blender) from CC0 and CC-BY MakeHuman assets (credits in ASSETS.md).
# Run: BLENDER_USER_RESOURCES=<folder with mpfb installed> Blender -b --python art/blender/humans.py -- <unpacked system assets> <folder of unpacked packs> <out folder> [names]
import bpy, bmesh, os, sys, glob, re, importlib, numpy as np
from mathutils import Vector as V, kdtree
from mathutils.bvhtree import BVHTree
A, PACKS, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
ONLY = sys.argv[sys.argv.index("--") + 4:]
P = "bl_ext.user_default.mpfb.services."
Human = importlib.import_module(P + "humanservice").HumanService
Target = importlib.import_module(P + "targetservice").TargetService
WHITE, INK, NAVY, DENIM, KHAKI = (.80, .79, .75), (.10, .10, .115), (.10, .14, .24), (.20, .28, .42), (.50, .43, .31)
# sex (1 man), age (0.5 = 25, 1 = 90), muscle, weight, height; race: asian, caucasian, african; skin and its tint; face: detail targets ("cheek-" etc. take both sides);
# wear: [asset, colour or None to keep it]; hair, brows; made: apron, half apron, vest cut from what they wear
WHO = {
 "walt": dict(m=(1, .86, .45, .62, .50), race=(0, 1, 0), skin="old_caucasian_male", face={"nose-scale-horiz-incr": .7, "nose-hump-incr": .6, "ear-scale-incr": .8, "chin-jaw-drop-incr": .4, "eye-bag-incr": .7, "head-rectangular": .5},
    wear=[("elvs_male_coveralls_1", (.80, .30, .06)), ("toigo_ankle_boots_male", None), ("rehmanpolanski_beard_viking", (.74, .73, .70)), ("mindfront_knitted_hat_01", (.12, .22, .30))], hair=("short04", (.75, .74, .72)), brow=3, made=[("vest", (.62, .80, .10))]),
 "june": dict(m=(0, .74, .50, .66, .46), race=(0, 0, 1), skin="old_african_female", face={"cheek-volume-incr": .7, "mouth-scale-horiz-incr": .5, "head-round": .7, "mouth-angles-up": .7, "neck-double-incr": .4},
    wear=[("toigo_fisherman_sweater", (.74, .50, .12)), ("mindfront_female_trousers_1", (.17, .22, .32)), ("punkduck_comfortable_sneakers", None), ("punkduck_sun_visor_sports_visor", (.12, .42, .45))], hair=("elvs_braid_bun", (.32, .31, .31)), brow=6, made=[("vest", (.95, .40, .08))]),
 "tess": dict(m=(0, .44, .55, .42, .60), race=(.1, .9, 0), skin="young_caucasian_female", face={"nose-point-up": .7, "nose-scale-vert-decr": .4, "chin-triangle": .6, "head-invertedtriangular": .5, "ear-wing-incr": .6},
    wear=[("male_worksuit01", (.30, .46, .50)), ("shoes03", (.45, .18, .08)), ("mindfront_fishing_hat_01", None)], hair=("elvs_witchy", None), brow=8),
 "omar": dict(m=(1, .52, .66, .46, .62), race=(0, .1, .9), skin="young_african_male", face={"chin-prominent-incr": .6, "head-oval": .6, "nose-flaring-incr": .4, "forehead-temple-decr": .4},
    wear=[("elvs_hooded_sweat_jacket1", (.62, .12, .07)), ("mindfront_male_trousers_1", INK), ("punkduck_running_shoes_01", None), ("elvs_scruffy_beard1", (.05, .04, .04)), ("mindfront_patrol_cap", (.13, .13, .14))], hair=("short02", None), brow=2),
 "gus": dict(m=(1, .70, .45, .98, .46), race=(0, 1, 0), skin="middleage_caucasian_male", face={"cheek-volume-incr": .9, "neck-double-incr": .9, "head-fat-incr": .7, "nose-volume-incr": .7, "nose-flaring-incr": .5, "mouth-angles-up": .6},
    wear=[("toigo_basic_tucked_t-shirt", WHITE), ("toigo_wool_pants", (.30, .31, .34)), ("shoes03", INK), ("rehmanpolanski_moustache_viking", (.24, .12, .06)), ("elvs_unisex_chef_hat_1", (.82, .81, .78))], hair=("short01", None), brow=1, made=[("apron", (.78, .77, .73))]),
 "marco": dict(m=(1, .58, .72, .50, .52), race=(.05, .85, .1), skin="middleage_caucasian_male", tint=(.90, .78, .68), face={"nose-greek-incr": .7, "nose-hump-incr": .6, "head-angle-in": .4, "chin-cleft-incr": .8, "chin-width-incr": .5},
    wear=[("elvs_male_shirt_untucked_bd1", (.40, .47, .54)), ("punkduck_male_classic_jeans", INK), ("mindfront_shoes_oxford_male", None), ("culturalibre_dal_moustache", (.04, .035, .03)), ("elvs_male_flat_cap1", (.30, .25, .20))], hair=("short03", (.10, .08, .07)), brow=5, made=[("apron", (.07, .10, .09))]),
 "rosa": dict(m=(0, .60, .45, .72, .40), race=(.25, .55, .2), skin="middleage_caucasian_female", tint=(.86, .70, .58), face={"cheek-volume-incr": .8, "nose-scale-horiz-incr": .4, "mouth-lowerlip-volume-incr": .6, "head-round": .6, "mouth-dimples-in": .8},
    wear=[("joepal_crude_t-shirt_female", (.66, .14, .10)), ("punkduck_female_tight_jeans", None), ("toigo_mj_cloth_shoes", None)], hair=("elvs_50s_updo", (.10, .06, .045)), brow=10, made=[("apron", (.22, .30, .42)), ("scarf", (.80, .60, .15))]),
 "theo": dict(m=(1, .48, .55, .40, .70), race=(0, .05, .95), skin="young_african_male", face={"head-scale-vert-incr": .4, "cheek-bones-incr": .7, "nose-scale-vert-decr": .3, "ear-wing-incr": .5, "mouth-angles-up": .8},
    wear=[("elvs_male_shirt_tie_tucked1", (.80, .77, .72)), ("elvs_male_trouser", (.13, .13, .15)), ("mindfront_shoes_oxford_male", None)], hair=("afro01", None), brow=4, made=[("half", (.07, .07, .08))]),
 "kenji": dict(m=(1, .54, .42, .50, .46), race=(1, 0, 0), skin="young_asian_male", face={"head-square": .5, "nose-width1-incr": .3, "chin-width-decr": .4, "forehead-scale-vert-incr": .5},
    wear=[("elvs_male_shirt_untucked_bd1", (.11, .17, .32)), ("punkduck_male_classic_jeans", KHAKI), ("culturalibre_sneakers", None), ("punkduck_glasses_modern_form", None)], hair=("elvs_maxwell_hair", (.07, .06, .06)), brow=5, made=[("half", (.45, .28, .15))]),
 "ines": dict(m=(0, .52, .45, .48, .50), race=(0, .75, .25), skin="young_caucasian_female2", tint=(.92, .80, .70), face={"nose-curve-convex": .6, "eye-scale-incr": .3, "mouth-upperlip-volume-incr": .5, "chin-height-decr": .4, "head-oval": .7},
    wear=[("punkduck_lace_up_blouse", (.82, .79, .72)), ("toigo_long_full_skirt", None), ("toigo_ballet_flats", None)], hair=("elvs_wavy_bob", (.16, .08, .05)), brow=7, made=[("scarf", (.62, .08, .06))]),
 "vera": dict(m=(0, .80, .40, .46, .54), race=(0, 1, 0), skin="old_caucasian_female", face={"head-rectangular": .5, "nose-scale-vert-incr": .5, "nose-point-down": .4, "cheek-bones-incr": .7, "mouth-scale-vert-decr": .5, "eye-eyefold-down": .5},
    wear=[("toigo_female_double-breasted_suit", (.34, .08, .13)), ("mindfront_shoes_monk_strap_female", None), ("spamrakuen_sagerfrogs_glasses_03", None)], hair=("elvs_50s_updo", (.78, .76, .74)), brow=9),
 "raj": dict(m=(1, .68, .40, .64, .50), race=(.3, .45, .25), skin="middleage_asian_male", tint=(.72, .56, .46), face={"nose-scale-vert-incr": .5, "nose-hump-incr": .4, "eye-bag-incr": .8, "cheek-volume-incr": .4, "head-oval": .6},
    wear=[("mindfront_lusekofta", None), ("elvs_male_trouser", (.22, .19, .17)), ("mindfront_shoes_monk_strap_male", None), ("rehmanpolanski_moustache_viking", (.16, .15, .15)), ("spamrakuen_tbm_glasses_frames_01", None)], hair=("short04", (.22, .21, .21)), brow=2),
 "mina": dict(m=(0, .46, .42, .38, .42), race=(1, 0, 0), skin="young_asian_female", face={"head-triangular": .5, "eye-scale-incr": .4, "nose-point-width-decr": .4, "chin-triangle": .5, "ear-shape-pointed": .4},
    wear=[("punkduck_off-shoulder_long-sleeve_top", (.13, .13, .15)), ("toigo_harem_pants", None), ("culturalibre_sneakers", None), ("punkduck_wireless_headset", None)], hair=("elvs_katherine_hair", (.80, .26, .42)), brow=8),
 "dot": dict(m=(0, .92, .35, .60, .34), race=(1, 0, 0), skin="old_asian_female", face={"head-round": .8, "cheek-volume-incr": .5, "mouth-laugh-lines-in": .8, "mouth-angles-up": .8, "neck-double-incr": .4},
    wear=[("janexx_old_female_sweater", (.46, .36, .58)), ("toigo_long_full_skirt", (.23, .25, .29)), ("toigo_mj_cloth_shoes", None), ("toigo_round_glasses_leopard", None)], hair=("elvs_50s_updo", (.62, .62, .64)), brow=9),
 "li": dict(m=(1, .86, .35, .44, .52), race=(1, 0, 0), skin="old_asian_male", face={"head-rectangular": .4, "cheek-bones-incr": .8, "cheek-volume-decr": .7, "ear-scale-incr": .7, "ear-lobe-incr": .8, "mouth-laugh-lines-in": .6},
    wear=[("toigo_male_double-breasted_suit", (.07, .20, .15)), ("mindfront_shoes_oxford_male", None), ("culturalibre_cl_bowler_hat", None), ("rehmanpolanski_moustache_viking", (.80, .80, .78))], hair=("short04", (.78, .78, .77)), brow=7),
 "kofi": dict(m=(1, .56, .78, .56, .66), race=(0, 0, 1), skin="middleage_african_male", face={"chin-width-incr": .7, "head-square": .6, "nose-flaring-incr": .6, "neck-scale-horiz-incr": .5, "mouth-dimples-in": .6},
    wear=[("toigo_male_suit_tie_and_jacket", (.30, .06, .07)), ("mindfront_shoes_oxford_male", None)], hair=("short02", None), brow=4),
 "pavel": dict(m=(1, .62, .42, .38, .64), race=(0, 1, 0), skin="middleage_caucasian_male", face={"nose-scale-vert-incr": .6, "nose-greek-incr": .5, "head-scale-vert-incr": .5, "cheek-volume-decr": .8, "chin-prominent-incr": .4},
    wear=[("elvs_male_boho_top1", None), ("elvs_male_trouser_with_chain", (.36, .20, .12)), ("toigo_ankle_boots_male", None), ("elvs_male_trilby_hat", None), ("elvs_scruffy_beard1", (.32, .20, .11))], hair=("elvs_lady_hippy_hair", (.34, .21, .12)), brow=3),
 "sofia": dict(m=(0, .50, .55, .45, .60), race=(0, .55, .45), skin="young_african_female", tint=(1.15, 1.08, 1.02), face={"head-oval": .5, "cheek-bones-incr": .6, "mouth-lowerlip-volume-incr": .5, "nose-scale-horiz-decr": .3, "mouth-angles-up": .8},
    wear=[("mindfront_knitted_sweater_01", (.74, .70, .60)), ("punkduck_female_tight_jeans", None), ("toigo_ankle_boots_female", (.42, .24, .12))], hair=("elvs_that_80s_babe_hair", (.12, .07, .05)), brow=10),
 "boris": dict(m=(1, .60, .95, .78, .74), race=(0, 1, 0), skin="middleage_caucasian_male", tint=(1.0, .88, .82), face={"chin-width-incr": .9, "head-square": .8, "nose-width2-incr": .7, "nose-compression-compress": .4, "neck-scale-horiz-incr": .8, "forehead-nubian-incr": .5},
    wear=[("toigo_basic_tucked_t-shirt", (.18, .20, .23)), ("mindfront_male_trousers_2", (.42, .35, .24)), ("toigo_ankle_boots_male", None), ("rehmanpolanski_beard_viking", (.30, .11, .04))], hair=("short01", (.40, .16, .06)), brow=1, made=[("vest", (.95, .40, .06))]),
 "grace": dict(m=(0, .55, .75, .58, .58), race=(0, 0, 1), skin="middleage_african_female", face={"head-diamond": .5, "cheek-bones-incr": .7, "nose-flaring-incr": .4, "mouth-scale-horiz-incr": .4, "chin-prominent-incr": .3},
    wear=[("toigo_fisherman_sweater", (.14, .32, .42)), ("cortu_cargo_pants", KHAKI), ("toigo_ankle_boots_female", (.30, .20, .12))], hair=("elvs_micky_afro", None), brow=6, made=[("vest", (.62, .80, .10))]),
 "ada": dict(m=(0, .84, .40, .52, .44), race=(0, 1, 0), skin="old_caucasian_female", tint=(1.0, .92, .86), face={"nose-point-up": .4, "nose-volume-incr": .4, "cheek-volume-incr": .6, "mouth-angles-up": .9, "head-round": .5, "eye-bag-incr": .5},
    wear=[("elvs_male_boho_top1", (.46, .54, .40)), ("toigo_skirt_with_lace_ruffle", None), ("culturalibre_heroine_boots_2", None), ("culturalibre_cl_don_quixote_hat", None)], hair=("elvs_50s_updo", (.72, .71, .68)), brow=9, made=[("apron", (.55, .42, .26))]),
 "nils": dict(m=(1, .46, .35, .42, .68), race=(0, 1, 0), skin="young_caucasian_male", tint=(1.04, .96, .92), face={"ear-wing-incr": .9, "ear-scale-incr": .5, "nose-scale-vert-incr": .5, "head-scale-horiz-decr": .5, "neck-scale-vert-incr": .5, "chin-height-decr": .4},
    wear=[("mindfront_knitted_sweater_02", (.55, .36, .12)), ("elvs_male_trouser", (.30, .32, .27)), ("punkduck_comfortable_sneakers", None), ("spamrakuen_sagerfrogs_glasses_01", None)], hair=("short03", (.72, .30, .10)), brow=5),
}
credits = {}

def asset(name): # the mhclo of a piece, from the system assets or the packs
    for pat in (f"{A}/*/{name}/*.mhclo", f"{PACKS}/*/*/{name}/*.mhclo", f"{PACKS}/*/*/{name}*/*.mhclo"):
        f = sorted(glob.glob(pat))
        if f:
            t = open(f[0], errors="ignore").read(3000); g = lambda k: (re.search(r"^#\s*" + k + r"\s+(.*)$", t, re.M) or [0, ""])[1].strip()
            pack = f[0].split("/")[-4] if f[0].startswith(PACKS) else "system"; assert "AGPL" not in g("license") or pack == "system", name
            credits[os.path.basename(os.path.dirname(f[0]))] = (pack, g("author"), g("license")); return f[0]
    raise SystemExit("no asset " + name)

def recipe(clo): # material file, texture, normal map, plain colour
    m = re.search(r"^material\s+(.*)$", open(clo, errors="ignore").read(), re.M); d = os.path.dirname(clo)
    mat = os.path.join(d, m[1].strip()) if m else ""
    if not os.path.exists(mat): mat = (sorted(glob.glob(d + "/*.mhmat")) or [""])[0]
    return look(mat)
def look(mat):
    out = {"colour": (.6, .6, .6)}
    for line in open(mat, errors="ignore") if mat else []:
        q = line.split()
        if len(q) > 1 and q[0] in ("diffuseTexture", "normalmapTexture"):
            f = os.path.join(os.path.dirname(mat), " ".join(q[1:]))
            if os.path.exists(f): out[q[0]] = f
        if len(q) > 3 and q[0] == "diffuseColor": out["colour"] = tuple(map(float, q[1:4]))
    return out

def picture(path, size, alpha, name, tint=None, mode="dye"):
    to = os.path.join(OUT, name + (".png" if alpha else ".jpg"))
    im = bpy.data.images.load(path); w, h = im.size
    if w > size: im.scale(size, max(4, int(h * size / w)))
    w, h = im.size; px = np.empty(w * h * 4, dtype=np.float32); im.pixels.foreach_get(px); px = px.reshape(-1, 4)
    if tint is not None:
        t = np.array(tint, dtype=np.float32)
        if mode == "dye": # keeps the weave and the folds, changes the cloth
            g = px[:, :3] @ np.array([.3, .59, .11], dtype=np.float32); on = px[:, 3] > .5; mid = max(float(np.median(g[on] if on.any() else g)), .04)
            v = np.clip(1 + (g - mid) / (mid + .16) * 1.15, .12, 1.9); px[:, :3] = np.clip(t[None] ** (1 / 2.2) * v[:, None], 0, .97)
        else: px[:, :3] = np.clip(px[:, :3] * t[None], 0, 1)
    out = bpy.data.images.new("out", w, h, alpha=alpha); out.pixels.foreach_set(px.ravel()); out.file_format = "PNG" if alpha else "JPEG"
    out.save(filepath=to, quality=90); bpy.data.images.remove(im); bpy.data.images.remove(out)
    return bpy.data.images.load(to, check_existing=True)

def see_through(path):
    if not path.lower().endswith((".png", ".tif", ".tga")): return False
    im = bpy.data.images.load(path); px = np.empty(im.size[0] * im.size[1] * 4, dtype=np.float32); im.pixels.foreach_get(px); bpy.data.images.remove(im)
    return float((px[3::4] < .5).mean()) > .01

def paint(o, kind, tex, size, who, tint=None, alpha=False, mode="dye"):
    m = bpy.data.materials.new(kind); m.name = kind; m.use_nodes = True; n = m.node_tree
    b = next(x for x in n.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .8
    if "diffuseTexture" in tex:
        base = os.path.splitext(os.path.basename(tex["diffuseTexture"]))[0].replace(" ", "_")
        i = n.nodes.new("ShaderNodeTexImage"); i.image = picture(tex["diffuseTexture"], size, alpha, f"{who}_{base}" if tint is not None else base, tint, mode); n.links.new(i.outputs[0], b.inputs["Base Color"])
        if alpha: n.links.new(i.outputs[1], b.inputs["Alpha"])
    else: b.inputs["Base Color"].default_value = (*(tint or tex["colour"]), 1)
    if "normalmapTexture" in tex and kind not in ("skin", "hair", "brows", "beard", "eyes"):
        j = n.nodes.new("ShaderNodeTexImage"); j.image = picture(tex["normalmapTexture"], 512, False, os.path.splitext(os.path.basename(tex["normalmapTexture"]))[0].replace(" ", "_") + "_n"); j.image.colorspace_settings.name = "Non-Color"
        k = n.nodes.new("ShaderNodeNormalMap"); n.links.new(j.outputs[0], k.inputs[1]); n.links.new(k.outputs[0], b.inputs["Normal"])
    o.data.materials.clear(); o.data.materials.append(m)
    for f in o.data.polygons: f.material_index = 0

def flat(o, kind, colour):
    m = bpy.data.materials.new(kind); m.name = kind; m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*colour, 1); b.inputs["Roughness"].default_value = .85
    o.data.materials.clear(); o.data.materials.append(m)

def shape(o): dg = bpy.context.evaluated_depsgraph_get(); return [v.co.copy() for v in o.data.vertices]
def skinned(name, vs, fs, uv, src, rig): # a new piece of cloth that moves with what lies under it
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    lay = me.uv_layers.new(name="UVMap")
    for l in me.loops: lay.data[l.index].uv = uv[l.vertex_index]
    tree = kdtree.KDTree(sum(len(s.data.vertices) for s in src)); refs = []
    for s in src:
        for v in s.data.vertices: tree.insert(v.co, len(refs)); refs.append((s, v.index))
    tree.balance()
    for b in rig.data.bones: o.vertex_groups.new(name=b.name)
    for i, v in enumerate(me.vertices):
        sums = {}
        for co, k, d in tree.find_n(v.co, 5):
            s, vi = refs[k]
            for g in s.data.vertices[vi].groups:
                n = s.vertex_groups[g.group].name
                if n in rig.data.bones: sums[n] = sums.get(n, 0) + g.weight / (d + .01)
        t = sum(sums.values()) or 1
        for n, w in sums.items(): o.vertex_groups[n].add([i], w / t, "REPLACE")
    m = o.modifiers.new("rig", "ARMATURE"); m.object = rig; o.parent = rig; return o

def trunk(o): # without the arms, which stand away from the body here
    names = {g.index: g.name for g in o.vertex_groups}; out = [sum(g.weight for g in v.groups if any(k in names.get(g.group, "") for k in ("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"))) > .3 for v in o.data.vertices]
    return BVHTree.FromPolygons([v.co[:] for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons if not any(out[i] for i in p.vertices)])

def apron(kind, colour, under, rig, high, loose=0): # cloth hung over the front and pulled round the sides. Blender: people face -Y, Z up
    trees = [trunk(o) for o in under]; top = high * (.76 if kind == "apron" else .60); low = high * .30; vs = []; fs = []; uv = []; nx, nz = 23, 26
    grid = {}
    for j in range(nz):
        t = j / (nz - 1); z = top + (low - top) * t; waist = high * .60; half = .115 + .10 * min(1, max(0, (top - z) / max(top - waist, .001))) if z > waist else .215
        for i in range(nx):
            s = i / (nx - 1) * 2 - 1; a = s * half / .165; d = V((np.sin(a), -np.cos(a), 0)); best = None
            for tr in trees:
                h = tr.ray_cast(V((d.x * .6, d.y * .6 , z)), -d)
                if h[0] is not None and (best is None or (h[0] - V((0, 0, z))).dot(d) > best): best = (h[0] - V((0, 0, z))).dot(d)
            grid[i, j] = [d, best if best is not None else .12, z]
    for j in range(1, nz): # below the belly it hangs straight, never tucks back in
        for i in range(nx):
            if grid[i, j][2] < high * .56: grid[i, j][1] = max(grid[i, j][1], grid[i, j - 1][1] - .0015)
    for _ in range(5):
        new = {k: (sum(grid[q][1] for q in ((k[0] - 1, k[1]), (k[0] + 1, k[1]), (k[0], k[1] - 1), (k[0], k[1] + 1)) if q in grid) / sum(q in grid for q in ((k[0] - 1, k[1]), (k[0] + 1, k[1]), (k[0], k[1] - 1), (k[0], k[1] + 1)))) for k in grid}
        for k in grid: grid[k][1] = max(grid[k][1] if grid[k][2] > high * .56 else 0, new[k])
    for j in range(nz):
        for i in range(nx):
            d, r, z = grid[i, j]; fold = .007 * np.sin(i * 1.45 + .4) * max(0, (high * .56 - z) / high * 4); vs.append(d * (r + .012 + fold + loose * min(1, max(0, (high * .56 - z) / high * 8))) + V((0, 0, z))); uv.append((i / (nx - 1), 1 - j / (nz - 1)))
    for j in range(nz - 1):
        for i in range(nx - 1): a = j * nx + i; fs.append((a, a + nx, a + nx + 1, a + 1))
    o = skinned("apron", vs, fs, uv, [under[0]], rig); m = o.modifiers.new("t", "SOLIDIFY"); m.thickness = .004; m.offset = 0; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="t")
    parts = [o]
    if kind == "apron": # neck strap: a ribbon up over the shoulders
        w = grid[1, 0]; pts = []
        for k in range(15):
            a = np.pi * k / 14; x = np.cos(a) * .085; y0 = np.sin(a); z = top + (high * .845 - top) * np.sin(a * .5) ** .8 if k < 8 else top + (high * .845 - top) * np.sin((np.pi - a) * .5) ** .8
            hit = [tr.find_nearest(V((x, -.12 + .20 * y0, z))) for tr in trees]; h = min((q for q in hit if q[0] is not None), key=lambda q: q[3]); n = h[1]; pts.append((h[0] + n * .010, n))
        vv = []; ff = []; uu = []
        for k, (p, n) in enumerate(pts):
            t = (pts[min(k + 1, 14)][0] - pts[max(k - 1, 0)][0]).normalized(); s = t.cross(n).normalized() * .011; vv += [p - s, p + s]; uu += [(.5, .5), (.52, .5)]
            if k: q = 2 * k; ff.append((q - 2, q - 1, q + 1, q))
        parts.append(skinned("strap", vv, ff, uu, [under[0]], rig))
    for p in parts: flat(p, "plain", colour)
    return parts

def vest(colour, o, body, rig, high): # the trunk of what they wear, a little further out, in working colours with bright bands
    o = o.copy(); o.data = o.data.copy(); bpy.context.scene.collection.objects.link(o); bm = bmesh.new(); bm.from_mesh(o.data)
    if len(bm.faces) < 9000: bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data); bm.free(); o.data.update()
    me = o.data; names = {g.index: g.name for g in o.vertex_groups}
    def arm(v): return sum(g.weight for g in v.groups if any(k in names.get(g.group, "") for k in ("upperarm", "lowerarm", "hand", "neck", "head")))
    ok = [arm(v) < .42 and high * .53 < v.co.z < high * .835 for v in me.vertices]; use = [p for p in me.polygons if all(ok[i] for i in p.vertices)]
    ids = {}; vs = []; uv = []
    for p in use:
        for i in p.vertices:
            if i not in ids:
                v = me.vertices[i]; ids[i] = len(vs); vs.append(v.co + v.normal * .011); uv.append((v.co.x * 2 + .5, (v.co.z / high - .53) / .305))
    near = {}; count = {} # draw the ragged edge into a line
    for p in use:
        for e in p.edge_keys: count[e] = count.get(e, 0) + 1
    for (a, b), c in count.items():
        if c == 1: near.setdefault(ids[a], []).append(ids[b]); near.setdefault(ids[b], []).append(ids[a])
    for _ in range(14):
        new = {i: (vs[i] * 2 + sum((vs[j] for j in ns), V())) / (2 + len(ns)) for i, ns in near.items() if len(ns) == 2}
        for i, v in new.items(): vs[i] = v
    uv = [(v.x * 2 + .5, (v.z / high - .53) / .305) for v in vs]
    q = skinned("vest", vs, [tuple(ids[i] for i in p.vertices) for p in use], uv, [o], rig)
    f = os.path.join(OUT, "vest_%02x%02x%02x.png" % tuple(int(c * 255) for c in colour)); n = 128; px = np.ones((n, n, 4), dtype=np.float32); px[:, :, :3] = np.array(colour) ** (1 / 2.2)
    for a, b in ((.10, .22), (.42, .54)): px[int(a * n):int(b * n), :, :3] = (.78, .80, .80)
    for c in (.31, .69): px[int(.42 * n):, int((c - .035) * n):int((c + .035) * n), :3] = (.78, .80, .80)
    im = bpy.data.images.new("v", n, n); im.pixels.foreach_set(px.ravel()); im.file_format = "PNG"; im.save(filepath=f); bpy.data.images.remove(im)
    paint(q, "vest", {"diffuseTexture": f}, 128, "v"); bpy.data.objects.remove(o); return [q]

def scarf(colour, body, rig, high): # a kerchief tied round the neck
    tr = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get()); vs = []; fs = []; uv = []; n = 28; cz = high * .838
    for k in range(n):
        a = 2 * np.pi * k / n; d = V((np.sin(a), -np.cos(a), 0))
        for j, (dz, out) in enumerate(((.026, .006), (.012, .020), (-.006, .020), (-.030 - .05 * max(0, np.cos(a)) ** 6, .008))):
            z = cz + dz + .012 * np.cos(a) * -1; h = tr.ray_cast(V((0, .012, z)) + d * .4, -d); r = (h[0] - V((0, .012, z))).length if h[0] is not None and h[3] < .4 else .06
            vs.append(V((0, .012, z)) + d * (min(r, .10) + out)); uv.append((k / n, j / 3))
    for k in range(n):
        for j in range(3): a, b = k * 4 + j, ((k + 1) % n) * 4 + j; fs.append((a, a + 1, b + 1, b))
    o = skinned("scarf", vs, fs, uv, [body], rig); flat(o, "plain", colour); return [o]

def slim(o, most):
    n = len(o.data.polygons)
    if n > most:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = most / n / (2 if False else 1); o.modifiers.move(len(o.modifiers) - 1, 0); bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="d")

os.makedirs(OUT, exist_ok=True)
for name, w in WHO.items():
    if ONLY and name not in ONLY: continue
    bpy.ops.wm.read_homefile(use_empty=True, use_factory_startup=False)
    d = Target.get_default_macro_info_dict(); sex, age, muscle, weight, height = w["m"]
    d.update(gender=float(sex), age=age, muscle=muscle, weight=weight, height=height, proportions=.62); d["race"] = dict(zip(("asian", "caucasian", "african"), w["race"]))
    body = Human.create_human(macro_detail_dict=d)
    for t, v in w["face"].items():
        both = t.split("-")[0] in ("cheek", "ear", "eye")
        for side in (("l-", "r-") if both else ("",)):
            f = Target.target_full_path(side + t)
            if not f: print("NO TARGET", side + t); continue
            Target.load_target(body, f, weight=v)
    rig = Human.add_builtin_rig(body, "game_engine"); parts = [(body, "skin", look(f"{A}/skins/{w['skin']}/{w['skin']}.mhmat"), 1024, w.get("tint"), False, "wash")]
    def wear(clo, kind, size, most, tint=None, tex=None):
        o = Human.add_mhclo_asset(clo, body, asset_type="Clothes" if kind in ("cloth", "shoes", "glasses", "hat", "beard") else kind.capitalize(), subdiv_levels=0, material_type="NONE"); slim(o, most); tex = tex or recipe(clo)
        alpha = kind in ("hair", "brows", "beard") or ("diffuseTexture" in tex and see_through(tex["diffuseTexture"])); parts.append((o, kind if kind != "cloth" or not alpha else "lace", tex, size, tint, alpha, "dye")); return o
    worn = []
    for c, tint in w["wear"]:
        clo = asset(c); kind = "beard" if "beard" in c or "moustache" in c else "glasses" if "glass" in c else "hat" if any(k in clo for k in ("/hats",)) or "headset" in c else "shoes" if "shoes0" in clo else "cloth"
        o = wear(clo, kind, {"cloth": 1024, "hat": 256}.get(kind, 256), {"cloth": 5200, "shoes": 1600, "beard": 3000}.get(kind, 2200), tint)
        if kind == "cloth": worn.append(o)
    h, tint = w["hair"]
    if h == "elvs_witchy": h, tint = "ponytail01", (.78, .48, .18)
    wear(asset(h), "hair", 512, 6500, tint)
    wear(f"{A}/eyes/low-poly/low-poly.mhclo" if os.path.exists(f"{A}/eyes/low-poly/low-poly.mhclo") else glob.glob(f"{A}/eyes/low-poly/*.mhclo")[0], "eyes", 256, 9999, None, look(sorted(glob.glob(f"{A}/eyes/materials/*%s*.mhmat" % ("blue" if name in ("tess", "nils", "boris") else "green" if name in ("ada", "vera") else "brown")))[0]))
    wear(glob.glob(f"{A}/eyebrows/eyebrow{w['brow']:03d}/*.mhclo")[0], "brows", 256, 9999, (w["hair"][1] if w["hair"][1] and h != "elvs_katherine_hair" else None))
    Target.bake_targets(body); high = max(v.co.z for v in body.data.vertices[:13380])
    extra = []
    skirt = len(worn) > 1 and "skirt" in w["wear"][1][0]
    if skirt: # the blouse goes in, the waistband over it
        for v in worn[1].data.vertices:
            if v.co.z / high > .52: v.co += v.normal * .014
        for v in worn[0].data.vertices:
            if v.co.z / high < .64: v.co -= v.normal * .022 * min(1, (.64 - v.co.z / high) / .04)
    elif len(worn) > 1: # a top worn over a belt
        for v in worn[0].data.vertices:
            z = v.co.z / high
            if z < .66: v.co += v.normal * .016 * min(1, (.66 - z) / .04)
    for kind, colour in w.get("made", []):
        under = [worn[0], *worn[1:], body] if worn else [body]
        extra += vest(colour, worn[0], body, rig, high) if kind == "vest" else scarf(colour, body, rig, high) if kind == "scarf" else apron(kind, colour, [body] + worn, rig, high, .06 if skirt else 0)
    for o, *how in parts:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            if m.type == "MASK": bpy.ops.object.modifier_apply(modifier=m.name)
            elif m.type != "ARMATURE": o.modifiers.remove(m)
        paint(o, how[0], how[1], how[2], name, how[3], how[4], how[5])
        for g in [g for g in o.vertex_groups if g.name not in rig.data.bones]: o.vertex_groups.remove(g)
    bpy.ops.object.select_all(action="DESELECT")
    for o in [q[0] for q in parts] + extra: o.select_set(True)
    for o in [q[0] for q in parts] + extra:
        if o.data.uv_layers: o.data.uv_layers[0].name = "UVMap"
    bpy.context.view_layer.objects.active = body; bpy.ops.object.join(); body.name = body.data.name = "person"
    for f in body.data.polygons: f.use_smooth = True
    bpy.ops.object.select_all(action="DESELECT"); rig.select_set(True); body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.gltf", export_format="GLTF_SEPARATE", use_selection=True, export_apply=False, export_animations=False, export_yup=True, export_keep_originals=True, export_tangents=False)
    print("PERSON", name, "%.2f m" % high, len(body.data.vertices), "verts", len(body.data.polygons), "faces", [m.name for m in body.data.materials])
for k, v in sorted(credits.items()): print("CREDIT", k, *v, sep=" | ")
