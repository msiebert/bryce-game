extends SceneTree
## Makes every sound in tools/sound_book.gd and saves it in sounds/.
## godot --headless --path . --script res://tools/make_sounds.gd
## Name sounds after "--" to remake only those.

const Book = preload("res://tools/sound_book.gd")


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var started := Time.get_ticks_msec()
	for name in Book.BOOK:
		if not only.is_empty() and not name in only:
			continue
		for take in Book.BOOK[name][0]:
			var path := "res://sounds/%s_%d.res" % [name, take + 1]
			var error := ResourceSaver.save(Book.make(name, take).to_stream(), path, ResourceSaver.FLAG_COMPRESS)
			if error != OK:
				push_error("Could not save " + path)
	print("made in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	quit()
