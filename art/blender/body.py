# Builds another robot body with the Longshore's tools, joints and studio.
# Run: Blender --background --factory-startup --python art/blender/body.py -- <outdir> body=lantern|ballast [quick] [ready] [game]
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); BODY = next(a[5:] for a in sys.argv if a.startswith("body="))
src = open(HERE + "/longshore.py").read(); own = open(f"{HERE}/{BODY}.py").read()
joints, own = own.split("# ---------- parts ----------")
head, rest = src.split("# ---------- pelvis and waist ----------"); hands = rest[rest.index("# hands: three thick fingers"):]
a = head.index("HIP, KNEE"); b = head.index("J = {"); head = head[:a] + joints + head[b:]
exec(compile((head + own + hands).replace("longshore_{KIND}", BODY + "_{KIND}").replace("/longshore.blend", f"/{BODY}.blend"), __file__, "exec"), {"__name__": "__main__", "__file__": __file__, "BODY": BODY})
