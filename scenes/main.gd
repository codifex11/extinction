extends Node

var ground2: Node2D
var stump_scene = preload("res://scenes/stump.tscn")
var rock_scene = preload("res://scenes/rock.tscn")
var barrel_scene = preload("res://scenes/barrel.tscn")
var bird_scene = preload("res://scenes/bird.tscn")
var obstacle_types := [stump_scene, rock_scene, barrel_scene]
var obstacles := []
var bird_heights := [200, 390]

const DINO_START_POS := Vector2i(150, 485)
const CAM_START_POS := Vector2i(576, 324)

var difficulty : int
var difficulty_bonus : int = 0
const MAX_DIFFICULTY : int = 2
var score : float
const SCORE_MODIFIER : int = 10
var high_score : int = 0
var speed : float
const START_SPEED : float = 10.0
const MAX_SPEED : int = 25
const SPEED_MODIFIER : int = 5000
var speed_multiplier : float = 1.0
const MAX_LIVES : int = 5
var current_lives : int
var obstacle_hit_current = null
const MAX_SPEED_UPGRADES : int = 5
const MAX_RESTART_USES : int = 5
var speed_upgrades_taken : int
var restart_uses_taken : int
var screen_size : Vector2
var ground_height : float
var ground_y : float
var game_running : bool
var last_obs
@export var obstacle_y_offset: int = 65 

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen_size = get_viewport().get_visible_rect().size

	var ground1 = $Ground
	ground2 = ground1.duplicate()
	add_child(ground2)

	for ground in [ground1, ground2]:
		var sprite = ground.get_node("Sprite2D")
		var texture_width = sprite.texture.get_width()
		if texture_width > 0:
			sprite.scale.x = screen_size.x / texture_width

	ground1.position.x = CAM_START_POS.x - screen_size.x / 2 
	ground2.position.x = ground1.position.x + screen_size.x  

	var ground_sprite = $Ground.get_node("Sprite2D")
	var ground_texture = ground_sprite.texture
	await get_tree().process_frame
	var ground_global_y = ground_sprite.global_position.y
	ground_height = ground_texture.get_height() * ground_sprite.scale.y
	ground_y = ground_global_y - (ground_height / 2)

	$GameOver.get_node("Button").pressed.connect(new_game)
	$CollisionMenu.get_node("BtnSacrifice").pressed.connect(_on_sacrifice_pressed)
	$CollisionMenu/BtnSpeed.pressed.connect(_on_speed_pressed)
	$CollisionMenu/BtnDiff.pressed.connect(_on_restart_pressed)
	new_game()

func _process(_delta):
	if game_running:
		var base_speed = START_SPEED + (score / SPEED_MODIFIER)
		speed = min(base_speed * speed_multiplier, MAX_SPEED)
		adjust_difficulty()
		generate_obs()

		$Dino.position.x += speed
		$Camera2D.position.x += speed
		score += speed
		show_score()

		var ground_width = screen_size.x
		for ground in [$Ground, ground2]:
			ground.position.x -= speed * _delta
			var camera_left = $Camera2D.position.x - screen_size.x / 2
			if ground.position.x + ground_width < camera_left + ground_width * 0.1:
				var other_ground = ground2 if ground == $Ground else $Ground
				ground.position.x = other_ground.position.x + ground_width

		for i in range(obstacles.size() - 1, -1, -1):
			var obs = obstacles[i]
			if obs.position.x < ($Camera2D.position.x - screen_size.x):
				remove_obs(obs)
	else:
		if not $CollisionMenu.visible and not $GameOver.visible:
			if Input.is_action_pressed("ui_accept"):
				game_running = true
				$HUD.get_node("StartLabel").hide()
				$Dino.run()

func _unhandled_input(event):
	if $CollisionMenu.visible and get_tree().paused:
		if event.is_action_pressed("sacrifice_life") and not $CollisionMenu/BtnSacrifice.disabled:
			_on_sacrifice_pressed()
		elif event.is_action_pressed("increase_speed") and not $CollisionMenu/BtnSpeed.disabled:
			_on_speed_pressed()
		elif event.is_action_pressed("increase_difficulty") and not $CollisionMenu/BtnDiff.disabled:
			_on_restart_pressed()

func new_game():
	score = 0.0
	difficulty = 0
	current_lives = MAX_LIVES
	speed_multiplier = 1.0
	difficulty_bonus = 0
	obstacle_hit_current = null
	speed_upgrades_taken = 0
	restart_uses_taken = 0
	update_lives_hud()
	show_score()
	game_running = false
	get_tree().paused = false
	clear_all_obstacles()
	$Dino.position = DINO_START_POS
	$Dino.reset()
	$Camera2D.position = CAM_START_POS
	$Ground.position.x = CAM_START_POS.x - screen_size.x / 2
	if is_instance_valid(ground2):
		ground2.position.x = $Ground.position.x + screen_size.x
	$HUD.get_node("StartLabel").show()
	$GameOver.hide()
	$CollisionMenu.hide()

func clear_all_obstacles():
	for obs in obstacles:
		if is_instance_valid(obs):
			obs.queue_free()
	obstacles.clear()

func generate_obs():
	if obstacles.is_empty() or (is_instance_valid(last_obs) and last_obs.position.x < score + randi_range(300, 500)):
		var effective_difficulty = min(difficulty + difficulty_bonus, MAX_DIFFICULTY + 2)
		var max_obs_cluster = clamp(int(effective_difficulty) + 1, 1, 3)
		var obs_type = obstacle_types[randi() % obstacle_types.size()]
		var obs
		for i in range(randi() % max_obs_cluster + 1):
			obs = obs_type.instantiate()
			var sprite = obs.get_node("Sprite2D")
			var obs_height = sprite.texture.get_height()
			var obs_scale = sprite.scale
			var obs_x : int = $Camera2D.position.x + screen_size.x / 2 + randi_range(100, 300) + (i * 100)
			var obs_y = ground_y - (obs_height * obs_scale.y / 2) + obstacle_y_offset
			last_obs = obs
			add_obs(obs, obs_x, obs_y)
		if effective_difficulty >= MAX_DIFFICULTY:
			if (randi() % 10) < (3 + difficulty_bonus):
				obs = bird_scene.instantiate()
				var obs_x : int = $Camera2D.position.x + screen_size.x / 2 + randi_range(200, 400)
				var obs_y : int = bird_heights[randi() % bird_heights.size()]
				add_obs(obs, obs_x, obs_y)
				if is_instance_valid(last_obs) and obs.position.x > last_obs.position.x:
					last_obs = obs

func add_obs(obs, x, y):
	obs.position = Vector2i(x, y)
	add_child(obs)
	obstacles.append(obs)
	obs.body_entered.connect(_on_obstacle_hit.bind(obs))

func remove_obs(obs):
	if obstacles.has(obs):
		obstacles.erase(obs)
	if is_instance_valid(obs):
		obs.queue_free()

func _on_obstacle_hit(body, obs_instance):
	if body.name == "Dino":
		handle_collision(obs_instance)

func handle_collision(obs_instance):
	get_tree().paused = true
	game_running = false
	obstacle_hit_current = obs_instance
	if current_lives > 0:
		$CollisionMenu.show()
		$CollisionMenu/BtnSacrifice.disabled = false
		$CollisionMenu/BtnSacrifice.text = "Sacrifice 1 Life (L) (" + str(current_lives) + " left)"
		var speed_left = MAX_SPEED_UPGRADES - speed_upgrades_taken
		if speed_upgrades_taken >= MAX_SPEED_UPGRADES:
			$CollisionMenu/BtnSpeed.disabled = true
			$CollisionMenu/BtnSpeed.text = "Speed Maxed Out"
		else:
			$CollisionMenu/BtnSpeed.disabled = false
			$CollisionMenu/BtnSpeed.text = "Increase Speed (S) (" + str(speed_left) + " left)"
		var restart_left = MAX_RESTART_USES - restart_uses_taken
		if restart_uses_taken >= MAX_RESTART_USES:
			$CollisionMenu/BtnDiff.disabled = true
			$CollisionMenu/BtnDiff.text = "Restart Maxed Out"
		else:
			$CollisionMenu/BtnDiff.disabled = false
			$CollisionMenu/BtnDiff.text = "Restart (Half Score) (D) (" + str(restart_left) + " left)"
	else:
		true_game_over()

func _on_sacrifice_pressed():
	current_lives -= 1
	update_lives_hud()
	continue_game()

func _on_speed_pressed():
	speed_upgrades_taken += 1
	speed_multiplier *= 1.15
	continue_game()

func _on_restart_pressed():
	restart_uses_taken += 1
	score *= 0.5
	clear_nearby_obstacles($Dino.position.x, 400)
	update_lives_hud()
	show_score()
	$CollisionMenu.hide()
	if is_instance_valid(obstacle_hit_current):
		remove_obs(obstacle_hit_current)
		obstacle_hit_current = null
	get_tree().paused = false
	game_running = true
	$Dino.run()

func continue_game():
	$CollisionMenu.hide()
	if is_instance_valid(obstacle_hit_current):
		remove_obs(obstacle_hit_current)
		obstacle_hit_current = null
	clear_nearby_obstacles($Dino.position.x, 300)
	get_tree().paused = false
	game_running = true
	$Dino.run()

func true_game_over():
	check_high_score()
	$CollisionMenu.hide()
	$GameOver.show()

func show_score():
	$HUD.get_node("ScoreLabel").text = "SCORE: " + str(int(score / SCORE_MODIFIER))

func update_lives_hud():
	$HUD.get_node("LivesLabel").text = "LIVES: " + str(current_lives)

func check_high_score():
	if score > high_score:
		high_score = int(score)
		$HUD.get_node("HighScoreLabel").text = "HIGH SCORE: " + str(int(high_score / SCORE_MODIFIER))

func adjust_difficulty():
	difficulty = min(int(score / SPEED_MODIFIER), MAX_DIFFICULTY)

func clear_nearby_obstacles(center_x: float, radius: float) -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		var obs = obstacles[i]
		if is_instance_valid(obs) and abs(obs.position.x - center_x) <= radius:
			remove_obs(obs)
