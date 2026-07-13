class_name Player3D extends CharacterBody3D

@export_range(0.0, 1.0, 0.01) var sensitivity: float = 0.1

@onready var camera_pivot: Node3D = $"Camera Pivot"
@onready var camera: Camera3D = $"Camera Pivot/SpringArm3D/Camera"

@export var speed: float = 10.0

@export var acceleration: float = 20.0
@export var rotation_speed: float = 10.0

@export var gravity: float = -30.0

@export var jump_height: float = 15.0

@onready var anim_tree: AnimationTree = $Model/AnimationTree
@onready var model: Node3D = $Model

var run_val: float = 0.0
var jump_val: float = 0.0

@export var blend_speed: float = 8.0

enum STATES {IDLE, RUN, JUMP}

var cs: STATES = STATES.IDLE

var camera_direction: Vector2 = Vector2.ZERO
var last_movement_direction: Vector3 = Vector3.BACK

func _unhandled_input(event: InputEvent) -> void:
	var camera_motion: bool = (
		event is InputEventMouseMotion 
		and
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED 
	)
	
	if camera_motion:
		camera_direction = event.relative * sensitivity
		
	if event.is_action_pressed("Click"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE 


func _process(delta: float) -> void:
	
	match_anim(delta)
	
	anim_update()
	
	camera_rotation(delta)


func anim_update() -> void:
	anim_tree["parameters/Run/blend_amount"] = run_val
	anim_tree["parameters/Jump/blend_amount"] = jump_val


func match_anim(delta: float) -> void:
	match cs:
		STATES.IDLE:
			run_val = lerpf(run_val, 0.0, blend_speed * delta)
			jump_val = lerpf(jump_val, 0.0, blend_speed * delta)
		STATES.RUN:
			run_val = lerpf(run_val, 1.0, blend_speed * delta)
			jump_val = lerpf(jump_val, 0.0, blend_speed * delta)
		STATES.JUMP:
			run_val = lerpf(run_val, 0.0, blend_speed * delta)
			jump_val = lerpf(jump_val, 1.0, blend_speed * delta)


func camera_rotation(delta: float) -> void:
	camera_pivot.rotation.x += camera_direction.y * delta
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-90), deg_to_rad(60))
	
	camera_pivot.rotation.y -= camera_direction.x * delta
	
	camera_direction = Vector2.ZERO


func _physics_process(delta: float) -> void:
	
	movement(delta)
	
	air(delta)
	
	move_and_slide()


func movement(delta: float) -> void:
	
	var input: Vector2 = Input.get_vector("Left", "Right", "Forward", "Backward")
	
	var forward: Vector3 = camera.global_basis.z
	var right: Vector3 = camera.global_basis.x
	
	var move_direction: Vector3 = forward * input.y + right * input.x
	
	move_direction = move_direction.normalized()
	
	var horizontal = Vector3(move_direction.x, 0, move_direction.z) * speed
	velocity.x = move_toward(velocity.x, horizontal.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, horizontal.z, acceleration * delta)
	
	var vel: float = move_direction.length()
	
	if vel > 0.2:
		last_movement_direction = move_direction
		
	var target_dir: float = Vector3.BACK.signed_angle_to(last_movement_direction, Vector3.UP)
	
	model.rotation.y = rotate_toward(model.rotation.y, target_dir, rotation_speed * delta)
	
		
	if vel > 0:
		cs = STATES.RUN
	else:
		cs = STATES.IDLE


func air(delta: float) -> void:
	
	if is_on_floor():
		if Input.is_action_just_pressed("Jump"):
			velocity.y = jump_height
			cs = STATES.JUMP
	else:
		cs = STATES.JUMP
		velocity.y += gravity * delta
