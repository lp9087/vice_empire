extends SceneTree

const Economy := preload("res://economy.gd")
const TEST_SAVE := "user://vice_economy_test.json"

func _initialize() -> void:
	# Fail the process even if a debug assertion aborts the test function.
	quit(1)
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(TEST_SAVE)
	var game := Economy.new(TEST_SAVE)
	assert(game.balance == 0 and not game.buy("bench"))
	game.accept_contract()
	assert(not game.accepted)
	for i in 50:
		game.tap()
	assert(game.balance == 5000 and game.buy("bench") and game.balance == 0)
	game.tap()
	assert(game.balance == 300)
	print("OK: 50 taps, bench, $0, next tap $3")
	game.balance = 30000000
	assert(not game.buy("lucia") and not game.buy("packer"))
	assert(game.buy("jason"))
	var before := game.balance
	assert(not game.buy("jason") and game.balance == before)
	for frame in 600:
		game.accrue(1.0 / 60)
	assert(game.balance - before == 5000)
	print("OK: prerequisites, double purchase, Jason $50 in 10 s")
	for id in ["lucia", "cal", "kenton", "brian"]:
		assert(game.buy(id))
	assert(game.per_second == 66700)
	for id in ["toolbox", "rack", "packer", "conveyor"]:
		assert(game.buy(id))
	assert(game.tap_value == 600 and game.per_second == 70900)
	print("OK: staff $667/s, total $709/s, tap $6")
	game.tap()
	assert(game.contract_taps == 0)
	game.accept_contract()
	game.accrue(10)
	assert(game.contract_taps == 0)
	for i in 199:
		game.tap()
	assert(game.parcels() == 49 and not game.paid)
	game.sound_on = false
	game.save()
	before = game.balance
	game = Economy.new(TEST_SAVE)
	assert(game.balance == before and not game.sound_on and game.contract_taps == 199)
	game.tap()
	assert(game.paid and game.parcels() == 50 and game.balance == before + 150600)
	game = Economy.new(TEST_SAVE)
	game.accept_contract()
	game.tap()
	assert(game.paid and game.contract_taps == 200 and game.balance == before + 151200)
	print("OK: Local Heat 199/200, one $1500 reward, two reloads")
	DirAccess.remove_absolute(TEST_SAVE)
	quit(0)
