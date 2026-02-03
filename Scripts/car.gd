extends CharacterBody2D

enum State { WAITING_FOR_SLOT, REPAIRING, WAITING_PAYMENT, DONE }

var car_name: String = "Voiture Client"
var client_name: String = "Client"
var repairs_needed: Dictionary = {}
var current_state: State = State.WAITING_FOR_SLOT
var current_slot_id: int = -1
var current_repair_progress: float = 0.0
var current_repair_type: String = ""
var repair_tween: Tween = null
var total_price: int = 0

var label_state: Label = null
var sprite: Sprite2D = null

# Liste des sprites disponibles
const CAR_SPRITES: Array[String] = [
	"res://assets/cars/Ambulance.png",
	"res://assets/cars/Audi.png",
	"res://assets/cars/Black_viper.png",
	"res://assets/cars/Car.png",
	"res://assets/cars/Mini_truck.png",
	"res://assets/cars/Mini_van.png",
	"res://assets/cars/Police.png",
	"res://assets/cars/taxi.png",
	"res://assets/cars/truck.png"
]

func _ready() -> void:
	add_to_group("cars")
	generate_random_repairs()
	calculate_total_price()
	create_visuals()
	Global.car_interaction_started.connect(_on_interaction_start)

func generate_random_repairs() -> void:
	var all_reps = Global.REPAIR_TYPES.duplicate()
	all_reps.shuffle()
	var num_repairs = randi_range(2, 4)
	
	for i in range(num_repairs):
		repairs_needed[all_reps[i]] = false

func calculate_total_price() -> void:
	total_price = 0
	for repair_type in repairs_needed:
		total_price += Global.REPAIR_PRICES.get(repair_type, 50)

func _on_interaction_start(car: Node) -> void:
	if car == self:
		Global.update_repair_ui.emit(self)

func start_repair(type: String) -> void:
	if current_state != State.REPAIRING or !repairs_needed.has(type) or repairs_needed[type]:
		return
	
	if current_repair_type != "":
		Global.notify.emit("Une réparation est déjà en cours !")
		return
	
	current_repair_type = type
	current_repair_progress = 0.0
	
	var repair_time = Global.REPAIR_DURATIONS.get(type, 10.0)
	
	if repair_tween:
		repair_tween.kill()
	
	repair_tween = create_tween()
	repair_tween.set_trans(Tween.TRANS_LINEAR)
	repair_tween.tween_property(self, "current_repair_progress", 100.0, repair_time)
	repair_tween.finished.connect(finish_repair)
	
	Global.update_repair_ui.emit(self)
	Global.notify.emit("Réparation lancée : " + type)

func finish_repair() -> void:
	repairs_needed[current_repair_type] = true
	current_repair_type = ""
	current_repair_progress = 0.0
	repair_tween = null
	Global.notify.emit("✓ Réparation terminée !")
	
	Global.update_repair_ui.emit(self)
	
	var all_done: bool = true
	for k in repairs_needed:
		if !repairs_needed[k]:
			all_done = false
			break
	
	if all_done:
		current_state = State.WAITING_PAYMENT
		label_state.text = "À Payer"
		move_to_zone(Global.WAITING_POS)
		Global.free_slot(current_slot_id)
		Global.update_repair_ui.emit(self)

func assign_slot(slot_id: int) -> void:
	current_slot_id = slot_id
	current_state = State.REPAIRING
	var target_pos = Global.SLOT_1_POS if slot_id == 0 else Global.SLOT_2_POS
	move_to_zone(target_pos)
	label_state.text = "En Réparation"
	Global.update_repair_ui.emit(self)

func move_to_zone(pos: Vector2) -> void:
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", pos, 1.0)

func create_visuals() -> void:
	# Container pour la voiture
	var car_container = Node2D.new()
	car_container.name = "CarVisual"
	add_child(car_container)
	
	# ===== SPRITE DE LA VOITURE =====
	sprite = Sprite2D.new()
	
	# Charger un sprite aléatoire
	var random_sprite = CAR_SPRITES[randi() % CAR_SPRITES.size()]
	var texture = load(random_sprite)
	
	if texture:
		sprite.texture = texture
		sprite.centered = true
		# Redimensionner pour 256x256 → 100x100
		sprite.scale = Vector2(0.4, 0.4)
		sprite.name = "CarSprite"
		car_container.add_child(sprite)
	else:
		print("Erreur: Impossible de charger ", random_sprite)
	
	# ===== OMBRE SOUS LA VOITURE =====
	var shadow = ColorRect.new()
	shadow.size = Vector2(100, 15)
	shadow.position = Vector2(-50, 55)
	shadow.color = Color(0, 0, 0, 0.3)
	car_container.add_child(shadow)
	
	# ===== LABEL ÉTAT (En Réparation, À Payer, etc) =====
	label_state = Label.new()
	label_state.text = "En attente"
	label_state.position = Vector2(-45, -70)
	label_state.add_theme_font_size_override("font_size", 12)
	label_state.add_theme_color_override("font_color", Color.WHITE)
	car_container.add_child(label_state)
	
	# ===== LABEL NOM CLIENT =====
	var client_label = Label.new()
	client_label.text = client_name
	client_label.position = Vector2(-50, 70)
	client_label.add_theme_font_size_override("font_size", 11)
	client_label.add_theme_color_override("font_color", Color.YELLOW)
	car_container.add_child(client_label)
	
	# ===== BARRE DE SANTÉ (réparations) =====
	var health_bg = ColorRect.new()
	health_bg.size = Vector2(100, 6)
	health_bg.position = Vector2(-50, -50)
	health_bg.color = Color(0.2, 0.2, 0.2, 0.8)
	car_container.add_child(health_bg)
	
	var health_bar = ColorRect.new()
	health_bar.size = Vector2(100, 6)
	health_bar.position = Vector2(-50, -50)
	health_bar.color = Color.RED
	health_bar.name = "HealthBar"
	car_container.add_child(health_bar)

#extends CharacterBody2D
#
#enum State { WAITING_FOR_SLOT, REPAIRING, WAITING_PAYMENT, DONE }
#
#var car_name: String = "Voiture Client"
#var client_name: String = "Client"
#var repairs_needed: Dictionary = {}
#var current_state: State = State.WAITING_FOR_SLOT
#var current_slot_id: int = -1
#var current_repair_progress: float = 0.0
#var current_repair_type: String = ""
#var repair_tween: Tween = null
#var total_price: int = 0
#
#var label_state: Label = null
#var sprite: Sprite2D = null
#
## Liste des sprites disponibles
#const CAR_SPRITES: Array[String] = [
	#"res://assets/cars/Ambulance.png",
	#"res://assets/cars/Audi.png",
	#"res://assets/cars/Black_viper.png",
	#"res://assets/cars/Car.png",
	#"res://assets/cars/Mini_truck.png",
	#"res://assets/cars/Mini_van.png",
	#"res://assets/cars/Police.png",
	#"res://assets/cars/taxi.png",
	#"res://assets/cars/truck.png"
#]
#
#func _ready() -> void:
	#add_to_group("cars")
	#generate_random_repairs()
	#calculate_total_price()
	#create_visuals()
	#Global.car_interaction_started.connect(_on_interaction_start)
#
#func generate_random_repairs() -> void:
	#var all_reps = Global.REPAIR_TYPES.duplicate()
	#all_reps.shuffle()
	#var num_repairs = randi_range(2, 4)
	#
	#for i in range(num_repairs):
		#repairs_needed[all_reps[i]] = false
#
#func calculate_total_price() -> void:
	#total_price = 0
	#for repair_type in repairs_needed:
		#total_price += Global.REPAIR_PRICES.get(repair_type, 50)
#
#func _on_interaction_start(car: Node) -> void:
	#if car == self:
		#Global.update_repair_ui.emit(self)
#
#func start_repair(type: String) -> void:
	#if current_state != State.REPAIRING or !repairs_needed.has(type) or repairs_needed[type]:
		#return
	#
	#if current_repair_type != "":
		#Global.notify.emit("Une réparation est déjà en cours !")
		#return
	#
	#current_repair_type = type
	#current_repair_progress = 0.0
	#
	#var repair_time = Global.REPAIR_DURATIONS.get(type, 10.0)
	#
	#if repair_tween:
		#repair_tween.kill()
	#
	#repair_tween = create_tween()
	#repair_tween.set_trans(Tween.TRANS_LINEAR)
	#repair_tween.tween_property(self, "current_repair_progress", 100.0, repair_time)
	#repair_tween.finished.connect(finish_repair)
	#
	#Global.update_repair_ui.emit(self)
	#Global.notify.emit("Réparation lancée : " + type)
#
#func finish_repair() -> void:
	#repairs_needed[current_repair_type] = true
	#current_repair_type = ""
	#current_repair_progress = 0.0
	#repair_tween = null
	#Global.notify.emit("✓ Réparation terminée !")
	#
	#Global.update_repair_ui.emit(self)
	#
	#var all_done: bool = true
	#for k in repairs_needed:
		#if !repairs_needed[k]:
			#all_done = false
			#break
	#
	#if all_done:
		#current_state = State.WAITING_PAYMENT
		#label_state.text = "À Payer"
		#move_to_zone(Global.WAITING_POS)
		#Global.free_slot(current_slot_id)
		#Global.update_repair_ui.emit(self)
#
#func assign_slot(slot_id: int) -> void:
	#current_slot_id = slot_id
	#current_state = State.REPAIRING
	#var target_pos = Global.SLOT_1_POS if slot_id == 0 else Global.SLOT_2_POS
	#move_to_zone(target_pos)
	#label_state.text = "En Réparation"
	#Global.update_repair_ui.emit(self)
#
#func move_to_zone(pos: Vector2) -> void:
	#var tween = create_tween()
	#tween.set_trans(Tween.TRANS_QUAD)
	#tween.set_ease(Tween.EASE_IN_OUT)
	#tween.tween_property(self, "position", pos, 1.0)
#
#func create_visuals() -> void:
	## Container pour la voiture
	#var car_container = Node2D.new()
	#car_container.name = "CarVisual"
	#add_child(car_container)
	#
	## ===== SPRITE DE LA VOITURE =====
	#sprite = Sprite2D.new()
	#
	## Charger un sprite aléatoire
	#var random_sprite = CAR_SPRITES[randi() % CAR_SPRITES.size()]
	#var texture = load(random_sprite)
	#
	#if texture:
		#sprite.texture = texture
		#sprite.centered = true
		## Redimensionner pour 256x256 → 100x100
		#sprite.scale = Vector2(0.4, 0.4)
		#sprite.name = "CarSprite"
		#car_container.add_child(sprite)
	#else:
		#print("Erreur: Impossible de charger ", random_sprite)
	#
	## ===== OMBRE SOUS LA VOITURE =====
	#var shadow = ColorRect.new()
	#shadow.size = Vector2(100, 15)
	#shadow.position = Vector2(-50, 55)
	#shadow.color = Color(0, 0, 0, 0.3)
	#car_container.add_child(shadow)
	#
	## ===== LABEL ÉTAT (En Réparation, À Payer, etc) =====
	#label_state = Label.new()
	#label_state.text = "En attente"
	#label_state.position = Vector2(-45, -70)
	#label_state.add_theme_font_size_override("font_size", 12)
	#label_state.add_theme_color_override("font_color", Color.WHITE)
	#car_container.add_child(label_state)
	#
	## ===== LABEL NOM CLIENT =====
	#var client_label = Label.new()
	#client_label.text = client_name
	#client_label.position = Vector2(-50, 70)
	#client_label.add_theme_font_size_override("font_size", 11)
	#client_label.add_theme_color_override("font_color", Color.YELLOW)
	#car_container.add_child(client_label)
	#
	## ===== BARRE DE SANTÉ (réparations) =====
	#var health_bg = ColorRect.new()
	#health_bg.size = Vector2(100, 6)
	#health_bg.position = Vector2(-50, -50)
	#health_bg.color = Color(0.2, 0.2, 0.2, 0.8)
	#car_container.add_child(health_bg)
	#
	#var health_bar = ColorRect.new()
	#health_bar.size = Vector2(100, 6)
	#health_bar.position = Vector2(-50, -50)
	#health_bar.color = Color.RED
	#health_bar.name = "HealthBar"
	#car_container.add_child(health_bar)
#
#
#
#
### ============================================================================
### Car.gd - Vehicle logic
### ============================================================================
##extends CharacterBody2D
##
##enum State { WAITING_FOR_SLOT, REPAIRING, WAITING_PAYMENT, DONE }
##
##var car_name: String = "Voiture Client"
##var client_name: String = "Client"
##var repairs_needed: Dictionary = {}
##var current_state: State = State.WAITING_FOR_SLOT
##var current_slot_id: int = -1
##var current_repair_progress: float = 0.0
##var current_repair_type: String = ""
##var repair_tween: Tween = null
##var total_price: int = 0
##
##@onready var sprite: ColorRect = $ColorRect
##@onready var label_state: Label = $ColorRect/LabelState
##
##func _ready() -> void:
	##add_to_group("cars")
	##generate_random_repairs()
	##calculate_total_price()
	##update_visuals()
	##Global.car_interaction_started.connect(_on_interaction_start)
##
##func generate_random_repairs() -> void:
	##var all_reps = Global.REPAIR_TYPES.duplicate()
	##all_reps.shuffle()
	##var num_repairs = randi_range(2, 4)
	##
	##for i in range(num_repairs):
		##repairs_needed[all_reps[i]] = false
##
##func calculate_total_price() -> void:
	##total_price = 0
	##for repair_type in repairs_needed:
		##total_price += Global.REPAIR_PRICES.get(repair_type, 50)
##
##func _on_interaction_start(car: Node) -> void:
	##if car == self:
		##Global.update_repair_ui.emit(self)
##
##func start_repair(type: String) -> void:
	##if current_state != State.REPAIRING or !repairs_needed.has(type) or repairs_needed[type]:
		##return
	##
	##if current_repair_type != "":
		##Global.notify.emit("Une réparation est déjà en cours !")
		##return
	##
	##current_repair_type = type
	##current_repair_progress = 0.0
	##
	##var repair_time = Global.REPAIR_DURATIONS.get(type, 10.0)
	##
	### Kill previous tween if exists
	##if repair_tween:
		##repair_tween.kill()
	##
	##repair_tween = create_tween()
	##repair_tween.set_trans(Tween.TRANS_LINEAR)
	##repair_tween.tween_property(self, "current_repair_progress", 100.0, repair_time)
	##repair_tween.finished.connect(finish_repair)
	##
	##Global.update_repair_ui.emit(self)
	##Global.notify.emit("Réparation lancée : " + type)
##
##func finish_repair() -> void:
	##repairs_needed[current_repair_type] = true
	##current_repair_type = ""
	##current_repair_progress = 0.0
	##repair_tween = null
	##Global.notify.emit("✓ Réparation terminée !")
	##Global.update_repair_ui.emit(self) 
	##
	##var all_done: bool = true
	##for k in repairs_needed:
		##if !repairs_needed[k]:
			##all_done = false
			##break
	##
	##if all_done:
		##current_state = State.WAITING_PAYMENT
		##label_state.text = "À Payer"
		##move_to_zone(Global.WAITING_POS)
		##Global.free_slot(current_slot_id)
		##Global.update_repair_ui.emit(self)
##
##func assign_slot(slot_id: int) -> void:
	##current_slot_id = slot_id
	##current_state = State.REPAIRING
	##var target_pos = Global.SLOT_1_POS if slot_id == 0 else Global.SLOT_2_POS
	##move_to_zone(target_pos)
	##label_state.text = "En Réparation"
	##Global.update_repair_ui.emit(self)
##
##func move_to_zone(pos: Vector2) -> void:
	##var tween = create_tween()
	##tween.set_trans(Tween.TRANS_QUAD)
	##tween.set_ease(Tween.EASE_IN_OUT)
	##tween.tween_property(self, "position", pos, 1.0)
##
##func update_visuals() -> void:
	##var colors: Array[Color] = [Color("#e74c3c"), Color("#3498db"), Color("#f1c40f"), Color("#9b59b6"), Color("#2ecc71")]
	##sprite.color = colors[randi() % colors.size()]
