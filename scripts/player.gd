extends CharacterBody3D

var walk_speed := 6.0
const JUMP_VELOCITY := 5.5
var sync_timer := 0.0
var camera: Camera3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.48
	mesh.height = 1.8
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#4cc9f0") if is_multiplayer_authority() else Color("#f4a261")
	visual.material_override = material
	add_child(visual)
	camera = Camera3D.new()
	camera.position = Vector3(0, 4.5, 7)
	camera.rotation_degrees = Vector3(-25, 0, 0)
	camera.current = is_multiplayer_authority()
	add_child(camera)

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed)
		velocity.z = move_toward(velocity.z, 0, walk_speed)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
	move_and_slide()
	sync_timer += delta
	if sync_timer >= 0.07 and multiplayer.multiplayer_peer != null:
		sync_timer = 0.0
		rpc("receive_position", global_position, rotation.y)

@rpc("any_peer", "call_remote", "unreliable")
func receive_position(pos: Vector3, rot_y: float) -> void:
	if is_multiplayer_authority():
		return
	global_position = global_position.lerp(pos, 0.55)
	rotation.y = rot_y
