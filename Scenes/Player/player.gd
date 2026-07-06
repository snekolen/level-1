extends CharacterBody2D

@export var move_speed: float = 100 # Can be modified in inspector
@export var acceleration: float = 10
@export var push_strength: float = 300

var is_attacking:bool = false
var can_interact:bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_treasure_label()
	update_hp_bar()
	if SceneManager.player_spawn_position != Vector2(0, 0):
		position = SceneManager.player_spawn_position

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:
	if SceneManager.player_hp <= 0:
		return
		
	if not is_attacking:
		move_player()
	push_blocks()
	update_treasure_label()
	
	if Input.is_action_just_pressed("interact") and not can_interact:
		attack()
		
	move_and_slide()
	
	
func move_player():
	var move_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = velocity.move_toward(move_vector * move_speed, acceleration)
	
	if velocity.x > 0:
		$AnimatedSprite2D.play("move_right")
		$InteractArea2D.position = Vector2(5, 2)
	elif velocity.y > 0:
		$AnimatedSprite2D.play("move_down")
		$InteractArea2D.position = Vector2(0, 8)
	elif velocity.x < 0:
		$AnimatedSprite2D.play("move_left")
		$InteractArea2D.position = Vector2(-5, 2)
	elif velocity.y < 0:
		$AnimatedSprite2D.play("move_up")
		$InteractArea2D.position = Vector2(0, -4)
	else:
		$AnimatedSprite2D.stop()
		
		
func push_blocks():
	# Get last collision
	# Check if it's the block
	# If it's the block, push it
	var collision: KinematicCollision2D = get_last_slide_collision()
	
	if collision:
		var collider_node = collision.get_collider()
		
		if collider_node.is_in_group("Pushable"):
			var collision_normal: Vector2 = collision.get_normal()
			collider_node.apply_central_force(-collision_normal * push_strength)


func update_treasure_label():
	var treasure_amount: int = SceneManager.opened_chests.size()
	$CanvasLayer/Panel/TreasureLabel.text = str(treasure_amount)
	
	
func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("interactable"):
		can_interact = true
		body.can_interact = true


func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("interactable"):
		can_interact = false
		body.can_interact = false


func _on_hitbox_area_2d_body_entered(body: Node2D) -> void:
	SceneManager.player_hp -= 1
	update_hp_bar()
	if SceneManager.player_hp <= 0:
		die()
		
	body.play_damage_sfx()
		
	var distance_to_player: Vector2 = global_position - body.global_position
	var knockback_direction: Vector2 = distance_to_player.normalized()
	var knockback_strength: float = 200
	velocity += knockback_direction * knockback_strength
	
	
	var flash_white_color: Color = Color(30, 30, 30)
	modulate = flash_white_color
	await get_tree().create_timer(0.2).timeout
	
	var original_color: Color = Color(1, 1, 1)
	modulate = original_color
	
	
func die():
	$AnimatedSprite2D.play("death")
	if $DeathTimer.is_stopped():
		$DeathTimer.start()
	
	# Code below used to be in _on_death_timer_timeout()
	await get_tree().create_timer(1).timeout
	get_tree().call_deferred("reload_current_scene")
	SceneManager.player_hp = 4
	
	
func _on_death_timer_timeout() -> void:
	pass
	
		
func update_hp_bar():
	if SceneManager.player_hp >= 4:
		%HPBar.play("4_hp")
	elif SceneManager.player_hp == 3:
		%HPBar.play("3_hp")
	elif SceneManager.player_hp == 2:
		%HPBar.play("2_hp")
	elif SceneManager.player_hp == 1:
		%HPBar.play("1_hp")
	else:
		%HPBar.play("0_hp")


func attack():
	if not $AttackDurationTimer.is_stopped():
		return
		
	$AudioStreamPlayer2D2.play()
	$Sword.visible = true
	$Sword/SwordArea2D.monitoring = true
	$AttackDurationTimer.start()
	
	var player_animation: String = $AnimatedSprite2D.animation
	is_attacking = true
	velocity = Vector2(0, 0)
	if player_animation == "move_right":
		$AnimatedSprite2D.play("attack_right")
		$AnimationPlayer.play("attack_right")
	elif player_animation == "move_left":
		$AnimatedSprite2D.play("attack_left")
		$AnimationPlayer.play("attack_left")
	elif player_animation == "move_up":
		$AnimatedSprite2D.play("attack_up")
		$AnimationPlayer.play("attack_up")
	elif player_animation == "move_down":
		$AnimatedSprite2D.play("attack_down")
		$AnimationPlayer.play("attack_down")


func _on_sword_area_2d_body_entered(body: Node2D) -> void:
	var distance_to_enemy: Vector2 = body.global_position - global_position
	var knockback_direction: Vector2 = distance_to_enemy.normalized()
	var knockback_strength: float = 150
	
	body.velocity += knockback_direction * knockback_strength
	body.take_damage()
	

func _on_attack_duration_timer_timeout() -> void:
	$Sword.visible = false
	$Sword/SwordArea2D.monitoring = false
	is_attacking = false
	
	var player_animation: String = $AnimatedSprite2D.animation
	if player_animation == "attack_right":
		$AnimatedSprite2D.play("move_right")
	elif player_animation == "attack_left":
		$AnimatedSprite2D.play("move_left")
	elif player_animation == "attack_up":
		$AnimatedSprite2D.play("move_up")
	elif player_animation == "attack_down":
		$AnimatedSprite2D.play("move_down")


func play_damage_sfx():
	$Attacked.play()
