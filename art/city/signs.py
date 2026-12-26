# Shop signs for Meridian, two for each of the sixteen shop interiors, in the same order. The brands are spoofs.
# Run: Blender --background --factory-startup --python art/city/signs.py -- <out.png>
import bpy, sys, glob, math
OUT = sys.argv[sys.argv.index("--") + 1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
fonts = {k: bpy.data.fonts.load(glob.glob(bpy.utils.system_resource("DATAFILES") + f"/fonts/{f}")[0]) for k, f in {"sans": "Inter.woff2", "mono": "DejaVuSansMono.woff2"}.items()}
def mat(c, glow=1.0):
    m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*c, 1); o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0], o.inputs[0]); return m
CREAM = (0.82, 0.76, 0.62); GOLD = (0.80, 0.52, 0.16); WHITE = (0.85, 0.85, 0.83); INK = (0.015, 0.017, 0.02)
S = [("Paper & Gear", (0.012, 0.055, 0.035), GOLD, "sans", 0.10), ("Second Chapter", (0.10, 0.018, 0.015), CREAM, "sans", 0.0), ("Copper Crust", CREAM, (0.20, 0.07, 0.02), "sans", 0.04), ("Bread No. 9", (0.03, 0.09, 0.12), CREAM, "sans", 0.12),
 ("THREADBARE", INK, WHITE, "sans", 0.35), ("Hem & Bolt", (0.33, 0.12, 0.09), CREAM, "sans", 0.02), ("SLOW DRIP", (0.015, 0.07, 0.065), CREAM, "sans", 0.25), ("Cafe Tock", (0.16, 0.05, 0.02), GOLD, "sans", 0.06),
 ("Corner Greens", (0.03, 0.12, 0.03), WHITE, "sans", 0.0), ("ALL NIGHT GROCER", (0.42, 0.05, 0.02), CREAM, "sans", 0.08), ("GALLERY ZERO", WHITE, INK, "sans", 0.30), ("Room of One", (0.05, 0.05, 0.055), WHITE, "sans", 0.18),
 ("Buff & Polish", (0.02, 0.05, 0.11), CREAM, "sans", 0.02), ("THE CLOSE SHAVE", (0.12, 0.10, 0.08), GOLD, "sans", 0.14), ("SPARE PARTS", INK, (0.30, 0.75, 0.95), "mono", 0.12), ("NEW KNEES", (0.05, 0.03, 0.09), (0.95, 0.45, 0.12), "mono", 0.2)]
RED = (0.50, 0.012, 0.010); YEL = (0.85, 0.50, 0.01); GRN = (0.0, 0.13, 0.06); BLUE = (0.01, 0.07, 0.30); PINK = (0.55, 0.04, 0.22); PALE = (0.80, 0.80, 0.78)
S += [("MIKEY", INK, WHITE, "sans", 0.10, "bolt"), ("just roll it", RED, WHITE, "sans", 0.0, "bolt"), ("McDROID'S", RED, YEL, "sans", 0.02, "burger"), ("McDROID'S", YEL, RED, "sans", 0.02, "burger"),
 ("ACME", (0.42, 0.10, 0.02), CREAM, "sans", 0.30, "star"), ("ACME  Everything Co.", CREAM, RED, "sans", 0.02, "star"), ("STARBOLTS COFFEE", GRN, WHITE, "sans", 0.10, "badge"), ("Starbolts", WHITE, GRN, "sans", 0.04, "badge"),
 ("Pear", PALE, (0.03, 0.03, 0.035), "sans", 0.0, "pear"), ("Pear Store", (0.03, 0.03, 0.035), WHITE, "sans", 0.0, "pear"), ("TOYS 4 BOTS", BLUE, YEL, "sans", 0.06, "many"), ("Wind-Up & Sons", PINK, CREAM, "sans", 0.0, "star"),
 ("7-ELEVOLT", WHITE, (0.0, 0.16, 0.06), "sans", 0.04, "stripes"), ("ALWAYS ON  24/7", (0.0, 0.13, 0.05), WHITE, "sans", 0.06, "stripes"), ("LEG-O", RED, WHITE, "sans", 0.05, "leg"), ("FOOT SOCKET", INK, YEL, "sans", 0.10, "leg")]
def poly(pts, x, y, k, m, z=0.03):
    me = bpy.data.meshes.new("p"); me.from_pydata([(x + a * k, y + b * k, z) for a, b in pts], [], [tuple(range(len(pts)))]); me.materials.append(m); o = bpy.data.objects.new("p", me); sc.collection.objects.link(o)
def disc(x, y, r, m, z=0.03, sy=1.0): poly([(math.cos(i * math.tau / 40) , math.sin(i * math.tau / 40) * sy) for i in range(40)], x, y, r, m, z)
def star(x, y, r, m, z=0.04): poly([(math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else 0.42), math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else 0.42)) for i in range(10)], x, y, r, m, z)
def logo(kind, x, y, bg, fg):
    a, b = mat(fg), mat(bg)
    if kind == "bolt": poly([(-1.0, 0.45), (0.30, 0.45), (0.05, 0.05), (1.0, 0.05), (-0.75, -0.60), (-0.35, -0.10), (-1.15, -0.10)], x, y, 0.36, a)
    if kind == "burger": poly([(-1, 0.12)] + [(-math.cos(i * math.pi / 14), 0.12 + 0.72 * math.sin(i * math.pi / 14)) for i in range(1, 14)] + [(1, 0.12)], x, y, 0.33, a); poly([(-1.08, 0.02), (1.08, 0.02), (1.08, -0.16), (-1.08, -0.16)], x, y, 0.33, a); poly([(-1, -0.27), (1, -0.27), (0.9, -0.62), (-0.9, -0.62)], x, y, 0.33, a)
    if kind == "star": disc(x, y, 0.34, a); star(x, y, 0.29, b)
    if kind == "badge": disc(x, y, 0.38, a); disc(x, y, 0.335, b, 0.035); star(x, y, 0.27, a, 0.04)
    if kind == "pear": disc(x, y - 0.10, 0.235, a); disc(x, y + 0.13, 0.145, a, 0.031, 1.15); poly([(-0.16, 0.0), (-0.12, 0.25), (0.12, 0.25), (0.16, 0.0)], x, y, 1, a, 0.032); poly([(0.0, 0.28), (0.05, 0.42), (0.10, 0.40), (0.05, 0.27)], x, y, 1, a)
    if kind == "leg": poly([(-0.10, 0.36), (0.12, 0.36), (0.09, 0.02), (0.08, -0.20), (0.30, -0.27), (0.30, -0.36), (-0.09, -0.36), (-0.06, 0.0)], x, y, 1, a)
for i, q in enumerate(S):
    t, bg, fg, font, gap = q[:5]; kind = q[5] if len(q) > 5 else ""
    x = 8 if i % 2 else 0; y = -(i // 2); cx, cy = x + 4, y - 0.5
    bpy.ops.mesh.primitive_plane_add(size=1, location=(cx, cy, 0)); o = bpy.context.object; o.scale = (8, 1, 1); o.data.materials.append(mat(bg))
    if not kind:
        for s in (-1, 1): bpy.ops.mesh.primitive_plane_add(size=1, location=(cx, cy + s * 0.41, 0.01)); o = bpy.context.object; o.scale = (7.76, 0.018, 1); o.data.materials.append(mat(fg))
    if kind == "stripes":
        for k, c in enumerate(((0.80, 0.22, 0.01), RED, (0.0, 0.16, 0.06) if bg != (0.0, 0.13, 0.05) else WHITE)): poly([(-4, 0.44 - k * 0.075), (4, 0.44 - k * 0.075), (4, 0.385 - k * 0.075), (-4, 0.385 - k * 0.075)], cx, cy, 1, mat(c), 0.01)
    if kind == "many": # every letter its own colour
        cols = (YEL, RED, WHITE, (0.02, 0.40, 0.15), (0.80, 0.22, 0.01), (0.10, 0.40, 0.75)); w = 0.62
        for k, ch in enumerate(t):
            c = bpy.data.curves.new("t", "FONT"); c.body = ch; c.font = fonts[font]; c.size = 0.72; c.align_x = "CENTER"; c.align_y = "CENTER"; c.offset = 0.004; o = bpy.data.objects.new("t", c); o.location = (cx + (k - (len(t) - 1) / 2) * 0.60, cy + 0.03 * (-1) ** k, 0.02); o.rotation_euler = (0, 0, 0.08 * (-1) ** k); sc.collection.objects.link(o); c.materials.append(mat(cols[k % len(cols)]))
        continue
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.font = fonts[font]; c.size = 0.72 if kind else 0.62; c.align_x = "CENTER"; c.align_y = "CENTER"; c.space_character = 1 + gap; c.offset = 0.004; o = bpy.data.objects.new("t", c); sc.collection.objects.link(o); c.materials.append(mat(fg))
    bpy.context.view_layer.update(); k = min(1, (5.6 if kind else 6.6) / max(o.dimensions.x, 0.1)); o.scale = (k, k, 1); has = kind not in ("", "stripes")
    o.location = (cx + (0.48 if has else 0), cy - (0.10 if kind == "stripes" else 0), 0.02)
    if has: logo(kind, cx + 0.48 - o.dimensions.x * k / (2 * (1 if k == 1 else k)) - 0.62, cy, bg, fg)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (8, -8, 10); cam.data.type = "ORTHO"; cam.data.ortho_scale = 16
sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.resolution_x, sc.render.resolution_y = 2048, 2048; sc.view_settings.view_transform = "Standard"; sc.render.filepath = OUT; bpy.ops.render.render(write_still=True)
