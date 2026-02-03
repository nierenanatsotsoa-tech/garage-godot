extends CharacterBody2D

const SPEED: float = 200.0

@onready var interaction_area: Area2D = $Area2D

var nearby_cars: Array = []

func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	direction.x = Input.get_axis("ui_left", "ui_right")
	direction.y = Input.get_axis("ui_up", "ui_down")
	
	if direction != Vector2.ZERO:
		direction = direction.normalized()
	
	velocity = direction * SPEED
	move_and_slide()
	
	if Input.is_action_just_pressed("ui_interact"):
		try_interact()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("cars"):
		nearby_cars.append(body)
		Global.notify.emit("Appuyez sur E pour interagir")

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body in nearby_cars:
		nearby_cars.erase(body)
	if Global.active_car == body:
		Global.active_car = null
		Global.car_interaction_ended.emit()

func try_interact() -> void:
	if nearby_cars.size() > 0:
		var target = nearby_cars[0]
		
		# ✨ Si on clique sur une voiture différente, fermer l'ancienne
		if Global.active_car != target:
			Global.car_interaction_ended.emit()
		
		Global.active_car = target
		Global.car_interaction_started.emit(target)
	else:
		Global.active_car = null
		Global.car_interaction_ended.emit()
