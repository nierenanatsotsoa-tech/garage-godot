# ============================================================================
# UI.gd - Interface utilisateur complète
# ============================================================================
extends CanvasLayer

@onready var repair_list: VBoxContainer = $MainPanel/MarginContainer/VBoxContainer/ScrollContainer/RepairList
@onready var progress_bar: ProgressBar = $MainPanel/MarginContainer/VBoxContainer/ProgressBarContainer/ProgressBar
@onready var info_label: Label = $MainPanel/MarginContainer/VBoxContainer/PanelInfoBox/MarginContainer/InfoLabel
@onready var pay_button: Button = $MainPanel/MarginContainer/VBoxContainer/PayButton
@onready var main_panel: Panel = $MainPanel
@onready var notification_label: Label = $NotificationLabel
@onready var stats_label: Label = $StatsPanel/MarginContainer/StatsLabel

var notification_timer: Timer = null
var current_car: Node = null

func _ready() -> void:
	Global.car_interaction_started.connect(_show_car_menu)
	Global.car_interaction_ended.connect(_hide_menu)
	Global.update_repair_ui.connect(_refresh_ui)
	Global.notify.connect(_on_notification)
	Global.money_changed.connect(_update_stats)
	Global.clients_changed.connect(_update_stats)
	
	main_panel.hide()
	pay_button.pressed.connect(_on_pay_pressed)
	
	notification_timer = Timer.new()
	notification_timer.wait_time = 3.0
	notification_timer.one_shot = true
	notification_timer.timeout.connect(func(): notification_label.hide())
	add_child(notification_timer)
	
	notification_label.hide()
	_update_stats()

func _process(_delta: float) -> void:
	if main_panel.visible and current_car:
		_update_progress_only()

func _update_progress_only() -> void:
	if not current_car:
		return
	
	var car = current_car
	if car.current_repair_type != "":
		var progress = int(car.current_repair_progress)
		progress_bar.value = progress
		
		# Color gradient: white -> orange -> green
		var ratio = progress / 100.0
		if ratio < 0.5:
			progress_bar.modulate = Color.WHITE.lerp(Color.ORANGE, ratio * 2.0)
		else:
			progress_bar.modulate = Color.ORANGE.lerp(Color.GREEN, (ratio - 0.5) * 2.0)
	else:
		progress_bar.value = 0
		progress_bar.modulate = Color.WHITE

func _show_car_menu(car: Node) -> void:
	# ✨ Si c'est une autre voiture, fermer le menu précédent
	if current_car != car and current_car != null:
		await _hide_menu_without_interaction()
	
	current_car = car
	main_panel.show()
	main_panel.scale = Vector2(0.9, 0.9)
	main_panel.modulate.a = 0.0
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(main_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(main_panel, "modulate:a", 1.0, 0.3)
	
	_refresh_ui(car)

func _hide_menu() -> void:
	if not main_panel.visible:
		return
		
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(main_panel, "scale", Vector2(0.9, 0.9), 0.2)
	tween.tween_property(main_panel, "modulate:a", 0.0, 0.2)
	await tween.finished
	main_panel.hide()
	current_car = null

# Nouvelle fonction pour fermer sans émettre de signal
func _hide_menu_without_interaction() -> void:
	if not main_panel.visible:
		return
		
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(main_panel, "scale", Vector2(0.9, 0.9), 0.2)
	tween.tween_property(main_panel, "modulate:a", 0.0, 0.2)
	await tween.finished
	main_panel.hide()

func _refresh_ui(car: Node) -> void:
	if !car: 
		return
	
	# Clear repair list
	for child in repair_list.get_children():
		child.queue_free()
	
	# Info du client
	info_label.text = "🚗 %s\n👤 %s" % [car.car_name, car.client_name]
	
	# État de paiement
	if car.current_state == car.State.WAITING_PAYMENT:
		pay_button.show()
		progress_bar.hide()
		
		var completed = Label.new()
		completed.text = "✅ Toutes les réparations\nsont terminées !"
		completed.add_theme_font_size_override("font_size", 15)
		completed.add_theme_color_override("font_color", Color.GREEN)
		completed.autowrap_mode = TextServer.AUTOWRAP_WORD
		repair_list.add_child(completed)
		
		var spacer = Control.new()
		spacer.custom_minimum_size = Vector2(0, 20)
		repair_list.add_child(spacer)
		
		var price_lbl = Label.new()
		price_lbl.text = "Total: %d$" % car.total_price
		price_lbl.add_theme_font_size_override("font_size", 20)
		price_lbl.add_theme_color_override("font_color", Color.YELLOW)
		repair_list.add_child(price_lbl)
		
		pay_button.text = "Payer %d$ et libérer" % car.total_price
		return
	else:
		# État: EN RÉPARATION
		pay_button.hide()
		progress_bar.show()
	
	# Liste des réparations
	for rep: String in car.repairs_needed:
		var is_done: bool = car.repairs_needed[rep]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 45)
		btn.size_flags_horizontal = Control.SIZE_FILL
		
		if is_done:
			btn.text = "✓ %s" % rep
			btn.disabled = true
			btn.modulate = Color(0.4, 0.4, 0.4, 0.6)
		else:
			btn.text = rep
			btn.pressed.connect(car.start_repair.bind(rep))
		
		repair_list.add_child(btn)
	
	# Label réparation en cours
	if car.current_repair_type != "":
		var label = Label.new()
		label.text = "⏳ En cours: %s" % car.current_repair_type
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color.LIGHT_BLUE)
		repair_list.add_child(label)
		progress_bar.value = int(car.current_repair_progress)
	else:
		progress_bar.value = 0

func _on_pay_pressed() -> void:
	var car = current_car
	if car:
		var earned = car.total_price
		Global.add_money(earned)
		Global.increment_clients()
		Global.notify.emit("💰 +%d$ | Voiture libérée !" % earned)
		car.queue_free()
		Global.active_car = null
		_hide_menu()

func _on_notification(msg: String) -> void:
	notification_label.text = msg
	notification_label.show()
	notification_timer.stop()
	notification_timer.start()

# ✨ CORRIGÉ: Accepte un argument optionnel
func _update_stats(_value: int = 0) -> void:
	stats_label.text = "💰 %d$  |  🚗 %d clients" % [Global.money, Global.clients_served]


#extends CanvasLayer
#
#@onready var repair_list: VBoxContainer = $MainPanel/MarginContainer/VBoxContainer/ScrollContainer/RepairList
#@onready var progress_bar: ProgressBar = $MainPanel/MarginContainer/VBoxContainer/ProgressBar
#@onready var info_label: Label = $MainPanel/MarginContainer/VBoxContainer/InfoLabel
#@onready var pay_button: Button = $MainPanel/MarginContainer/VBoxContainer/PayButton
#@onready var main_panel: Panel = $MainPanel
#@onready var notification_label: Label = $NotificationLabel
#@onready var stats_label: Label = $StatsPanel/MarginContainer/StatsLabel
#@onready var stats_panel: Panel = $StatsPanel
#
#var notification_timer: Timer = null
#var current_car: Node = null
#
#func _ready() -> void:
	#Global.car_interaction_started.connect(_show_car_menu)
	#Global.car_interaction_ended.connect(_hide_menu)
	#Global.update_repair_ui.connect(_refresh_ui)
	#Global.notify.connect(_on_notification)
	#Global.money_changed.connect(_update_stats)
	#Global.clients_changed.connect(_update_stats)
	#
	#main_panel.hide()
	#pay_button.pressed.connect(_on_pay_pressed)
	#
	#notification_timer = Timer.new()
	#notification_timer.wait_time = 3.0
	#notification_timer.one_shot = true
	#notification_timer.timeout.connect(func(): notification_label.hide())
	#add_child(notification_timer)
	#
	#notification_label.hide()
	#_update_stats()
#
#func _process(_delta: float) -> void:
	#if main_panel.visible and current_car:
		#_update_progress_only()
#
#func _update_progress_only() -> void:
	#if not current_car:
		#return
	#
	#var car = current_car
	#if car.current_repair_type != "":
		#progress_bar.value = int(car.current_repair_progress)
		#var ratio = car.current_repair_progress / 100.0
		#progress_bar.modulate = Color.WHITE.lerp(Color.GREEN, ratio)
	#else:
		#progress_bar.value = 0
		#progress_bar.modulate = Color.WHITE
#
#func _show_car_menu(car: Node) -> void:
	#current_car = car
	#main_panel.visible = true
	#main_panel.scale = Vector2(0.8, 0.8)
	#main_panel.modulate.a = 0.0
	#main_panel.position = Vector2(376, 200)  # Centré
	#
	#var tween = create_tween()
	#tween.set_parallel(true)
	#tween.tween_property(main_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	#tween.tween_property(main_panel, "modulate:a", 1.0, 0.3)
	#
	#_refresh_ui(car)
#
#func _hide_menu() -> void:
	#var tween = create_tween()
	#tween.set_parallel(true)
	#tween.tween_property(main_panel, "scale", Vector2(0.8, 0.8), 0.2)
	#tween.tween_property(main_panel, "modulate:a", 0.0, 0.2)
	#await tween.finished
	#main_panel.hide()
	#current_car = null
#
#func _refresh_ui(car: Node) -> void:
	#if !car: 
		#return
	#
	## Clear repair list
	#for child in repair_list.get_children():
		#child.queue_free()
	#
	## Info du client
	#info_label.text = "🚗 %s\n👤 %s" % [car.car_name, car.client_name]
	#info_label.add_theme_font_size_override("font_size", 16)
	#
	#if car.current_state == car.State.WAITING_PAYMENT:
		## État: ATTENTE DE PAIEMENT
		#pay_button.show()
		#progress_bar.hide()
		#progress_bar.value = 100
		#
		#var label1 = Label.new()
		#label1.text = "✅ Toutes les réparations sont terminées !"
		#label1.add_theme_font_size_override("font_size", 14)
		#repair_list.add_child(label1)
		#
		#var spacer = Control.new()
		#spacer.custom_minimum_size = Vector2(0, 20)
		#repair_list.add_child(spacer)
		#
		#var price_lbl = Label.new()
		#price_lbl.text = "Montant total : %d$" % car.total_price
		#price_lbl.add_theme_font_size_override("font_size", 18)
		#price_lbl.add_theme_color_override("font_color", Color.YELLOW)
		#repair_list.add_child(price_lbl)
		#return
	#else:
		## État: EN RÉPARATION
		#pay_button.hide()
		#progress_bar.show()
	#
	## Liste des réparations
	#var repairs_count = 0
	#for rep: String in car.repairs_needed:
		#var is_done: bool = car.repairs_needed[rep]
		#var btn: Button = Button.new()
		#
		#if is_done:
			#btn.text = "✓ %s" % rep
			#btn.disabled = true
			#btn.modulate = Color(0.5, 0.5, 0.5)  # Grisé
		#else:
			#btn.text = rep
			#btn.custom_minimum_size = Vector2(0, 40)
			#btn.pressed.connect(car.start_repair.bind(rep))
		#
		#repair_list.add_child(btn)
		#repairs_count += 1
	#
	## Barre de progression
	#if car.current_repair_type != "":
		#progress_bar.value = int(car.current_repair_progress)
		#var label = Label.new()
		#label.text = "En cours: %s" % car.current_repair_type
		#label.add_theme_font_size_override("font_size", 12)
		#label.add_theme_color_override("font_color", Color.LIGHT_BLUE)
		#repair_list.add_child(label)
	#else:
		#progress_bar.value = 0
#
#func _on_pay_pressed() -> void:
	#var car = current_car
	#if car:
		#var earned = car.total_price
		#Global.add_money(earned)
		#Global.increment_clients()
		#Global.notify.emit("💰 +%d$ | Voiture libérée !" % earned)
		#car.queue_free()
		#Global.active_car = null
		#_hide_menu()
#
#func _on_notification(msg: String) -> void:
	#notification_label.text = msg
	#notification_label.show()
	#notification_timer.stop()
	#notification_timer.start()
	#print(msg)
#
#func _update_stats() -> void:
	#stats_label.text = "💰 %d$  |  🚗 %d clients" % [Global.money, Global.clients_served]
#
