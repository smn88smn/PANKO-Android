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
    var ground=MeshInstance3D.new()
    var plane=PlaneMesh.new()
    plane.size=Vector2(42,42)
    ground.mesh=plane
    var texmat=StandardMaterial3D.new()
    texmat.albedo_texture=load("res://assets/textures/arena_stone.png")
    texmat.uv1_scale=Vector3(8,8,1)
    ground.material_override=texmat
    ground.position.y=-0.08
    add_child(ground)
    var floor_body := StaticBody3D.new()
    floor_body.position.y = -0.18
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(42.0, 0.36, 42.0)
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    add_child(floor_body)
    # arena ring walls and pillars
    for i in range(4):
        var a=float(i)*PI/2.0
        var pos=Vector3(cos(a)*16,0.7,sin(a)*16)
        var pillar=_add_box(self,Vector3(1.5,3.8,1.5),pos,stone)
        pillar.rotation.y=a
        var cap=_add_box(self,Vector3(1.9,0.28,1.9),pos+Vector3(0,2.0,0),gold)
        var glow=_add_box(self,Vector3(0.18,2.3,0.18),pos+Vector3(0,0.3,0),trim)
    for i in range(24):
        var a=TAU*float(i)/24.0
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
