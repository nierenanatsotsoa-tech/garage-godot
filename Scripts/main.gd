
# ============================================================================
# GameManager.gd - Main game logic and spawning
# ============================================================================
extends Node2D

@onready var player: CharacterBody2D = $Player

var spawn_timer: Timer

func _ready() -> void:
	spawn_car()
	
	spawn_timer = Timer.new()
	spawn_timer.wait_time = 8.0
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(spawn_car)
	add_child(spawn_timer)

func spawn_car() -> void:
	var slot_id: int = Global.get_free_slot()
	
	if slot_id == -1:
		Global.notify.emit("⚠️ Garage plein !")
		return
	
	var car_data = Global.fetch_waiting_cars()
	if !car_data:
		Global.notify.emit("Pas de clients en attente")
		return
	
	var car_scene = preload("res://Scenes/Car.tscn")
	var new_car = car_scene.instantiate()
	
	new_car.car_name = car_data.get("car_name", "Voiture")
	new_car.client_name = car_data.get("client", "Client")
	new_car.position = Vector2(-100, 100)
	add_child(new_car)
	
	Global.occupy_slot(slot_id, new_car)
	new_car.assign_slot(slot_id)
	
	Global.notify.emit("🚗 Nouveau client : " + car_data.get("client", ""))
