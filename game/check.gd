extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		scene.show_stage(i)
		assert(scene.items.filter(func(n): return n.visible).size()==[1,5,12][i])
		await process_frame
	scene.sound.stop()
	scene.queue_free()
	await create_timer(1.0).timeout
	print("OK: 3 stages")
	quit()
