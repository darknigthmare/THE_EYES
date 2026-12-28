"""Small foundry for the observatory. Runs offline in Blender 4.3.

Coordinates are already in Godot metres, +Y up, +Z towards the operator.
Each part gets a surface finish and a distance tier. The export has just
one draw surface, including enamel, metals, insulated cable and light.
"""
from array import array
from math import cos, sin, sqrt, pi, tau
from pathlib import Path
import struct

import bmesh
import bpy
from mathutils import Vector as V, Matrix, Quaternion
from mathutils.bvhtree import BVHTree

X, Y, Z = (V(a) for a in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
ID = Matrix.Identity(3)
SIDES = (-1, 1)


def turn(axis, angle):
    return Quaternion(axis, angle).to_matrix()


def vector(first, second, t):
    return V(first).lerp(V(second), t)


def finish(rgb, metal=0, rough=.62, emit=0):
    return (*(v / 255 for v in bytes.fromhex(rgb)), emit, metal, rough)


# A nickel surface and a brass surface erode differently from painted iron.
GUN = finish("504e47", .82, .58)
IRON = finish("84817a", .78, .43)
NICKEL = finish("c2bfb0", .77, .31)
BRASS = finish("d3a868", .74, .41)
BRONZE = finish("926444", .78, .53)
BLACK = finish("161919", .10, .54)
PITCH = finish("0c100e", .02, .87)
PAINT = finish("365054", .19, .40)
WAX = finish("d2c49c", .05, .39)
OXIDE = finish("86381e", .23, .53)
RED = finish("842f21", .3, .46)
LIGHT = finish("ffcc88", .01, .24, .69)
PEARL = finish("f1e2bb", .14, .26, .12)
INK = finish("32251f", 0, .74)
CORD = finish("332920", .08, .68)
VERDIGRIS = finish("487061", .32, .62)
FONT = None


def _samples(count):
    for i in range(count):
        z = (i + .5) * 2 / count - 1
        radius = sqrt(1 - z * z)
        yield V((cos(i * 2.399963) * radius, sin(i * 2.399963) * radius, z))


class Casting:
    def __init__(self):
        self.model = bmesh.new()
        self.finishes = {}
        self.parts = []
        self.position = V()
        self.axes = ID

    def frame(self, point=(0, 0, 0), axes=ID):
        self.position = V(point)
        self.axes = axes

    def _add(self, make, tone, pos, axes, tier, bevel=0, segments=1):
        mat = tone, tier
        if mat not in self.finishes:
            self.finishes[mat] = len(self.parts)
            self.parts.append(mat)
        mesh = bmesh.new()
        make(mesh)
        if bevel:
            bmesh.ops.bevel(mesh, geom=[*mesh.verts, *mesh.edges], offset=bevel,
                            segments=segments, profile=.5, clamp_overlap=True, affect='EDGES')
        bmesh.ops.transform(mesh, matrix=(self.axes @ axes).to_4x4(), verts=mesh.verts[:])
        bmesh.ops.translate(mesh, vec=self.position + self.axes @ V(pos), verts=mesh.verts[:])
        piece = bpy.data.meshes.new("cast")
        for face in mesh.faces:
            face.material_index = self.finishes[mat]
            face.smooth = True
        mesh.to_mesh(piece)
        self.model.from_mesh(piece)
        bpy.data.meshes.remove(piece)
        mesh.free()

    def box(self, tone, pos, size, bevel=0, axes=ID, tier=0, segments=1):
        def cube(m):
            bmesh.ops.create_cube(m, size=1, matrix=Matrix.Diagonal((*size, 1)))
        self._add(cube, tone, pos, axes, tier, bevel, segments)

    def strip(self, tone, inner, outer, depth, bevel=0, tier=0):
        """Solid between two paired edge loops. The depth vector runs from
        the back of each facet to its front, in the current casting frame."""
        if len(inner)!=len(outer) or len(inner)<2:
            raise ValueError("two corresponding polylines required")
        d = V(depth)*.5
        def sweep(m):
            previous = []
            for a,b in zip(inner,outer):
                ring = [m.verts.new(p) for p in (V(a)-d, V(b)-d, V(b)+d, V(a)+d)]
                if previous:
                    for i in range(4):
                        m.faces.new((previous[i-1],previous[i],ring[i],ring[i-1]))
                else:
                    m.faces.new(ring[::-1])
                previous = ring
            m.faces.new(previous)
            bmesh.ops.recalc_face_normals(m,faces=m.faces[:])
        self._add(sweep,tone,V(),ID,tier,bevel)

    def lathe(self, tone, pos, profile, axis=Z, steps=32, tier=0, closed=False):
        """Profile (radius, offset along axis), back to front. Return on
        the inside for hollow sections, e.g. a flanged pipe or basin."""
        def spin(m):
            rows = [[m.verts.new((cos(tau*i/steps)*r, sin(tau*i/steps)*r, z))
                     for i in range(steps)] for r, z in profile]
            for first, last in zip(rows, rows[1:] + (rows[:1] if closed else [])):
                for i in range(steps):
                    m.faces.new((first[i-1], first[i], last[i], last[i-1]))
            if not closed:
                m.faces.new(rows[0][::-1])
                m.faces.new(rows[-1])
        self._add(spin, tone, pos, Z.rotation_difference(axis).to_matrix(), tier)

    def rod(self, tone, start, end, r, steps=10, tier=0, bevel=0):
        a, b = V(start), V(end)
        h = (b-a).length/2
        section = [(r, -h), (r, h)]
        if bevel:
            section = [(r-bevel, -h), (r, -h+bevel), (r, h-bevel), (r-bevel, h)]
        self.lathe(tone, (a+b)/2, section, (b-a).normalized(), steps, tier)

    def ring(self, tone, center, radius, thickness, axis=Z, steps=40, sides=8, tier=0):
        profile = [(radius+thickness*cos(tau*i/sides), thickness*sin(tau*i/sides))
                   for i in range(sides)]
        self.lathe(tone, center, profile, axis, steps, tier, True)

    def curve(self, tone, points, radius, steps=7, sides=8, tier=1):
        # Smooth cubic tube with parallel-transported cross sections.
        a, b, c, d = map(V, points)
        def tube(m):
            prev, normal = [], (b-a).normalized().orthogonal().normalized()
            for i in range(steps+1):
                t = i/steps
                s = 1-t
                pos = a*(s**3)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t**3)
                tangent = ((b-a)*(s*s)+(c-b)*(2*s*t)+(d-c)*(t*t)).normalized()
                side = tangent.cross(normal).normalized()
                normal = side.cross(tangent)
                row = [m.verts.new(pos + (normal*cos(tau*j/sides)+side*sin(tau*j/sides))*radius)
                       for j in range(sides)]
                if prev:
                    for j in range(sides):
                        m.faces.new((prev[j-1], prev[j], row[j], row[j-1]))
                else:
                    m.faces.new(row[::-1])
                prev = row
            m.faces.new(prev)
        self._add(tube, tone, V(), ID, tier)

    def text(self, tone, point, value, height, axes=ID, tier=2):
        """Flush enamel lettering. One face, no dynamic font atlas."""
        global FONT
        if FONT is None:
            FONT = bpy.data.fonts.load(str(Path("game/assets/fonts/ObservanceSerif.ttf").resolve()))
        curve = bpy.data.curves.new("legend", 'FONT')
        curve.body = value
        curve.font = FONT
        curve.align_x = 'CENTER'
        curve.align_y = 'CENTER'
        curve.resolution_u = 3
        curve.size = height*1.52
        curve.fill_mode = 'FRONT'
        obj = bpy.data.objects.new("legend", curve)
        bpy.context.collection.objects.link(obj)
        mesh = obj.to_mesh()
        self._add(lambda m: m.from_mesh(mesh), tone, point, axes, tier)
        obj.to_mesh_clear()
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.curves.remove(curve)

    def bolt(self, pos, r=.033, axis=Z, tone=IRON, tier=2):
        p = V(pos)
        self.rod(tone, p-axis*.009, p+axis*r*.65, r, 6, tier, r*.12)

    def save(self, path, radius=.38):
        model = self.model
        bmesh.ops.triangulate(model, faces=model.faces[:], quad_method='FIXED')
        model.normal_update()
        for edge in model.edges:
            edge.smooth = edge.is_manifold and edge.calc_face_angle(2) < .75
        geo = bpy.data.meshes.new(path.stem)
        model.to_mesh(geo)
        model.free()
        geo.update()
        coords = [v.co.copy() for v in geo.vertices]
        tree = BVHTree.FromPolygons(coords, [p.vertices[:] for p in geo.polygons], all_triangles=True)
        rays = tuple(_samples(28))
        # Near-field visibility is baked per corner on the entire assembled
        # model. Rounded rims stay bright. Under lips and bolts collect dirt.
        def visibility(point, normal):
            covered, total = 0., 0.
            start = point + normal*.0015
            for ray in rays:
                value = ray.dot(normal)
                if value < .01:
                    continue
                total += value
                distance = tree.ray_cast(start, ray, radius)[3]
                if distance is not None:
                    covered += value*(1-distance/radius)**2
            return 1-.70*covered/max(.01, total)
        attrs = array('f')
        levels = [array('I') for _ in range(3)]
        seen, occlusion = {}, {}
        normals = geo.corner_normals
        for face in geo.polygons:
            tone, tier = self.parts[face.material_index]
            n = face.normal
            if face.area < 1e-11:
                continue
            axis = max(range(3), key=lambda k: abs(n[k]))
            a, b = [(Z, Y), (X, Z), (X, Y)][axis]
            if n.dot(a.cross(b)) < 0:
                a = -a
            # Godot front faces wind clockwise, Blender is counterclockwise.
            for loop in reversed(face.loop_indices):
                vi = geo.loops[loop].vertex_index
                normal = normals[loop].vector
                ref = vi, normal[:]
                key = ref, a[:], b[:]
                if key not in seen:
                    seen[key] = len(seen)
                    pos = coords[vi]
                    if ref not in occlusion:
                        occlusion[ref] = visibility(pos, normal)
                    light = occlusion[ref]
                    tangent = (a - normal*normal.dot(a)).normalized()
                    attrs.extend((*pos, *normal, *tangent, 1., pos.dot(a), pos.dot(b),
                                  tone[0]*light, tone[1]*light, tone[2]*light, *tone[3:]))
                levels[tier].append(seen[key])
        path.parent.mkdir(exist_ok=True, parents=True)
        with path.open('wb') as file:
            file.write(struct.pack('<4I', len(seen), *(len(l) for l in levels)))
            attrs.tofile(file)
            for level in levels:
                level.tofile(file)
        print(path.stem, len(seen), "vertices,", [len(level)//3 for level in levels],
              "triangles by tier", flush=True)
        bpy.data.meshes.remove(geo)
