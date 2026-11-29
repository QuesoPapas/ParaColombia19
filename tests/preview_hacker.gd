extends SceneTree
## Isolated art preview; --qa prevents writes to the player's save.
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not "--qa" in OS.get_cmdline_user_args():
		quit(1)
		return
	var screen = load("res://ui/main.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	screen.game.g.s.manual_pause = true
	screen.inbox.sound = false
	# Keep the frame focused on the illustrated character, no competing banners.
	screen.inbox.pending = screen.inbox.pending.filter(func(item): return item.key=="contact:jhonathan")
	screen.open_contact("jhonathan")
	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://reports/native-hacker-preview.png")
	quit()
