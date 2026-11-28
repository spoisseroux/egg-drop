"""See-through probe for the terrace's rock face (Spencer beta 47, shot 84: "a face missing here, you see the underside
of the grass"), in BACKGROUND Blender on a scene with the three slices built in turn (build_world_finish_art.py den,
path, terrace, each --save and --renders, so the kit copies are placed):

  blender -b <all-built.blend> --python scripts/probe_world_finish_terrace_holes.py [-- --json OUT.json]
          [--manifests DIR]   (read world-finish-<slice>.json from DIR: an older build's scene with its own manifests)

The terrace is hollow: the greybox tier's floor, faces and skirts are hidden, so under the lawn there is nothing but
what the slices draw. The probe stands where a player or the camera can (the lawn round the hill, the cliff path and
its stairs, the island beyond the outer side) and looks at a ring of aim points just inside the lawn's edge, from just
under the lawn down to the ground. It reads the scene the way Roblox draws it (a mesh whose manifest row is not
`doubleSided` does not stop a ray that meets its back).

  UNDER   the first thing drawn along a rising ray is the lawn's flat sheet (`W7_F_Terrace__grass`): its underside
          shows (shot 84's flat green patch).
  EDGE    an open edge of the rock face (`W7_F_TerraceFace__cliff_rock`: its foot all the way round, the inner rim
          of its soffit, and the rim of any hole in it) is in plain view of an eye and loose: three points along it,
          none with anything drawn in front, and at two of them nothing drawn within 1.5 studs past it either (an
          edge lying on rock is a seam). A closed face has every open edge in the hill's rock or behind it. A hole or a
          slit always shows its rim, whatever lies behind it, so this is the strict reading of "no holes, no slits".
          An edge counts when EDGE_EYES eyes or more see it; one seen by fewer is listed as a GLINT and does not fail
          (the roots that back the path's cut wall are seen through hairlines in the path's own rock by one or two
          eyes in line with them; what they see there is rock).
  FAR     the ray passes the aim point and first meets something more than 6 studs outside the lawn's edge, or
          nothing at all: the eye sees clean through the hill.
  SOFFIT  straight up from under the rim, every lip point, 0.3, 0.6 and 1.0 inside the lawn's edge: the first thing
          met must be rock, never the lawn. (Not in the stairs' notch, where the lawn's edge turns in along the flight
          and the soffit is narrower.)

(An aim point reached with rock behind it is not a fault: the cliff path is cut in under the rim, so the rim
overhangs the path's cut wall. What matters is what the eye ends on. The rock face is an open sheet, double-sided in
game; which of its sides the eye meets is not a fault either, it is rock both ways.)
  CORRIDOR  a polygon of the rock face or of its grass tongues stands in the cliff path's walking corridor (over a
          tread, 0.3 to 6.5 above it): closing the face must not put rock where the player walks.

Aim points inside the den's room (under its roof) and in its mouth are skipped: that hollow is the den.
PASS when all five read zero.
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
import world_finish_terrace as Ter  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
MANIFESTS = Path(ARGS[ARGS.index("--manifests") + 1]) if "--manifests" in ARGS else ROOT / "assets/world/world-finish"
REACH = 400.0
TOP = 14
LIP = "W7_F_Lip1__boulder_rock"
LAWN = "W7_F_Terrace__grass"
FACE_NAME = "W7_F_TerraceFace__cliff_rock"
SKY = ("Backdrop", "Sky", "Cloud", "Sea", "Water", "Ocean")
INSET = 1.0                  # the aim ring: this far inside the lawn's drawn edge
LAWN_JOIN = .75              # a face edge whose ends are on the lawn's sheet (or, at the lawn's own height, this near
                             # it) is the lawn's edge, not an open one
EDGE_EYES = 4                # an open edge is a fault when this many eyes see it; fewer is a glint (listed, not failed):
                             # a hairline in another slice's rock, in line with one or two of the grid's eyes
EDGE_CLEAR = .06             # an edge point is in view when nothing is drawn nearer than this short of it
EDGE_GAP = 1.5               # ... and loose when nothing is drawn within this far past it (an edge lying on rock, or
                             # in a crevice between rocks, is a seam, not a slit)
ROWS = (.35, 1.0)            # the aim rows: from this far under the lawn, every this many studs down
LOWEST = 6.0
RANGE = 70.0                 # an eye looks at aim points within this many studs
GRID = 5.0                   # the lawn eyes' grid
UPS = (3.0, 9.0)             # eye heights over the ground: a player's head, a camera pulled back and up


def single_sided():
    rows = []
    for sl in ("den", "path", "terrace"):
        rows += json.loads((MANIFESTS / f"world-finish-{sl}.json").read_text())["parts"]
    return {r["name"] for r in rows if r["look"].get("kind") != "copy" and not r.get("doubleSided")}


def scene_tree():
    """One world-space tree of everything drawn; per polygon: (object name, one-sided)."""
    single = single_sided()
    dg = bpy.context.evaluated_depsgraph_get()
    verts, polys, owner = [], [], []
    names = []
    for o in bpy.data.objects:
        if o.type != "MESH" or o.hide_render or any(k in o.name for k in SKY):
            continue
        one = o.name in single or (o.name.startswith(("WF_Lip", "WF_Boulder", "WF_TLip")) and LIP in single)
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        base = len(verts)
        mw = o.matrix_world
        verts += [mw @ v.co for v in me.vertices]
        flip = mw.determinant() < 0
        for p in me.polygons:
            idx = [base + i for i in p.vertices]
            polys.append(idx[::-1] if flip else idx)
            owner.append((o.name, one))
        ev.to_mesh_clear()
        names.append(o.name)
    return BVHTree.FromPolygons(verts, polys, all_triangles=False), owner, names


def inside_outline(ol_xz, x, z):
    n, c = len(ol_xz), False
    for i in range(n):
        (x0, z0), (x1, z1) = ol_xz[i], ol_xz[(i + 1) % n]
        if (z0 > z) != (z1 > z) and x < x0 + (z - z0) / (z1 - z0) * (x1 - x0):
            c = not c
    return c


def edge_distance(ol_xz, x, z):
    return min(math.hypot(x - a, z - b) for a, b in ol_xz)


def open_edges():
    """The rock face's open edges (Roblox points: both ends and the middle)."""
    import bmesh
    o = bpy.data.objects.get(FACE_NAME)
    if o is None:
        return []
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    # (Where the lip is rock, by the stairs, the face's top edge is the lawn's own edge: joined, not open. The lawn's
    # mesh is simplified at the notch's corner, so its edge runs up to 0.6 off two of the lip's points there.)
    lawn = bpy.data.objects.get(LAWN)
    near = BVHTree.FromObject(lawn, bpy.context.evaluated_depsgraph_get()) if lawn else None
    out = []
    for e in bm.edges:
        if e.is_boundary:
            def joined(v):
                w = o.matrix_world @ v.co
                d = near.find_nearest(lawn.matrix_world.inverted() @ w)[3]
                return d < .02 or (d < LAWN_JOIN and L.rb(w)[1] > Ter.Y - .05)

            if near and all(joined(v) for v in e.verts):
                continue
            a, b = (L.rb(o.matrix_world @ v.co) for v in e.verts)
            out.append((a, b))
    bm.free()
    return out


def in_corridor():
    """{mesh name: [polygons in the corridor, an example point]} for the face and its tongues."""
    out = {}
    for name in (FACE_NAME, "W7_F_TerraceTongues__grass"):
        o = bpy.data.objects.get(name)
        if o is None:
            continue
        bad, eg = 0, None
        for p in o.data.polygons:
            pts = [L.rb(o.matrix_world @ o.data.vertices[i].co) for i in p.vertices]
            c = tuple(sum(q[j] for q in pts) / len(pts) for j in range(3))
            more = [tuple((a[j] + b[j]) / 2 for j in range(3)) for a, b in zip(pts, pts[1:] + pts[:1])]
            more += [tuple((q[j] + c[j]) / 2 for j in range(3)) for q in pts]
            hit = [q for q in pts + [c] + more if S.over_tread(q[0], q[1], q[2], margin=0.0, head=6.5)]
            if hit:
                bad += 1
                eg = eg or [round(v, 2) for v in hit[0]]
        if bad:
            out[name] = [bad, eg]
    return out


def aims(ol):
    out = []
    for k, (s_, t_) in enumerate(ol):
        ln = math.hypot(s_, t_) or 1
        x, z = S.tier_xz(s_ - s_ / ln * INSET, t_ - t_ / ln * INSET)
        y = Ter.Y - ROWS[0]
        while y >= LOWEST:
            in_den = S.den_inside(x, z, 1.0) and y < S.den_roof(x, z) + 1.0
            if not in_den and not Ter.over_mouth(x, y, z):
                out.append((k, (x, y, z)))
            y -= ROWS[1]
    return out


def eyes(ol_xz):
    out = []
    for s in S.path_samples()[::2]:
        for f in (-.7, 0.0, .7):
            a = f * s["w"] / 2
            for up in UPS:
                out.append(("path d %.0f" % s["d"], (s["x"] + s["out"][0] * a, s["h"] + up, s["z"] + s["out"][1] * a)))
    xs = [p[0] for p in ol_xz]
    zs = [p[1] for p in ol_xz]
    x = math.floor(min(xs) - 45)
    while x <= max(xs) + 45:
        z = math.floor(min(zs) - 45)
        while z <= max(zs) + 45:
            g = S.ground(x, z)
            if (g is not None and not inside_outline(ol_xz, x, z) and 3.0 <= edge_distance(ol_xz, x, z) <= 45.0
                    and not S.den_inside(x, z, 1.5) and not S._tread_grid_has(x, z)):
                for up in UPS:
                    out.append(("ground", (x, g + up, z)))
            z += GRID
        x += GRID
    return out


def _tread_grid_has(x, z):
    """On the cliff path's own tread (the path's eyes stand there; the ground under it is carved away)."""
    s = S._nearest(x, z)
    a = (x - s["x"]) * s["out"][0] + (z - s["z"]) * s["out"][1]
    along = (x - s["x"]) * s["dir"][0] + (z - s["z"]) * s["dir"][1]
    return abs(along) <= 1.0 and abs(a) < s["w"] / 2 + 1.0


S._tread_grid_has = _tread_grid_has


def main():
    tree, owner, names = scene_tree()
    print("TERRACEPROBE meshes %d, polygons %d" % (len(names), len(owner)))
    ol = Ter.outline()
    ol_xz = [S.tier_xz(*p) for p in ol]

    def first(o, d, reach=REACH, skip=0.0):
        """The first drawn surface from o along d (from `skip` on): (distance, name, met from behind, point, normal),
        or None."""
        while True:
            h = tree.ray_cast(o + d * skip, d, reach - skip)
            if h[0] is None:
                return None
            name, one = owner[h[2]]
            back = h[1].dot(d) > 0
            dist = (h[0] - o).length
            if back and one:                      # Roblox does not draw it from this side
                skip = dist + .002
                continue
            return dist, name, back, h[0], h[1]

    cell = lambda p: tuple(int(round(v / 2) * 2) for v in p)

    def note(table, key, who):
        row = table.setdefault(key, [0, {}])
        row[0] += 1
        row[1][who] = row[1].get(who, 0) + 1

    A, E = aims(ol), eyes(ol_xz)
    # an eye under the lawn or inside the rock face's foot is in the hill, not beside it
    up = Vector((0, 0, 1))
    E = [(who, e) for who, e in E if (first(L.bl(e), up) or (0, ""))[1] not in (LAWN, FACE_NAME)]

    def in_solid(e):
        # straight up, the first surface of all is the back of a one-sided mesh: the eye is inside that rock
        h = tree.ray_cast(L.bl(e), up, REACH)
        return h[0] is not None and owner[h[2]][1] and h[1].dot(up) > 0

    E = [(who, e) for who, e in E if not in_solid(e)]
    print("TERRACEPROBE eyes %d (path %d, ground %d), aim points %d" % (
        len(E), sum(1 for w, _ in E if w != "ground"), sum(1 for w, _ in E if w == "ground"), len(A)))
    tables = {"UNDER": {}, "FAR": {}, "EDGE": {}}
    cols = {"UNDER": set(), "FAR": set()}
    worst, n_rays = {}, 0
    for who, e in E:
        o = L.bl(e)
        for k, a in A:
            if math.dist(e, a) > RANGE:
                continue
            t = L.bl(a)
            d = t - o
            far = d.length
            d = d / far
            n_rays += 1
            h = first(o, d)
            kind = None
            if h is None:
                kind, at = "FAR", a
            else:
                at = L.rb(h[3])
                if h[1] == LAWN and abs(h[4].z) > .9 and d.z > 0:
                    kind = "UNDER"
                elif (h[0] > far + .01 and not inside_outline(ol_xz, at[0], at[2])
                      and edge_distance(ol_xz, at[0], at[2]) > 6.0):
                    kind = "FAR"
            if kind:
                note(tables[kind], cell(at), who)
                cols[kind].add(k)
                worst.setdefault((kind, cell(at)), ([round(v, 1) for v in e], [round(v, 2) for v in a],
                                                    h[1] if h else "sky"))

    # EDGE: the face's open edges, from every eye
    edges = open_edges()
    n_edge_rays, seen_edges = 0, {}
    edge_notes = []
    for who, e in E:
        o = L.bl(e)
        for i, (a, b) in enumerate(edges):
            mid = tuple((a[j] + b[j]) / 2 for j in range(3))
            if math.dist(e, mid) > RANGE:
                continue
            clear = loose = 0
            for f in (.2, .5, .8):
                q = tuple(a[j] + (b[j] - a[j]) * f for j in range(3))
                d = L.bl(q) - o
                far = d.length
                n_edge_rays += 1
                h = first(o, d / far, far)
                if h is None or h[0] > far - EDGE_CLEAR:
                    clear += 1
                    past = first(o, d / far, far + EDGE_GAP, far + EDGE_CLEAR)   # what lies just past the edge
                    if past is None:
                        loose += 1
            if clear == 3 and loose >= 2:
                seen_edges.setdefault(i, []).append((who, e))
    glints = {}
    for i, by in seen_edges.items():
        a, b = edges[i]
        mid = tuple((a[j] + b[j]) / 2 for j in range(3))
        table = tables["EDGE"] if len(by) >= EDGE_EYES else glints
        for who, e in by:
            note(table, cell(mid), who)
        worst.setdefault(("EDGE", cell(mid)), ([round(v, 1) for v in by[0][1]], [round(v, 2) for v in mid],
                                               "edge %s to %s, %.2f long" % (
                                                   [round(v, 2) for v in a], [round(v, 2) for v in b],
                                                   math.dist(a, b))))
    faults = [i for i, by in seen_edges.items() if len(by) >= EDGE_EYES]
    print("TERRACEPROBE open edges %d (%.1f studs), edge rays %d; in view of %d eyes or more: %d (%.1f studs); "
          "glints (fewer eyes): %d edges, %d sightings" % (
              len(edges), sum(math.dist(a, b) for a, b in edges), n_edge_rays, EDGE_EYES, len(faults),
              sum(math.dist(*edges[i]) for i in faults), len(seen_edges) - len(faults),
              sum(len(by) for i, by in seen_edges.items() if i not in faults)))
    for key, v in sorted(glints.items(), key=lambda kv: -kv[1][0])[:TOP]:
        print("TERRACEPROBE   GLINT %s %d %s  e.g. eye %s at %s: %s" % ((key, v[0], sorted(v[1].items())[:3]) + worst[("EDGE", key)]))

    # SOFFIT: straight up from under the rim
    soffit = {}
    for k, (s_, t_) in enumerate(ol):
        ln = math.hypot(s_, t_) or 1
        if Ter.flight_side(*S.tier_xz(s_, t_)) is not None:
            continue
        for inset in (.3, .6, 1.0):
            x, z = S.tier_xz(s_ - s_ / ln * inset, t_ - t_ / ln * inset)
            h = first(L.bl((x, Ter.Y - 2.5, z)), up, 6.0)
            if h is not None and h[1] == LAWN:
                note(soffit, k, "inset %.1f" % inset)

    print("TERRACEPROBE rays %d" % n_rays)
    for label, table in tables.items():
        print("TERRACEPROBE %s rays %d in %d cells (cell x y z of what is seen, rays, who sees it)" % (
            label, sum(v[0] for v in table.values()), len(table)))
        for key, v in sorted(table.items(), key=lambda kv: -kv[1][0])[:TOP]:
            who = sorted(v[1].items(), key=lambda kv: -kv[1])[:3]
            print("TERRACEPROBE   %s %s %d %s  e.g. eye %s aim %s meets %s" % ((label, key, v[0], who) + worst[(label, key)]))
        if table:
            xs, ys, zs = zip(*table.keys())
            print("TERRACEPROBE   %s%s; in x %d..%d y %d..%d z %d..%d" % (
                label, " through rim points %s" % sorted(cols[label]) if label in cols else "",
                min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)))
    print("TERRACEPROBE SOFFIT rays %d at %d rim points %s" % (
        sum(v[0] for v in soffit.values()), len(soffit), sorted(soffit)))
    corridor = in_corridor()
    print("TERRACEPROBE CORRIDOR polygons %d %s" % (sum(v[0] for v in corridor.values()), corridor or ""))
    ok = not any(tables.values()) and not soffit and not corridor
    print("TERRACEPROBE", "PASS" if ok else "FAIL")
    if "--json" in ARGS:
        Path(ARGS[ARGS.index("--json") + 1]).write_text(json.dumps({
            "rays": n_rays, "eyes": len(E), "aims": len(A), "pass": ok,
            **{label.lower(): [[list(k), v[0], v[1]] for k, v in sorted(table.items())] for label, table in tables.items()},
            "glints": [[list(k), v[0], v[1]] for k, v in sorted(glints.items())],
            "soffit": [[k, v[0]] for k, v in sorted(soffit.items())], "corridor": corridor}, indent=1) + "\n")


main()
