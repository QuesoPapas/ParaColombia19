extends SceneTree
var checks = 0
var failures = 0
func check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("UI FAIL: ",name)
func capture(name: String) -> void:
	await create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://reports/"+name+".png")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var screen = load("res://ui/main.tscn").instantiate()
	root.add_child(screen)
	await process_frame
	await process_frame
	screen.campaign_started=false
	screen.show_title_menu()
	var cover_actions=screen.plates.canvas.find_children("*","Button",true,false)
	check(cover_actions.size()==4 and cover_actions[1].disabled,"fresh cover waits for new game")
	click_button(cover_actions[0])
	await process_frame
	check(screen.campaign_started and not screen.plates.visible and not screen.game.overlay_pause,"cover starts play on click")
	check(screen.game.g.s.chat.is_empty(),"no automatic chat")
	check(screen.game.g.s.points.size()>0,"map points available")
	await capture("native-map")
	check(screen.inbox.count()>0 and screen.notification_seconds>0,"background banner and unread count")
	screen.inbox.active = ""
	screen.notification_cooldown = 0
	var voices_before = screen.audio.get_child_count()
	screen.inbox.append("contact:tigre",{"out":false,"text":"Aviso de prueba"})
	check(screen.audio.get_child_count()>voices_before,"notification creates audio even with music disabled")
	screen.inbox.sound = false
	screen.notification_cooldown = 0
	voices_before = screen.audio.get_child_count()
	screen.inbox.append("contact:anon",{"out":false,"text":"Aviso silencioso de prueba"})
	check(screen.audio.get_child_count()==voices_before,"muted notification creates no audio")
	screen.inbox.sound = true
	# Clear synthetic messages before the conversation flow checks.
	screen.inbox.threads["contact:tigre"].clear()
	screen.inbox.threads["contact:anon"].clear()
	var phone_before = screen.game.g.s.duplicate(true)
	screen.show_tab("home")
	await process_frame
	await capture("native-phone")
	screen.show_tab("contacts")
	screen.open_contact("jhonathan")
	check(screen.tab == "contact" and screen.selected_contact == "jhonathan","contact opens")
	screen.go_back()
	check(screen.tab == "contacts","phone navigation stack returns to contacts")
	screen.open_contact("tigre")
	var conversation = screen.active_conversation
	check(conversation.status.text.begins_with("escribiendo"),"incoming typing indicator")
	check(conversation.history.is_empty(),"messages are not delivered instantly")
	await capture("native-tiger")
	check(conversation.history.size() == 2,"messages arrive sequentially")
	check(conversation.status.text == "en línea","typing clears after delivery")
	conversation.send_sticker(1)
	check(conversation.history.back().sticker == 1 and conversation.history.back().out,"outgoing sticker in conversation")
	check(conversation.status.text.begins_with("escribiendo"),"character types a reply to sticker")
	await create_timer(.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://reports/native-chat-sticker.png")
	await capture("native-conversation")
	check(not conversation.history.back().out and conversation.history.size() == 4,"character replies after sticker")
	screen.show_tab("contacts")
	screen.open_contact("tigre")
	check(screen.active_conversation.history.size() == 4 and not screen.inbox.has_pending("contact:tigre"),"reopening preserves delivered thread without replay")
	screen.active_conversation.send_sticker(2)
	screen.show_tab("contacts")
	await create_timer(1.0).timeout
	check(screen.active_conversation == null,"navigation releases presentation safely")
	check(screen.inbox.unread.get("contact:tigre",0) == 1,"reply arrives unread outside chat")
	check(screen.saves.save(screen.game,screen.inbox.snapshot()),"UI phone state writes with game")
	var reloaded = screen.Save.new(screen.Storage.new("user://qa-game.json"),screen.data)
	check(reloaded.load_game()!=null and reloaded.document.phone.threads["contact:tigre"].size()==6,"fresh storage reloads UI transcript")
	screen.show_tab("memes")
	screen.send_tiger_sticker()
	check(screen.sticker_index == 1 and screen.sticker_slot.get_child_count() == 2,"tiger sticker appears")
	await capture("native-sticker")
	check(screen.sticker_slot.get_child(0).scale.is_equal_approx(Vector2.ONE),"sticker animation settles")
	screen.send_tiger_sticker()
	check(screen.sticker_slot.get_child_count() == 2,"stickers replace without unbounded accumulation")
	check(screen.sticker_slot.get_child(0).texture.region.position.x > 0,"second sticker uses different artwork")
	screen.show_tab("contacts")
	await process_frame
	check(screen.sticker_slot == null,"leaving sticker screen clears transient UI reference")
	check(screen.phone_data.contacts.size() == 2,"only tiger and hacker in the active roster")
	check(screen.game.g.s.F == phone_before.F and screen.game.g.s.R == phone_before.R,"cameos do not modify economic rules")
	screen.show_tab("messages")
	var target = screen.map_view.markers[0]
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen.camera.global_position + screen.camera.world.position + target.pos*screen.camera.world.scale.x
	root.push_input(click,true)
	click.pressed=false
	root.push_input(click,true)
	check(screen.game.g.s.chat==target.id,"map opens chat")
	var month = screen.game.g.s.mes
	screen.game.advance(31)
	check(screen.game.g.s.mes==month,"chat pauses time")
	await process_frame
	await capture("native-chat")
	var event = screen.game.resolver.event(screen.game.g,target.id)
	var decision_buttons=screen.content.find_children("*","Button",true,false)
	check(screen.phone_surface.visible and decision_buttons.any(func(b): return event.opciones[0].label in b.text),"decision and effects available in phone")
	screen.phone_toggle.pressed.emit()
	check(not screen.phone_surface.visible and screen.game.g.s.chat==target.id and screen.camera.size.x>800,"map expands without losing decision")
	screen.phone_toggle.pressed.emit()
	var choice = event.opciones[0].id
	var before = screen.game.g.s.F
	check(screen.game.g.s.F == before and screen.game.g.s.chat == target.id,"event sticker does not resolve decision or spend money")
	screen.choose(choice)
	check(screen.game.g.s.chat.is_empty(),"decision closes chat")
	check(screen.game.g.s.F!=before,"choice applies effects")
	for event_id in ["villa","ruta"]:
		var sample=screen.game.db.get_event(event_id)
		screen.game.g.s.points.append({"id":"art-check","eventId":event_id,"region":sample.region,"createdMonth":1,"expiresMonth":49})
		screen._open("art-check")
		await process_frame
		check(screen.content.find_children("*","Button",true,false).size()==sample.opciones.size(),"reference decision has each playable choice "+event_id)
		await capture("native-"+event_id)
		screen.return_to_map()
		screen.game.g.s.points.pop_back()
	screen.game.g.s.F=5000
	screen.show_tab("upgrades")
	await capture("native-campaign-upgrades")
	screen.buy("bodegas_redes")
	check(screen.game.g.s.levels.bodegas_redes==1,"UI buys upgrade")
	screen.select_group("Espías")
	await process_frame
	await capture("native-upgrades")
	screen.show_menu()
	check(screen.game.overlay_pause,"menu pauses calendar")
	screen.close_overlay()
	check(not screen.game.overlay_pause,"menu resumes calendar")
	screen.open_contact("jhonathan")
	await capture("native-anonymous")
	check(screen.active_conversation.animated_avatar,"masked portrait animation enabled")
	screen.open_contact("jhonathan")
	await capture("native-intrusion")
	check(screen.intrusion.remaining > 0,"Matrix effect triggers for hacker")
	screen.inbox.motion = false
	await process_frame
	await process_frame
	check(not screen.intrusion.visible,"motion effect can be disabled")
	screen.show_tab("messages")
	screen.game.g.s.points.clear()
	screen.game.g.s.mes=49
	screen.game.g.s.eventos_jonatan_completados=3
	screen.game.g.s.R=20
	screen.game.finish()
	screen.refresh()
	check(screen.game.g.s.ending=="romantica","native ending screen")
	check(screen.plates.visible and screen.plates.picture.texture.resource_path.ends_with("romantica.jpg"),"campaign completion presents matching illustrated ending")
	await capture("native-ending")
	var previous_size=root.size
	for window_size in [Vector2i(960,540),Vector2i(1280,720)]:
		root.size=window_size
		await process_frame
		await process_frame
		for ending in screen.data.endings:
			screen.show_ending(ending.id,true)
			var target_button=screen.plates.canvas.get_child(-1)
			check(screen.plates.picture.texture.resource_path.ends_with(ending.id+".jpg") and screen.get_global_rect().encloses(target_button.get_global_rect()),"ending art and return control fit "+ending.id)
	root.size=previous_size
	screen.saves.save(screen.game)
	screen.show_gallery()
	check("romantica" in screen.saves.document.gallery,"gallery records ending")
	await process_frame
	await capture("native-gallery")
	screen.close_overlay()
	screen.show_title_menu()
	check(screen.plates.visible and screen.menu_shade.visible,"illustrated main menu visible after end")
	await capture("native-menu")
	var inspect_button=screen.plates.find_children("*","Button",true,false).filter(func(b): return b.text=="Consultar último mandato")[0]
	click_button(inspect_button)
	await process_frame
	var tiger_button=screen.content.find_children("*","Button",true,false).filter(func(b): return "Tigre" in b.text)[0]
	screen.phone_scroll.ensure_control_visible(tiger_button)
	await process_frame
	click_button(tiger_button)
	await process_frame
	check(screen.active_conversation!=null and screen.tab=="contact","phone still works after end")
	screen.confirm_restart()
	var dialog=screen.find_children("*","ConfirmationDialog",true,false).back()
	dialog.confirmed.emit()
	await process_frame
	check(screen.game.g.s.status=="playing" and not screen.game.overlay_pause and not screen.overlay.visible,"new mandate resumes from finished save")
	var point_id=screen.game.g.s.points[0].id
	screen._open(point_id)
	screen.open_contact("tigre")
	check(screen.game.g.s.chat==point_id and screen.active_conversation!=null,"phone navigation preserves pending decision")
	screen.return_to_map()
	check(screen.game.g.s.chat.is_empty(),"leaving decision releases calendar")
	screen.show_title_menu()
	screen.resume_game()
	var elapsed_before=screen.game.g.s.elapsed
	screen.game.advance(.5)
	check(screen.game.g.s.elapsed>elapsed_before,"continue advances calendar")
	print("NATIVE UI: ",checks-failures," passed, ",failures," failed")
	var result=FileAccess.open("res://reports/ui-tests.json",FileAccess.WRITE)
	result.store_string(JSON.stringify({"passed":checks-failures,"failed":failures},"\t"));result.close()
	quit(0 if failures==0 else 1)

func click_button(button: Button) -> void:
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=button.get_global_rect().get_center()
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)
