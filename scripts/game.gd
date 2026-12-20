extends Node3D

const FIGHTER = preload("res://scripts/fighter.gd")
const ARENA = preload("res://scripts/arena.gd")

var player: PankoFighter
var fighters_left := 0
var match_active := false
var match_time := 0.0
var gems := 1250
var wins := 0
var selected_hero := 0
var daily_claim_day := -1
var owned_items: Array[String] = []
var save_path := "user://panko_profile.cfg"
var match_paused := false
var match_elapsed := 0.0
var pause_overlay: Control
var current_page := "home"
var ui: CanvasLayer
var page_root: Control
var battle_hud: Control
var health_bar: ProgressBar
var status_label: Label
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var joystick_touch := -1
var touch_attack := false
var touch_burst := false
var touch_shield := false
var cam: Camera3D
var camera_target: Node3D
var hero_names = ["AETHER","NYX","TIDAL","EMBER","VOLT","SOLAR"]

func _ready():
    _load_profile()
    _setup_input()
    var arena = ARENA.new()
    add_child(arena)
    _make_camera()
    _make_ui()
    show_page("home")

func _load_profile():
    var cfg = ConfigFile.new()
    if cfg.load(save_path) != OK:
        return
    gems = int(cfg.get_value("profile", "gems", gems))
    wins = int(cfg.get_value("profile", "wins", wins))
    selected_hero = clampi(int(cfg.get_value("profile", "hero", selected_hero)), 0, hero_names.size()-1)
    daily_claim_day = int(cfg.get_value("profile", "daily_day", -1))
    var saved_items: Array = cfg.get_value("profile", "owned_items", [])
    owned_items.clear()
    for item in saved_items:
        owned_items.append(str(item))

func _save_profile():
    var cfg = ConfigFile.new()
    cfg.set_value("profile", "gems", gems)
    cfg.set_value("profile", "wins", wins)
    cfg.set_value("profile", "hero", selected_hero)
    cfg.set_value("profile", "daily_day", daily_claim_day)
    cfg.set_value("profile", "owned_items", owned_items)
    cfg.save(save_path)

func _toggle_pause():
    if not match_active:
        return
    match_paused = not match_paused
    get_tree().paused = match_paused
    if match_paused:
        pause_overlay = Control.new()
        pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
        pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        battle_hud.add_child(pause_overlay)
        var shade = ColorRect.new()
        shade.color = Color(0.015,0.025,0.07,0.82)
        shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        pause_overlay.add_child(shade)
        _label(pause_overlay,"PAUSED",Vector2(510,230),Vector2(260,60),38,Color(0.95,0.83,0.48))
        _button(pause_overlay,"RESUME",Vector2(500,320),Vector2(280,58),_toggle_pause,true)
        _button(pause_overlay,"RETURN TO LOBBY",Vector2(500,395),Vector2(280,58),_leave_match)
    elif is_instance_valid(pause_overlay):
        pause_overlay.queue_free()

func _leave_match():
    get_tree().paused = false
    match_paused = false
    show_page("home")

func _setup_input():
    _key("move_forward",KEY_W)
    _key("move_forward",KEY_UP)
    _key("move_back",KEY_S)
    _key("move_back",KEY_DOWN)
    _key("move_left",KEY_A)
    _key("move_left",KEY_LEFT)
    _key("move_right",KEY_D)
    _key("move_right",KEY_RIGHT)
    _key("attack",KEY_SPACE)
    _key("skill",KEY_Q)
    _key("shield",KEY_E)
    _key("dash",KEY_SHIFT)

func _key(action, keycode):
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var ev=InputEventKey.new()
    ev.physical_keycode=keycode
    InputMap.action_add_event(action,ev)

func _make_camera():
    cam=Camera3D.new()
    cam.position=Vector3(0,18,22)
    cam.rotation_degrees=Vector3(-38,0,0)
    cam.current=true
    cam.fov=52
    add_child(cam)

func _make_ui():
    ui=CanvasLayer.new()
    add_child(ui)
    page_root=Control.new()
    page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.add_child(page_root)
    battle_hud=Control.new()
    battle_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.add_child(battle_hud)
    _build_battle_hud()

func _panel(parent, rect: Rect2, color: Color, radius := 18):
    var p=Panel.new()
    p.position=rect.position
    p.size=rect.size
    var s=StyleBoxFlat.new()
    s.bg_color=color
    s.corner_radius_top_left=radius
    s.corner_radius_top_right=radius
    s.corner_radius_bottom_left=radius
    s.corner_radius_bottom_right=radius
    s.border_width_left=1
    s.border_width_right=1
    s.border_width_top=1
    s.border_width_bottom=1
    s.border_color=Color(0.35,0.52,0.95,0.45)
    p.add_theme_stylebox_override("panel",s)
    parent.add_child(p)
    return p

func _label(parent, text, pos, size, font_size := 22, color := Color.WHITE):
    var l=Label.new()
    l.text=text
    l.position=pos
    l.size=size
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    parent.add_child(l)
    return l

func _button(parent, text, pos, size, callback: Callable, accent := false):
    var b=Button.new()
    b.text=text
    b.position=pos
    b.size=size
    b.add_theme_font_size_override("font_size",18)
    var normal=StyleBoxFlat.new()
    normal.bg_color=Color(0.16,0.28,0.52,0.96) if accent else Color(0.09,0.12,0.22,0.96)
    normal.corner_radius_top_left=12
    normal.corner_radius_top_right=12
    normal.corner_radius_bottom_left=12
    normal.corner_radius_bottom_right=12
    normal.border_width_bottom=2
    normal.border_color=Color(0.35,0.68,1.0,0.7)
    b.add_theme_stylebox_override("normal",normal)
    var hover=normal.duplicate()
    hover.bg_color=Color(0.25,0.4,0.72,1)
    b.add_theme_stylebox_override("hover",hover)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func show_page(page: String):
    get_tree().paused = false
    match_paused = false
    current_page=page
    match_active=false
    for c in page_root.get_children(): c.queue_free()
    battle_hud.visible=false
    page_root.visible=true
    var bg=TextureRect.new()
    bg.texture=load("res://assets/textures/nebula.png")
    bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode=TextureRect.STRETCH_SCALE
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.modulate=Color(0.65,0.7,1,0.85)
    page_root.add_child(bg)
    var shade=ColorRect.new()
    shade.color=Color(0.015,0.02,0.06,0.55)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    page_root.add_child(shade)
    _label(page_root,"P A N K O",Vector2(54,34),Vector2(430,70),42,Color(0.75,0.85,1))
    _label(page_root,"MAGIC ARENA  •  SEASON 01",Vector2(60,100),Vector2(420,34),16,Color(0.55,0.72,1))
    _panel(page_root,Rect2(900,35,320,64),Color(0.04,0.07,0.15,0.92))
    _label(page_root,"✦  %d GEMS"%gems,Vector2(930,52),Vector2(260,34),23,Color(1,0.82,0.36))
    match page:
        "home": _home_page()
        "heroes": _heroes_page()
        "store": _store_page()
        "powers": _powers_page()
        "pass": _pass_page()
        "wheel": _wheel_page()
        "profile": _profile_page()
        "settings": _settings_page()

func _home_page():
    _panel(page_root,Rect2(55,180,430,420),Color(0.035,0.055,0.12,0.88))
    _label(page_root,"ENTER THE ARENA",Vector2(88,215),Vector2(360,48),30,Color(0.95,0.83,0.48))
    _label(page_root,"Choose your champion.\nMaster the arcane arts.\nBecome the last one standing.",Vector2(90,285),Vector2(350,120),21,Color(0.78,0.84,1))
    _button(page_root,"⚔  PLAY SOLO",Vector2(88,440),Vector2(360,58),start_match,true)
    _label(page_root,"WINS  %d     HERO  %s"%[wins,hero_names[selected_hero]],Vector2(90,525),Vector2(350,32),17,Color(0.65,0.82,1))
    _button(page_root,"HEROES",Vector2(525,220),Vector2(190,66),func():show_page("heroes"))
    _button(page_root,"STORE",Vector2(735,220),Vector2(190,66),func():show_page("store"))
    _button(page_root,"POWERS",Vector2(945,220),Vector2(190,66),func():show_page("powers"))
    _button(page_root,"BATTLE PASS",Vector2(525,310),Vector2(190,66),func():show_page("pass"))
    _button(page_root,"MAGIC WHEEL",Vector2(735,310),Vector2(190,66),func():show_page("wheel"))
    _button(page_root,"PROFILE",Vector2(945,310),Vector2(190,66),func():show_page("profile"))
    _button(page_root,"SETTINGS",Vector2(735,410),Vector2(190,58),func():show_page("settings"))
    _label(page_root,"MAGIC ARENA  /  LOCAL SEASON 01",Vector2(58,665),Vector2(600,24),14,Color(0.5,0.6,0.8))

func _heroes_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"CHOOSE YOUR HERO",Vector2(90,185),Vector2(500,50),30,Color(0.95,0.83,0.48))
    var colors=[Color(0.18,0.68,1),Color(0.75,0.35,1),Color(0.15,0.9,0.72),Color(1,0.55,0.18),Color(0.95,0.28,0.48),Color(0.9,0.82,0.32)]
    for i in range(6):
        var x=90+(i%3)*365
        var y=255+(i/3)*155
        var card=_panel(page_root,Rect2(x,y,325,125),Color(0.09,0.12,0.24,0.96))
        var swatch=ColorRect.new()
        swatch.color=colors[i]
        swatch.position=Vector2(x+18,y+20)
        swatch.size=Vector2(70,84)
        page_root.add_child(swatch)
        _label(page_root,hero_names[i],Vector2(x+108,y+25),Vector2(170,30),22)
        _label(page_root,"ARCANE CLASS  •  %s"%["Warden","Shade","Tide","Flame","Storm","Light"][i],Vector2(x+108,y+60),Vector2(205,24),13,Color(0.62,0.72,0.95))
        var index=i
        _button(page_root,"SELECT",Vector2(x+108,y+87),Vector2(170,30),func():_select_hero(index),i==selected_hero)
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _select_hero(index):
    selected_hero=index
    _save_profile()
    show_page("heroes")

func _store_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"ARCANE MARKET",Vector2(90,185),Vector2(500,50),30,Color(0.95,0.83,0.48))
    var items=[["Aether Aura","250"],["Royal Crest","400"],["Mystic Trail","350"],["Crystal Skin","500"]]
    for i in range(items.size()):
        var x=95+i*275
        _panel(page_root,Rect2(x,270,235,230),Color(0.09,0.12,0.24,0.98))
        _label(page_root,items[i][0],Vector2(x+16,300),Vector2(205,35),19)
        _label(page_root,"✦  "+items[i][1],Vector2(x+16,355),Vector2(200,30),22,Color(1,0.82,0.36))
        var cost=int(items[i][1])
        var item_name: String = items[i][0]
        var owned = owned_items.has(item_name)
        _button(page_root,"OWNED" if owned else "UNLOCK",Vector2(x+16,430),Vector2(200,42),func():_buy_item(item_name,cost),owned)
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _buy_item(item_name: String, cost: int):
    if owned_items.has(item_name):
        show_page("store")
        return
    if gems >= cost:
        gems -= cost
        owned_items.append(item_name)
        _save_profile()
    show_page("store")

func _powers_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"POWER MASTERY",Vector2(90,185),Vector2(500,50),30,Color(0.95,0.83,0.48))
    var names=["Arc Bolt","Nova Burst","Aegis Shield"]
    var desc=["Fast homing magic projectile","Area pulse around your hero","Blocks incoming magic for 5 seconds"]
    for i in range(3):
        var y=270+i*105
        _panel(page_root,Rect2(100,y,1040,82),Color(0.09,0.12,0.24,0.98))
        _label(page_root,names[i],Vector2(125,y+12),Vector2(250,28),21)
        _label(page_root,desc[i],Vector2(390,y+16),Vector2(450,28),16,Color(0.68,0.76,0.95))
        _label(page_root,["SPACE","Q","E"][i],Vector2(925,y+16),Vector2(120,28),20,Color(0.55,0.85,1))
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _pass_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"SEASON 01  •  STARFALL",Vector2(90,185),Vector2(700,50),30,Color(0.95,0.83,0.48))
    _label(page_root,"Earn progress by winning arena matches. Season rewards are cosmetic.",Vector2(100,270),Vector2(950,40),19)
    for i in range(5):
        _panel(page_root,Rect2(100+i*205,370,175,105),Color(0.12,0.16,0.3,0.98))
        _label(page_root,"TIER %02d"%(i+1),Vector2(118+i*205,390),Vector2(140,30),18)
        _label(page_root,"✦  %d"%[(50),(75),(100),(125),(150)][i],Vector2(118+i*205,430),Vector2(140,28),19,Color(1,0.82,0.36))
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _wheel_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"CELESTIAL REWARD",Vector2(90,185),Vector2(600,50),30,Color(0.95,0.83,0.48))
    _label(page_root,"A cosmetic reward preview. No real-money or betting mechanic.",Vector2(100,270),Vector2(850,40),19,Color(0.7,0.78,0.95))
    _button(page_root,"CLAIM FREE DAILY GIFT",Vector2(390,390),Vector2(420,70),_claim_daily,true)
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _claim_daily():
    var today = int(Time.get_unix_time_from_system() / 86400.0)
    if daily_claim_day != today:
        gems += 50
        daily_claim_day = today
        _save_profile()
    show_page("wheel")

func _profile_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"PLAYER PROFILE",Vector2(90,185),Vector2(500,50),30,Color(0.95,0.83,0.48))
    _label(page_root,"PANKO PLAYER",Vector2(110,285),Vector2(350,45),27)
    _label(page_root,"Wins: %d"%wins,Vector2(110,355),Vector2(240,35),20)
    _label(page_root,"Gems: %d"%gems,Vector2(110,405),Vector2(240,35),20,Color(1,0.82,0.36))
    _label(page_root,"Account: Local guest profile",Vector2(110,455),Vector2(500,30),17,Color(0.65,0.75,0.95))
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func _settings_page():
    _panel(page_root,Rect2(55,160,1160,475),Color(0.035,0.055,0.12,0.9))
    _label(page_root,"SETTINGS",Vector2(90,185),Vector2(500,50),30,Color(0.95,0.83,0.48))
    _label(page_root,"Graphics: Mobile / Compatibility renderer",Vector2(110,285),Vector2(600,35),20)
    _label(page_root,"Controls: WASD / arrows + touch buttons",Vector2(110,345),Vector2(650,35),20)
    _label(page_root,"Online services: not connected in this build",Vector2(110,405),Vector2(650,35),20,Color(0.75,0.78,0.9))
    _button(page_root,"BACK",Vector2(1000,655),Vector2(180,45),func():show_page("home"))

func start_match():
    for node in get_tree().get_nodes_in_group("fighters"):
        node.queue_free()
    player=FIGHTER.new()
    player.is_player=true
    player.team_id=0
    player.hero_id=selected_hero
    player.position=Vector3(0,0.2,0)
    player.name="Player"
    add_child(player)
    player.defeated.connect(_on_fighter_defeated)
    camera_target=player
    for i in range(10):
        var bot=FIGHTER.new()
        bot.is_player=false
        bot.team_id=i+1
        bot.hero_id=(i+1)%6
        var a=TAU*float(i)/10.0
        bot.position=Vector3(cos(a)*11,0.2,sin(a)*11)
        bot.target=player
        bot.name="ArenaBot_%02d"%i
        add_child(bot)
        bot.add_to_group("fighters")
        bot.defeated.connect(_on_fighter_defeated)
    player.add_to_group("fighters")
    fighters_left=10
    match_time=0
    match_elapsed=0.0
    match_paused=false
    match_active=true
    page_root.visible=false
    battle_hud.visible=true
    _refresh_hud()

func _on_fighter_defeated(fighter):
    if fighter == player:
        match_active=false
        status_label.text="MATCH OVER  •  RETURN TO LOBBY"
        _button(battle_hud,"LOBBY",Vector2(540,320),Vector2(200,60),func():show_page("home"),true)
    else:
        fighters_left=maxi(0,fighters_left-1)
        if fighters_left==0 and player and player.alive:
            wins+=1
            gems+=100
            _save_profile()
            match_active=false
            status_label.text="VICTORY  •  +100 GEMS"
            _button(battle_hud,"LOBBY",Vector2(540,320),Vector2(200,60),func():show_page("home"),true)
    _refresh_hud()

func _build_battle_hud():
    var top=_panel(battle_hud,Rect2(20,18,310,88),Color(0.02,0.04,0.1,0.8))
    _label(battle_hud,"PANKO",Vector2(38,26),Vector2(150,28),18,Color(0.65,0.82,1))
    health_bar=ProgressBar.new()
    health_bar.position=Vector2(38,62)
    health_bar.size=Vector2(260,22)
    health_bar.max_value=100
    health_bar.value=100
    battle_hud.add_child(health_bar)
    status_label=_label(battle_hud,"10 RIVALS REMAIN",Vector2(470,25),Vector2(350,38),22,Color(0.95,0.84,0.55))
    _button(battle_hud,"✦ ATTACK",Vector2(1000,490),Vector2(210,58),_on_attack_pressed,true)
    _button(battle_hud,"NOVA  Q",Vector2(1000,558),Vector2(100,55),_on_burst_pressed)
    _button(battle_hud,"SHIELD  E",Vector2(1110,558),Vector2(100,55),_on_shield_pressed)
    _button(battle_hud,"DASH  ⇧",Vector2(1000,624),Vector2(210,55),_on_dash_pressed)
    _button(battle_hud,"Ⅱ",Vector2(1110,24),Vector2(100,44),_toggle_pause)

func _refresh_hud():
    if player and is_instance_valid(player):
        health_bar.value=player.health
    if match_active:
        status_label.text="WAVE 1   •   %d ENEMIES   •   %02d:%02d"%[fighters_left,floori(match_elapsed/60.0),int(fmod(match_elapsed,60.0))]

func _process(delta):
    if match_active and not match_paused:
        match_time+=delta
        match_elapsed+=delta
        _refresh_hud()
        if camera_target and is_instance_valid(camera_target):
            var desired=camera_target.global_position+Vector3(0,18,22)
            cam.global_position=cam.global_position.lerp(desired,delta*3.0)
            cam.look_at(camera_target.global_position+Vector3(0,0.5,0),Vector3.UP)

func _input(event):
    if not match_active or player==null: return
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < 330 and event.position.y > 300:
                joystick_touch=event.index
                joystick_origin=event.position
        elif event.index==joystick_touch:
            joystick_touch=-1
            for action in ["move_forward","move_back","move_left","move_right"]:
                Input.action_release(action)
    elif event is InputEventScreenDrag and event.index==joystick_touch:
        var v=(event.position-joystick_origin).limit_length(90.0)/90.0
        Input.action_release("move_forward"); Input.action_release("move_back")
        Input.action_release("move_left"); Input.action_release("move_right")
        if v.y < -0.2: Input.action_press("move_forward",abs(v.y))
        if v.y > 0.2: Input.action_press("move_back",abs(v.y))
        if v.x < -0.2: Input.action_press("move_left",abs(v.x))
        if v.x > 0.2: Input.action_press("move_right",abs(v.x))

func _on_attack_pressed():
    if player and is_instance_valid(player):
        player.cast_spell("attack")

func _on_burst_pressed():
    if player and is_instance_valid(player):
        player.cast_spell("burst")

func _on_shield_pressed():
    if player and is_instance_valid(player):
        player.activate_shield()

func _on_dash_pressed():
    if player and is_instance_valid(player):
        player.dash_forward()
