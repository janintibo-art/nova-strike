"""Génère les modèles 3D de Nova Strike avec Blender et les exporte en .glb.

Utilisation (Blender 4.x ou 5.x) :
    blender --background --python tools/blender/make_models.py

ou avec le module Python bpy :
    python tools/blender/make_models.py

Convention : le nez des vaisseaux pointe vers +Y dans Blender,
ce qui donne -Z (l'avant) dans Godot après export glTF.
"""
import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "models"))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, metallic=0.6, roughness=0.35, emission=None, strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat


def assign(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def shade(obj, smooth=False):
    for p in obj.data.polygons:
        p.use_smooth = smooth


def cube(name, loc, scale, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    assign(o, mat)
    return o


def cone(name, loc, r1, r2, depth, mat, rot=(0, 0, 0), verts=16, smooth=True):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    assign(o, mat)
    shade(o, smooth)
    return o


def cyl(name, loc, r, depth, mat, rot=(0, 0, 0), verts=16, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    assign(o, mat)
    shade(o, smooth)
    return o


def sphere(name, loc, r, mat, scale=(1, 1, 1), smooth=True, seg=24, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    assign(o, mat)
    shade(o, smooth)
    return o


def wedge(name, pts_top, thickness, mat):
    """Aile plate à partir d'un contour 2D (x, y)."""
    mesh = bpy.data.meshes.new(name)
    n = len(pts_top)
    verts = [(x, y, thickness / 2) for x, y in pts_top] + [(x, y * 0.98, -thickness / 2) for x, y in pts_top]
    faces = [list(range(n)), list(reversed(range(n, 2 * n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, i + n, j + n, j])
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    assign(o, mat)
    return o


def mirror_x(obj):
    m = obj.modifiers.new("mirror", "MIRROR")
    m.use_axis[0] = True
    return obj


def bevel(obj, w=0.03):
    m = obj.modifiers.new("bevel", "BEVEL")
    m.width = w
    m.segments = 2
    return obj


def export(name):
    for o in bpy.context.scene.objects:
        o.select_set(True)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, use_selection=False)
    print("export:", path)


# ---------------------------------------------------------------- vaisseau joueur
def make_player():
    reset()
    hull = material("coque", (0.85, 0.88, 0.94), 0.45, 0.38)
    dark = material("sombre", (0.16, 0.18, 0.24), 0.5, 0.45)
    accent = material("accent", (0.05, 0.45, 1.0), 0.5, 0.3, (0.1, 0.5, 1.0), 2.0)
    glass = material("cockpit", (0.02, 0.15, 0.25), 0.9, 0.05, (0.2, 0.8, 1.0), 1.2)
    engine = material("reacteur", (0.2, 0.6, 1.0), 0.0, 0.5, (0.3, 0.75, 1.0), 12.0)

    body = cone("fuselage", (0, 0.4, 0), 0.42, 0.06, 3.4, hull, rot=(-math.pi / 2, 0, 0), verts=8, smooth=False)
    body.scale = (1.0, 0.55, 1.0)
    bevel(body, 0.02)
    cube("dos", (0, -0.6, 0.12), (0.32, 0.9, 0.16), dark)
    sphere("verriere", (0, 0.55, 0.2), 0.32, glass, scale=(0.75, 1.9, 0.6))
    wing = wedge("aile", [(0.25, 0.6), (2.1, -0.9), (2.25, -1.35), (0.3, -1.1)], 0.08, hull)
    mirror_x(wing)
    stripe = wedge("liseret", [(1.2, -0.35), (2.12, -1.0), (2.2, -1.3), (1.35, -0.95)], 0.1, accent)
    mirror_x(stripe)
    tail = cube("derive", (0, -1.2, 0.45), (0.04, 0.35, 0.35), hull)
    tail.rotation_euler = (math.radians(-25), 0, 0)
    for side in (-1, 1):
        cyl("nacelle%d" % side, (0.62 * side, -0.9, -0.02), 0.2, 1.3, dark, rot=(math.pi / 2, 0, 0))
        cyl("tuyere%d" % side, (0.62 * side, -1.58, -0.02), 0.15, 0.08, engine, rot=(math.pi / 2, 0, 0))
        cyl("canon%d" % side, (2.15 * side, -0.3, 0.0), 0.05, 1.4, dark, rot=(math.pi / 2, 0, 0), verts=8)
        sphere("feu%d" % side, (2.15 * side, 0.42, 0.0), 0.06, accent)
    export("player_ship")


# ---------------------------------------------------------------- drone (soucoupe)
def make_drone():
    reset()
    shell = material("coque_drone", (0.55, 0.12, 0.1), 0.7, 0.3)
    core = material("coeur", (1.0, 0.3, 0.05), 0.0, 0.4, (1.0, 0.35, 0.05), 8.0)
    dark = material("sombre", (0.07, 0.06, 0.07), 0.8, 0.4)
    sphere("disque", (0, 0, 0), 1.0, shell, scale=(1.0, 1.0, 0.28), seg=32)
    cyl("anneau", (0, 0, 0), 1.12, 0.1, dark, verts=32)
    sphere("oeil", (0, 0, 0.18), 0.38, core, scale=(1, 1, 0.7))
    for i in range(6):
        a = i * math.pi / 3
        sphere("lampe%d" % i, (math.cos(a) * 0.95, math.sin(a) * 0.95, 0), 0.08, core)
    export("enemy_drone")


# ---------------------------------------------------------------- intercepteur
def make_interceptor():
    reset()
    hull = material("coque_int", (0.25, 0.08, 0.32), 0.8, 0.3)
    glow = material("lueur", (0.9, 0.1, 1.0), 0.0, 0.4, (1.0, 0.15, 0.9), 7.0)
    dark = material("sombre", (0.05, 0.05, 0.06), 0.8, 0.4)
    body = cone("corps", (0, 0, 0), 0.5, 0.0, 2.6, hull, rot=(-math.pi / 2, 0, 0), verts=6, smooth=False)
    body.scale = (1, 0.6, 1)
    w = wedge("lame", [(0.2, 0.2), (1.8, 1.1), (1.6, -0.2), (0.3, -1.0)], 0.07, dark)
    mirror_x(w)
    w2 = wedge("bord", [(1.55, 0.9), (1.8, 1.1), (1.7, 0.4)], 0.1, glow)
    mirror_x(w2)
    sphere("oeil", (0, 0.4, 0.2), 0.18, glow)
    cyl("reac", (0, -1.25, 0), 0.22, 0.1, glow, rot=(math.pi / 2, 0, 0))
    export("enemy_interceptor")


# ---------------------------------------------------------------- croiseur / boss
def make_cruiser():
    reset()
    hull = material("coque_cr", (0.35, 0.37, 0.3), 0.85, 0.35)
    dark = material("sombre", (0.06, 0.06, 0.07), 0.8, 0.45)
    glow = material("lueur_cr", (1.0, 0.6, 0.1), 0.0, 0.4, (1.0, 0.55, 0.1), 9.0)
    red = material("rouge", (1.0, 0.1, 0.05), 0.0, 0.4, (1.0, 0.08, 0.04), 10.0)
    main = cube("coque", (0, 0, 0), (1.2, 3.0, 0.5), hull)
    bevel(main, 0.12)
    nose = cone("proue", (0, 3.6, 0), 1.2, 0.3, 1.4, hull, rot=(-math.pi / 2, 0, 0), verts=4, smooth=False)
    nose.rotation_euler[1] = math.pi / 4
    nose.scale = (1.0, 0.45, 1.0)
    cube("pont", (0, -1.0, 0.75), (0.6, 1.2, 0.35), dark)
    cube("tour", (0, -1.6, 1.25), (0.25, 0.4, 0.3), hull)
    for side in (-1, 1):
        cube("flanc%d" % side, (1.9 * side, -0.6, 0), (0.6, 2.2, 0.35), dark)
        for k in range(3):
            cyl("tourelle%d_%d" % (side, k), (1.9 * side, 0.6 - k * 1.2, 0.45), 0.25, 0.25, hull)
            sphere("canon%d_%d" % (side, k), (1.9 * side, 0.85 - k * 1.2, 0.5), 0.09, red)
        cyl("moteur%d" % side, (1.0 * side, -3.2, 0), 0.45, 0.5, dark, rot=(math.pi / 2, 0, 0))
        cyl("flamme%d" % side, (1.0 * side, -3.47, 0), 0.36, 0.06, glow, rot=(math.pi / 2, 0, 0))
    for k in range(8):
        cube("hublot%d" % k, (0, 2.0 - k * 0.5, 0.52), (0.5, 0.05, 0.02), glow)
    export("enemy_cruiser")


# ---------------------------------------------------------------- astéroïde
def make_asteroid():
    reset()
    rock = material("roche", (0.32, 0.27, 0.23), 0.05, 0.9)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1.0)
    o = bpy.context.active_object
    o.name = "asteroide"
    tex = bpy.data.textures.new("bosses", type="VORONOI")
    tex.noise_scale = 0.55
    d = o.modifiers.new("relief", "DISPLACE")
    d.texture = tex
    d.strength = 0.35
    tex2 = bpy.data.textures.new("grain", type="CLOUDS")
    tex2.noise_scale = 0.25
    d2 = o.modifiers.new("grain", "DISPLACE")
    d2.texture = tex2
    d2.strength = 0.12
    o.scale = (1.0, 0.8, 0.9)
    assign(o, rock)
    shade(o, True)
    export("asteroid")


# ---------------------------------------------------------------- vaisseau amiral (boss)
def make_mothership():
    reset()
    hull = material("coque_mere", (0.3, 0.27, 0.36), 0.85, 0.3)
    plate = material("blindage", (0.5, 0.47, 0.55), 0.8, 0.35)
    dark = material("sombre", (0.05, 0.05, 0.07), 0.8, 0.45)
    core = material("noyau", (1.0, 0.15, 0.1), 0.0, 0.3, (1.0, 0.12, 0.06), 14.0)
    glow = material("lueur_mere", (1.0, 0.5, 0.1), 0.0, 0.4, (1.0, 0.45, 0.08), 9.0)
    # Coque principale en forme de marteau.
    body = cube("coque", (0, 0, 0), (2.2, 4.5, 0.9), hull)
    bevel(body, 0.25)
    head = cube("tete", (0, 4.2, 0), (6.5, 1.4, 0.8), plate)
    bevel(head, 0.2)
    for side in (-1, 1):
        # Pinces avant.
        claw = cone("pince%d" % side, (5.6 * side, 6.6, 0), 0.9, 0.1, 3.2, plate, rot=(-math.pi / 2, 0, 0), verts=6, smooth=False)
        claw.rotation_euler[2] = -0.25 * side
        # Ailes arrière et réacteurs.
        wing = wedge("aile%d" % side, [(2.0, 1.5), (7.5, -2.5), (7.0, -4.5), (2.0, -3.5)], 0.5, hull)
        if side < 0:
            wing.scale = (-1, 1, 1)
        for k in range(3):
            x = (2.8 + k * 1.6) * side
            cyl("tuyere%d_%d" % (side, k), (x, -4.0 - k * 0.3, 0), 0.55, 1.4, dark, rot=(math.pi / 2, 0, 0))
            cyl("feu%d_%d" % (side, k), (x, -4.75 - k * 0.3, 0), 0.42, 0.08, glow, rot=(math.pi / 2, 0, 0))
        # Tourelles sur la tête.
        for k in range(3):
            x = (1.6 + k * 1.8) * side
            cyl("tourelle%d_%d" % (side, k), (x, 4.3, 0.95), 0.45, 0.35, dark)
            cyl("canon%d_%d" % (side, k), (x, 5.1, 1.05), 0.1, 1.4, dark, rot=(math.pi / 2, 0, 0), verts=8)
            sphere("oeil%d_%d" % (side, k), (x, 4.3, 1.2), 0.18, core)
        # Épines dorsales.
        for k in range(4):
            sp = cone("epine%d_%d" % (side, k), (0.9 * side, 2.0 - k * 1.6, 1.3), 0.3, 0.0, 1.6, plate, verts=4, smooth=False)
            sp.rotation_euler = (0.0, 0.35 * side, 0.0)
    # Noyau rouge exposé, le point faible.
    sphere("noyau", (0, 0.5, 1.0), 1.1, core, scale=(1, 1.3, 0.7))
    cyl("anneau_noyau", (0, 0.5, 0.9), 1.5, 0.3, dark, verts=32)
    for k in range(10):
        cube("hublot%d" % k, (0, 3.0 - k * 0.7, -0.95), (1.6, 0.06, 0.02), glow)
    cube("pont", (0, -2.3, 1.2), (1.0, 1.4, 0.5), plate)
    cube("tour", (0, -2.8, 1.9), (0.4, 0.5, 0.5), hull)
    export("enemy_mothership")


# ---------------------------------------------------------------- boss secteur 2 : station en anneau
def make_station():
    reset()
    hull = material("coque_station", (0.42, 0.45, 0.4), 0.85, 0.3)
    dark = material("sombre", (0.06, 0.07, 0.07), 0.8, 0.45)
    core = material("coeur_vert", (0.1, 1.0, 0.5), 0.0, 0.3, (0.1, 1.0, 0.45), 12.0)
    glow = material("feux", (1.0, 0.8, 0.2), 0.0, 0.4, (1.0, 0.75, 0.15), 8.0)
    # Anneau principal dans le plan face au joueur (axe Y de Blender = profondeur).
    bpy.ops.mesh.primitive_torus_add(major_radius=6.0, minor_radius=0.9, major_segments=48, minor_segments=12,
                                     rotation=(math.pi / 2, 0, 0))
    ring = bpy.context.active_object
    assign(ring, hull)
    shade(ring, True)
    bpy.ops.mesh.primitive_torus_add(major_radius=6.0, minor_radius=0.95, major_segments=48, minor_segments=4,
                                     rotation=(math.pi / 2, 0, 0), location=(0, 0.3, 0))
    band = bpy.context.active_object
    band.scale = (1, 1, 0.35)
    assign(band, dark)
    # Noyau et rayons.
    sphere("noyau", (0, 0, 0), 1.6, core)
    cyl("gaine", (0, 0, 0), 2.0, 2.4, dark, rot=(math.pi / 2, 0, 0), verts=12)
    for k in range(6):
        a = k * math.pi / 3
        x, z = math.cos(a), math.sin(a)
        spoke = cube("rayon%d" % k, (x * 3.8, 0, z * 3.8), (2.0, 0.25, 0.25), hull)
        spoke.rotation_euler = (0, -a, 0)
        cyl("tourelle%d" % k, (x * 6.0, 0.9, z * 6.0), 0.55, 0.8, dark, rot=(math.pi / 2, 0, 0))
        sphere("canon%d" % k, (x * 6.0, 1.4, z * 6.0), 0.3, glow)
    for k in range(24):
        a = k * math.pi / 12
        sphere("feu%d" % k, (math.cos(a) * 6.95, 0, math.sin(a) * 6.95), 0.12, glow)
    export("boss_station")


# ---------------------------------------------------------------- boss secteur 3 : Léviathan
def make_leviathan():
    reset()
    hull = material("coque_lev", (0.18, 0.08, 0.1), 0.9, 0.28)
    plate = material("ecailles", (0.45, 0.12, 0.1), 0.8, 0.35)
    dark = material("sombre", (0.04, 0.03, 0.03), 0.8, 0.45)
    eye = material("oeil", (1.0, 0.85, 0.2), 0.0, 0.3, (1.0, 0.8, 0.1), 16.0)
    vein = material("veines", (1.0, 0.25, 0.05), 0.0, 0.4, (1.0, 0.2, 0.02), 7.0)
    # Grande aile volante en forme de raie.
    wing = wedge("aile", [(0.0, 5.5), (3.0, 3.0), (11.0, -1.0), (10.0, -2.5), (4.0, -2.0), (1.5, -5.0), (0.0, -4.0)], 0.8, hull)
    mirror_x(wing)
    for side in (-1, 1):
        v = wedge("veine%d" % side, [(1.5 * side, 3.5), (9.5 * side, -1.2), (9.3 * side, -1.6), (1.5 * side, 2.9)], 0.9, vein)
        for k in range(4):
            sp = cone("pic%d_%d" % (side, k), ((3.0 + k * 2.0) * side, -0.5 - k * 0.3, 0.6), 0.35, 0.0, 1.8, plate, verts=4, smooth=False)
            sp.rotation_euler = (-0.6, 0.0, 0.0)
        cyl("canon%d" % side, (5.0 * side, 2.0, -0.2), 0.35, 2.5, dark, rot=(math.pi / 2, 0, 0), verts=8)
        sphere("bout%d" % side, (5.0 * side, 3.3, -0.2), 0.3, vein)
    body = sphere("corps", (0, 0, 0.3), 2.2, plate, scale=(1.0, 2.6, 0.7))
    head = cone("tete", (0, 5.0, 0.2), 1.5, 0.2, 3.0, plate, rot=(-math.pi / 2, 0, 0), verts=8, smooth=True)
    head.scale = (1.0, 0.6, 1.0)
    for side in (-1, 1):
        sphere("oeil%d" % side, (0.8 * side, 4.4, 0.7), 0.32, eye)
    for k in range(5):
        cone("dorsale%d" % k, (0, 2.5 - k * 1.4, 1.5), 0.45, 0.0, 1.6, plate, verts=4, smooth=False)
    tail = cone("queue", (0, -6.5, 0), 0.9, 0.05, 5.0, hull, rot=(math.pi / 2, 0, 0), verts=8)
    sphere("coeur", (0, -0.5, 1.0), 0.9, vein, scale=(1, 1.4, 0.6))
    export("boss_leviathan")


# ---------------------------------------------------------------- kamikaze
def make_kamikaze():
    reset()
    hull = material("coque_kami", (0.6, 0.3, 0.05), 0.8, 0.3)
    dark = material("sombre", (0.06, 0.05, 0.05), 0.8, 0.4)
    hot = material("charge", (1.0, 0.2, 0.05), 0.0, 0.3, (1.0, 0.25, 0.02), 14.0)
    body = cone("dard", (0, 0.4, 0), 0.55, 0.0, 2.6, hull, rot=(-math.pi / 2, 0, 0), verts=4, smooth=False)
    body.rotation_euler[1] = math.pi / 4
    sphere("charge", (0, -0.7, 0), 0.5, hot)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        fin = cube("aileron%d" % k, (math.cos(a) * 0.6, -0.9, math.sin(a) * 0.6), (0.35, 0.4, 0.04), dark)
        fin.rotation_euler = (0, -a, 0)
    cone("pointe", (0, 1.9, 0), 0.12, 0.0, 0.5, hot, rot=(-math.pi / 2, 0, 0), verts=6)
    export("enemy_kamikaze")


# ---------------------------------------------------------------- poseur de mines et mine
def make_minelayer():
    reset()
    hull = material("coque_mineur", (0.2, 0.32, 0.22), 0.85, 0.35)
    dark = material("sombre", (0.05, 0.06, 0.05), 0.8, 0.45)
    glow = material("soute", (0.4, 1.0, 0.2), 0.0, 0.4, (0.4, 1.0, 0.15), 9.0)
    body = cyl("coque", (0, 0, 0), 1.6, 0.7, hull, verts=6, smooth=False)
    bevel(body, 0.08)
    cyl("dome", (0, 0, 0.45), 0.9, 0.3, dark, verts=6, smooth=False)
    sphere("hublot", (0, 0.2, 0.62), 0.3, glow, scale=(1, 1, 0.5))
    for k in range(6):
        a = k * math.pi / 3
        cyl("soute%d" % k, (math.cos(a) * 1.4, math.sin(a) * 1.4, -0.38), 0.28, 0.12, glow, verts=8)
        cube("patte%d" % k, (math.cos(a) * 1.85, math.sin(a) * 1.85, 0), (0.3, 0.12, 0.12), dark).rotation_euler = (0, 0, a)
    export("enemy_minelayer")

    reset()
    shell = material("mine", (0.15, 0.15, 0.17), 0.9, 0.3)
    light = material("mine_feu", (1.0, 0.1, 0.05), 0.0, 0.3, (1.0, 0.1, 0.05), 12.0)
    sphere("boule", (0, 0, 0), 0.6, shell, seg=16, rings=8)
    dirs = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]
    for i, d in enumerate(dirs):
        loc = tuple(c * 0.75 for c in d)
        rot = {0: (0, math.pi / 2, 0), 1: (0, -math.pi / 2, 0), 2: (-math.pi / 2, 0, 0), 3: (math.pi / 2, 0, 0), 4: (0, 0, 0), 5: (math.pi, 0, 0)}[i]
        cone("pic%d" % i, loc, 0.16, 0.0, 0.6, shell, rot=rot, verts=6, smooth=False)
        sphere("feu%d" % i, tuple(c * 0.56 for c in d), 0.1, light)
    export("enemy_mine")


# ---------------------------------------------------------------- tourelle blindée
def make_turret():
    reset()
    hull = material("coque_tour", (0.55, 0.52, 0.5), 0.7, 0.3)
    dark = material("sombre", (0.05, 0.05, 0.06), 0.8, 0.45)
    glow = material("lueur_tour", (0.3, 0.7, 1.0), 0.0, 0.4, (0.3, 0.6, 1.0), 9.0)
    base = cube("socle", (0, 0, 0), (1.6, 1.6, 0.45), hull)
    bevel(base, 0.15)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cube("blindage%d%d" % (sx, sy), (1.5 * sx, 1.5 * sy, 0.1), (0.4, 0.4, 0.55), dark)
    sphere("dome", (0, 0, 0.55), 1.0, hull, scale=(1, 1, 0.7))
    for sx in (-0.35, 0.35):
        cyl("canon%.1f" % sx, (sx, 1.3, 0.75), 0.16, 2.2, dark, rot=(math.pi / 2, 0, 0), verts=10)
        sphere("bouche%.1f" % sx, (sx, 2.4, 0.75), 0.14, glow)
    sphere("capteur", (0, 0.75, 1.05), 0.22, glow)
    export("enemy_turret")


# ---------------------------------------------------------------- mini-boss : Gardien
def make_guardian():
    reset()
    hull = material("coque_gard", (0.55, 0.58, 0.72), 0.6, 0.3)
    dark = material("sombre", (0.05, 0.05, 0.07), 0.8, 0.45)
    eye = material("oeil_gard", (1.0, 0.2, 0.6), 0.0, 0.3, (1.0, 0.15, 0.55), 14.0)
    glow = material("feux_gard", (0.3, 0.8, 1.0), 0.0, 0.4, (0.3, 0.75, 1.0), 9.0)
    core = sphere("coque", (0, 0, 0), 2.2, hull, scale=(1.0, 1.3, 0.7))
    cyl("collier", (0, 0, 0), 2.3, 0.5, dark, verts=24)
    sphere("oeil", (0, 2.3, 0.2), 0.75, eye)
    cyl("paupiere", (0, 2.0, 0.2), 0.95, 0.5, dark, rot=(math.pi / 2, 0, 0), verts=16)
    for side in (-1, 1):
        arm = cube("bras%d" % side, (3.2 * side, 0, 0), (1.4, 0.4, 0.3), dark)
        pod = sphere("nacelle%d" % side, (4.8 * side, 0.3, 0), 1.0, hull, scale=(1, 1.8, 0.9))
        cyl("canon%d" % side, (4.8 * side, 2.2, 0), 0.25, 1.6, dark, rot=(math.pi / 2, 0, 0), verts=10)
        sphere("bouche%d" % side, (4.8 * side, 3.0, 0), 0.22, eye)
        cyl("reac%d" % side, (4.8 * side, -1.75, 0), 0.5, 0.2, glow, rot=(math.pi / 2, 0, 0))
        for k in range(3):
            sphere("feu%d_%d" % (side, k), ((2.4 + k * 0.6) * side, 0, 0.32), 0.1, glow)
    for k in range(3):
        cone("crete%d" % k, (0, 0.8 - k * 0.9, 1.4), 0.35, 0.0, 1.0, hull, verts=4, smooth=False)
    export("enemy_guardian")


# ---------------------------------------------------------------- boss final : l'Oméga
def make_omega():
    reset()
    hull = material("coque_omega", (0.1, 0.07, 0.14), 0.9, 0.3)
    plate = material("plaques_omega", (0.34, 0.3, 0.42), 0.85, 0.3)
    dark = material("sombre", (0.04, 0.03, 0.05), 0.8, 0.45)
    eye = material("oeil_omega", (0.9, 0.7, 1.0), 0.0, 0.2, (0.75, 0.45, 1.0), 14.0)
    vein = material("veines_omega", (1.0, 0.2, 0.4), 0.0, 0.4, (1.0, 0.12, 0.35), 8.0)
    # Corps : une sphère blindée, l'oeil géant tourné vers le joueur (+Y).
    sphere("corps", (0, 0, 0), 3.6, hull, scale=(1.0, 0.85, 1.0))
    for k in range(8):
        a = k * math.pi / 4
        sphere("plaque%d" % k, (math.cos(a) * 3.0, 1.0, math.sin(a) * 3.0), 1.2, plate, scale=(1.0, 0.5, 1.0), seg=8, rings=4, smooth=False)
    cyl("collier", (0, 2.6, 0), 2.5, 0.8, dark, rot=(math.pi / 2, 0, 0), verts=24)
    sphere("oeil", (0, 2.9, 0), 1.8, eye)
    cyl("pupille", (0, 4.6, 0), 0.6, 0.2, dark, rot=(math.pi / 2, 0, 0), verts=16)
    cyl("reacteur", (0, -2.6, 0), 1.6, 0.5, vein, rot=(math.pi / 2, 0, 0), verts=16)
    # Couronne de six griffes recourbées, dans le plan face au joueur : elle tourne en jeu.
    crown = bpy.data.objects.new("couronne", None)
    bpy.context.collection.objects.link(crown)
    claw = [(2.6, 1.3), (5.5, 2.3), (8.5, 1.9), (10.8, 0.2), (11.6, -2.4), (9.6, -1.5), (7.0, -1.1), (4.5, -1.4), (2.6, -1.3)]
    for k in range(6):
        a = k * math.pi / 3
        c = wedge("griffe%d" % k, claw, 1.1, plate)
        c.rotation_euler = (math.pi / 2, a, 0)
        c.parent = crown
        v = wedge("veine%d" % k, [(3.0, 0.35), (8.4, 0.75), (8.4, 0.15), (3.0, -0.25)], 1.2, vein)
        v.rotation_euler = (math.pi / 2, a, 0)
        v.parent = crown
        # Bout de griffe : canon lumineux (le jeu y fait partir des tirs).
        x, z = 11.3, -2.1
        f = sphere("griffe_feu%d" % k, (x * math.cos(a) + z * math.sin(a), 0.6, -x * math.sin(a) + z * math.cos(a)), 0.6, vein)
        f.parent = crown
    for k in range(12):
        a = k * math.pi / 6 + math.pi / 12
        sp = cone("pic%d" % k, (math.cos(a) * 3.8, 0, math.sin(a) * 3.8), 0.5, 0.0, 2.2, dark, verts=4, smooth=False)
        sp.rotation_euler = (0, math.pi / 2 - a, 0)
    export("boss_omega")


# ---------------------------------------------------------------- monde d'Élysion (après le trou noir)
def make_world_props():
    # Arche de roche géante : le vaisseau passe dessous.
    reset()
    rock = material("roche_arche", (0.32, 0.2, 0.17), 0.0, 0.9)
    moss = material("lichen", (0.15, 0.55, 0.5), 0.0, 0.6, (0.1, 0.7, 0.6), 1.5)
    pts = []
    for i in range(25):
        a = math.pi * i / 24
        pts.append((math.cos(a), math.sin(a)))
    for i, (x, z) in enumerate(pts):
        r = 6.5 + 1.5 * math.sin(i * 1.7) + 2.0 * (1.0 - z)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r, location=(x * 38.0, 0, z * 34.0))
        o = bpy.context.active_object
        o.scale = (1.0, 1.3, 1.0)
        o.rotation_euler = (i * 0.7, i * 1.3, i * 0.4)
        assign(o, rock)
        shade(o, False)
    for side in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=9.0, radius2=4.5, depth=12, location=(38.0 * side, 0, -4))
        o = bpy.context.active_object
        assign(o, rock)
        shade(o, False)
        for k in range(4):
            sphere("lichen%d_%d" % (side, k), (side * (36.0 + k), 2.0 * k - 3, 6 + k * 6), 1.2, moss, seg=8, rings=4)
    export("monde_arche")

    # Pic de cristal : grands prismes qui sortent de la mer.
    reset()
    base = material("roche_pic", (0.22, 0.14, 0.13), 0.0, 0.9)
    crys = material("cristal", (0.2, 0.55, 0.75), 0.4, 0.15, (0.15, 0.6, 0.9), 0.9)
    pink = material("cristal_rose", (0.75, 0.3, 0.6), 0.4, 0.15, (0.9, 0.25, 0.6), 0.9)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=7.0, radius2=2.5, depth=10, location=(0, 0, 0))
    o = bpy.context.active_object
    assign(o, base)
    shade(o, False)
    for k in range(7):
        a = k * 2.4
        h = 14 + (k * 7) % 12
        x, y = math.cos(a) * (1.0 + k * 0.5), math.sin(a) * (1.0 + k * 0.5)
        c = cone("prisme%d" % k, (x, y, 4 + h / 2), 1.2 + (k % 3) * 0.5, 0.0, h, crys if k % 3 else pink, verts=6, smooth=False)
        c.rotation_euler = (math.cos(a) * 0.25, math.sin(a) * 0.25, a)
    export("monde_cristal")

    # Rocher-colonne érodé.
    reset()
    rock = material("roche_colonne", (0.36, 0.23, 0.18), 0.0, 0.9)
    for k in range(5):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=6.0 - k * 0.7, location=(math.sin(k) * 1.5, math.cos(k * 2) * 1.2, k * 7.0))
        o = bpy.context.active_object
        o.scale = (1.0, 1.0, 1.4)
        assign(o, rock)
        shade(o, False)
    export("monde_colonne")


# ---------------------------------------------------------------- créatures et boss d'Élysion
def make_elysion_creatures():
    # Raie volante : grandes ailes plates, queue fine, points lumineux.
    reset()
    skin = material("peau_raie", (0.12, 0.28, 0.36), 0.2, 0.5)
    belly = material("ventre_raie", (0.6, 0.75, 0.8), 0.1, 0.5)
    glow = material("points_raie", (0.3, 1.0, 0.9), 0.0, 0.4, (0.2, 1.0, 0.85), 8.0)
    wing = wedge("aile", [(0.0, 1.6), (1.2, 1.0), (3.2, -0.2), (2.8, -0.7), (1.0, -0.6), (0.0, -1.0)], 0.25, skin)
    mirror_x(wing)
    sphere("corps", (0, 0, 0.05), 0.7, belly, scale=(0.8, 1.6, 0.35))
    cone("queue", (0, -2.2, 0), 0.12, 0.0, 2.4, skin, rot=(math.pi / 2, 0, 0), verts=6)
    for side in (-1, 1):
        sphere("oeil%d" % side, (0.35 * side, 1.0, 0.15), 0.12, glow)
        for k in range(3):
            sphere("point%d_%d" % (side, k), ((1.0 + k * 0.6) * side, 0.3 - k * 0.25, 0.14), 0.08, glow)
    export("enemy_raie")

    # Sauteur : poisson cuirassé qui jaillit de la mer.
    reset()
    scale_m = material("ecailles_sauteur", (0.35, 0.15, 0.4), 0.6, 0.35)
    fin = material("nageoires", (0.9, 0.35, 0.6), 0.2, 0.4)
    glow = material("lueur_sauteur", (1.0, 0.85, 0.3), 0.0, 0.3, (1.0, 0.8, 0.2), 10.0)
    sphere("corps", (0, 0, 0), 1.0, scale_m, scale=(0.7, 1.8, 0.8))
    cone("bouche", (0, 1.9, -0.1), 0.45, 0.15, 0.6, scale_m, rot=(-math.pi / 2, 0, 0), verts=8)
    sphere("gorge", (0, 2.2, -0.1), 0.18, glow)
    for side in (-1, 1):
        sphere("oeil%d" % side, (0.45 * side, 1.2, 0.35), 0.16, glow)
        f = wedge("nageoire%d" % side, [(0.5 * side, 0.6), (1.6 * side, -0.4), (0.6 * side, -0.3)], 0.08, fin)
    wedge("dorsale", [(0.0, 0.9), (0.0, -1.2), (0.05, -1.2), (0.05, 0.9)], 0.05, fin)
    dor = bpy.context.active_object
    cone("queue", (0, -2.0, 0), 0.6, 0.0, 1.2, fin, rot=(math.pi / 2, 0, 0), verts=4, smooth=False)
    export("enemy_sauteur")


def make_kraken():
    reset()
    skin = material("peau_kraken", (0.16, 0.08, 0.22), 0.3, 0.45)
    belly = material("ventouses", (0.55, 0.3, 0.4), 0.2, 0.5)
    eye = material("oeil_kraken", (1.0, 0.7, 0.2), 0.0, 0.2, (1.0, 0.6, 0.1), 14.0)
    spots = material("taches_kraken", (0.2, 1.0, 0.8), 0.0, 0.4, (0.15, 1.0, 0.75), 6.0)
    # Tête-manteau, tournée vers le joueur (+Y).
    sphere("manteau", (0, -1.0, 4.0), 3.6, skin, scale=(1.0, 0.9, 1.5))
    sphere("visage", (0, 1.2, 0.5), 3.0, skin, scale=(1.15, 0.8, 0.9))
    for side in (-1, 1):
        sphere("oeil%d" % side, (1.5 * side, 3.2, 1.1), 0.75, eye)
        cyl("paupiere%d" % side, (1.5 * side, 3.0, 1.1), 0.9, 0.3, skin, rot=(math.pi / 2, 0, 0), verts=12)
    for k in range(10):
        a = k * 0.63
        sphere("tache%d" % k, (math.cos(a) * 2.6, 0.8 + math.sin(k) * 0.5, 4.0 + math.sin(a) * 2.8), 0.25, spots)
    # Huit tentacules en étoile autour de la tête, chacune accrochée à un pivot qui ondule en jeu.
    for t in range(8):
        a = t * math.pi / 4 + math.pi / 8
        piv = bpy.data.objects.new("tentacule%d" % t, None)
        bpy.context.collection.objects.link(piv)
        piv.location = (math.cos(a) * 2.2, 1.6, math.sin(a) * 2.2)
        for i in range(15):
            r = 1.35 - i * 0.075
            d = 1.2 + i * 0.8
            curl = 0.018 * i * i
            x = math.cos(a + curl * 0.15) * d
            z = math.sin(a + curl * 0.15) * d
            seg = sphere("tentacule%d_%d" % (t, i), (x, 0.06 * i, z), r, skin if i % 3 else belly, seg=12, rings=6)
            seg.parent = piv
        end_a = a + 0.018 * 225 * 0.15
        tip = sphere("tentacule_bout%d" % t, (math.cos(end_a) * 13.6, 0.9, math.sin(end_a) * 13.6), 0.5, spots)
        tip.parent = piv
    export("boss_kraken")


def make_island():
    reset()
    rock = material("roche_ile", (0.3, 0.2, 0.18), 0.0, 0.9)
    grass = material("herbe_ile", (0.2, 0.55, 0.35), 0.0, 0.7, (0.05, 0.3, 0.15), 0.6)
    water = material("cascade", (0.35, 0.6, 0.9), 0.0, 0.2, (0.3, 0.6, 1.0), 1.1)
    crys = material("cristal_ile", (0.3, 0.6, 0.9), 0.3, 0.15, (0.2, 0.6, 1.0), 1.5)
    cone("socle", (0, 0, -6), 14.0, 1.0, 16.0, rock, rot=(math.pi, 0, 0), verts=9, smooth=False)
    cyl("plateau", (0, 0, 2.2), 14.0, 1.2, grass, verts=9, smooth=False)
    for k in range(5):
        a = k * 1.3
        cone("pic%d" % k, (math.cos(a) * 6, math.sin(a) * 6, 5 + k), 1.6, 0.0, 6 + k * 1.5, crys, verts=6, smooth=False)
    # Cascade qui tombe du bord.
    cube("cascade", (12.5, 0, -16), (1.4, 0.4, 18.0), water)
    cube("cascade2", (-9, 9, -12), (0.9, 0.3, 14.0), water)
    export("monde_ile")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_player()
    make_drone()
    make_interceptor()
    make_cruiser()
    make_asteroid()
    make_mothership()
    make_station()
    make_leviathan()
    make_kamikaze()
    make_minelayer()
    make_turret()
    make_guardian()
    make_omega()
    make_world_props()
    make_elysion_creatures()
    make_kraken()
    make_island()
