# ============================================================================
# Global.gd - Centralized game state and signals
# ============================================================================
extends Node

# Simulation des données qui viendront de Laravel/Firebase
var mock_api_data = [
	{
		"client": "Jean Dupont",
		"car_name": "Peugeot 208",
		"repairs": ["Vidange", "Pneus"]
	},
	{
		"client": "Marie Curie",
		"car_name": "Tesla Model 3",
		"repairs": ["Batterie", "Refroidissement", "Frein"]
	},
	{
		"client": "Pierre Martin",
		"car_name": "Ford Fiesta",
		"repairs": ["Frein", "Pneus"]
	},
	{
		"client": "Sophie Bernard",
		"car_name": "Renault Clio",
		"repairs": ["Vidange", "Filtre", "Amortisseurs"]
	}
]

# Types de réparations avec durées (en secondes)
const REPAIR_TYPES: Array[String] = [
	"Frein", "Vidange", "Filtre", "Batterie",
	"Amortisseurs", "Embrayage", "Pneus", "Refroidissement"
]

const REPAIR_DURATIONS: Dictionary = {
	"Frein": 8.0,
	"Vidange": 10.0,
	"Filtre": 6.0,
	"Batterie": 12.0,
	"Amortisseurs": 15.0,
	"Embrayage": 20.0,
	"Pneus": 9.0,
	"Refroidissement": 11.0
}

const REPAIR_PRICES: Dictionary = {
	"Frein": 80,
	"Vidange": 60,
	"Filtre": 40,
	"Batterie": 150,
	"Amortisseurs": 120,
	"Embrayage": 180,
	"Pneus": 100,
	"Refroidissement": 90
}

# Positions des slots (Monde 2D) - CENTRÉ
const SLOT_1_POS = Vector2(247, 165)   # Ajuste X
const SLOT_2_POS = Vector2(247, 365)   # Ajuste X
const WAITING_POS = Vector2(600, 250)  # Laisse comme ça

# État global
var money: int = 0
var clients_served: int = 0
var active_car: Node = null
var slots_occupied: Array = [null, null]

# Signaux pour l'UI
signal car_interaction_started(car_data: Node)
signal car_interaction_ended()
signal update_repair_ui(car_data: Node)
signal notify(msg: String)
signal money_changed(new_amount: int)
signal clients_changed(new_count: int)

func get_free_slot() -> int:
	if slots_occupied[0] == null: return 0
	if slots_occupied[1] == null: return 1
	return -1

func occupy_slot(slot_id: int, car: Node) -> void:
	slots_occupied[slot_id] = car

func free_slot(slot_id: int) -> void:
	slots_occupied[slot_id] = null

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)
	print("Argent ajouté: +%d$ | Total: %d$" % [amount, money])

func increment_clients() -> void:
	clients_served += 1
	clients_changed.emit(clients_served)
	print("Client servi! Total: %d" % clients_served)

func fetch_waiting_cars():
	if mock_api_data.is_empty():
		print("Plus de clients en attente")
		return null
	return mock_api_data.pop_front()
