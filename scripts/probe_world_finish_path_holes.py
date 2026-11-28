"""See-through probe for the cliff path art (Spencer beta 46 notes 3 and 4), in BACKGROUND Blender on a scene with the
three slices built in turn (build_world_finish_art.py den, path, terrace, each --save and --renders, so the kit copies
are placed; the path's head ends against the terrace's lawn, so the terrace must be in):

  blender -b <all-built.blend> --python scripts/probe_world_finish_path_holes.py [-- --json OUT.json]
          [--manifests DIR]   (read world-finish-<slice>.json from DIR: an older build's scene with its own manifests)

It reads the scene the way Roblox draws it: a mesh whose manifest row is not `doubleSided` (and a kit copy of one) does
not stop a ray that meets its back.

  THROUGH  from eye points along the walk (the lawn before the foot, every 1.2 studs of the path, the terrace past the
           head; three across; 2.5 and 5 over the tread), a sphere of rays: one that passes the back of a one-sided
           mesh. That mesh has vanished from where the player stands (inside a rock that does not collide, say).
  VOID     the same rays: a downward one that meets nothing drawn, goes under the live ground within 40 studs of the
           eye and is still under the island where it reaches y 0 (past the rim is the open sky, as it should be).
  SLIT     straight down across the whole tread at every path sample (a ray each 0.01 studs; not the two samples at
           the hairpin's fold, where the scan line leaves the fanned tread at the pocket's rim): one that meets nothing
           drawn within 1.6 under the ramp. The island is carved away under the path, so a gap between the tread, the
           steps and the wall's foot shows whatever is far below (at the foot's flight, the island's underside 38 down).
  ENDS     the same along five lines over the last 3 studs before the foot and the first 4 past the head.
  STUB     the boulder at the foot must bury the live marble stub (rays up from the stub's top corners meet it).

PASS when all five read zero (STUB: covered).
"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cliff_den_sculpt as S  # noqa: E402
import world_finish_lib as L  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
MANIFESTS = Path(ARGS[ARGS.index("--manifests") + 1]) if "--manifests" in ARGS else ROOT / "assets/world/world-finish"
RAYS = 1500
REACH = 400.0
DEEP = 1.6
TOP = 12
LIP = "W7_F_Lip1__boulder_rock"
SKY = ("Backdrop", "Sky", "Cloud", "Sea", "Water", "Ocean")
STUB = ((-23.44, -79.44), (-20.56, -76.56), 9.51)       # the marble stub by the foot: x/z min, max; its top


def single_sided():
    rows = []
    for sl in ("den", "path", "terrace"):
        rows += json.loads((MANIFESTS / f"world-finish-{sl}.json").read_text())["parts"]
    return {r["name"] for r in rows if r["look"].get("kind") != "copy" and not r.get("doubleSided")}


def eyes():
    P = S.path_samples()
    out = []
    s0 = P[0]
    for back in (6.0, 4.0, 2.0):                                   # the lawn before the foot's first step
        g = S.ground(s0["x"] - s0["dir"][0] * back, s0["z"] - s0["dir"][1] * back) or s0["h"]
        for a in (-2.5, 0.0, 2.5):
            for up in (2.5, 5.0):
                out.append((s0["x"] - s0["dir"][0] * back + s0["out"][0] * a, g + up,
                            s0["z"] - s0["dir"][1] * back + s0["out"][1] * a, -back))
    for s in P[::2]:
        for f in (-.7, 0.0, .7):
            a = f * s["w"] / 2
            for up in (2.5, 5.0):
                out.append((s["x"] + s["out"][0] * a, s["h"] + up, s["z"] + s["out"][1] * a, s["d"]))
    e = P[-1]
    for fwd in (2.0, 4.0, 6.0):                                    # onto the terrace
        for up in (2.5, 5.0):
            out.append((e["x"] + e["dir"][0] * fwd, e["h"] + up, e["z"] + e["dir"][1] * fwd, e["d"] + fwd))
    return out


def sphere(n):
    g = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        r = math.sqrt(1 - y * y)
        yield (r * math.cos(g * i), y, r * math.sin(g * i))


def main():
    single = single_sided()
    dg = bpy.context.evaluated_depsgraph_get()
    trees = []
    for o in bpy.data.objects:
        if o.type != "MESH" or o.hide_render or any(k in o.name for k in SKY):
            continue
        one = o.name in single or (o.name.startswith(("WF_Lip", "WF_Boulder", "WF_TLip")) and LIP in single)
        trees.append((o.name, BVHTree.FromObject(o, dg), o.matrix_world.copy(), o.matrix_world.inverted(), one))
    print("HOLEPROBE meshes %d; one-sided: %s" % (len(trees), sorted(n for n, *_, one in trees if one)))

    def first(o, d, skip=0.0, only=None):
        best = None
        for name, t, mw, inv, one in trees:
            if only and not name.startswith(only):
                continue
            lo, ld = inv @ o, (inv.to_3x3() @ d).normalized()
            h = t.ray_cast(lo + ld * skip, ld, REACH)
            if h[0] is None:
                continue
            w = mw @ h[0]
            dist = (w - o).length
            if best is None or dist < best[0]:
                # its back? In the mesh's own space (a scaled copy's normal does not transform as a direction does)
                best = (dist, name, h[1].dot(ld) > 0, one, w)
        return best

    def note(table, key, d_):
        row = table.setdefault(key, [0, d_, d_])
        row[0] += 1
        row[1], row[2] = min(row[1], d_), max(row[2], d_)

    def footprint(x, z):
        return all(S.ground(x + ox, z + oz) is not None for ox, oz in ((0, 0), (3, 0), (-3, 0), (0, 3), (0, -3)))

    cell = lambda p: tuple(int(round(v / 2) * 2) for v in p)
    void, through = {}, {}
    n_rays = 0
    dirs = [d for d in sphere(RAYS) if d[1] <= .5]
    for ex, ey, ez, d_ in eyes():
        o = L.bl((ex, ey, ez))
        d_ = round(d_, 1)
        for dx, dy, dz in dirs:
            d = (L.bl((dx, dy, dz)) - L.bl((0, 0, 0))).normalized()
            n_rays += 1
            skip, passed = 0.0, None
            while True:
                h = first(o, d, skip)
                if h is None or not (h[2] and h[3]):
                    break
                passed = passed or (h[1], L.rb(h[4]))
                skip = h[0] + .002
            if passed:
                note(through, (passed[0],) + cell(passed[1]), d_)
            if h is None and dy < -.03:
                t = ey / -dy                                  # where the ray reaches y 0, far under the lawn (4.6)
                if not footprint(ex + dx * t, ez + dz * t):
                    continue                                  # past the island's rim: the open sky
                for k in range(3, min(int(t), 40) + 1):
                    q = (ex + dx * k, ey + dy * k, ez + dz * k)
                    g = S.ground(q[0], q[2])
                    if g is not None and q[1] < g - .5:      # under the live ground by the path: through the island
                        note(void, cell(q), d_)
                        break

    down = Vector((0, 0, -1))

    def depth(x, z, h):
        hit = first(L.bl((x, h + 6.0, z)), down)
        return (hit[0] - 6.0, hit[1]) if hit else (999.0, None)

    P = S.path_samples()
    slit = {}
    fold = {id(s) for a, b in zip(P, P[1:]) if a["flip"] != b["flip"] for s in (a, b)}
    for s in P:
        if id(s) in fold:
            continue
        half = s["w"] / 2
        k = -int(half / .01)
        while k <= int(half / .01):
            a = k * .01
            x, z = s["x"] + s["out"][0] * a, s["z"] + s["out"][1] * a
            near = S._nearest(x, z)
            if near is s or abs(near["d"] - s["d"]) <= 3:      # (not the hairpin's other leg)
                dep, name = depth(x, z, s["h"])
                if dep > DEEP:
                    row = slit.setdefault(round(s["d"], 1), [0, 0.0, None])
                    row[0] += 1
                    if dep > row[1]:
                        row[1], row[2] = dep, name
            k += 1
    ends = {}
    for label, s, span in (("foot", P[0], (-3.0, 0.0)), ("head", P[-1], (0.0, 4.0))):
        for a in (-2.5, -1.0, 0.0, 1.0, 2.5):
            al = span[0]
            while al <= span[1] + 1e-6:
                x = s["x"] + s["dir"][0] * al + s["out"][0] * a
                z = s["z"] + s["dir"][1] * al + s["out"][1] * a
                dep, name = depth(x, z, s["h"])
                if dep > DEEP:
                    row = ends.setdefault((label, a), [0, 0.0, None])
                    row[0] += 1
                    if dep > row[1]:
                        row[1], row[2] = dep, name
                al += .05
    (x0, z0), (x1, z1), top = STUB
    up = Vector((0, 0, 1))
    stub = [(x, z) for x in (x0, x1) for z in (z0, z1)] + [((x0 + x1) / 2, (z0 + z1) / 2)]
    bare = [p for p in stub if first(L.bl((p[0], top + .02, p[1])), up, only="WF_Boulder") is None]

    print("HOLEPROBE rays %d" % n_rays)
    for label, table in (("VOID", void), ("THROUGH", through)):
        print("HOLEPROBE %s rays %d in %d cells (cell, [rays, from d, to d])" % (
            label, sum(v[0] for v in table.values()), len(table)))
        for k, v in sorted(table.items(), key=lambda kv: -kv[1][0])[:TOP]:
            print("HOLEPROBE   %s %s %s" % (label, k, v))
    print("HOLEPROBE SLIT rays %d at %d samples" % (sum(v[0] for v in slit.values()), len(slit)))
    for d_, (n, dep, name) in sorted(slit.items()):
        print("HOLEPROBE   SLIT d %5.1f: %.2f studs of the tread's width open, deepest %.1f under the ramp (%s)" % (
            d_, n * .01, dep, name))
    print("HOLEPROBE ENDS rays %d on %d lines" % (sum(v[0] for v in ends.values()), len(ends)))
    for (label, a), (n, dep, name) in sorted(ends.items()):
        print("HOLEPROBE   ENDS %s a %4.1f: %.2f studs open, deepest %.1f under the ramp (%s)" % (label, a, n * .05, dep, name))
    print("HOLEPROBE STUB %s" % ("covered" if not bare else "BARE at %s" % bare))
    ok = not void and not through and not slit and not ends and not bare
    print("HOLEPROBE", "PASS" if ok else "FAIL")
    if "--json" in ARGS:
        Path(ARGS[ARGS.index("--json") + 1]).write_text(json.dumps({
            "rays": n_rays, "pass": ok,
            "void": [[list(k), v] for k, v in void.items()],
            "through": [[list(k), v] for k, v in through.items()],
            "slit": [[k, v] for k, v in slit.items()],
            "ends": [[list(k), v] for k, v in ends.items()],
            "stubBare": bare}, indent=1) + "\n")


main()
