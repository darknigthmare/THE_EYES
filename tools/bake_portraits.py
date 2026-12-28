"""Bake only the eight heads, in skull space. Requires NumPy and SciPy.

Pass the data directory of the pinned CC0 MakeHuman assets, then a temporary
output path. Run tools/pack_portraits.gd on that file. No network or Python
dependency is needed to play, edit, or export the checked-in portraits.

From the project root with Godot 4.7.2, NumPy 2.3.5 and SciPy 1.17.0, use
the MakeHuman checkout specified in THIRD_PARTY_NOTICES.md as $SOURCE.

    python3 tools/bake_portraits.py "$SOURCE/makehuman/data" /tmp/portraits.bin
    godot --headless --path game --script "$PWD/tools/pack_portraits.gd" -- /tmp/portraits.bin
    godot --headless --path game --script res://tests/test_anatomy.gd
"""
from collections import defaultdict
from pathlib import Path
import struct
import sys

import numpy as np
from scipy.spatial import cKDTree

# Portrait order matches survivor_rig.gd. Dimensions below are millimetres.
# Shape blend, age blend, jaw width, complexion, hair, iris, parting.
ROSTER = [
    ((.70, .25, .05), .20, .95, "bc896c", "35251e", "567168", -.52),
    ((.62, .08, .30), .27, 1.06, "985e42", "211a18", "78542e", .10),
    ((.12, .08, .80), .10, .96, "784735", "231916", "523723", .27),
    ((.81, .14, .05), .46, 1.03, "c89279", "533a31", "688386", .65),
    ((.61, .10, .29), .36, 1.11, "a96d51", "302821", "886544", .24),
    ((.90, .09, .01), .47, 1.0, "bd8561", "695340", "526d71", -.2),
    ((.14, .16, .70), .26, 1.08, "845539", "30231d", "503723", -.16),
    ((.65, .31, .04), .72, 1., "ac785b", "595149", "596957", .50),
]


def read_base(data):
    groups = defaultdict(list)
    vertices = []
    with (data / '3dobjs/base.obj').open() as source:
        for line in source:
            words = line.split()
            if not words:
                continue
            if words[0] == 'v':
                vertices.append(words[1:4])
            elif words[0] == 'g':
                group = words[1]
            elif words[0] == 'f':
                groups[group].append([int(k.split('/')[0])-1 for k in words[1:]])
    neutral = np.array(vertices, dtype=float)
    shapes = {}
    for sex in ['female', 'male']:
        for age in ['young', 'old']:
            for key in ['caucasian', 'asian', 'african']:
                shape = neutral.copy()
                delta = np.loadtxt(data / f'targets/macrodetails/{key}-{sex}-{age}.target')
                shape[delta[:, 0].astype(int)] += delta[:, 1:]
                shapes[key, age, sex] = shape
    return groups, shapes


def smooth(start, end, x):
    u = np.clip((x-start)/(end-start), 0., 1.)
    return u*u*(3.-2.*u)


def normals(v, f):
    a, b, c = v[f].transpose((1, 0, 2))
    n = np.cross(b-a, c-a)
    out = np.zeros_like(v)
    for indices in f.T:
        np.add.at(out, indices, n)
    return out / np.maximum(1e-10, np.linalg.norm(out, axis=1, keepdims=True))


def triangles(quads):
    return quads[:, [0, 1, 2, 0, 2, 3]].reshape(-1, 3)


def grid(h, w):
    rows = (np.arange(h-1)*w)[:, None]+np.arange(w-1)
    return triangles(rows.reshape(-1, 1)+np.array([0, 1, 1+w, w]))


def refine(v, f):
    """Project shared midpoints towards the two tangent planes in close-ups.

    Keep the lip, eye and neck borders welded. Damp the displacement at
    hard creases where smoothing the two sides together would close a fold.
    """
    pairs = f[:, [0, 1, 1, 2, 2, 0]].reshape(-1, 2)
    edges, ids = np.unique(np.sort(pairs, axis=1), axis=0, return_inverse=True)
    a, b = v[edges].transpose((1, 0, 2))
    na, nb = normals(v, f)[edges].transpose((1, 0, 2))
    tangent = (b-a)*.5
    bulge = ((tangent*nb).sum(1)[:, None]*nb - (tangent*na).sum(1)[:, None]*na)
    bulge *= smooth(.14, .8, (na*nb).sum(1))[:, None]*.22
    mid = .5*(a+b)+bulge
    corners = np.column_stack((f, ids.reshape(-1, 3)+len(v)))
    sub = corners[:, [0, 3, 5, 3, 1, 4, 5, 4, 2, 3, 4, 5]].reshape(-1, 3)
    return np.vstack((v, mid)), sub


def rgb(code):
    return np.array(list(bytes.fromhex(code)), dtype=float)/255.


def reduce_mesh(v, f, cell):
    # Cluster only at distance. Keep one winding and discard degenerate faces.
    _, ids, counts = np.unique(np.rint(v/cell), axis=0, return_inverse=True, return_counts=True)
    ids = ids.ravel()
    points = np.zeros((len(counts), 3))
    np.add.at(points, ids, v)
    faces = ids[f]
    valid = np.all(faces != np.roll(faces, 1, axis=1), axis=1)
    faces = faces[valid]
    order, count = np.unique(np.sort(faces, axis=1), axis=0, return_index=True, return_counts=True)[1:]
    return points/counts[:, None], faces[order[count == 1]]


class Portrait:
    def __init__(self, index, groups, shapes):
        self.id = index
        mix, age, jaw, skin, hair, iris, self.part = ROSTER[index]
        self.skin, self.hair, self.iris = map(rgb, (skin, hair, iris))
        weights = zip(['caucasian', 'asian', 'african'], mix)
        sex = "male" if index >= 4 else "female"
        v = sum((shapes[k, 'young', sex]*(1-age) + shapes[k, 'old', sex]*age)*w for k, w in weights)
        eyes = v[groups['joint-l-eye']].mean((0, 1))
        v = (v-[0, eyes[1], eyes[2]])*[-100., 100., -100.] + [0, 9, -78]
        self.eye = abs(v[groups['joint-l-eye']].mean((0, 1))[0])
        self.mouth = v[493, 1]
        self.lips = v[493, 2]
        f = np.array(groups['body'])
        f = f[v[f, 1].min(axis=1) > -156.]
        selected, indices = np.unique(f, return_inverse=True)
        self.faces = triangles(indices.reshape(f.shape))
        self.v = v[selected]
        self.v[:, 0] *= 1+(jaw-1)*smooth(-20, -86, self.v[:, 1])
        self.v[:, 0] += .87*np.sin(.048*self.v[:, 1]+index)*smooth(-72, -102, self.v[:, 2])
        # Blend the base of the neck into the collar. Keep all geometry
        # below the collar inside the coat, also on the wider builds.
        x, y, z = self.v.T
        fade = smooth(-95., -127., y)
        relative = np.hypot(x, z-16.)
        squeeze = 1.-fade*np.maximum(0., 1.-54./np.maximum(54., relative))
        self.v[:, 0] *= squeeze
        self.v[:, 2] = 16.+(z-16.)*squeeze

    def add(self, v, f, uv, color, surface, joint=0, weight=1., n=None):
        size = len(v)
        if n is None:
            n = normals(v, f)
        layer = np.broadcast_to(surface, (size, 1))
        rgba = np.c_[np.broadcast_to(color, (size, 3)), layer]
        binding = np.column_stack((np.broadcast_to(joint, size), np.broadcast_to(weight, size)))
        coords = np.column_stack((v*.001, n, uv, rgba, binding))
        assert np.isfinite(coords).all()
        self.parts.append(coords)
        self.tris.append(f[:, [0, 2, 1]]+self.total)  # clockwise in Godot
        self.total += size

    def face(self, lod):
        v, f = self.v, self.faces
        if lod:
            v, f = reduce_mesh(v, f, (0, 3.8, 11.5)[lod])
        else:
            v, f = refine(v, f)
        n = normals(v, f)
        # Mild cavity shading on folds and the backs of the ears.
        dist, neighbours = cKDTree(v).query(v, k=15)
        rays = v[neighbours[:, 1:]]-v[:, None]
        above = np.einsum('ijk,ik->ij', rays, n)
        occlusion = np.maximum(0., above/np.maximum(dist[:, 1:], .001)-.012).mean(axis=1)
        x, y, z = v.T
        ax = np.abs(x)
        front = smooth(-43, -81, z)
        dx = ax-self.eye
        dy = y-8.
        shadow = np.exp(-(dx/21.)**2 - (dy/11.)**2)*front
        cheek = np.exp(-((ax-42)/22.)**2 - ((y+15.)/14.)**2)*front
        blush = cheek + .72*np.exp(-(x/15.)**2 - ((y+22.)/12.)**2)*front
        tone = self.skin*(1.-np.minimum(.5, 1.35*occlusion[:, None]))
        tone *= 1.-shadow[:, None]*[.24, .33, .29]
        tone *= 1.+blush[:, None]*[.06, -.06, -.055]
        nostril = np.exp(-((ax-9.)/5.5)**2-((y+29.)/3.5)**2)*smooth(-98, -112, z)
        tone *= 1-.64*nostril[:, None]
        my = y-self.mouth-0.7*np.sin(ax*.4)
        width = smooth(27., 14., ax)
        lip = smooth(11., 5., abs(my)+ax*.19)*smooth(-85., self.lips, z)*width
        tone *= 1.+lip[:, None]*[.015, -.31, -.21]
        fold = smooth(2.4, .2, abs(my))*smooth(24., 13., ax)*front
        tone *= 1-.30*fold[:, None]
        # Only the mucosa facing inwards borders the mouth cavity. A hard
        # depth cut also blackens the outer cheeks on narrower faces.
        inside = smooth(15., 4., abs(my))*smooth(22., 14., ax)*front
        inside *= smooth(-.15, .55, n[:, 2])
        tone *= 1.-inside[:, None]*[.63, .78, .76]
        chin = smooth(-32., -96., y)*smooth(-64., -30., z)
        tone *= 1.-chin[:, None]*.22
        # Subtle mauve lower lid and a broken lash line.
        lash = np.exp(-((dy-4.1)/2.3)**2)*smooth(16., 9., abs(dx))*front
        tone *= 1.-lash[:, None]*[.37, .44, .42]
        if self.id >= 4:
            beard = smooth(-20, -68, y)*smooth(30, -57, z)*(1-lip)
            tone *= 1.-beard[:, None]*[.28, .23, .17]
        # One moving influence and the rigid head suffice for each vertex.
        lid = smooth(18., 11., abs(dx))*smooth(11., 6., abs(dy))*smooth(-78., -89., z)
        arch = smooth(25., 11., abs(dx))*smooth(22., 3., abs(y-28.))*front
        jaw = smooth(1., -2., my)*smooth(38., -36., z)*smooth(58., 26., ax)
        neck = smooth(-35., -111., y)*smooth(-76., -29., z)
        corner = np.exp(-((ax-19.)/12.)**2 - (my/11.)**2)*front
        jaw *= 1.-corner
        weights = np.stack((lid, arch, jaw, neck, corner))
        part = np.argmax(weights, axis=0)
        bone = np.choose(part, [1+(x > 0).astype(int), 3+(x > 0).astype(int), 5, 8, 9+(x > 0).astype(int)])
        uv = np.column_stack((x, y))*.005
        self.add(v, f, uv, np.clip(tone, .01, 1.), .10, bone, weights.max(axis=0), n)

    def filaments(self):
        # Individual brows and upper lashes. Fit roots to the wearer's
        # own skin and attach them to the same moving pivots as the lids.
        rng = np.random.default_rng(8143+self.id)
        front = self.v[(self.v[:, 2] < -56.) & (self.v[:, 1] > 4.)]
        tree = cKDTree(front[:, :2])
        for side in (-1, 1):
            for brow in (True, False):
                count = 94 if brow else 36
                t = np.linspace(0., 1., 5)[None]
                along = (np.arange(count)[:, None]+rng.random((count, 1)))/count
                if brow:
                    x = 10.+41.*along
                    arc = (x-32.)*.046
                    y = 28.-6.4*arc*arc+2.25*arc+1.7*np.cos(self.id)
                    y += rng.uniform(-3., 1.65, (count, 1))*(1.16-.37*along)
                    length = rng.uniform(2.4, 5.2, (count, 1))
                    u = x+t*length*(.5+.6*along)
                    w = y+t*length*(.93-1.42*along)+.73*np.sin(t*np.pi)
                    width = .20
                else:
                    dx = -10.3+21.6*along
                    x = self.eye+dx
                    y = 12.26-.029*dx*dx+.089*dx
                    length = rng.uniform(2.4, 4.7, (count, 1))*(.45+.84*along)
                    u = x+t*length*(along-.19)
                    w = y+length*t*(.26+.54*t)
                    width = .159
                d, idx = tree.query(np.column_stack((side*u.ravel(), w.ravel())), k=6)
                proximity = 1./(.2+d*d)
                z = ((front[idx, 2]*proximity).sum(1)/proximity.sum(1)).reshape(u.shape)
                if brow:
                    z = z+.48-1.54*np.sin(t*2.35)
                else:
                    z = z[:, :1]+.63-length*t*1.12
                path = np.stack((side*u, w, z), axis=-1)
                radius = width*rng.uniform(.67, 1.27, (count, 1))*(1.-.94*t)
                self.locks(path, np.array([0., .54, -1.]), radius, 3,
                           rng.uniform(.68, 1.52, count), joint=(3 if brow else 1)+int(side > 0))

    def pupils(self, lod):
        h, w = [(20, 32), (11, 16), (6, 9)][lod]
        # Ocular axes point along -Z. Keep the convex cornea in front of the iris.
        t, a = np.mgrid[.002:2.08:complex(h), 0:2*np.pi:complex(w)]
        n = np.stack((np.sin(t)*np.cos(a), np.sin(t)*np.sin(a), -np.cos(t)), -1).reshape(-1, 3)
        f = grid(h, w)
        for side in (-1, 1):
            v = n*[14.95, 14.45, 15.15]
            v[:, 2] -= .68*smooth(7., 1.2, np.linalg.norm(v[:, :2], axis=1))
            self.add(v+[self.eye*side, 8.6, -78.], f, v[:, :2]/6., self.iris, .30, 6+int(side > 0), n=n)

    def locks(self, path, outward, radius, sides, shade, twist=0., joint=None):
        """Close a bundle of swept locks around a path on the scalp."""
        count, height, _ = path.shape
        def unit(v):
            return v / np.maximum(1e-8, np.linalg.norm(v, axis=-1, keepdims=True))
        tangent = unit(np.gradient(path, axis=1))
        across = unit(np.cross(tangent, outward))
        outward = np.cross(across, tangent)
        t, a = np.mgrid[0.:1.:complex(height), -np.pi:np.pi:complex(sides+1)]
        angle = a + t*twist
        surface = outward[:, :, None]*np.cos(angle)[..., None] + across[:, :, None]*np.sin(angle)[..., None]
        offsets = np.asarray(radius).reshape(count, height, 1, 1)*surface
        positions = path[:, :, None] + offsets
        uv = np.broadcast_to(np.stack((a*.42, t), -1), positions.shape[:-1]+(2,))
        tone = (self.hair * shade.reshape(-1, 1))[:, None, None] * (1.-.24*t[..., None])
        block = grid(height, sides+1)
        faces = block[None] + np.arange(count)[:, None, None]*height*(sides+1)
        weight = 1.
        if joint is None:
            # One side per lock. Splitting a strand at the parting opens
            # cracks as the two sides react to a sudden change of direction.
            joint = np.repeat(11+(path[:, -1, 0] > 0), height*(sides+1))
            weight = np.tile(.68*smooth(.28, 1., t).ravel(), count)
        self.add(positions.reshape(-1, 3), faces.reshape(-1, 3), uv.reshape(-1, 2),
                 tone.reshape(-1, 3), .56, joint, weight, surface.reshape(-1, 3))

    def scalp(self, lod):
        # Trace ribbons across the actual scalp. Use a smoothed radius field
        # so swept hair groups clear the skin without inheriting ear shapes.
        centre = np.array([0., 18., -6.])
        size = np.array([74., 103., 97.])
        p = self.v
        keep = (p[:, 1] > -53.) & ((p[:, 1] > 28.) | (p[:, 2] > -48.))
        keep &= (np.abs(p[:, 0]) < 72) | (p[:, 1] > 24)
        keep &= ~((np.abs(p[:, 0]) > 63) & (p[:, 1] < 21) & (np.abs(p[:, 2]) < 23))
        unit = (p[keep]-centre)/size
        scalp_radius = np.linalg.norm(unit, axis=1)
        tree = cKDTree(unit/scalp_radius[:, None])
        braided = self.id == 1
        cropped = self.id in [0, 4, 5, 6, 7]
        part = self.part
        short = self.id in [4, 6]
        top = (15., 4., 13., 15., 2., 18., 5., 7.)[self.id]
        recede = (0., 4., 1., 5., 9., 13., 3., 19.)[self.id]
        locks = 22 if braided else (32 if cropped else 35)
        h, w = [(28, locks*6+1), (12, locks*3+1), (8, 24)][lod]
        length, u = np.mgrid[0.:1.:complex(h), -.5:.5:complex(w)]
        phase = 2*np.pi*u
        def ribbons(a, t, lift, strand):
            hairline = np.interp(abs(a), [0., .45, .78, 1.04, 1.2, 1.52, 1.98, 2.4, np.pi],
                                 [63., 65., 55., 44., 4., 24., -12., -35., -46.])
            hairline += (recede+6.*np.cos(a*4+part))*smooth(1.6, .05, abs(a))
            hairline += 2.*np.sin(a*19.)+1.6*np.cos(a*48.+self.id)
            if short:
                hairline += 15.*smooth(.9, 1.65, abs(a))
            if self.id in [5, 7]:
                hairline += smooth(.02, .7, abs(a))*smooth(1.7, .8, abs(a))*10.
            polar = np.arccos((hairline-centre[1])/size[1])
            theta = np.maximum(.001, polar*t)
            comb = a-(1-t)*(.7*np.sin(a-part)+part)
            if braided:
                comb += .085*np.sin(t*7.+a*.5)*np.sin(a)
            normal = np.stack((np.sin(theta)*np.sin(comb), np.cos(theta),
                              -np.sin(theta)*np.cos(comb)), -1).reshape(-1, 3)
            d, i = tree.query(normal, k=8)
            weights = np.exp(-48.*d*d)+1e-10
            r = np.sum(scalp_radius[i]*weights, axis=1)/np.sum(weights, axis=1)
            offset = 4.+top*(1.-t**2)*.94+lift
            if short:
                offset = 1.9+(offset-4.)*smooth(1., .50, t)
            if self.id == 5:
                offset += 9.*np.exp(-((a+.5)/.83)**2)*np.sin(np.pi*t)
            offset += strand*(.46 if short else .91)
            v = centre+normal*(r[:, None]*size+np.asarray(offset).reshape(-1, 1))
            return v, normal
        locks_uv = u*locks
        wave = np.cos(locks_uv*2*np.pi+.35*np.sin(length*12.+phase))
        if braided:
            wave *= 1.3+np.sin(length*60.+locks_uv*4.)
        if self.id in [2, 6]:
            wave = 1.55*np.sin(phase*28.+length*11.)*np.cos(length*45.+phase*6.)
        base, n = ribbons(phase, length, 0, wave)
        shade = .95+.12*wave+.14*np.sin(phase*7+length*2)+.052*np.cos(phase*26-length*5)
        roots = smooth(.92, 1., length)
        color = self.hair*shade.reshape(-1, 1) + roots.reshape(-1, 1)*.025
        if short:
            fade = smooth(.5, 1., length).reshape(-1, 1)*.55
            color = color*(1.-fade) + .57*self.skin*fade
        self.add(base, grid(h, w), np.c_[locks_uv.ravel(), length.ravel()], color, .56,
                 n=.73*n+.27*normals(base, grid(h, w)))
        rng = np.random.default_rng(4130+self.id)
        if braided:
            # Three wound strands to a row, with the channels visible from
            # the temples all the way to the knot at the back.
            count, k, sides = [(19, 40, 4), (19, 21, 4), (19, 8, 3)][lod]
            fibres = 3 if lod == 0 else 1
            azimuth = np.linspace(-np.pi, np.pi, count, endpoint=False)
            t = np.linspace(.075, .99, k)
            angle = np.repeat(azimuth, fibres)[:, None] + t*.06
            twist = np.arange(count*fibres)[:, None]*2.*np.pi/3.+t*48.
            if fibres > 1:
                angle = angle + .049*np.sin(twist)
            length = t*np.ones_like(angle)
            v, n = ribbons(angle, length, 1.5+1.23*np.cos(twist), 0.)
            scale = (.92 - .84*smooth(.85,1.,t))*smooth(0.,.34,t)
            radius = np.ones_like(angle)*scale*(3.25 if fibres > 1 else 5.2)
            self.locks(v.reshape(-1,k,3), n.reshape(-1,k,3), radius, sides, rng.uniform(.72,1.42,len(angle)))
        if self.id in [2, 6] and lod < 2:
            # Each curl is a short arc with its tips set back into the scalp.
            count, k, sides = [(300, 8, 4), (108, 6, 3)][lod]
            a = rng.uniform(-np.pi, np.pi, size=(count,1))
            b = .13+.83*np.sqrt(rng.random((count,1)))
            t = np.linspace(0.,1.,k)
            phase = rng.random((count,1))*np.pi + t*np.pi*1.67
            scale = rng.uniform(.52,1.3,size=(count,1))*(1. if self.id == 2 else .48)
            angle = a + np.sin(phase)*.1*scale
            length = b + .06*np.cos(phase)*scale
            lift = scale*(14.*np.sin(np.pi*t)-3.)
            v, n = ribbons(angle, length, lift, 0.)
            self.locks(v.reshape(-1,k,3), n.reshape(-1,k,3),
                       (2.8+1.62*np.sin(np.pi*t))*scale, sides, rng.uniform(.61,1.33,count))
        if self.id in [0, 3, 5, 7]:
            # Vary the part, temple length and the sweep of the fringe.
            count, k, sides = [(42, 17, 5), (24, 10, 4), (10, 7, 3)][lod]
            t = np.linspace(0.,1.,k)
            a = rng.uniform(-1.3,1.3, size=(count,1))
            flow = {0:-.61, 3:.65, 5:-.78, 7:.37}[self.id]
            end = {0:1.13, 3:1.03, 5:.94, 7:.98}[self.id]
            fall = rng.uniform(-.11,.06,size=(count,1))
            angle = a + flow*t**1.66 + .061*np.sin(t*7.+a*4.)
            length = .31+(end+fall-.31)*t
            lift = rng.uniform(4.,12.,size=(count,1))*np.sin(t*np.pi)
            v, n = ribbons(angle, length, lift, 0.)
            radius = rng.uniform(2.4,6.1,size=(count,1))*np.maximum(.05,np.sin(t*np.pi))**.61
            self.locks(v.reshape(-1,k,3), n.reshape(-1,k,3), radius, sides,
                       rng.uniform(.71,1.42,count), twist=.88)
        if lod < 2 and not short:
            # Tapered flyaways break up the hairline, especially at the temples.
            k = 13 if lod == 0 else 8
            for j in range((38 if lod == 0 else 14) if self.id != 1 else 11):
                a = rng.uniform(-2.2, 2.2)
                flow = np.sign(a-part)*rng.uniform(.016, .16)
                tail = rng.uniform(.9, 1.11 if self.id not in [1,5,7] else 1.02)
                if self.id == 0 and abs(a) < 1:
                    tail += .22*rng.random()
                    flow -= .25
                if self.id == 3 and -.78 < a < .1:
                    tail += .23*(.5+.5*np.cos(a*4.))
                    flow += .3
                if self.id in [1, 2] and 1.01 < abs(a) < 1.23:
                    tail += .21*rng.random()
                t, width = np.mgrid[0.:1.:complex(k), -1:1:3j]
                s = a + t*t*flow + width*(.004+.044*(1.-t))
                s += np.sin(t*12.+j)*.021*t
                v, n = ribbons(s, .56+t*(tail-.56), .7+2.6*np.sin(t*np.pi), (1.-abs(width))*1.6)
                tone = self.hair*rng.uniform(.8, 1.6)
                self.add(v, grid(k, 3), np.c_[width.ravel()*.32, t.ravel()], tone, .56,
                         11+int(a > 0), smooth(.12, 1., t.ravel()), n)
        if lod == 0:
            # Fine wisps over the silhouette and a few damp strands down
            # the temples. No transparent cards or alpha sorting.
            count, k = (84 if short else 160), 11
            a = rng.uniform(-np.pi, np.pi, (count, 1))
            t = np.linspace(0., 1., k)
            bend = rng.uniform(-.11, .13, (count, 1))
            theta = a+t*bend+.021*np.sin(t*7.+a*4.)
            length = .38+t*rng.uniform(.48, .655 if short else .718, (count, 1))
            lift = rng.uniform(1., 6., (count, 1))*np.sin(t*2.7)+.75
            v, n = ribbons(theta, length, lift, 0.)
            radius = rng.uniform(.22, .58, (count, 1))*(1.-t*.94)
            self.locks(v.reshape(-1, k, 3), n.reshape(-1, k, 3), radius, 3, rng.uniform(.7, 1.7, count))
        if self.id in [1, 2, 3]:
            # Bound hair, held well behind the collar.
            h, w = [(20, 38), (11, 24), (6, 10)][lod]
            t, a = np.mgrid[.001:np.pi-.001:complex(h), -np.pi:np.pi:complex(w)]
            shape = np.stack((np.sin(t)*np.sin(a), np.cos(t), -np.sin(t)*np.cos(a)), -1)
            centre = np.array([0., 50., 94.]) if self.id != 2 else np.array([0., 99., 67.])
            volume = (1.+.048*np.cos(a*12.+t*9.))[:, :, None]
            if self.id == 2:
                volume += (.054*np.sin(a*23.+t*9)*np.cos(t*17))[...,None]
            v = centre+shape*volume*([60., 55., 51.] if self.id == 2 else [45., 43., 42.])
            self.add(v.reshape(-1, 3), grid(h, w), np.c_[((a+t*.78)*2).ravel(), t.ravel()], self.hair, .56, 13)

    def bake(self, stream, lod):
        self.parts, self.tris, self.total = [], [], 0
        self.face(lod)
        self.pupils(lod)
        if lod == 0:
            self.filaments()
        self.scalp(lod)
        points = np.concatenate(self.parts).astype('<f4')
        faces = np.concatenate(self.tris).astype('<i4')
        stream.write(struct.pack('<II', len(points), faces.size))
        stream.write(points.tobytes())
        stream.write(faces.tobytes())
        return len(faces)


if __name__ == '__main__':
    source = read_base(Path(sys.argv[1]))
    with open(sys.argv[2], 'wb') as stream:
        for identity in range(len(ROSTER)):
            portrait = Portrait(identity, *source)
            print(identity, [portrait.bake(stream, lod) for lod in range(3)])
