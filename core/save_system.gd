extends RefCounted
const Session = preload("res://core/session.gd")
const Inbox = preload("res://core/inbox.gd")
var storage
var config: Dictionary
var error: String = ""
var document = {"version": 2, "game": null, "gallery": []}
var blocked = false
func _init(port, data: Dictionary) -> void:
	storage = port
	config = data
func valid_state(s) -> bool:
	if not s is Dictionary: return false
	if not s.has("caridad_resuelta"): s.caridad_resuelta = false
	if not s.has("caridad_reaparece_mes"): s.caridad_reaparece_mes = int(s.get("mes",1)) + 3 if s.caridad_resuelta else 0
	var template = Session.new(config).g.s
	for key in template:
		if not s.has(key): return false
	for key in ["mes", "pointSequence", "randomState", "verdes_aceptados", "eventos_jonatan_completados", "usos_censura"]:
		if not numeric(s[key]) or s[key] < 0 or floor(s[key]) != s[key]: return false
	if not numeric(s.caridad_reaparece_mes) or s.caridad_reaparece_mes < 0 or s.caridad_reaparece_mes > config.balance.calendar.lastMonth + 4 or floor(s.caridad_reaparece_mes) != s.caridad_reaparece_mes: return false
	if s.mes < 1 or s.mes > config.balance.calendar.lastMonth + 1: return false
	for key in config.balance.limits:
		var bounds = config.balance.limits[key]
		if not numeric(s[key]) or s[key] < bounds[0] or (bounds[1] != null and s[key] > bounds[1]): return false
	if not numeric(s.elapsed) or s.elapsed < 0 or s.elapsed >= config.balance.calendar.secondsPerMonth: return false
	if not numeric(s.emergency) or s.emergency < -1 or s.emergency > config.balance.censorship.graceSeconds: return false
	if not s.levels is Dictionary or not s.points is Array or not s.regions is Array or not s.seenPurple is Array or not s.spawnedMonths is Array: return false
	for key in ["mafia_exposed", "regalo_comprometedor", "manual_pause", "caridad_resuelta"]:
		if not s[key] is bool: return false
	for key in ["status", "ending", "reason", "chat"]:
		if not s[key] is String: return false
	if not s.status in ["playing", "completed", "defeat"]: return false
	if s.status == "completed" and s.mes <= config.balance.calendar.lastMonth: return false
	for u in config.upgrades:
		var level = s.levels.get(u.id, -1)
		if not numeric(level) or level < 0 or level > u.costos.size() or floor(level) != level: return false
	if s.points.size() > config.balance.spawning.maxActive or s.seenPurple.size() > config.balance.spawning.maxPurple: return false
	var ids = []
	var known_events = config.events.map(func(e): return e.id)
	var known_regions = config.regions.map(func(r): return r.id)
	for p in s.points:
		if not p is Dictionary: return false
		for key in ["id", "eventId", "region", "createdMonth", "expiresMonth"]:
			if not p.has(key): return false
		if not p.id is String or p.id in ids or not p.eventId in known_events or not p.region in known_regions: return false
		ids.append(p.id)
		if not numeric(p.createdMonth) or not numeric(p.expiresMonth) or p.createdMonth > s.mes or p.expiresMonth <= s.mes: return false
	for id in s.seenPurple:
		if not id in known_events: return false
	for month in s.spawnedMonths:
		if not numeric(month) or month < 1 or month > config.balance.calendar.lastMonth: return false
	return true
func numeric(value) -> bool:
	return (value is float or value is int) and is_finite(float(value))
func load_game():
	var raw = storage.read_text()
	if raw.is_empty(): return null
	var parsed = parse(raw)
	if parsed.is_empty():
		blocked = true
		return null
	document = parsed
	if document.game == null: return null
	return restore(document.game)
func parse(raw: String) -> Dictionary:
	var json = JSON.new()
	if json.parse(raw) != OK:
		error = "Archivo dañado: conserva la copia .bak."
		return {}
	var d = json.data
	if d is Dictionary and d.get("version",-1) == 1 and d.get("games") is Dictionary:
		d = convert_web(d)
	if not d is Dictionary or d.get("version", -1) != 2 or not d.has("game") or not d.get("gallery") is Array:
		error = "Formato de guardado incompatible."
		return {}
	if d.game != null and not valid_state(d.game):
		error = "Partida inválida. No se ha sobrescrito."
		return {}
	if not d.get("journal",[]) is Array or not d.get("ledger",{}) is Dictionary: return {}
	for entry in d.get("journal",[]):
		if not entry is Dictionary or not numeric(entry.get("mes")) or not entry.get("text") is String: return {}
	for month in d.get("ledger",{}):
		var row = d.ledger[month]
		if not row is Dictionary: return {}
		for key in ["C","F","R","A"]:
			if not numeric(row.get(key)): return {}
	for id in d.gallery:
		if not id is String: return {}
	if not Inbox.valid(d.get("phone",{})):
		error = "Historial del celular inválido."
		return {}
	d.erase("incidents") # Removed dispatch state in older version 2 saves.
	return d
func restore(state: Dictionary):
	var session = Session.new(config)
	for key in session.g.s: session.g.s[key] = state[key]
	session.g.s = session.g.s.duplicate(true)
	for key in ["mes","pointSequence","randomState","verdes_aceptados","eventos_jonatan_completados","usos_censura"]: session.g.s[key] = int(session.g.s[key])
	for id in session.g.s.levels: session.g.s.levels[id] = int(session.g.s.levels[id])
	session.g.s.spawnedMonths = session.g.s.spawnedMonths.map(func(month): return int(month))
	for point in session.g.s.points: point.createdMonth = int(point.createdMonth)
	session.g.s.chat = ""
	session.g.unlock_regions()
	session.g.evaluate_defeat()
	session.finish()
	for entry in document.get("journal",[]):
		var normalized = entry.duplicate(true)
		normalized.mes = int(normalized.mes)
		session.journal.append(normalized)
	session.ledger.entries = document.get("ledger",{}).duplicate(true)
	return session
func save(session, phone = null) -> bool:
	if blocked: return false
	var next = document.duplicate(true)
	if phone != null:
		if not Inbox.valid(phone): return false
		next.phone = phone.duplicate(true)
	next.game = session.g.s.duplicate(true)
	next.journal = session.journal.to_array()
	next.ledger = session.ledger.entries.duplicate(true)
	if not session.g.s.ending.is_empty() and not session.g.s.ending in next.gallery: next.gallery.append(session.g.s.ending)
	if not storage.write_text(JSON.stringify(next, "\t")):
		error = "No se pudo escribir el guardado."
		return false
	document = next
	error = ""
	return true
func new_game() -> bool:
	if blocked: return false
	var next = document.duplicate(true)
	next.game = null
	next.journal = []
	next.ledger = {}
	next.phone = {}
	if not storage.write_text(JSON.stringify(next)): return false
	document = next
	return true
func import_text(raw: String) -> bool:
	var parsed = parse(raw)
	if parsed.is_empty(): return false
	for id in document.gallery:
		if not id in parsed.gallery: parsed.gallery.append(id)
	if not storage.write_text(JSON.stringify(parsed)): return false
	document = parsed
	blocked = false
	error = ""
	return true
func export_text() -> String: return JSON.stringify(document, "\t")
func convert_web(web: Dictionary) -> Dictionary:
	var record = web.games.get("full")
	if not record is Dictionary or not record.get("state") is Dictionary: return {}
	var source = record.state
	var state = Session.new(config).g.s
	for key in state:
		if source.has(key): state[key] = source[key]
	state.elapsed = record.get("elapsed",0.0)
	state.manual_pause = record.get("paused",false)
	state.emergency = -1.0 if source.get("emergencyRemaining") == null else source.emergencyRemaining
	state.chat = ""
	state.reason = source.get("reason","") if source.get("reason") != null else ""
	state.ending = source.get("ending","") if source.get("ending") != null else ""
	return {"version":2,"game":state,"gallery":web.get("gallery",[]),"journal":[],"ledger":{}}
