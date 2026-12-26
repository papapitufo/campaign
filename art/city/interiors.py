# Twenty-four rooms seen through a window, for the facades of Meridian: sixteen shops (the last eight are spoof brands), then eight offices and flats.
# Every room is a box whose opening fills the frame, seen from as far away as the room is deep (so the back wall fills the middle half).
# The facade shader turns each picture back into a box and looks around inside it.
# Townsfolk come from tests/folk.tscn (ply=<dir>). Run: Blender --background --factory-startup --python art/city/interiors.py -- <out dir>/x.png [cell pixels] [rooms, e.g. 3,4 or all] <folk dir>
# Then: ffmpeg -i <out dir>/room_%02d.png -vf "scale=512:512:flags=lanczos,tile=4x6" -frames:v 1 assets/city/rooms.png
import bpy, math, sys, os, random
from mathutils import Vector as V
A = sys.argv[sys.argv.index("--") + 1:]; OUT = A[0]; PX = int(A[1]) if len(A) > 1 else 512
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
W, H, D = 4.0, 3.6, 4.0 # room: x -2..2, z 0..3.6, y 0 (glass) to 4 (back)
mats = {}
def mat(c, rough=0.6, metal=0.0, glow=0.0):
    k = (tuple(c), rough, metal, glow)
    if k not in mats:
        m = bpy.data.materials.new("m"); m.use_nodes = True; p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*c, 1); p.inputs["Roughness"].default_value = rough; p.inputs["Metallic"].default_value = metal
        if glow: p.inputs["Emission Color"].default_value = (*c, 1); p.inputs["Emission Strength"].default_value = glow
        mats[k] = m
    return mats[k]
def tex(id, scale, tint=1.0, plane="z"):
    k = (id, scale, tint, plane)
    if k in mats: return mats[k]
    m = bpy.data.materials.new("t"); m.use_nodes = True; nt = m.node_tree; p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale,) * 3
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.abspath(f"assets/textures/{id}/diffuse.jpg"), check_existing=True); t.projection = "BOX"; h = nt.nodes.new("ShaderNodeHueSaturation"); h.inputs["Value"].default_value = tint
    nt.links.new(co.outputs["Object"], mp.inputs[0]); nt.links.new(mp.outputs[0], t.inputs[0]); nt.links.new(t.outputs[0], h.inputs["Color"]); nt.links.new(h.outputs[0], p.inputs["Base Color"]); p.inputs["Roughness"].default_value = 0.45; mats[k] = m; return m
objs = []
def box(at, size, m, turn=0.0, bevel=0.01):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=(0, 0, turn)); o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel and min(size) > 0.03: b = o.modifiers.new("b", "BEVEL"); b.width = min(bevel, min(size) * 0.3); b.segments = 2
    o.data.materials.append(m if hasattr(m, "node_tree") else mat(m)); objs.append(o); return o
def cyl(at, r, h, m, r2=None, n=24, tip=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2, depth=h, location=at, rotation=tip); o = bpy.context.object; bpy.ops.object.shade_smooth_by_angle(angle=0.7); o.data.materials.append(m if hasattr(m, "node_tree") else mat(m)); objs.append(o); return o
def ball(at, r, m, sq=1.0): bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=at, segments=20, ring_count=12); o = bpy.context.object; o.scale.z = sq; bpy.ops.object.shade_smooth(); o.data.materials.append(m if hasattr(m, "node_tree") else mat(m)); objs.append(o); return o
def lamp(at, size, power, c=(1, 0.86, 0.68)):
    l = bpy.data.lights.new("l", "AREA"); l.size = size; l.energy = power; l.color = c; o = bpy.data.objects.new("l", l); o.location = at; sc.collection.objects.link(o); objs.append(o)
WOOD = (0.26, 0.14, 0.07); DARK = (0.035, 0.03, 0.028); WHITE = (0.72, 0.70, 0.66); BRASS = mat((0.75, 0.52, 0.22), 0.25, 1.0); STEEL = mat((0.6, 0.61, 0.62), 0.3, 1.0); GREEN = (0.08, 0.22, 0.06)
def shell_(floor, wall, back=None, ceiling=(0.62, 0.60, 0.56)):
    box((0, D / 2, -0.05), (W + 0.4, D, 0.1), floor, bevel=0); box((0, D / 2, H + 0.05), (W + 0.4, D, 0.1), ceiling, bevel=0); box((0, D + 0.05, H / 2), (W + 0.4, 0.1, H), back or wall, bevel=0)
    for s in (-1, 1): box((s * (W / 2 + 0.05), D / 2, H / 2), (0.1, D, H), wall, bevel=0)
    box((0, D - 0.02, 0.07), (W, 0.03, 0.14), WHITE, bevel=0)
def pendant(x, y, z, c, glow=(1, 0.80, 0.5)): cyl((x, y, (z + H) / 2 + 0.1), 0.008, H - z, DARK, n=6); cyl((x, y, z + 0.10), 0.20, 0.20, c, 0.05); ball((x, y, z), 0.075, mat(glow, 0.5, 0, 14)); lamp((x, y, z - 0.10), 0.2, 26)
def shelf(x, y, w, z0, z1, n, wood, fill, facing="y", depth=0.34, seed=0): # against the back (facing y) or a side wall (facing x)
    r = random.Random(seed)
    def put(a, b, z, sa, sb, sz, m): return box((x + a, y + b, z), (sa, sb, sz), m) if facing == "y" else box((x + b, y + a, z), (sb, sa, sz), m)
    for i in range(n + 1): put(0, 0, lerp(z0, z1, i / n), w, depth, 0.035, wood)
    for s in (-0.5, 0, 0.5): put(s * (w - 0.03), 0, (z0 + z1) / 2, 0.035, depth, z1 - z0, wood)
    gap = (z1 - z0) / n
    for i in range(n):
        a = -w / 2 + 0.06
        while a < w / 2 - 0.08:
            q = fill(r); sw, sh, c, kind = q; sh = min(sh, gap - 0.06)
            if a + sw > w / 2 - 0.05: break
            z = lerp(z0, z1, i / n) + 0.02
            if kind == "b": put(a + sw / 2, -0.02, z + sh / 2, sw * 0.93, depth * 0.72, sh, c)
            else:
                p = (x + a + sw / 2, y - 0.03, z + sh / 2) if facing == "y" else (x, y + a + sw / 2, z + sh / 2)
                cyl(p, sw * 0.42, sh, c, sw * (0.42 if kind == "c" else 0.16), 14)
            a += sw + (r.random() * 0.05 if kind == "b" else 0.025)
def lerp(a, b, t): return a + (b - a) * t
def hue(r, s=0.6, v=0.4): import colorsys; return colorsys.hsv_to_rgb(r.random(), s * (0.5 + r.random() * 0.5), v * (0.5 + r.random() * 0.7))
books = lambda r: (0.035 + r.random() * 0.03, 0.22 + r.random() * 0.10, hue(r, 0.7, 0.32), "b")
jars = lambda r: (0.13, 0.17 + r.random() * 0.08, hue(r, 0.5, 0.5), "c")
bottles = lambda r: (0.10, 0.30, r.choice([(0.03, 0.12, 0.05), (0.10, 0.04, 0.02), (0.30, 0.22, 0.08), (0.25, 0.30, 0.28)]), "t")
boxes = lambda r: (0.16 + r.random() * 0.14, 0.16 + r.random() * 0.10, hue(r, 0.6, 0.6), "b")
loaves = lambda r: (0.24, 0.11 + r.random() * 0.05, r.choice([(0.42, 0.21, 0.07), (0.52, 0.30, 0.12), (0.30, 0.14, 0.05)]), "b")
def plant(x, y, h=1.2, seed=1):
    r = random.Random(seed); cyl((x, y, 0.2), 0.16, 0.4, (0.45, 0.42, 0.38), 0.20)
    for i in range(26): a = r.random() * 6.28; q = r.random(); o = box((x + math.cos(a) * 0.24 * q, y + math.sin(a) * 0.24 * q, 0.5 + r.random() * (h - 0.4)), (0.13, 0.03, 0.26), (0.05 + r.random() * 0.05, 0.20 + r.random() * 0.12, 0.04), a, 0); o.rotation_euler.x = r.random() - 0.5
FOLK = A[3] if len(A) > 3 else ""; folk = {}; turnstile = [0]
WHO = {"clerk": (0, 1), "cook": (2,), "waiter": (3,), "porter": (4,), "sit": (5,), "office": (6,), "shopper": (7, 8, 9, 10, 11)}
def robot(x, y, c=None, seat=False, turn=0.0, who=None): # everyone here is a robot
    kinds = WHO["sit" if seat else (who or "shopper")]; k = kinds[turnstile[0] % len(kinds)]; turnstile[0] += 1
    if k not in folk:
        bpy.ops.wm.ply_import(filepath=f"{FOLK}/folk_{k:02d}.ply"); me = bpy.context.object.data; bpy.data.objects.remove(bpy.context.object); m = bpy.data.materials.new("folk"); m.use_nodes = True; nt = m.node_tree
        at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = me.color_attributes[0].name; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); nt.links.new(at.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 0.42; me.materials.clear(); me.materials.append(m); me.use_fake_user = True; folk[k] = me
    o = bpy.data.objects.new("folk", folk[k]); o.location = (x, y, 0); o.rotation_euler = (0, 0, turn + 0.25); sc.collection.objects.link(o); objs.append(o)
def frame(x, z, w, h, c, wall="b", y=None): 
    if wall == "b": box((x, D - 0.03, z), (w + 0.08, 0.04, h + 0.08), DARK); box((x, D - 0.055, z), (w, 0.02, h), c, bevel=0)
    else: s = 1 if wall == "r" else -1; box((s * (W / 2 - 0.03), y, z), (0.04, w + 0.08, h + 0.08), DARK); box((s * (W / 2 - 0.055), y, z), (0.02, w, h), c, bevel=0)
def table(x, y, r=0.35, h=0.74, m=WOOD): cyl((x, y, h), r, 0.04, m); cyl((x, y, h / 2), 0.035, h, DARK); cyl((x, y, 0.02), r * 0.6, 0.03, DARK)
def chair(x, y, c=WOOD, turn=0): box((x, y, 0.45), (0.40, 0.40, 0.05), c, turn); box((x - math.sin(turn) * 0.19, y + math.cos(turn) * 0.19, 0.72), (0.40, 0.04, 0.5), c, turn); [cyl((x + a * 0.16, y + b * 0.16, 0.22), 0.016, 0.44, DARK, n=6) for a in (-1, 1) for b in (-1, 1)]
def desk(x, y, turn=0, w=1.4):
    box((x, y, 0.73), (w, 0.7, 0.04), (0.45, 0.36, 0.25)); [box((x + s * (w / 2 - 0.03), y, 0.36), (0.04, 0.62, 0.72), DARK) for s in (-1, 1)]; box((x, y + 0.12, 1.08), (0.62, 0.03, 0.36), DARK); box((x, y + 0.10, 1.08), (0.58, 0.012, 0.32), mat((0.35, 0.55, 0.75), 0.4, 0, 1.6), bevel=0); box((x, y + 0.14, 0.82), (0.05, 0.04, 0.2), DARK); box((x, y - 0.15, 0.76), (0.42, 0.14, 0.02), DARK); box((x + 0.5, y - 0.05, 0.80), (0.2, 0.28, 0.08), WHITE)
def cove(p=34): [box((0, y, H - 0.02), (W * 0.8, 0.14, 0.03), mat((1, 0.95, 0.86), 0.5, 0, 9), bevel=0) for y in (1.0, 2.6)]; lamp((0, 1.0, H - 0.1), 1.6, p, (1, 0.93, 0.82)); lamp((0, 2.6, H - 0.1), 1.6, p, (1, 0.93, 0.82))

def bookshop():
    shell_(tex("wood_floor", 0.5) if os.path.exists("assets/textures/wood_floor") else (0.24, 0.13, 0.07), (0.10, 0.17, 0.14)); shelf(0, D - 0.2, 3.9, 0.1, 3.0, 7, WOOD, books, seed=1); shelf(-W / 2 + 0.2, 1.9, 3.2, 0.1, 3.0, 7, WOOD, books, "x", seed=2); shelf(W / 2 - 0.2, 2.2, 2.6, 0.1, 3.0, 7, WOOD, books, "x", seed=3)
    box((0.2, 1.3, 0.45), (1.5, 0.8, 0.9), WOOD); r = random.Random(4); [box((-0.4 + i * 0.24, 1.15 + (i % 2) * 0.28, 0.95 + 0.02 * (i % 3)), (0.18, 0.24, 0.05 + 0.04 * (i % 3)), hue(r, 0.7, 0.45), r.random() * 0.4) for i in range(6)]; [pendant(x, 1.7, 2.6, (0.05, 0.12, 0.09)) for x in (-1.0, 0.2, 1.4)]; robot(1.0, 2.9, turn=2.0, who="clerk")
def bakery():
    shell_(tex("granite_tile", 0.5, 1.6), WHITE, tex("long", 1) if False else (0.55, 0.62, 0.58)); shelf(0, D - 0.2, 3.4, 1.0, 2.9, 4, WOOD, loaves, seed=5); box((0, 2.35, 0.5), (3.2, 0.6, 1.0), (0.62, 0.55, 0.44)); box((0, 2.35, 1.02), (3.3, 0.7, 0.05), tex("marble_01", 0.7)); box((-0.5, 2.2, 1.24), (1.9, 0.44, 0.02), STEEL)
    r = random.Random(6); [ball((-1.35 + i * 0.19, 2.2, 1.10 + 0.0), 0.075, (0.50, 0.27, 0.09), 0.7) for i in range(10)]; [ball((-1.35 + i * 0.19, 2.2, 1.31), 0.07, r.choice([(0.55, 0.28, 0.12), (0.62, 0.20, 0.22), (0.26, 0.12, 0.06)]), 0.7) for i in range(10)]; box((1.1, 2.3, 1.22), (0.35, 0.3, 0.32), STEEL); robot(0.5, 2.95, who="cook"); [pendant(x, 1.9, 2.45, BRASS) for x in (-1.1, 0, 1.1)]; table(-1.2, 0.9); chair(-1.2, 1.45); table(1.2, 0.8); chair(1.25, 1.35)
def clothes():
    shell_((0.32, 0.24, 0.17), (0.60, 0.56, 0.52), (0.16, 0.16, 0.18)); r = random.Random(7)
    for s in (-1, 1):
        for z in (1.15, 2.35):
            o = cyl((s * 1.7, 2.2, z), 0.015, 2.8, STEEL, n=8, tip=(math.pi / 2, 0, 0)); [box((s * 1.7, 0.95 + i * 0.13, z - 0.42), (0.42, 0.05, 0.75), hue(r, 0.45, 0.42), 0, 0.02) for i in range(19)]
    for x in (-0.62, 0.62): cyl((x, 1.0, 0.04), 0.34, 0.06, STEEL); robot(x, 1.0)
    box((0, 3.3, 0.5), (1.6, 0.5, 1.0), (0.12, 0.10, 0.09)); frame(0, 2.3, 1.7, 1.0, (0.55, 0.35, 0.20)); cove(44)
def cafe():
    shell_(tex("granite_tile", 0.6, 1.2), tex("brick_wall_006", 0.45, 0.8)); box((0.6, 3.1, 0.55), (2.7, 0.6, 1.1), (0.06, 0.16, 0.15)); box((0.6, 3.1, 1.12), (2.8, 0.7, 0.05), WOOD); box((0.2, 3.15, 1.38), (0.8, 0.45, 0.46), STEEL); [cyl((0.0 + i * 0.2, 2.98, 1.65), 0.05, 0.1, WHITE) for i in range(4)]; shelf(0.6, D - 0.18, 2.6, 1.7, 2.8, 2, WOOD, jars, seed=8); robot(1.3, 3.55, who="waiter")
    for x, y in ((-1.25, 0.9), (0.15, 1.0), (1.35, 0.8), (-1.2, 2.3)): table(x, y, 0.32); chair(x, y + 0.5); cyl((x + 0.08, y - 0.05, 0.80), 0.045, 0.09, WHITE)
    robot(-1.25, 1.45, (0.18, 0.30, 0.33), True); [pendant(x, 1.4, 2.35, (0.03, 0.03, 0.03)) for x in (-1.2, 0.1, 1.35)]; plant(-1.65, 3.4, 1.7, 3); frame(1.4, 2.1, 0.0001 + 0.7, 0.9, (0.02, 0.02, 0.02), "r", 1.8)
def grocer():
    shell_((0.42, 0.41, 0.38), WHITE); shelf(0, D - 0.2, 3.9, 0.2, 2.8, 6, WHITE, boxes, seed=9); shelf(-W / 2 + 0.2, 2.3, 2.8, 0.2, 2.6, 5, WHITE, jars, "x", seed=10); shelf(W / 2 - 0.2, 2.3, 2.8, 0.2, 2.6, 5, WHITE, bottles, "x", seed=11); r = random.Random(12)
    for i, c in enumerate(((0.65, 0.10, 0.05), (0.70, 0.35, 0.03), (0.22, 0.42, 0.06), (0.62, 0.52, 0.06), (0.30, 0.06, 0.18))):
        x = -1.5 + i * 0.75; o = box((x, 0.75, 0.62), (0.68, 0.75, 0.28), WOOD); o.rotation_euler.x = 0.35; [ball((x - 0.24 + 0.12 * (j % 5), 0.50 + 0.13 * (j // 5), 0.72 + 0.047 * (j // 5) + 0.02 * r.random()), 0.066, c) for j in range(25)]; box((x, 0.8, 0.25), (0.62, 0.6, 0.5), (0.15, 0.09, 0.05))
    cove(48); robot(0.7, 2.2, (0.42, 0.43, 0.40), turn=-0.6)
def gallery():
    shell_((0.36, 0.34, 0.31), (0.75, 0.74, 0.72), None, (0.75, 0.74, 0.72)); frame(0, 1.75, 2.2, 1.5, (0.62, 0.22, 0.05)); box((-0.4, D - 0.07, 1.6), (0.9, 0.01, 0.9), (0.05, 0.13, 0.30), 0, 0); box((0.5, D - 0.075, 2.0), (0.7, 0.01, 0.5), (0.75, 0.62, 0.15), 0, 0); [frame(0, 1.7, 0.9, 1.2, c, w, y) for w, y, c in (("l", 1.2, (0.10, 0.28, 0.22)), ("l", 2.8, (0.55, 0.45, 0.30)), ("r", 1.3, (0.45, 0.07, 0.10)), ("r", 2.8, (0.08, 0.09, 0.12)))]
    box((0.1, 1.6, 0.5), (0.5, 0.5, 1.0), WHITE); ball((0.1, 1.6, 1.25), 0.24, BRASS); cyl((0.1, 1.6, 1.58), 0.10, 0.3, BRASS, 0.02); robot(-1.1, 2.6, (0.16, 0.17, 0.19), turn=2.8); [(cyl((x, 2.6, H - 0.12), 0.05, 0.16, DARK), lamp((x, 2.6, H - 0.25), 0.15, 34, (1, 0.95, 0.88))) for x in (-1.2, 0, 1.2)]; lamp((0, 1.2, H - 0.1), 1.5, 40, (1, 0.96, 0.9))
def barber():
    shell_(tex("marble_01", 0.8, 0.9), (0.08, 0.22, 0.24)); [(box((W / 2 - 0.03, y, 1.6), (0.03, 0.8, 1.1), mat((0.8, 0.85, 0.85), 0.03, 1)), box((W / 2 - 0.2, y, 0.9), (0.4, 1.0, 0.06), WOOD), box((0.75, y, 0.55), (0.6, 0.6, 0.16), (0.42, 0.05, 0.04), 0, 0.05), box((0.42, y, 0.95), (0.14, 0.56, 0.7), (0.42, 0.05, 0.04), 0, 0.05), cyl((0.75, y, 0.25), 0.07, 0.5, STEEL), cyl((0.75, y, 0.03), 0.28, 0.05, STEEL)) for y in (0.9, 2.1, 3.3)]
    robot(0.55, 2.1, (0.42, 0.43, 0.40), True); robot(-0.1, 2.6, (0.55, 0.53, 0.47), turn=1.4); shelf(0.0, D - 0.18, 2.4, 1.4, 2.6, 3, WOOD, bottles, seed=13); box((-1.6, 2.0, 0.42), (0.5, 2.2, 0.14), (0.10, 0.06, 0.04), 0, 0.04); [frame(0, 1.8, 0.6, 0.8, c, "l", y) for y, c in ((1.2, (0.6, 0.5, 0.35)), (2.1, (0.3, 0.12, 0.1)), (3.0, (0.12, 0.25, 0.3)))]; [pendant(x, 1.8, 2.7, BRASS) for x in (-0.9, 0.8)]
def parts():
    shell_((0.10, 0.10, 0.11), (0.09, 0.10, 0.12), None, (0.05, 0.05, 0.06)); r = random.Random(14)
    for i in range(5):
        for j in range(3): x, z = -1.5 + i * 0.75, 0.75 + j * 0.85; box((x, D - 0.12, z), (0.66, 0.2, 0.74), (0.025, 0.027, 0.03)); box((x, D - 0.22, z - 0.34), (0.6, 0.02, 0.02), mat((0.3, 0.8, 1.0), 0.4, 0, 8)); (ball if (i + j) % 2 else lambda a, b, c: cyl(a, b, 0.4, c, b * 0.6))((x, D - 0.32, z), 0.15, r.choice([STEEL, BRASS, mat((0.5, 0.1, 0.05), 0.3), mat((0.5, 0.5, 0.46), 0.4)]))
    [box((s * 1.4, 1.5, 0.5), (0.8, 1.6, 1.0), (0.03, 0.032, 0.036)) for s in (-1, 1)]; [box((s * 1.4, 1.5, 1.01), (0.7, 1.5, 0.02), mat((0.65, 0.85, 1.0), 0.4, 0, 2.5)) for s in (-1, 1)]; robot(0.0, 2.7, who="clerk"); [lamp((x, 1.8, H - 0.1), 0.8, 30, (0.75, 0.88, 1.0)) for x in (-1, 1)]; [box((x, 1.8, H - 0.03), (0.05, 3.0, 0.03), mat((0.7, 0.85, 1.0), 0.4, 0, 12)) for x in (-1, 1)]
def office(seed, wall, tone):
    r = random.Random(seed); shell_((0.17, 0.18, 0.20), wall, tone); desk(-0.95, 1.4); desk(0.95, 1.4); desk(-0.95, 3.0); desk(0.95, 3.0); [robot(x, 0.95, c, True) for x, c in (((-0.95), (0.42, 0.43, 0.40)),) if seed % 2]; [chair(x, y, DARK, 3.14) for x in (-0.95, 0.95) for y in (0.75, 2.35)]; plant(1.75, 3.6, 1.6, seed); frame(-0.9, 2.2, 1.2, 0.8, hue(r, 0.5, 0.5)); cove(40)
def meeting(): shell_((0.13, 0.15, 0.19), (0.62, 0.61, 0.58), (0.30, 0.20, 0.12)); box((0, 2.0, 0.74), (1.3, 2.6, 0.06), WOOD, 0, 0.03); box((0, 2.0, 0.36), (0.4, 1.6, 0.7), DARK); [chair(s * 0.95, 1.0 + i * 0.7, DARK, -s * 1.57) for s in (-1, 1) for i in range(4)]; box((0, D - 0.06, 1.8), (1.8, 0.05, 1.05), DARK); box((0, D - 0.09, 1.8), (1.72, 0.01, 0.97), mat((0.20, 0.42, 0.62), 0.4, 0, 1.5), bevel=0); robot(-0.95, 1.7, (0.55, 0.53, 0.47), True, 1.5); robot(0.4, 3.4, who="office"); cove(36)
def lounge(wall, sofa, seed): shell_((0.28, 0.17, 0.09), wall); box((-0.2, 3.3, 0.30), (2.0, 0.8, 0.40), sofa, 0, 0.09); box((-0.2, 3.65, 0.62), (2.0, 0.22, 0.65), sofa, 0, 0.09); [box((-0.2 + s * 1.0, 3.3, 0.45), (0.22, 0.8, 0.5), sofa, 0, 0.08) for s in (-1, 1)]; box((-0.2, 2.2, 0.01), (2.4, 1.6, 0.02), hue(random.Random(seed), 0.6, 0.35)); box((-0.2, 2.2, 0.36), (1.0, 0.55, 0.05), WOOD); frame(-0.2, 2.1, 1.3, 0.9, hue(random.Random(seed + 1), 0.6, 0.5)); cyl((1.45, 3.4, 0.8), 0.015, 1.6, BRASS); cyl((1.45, 3.4, 1.65), 0.22, 0.3, mat((1, 0.78, 0.48), 0.6, 0, 3.0), 0.14); lamp((1.45, 3.3, 1.45), 0.3, 30, (1, 0.75, 0.45)); lamp((0, 1.6, H - 0.1), 1.0, 22, (1, 0.85, 0.65)); plant(-1.65, 2.9, 1.5, seed); shelf(W / 2 - 0.18, 1.7, 1.8, 0.2, 2.4, 5, WOOD, books, "x", seed=seed)
def kitchen(): shell_(tex("granite_tile", 0.6, 1.3), (0.66, 0.62, 0.52), (0.62, 0.66, 0.62)); box((0, 3.68, 0.45), (3.8, 0.6, 0.9), (0.09, 0.20, 0.20)); box((0, 3.66, 0.92), (3.9, 0.66, 0.05), tex("marble_01", 0.7)); [box((-1.4 + i * 0.95, 3.8, 2.2), (0.88, 0.36, 0.8), (0.09, 0.20, 0.20)) for i in range(4)]; box((1.5, 3.6, 1.05), (0.75, 0.7, 2.1), STEEL); [cyl((-0.9 + i * 0.22, 3.6, 1.05), 0.06, 0.2, c) for i, c in enumerate((WHITE, (0.4, 0.08, 0.05), (0.5, 0.35, 0.1)))]; table(-0.2, 1.7, 0.6); [chair(-0.2 + math.sin(a) * 0.8, 1.7 + math.cos(a) * 0.8, WOOD, -a) for a in (0, 2.1, 4.2)]; pendant(-0.2, 1.7, 2.2, (0.5, 0.12, 0.05)); lamp((0, 2.8, H - 0.1), 1.2, 26)
def study(): shell_((0.20, 0.11, 0.06), (0.14, 0.08, 0.06), (0.07, 0.13, 0.12)); shelf(-0.6, D - 0.2, 2.6, 0.1, 2.9, 7, WOOD, books, seed=21); box((0.4, 2.2, 0.74), (1.6, 0.8, 0.06), WOOD); box((0.4, 2.2, 0.36), (1.4, 0.6, 0.7), WOOD); chair(0.4, 2.9, (0.25, 0.05, 0.04)); cyl((0.9, 2.2, 0.98), 0.02, 0.4, BRASS); cyl((0.9, 2.2, 1.2), 0.17, 0.16, mat((0.15, 0.9, 0.45), 0.4, 0, 2.0), 0.09); lamp((0.9, 2.2, 1.05), 0.2, 18, (1, 0.8, 0.5)); lamp((0, 1.4, H - 0.1), 1.0, 26, (1, 0.78, 0.52)); robot(0.4, 2.9, None, True); frame(0, 1.9, 0.8, 1.0, (0.5, 0.36, 0.16), "r", 2.0)
def text(s, at, size, m, turn=0.0, wall=False):
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = size; c.align_x = "CENTER"; c.align_y = "CENTER"; c.extrude = 0.012; c.offset = 0.004 * size; c.materials.append(m if hasattr(m, "node_tree") else mat(m)); o = bpy.data.objects.new("t", c); o.location = at; o.rotation_euler = (math.pi / 2, 0, turn); sc.collection.objects.link(o); objs.append(o)
RED = (0.55, 0.03, 0.02); YELLOW = (0.80, 0.48, 0.02)
def shoe(x, y, z, c, turn=0.0, k=1.0):
    a, b = math.cos(turn), math.sin(turn); f = lambda u, v: (x + (u * a - v * b) * k, y + (u * b + v * a) * k)
    box((*f(0, 0), z + 0.02 * k), (0.30 * k, 0.11 * k, 0.04 * k), WHITE, turn, 0.015); box((*f(0.03, 0), z + 0.065 * k), (0.22 * k, 0.095 * k, 0.07 * k), c, turn, 0.03); box((*f(-0.085, 0), z + 0.12 * k), (0.11 * k, 0.09 * k, 0.10 * k), c, turn, 0.03); box((*f(0.0, -0.05), z + 0.07 * k), (0.14 * k, 0.012 * k, 0.018 * k), WHITE, turn, 0)
def sneakers():
    shell_((0.30, 0.28, 0.26), (0.10, 0.10, 0.11), RED, (0.08, 0.08, 0.09)); r = random.Random(31)
    for s in (-1, 1):
        for j in range(5): box((s * 1.86, 2.1, 0.55 + j * 0.5), (0.26, 3.2, 0.03), WHITE); [shoe(s * 1.84, 0.75 + i * 0.42, 0.565 + j * 0.5, hue(r, 0.9, 0.6), 1.57 * s) for i in range(7)]
    text("MIKEY", (0, D - 0.08, 2.35), 0.72, mat(WHITE, 0.4, 0, 2.2)); text("just roll it", (0, D - 0.08, 1.75), 0.26, mat(WHITE, 0.4, 0, 1.6)); cyl((0, 1.6, 0.3), 0.5, 0.6, (0.04, 0.04, 0.045)); shoe(0, 1.6, 0.60, RED, 0.5, 2.4); box((0, 3.2, 0.25), (1.8, 0.45, 0.5), (0.5, 0.36, 0.22), 0, 0.04); robot(0.95, 2.5, who="clerk"); robot(-0.9, 2.7, turn=1.2); [lamp((x, y, H - 0.2), 0.3, 40, (1, 0.96, 0.9)) for x in (-1, 1) for y in (1.0, 2.8)]; [box((x, 2, H - 0.05), (0.06, 3.2, 0.04), mat((1, 0.95, 0.9), 0.4, 0, 9)) for x in (-1, 1)]
def burgers():
    shell_(tex("granite_tile", 0.6, 1.5), YELLOW, RED); box((0, 3.0, 0.55), (3.9, 0.6, 1.1), RED); box((0, 3.0, 1.12), (3.95, 0.7, 0.05), WHITE)
    for i in range(4): x = -1.45 + i * 0.97; box((x, D - 0.1, 2.55), (0.90, 0.06, 0.62), mat((0.95, 0.80, 0.50), 0.5, 0, 0.9)); ball((x - 0.18, D - 0.17, 2.58), 0.14, (0.50, 0.24, 0.05), 0.55); cyl((x - 0.18, D - 0.17, 2.50), 0.15, 0.04, (0.16, 0.05, 0.02)); cyl((x - 0.18, D - 0.17, 2.53), 0.155, 0.02, (0.15, 0.4, 0.05)); box((x + 0.18, D - 0.16, 2.52), (0.13, 0.04, 0.22), RED); [box((x + 0.13 + k * 0.025, D - 0.15, 2.67), (0.014, 0.02, 0.12), YELLOW) for k in range(5)]
    [box((x, 2.95, 1.30), (0.34, 0.06, 0.28), DARK) for x in (-1.1, 0.1, 1.2)]; robot(-0.6, 3.5, who="cook"); robot(0.75, 3.5, who="waiter"); robot(0.4, 2.2, turn=3.0)
    for x in (-1.25, 1.2): table(x, 1.0, 0.36, m=RED); chair(x, 1.5, YELLOW); ball((x + 0.05, 0.95, 0.83), 0.085, (0.55, 0.28, 0.06), 0.7); box((x - 0.16, 1.0, 0.83), (0.09, 0.05, 0.12), RED)
    text("McDROID'S", (0, D - 0.12, 3.12), 0.40, mat(YELLOW, 0.4, 0, 2.2)); cove(42)
def acme():
    shell_((0.35, 0.28, 0.18), (0.45, 0.14, 0.07), (0.50, 0.42, 0.28)); r = random.Random(33); text("ACME", (0, D - 0.08, 2.85), 0.85, mat((0.9, 0.85, 0.7), 0.4, 0, 1.6))
    crate = lambda x, y, z, k=0.62, t=0.0: (box((x, y, z + k / 2), (k, k, k), (0.42, 0.27, 0.12), t), [box((x, y, z + k * q), (k + 0.03, k + 0.03, 0.06), (0.30, 0.18, 0.07), t) for q in (0.08, 0.92)], text("ACME", (x - math.sin(-t) * 0, y - k / 2 - 0.02, z + k * 0.5), k * 0.30, RED, t))
    for x, y, z in ((-1.55, 3.4, 0), (-0.85, 3.5, 0), (-1.2, 3.45, 0.64), (1.5, 3.4, 0), (1.5, 3.4, 0.64), (-1.6, 1.3, 0)): crate(x, y, z)
    for x, c in ((0.45, RED), (0.85, (0.05, 0.14, 0.34))): cyl((x, 1.7, 0.95), 0.15, 1.1, c); cyl((x, 1.7, 1.68), 0.15, 0.36, WHITE, 0.0); [box((x + math.cos(a) * 0.18, 1.7 + math.sin(a) * 0.18, 0.42), (0.16, 0.02, 0.3), YELLOW, a) for a in (0, 1.57, 3.14, 4.71)]
    box((-0.45, 1.5, 0.25), (0.7, 0.34, 0.16), DARK); box((-0.45, 1.5, 0.12), (0.4, 0.28, 0.24), DARK); box((-0.45, 1.5, 0.42), (0.9, 0.36, 0.18), (0.06, 0.06, 0.07), 0, 0.03) # an anvil, naturally
    [box((1.55, 1.2, 0.3 + i * 0.12), (0.5, 0.5, 0.1), hue(r, 0.8, 0.5), i * 0.2) for i in range(5)]; robot(0.1, 3.1, who="clerk"); robot(-0.2, 2.4, turn=2.6); [pendant(x, 2.0, 2.7, RED) for x in (-1.0, 0.9)]; lamp((0, 1.4, H - 0.1), 1.4, 46, (1, 0.88, 0.7))
def coffee():
    shell_(tex("granite_tile", 0.6, 1.1), (0.03, 0.13, 0.08), (0.24, 0.14, 0.08)); box((0.3, 3.1, 0.55), (3.2, 0.6, 1.1), (0.20, 0.11, 0.06)); box((0.3, 3.1, 1.12), (3.3, 0.7, 0.05), tex("marble_01", 0.7)); shelf(0.3, D - 0.18, 3.0, 1.5, 2.3, 2, WOOD, jars, seed=41); box((-0.4, 3.15, 1.38), (0.8, 0.45, 0.46), STEEL)
    cyl((0, D - 0.08, 2.92), 0.42, 0.05, mat((0.02, 0.28, 0.14), 0.4, 0, 0.9), tip=(math.pi / 2, 0, 0)); [box((math.sin(a) * 0.14, D - 0.13, 2.92 + math.cos(a) * 0.14), (0.09, 0.02, 0.30), mat(WHITE, 0.4, 0, 2.2), 0, 0) and setattr(objs[-1], "rotation_euler", (0, a, 0)) for a in (0, 1.257, 2.513, 3.77, 5.027)]
    robot(0.9, 3.55, who="waiter"); robot(-0.9, 2.3, turn=2.7)
    for x, y in ((-1.3, 0.9), (1.25, 0.85)): table(x, y, 0.32); box((x, y + 0.62, 0.35), (0.7, 0.6, 0.3), (0.10, 0.22, 0.14), 0, 0.08); box((x, y + 0.88, 0.62), (0.7, 0.16, 0.5), (0.10, 0.22, 0.14), 0, 0.07); cyl((x, y, 0.83), 0.045, 0.14, WHITE, 0.055)
    robot(1.25, 1.35, seat=True); [pendant(x, 1.8, 2.5, (0.02, 0.10, 0.06)) for x in (-1.2, 0.0, 1.2)]; plant(-1.7, 3.2, 1.5, 5)
def pear():
    shell_((0.55, 0.54, 0.52), (0.78, 0.78, 0.78), None, (0.80, 0.80, 0.80)); glow = mat((1, 1, 1), 0.4, 0, 3); ball((0, D - 0.1, 2.22), 0.30, glow, 0.95); ball((0, D - 0.1, 2.52), 0.18, glow, 1.2); box((0.05, D - 0.1, 2.80), (0.035, 0.03, 0.17), glow)
    for y in (1.3, 2.7):
        for x in (-1.05, 1.05): box((x, y, 0.82), (1.3, 0.62, 0.06), (0.42, 0.28, 0.16)); [box((x + s * 0.55, y, 0.4), (0.06, 0.5, 0.8), (0.42, 0.28, 0.16)) for s in (-1, 1)]; [(box((x - 0.4 + i * 0.4, y, 1.02), (0.26, 0.02, 0.18), DARK), box((x - 0.4 + i * 0.4, y - 0.012, 1.02), (0.235, 0.008, 0.155), mat(((0.3, 0.6, 1.0), (1.0, 0.5, 0.3), (0.5, 0.9, 0.5))[i], 0.4, 0, 2.2), bevel=0)) for i in range(3)]
    robot(0.0, 2.2, who="office"); robot(-1.0, 3.4, who="clerk"); robot(1.1, 3.4, turn=0.4); lamp((0, 1.2, H - 0.1), 2.0, 60, (0.95, 0.98, 1.0)); lamp((0, 2.9, H - 0.1), 2.0, 60, (0.95, 0.98, 1.0)); [box((0, y, H - 0.02), (3.4, 0.35, 0.02), mat((0.95, 0.98, 1), 0.4, 0, 5), bevel=0) for y in (1.0, 2.0, 3.0)]
def toys():
    shell_((0.55, 0.40, 0.12), (0.10, 0.32, 0.55), (0.60, 0.25, 0.45)); r = random.Random(45); blocks = lambda r: (0.18 + r.random() * 0.12, 0.18 + r.random() * 0.12, hue(r, 1.0, 0.75), "b"); shelf(-W / 2 + 0.2, 2.2, 3.0, 0.1, 2.7, 5, WHITE, blocks, "x", seed=46); shelf(W / 2 - 0.2, 2.2, 3.0, 0.1, 2.7, 5, WHITE, blocks, "x", seed=47)
    [box((-0.9 + i * 0.36, 3.5, 0.18 + 0.36 * j), (0.34, 0.34, 0.34), hue(r, 1.0, 0.7), 0, 0.03) for j in range(5) for i in range(j, 6 - j if j < 3 else 3)]; [ball((-0.2 + i * 0.35, 1.1 + (i % 2) * 0.3, 0.15), 0.15, hue(r, 1.0, 0.7)) for i in range(4)]
    b = (0.40, 0.22, 0.09); ball((-1.0, 1.4, 0.38), 0.36, b); ball((-1.0, 1.35, 0.92), 0.25, b); [ball((-1.0 + s * 0.19, 1.38, 1.12), 0.085, b) for s in (-1, 1)]; [ball((-1.0 + s * 0.34, 1.25, 0.45), 0.13, b) for s in (-1, 1)]; [ball((-1.0 + s * 0.2, 1.1, 0.12), 0.14, b) for s in (-1, 1)]; ball((-1.0, 1.13, 0.86), 0.09, (0.6, 0.42, 0.25)) # a bear
    cyl((0.9, 1.7, 0.65), 0.17, 1.0, RED); cyl((0.9, 1.7, 1.32), 0.17, 0.35, YELLOW, 0.0); robot(0.35, 2.7, who="clerk"); robot(1.15, 2.6, turn=1.0); cove(52)
def allnight():
    shell_((0.48, 0.48, 0.46), WHITE); [box((0, D - 0.04 - k * 0.004, 3.05 + k * 0.13), (W, 0.03, 0.12), c, bevel=0) for k, c in enumerate(((0.02, 0.25, 0.10), RED, (0.75, 0.25, 0.02)))]
    for i in range(4): x = -1.45 + i * 0.97; box((x, D - 0.25, 1.35), (0.92, 0.45, 2.7), (0.10, 0.10, 0.11)); box((x, D - 0.30, 1.4), (0.82, 0.38, 2.45), mat((0.75, 0.88, 1.0), 0.4, 0, 1.1)); shelf(x, D - 0.5, 0.80, 0.25, 2.5, 5, STEEL, bottles, depth=0.2, seed=50 + i)
    for s in (-0.75, 0.75): box((s, 1.9, 0.08), (0.7, 1.7, 0.1), WHITE); shelf(s, 1.9, 1.7, 0.12, 1.45, 3, WHITE, boxes, "x", seed=56); shelf(s + 0.02, 1.9, 1.7, 0.12, 1.45, 3, WHITE, jars, "x", seed=57)
    robot(0.0, 2.9); robot(1.65, 1.0, who="clerk"); box((1.4, 0.6, 0.5), (0.9, 0.4, 1.0), RED); cove(56)
def legs():
    shell_((0.12, 0.12, 0.13), YELLOW, RED); r = random.Random(61); text("NEW LEGS DAILY", (0, D - 0.1, 3.05), 0.34, mat(WHITE, 0.4, 0, 2.0))
    for i in range(6):
        x = -1.55 + i * 0.62; c = hue(r, 0.9, 0.6); y = D - 0.35; cyl((x, y, 2.05), 0.085, 0.55, c, 0.105); ball((x, y, 1.75), 0.085, STEEL); cyl((x, y, 1.45), 0.06, 0.5, c, 0.08); box((x, y - 0.08, 1.16), (0.13, 0.30, 0.09), DARK, 0, 0.03); box((x, D - 0.2, 0.98), (0.5, 0.35, 0.04), WHITE)
        if i % 2 == 0: cyl((x, 1.2, 0.98), 0.085, 0.55, c, 0.105); ball((x, 1.2, 0.68), 0.085, STEEL); cyl((x, 1.2, 0.40), 0.06, 0.45, c, 0.08); box((x, 1.12, 0.13), (0.13, 0.30, 0.09), DARK, 0, 0.03); cyl((x, 1.25, 0.04), 0.26, 0.08, WHITE)
    box((0.9, 2.4, 0.42), (0.7, 1.2, 0.12), WHITE, 0, 0.05); robot(-0.7, 2.5, who="clerk"); robot(0.95, 2.3, seat=True); cove(50)
ROOMS = [bookshop, bakery, clothes, cafe, grocer, gallery, barber, parts, sneakers, burgers, acme, coffee, pear, toys, allnight, legs, lambda: office(1, (0.62, 0.62, 0.60), (0.10, 0.24, 0.32)), lambda: office(2, (0.55, 0.52, 0.46), (0.40, 0.16, 0.08)), meeting, lambda: lounge((0.58, 0.52, 0.42), (0.12, 0.22, 0.27), 5), lambda: lounge((0.18, 0.26, 0.24), (0.50, 0.24, 0.10), 9), kitchen, study, lambda: office(4, (0.70, 0.69, 0.66), (0.62, 0.60, 0.56))]
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (0, -D, H / 2); cam.rotation_euler = (math.pi / 2, 0, 0); cam.data.sensor_fit = "HORIZONTAL"; cam.data.angle = 2 * math.atan(W / 2 / D); cam.data.clip_start = D * 0.999
sc.render.engine = "CYCLES"; sc.cycles.samples = 80; sc.cycles.use_denoising = True; sc.render.resolution_x = PX; sc.render.resolution_y = round(PX * H / W); sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = 0.35; sc.view_settings.look = "AgX - Medium High Contrast"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.7, 0.9, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.25
try: pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "METAL"; pr.get_devices(); [setattr(d, "use", True) for d in pr.devices]; sc.cycles.device = "GPU"
except Exception as ex: print(ex)
ONLY = [int(v) for v in A[2].split(",")] if len(A) > 2 and A[2] != "all" else range(len(ROOMS))
for i, f in enumerate(ROOMS):
    if i not in ONLY: continue
    for o in objs: bpy.data.objects.remove(o, do_unlink=True)
    objs.clear(); f(); sc.render.filepath = f"{os.path.dirname(OUT)}/room_{i:02d}.png"; bpy.ops.render.render(write_still=True); print("ROOM", i, len(objs), flush=True)
