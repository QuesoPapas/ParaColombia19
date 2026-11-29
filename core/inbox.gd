extends RefCounted
## Serializable phone model. No Nodes, filesystem, audio or wall clock.
signal received(key: String, entry: Dictionary)
signal changed
var threads: Dictionary = {}
var unread: Dictionary = {}
var registered: Dictionary = {}
var pending: Array = []
var active = ""
var sound = true
var phone_stowed = false
var motion = true

func register(key: String, messages: Array, delay: float = 0.7) -> void:
	if registered.has(key): return
	registered[key] = true
	if not threads.has(key): threads[key] = []
	for i in range(messages.size()):
		pending.append({"key":key,"entry":{"out":false,"text":messages[i]},"left":delay+i*.85})
	changed.emit()

func has_pending(key: String) -> bool:
	return pending.any(func(item): return item.key == key)

func open(key: String) -> void:
	active = key
	unread[key] = 0
	var order = 0
	for item in pending:
		if item.key == key:
			item.left = minf(item.left,.7+order*.85)
			order += 1
	changed.emit()

func count() -> int:
	var total = 0
	for value in unread.values(): total += int(value)
	return total

func append(key: String, entry: Dictionary) -> void:
	if not threads.has(key): threads[key] = []
	threads[key].append(entry)
	if threads[key].size() > 32: threads[key].pop_front()
	if not entry.out and active != key: unread[key] = mini(32,int(unread.get(key,0))+1)
	received.emit(key,entry)
	changed.emit()

func advance(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	var ready: Array = []
	for item in pending:
		item.left -= delta
		if item.left <= 0: ready.append(item)
	pending = pending.filter(func(item): return item.left > 0)
	for item in ready: append(item.key,item.entry)

func send_sticker(key: String, index: int) -> bool:
	if index < 0 or index > 2 or has_pending(key): return false
	append(key,{"out":true,"sticker":index})
	var reply = ["¡Ese saludo merece otro rugido!","Mensaje recibido. Modo tigre.","Una pausa y un café. Te entiendo."][index]
	if key in ["contact:jhonathan","contact:anon"]:
		reply = "Un sticker no borra las pistas. Sigo investigando."
	pending.append({"key":key,"entry":{"out":false,"text":reply},"left":.8})
	changed.emit()
	return true

func snapshot() -> Dictionary:
	return {"threads":threads.duplicate(true),"unread":unread.duplicate(true),"registered":registered.duplicate(true),"pending":pending.duplicate(true),"sound":sound,"motion":motion,"phone_stowed":phone_stowed}

func restore(data: Dictionary) -> void:
	threads = data.get("threads",{}).duplicate(true)
	unread = data.get("unread",{}).duplicate(true)
	registered = data.get("registered",{}).duplicate(true)
	pending = data.get("pending",[]).duplicate(true)
	sound = data.get("sound",true)
	motion = data.get("motion",true)
	phone_stowed = data.get("phone_stowed",false)
	active = ""
	# NODO 404 and Jhonathan are one identity; migrate the former thread.
	if threads.has("contact:anon"):
		var merged = threads.get("contact:jhonathan",[]) + threads["contact:anon"]
		threads["contact:jhonathan"] = merged.slice(maxi(0,merged.size()-32))
		threads.erase("contact:anon")
		unread["contact:jhonathan"] = mini(32,int(unread.get("contact:jhonathan",0))+int(unread.get("contact:anon",0)))
	unread.erase("contact:anon")
	registered.erase("contact:anon")
	for item in pending:
		if item.key == "contact:anon": item.key = "contact:jhonathan"
	# Keep delivered history when a character leaves the active roster.
	for id in ["abelardo","lupa","cafe"]:
		var retired = "contact:"+id
		unread.erase(retired)
		pending = pending.filter(func(item): return item.key != retired)
	for key in threads:
		for entry in threads[key]:
			if entry.has("sticker"): entry.sticker = int(entry.sticker)

static func valid_entry(e) -> bool:
	if not e is Dictionary or not e.get("out") is bool: return false
	if e.has("sticker"):
		var v = e.sticker
		return (v is int or v is float) and is_finite(v) and v == floor(v) and v >= 0 and v <= 2
	return e.get("text") is String and e.text.length() <= 4000

static func valid(data) -> bool:
	if not data is Dictionary: return false
	for field in ["threads","unread","registered"]:
		if not data.get(field,{}) is Dictionary or data.get(field,{}).size()>512: return false
	if not data.get("pending",[]) is Array or data.get("pending",[]).size()>1024: return false
	if not data.get("phone_stowed",false) is bool or not data.get("sound",true) is bool or not data.get("motion",true) is bool: return false
	for key in data.get("threads",{}):
		if not key is String or key.length()>160: return false
		var entries = data.threads[key]
		if not entries is Array or entries.size()>32: return false
		for entry in entries:
			if not valid_entry(entry): return false
	for key in data.get("unread",{}):
		var v = data.unread[key]
		if not key is String or not (v is int or v is float): return false
		if not is_finite(v) or v != floor(v) or v<0 or v>32: return false
	for key in data.get("registered",{}):
		if not key is String or not data.registered[key] is bool: return false
	for item in data.get("pending",[]):
		if not item is Dictionary or not item.get("key") is String or not valid_entry(item.get("entry")): return false
		var time = item.get("left")
		if not (time is float or time is int): return false
		if not is_finite(time) or time<0 or time>3600: return false
	return true
