extends Node3D
class_name PankoArena

func _mat(c: Color, rough := 0.75, metallic := 0.0):
    var m=StandardMaterial3D.new()
    m.albedo_color=c
    m.roughness=rough
    m.metallic=metallic
    return m

func _ready():
    _build()

func _add_box(parent, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO):
    var mesh=BoxMesh.new()
    mesh.size=size
    var node=MeshInstance3D.new()
    node.mesh=mesh
    node.material_override=material
    node.position=pos
    node.rotation=rot
    parent.add_child(node)
    return node

func _build():
    var stone=_mat(Color(0.16,0.19,0.28))
    var trim=_mat(Color(0.25,0.55,0.95),0.3,0.55)
    var gold=_mat(Color(0.95,0.62,0.18),0.25,0.75)
    # Circular combat platform over a broad grass island.
    var grass_mat = _mat(Color.WHITE,0.92,0.0)
    grass_mat.albedo_texture = load("res://assets/textures/island_grass.png")
    grass_mat.uv1_scale = Vector3(12,12,1)
    var grass = MeshInstance3D.new()
    var grass_mesh = CylinderMesh.new()
    grass_mesh.top_radius = 27.0
    grass_mesh.bottom_radius = 27.0
    grass_mesh.height = 0.45
    grass_mesh.radial_segments = 96
    grass.mesh = grass_mesh
    grass.material_override = grass_mat
    grass.position.y = -0.42
    add_child(grass)

    var ground=MeshInstance3D.new()
    var arena_mesh = CylinderMesh.new()
    arena_mesh.top_radius = 19.0
    arena_mesh.bottom_radius = 19.0
    arena_mesh.height = 0.32
    arena_mesh.radial_segments = 96
    ground.mesh=arena_mesh
    var texmat=StandardMaterial3D.new()
    texmat.albedo_texture=load("res://assets/textures/arena_stone_detail.png")
    texmat.normal_enabled=true
    texmat.normal_texture=load("res://assets/textures/arena_stone_normal.png")
    texmat.normal_scale=0.42
    texmat.uv1_scale=Vector3(10,10,1)
    texmat.roughness=0.82
    ground.material_override=texmat
    ground.position.y=-0.08
    add_child(ground)

    var floor_body := StaticBody3D.new()
    floor_body.position.y = -0.25
    var floor_collision := CollisionShape3D.new()
    var floor_shape := CylinderShape3D.new()
    floor_shape.radius = 19.0
    floor_shape.height = 0.32
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    add_child(floor_body)

    # Collision ring keeps fighters inside the round platform.
    for i in range(64):
        var angle = TAU * float(i) / 64.0
        var wall_body = StaticBody3D.new()
        wall_body.position = Vector3(cos(angle)*18.9,0.72,sin(angle)*18.9)
        wall_body.rotation.y = -angle
        var wall_shape = CollisionShape3D.new()
        var wall_box = BoxShape3D.new()
        wall_box.size = Vector3(0.42,1.45,1.05)
        wall_shape.shape = wall_box
        wall_body.add_child(wall_shape)
        add_child(wall_body)

    # Raised luminous circular boundary.
    var boundary = MeshInstance3D.new()
    var boundary_mesh = TorusMesh.new()
    boundary_mesh.inner_radius = 18.55
    boundary_mesh.outer_radius = 18.9
    boundary_mesh.rings = 96
    boundary_mesh.ring_segments = 12
    boundary.mesh = boundary_mesh
    boundary.material_override = gold
    boundary.position.y = 0.12
    add_child(boundary)

    # A second engraved ring gives the arena more depth.
    var inner_ring = MeshInstance3D.new()
    var inner_mesh = TorusMesh.new()
    inner_mesh.inner_radius = 13.8
    inner_mesh.outer_radius = 13.92
    inner_mesh.rings = 96
    inner_mesh.ring_segments = 8
    inner_ring.mesh = inner_mesh
    inner_ring.material_override = trim
    inner_ring.position.y = 0.10
    add_child(inner_ring)

    # Stylized pine trees on the outer island.
    var tree_dark = _mat(Color(0.035,0.17,0.12),0.0,0.95)
    var tree_light = _mat(Color(0.07,0.29,0.19),0.0,0.9)
    for i in range(22):
        var a = TAU * float(i) / 22.0
        var radius = 22.0 + float(i % 3) * 1.15
        var tree = Node3D.new()
        tree.position = Vector3(cos(a)*radius,0.0,sin(a)*radius)
        tree.rotation.y = -a
        add_child(tree)
        var trunk = MeshInstance3D.new()
        var trunk_mesh = CylinderMesh.new()
        trunk_mesh.top_radius = 0.10
        trunk_mesh.bottom_radius = 0.16
        trunk_mesh.height = 1.1
        trunk.mesh = trunk_mesh
        trunk.material_override = stone
        trunk.position.y = 0.48
        tree.add_child(trunk)
        for tier in range(3):
            var crown = MeshInstance3D.new()
            var cone = ConeMesh.new()
            cone.top_radius = 0.0
            cone.bottom_radius = 0.85 - tier*0.17
            cone.height = 1.45
            cone.radial_segments = 7
            crown.mesh = cone
            crown.material_override = tree_light if tier == 0 else tree_dark
            crown.position.y = 1.15 + tier*0.62
            tree.add_child(crown)

    # arena ring walls and pillars
    for i in range(4):
        var a=float(i)*PI/2.0
        var pos=Vector3(cos(a)*16,0.7,sin(a)*16)
        var pillar=_add_box(self,Vector3(1.5,3.8,1.5),pos,stone)
        pillar.rotation.y=a
        var cap=_add_box(self,Vector3(1.9,0.28,1.9),pos+Vector3(0,2.0,0),gold)
        var glow=_add_box(self,Vector3(0.18,2.3,0.18),pos+Vector3(0,0.3,0),trim)
    for i in range(48):
        var a=TAU*float(i)/48.0
        var p=Vector3(cos(a)*18,0.18,sin(a)*18)
        var rune=MeshInstance3D.new()
        var tor=BoxMesh.new()
        tor.size=Vector3(1.4,0.12,0.3)
        rune.mesh=tor
        rune.material_override=trim
        rune.position=p
        rune.rotation.y=-a
        add_child(rune)
    # four central floating crystal monoliths
    for i in range(4):
        var a=TAU*float(i)/4.0+PI/4
        var crystal=MeshInstance3D.new()
        var prism=PrismMesh.new()
        prism.size=Vector3(1.0,3.2,1.0)
        crystal.mesh=prism
        crystal.material_override=gold if i%2==0 else trim
        crystal.position=Vector3(cos(a)*8,1.55,sin(a)*8)
        crystal.rotation.z=0.15
        add_child(crystal)
    # ambient magic lights
    for i in range(4):
        var light=OmniLight3D.new()
        light.light_color=[Color(0.2,0.45,1.0),Color(0.65,0.2,1.0),Color(0.1,0.9,0.75),Color(1.0,0.5,0.15)][i]
        light.light_energy=1.5
        light.omni_range=13
        light.position=Vector3(cos(i*PI/2)*10,3,sin(i*PI/2)*10)
        add_child(light)
    var env=WorldEnvironment.new()
    var e=Environment.new()
    e.background_mode=Environment.BG_SKY
    var sky=Sky.new()
    var sky_mat=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color(0.025,0.035,0.12)
    sky_mat.sky_horizon_color=Color(0.15,0.12,0.32)
    sky_mat.ground_bottom_color=Color(0.025,0.025,0.06)
    sky_mat.ground_horizon_color=Color(0.1,0.08,0.18)
    sky.sky_material=sky_mat
    e.sky=sky
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color(0.45,0.5,0.75)
    e.ambient_light_energy=0.65
    e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.environment=e
    add_child(env)
    var sun=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-52,-28,0)
    sun.light_energy=1.4
    sun.shadow_enabled=true
    add_child(sun)
