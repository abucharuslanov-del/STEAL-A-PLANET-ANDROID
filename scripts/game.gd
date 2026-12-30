extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const BIOMES = [
	["Grassland", Color("#55bd72"), 10], ["Lava", Color("#e65b32"), 20],
	["Ice", Color("#8bdcf5"), 30], ["Crystal", Color("#a47cf2"), 40],
	["Shadow", Color("#35334f"), 50], ["Heaven", Color("#f5e8a6"), 60],
	["Cyber", Color("#27d9d0"), 70], ["Galaxy", Color("#6d55d9"), 80],
	["Toxic", Color("#9bc83e"), 90], ["Storm", Color("#647fba"), 100],
	["Candy", Color("#ed83c4"), 120], ["Cosmic", Color("#e0a4ff"), 150]
]
var players := {}
var cash := 0
var speed_level := 1
var cash_label: Label
var status_label: Label
var ip_input: LineEdit
var monster: CharacterBody3D

func _ready() -> void:
	_make_environment()
	_make_world()
	_make_ui()
	_spawn_player(multiplayer.get_unique_id())
	_make_monster()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _make_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.9)
	env.ambient_light_energy = 0.7
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.2
	add_child(sun)

func _make_world() -> void:
	_box(Vector3(0, -0.6, 0), Vector3(150, 1, 150), Color("#17233f"))
	_box(Vector3(0, 0.05, 0), Vector3(14, 0.25, 14), Color("#253b5c"))
	_box(Vector3(0, 0.35, 0), Vector3(7, 0.5, 7), Color("#42b7a6"))
	_box(Vector3(0, 0.8, -4), Vector3(4, 2, 0.6), Color("#e9c46a"))
	for i in range(BIOMES.size()):
		var angle := TAU * float(i) / 12.0
		var pos := Vector3(cos(angle) * 27.0, 0, sin(angle) * 27.0)
		var color: Color = BIOMES[i][1]
		_box(pos + Vector3(0, -0.2, 0), Vector3(13, 0.5, 13), color)
		var orb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 2.4
		sphere.height = 4.8
		orb.mesh = sphere
		orb.position = pos + Vector3(0, 3, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color.lightened(0.25)
		mat.metallic = 0.25
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.3
		orb.material_override = mat
		add_child(orb)
		var label := Label3D.new()
		label.text = str(BIOMES[i][0])
		label.position = pos + Vector3(0, 6.2, 0)
		label.font_size = 48
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)
		_collectible(pos + Vector3(0, 1, 4), i)

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _collectible(pos: Vector3, biome_id: int) -> void:
	var area := Area3D.new()
	area.position = pos
	area.set_meta("biome_id", biome_id)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.65
	sphere.height = 1.3
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffe66d")
	mat.emission_enabled = true
	mat.emission = Color("#ffbd35")
	mat.emission_energy_multiplier = 0.8
	mesh.material_override = mat
	area.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.3
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(_on_collect.bind(area))
	add_child(area)

func _on_collect(body: Node3D, area: Area3D) -> void:
	if not body.is_in_group("players") or not body.is_multiplayer_authority():
		return
	var id: int = area.get_meta("biome_id", 0)
	var amount: int = int(BIOMES[id][2])
	cash += amount
	cash_label.text = "PLANET COINS: %d" % cash
	area.queue_free()
	if multiplayer.is_server():
		rpc("set_cash", cash)

@rpc("authority", "call_local", "reliable")
func set_cash(value: int) -> void:
	cash = value
	if is_instance_valid(cash_label):
		cash_label.text = "PLANET COINS: %d" % cash

func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(300, 210)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var title := Label.new()
	title.text = "STEAL A PLANET  |  3D"
	title.add_theme_font_size_override("font_size", 21)
	col.add_child(title)
	cash_label = Label.new()
	cash_label.text = "PLANET COINS: 0"
	col.add_child(cash_label)
	status_label = Label.new()
	status_label.text = "Multiplayer: offline"
	col.add_child(status_label)
	var host := Button.new()
	host.text = "HOST MULTIPLAYER"
	host.pressed.connect(_host_game)
	col.add_child(host)
	ip_input = LineEdit.new()
	ip_input.text = "127.0.0.1"
	ip_input.placeholder_text = "Host IP address"
	col.add_child(ip_input)
	var join := Button.new()
	join.text = "JOIN GAME"
	join.pressed.connect(_join_game)
	col.add_child(join)
	var speed := Button.new()
	speed.text = "SPEED UPGRADE (50 COINS)"
	speed.pressed.connect(_upgrade_speed)
	col.add_child(speed)
	var help := Label.new()
	help.text = "WASD / arrows: move   Space: jump"
	col.add_child(help)
	# Large on-screen controls for Android touch screens.
	_add_touch_key(layer, "▲", "move_forward", Vector2(112, 500))
	_add_touch_key(layer, "◀", "move_left", Vector2(35, 565))
	_add_touch_key(layer, "▼", "move_back", Vector2(112, 565))
	_add_touch_key(layer, "▶", "move_right", Vector2(189, 565))
	_add_touch_key(layer, "JUMP", "jump", Vector2(1050, 550))

func _add_touch_key(layer: CanvasLayer, caption: String, action: String, pos: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.custom_minimum_size = Vector2(68, 62)
	button.add_theme_font_size_override("font_size", 22)
	layer.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))

func _host_game() -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(2456, 8)
	if err != OK:
		status_label.text = "Host error: %s" % err
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "Hosting on port 2456"

func _join_game() -> void:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip_input.text.strip_edges(), 2456)
	if err != OK:
		status_label.text = "Join error: %s" % err
		return
	multiplayer.multiplayer_peer = peer
	status_label.text = "Connecting..."

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		rpc("spawn_remote_player", id)
	status_label.text = "Player connected: %d" % id

@rpc("authority", "call_local", "reliable")
func spawn_remote_player(id: int) -> void:
	_spawn_player(id)

func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	status_label.text = "Player disconnected"

func _spawn_player(id: int) -> void:
	if players.has(id):
		return
	var p := CharacterBody3D.new()
	p.name = "Player_%d" % id
	p.set_script(PLAYER_SCRIPT)
	p.set_multiplayer_authority(id)
	p.position = Vector3(float(players.size()) * 2.0, 1.2, 5)
	add_child(p)
	players[id] = p
	p.add_to_group("players")

func _make_monster() -> void:
	monster = CharacterBody3D.new()
	monster.name = "PlanetGuardian"
	monster.position = Vector3(0, 1, -13)
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 1.15
	capsule.height = 3.4
	mesh.mesh = capsule
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#a83e78")
	mat.emission_enabled = true
	mat.emission = Color("#4d103c")
	mesh.material_override = mat
	monster.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.15
	shape.height = 3.4
	col.shape = shape
	monster.add_child(col)
	add_child(monster)

func _process(delta: float) -> void:
	if not multiplayer.is_server() or not is_instance_valid(monster):
		return
	var target: Node3D
	var best := 99999.0
	for p in players.values():
		if is_instance_valid(p):
			var distance := monster.global_position.distance_to(p.global_position)
			if distance < best:
				best = distance
				target = p
	if target and best > 2.5:
		var dir := (target.global_position - monster.global_position).normalized()
		monster.velocity.x = dir.x * 2.8
		monster.velocity.z = dir.z * 2.8
		monster.move_and_slide()
	elif target and best <= 2.5 and target.is_multiplayer_authority():
		target.global_position = Vector3(0, 1.2, 5)

func _upgrade_speed() -> void:
	if cash < 50:
		status_label.text = "Need 50 coins for speed upgrade"
		return
	cash -= 50
	speed_level += 1
	cash_label.text = "PLANET COINS: %d | SPEED LVL %d" % [cash, speed_level]
	for p in players.values():
		if p.is_multiplayer_authority():
			p.walk_speed = 6.0 + float(speed_level) * 1.5
