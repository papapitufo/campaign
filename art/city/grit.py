# What the walls of Meridian collect: painted adverts gone pale, sprayed names, pasted bills. All invented.
# One picture of 4 x 4 squares: rows 0 and 1 eight adverts, row 2 eight sprayed pieces (half a square each, one above the other), row 3 eight bills (half a square wide).
# Run: Blender --background --factory-startup --python art/city/grit.py -- <out.png>
import bpy, sys, glob, math, random
OUT = sys.argv[sys.argv.index("--") + 1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; random.seed(4)
fonts = {k: bpy.data.fonts.load(glob.glob(bpy.utils.system_resource("DATAFILES") + f"/fonts/{f}")[0]) for k, f in {"sans": "Inter.woff2", "mono": "DejaVuSansMono.woff2"}.items()}
mats = {}
def mat(c):
    if c not in mats:
        m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*c, 1); o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0], o.inputs[0]); mats[c] = m
    return mats[c]
CREAM = (0.72, 0.64, 0.48); INK = (0.02, 0.022, 0.028); RED = (0.42, 0.035, 0.02); BLUE = (0.02, 0.10, 0.28); TEAL = (0.02, 0.20, 0.20); GOLD = (0.72, 0.38, 0.04); PINK = (0.62, 0.10, 0.22); WHITE = (0.80, 0.80, 0.76); GREEN = (0.03, 0.17, 0.07); SKY = (0.20, 0.45, 0.62); LIME = (0.35, 0.75, 0.05); VIOLET = (0.20, 0.05, 0.40); ORANGE = (0.80, 0.18, 0.01)
Z = [0.0]
def z(): Z[0] += 0.0005; return Z[0]
def poly(pts, c):
    me = bpy.data.meshes.new("p"); h = z(); me.from_pydata([(a, b, h) for a, b in pts], [], [tuple(range(len(pts)))]); me.materials.append(mat(c)); sc.collection.objects.link(bpy.data.objects.new("p", me))
def rect(x, y, w, h, c): poly([(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)], c)
def disc(x, y, r, c, sy=1.0, a0=0.0, a1=math.tau): poly([(x + r * math.cos(a0 + i * (a1 - a0) / 48), y + sy * r * math.sin(a0 + i * (a1 - a0) / 48)) for i in range(49 if a1 - a0 < 6.2 else 48)], c)
def star(x, y, r, c, n=5, k=0.42): poly([(x + r * math.sin(i * math.pi / n) * (1 if i % 2 == 0 else k), y + r * math.cos(i * math.pi / n) * (1 if i % 2 == 0 else k)) for i in range(2 * n)], c)
def text(t, x, y, w, h, c, bold=0.02, shear=0.0, turn=0.0, gap=1.0, font="sans"): # fitted into w x h
    cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.font = fonts[font]; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.offset = bold; cu.shear = shear; cu.space_character = gap + max(0.0, bold - 0.01) * 2.4; cu.materials.append(mat(c))
    o = bpy.data.objects.new("t", cu); sc.collection.objects.link(o); bpy.context.view_layer.update(); d = o.dimensions; k = min(w / max(d.x, 0.01), h / max(d.y, 0.01)); o.scale = (k, k, 1); o.rotation_euler.z = turn
    bpy.context.view_layer.update(); bb = [o.matrix_world @ __import__("mathutils").Vector(q) for q in o.bound_box]; cx = sum(q.x for q in bb) / 8; cy = sum(q.y for q in bb) / 8; o.location = (x - cx, y - cy, z())
    return o
def bot(x, y, s, face, eye, mouth=True): # a friendly robot's head
    rect(x, y, 1.5 * s, 1.2 * s, face); rect(x, y + 0.78 * s, 0.08 * s, 0.4 * s, face); disc(x, y + 1.02 * s, 0.12 * s, eye)
    for q in (-1, 1): rect(x + q * 0.86 * s, y, 0.2 * s, 0.5 * s, face); disc(x + q * 0.36 * s, y + 0.14 * s, 0.24 * s, INK); disc(x + q * 0.36 * s, y + 0.14 * s, 0.15 * s, eye)
    if mouth: disc(x, y - 0.18 * s, 0.34 * s, INK, 0.7, math.pi, math.tau)
def at(i): return (i % 4) * 4 + 2, -(i // 4) * 4 - 2
def ad(i, bg, edge):
    x, y = at(i); rect(x, y, 3.92, 3.92, edge); rect(x, y, 3.70, 3.70, bg); return x, y
x, y = ad(0, RED, CREAM); text("DRINK", x - 0.7, y + 1.35, 1.6, 0.36, CREAM); text("OIL-O", x, y + 0.45, 3.3, 1.15, CREAM, 0.05, 0.25); text("the slick refresher", x, y - 0.45, 3.0, 0.34, GOLD, 0.0, 0.2); disc(x, y - 1.22, 0.46, GOLD); text("5c", x, y - 1.22, 0.6, 0.42, RED, 0.03)
x, y = ad(1, CREAM, BLUE); text("KNEES", x, y + 1.05, 3.2, 0.95, BLUE, 0.05); text("BY NORA", x, y + 0.22, 2.4, 0.42, RED, 0.02); poly([(x - 0.9, y - 0.2), (x - 0.35, y - 0.2), (x + 0.15, y - 0.85), (x - 0.05, y - 1.6), (x - 0.45, y - 1.6), (x - 0.35, y - 0.95)], BLUE); disc(x - 0.1, y - 0.85, 0.27, GOLD); text("bend\nagain", x + 0.95, y - 0.85, 1.3, 0.9, INK, 0.01, 0.2)
x, y = ad(2, TEAL, CREAM); bot(x, y + 0.45, 1.0, GOLD, WHITE); text("SMILE", x, y - 0.95, 2.8, 0.62, CREAM, 0.04); text("you are fully charged", x, y - 1.5, 3.0, 0.24, CREAM, 0.0)
x, y = ad(3, INK, GOLD); text("TOCK & CO", x, y + 1.25, 3.2, 0.5, GOLD, 0.03); text("BOLTS", x, y + 0.3, 3.3, 1.0, CREAM, 0.06); text("NUTS  WASHERS  REGRETS", x, y - 0.5, 3.2, 0.26, GOLD, 0.0); text("SINCE TUESDAY", x, y - 1.2, 2.6, 0.36, CREAM, 0.01)
x, y = ad(4, SKY, WHITE); disc(x - 0.9, y + 0.7, 0.75, GOLD); text("GO\nOUTSIDE", x + 0.1, y + 0.1, 3.2, 1.6, WHITE, 0.05); text("(mind the wall)", x, y - 1.35, 2.7, 0.36, INK, 0.0, 0.2)
x, y = ad(5, CREAM, GREEN); text("HIRE A HUMAN", x, y + 1.2, 3.3, 0.5, GREEN, 0.03); disc(x, y - 0.05, 0.85, PINK); disc(x - 0.3, y + 0.15, 0.10, INK); disc(x + 0.3, y + 0.15, 0.10, INK); disc(x, y - 0.12, 0.48, INK, 0.8, math.pi, math.tau); text("they bring snacks", x, y - 1.35, 3.0, 0.36, RED, 0.01, 0.2)
x, y = ad(6, VIOLET, VIOLET) # a mural without words
for k in range(9): disc(x + math.cos(k * 0.7) * (0.2 + k * 0.17), y + math.sin(k * 0.7) * (0.2 + k * 0.17), 0.95 - k * 0.07, (PINK, GOLD, TEAL, ORANGE, SKY)[k % 5])
bot(x, y - 0.1, 0.9, WHITE, LIME)
x, y = ad(7, BLUE, WHITE); text("SLEEP MODE", x, y + 1.15, 3.2, 0.55, WHITE, 0.04); rect(x, y - 0.2, 2.8, 0.42, CREAM); rect(x - 1.05, y + 0.12, 0.7, 0.24, WHITE); rect(x, y - 0.55, 2.8, 0.2, RED); disc(x + 1.1, y + 0.55, 0.3, GOLD); disc(x + 0.98, y + 0.62, 0.28, BLUE); text("beds for the switched off", x, y - 1.3, 3.1, 0.3, GOLD, 0.0)
# --- sprayed
def spray(i, t, fill, line, shine):
    x = (i % 4) * 4 + 2; y = -8 - 1 - (i // 4) * 2; n = len(t); w = 3.3 / n
    spots = [(x - 1.65 + (k + 0.5) * w, y + random.uniform(-0.12, 0.12), random.uniform(-0.22, 0.22)) for k in range(n)]
    for c, b, dx, dy in ((line, 0.17, 0.07, -0.07), (line, 0.13, 0, 0), (fill, 0.055, 0, 0)):
        for ch, (a, q, r) in zip(t, spots):
            cu = bpy.data.curves.new("t", "FONT"); cu.body = ch; cu.font = fonts["sans"]; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.offset = b; cu.materials.append(mat(c)); o = bpy.data.objects.new("t", cu); sc.collection.objects.link(o); o.scale = (min(1.5, w * 1.45), 1.55, 1); o.rotation_euler.z = r; o.location = (a + dx, q + dy, z())
    for a, q, r in spots:
        disc(a - 0.12 * w, q + 0.30, 0.055, shine); rect(a + random.uniform(-0.2, 0.2) * w, q - 0.62, 0.035, random.uniform(0.2, 0.5), line)
spray(0, "BZZT", LIME, INK, WHITE); spray(1, "TOCK", ORANGE, BLUE, CREAM); spray(2, "RUST", PINK, INK, WHITE); spray(3, "404", SKY, VIOLET, WHITE); spray(4, "OHM", GOLD, RED, WHITE); spray(5, "ZERO1", WHITE, INK, SKY); spray(6, "HUM", VIOLET, WHITE, GOLD); spray(7, "BEEP", TEAL, INK, LIME)
# --- bills
def bill(i, bg): x = i * 2 + 1; y = -14; rect(x, y, 1.94, 3.9, bg); return x, y
x, y = bill(0, WHITE); text("LOST", x, y + 1.45, 1.7, 0.6, INK, 0.05); disc(x, y + 0.35, 0.55, PINK); disc(x - 0.2, y + 0.48, 0.07, INK); disc(x + 0.2, y + 0.48, 0.07, INK); disc(x, y + 0.28, 0.28, INK, 0.7, math.pi, math.tau); disc(x, y + 0.72, 0.56, (0.12, 0.05, 0.02), 0.6, 0.0, math.pi); text("one human\nanswers to GUS", x, y - 0.75, 1.7, 0.5, INK, 0.0); text("reward: nuts", x, y - 1.5, 1.6, 0.26, RED, 0.02)
x, y = bill(1, INK); text("THE\nGASKETS", x, y + 1.2, 1.75, 0.95, PINK, 0.04); disc(x, y - 0.1, 0.7, GOLD); disc(x, y - 0.1, 0.5, INK); disc(x, y - 0.1, 0.18, GOLD); text("LOUD\nTONIGHT", x, y - 1.35, 1.6, 0.8, WHITE, 0.03)
x, y = bill(2, GOLD); text("VOTE", x, y + 1.4, 1.7, 0.6, INK, 0.05); rect(x, y, 1.3, 0.95, RED); rect(x, y + 0.55, 1.0, 0.14, INK); rect(x, y + 0.72, 0.7, 0.35, CREAM); disc(x - 0.28, y + 0.05, 0.1, WHITE); disc(x + 0.28, y + 0.05, 0.1, WHITE); text("TOASTER", x, y - 1.05, 1.75, 0.5, INK, 0.05); text("he pops up", x, y - 1.6, 1.5, 0.26, RED, 0.0, 0.2)
x, y = bill(3, SKY); text("PIGEONS\nARE\nREAL", x, y + 0.75, 1.7, 2.0, WHITE, 0.05); text("i checked", x, y - 1.2, 1.4, 0.34, INK, 0.0, 0.2)
x, y = bill(4, CREAM); text("YOGA", x, y + 1.35, 1.7, 0.62, TEAL, 0.05); disc(x, y + 0.62, 0.24, TEAL); poly([(x - 0.8, y - 0.55), (x + 0.8, y - 0.55), (x + 0.25, y + 0.35), (x - 0.25, y + 0.35)], TEAL); text("for the\noverheated", x, y - 1.3, 1.6, 0.6, RED, 0.02)
x, y = bill(5, RED); text("RUST\nSALE", x, y + 0.9, 1.7, 1.5, CREAM, 0.06); text("50%", x, y - 0.6, 1.6, 0.7, GOLD, 0.05); text("off your door", x, y - 1.45, 1.6, 0.28, CREAM, 0.0)
x, y = bill(6, GREEN); text("HUMAN\nCHOIR", x, y + 1.15, 1.7, 0.95, WHITE, 0.04)
for k in range(3): disc(x - 0.55 + k * 0.55, y - 0.05 - (k % 2) * 0.12, 0.25, (PINK, GOLD, ORANGE)[k]); disc(x - 0.55 + k * 0.55, y - 0.12 - (k % 2) * 0.12, 0.09, INK)
text("they make\nit with air", x, y - 1.2, 1.6, 0.6, GOLD, 0.0)
x, y = bill(7, PINK); text("BIG\nSCREW", x, y + 1.0, 1.7, 1.2, INK, 0.03); rect(x, y - 0.35, 0.28, 0.9, WHITE); poly([(x - 0.4, y + 0.1), (x + 0.4, y + 0.1), (x + 0.4, y + 0.3), (x - 0.4, y + 0.3)], WHITE); text("the musical", x, y - 1.35, 1.6, 0.32, WHITE, 0.01, 0.2)
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 16; co = bpy.data.objects.new("c", cam); co.location = (8, -8, 10); sc.collection.objects.link(co); sc.camera = co
sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 2048; sc.view_settings.view_transform = "Standard"; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = OUT
for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try: sc.render.engine = e; break
    except TypeError: pass
bpy.ops.render.render(write_still=True); print("GRIT DONE")
