extends CharacterBody2D

# Physics variables
const GRAVITY : int = 4200
const JUMP_SPEED : int = -1600
const DUCK_SPEED_BONUS : int = 5000 # Helps get down faster

var is_active : bool = false

@onready var animated_sprite : AnimatedSprite2D = $AnimatedSprite2D
@onready var col_run : CollisionShape2D = $RunCollision
@onready var col_duck : CollisionShape2D = $DuckCollision

func _ready():
	reset()

func reset():
	is_active = false
	velocity = Vector2.ZERO
	if animated_sprite:
		animated_sprite.play("idle")
	setup_collision_shapes(false)

func run():
	is_active = true
	if animated_sprite:
		animated_sprite.play("run")

func _physics_process(delta):
	# If game hasn't started or is paused, don't process physics
	if not is_active:
		return
	velocity.y += GRAVITY * delta
	if is_on_floor():
		if Input.is_action_pressed("ui_down"):
			# Ducking
			setup_collision_shapes(true)
			if animated_sprite.animation != "duck":
				animated_sprite.play("duck")
		else:
			# Running
			setup_collision_shapes(false)
			if animated_sprite.animation != "run":
				animated_sprite.play("run")
			
			# Jump
			if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up"):
				velocity.y = JUMP_SPEED
	else:
		setup_collision_shapes(false)
		if animated_sprite.animation != "jump":
			animated_sprite.play("jump")
			
		if Input.is_action_pressed("ui_down"):
			velocity.y += DUCK_SPEED_BONUS * delta

	move_and_slide()

func setup_collision_shapes(is_ducking: bool):
	if not col_run or not col_duck: return
	
	if is_ducking:
		col_duck.disabled = false
		col_run.disabled = true
	else:
		col_duck.disabled = true
		col_run.disabled = false
