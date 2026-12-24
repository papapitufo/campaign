# Breacher: original Slack Tide mercenary, built from code. Blender: Z up, character faces -Y.
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix
import os; ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=ROOT + "/assets/characters/base/Superhero_Male_FullBody.gltf")
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
base = max((o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"), key=lambda o: len(o.data.polygons))
for o in list(bpy.data.objects):
    if o not in (arm, base): bpy.data.objects.remove(o)
J = {b.name: arm.matrix_world @ b.head_local for b in arm.data.bones}
print("JOINTS", {k: tuple(round(c, 3) for c in J[k]) for k in ("pelvis", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "thigh_l", "calf_l", "foot_l")})
M = base.matrix_world.copy()
gname = {g.index: g.name for g in base.vertex_groups}
def bone_of(v): return gname[max(v.groups, key=lambda g: g.weight).group] if v.groups else "root"
VB = [bone_of(v) for v in base.data.vertices]
VP = [M @ v.co for v in base.data.vertices]
L = 1 if J["hand_l"].x > 0 else -1

# ---------- materials ----------
def ramp(nt, a, b, ca, cb):
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = a, b
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = ca, cb
    return r
def mix(nt, f, a, b):
    m = nt.nodes.new("ShaderNodeMix"); m.data_type = "RGBA"
    for sock, v in ((m.inputs[0], f), (m.inputs[6], a), (m.inputs[7], b)):
        if hasattr(v, "is_output"): nt.links.new(v, sock)
        else: sock.default_value = v
    return m.outputs[2]
def noise(nt, scale, detail=6):
    c = nt.nodes.new("ShaderNodeTexCoord"); n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail
    nt.links.new(c.outputs["Object"], n.inputs["Vector"]); return n.outputs[0]
def material(name, col, rough, metal=0.0, wear=None, salt=0.0, tex=None, bump=0.15, tile=6.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    c = (*col, 1)
    grime = ramp(nt, 0.35, 0.72, (0.45, 0.42, 0.38, 1), (1, 1, 1, 1)); nt.links.new(noise(nt, 5), grime.inputs[0])
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 0.8
    mul.inputs[6].default_value = c; nt.links.new(grime.outputs[0], mul.inputs[7]); out = mul.outputs[2]
    if tex:
        co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (tile,) * 3
        nt.links.new(co.outputs["Object"], mp.inputs[0])
        def img(f, data):
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{ROOT}/assets/textures/{tex}/{f}", check_existing=True)
            t.projection = "BOX"; t.projection_blend = 0.3
            if data: t.image.colorspace_settings.name = "Non-Color"
            nt.links.new(mp.outputs[0], t.inputs[0]); return t.outputs[0]
        h = nt.nodes.new("ShaderNodeRGBToBW"); nt.links.new(img("diffuse.jpg", False), h.inputs[0])
        b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = 0.5; b.inputs["Distance"].default_value = 0.002
        nt.links.new(h.outputs[0], b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"])
    else:
        b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = 0.002
        nt.links.new(noise(nt, 90), b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"])
    if wear: # chipped edges: compare the true normal with a bevelled one
        g = nt.nodes.new("ShaderNodeNewGeometry"); bv = nt.nodes.new("ShaderNodeBevel"); bv.inputs[0].default_value = 0.006
        d = nt.nodes.new("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"
        nt.links.new(g.outputs["Normal"], d.inputs[0]); nt.links.new(bv.outputs[0], d.inputs[1])
        a = nt.nodes.new("ShaderNodeMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = 0.10; a.inputs[2].default_value = -0.05
        nt.links.new(noise(nt, 28), a.inputs[0]); s = nt.nodes.new("ShaderNodeMath"); s.operation = "ADD"
        nt.links.new(d.outputs["Value"], s.inputs[0]); nt.links.new(a.outputs[0], s.inputs[1])
        r = ramp(nt, 0.955, 0.985, (1, 1, 1, 1), (0, 0, 0, 1)); nt.links.new(s.outputs[0], r.inputs[0])
        out = mix(nt, r.outputs[0], out, (*wear, 1))
    if salt: # dried tide marks climbing from the ground
        g = nt.nodes.new("ShaderNodeNewGeometry"); xyz = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(g.outputs["Position"], xyz.inputs[0])
        a = nt.nodes.new("ShaderNodeMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = 0.55; nt.links.new(noise(nt, 9), a.inputs[0]); nt.links.new(xyz.outputs[2], a.inputs[2])
        r = ramp(nt, 0.36, 0.74, (salt, salt, salt, 1), (0, 0, 0, 1)); nt.links.new(a.outputs[0], r.inputs[0])
        out = mix(nt, r.outputs[0], out, (0.50, 0.47, 0.42, 1))
    nt.links.new(out, p.inputs["Base Color"])
    rr = nt.nodes.new("ShaderNodeMapRange"); rr.inputs[3].default_value = max(0.05, rough - 0.14); rr.inputs[4].default_value = min(1, rough + 0.14)
    nt.links.new(noise(nt, 14), rr.inputs[0]); nt.links.new(rr.outputs[0], p.inputs["Roughness"]); p.inputs["Metallic"].default_value = metal
    return m
def emit(name, col, power):
    m = bpy.data.materials.new(name); m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*col, 1); p.inputs["Emission Color"].default_value = (*col, 1); p.inputs["Emission Strength"].default_value = power
    return m
SUIT = material("suit", (0.026, 0.027, 0.030), 0.88, tex="denim_fabric_03", salt=0.16, tile=5)
COWL = material("cowl", (0.024, 0.023, 0.026), 0.60, tex="fabric_leather_02", tile=4)
WEB = material("webbing", (0.10, 0.085, 0.060), 0.88, tex="denim_fabric_03", tile=9)
PLATE = material("ceramic", (0.135, 0.140, 0.150), 0.52, 0.10, wear=(0.30, 0.29, 0.28), salt=0.24)
BONE = material("sulphur", (0.42, 0.30, 0.035), 0.56, wear=(0.07, 0.07, 0.075), salt=0.2)
MARK = material("marking", (0.46, 0.45, 0.42), 0.6, wear=(0.08, 0.08, 0.09))
STEEL = material("steel", (0.17, 0.17, 0.175), 0.36, 1.0, wear=(0.55, 0.53, 0.50))
RUBBER = material("rubber", (0.022, 0.022, 0.024), 0.62, salt=0.14)
AMBER = emit("amber", (1.0, 0.30, 0.03), 3.5)
GLASS = material("glass", (0.010, 0.012, 0.016), 0.16)
parts = []

# ---------- builders ----------
def finish(o, mat, smooth=True):
    o.data.materials.clear(); o.data.materials.append(mat)
    if smooth:
        for p in o.data.polygons: p.use_smooth = True
    parts.append(o); return o
def mod(o, kind, **kw):
    m = o.modifiers.new(kind.lower(), kind)
    for k, v in kw.items(): setattr(m, k, v)
    return m
def shell(name, keep, mat, push, thick=0.0, relax=0, wrinkle=0.0, bevel=0.0, sub=1):
    me = base.data.copy(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); o.matrix_world = M
    bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not all(keep(VP[v.index], VB[v.index]) for v in f.verts)], context="FACES")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004); bm.to_mesh(me); bm.free()
    if relax: mod(o, "SMOOTH", factor=0.5, iterations=relax)
    mod(o, "DISPLACE", strength=push, mid_level=0.0)
    if sub: mod(o, "SUBSURF", levels=sub, render_levels=sub)
    if wrinkle:
        t = bpy.data.textures.new(name, "CLOUDS"); t.noise_scale = 0.075; t.noise_depth = 2
        e = bpy.data.objects.new(name + "_fold", None); sc.collection.objects.link(e); e.scale = (1.5, 1.5, 0.55)
        mod(o, "DISPLACE", strength=wrinkle, mid_level=0.5, texture=t, texture_coords="OBJECT", texture_coords_object=e)
    if thick: mod(o, "SOLIDIFY", thickness=thick, offset=1)
    if bevel: mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE")
    return finish(o, mat)
def solid(name, bm, mat, mw, bevel, smooth=True):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); o.matrix_world = mw
    if bevel: mod(o, "BEVEL", width=bevel, segments=3, limit_method="ANGLE", angle_limit=math.radians(35))
    finish(o, mat, smooth); mod(o, "WEIGHTED_NORMAL", keep_sharp=True); return o
def box(name, size, at, mat, rot=(0, 0, 0), bevel=0.006, taper=1.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = taper if v.co.z > 0 else 1
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2]))
    return solid(name, bm, mat, Matrix.Translation(at) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X"), bevel)
def rod(name, a, b, r0, r1, mat, bevel=0.003, seg=28):
    a, b = Vector(a), Vector(b); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=(b - a).length)
    return solid(name, bm, mat, Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4(), bevel)
def cable(name, pts, r, mat):
    cu = bpy.data.curves.new(name, "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = r; cu.bevel_resolution = 4
    s = cu.splines.new("BEZIER"); s.bezier_points.add(len(pts) - 1)
    for q, p in zip(s.bezier_points, pts): q.co = p; q.handle_left_type = q.handle_right_type = "AUTO"
    o = bpy.data.objects.new(name, cu); sc.collection.objects.link(o); cu.materials.append(mat); parts.append(o); return o

from mathutils.bvhtree import BVHTree
def tree(keep):
    fs = [tuple(p.vertices) for p in base.data.polygons if all(keep(VB[i]) for i in p.vertices)]
    return BVHTree.FromPolygons(VP, fs)
def wrap(name, bvh, a, b, face, half, push, thick, mat, rows=14, cols=40, shape=None, bevel=0.004, bulge=0.0, soften=6):
    """Clean panel around the segment a-b. `face` = direction of its middle, `half` = half arc in degrees (180 = closed)."""
    a, b = Vector(a), Vector(b); ax = (b - a).normalized(); f = Vector(face); f = (f - ax * f.dot(ax)).normalized(); sd = ax.cross(f)
    closed = half >= 180; R = []
    for i in range(rows + 1):
        t = i / rows; o = a.lerp(b, t); k = shape(t) if shape else 1.0; row = []
        for j in range(cols + (0 if closed else 1)):
            an = math.radians(half) * k * (2 * j / cols - 1); d = f * math.cos(an) + sd * math.sin(an)
            h = bvh.ray_cast(o + d * 0.45, -d, 0.45); row.append([an, (h[0] - o).dot(d) if h[0] else None])
        known = [q[1] for q in row if q[1]] or [0.07]; m = sum(known) / len(known)
        R.append([[q[0], q[1] or m] for q in row])
    for _ in range(soften):
        N = [[q[1] for q in row] for row in R]
        for i, row in enumerate(R):
            for j, q in enumerate(row):
                n = len(row); jl, jr = ((j - 1) % n, (j + 1) % n) if closed else (max(0, j - 1), min(n - 1, j + 1))
                q[1] = (N[i][j] * 2 + N[i][jl] + N[i][jr] + N[max(0, i - 1)][j] + N[min(rows, i + 1)][j]) / 6
    bm = bmesh.new(); V = []
    for i, row in enumerate(R):
        t = i / rows; o = a.lerp(b, t)
        V.append([bm.verts.new(o + (f * math.cos(q[0]) + sd * math.sin(q[0])) * (q[1] + push + bulge * math.sin(math.pi * t) * math.cos(q[0] * 0.5))) for q in row])
    for i in range(rows):
        n = len(V[i])
        for j in range(n if closed else n - 1): bm.faces.new((V[i][j], V[i][(j + 1) % n], V[i + 1][(j + 1) % n], V[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    q = V[rows // 2][cols // 2]
    if q.normal.dot(f) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    mod(o, "SOLIDIFY", thickness=thick, offset=1); mod(o, "BEVEL", width=bevel, segments=3, limit_method="ANGLE", angle_limit=math.radians(40)); finish(o, mat)
    mod(o, "WEIGHTED_NORMAL", keep_sharp=True); return o
def chamfer(lo, hi, c=0.18): # narrower towards the top/bottom ends, straight between
    return lambda t: min(1.0, lo + (1 - lo) * t / c if t < c else 1.0, hi + (1 - hi) * (1 - t) / c if t > 1 - c else 1.0)
ARM = ("clavicle", "upperarm", "lowerarm"); HAND = ("hand", "index", "middle", "ring", "pinky", "thumb")
LEG = ("thigh", "calf"); FOOT = ("foot", "ball")
isin = lambda b, g: b.startswith(g)
left = lambda b: b.endswith("_l")
neck, hip, knee, ankle = J["neck_01"], J["pelvis"], J["calf_l"], J["foot_l"]
def front(z, x=0.0, w=0.03):
    c = [p.y for p in VP if abs(p.z - z) < 0.03 and abs(p.x - x) < w]; return min(c) if c else 0
def back(z, x=0.0, w=0.03):
    c = [p.y for p in VP if abs(p.z - z) < 0.03 and abs(p.x - x) < w]; return max(c) if c else 0

# ---------- clothing ----------
FWD = Vector((0, -1, 0)); UP = Vector((0, 0, 1))
shell("trousers", lambda p, b: (isin(b, LEG) or b in ("pelvis", "spine_01")) and p.z > ankle.z + 0.02, SUIT, 0.024, relax=6, wrinkle=0.022, sub=2)
shell("jacket", lambda p, b: (b.startswith("spine") or b in ("pelvis", "neck_01") or (isin(b, ARM) and not (left(b) and not b.startswith("clavicle")))) and p.z > hip.z - 0.04, SUIT, 0.022, relax=8, wrinkle=0.018, sub=2)
shell("glove", lambda p, b: (isin(b, HAND) or b == "lowerarm_r") and not left(b) and abs(p.x) > abs(J["hand_r"].x) - 0.05, RUBBER, 0.005, sub=1)
T = {"torso": tree(lambda b: b.startswith("spine") or b.startswith("clavicle") or b in ("pelvis", "neck_01"))}
for q in ("l", "r"):
    T["leg" + q] = tree(lambda b, q=q: b in ("thigh_" + q, "calf_" + q, "foot_" + q))
    T["arm" + q] = tree(lambda b, q=q: b in ("upperarm_" + q, "lowerarm_" + q, "clavicle_" + q))
chest = J["spine_03"]
for q in ("l", "r"):
    leg = T["leg" + q]; h0, k0, a0 = J["thigh_" + q], J["calf_" + q], J["foot_" + q]; s = 1 if h0.x > 0 else -1; out = Vector((s, 0, 0))
    # boot: lofted foot, tall shaft, sole with heel, toe guard, two straps
    bm = bmesh.new(); rings = []
    for y, w, z0, z1 in ((0.085, 0.030, 0.03, 0.09), (0.070, 0.044, 0.02, 0.125), (0.02, 0.050, 0.02, 0.150), (-0.04, 0.050, 0.02, 0.135), (-0.09, 0.053, 0.02, 0.105), (-0.14, 0.054, 0.02, 0.085), (-0.185, 0.046, 0.022, 0.072), (-0.21, 0.026, 0.03, 0.055)):
        rings.append([bm.verts.new((a0.x + s * 0.004 + math.copysign(abs(math.cos(u)) ** 0.75, math.cos(u)) * w, a0.y - 0.02 + y, (z0 + z1) / 2 + math.copysign(abs(math.sin(u)) ** 0.75, math.sin(u)) * (z1 - z0) / 2)) for u in [i * math.tau / 24 for i in range(24)]])
    for A, B_ in zip(rings, rings[1:]):
        for i in range(24): bm.faces.new((A[i], A[(i + 1) % 24], B_[(i + 1) % 24], B_[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = solid("bootfoot", bm, RUBBER, Matrix.Identity(4), 0); mod(o, "SUBSURF", levels=1, render_levels=1)
    f0 = Vector((a0.x + s * 0.004, a0.y - 0.02, 0))
    box("sole", (0.118, 0.225, 0.026), f0 + Vector((0, -0.095, 0.013)), RUBBER, bevel=0.009); box("heel", (0.098, 0.085, 0.034), f0 + Vector((0, 0.052, 0.017)), RUBBER, bevel=0.008)
    wrap("shaft", leg, a0 + UP * 0.02, a0 + UP * 0.20, FWD, 180, 0.026, 0.010, RUBBER, bevel=0.003)
    for z in (0.045, 0.125): wrap("bootstrap", leg, a0 + UP * z, a0 + UP * (z + 0.026), FWD, 180, 0.037, 0.005, WEB, rows=2, bevel=0.0015); box("buckle", (0.010, 0.030, 0.032), a0 + UP * (z + 0.013) + out * 0.092, STEEL, bevel=0.003)
    box("toeguard", (0.104, 0.075, 0.050), f0 + Vector((0, -0.172, 0.052)), PLATE, bevel=0.018, taper=0.78)
    # shin, knee, thigh
    wrap("shin", leg, k0.lerp(a0, 0.20), k0.lerp(a0, 0.70), FWD, 78, 0.034, 0.013, PLATE, shape=chamfer(0.62, 0.70), bulge=0.008)
    if s == L:
        for i in range(5): wrap("shin_rib", leg, k0.lerp(a0, 0.25 + i * 0.09), k0.lerp(a0, 0.29 + i * 0.09), FWD, 60, 0.047, 0.007, BONE if i == 0 else STEEL, rows=2, bevel=0.002)
    wrap("kneecup", leg, k0 + UP * 0.062, k0 - UP * 0.068, FWD, 72, 0.040, 0.016, STEEL if s == L else PLATE, shape=chamfer(0.45, 0.45, 0.34), bulge=0.022)
    wrap("thighplate", leg, h0.lerp(k0, 0.34), h0.lerp(k0, 0.72), FWD + out * 0.75, 62, 0.036, 0.014, PLATE, shape=chamfer(0.66, 0.56), bulge=0.006)
    for t in (0.40, 0.64): wrap("thighstrap", leg, h0.lerp(k0, t), h0.lerp(k0, t + 0.055), FWD, 180, 0.030, 0.005, WEB, rows=2, bevel=0.0015)
    for t in (0.28, 0.60): wrap("shinstrap", leg, k0.lerp(a0, t), k0.lerp(a0, t + 0.05), FWD, 180, 0.029, 0.005, WEB, rows=2, bevel=0.0015)
# holster on the outer thigh
h0 = J["thigh_r"].lerp(J["calf_r"], 0.42); sx = 1 if h0.x > 0 else -1
box("holster", (0.040, 0.085, 0.17), h0 + Vector((sx * 0.142, 0.03, 0.02)), RUBBER, bevel=0.012, taper=1.15); box("grip", (0.028, 0.045, 0.075), h0 + Vector((sx * 0.146, 0.052, 0.135)), STEEL, rot=(math.radians(-18), 0, 0), bevel=0.008)

# ---------- torso: carrier, split chest armour, side plates, yoke ----------
tt = T["torso"]; c0 = Vector((0, 0.045, 0))
at = lambda z: c0 + UP * z
wrap("carrier", tt, at(hip.z + 0.20), at(chest.z + 0.115), FWD, 180, 0.030, 0.012, WEB, rows=18, cols=64, soften=10)
DG = Vector((-L * 0.16, 0, 0))
wrap("slab", tt, at(chest.z - 0.060) - DG * 0.25, at(chest.z + 0.118) + DG * 0.25, FWD + Vector((-L * 0.20, 0, 0)), 47, 0.048, 0.022, PLATE, rows=20, cols=56, shape=chamfer(0.74, 0.86, 0.22), bulge=0.012, soften=14)
wrap("slab_edge", tt, at(chest.z - 0.052) - DG * 0.25, at(chest.z - 0.040) - DG * 0.22, FWD + Vector((-L * 0.20, 0, 0)), 34, 0.073, 0.005, BONE, rows=2, bevel=0.002, soften=14)
mx = Vector((-L * 0.085, front(chest.z + 0.02, -L * 0.085) - 0.083, chest.z + 0.045))
rod("manifold", mx, mx + FWD * 0.026, 0.034, 0.030, STEEL, 0.005); rod("dial", mx + FWD * 0.024, mx + FWD * 0.029, 0.020, 0.020, RUBBER, 0.002); rod("dial_lamp", mx + FWD * 0.028 + UP * 0.008, mx + FWD * 0.0305 + UP * 0.008, 0.0045, 0.0045, AMBER, 0)
for k in (0, 1): cable("airline", [mx + Vector((-L * 0.030, -0.012, -0.010 - k * 0.022)), mx + Vector((-L * 0.085, -0.004, -0.050 - k * 0.030)), Vector((-L * 0.200, 0.03, chest.z - 0.045 - k * 0.035)), Vector((-L * 0.150, back(chest.z) + 0.060, chest.z - 0.03 - k * 0.03))], 0.0125, RUBBER)
for k, z in enumerate((0.205, 0.262, 0.319)): wrap("belly", tt, at(hip.z + z), at(hip.z + z + 0.048), FWD, 40 - k * 2, 0.044, 0.010, PLATE, rows=5, shape=chamfer(0.88, 0.88, 0.3), bevel=0.003, soften=12)
for sgn in (-1, 1): wrap("flank", tt, at(hip.z + 0.215), at(chest.z + 0.03), Vector((sgn, 0.1, 0)), 25, 0.044, 0.012, PLATE, shape=chamfer(0.8, 0.55, 0.25), soften=12)

# belt line, pouches, back unit
z = hip.z + 0.085; fy, by = front(z), back(z); hw = max(abs(p.x) for p, b in zip(VP, VB) if abs(p.z - z) < 0.03 and not isin(b, ARM + HAND))
wrap("belt", tt, at(z - 0.026), at(z + 0.026), FWD, 180, 0.034, 0.010, WEB, rows=3, cols=64, soften=10)
for x, w, h in ((-0.125, 0.075, 0.12), (-0.04, 0.07, 0.10), (0.045, 0.07, 0.10), (0.13, 0.08, 0.14)):
    y = front(z, x) - 0.055
    box("pouch", (w, 0.045, h), (x, y, z - 0.035), WEB, bevel=0.010); box("flap", (w + 0.006, 0.05, 0.035), (x, y - 0.002, z + h / 2 - 0.045), WEB, bevel=0.008)
    box("clip", (0.018, 0.008, 0.022), (x, y - 0.029, z + h / 2 - 0.066), STEEL, bevel=0.002)
zc = chest.z + 0.03; yb = back(zc) + 0.085
box("pack", (0.27, 0.12, 0.34), (0, yb, zc), RUBBER, bevel=0.022); box("pack_plate", (0.21, 0.03, 0.25), (0, yb + 0.068, zc + 0.01), PLATE, bevel=0.012, taper=0.85)
box("pack_mark", (0.05, 0.004, 0.17), (-0.055, yb + 0.0855, zc + 0.01), MARK, bevel=0.001)
for x in (-0.165, 0.165):
    rod("tank", (x, yb, zc - 0.17), (x, yb, zc + 0.12), 0.036, 0.036, STEEL, 0.012); rod("valve", (x, yb, zc + 0.12), (x, yb, zc + 0.155), 0.014, 0.014, MARK)
for i in range(4): box("lamp", (0.012, 0.006, 0.012), (0.06, yb + 0.0855, zc - 0.05 + i * 0.03), AMBER, bevel=0.002)
box("radio", (0.06, 0.035, 0.10), (L * 0.125, front(zc - 0.09, L * 0.12) - 0.065, zc - 0.10), RUBBER, bevel=0.008)
box("radio_led", (0.010, 0.004, 0.010), (L * 0.135, front(zc - 0.09, L * 0.12) - 0.0845, zc - 0.065), AMBER, bevel=0.001)

# ---------- organic-side shoulder ----------
R = "_r"; sh = J["upperarm" + R]; el = J["lowerarm" + R]; wr = J["hand" + R]
ax = (el - sh).normalized()
ta = T["armr"]; O = Vector((0, 0, 1))
for i, (t0, t1, hf, pu) in enumerate(((-0.055, 0.075, 82, 0.050), (0.055, 0.125, 74, 0.040), (0.108, 0.170, 64, 0.031))): # three overlapping lames
    wrap("lame", ta, sh + ax * t0, sh + ax * t1, O + FWD * 0.15, hf, pu, 0.013, PLATE, rows=8, shape=chamfer(0.70, 0.82, 0.3), bulge=0.010, soften=14)
wrap("lame_edge", ta, sh + ax * 0.062, sh + ax * 0.078, O + FWD * 0.15, 72, 0.066, 0.006, BONE, rows=2, bevel=0.002, soften=14)
fa = (wr - el).normalized(); fl = (wr - el).length
wrap("cuff", ta, el + fa * fl * 0.72, el + fa * fl * 0.98, O, 180, 0.012, 0.008, RUBBER, rows=5)
wrap("bracer", ta, el + fa * fl * 0.16, el + fa * fl * 0.80, O + FWD * 0.3, 84, 0.030, 0.012, PLATE, shape=chamfer(0.7, 0.8), soften=10)
wrap("elbowpad", ta, el - ax * 0.055, el + ax * 0.055, Vector((0, 1, 0.1)), 66, 0.030, 0.014, STEEL, shape=chamfer(0.45, 0.45, 0.34), bulge=0.014, soften=10)
wrap("armstrap", ta, sh.lerp(el, 0.78), sh.lerp(el, 0.88), O, 180, 0.026, 0.005, WEB, rows=2, bevel=0.0015)

# ---------- mechanical arm: twin struts, exposed actuator, three-jaw wrist guard ----------
sh, el, wr = J["upperarm_l"], J["lowerarm_l"], J["hand_l"]
a1 = (el - sh).normalized(); a2 = (wr - el).normalized(); up = Vector((0, 0, 1)); fr = Vector((0, -1, 0))
rod("socket", sh - a1 * 0.045, sh + a1 * 0.03, 0.078, 0.066, STEEL, 0.010); rod("collar", sh - a1 * 0.005, sh + a1 * 0.012, 0.084, 0.084, RUBBER, 0.004)
rod("hinge_s", sh + fr * 0.075, sh - fr * 0.075, 0.040, 0.040, STEEL, 0.006)
for k in (-1, 1): rod("strut", sh + a1 * 0.03 + fr * 0.032 * k, el + fr * 0.032 * k, 0.017, 0.015, STEEL)
rod("piston", sh + a1 * 0.05 + up * 0.045, el - a1 * 0.09 + up * 0.040, 0.016, 0.016, RUBBER); rod("pistonrod", el - a1 * 0.11 + up * 0.040, el + up * 0.030, 0.008, 0.008, STEEL)
box("upper_guard", ((el - sh).length * 0.55, 0.105, 0.045), sh.lerp(el, 0.48) + up * 0.066, PLATE, rot=(0, -math.asin(a1.z) * L, 0), bevel=0.014)
rod("elbow", el + fr * 0.062, el - fr * 0.062, 0.044, 0.044, STEEL, 0.008); rod("elbow_cap", el + fr * 0.070, el - fr * 0.070, 0.024, 0.024, MARK, 0.004)
rod("fore_core", el + a2 * 0.02, wr - a2 * 0.02, 0.030, 0.024, RUBBER); rod("wristjoint", wr - a2 * 0.035, wr + a2 * 0.022, 0.031, 0.027, STEEL, 0.006)
for k in range(3):
    t = math.radians(30 + 120 * k); off = (up * math.cos(t) + fr * math.sin(t))
    rod("fore_rail", el + a2 * 0.045 + off * 0.040, wr - a2 * 0.03 + off * 0.034, 0.009, 0.008, STEEL)
for t in (0.22, 0.42, 0.62, 0.82): rod("rib", el.lerp(wr, t) - a2 * 0.006, el.lerp(wr, t) + a2 * 0.006, 0.050 - t * 0.008, 0.050 - t * 0.008, STEEL, 0.003)
box("fore_guard", ((wr - el).length * 0.66, 0.085, 0.030), el.lerp(wr, 0.52) + up * 0.058, PLATE, rot=(0, -math.asin(a2.z) * L, 0), bevel=0.012)
box("fore_led", (0.05, 0.010, 0.006), el.lerp(wr, 0.40) + up * 0.0745, AMBER, rot=(0, -math.asin(a2.z) * L, 0), bevel=0.001)
shell("mech_hand", lambda p, b: isin(b, HAND) and left(b), STEEL, 0.001, sub=0)
for f in ("index", "middle", "ring", "pinky", "thumb"):
    for n in (1, 2, 3):
        j = J.get(f"{f}_0{n}_l")
        if j: rod("knuckle", j + fr * 0.010, j - fr * 0.010, 0.0115, 0.0115, RUBBER, 0.002, 16)
cable("hose1", [sh - a1 * 0.06 + Vector((0, 0.10, 0.0)), sh + a1 * 0.03 + Vector((0, 0.085, 0.03)), sh.lerp(el, 0.6) + Vector((0, 0.062, 0.01)), el + Vector((0, 0.055, 0))], 0.008, RUBBER)
cable("hose2", [Vector((L * 0.10, yb, zc + 0.16)), sh + Vector((-L * 0.05, 0.10, 0.07)), sh + Vector((L * 0.03, 0.07, 0.03))], 0.010, RUBBER)

# ---------- helmet: closed ceramic shell, off-centre sight slit, side filter ----------
hv = [p for p, b in zip(VP, VB) if b == "Head"]
lo = Vector([min(p[i] for p in hv) for i in range(3)]); hi = Vector([max(p[i] for p in hv) for i in range(3)]); c = (lo + hi) / 2; h = (hi - lo) / 2
print("HEAD", lo, hi)
if False: shell("neck_seal", lambda p, b: b in ("neck_01", "Head") and p.z < lo.z + 0.07, RUBBER, 0.016, thick=0.004, relax=6)
def hull(name, prof, mat, thick=0.0, bevel=0.007, sub=False):
    """Loft of rounded sections: (z, half width, front y, back y, corner power)."""
    bm = bmesh.new(); rs = []; n = 40
    for z, w, y0, y1, e in prof:
        rs.append([bm.verts.new((c.x + math.copysign(abs(math.cos(u)) ** e, math.cos(u)) * w, c.y + (y0 + y1) / 2 + math.copysign(abs(math.sin(u)) ** e, math.sin(u)) * (y1 - y0) / 2, c.z + z)) for u in [i * math.tau / n for i in range(n)]])
    for A, B_ in zip(rs, rs[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B_[(i + 1) % n], B_[i]))
    bm.faces.new(rs[0]); bm.faces.new(rs[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return solid(name, bm, mat, Matrix.Identity(4), bevel)
W, D = h.x, h.y
prof = []
for i in range(25): # smooth bell with shallow pressed ribs
    t = i / 24; k = (1 - t ** 2.5) ** 0.5 if t < 1 else 0.0
    prof.append((-0.100 + 0.198 * t, max(0.012, W * 1.46 * k), -max(0.012, D * 1.20 * k), max(0.012, D * 1.40 * k), 0.84))
hull("bell", prof, PLATE, bevel=0)
def band(name, z, grow, hh, mat, e=0.84):
    t = (z + 0.100) / 0.198; k = (1 - max(0, t) ** 2.5) ** 0.5
    hull(name, [(z - hh, W * 1.46 * k + grow, -D * 1.20 * k - grow, D * 1.40 * k + grow, e), (z + hh, W * 1.46 * k + grow * 0.7, -D * 1.20 * k - grow * 0.7, D * 1.40 * k + grow * 0.7, e)], mat, bevel=0.003)
for z in (0.046, 0.064): band("rib", z, 0.004, 0.0045, PLATE)
band("rim", -0.090, 0.012, 0.012, BONE)
sc_ = c + Vector((L * W * 0.34, -D * 1.10, 0.000)) # sensor cluster sits off-centre, wrapped by a cast housing
rod("housing", sc_ + Vector((0, 0.045, 0)), sc_ + Vector((L * 0.006, -0.022, 0)), 0.060, 0.054, STEEL, 0.008, 48)
for i, (dx, dz, rr) in enumerate(((-0.016, 0.012, 0.0245), (0.024, 0.020, 0.0130), (0.012, -0.026, 0.0165))):
    q = sc_ + Vector((L * dx, -0.018, dz)); rod("lens_rim", q, q + FWD * 0.020, rr, rr * 0.90, RUBBER, 0.003, 36)
    rod("lens", q + FWD * 0.012, q + FWD * 0.0205, rr * 0.66, rr * 0.66, AMBER if i == 1 else GLASS, 0.0015, 36)
bx = c + Vector((-L * W * 0.62, -D * 1.02, -0.040)) # breather on the opposite cheek
rod("breather", bx + Vector((L * 0.012, 0.03, 0)), bx + Vector((-L * 0.018, -0.030, -0.006)), 0.034, 0.031, RUBBER, 0.006, 36)
for i in range(3): rod("breather_ring", bx + Vector((-L * (0.004 + i * 0.006), -0.004 - i * 0.010, -0.002 * i)), bx + Vector((-L * (0.006 + i * 0.006), -0.008 - i * 0.010, -0.002 * i)), 0.037, 0.037, STEEL, 0.001, 36)
cable("breather_hose", [bx + Vector((-L * 0.018, -0.028, -0.010)), bx + Vector((-L * 0.060, -0.030, -0.075)), Vector((-L * 0.150, 0.00, neck.z + 0.01)), Vector((-L * 0.125, back(chest.z + 0.08) + 0.05, chest.z + 0.14))], 0.0150, RUBBER)
box("lamp_block", (0.030, 0.060, 0.036), c + Vector((-L * W * 1.26, -D * 0.10, 0.030)), RUBBER, bevel=0.007); box("work_lamp", (0.020, 0.006, 0.022), c + Vector((-L * W * 1.26, -D * 0.10 - 0.031, 0.030)), GLASS, bevel=0.003)
# pressure collar: a bolted ring the bell sits into
def collar(name, z, rx, ry, hh, mat, bev):
    bm = bmesh.new(); rr_ = []; n = 72
    for zz, g in ((z - hh, 0.0), (z + hh, 0.0), (z + hh, -0.030), (z - hh, -0.030)):
        rr_.append([bm.verts.new((math.cos(u) * (rx + g), c.y + 0.010 + math.sin(u) * (ry + g), zz + math.sin(u) * 0.016)) for u in [i * math.tau / n for i in range(n)]])
    for A, B_ in zip(rr_, rr_[1:] + rr_[:1]):
        for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B_[(i + 1) % n], B_[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); solid(name, bm, mat, Matrix.Identity(4), bev)
zc_ = c.z - 0.112
collar("collar_low", zc_ - 0.022, 0.172, 0.158, 0.016, STEEL, 0.006); collar("collar_top", zc_ + 0.004, 0.158, 0.146, 0.012, PLATE, 0.005)
for i in range(14):
    u = i * math.tau / 14 + 0.2; q = Vector((math.cos(u) * 0.160, c.y + 0.010 + math.sin(u) * 0.147, zc_ - 0.008 + math.sin(u) * 0.016)); rod("bolt", q, q + UP * 0.007, 0.0065, 0.0060, STEEL, 0.001, 6)
bm = bmesh.new(); rs = []; n = 72 # cowl: heavy folded collar, open and lower at the front
for t, r0, z0 in ((0.0, 0.232, -0.100), (0.16, 0.222, -0.066), (0.32, 0.205, -0.036), (0.48, 0.188, -0.012), (0.64, 0.176, 0.004), (0.80, 0.166, 0.004), (1.0, 0.150, -0.016)):
    row = []
    for i in range(n):
        u = i * math.tau / n; fr_ = max(0, -math.sin(u)); fold = 0.007 * math.sin(u * 7 + t * 9) + 0.005 * math.sin(u * 13 - t * 14)
        row.append(bm.verts.new((math.cos(u) * (r0 * (1.10 if t < 0.3 else 1.0) + fold), neck.y - 0.012 + math.sin(u) * (r0 * 0.86 + fold) - fr_ * 0.018, neck.z + 0.020 + z0 - fr_ * 0.036 + 0.6 * fold)))
    rs.append(row)
for A, B_ in zip(rs, rs[1:]):
    for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B_[(i + 1) % n], B_[i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); o = solid("cowl", bm, COWL, Matrix.Identity(4), 0); mod(o, "SOLIDIFY", thickness=0.008); mod(o, "SUBSURF", levels=2, render_levels=2)

# ---------- pose: arms lowered by turning everything past each shoulder ----------
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get(); tris = 0
def drop(p, bone_s, s):
    piv = J["upperarm" + bone_s]; d = (p.x - piv.x) * s
    if d < -0.06: return p
    k = min(1, (d + 0.06) / 0.11); k = k * k * (3 - 2 * k)
    q = Matrix.Rotation(s * math.radians(70) * k, 4, "Y") @ (p - piv); return piv + q
final = []
for o in parts:
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(o.matrix_world)
    for v in me.vertices:
        p = v.co.copy()
        if p.z > hip.z + 0.25 and "helmet" not in o.name:
            p = drop(p, "_l", L) if p.x * L > 0 else drop(p, "_r", -L)
        v.co = p
    n = bpy.data.objects.new("F_" + o.name, me); sc.collection.objects.link(n); final.append(n); tris += sum(len(p.vertices) - 2 for p in me.polygons)
for o in list(bpy.data.objects):
    if o not in final: bpy.data.objects.remove(o)
print("TRIS", tris, "PARTS", len(final))

for o in final:
    me = o.data; bm = bmesh.new(); bm.from_mesh(me); vals = []
    for v in bm.verts:
        a = [e.calc_face_angle_signed(0.0) for e in v.link_edges if len(e.link_faces) == 2]; vals.append(min(1, max(0, max(a) if a else 0) * 1.6))
    bm.free(); ca = me.color_attributes.new("Wear", "FLOAT_COLOR", "POINT")
    for i, q in enumerate(vals): ca.data[i].color = (q, q, q, 1)
    n = len(me.polygons)
    if n > 1500: o.modifiers.new("d", "DECIMATE").ratio = max(0.30, 1500 / n)
bpy.ops.object.select_all(action="DESELECT")
for o in final: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=ROOT + "/assets/characters/breacher.glb", use_selection=True, export_apply=True, export_vertex_color="ACTIVE", export_materials="EXPORT", export_image_format="NONE", export_animations=False)
# ---------- studio ----------
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; nt = w.node_tree
bg = next(n for n in nt.nodes if n.type == "BACKGROUND"); env = nt.nodes.new("ShaderNodeTexEnvironment"); env.image = bpy.data.images.load(ROOT + "/assets/hdri/cloudy_vondelpark.hdr")
nt.links.new(env.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.55
bpy.ops.mesh.primitive_plane_add(size=30); fl = bpy.context.object; fl.data.materials.append(material("floor", (0.07, 0.07, 0.075), 0.35))
bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 7, 0), rotation=(math.pi / 2, 0, 0)); bpy.context.object.data.materials.append(material("wall", (0.05, 0.055, 0.06), 0.9))
def area(at, size, power, col, aim=(0, 0, 1.1)):
    l = bpy.data.lights.new("a", "AREA"); l.size = size; l.energy = power; l.color = col; o = bpy.data.objects.new("a", l); sc.collection.objects.link(o)
    o.location = at; o.rotation_euler = (Vector(aim) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
area((-2.2, -2.6, 2.8), 1.2, 260, (1.0, 0.90, 0.78)); area((1.8, -3.0, 1.6), 1.6, 90, (0.80, 0.88, 1.0)); area((2.4, 2.2, 2.4), 0.8, 260, (0.55, 0.75, 1.0)); area((-2.4, 2.4, 1.6), 0.6, 110, (1.0, 0.55, 0.28))
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "METAL"; pr.get_devices()
for d in pr.devices: d.use = True
sc.cycles.device = "GPU"; sc.cycles.samples = 96; sc.cycles.use_denoising = True
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
for name, at, aim, lens, res in (("front", (-1.5, -4.3, 1.35), (0, 0, 0.95), 62, (900, 1200)), ("back", (1.7, 4.2, 1.5), (0, 0, 0.95), 62, (900, 1200)), ("bust", (-0.75, -1.75, 1.72), (0, 0, 1.52), 62, (1200, 900))):
    cam.location = at; cam.rotation_euler = (Vector(aim) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = lens
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.filepath = f"{OUT}/breacher_{name}.png"; bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=ROOT + "/art/blender/breacher.blend")
print("DONE")
