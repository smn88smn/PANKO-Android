extends CharacterBody3D
class_name PankoFighter

signal defeated(fighter)

@export var is_player := false
@export var hero_id := 0
@export var team_id := 0
@export var max_health := 100.0
@export var move_speed := 6.2
var health := 100.0
var target: Node3D
var arena
var attack_cooldown := 0.0
var skill_cooldown := 0.0
var dash_cooldown := 0.0
var dash_time := 0.0
var dash_direction := Vector3.ZERO
var shield_time := 0.0
var hit_flash := 0.0
var ai_phase := 0.0
var target_refresh := 0.0
var alive := true
var visual_root: Node3D
var body_mat: StandardMaterial3D
var aura: MeshInstance3D
var hp_bar: MeshInstance3D
var name_tag: Label3D
var walk_clock := 0.0
var limb_nodes: Array[Node3D] = []

const HERO_TEXTURES = [
    preload("res://assets/textures/hero_0_armor.png"),
    preload("res://assets/textures/hero_1_armor.png"),
    preload("res://assets/textures/hero_2_armor.png"),
    preload("res://assets/textures/hero_3_armor.png"),
    preload("res://assets/textures/hero_4_armor.png"),
    preload("res://assets/textures/hero_5_armor.png")
]

const HERO_COLORS = [
    Color(0.18,0.68,1.0), Color(0.75,0.35,1.0), Color(0.15,0.9,0.72),
    Color(1.0,0.55,0.18), Color(0.95,0.28,0.48), Color(0.9,0.82,0.32)
]

func _ready():
    health = max_health
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 2.2
    collision.shape = capsule
    collision.position.y = 1.1
    add_child(collision)
    _build_character()
    if is_player:
        name_tag.text = "PANKO"
    else:
        name_tag.text = "ARENA BOT"

func _mat(color: Color, metallic := 0.0, rough := 0.48) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = rough
    return m

func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, scale_v := Vector3.ONE) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = material
    mi.position = pos
    mi.scale = scale_v
    parent.add_child(mi)
    return mi

func _build_character():
    visual_root = Node3D.new()
    visual_root.name = "Visual"
    add_child(visual_root)
    var c = HERO_COLORS[hero_id % HERO_COLORS.size()]
    body_mat = _mat(c, 0.22, 0.32)
    body_mat.albedo_texture = HERO_TEXTURES[hero_id % HERO_TEXTURES.size()]
    var dark = _mat(Color(0.075,0.09,0.16),0.45,0.35)
    var gold = _mat(Color(1.0,0.72,0.25),0.72,0.22)
    var skin = _mat(Color(0.92,0.72,0.58),0.0,0.7)
    var glow = _mat(c.lightened(0.35),0.15,0.25)
    glow.emission_enabled = true
    glow.emission = c * 0.55

    _mesh(visual_root, CapsuleMesh.new(), body_mat, Vector3(0,1.05,0), Vector3(0.62,0.72,0.48))
    _mesh(visual_root, SphereMesh.new(), skin, Vector3(0,2.0,0), Vector3(0.37,0.4,0.36))
    _mesh(visual_root, SphereMesh.new(), dark, Vector3(0,2.32,-0.03), Vector3(0.4,0.18,0.39))
    _mesh(visual_root, BoxMesh.new(), gold, Vector3(0,1.53,0.27), Vector3(0.42,0.12,0.08))
    # Shoulder guards and forearm bracers
    for side in [-1,1]:
        _mesh(visual_root, SphereMesh.new(), gold, Vector3(side*0.43,1.58,0), Vector3(0.25,0.22,0.25))
        var arm := Node3D.new()
        arm.position = Vector3(side*0.47,1.18,0)
        visual_root.add_child(arm)
        _mesh(arm, CapsuleMesh.new(), body_mat, Vector3(0,-0.12,0), Vector3(0.19,0.47,0.19))
        _mesh(arm, SphereMesh.new(), gold, Vector3(0,-0.42,0.02), Vector3(0.2,0.16,0.2))
        limb_nodes.append(arm)
        var leg := Node3D.new()
        leg.position = Vector3(side*0.2,0.62,0)
        visual_root.add_child(leg)
        _mesh(leg, CapsuleMesh.new(), dark, Vector3(0,-0.25,0), Vector3(0.22,0.48,0.23))
        _mesh(leg, SphereMesh.new(), gold, Vector3(0,-0.52,0.13), Vector3(0.23,0.12,0.34))
        limb_nodes.append(leg)
    # floating back crest / cape
    var cape := _mesh(visual_root, BoxMesh.new(), _mat(c.darkened(0.45)), Vector3(0,1.2,-0.34), Vector3(0.52,0.75,0.12))
    cape.rotation.x = -0.12
    aura = _mesh(visual_root, SphereMesh.new(), glow, Vector3(0,0.08,0), Vector3(0.75,0.08,0.75))
    aura.material_override = glow
    var hpmesh := BoxMesh.new()
    hpmesh.size = Vector3(1.05,0.08,0.04)
    hp_bar = _mesh(visual_root,hpmesh,_mat(Color(0.1,1.0,0.5)),Vector3(0,2.65,0))
    name_tag = Label3D.new()
    name_tag.position = Vector3(0,2.95,0)
    name_tag.font_size = 30
    name_tag.pixel_size = 0.006
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    visual_root.add_child(name_tag)

func _physics_process(delta):
    if not alive: return
    attack_cooldown = maxf(0.0, attack_cooldown-delta)
    skill_cooldown = maxf(0.0, skill_cooldown-delta)
    dash_cooldown = maxf(0.0, dash_cooldown-delta)
    dash_time = maxf(0.0, dash_time-delta)
    shield_time = maxf(0.0, shield_time-delta)
    hit_flash = maxf(0.0, hit_flash-delta)
    walk_clock += delta
    if is_player:
        _player_tick(delta)
    else:
        _bot_tick(delta)
    _animate(delta)
    if dash_time > 0.0:
        velocity.x = dash_direction.x * 17.0
        velocity.z = dash_direction.z * 17.0
    velocity.y -= 18.0*delta
    move_and_slide()
    if global_position.y < -8.0:
        take_damage(999.0, null)
    hp_bar.scale.x = maxf(0.03, health/max_health)
    hp_bar.position.x = -(1.0-hp_bar.scale.x)*0.52
    aura.visible = shield_time > 0.0
    if hit_flash > 0:
        body_mat.albedo_color = Color.WHITE
    else:
        body_mat.albedo_color = HERO_COLORS[hero_id % HERO_COLORS.size()]

func _player_tick(delta):
    var input_dir := Vector2.ZERO
    input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    var direction := Vector3(input_dir.x,0,input_dir.y).normalized()
    if direction.length() > 0.08:
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(direction.x,direction.z), delta*12.0)
    else:
        velocity.x = move_toward(velocity.x,0,move_speed*7*delta)
        velocity.z = move_toward(velocity.z,0,move_speed*7*delta)
    if Input.is_action_just_pressed("attack"):
        cast_spell("attack")
    if Input.is_action_just_pressed("skill"):
        cast_spell("burst")
    if Input.is_action_just_pressed("shield"):
        activate_shield()
    if Input.is_action_just_pressed("dash"):
        dash_forward()

func _bot_tick(delta):
    target_refresh -= delta
    if target_refresh <= 0.0 or target == null or not is_instance_valid(target) or not target.alive:
        target = _nearest_enemy(42.0)
        target_refresh = 0.8 + randf()*0.5
    if target == null:
        velocity.x = move_toward(velocity.x,0,move_speed*delta)
        velocity.z = move_toward(velocity.z,0,move_speed*delta)
        return
    ai_phase += delta
    var to_target = target.global_position-global_position
    to_target.y = 0
    var dist = to_target.length()
    var dir = to_target.normalized()
    if dist > 3.3:
        velocity.x = dir.x*move_speed*0.72
        velocity.z = dir.z*move_speed*0.72
    else:
        velocity.x = move_toward(velocity.x,0,move_speed*4*delta)
        velocity.z = move_toward(velocity.z,0,move_speed*4*delta)
        if attack_cooldown <= 0:
            _magic_bolt(target, 10.0, 7.5)
            attack_cooldown = 1.65 + randf()*0.8
    if dist > 7.0 and skill_cooldown <= 0 and randf() < delta*0.18:
        _magic_bolt(target, 15.0, 10.0)
        skill_cooldown = 4.0
    if dir.length() > 0.1:
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y,atan2(dir.x,dir.z),delta*5)

func cast_spell(kind: String):
    if kind == "attack":
        if attack_cooldown > 0: return
        var enemy = _nearest_enemy(9.0)
        if enemy:
            _magic_bolt(enemy, 18.0, 12.0)
            attack_cooldown = 0.55
    elif kind == "burst":
        if skill_cooldown > 0: return
        skill_cooldown = 5.0
        var enemies = get_tree().get_nodes_in_group("fighters")
        for enemy in enemies:
            if enemy == self or enemy.team_id == team_id or not enemy.alive: continue
            if global_position.distance_to(enemy.global_position) < 5.8:
                enemy.take_damage(28.0,self)
        _pulse_effect(global_position, Color(0.3,0.75,1.0), 5.8)

func _nearest_enemy(max_distance: float):
    var best = null
    var best_d = max_distance
    for enemy in get_tree().get_nodes_in_group("fighters"):
        if enemy == self or enemy.team_id == team_id or not enemy.alive: continue
        var d = global_position.distance_to(enemy.global_position)
        if d < best_d:
            best_d = d
            best = enemy
    return best

func _magic_bolt(enemy, damage: float, speed: float):
    if enemy == null or not is_instance_valid(enemy): return
    var orb := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.19
    sm.height = 0.38
    orb.mesh = sm
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.35,0.75,1.0)
    mat.emission_enabled = true
    mat.emission = Color(0.2,0.5,1.0)*2.0
    orb.material_override = mat
    orb.global_position = global_position+Vector3(0,1.35,0)
    get_tree().current_scene.add_child(orb)
    var tween = create_tween()
    tween.tween_property(orb,"global_position",enemy.global_position+Vector3(0,1,0),0.22)
    tween.tween_callback(func():
        if is_instance_valid(enemy) and enemy.alive:
            enemy.take_damage(damage,self)
        if is_instance_valid(orb): orb.queue_free()
    )

func _pulse_effect(pos: Vector3, color: Color, radius: float):
    var effect := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    effect.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.emission_enabled = true
    mat.emission = color*1.6
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    effect.material_override = mat
    effect.position = pos+Vector3(0,0.25,0)
    effect.scale = Vector3.ONE*0.2
    get_tree().current_scene.add_child(effect)
    var tw = create_tween()
    tw.tween_property(effect,"scale",Vector3.ONE*radius*2.0,0.32)
    tw.parallel().tween_property(mat,"albedo_color",Color(color.r,color.g,color.b,0.0),0.32)
    tw.tween_callback(effect.queue_free)

func dash_forward():
    if dash_cooldown > 0.0 or not alive:
        return
    dash_direction = -visual_root.global_transform.basis.z
    dash_direction.y = 0.0
    dash_direction = dash_direction.normalized()
    if dash_direction.length() < 0.1:
        dash_direction = Vector3.FORWARD
    dash_time = 0.20
    dash_cooldown = 2.4
    _pulse_effect(global_position, HERO_COLORS[hero_id % HERO_COLORS.size()], 1.15)

func activate_shield():
    if skill_cooldown > 0: return
    shield_time = 5.0
    skill_cooldown = 7.0
    _pulse_effect(global_position,Color(0.45,0.85,1.0),2.1)

func take_damage(amount: float, source):
    if not alive or shield_time > 0: return
    health = maxf(0.0,health-amount)
    hit_flash = 0.12
    if health <= 0:
        alive = false
        defeated.emit(self)
        velocity = Vector3.ZERO
        var tw = create_tween()
        tw.tween_property(visual_root,"scale",Vector3.ZERO,0.3)
        tw.tween_callback(queue_free)

func _animate(delta):
    var moving = Vector2(velocity.x,velocity.z).length() > 0.35
    for i in range(limb_nodes.size()):
        var phase = walk_clock*9.0 + (PI if i%2==0 else 0.0)
        limb_nodes[i].rotation.x = sin(phase)*(0.42 if moving else 0.05)
    visual_root.position.y = sin(walk_clock*3.0)*0.035
