extends SceneTree
const Inbox = preload("res://core/inbox.gd")
const Save = preload("res://core/save_system.gd")
const Storage = preload("res://adapters/file_storage.gd")
const Loader = preload("res://adapters/config_loader.gd")
const Session = preload("res://core/session.gd")
var passed = 0
var failed = 0
func check(ok: bool, title: String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		printerr("PHONE FAIL: ",title)
func _initialize() -> void:
	var inbox = Inbox.new()
	inbox.register("contact:tigre",["hola","segunda línea"])
	inbox.register("contact:tigre",["duplicado"])
	check(inbox.pending.size()==2,"registration idempotent")
	inbox.advance(.75)
	check(inbox.count()==1 and inbox.threads["contact:tigre"].size()==1,"background incoming unread")
	var config = Loader.load_config()
	var port = Storage.new("user://qa-phone-persistence.json")
	var saves = Save.new(port,config)
	inbox.sound = false
	inbox.motion = false
	check(saves.save(Session.new(config),inbox.snapshot()),"save phone with game to disk")
	var reopened = Save.new(port,config)
	check(reopened.load_game()!=null,"load from fresh storage service")
	var restored = Inbox.new()
	restored.restore(reopened.document.phone)
	check(restored.count()==1,"unread survives restart")
	check(restored.pending.size()==1,"inflight message survives restart")
	check(not restored.sound and not restored.motion,"notification and motion settings survive")
	restored.advance(1)
	check(restored.count()==2 and restored.threads["contact:tigre"].size()==2,"pending message delivered once after restart")
	restored.open("contact:tigre")
	check(restored.count()==0,"opening marks read")
	check(restored.send_sticker("contact:tigre",2),"send sticker")
	check(not restored.send_sticker("contact:tigre",0),"prevent duplicate reply flood")
	restored.active = ""
	restored.advance(1)
	check(restored.count()==1,"reply delivered after leaving chat")
	check(restored.threads["contact:tigre"].size()==4,"sticker and reply in history")
	check(saves.save(Session.new(config),restored.snapshot()),"save sticker and reply")
	check(reopened.load_game()!=null,"reload sticker archive")
	var again = Inbox.new()
	again.restore(reopened.document.phone)
	check(again.threads["contact:tigre"][2].sticker is int,"JSON sticker index normalized")
	for i in range(50): again.append("contact:tigre",{"out":false,"text":"msg %d"%i})
	check(again.threads["contact:tigre"].size()==32 and again.count()==32,"bounded history and badge")
	check(Inbox.valid({}),"legacy saves without phone supported")
	var corrupt = again.snapshot()
	corrupt.unread["contact:tigre"] = -2
	check(not Inbox.valid(corrupt),"negative unread rejected")
	corrupt = again.snapshot()
	corrupt.threads["contact:tigre"][0] = {"out":true,"sticker":99}
	check(not Inbox.valid(corrupt),"invalid sticker rejected")
	var raw = JSON.parse_string(saves.export_text())
	raw.phone = corrupt
	check(not saves.import_text(JSON.stringify(raw)),"corrupt phone import rejected")
	check(saves.new_game() and saves.document.phone.is_empty(),"new game clears phone")
	var old = Inbox.new()
	old.append("contact:lupa",{"out":false,"text":"Archivo"})
	old.register("contact:lupa",["Pendiente"])
	var migrated = Inbox.new()
	migrated.restore(old.snapshot())
	check(migrated.count()==0 and not migrated.has_pending("contact:lupa") and migrated.threads["contact:lupa"].size()==1,"retired contact remains readable without notifications")
	var report = {"passed":passed,"failed":failed}
	var file = FileAccess.open("res://reports/phone-tests.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PHONE TESTS: ",passed," passed, ",failed," failed")
	quit(0 if failed==0 else 1)
