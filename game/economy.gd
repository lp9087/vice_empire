extends RefCounted

const SAVE_PATH := "user://save.json"
const EQUIPMENT_NAMES := {
	"bench": "Стол", "toolbox": "Инструменты", "rack": "Стеллаж",
	"packer": "Упаковщик", "conveyor": "Конвейер",
}

var catalog: Dictionary = {}
var data: Dictionary
var contract: Dictionary
var balance: int
var tap_value: int
var per_second: int
var owned: Array[String] = []
var accepted := false
var contract_taps := 0
var paid := false
var sound_on := true
var fraction := 0.0
var save_path: String
var save_failed := false

func _init(path := SAVE_PATH) -> void:
	save_path = path
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy.json"))
	contract = data.contract
	balance = int(data.initial.balance) * 100
	for group in ["equipment", "staff"]:
		var previous := "bench" if group == "staff" else ""
		for row in data[group]:
			var id: String = row[0]
			var staff: bool = group == "staff"
			catalog[id] = {
				"id": id, "staff": staff, "requires": previous,
				"title": row[1] if staff else EQUIPMENT_NAMES[id],
				"cost": int(row[2] if staff else row[1]) * 100,
				"tap": 0 if staff else int(row[2]) * 100,
				"rate": int(row[3]) * 100,
			}
			previous = id
	_restore()
	_update_rates()


func _update_rates() -> void:
	tap_value = int(data.initial.tap) * 100
	per_second = int(data.initial.passive) * 100
	for id in owned:
		tap_value += catalog[id].tap
		per_second += catalog[id].rate
	if "rack" in owned:
		tap_value = roundi(tap_value * data.rack_manual_multiplier)

func unlocked(id: String) -> bool:
	var requirement: String = catalog[id].requires
	return requirement.is_empty() or requirement in owned

func buy(id: String) -> bool:
	if id in owned or not unlocked(id) or balance < catalog[id].cost:
		return false
	balance -= catalog[id].cost
	owned.append(id)
	_update_rates()
	save()
	return true

func accrue(delta: float) -> void:
	fraction += per_second * delta
	var cents := floori(fraction)
	fraction -= cents
	balance += cents

func accept_contract() -> void:
	if contract.requires in owned and not accepted and not paid:
		accepted = true
		save()

func parcels() -> int:
	@warning_ignore("integer_division")
	return contract_taps / int(contract.taps_per_order)

func tap() -> void:
	balance += tap_value
	if accepted and not paid:
		contract_taps += 1
		if parcels() == int(contract.orders):
			paid = true
			balance += int(contract.reward) * 100
			save()

func save() -> void:
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	save_failed = file == null
	if save_failed:
		return
	file.store_string(JSON.stringify({
		"balance": balance, "fraction": fraction, "owned": owned, "sound_on": sound_on,
		"contract": {"id": contract.id, "accepted": accepted, "taps": contract_taps, "paid": paid},
	}))
	file.flush()
	save_failed = file.get_error() != OK
	file.close()
	if not save_failed:
		save_failed = DirAccess.rename_absolute(temp, save_path) != OK

func _restore() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var state = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not state is Dictionary:
		push_warning("Не удалось прочитать сохранение")
		return
	balance = int(state.get("balance", balance))
	fraction = float(state.get("fraction", 0))
	sound_on = state.get("sound_on", true)
	for id in catalog:
		if id in state.get("owned", []) and unlocked(id):
			owned.append(id)
	var order: Dictionary = state.get("contract", {})
	if order.get("id") == contract.id and contract.requires in owned:
		accepted = order.get("accepted", false)
		contract_taps = int(order.get("taps", 0))
		paid = order.get("paid", false)
