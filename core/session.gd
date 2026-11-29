extends RefCounted
signal changed
const State = preload("res://core/state.gd")
const DB = preload("res://core/event_db.gd")
const Spawner = preload("res://core/spawner.gd")
const Resolver = preload("res://core/resolver.gd")
const Upgrades = preload("res://core/upgrades.gd")
const Endings = preload("res://core/endings.gd")
const Structures = preload("res://core/structures.gd")
var notifications = Structures.Queue.new()
var journal = Structures.LinkedLog.new()
var ledger = Structures.SparseArray.new()
var tree
var graph
var g
var db
var spawner
var resolver
var upgrades = Upgrades.new()
var overlay_pause = false
var last_trace: Array = []
func _init(config: Dictionary) -> void:
	g = State.new(config)
	tree = Structures.CatalogTree.new(config.upgrades)
	graph = Structures.RegionGraph.new(config.connections)
	db = DB.new(config.events)
	spawner = Spawner.new(db)
	resolver = Resolver.new(db)
	spawner.spawn(g)
func open_chat(target: String) -> bool:
	if g.s.status != "playing" or resolver.event(g, target).is_empty(): return false
	g.s.chat = target
	changed.emit()
	return true
func close_chat() -> void:
	g.s.chat = ""
	changed.emit()
func choose(id: String) -> Dictionary:
	var target = g.s.chat
	var result = resolver.resolve(g, g.s.chat, id)
	if result.ok:
		g.s.chat = ""
		record("Decisión: %s / %s" % [target,id])
		if result.photo: notifications.enqueue("Una prueba se filtró a la prensa.")
	finish()
	changed.emit()
	return result
func buy(id: String) -> bool:
	var result = upgrades.buy(g, id)
	finish()
	if result:
		record("Mejora: " + id)
		changed.emit()
	return result
func record(text: String) -> void:
	journal.append({"mes":g.s.mes,"text":text})
	ledger.put(int(g.s.mes),{"C":g.s.C,"F":g.s.F,"R":g.s.R,"A":g.s.A})
	notifications.enqueue(text)
func route_for(target: String) -> Array:
	for p in g.s.points:
		if p.id == target: return graph.route("andina",p.region,g.s.regions)
	return ["andina"]
func finish() -> void:
	if g.s.mes > g.config.balance.calendar.lastMonth and g.s.status == "playing" and g.s.emergency < 0: g.s.status = "completed"
	if g.s.status != "playing":
		g.s.ending = Endings.evaluate(g)
		g.s.chat = ""
func month_tick() -> void:
	if g.s.status != "playing" or g.s.emergency >= 0: return
	last_trace = ["month", "bodegas", "decay", "income", "cooling", "clamp", "expire", "regions", "spawn", "flags", "defeat", "ending"]
	g.s.mes += 1
	var blue_active = g.s.chat == "caridad" or g.s.points.any(func(point): return point.eventId == "caridad")
	if g.s.caridad_resuelta and g.s.mes >= g.s.caridad_reaparece_mes and not blue_active:
		g.s.caridad_resuelta = false
		g.s.caridad_reaparece_mes = 0
	g.s.C += g.upgrade("bodegas_redes").bonus[int(g.s.levels.bodegas_redes)]
	g.s.C -= g.config.balance.monthly.confidenceDecay
	g.s.F += g.config.balance.monthly.legalIncomeBase + g.config.balance.monthly.legalIncomeConfidence * g.s.C
	g.s.R -= g.config.balance.monthly.riskCooling
	g.clamp_all()
	spawner.expire(g)
	g.unlock_regions()
	spawner.spawn(g)
	g.clamp_all()
	g.flags()
	g.evaluate_defeat()
	finish()
	record("Cierre mensual")
	changed.emit()
func advance(seconds: float) -> void:
	if seconds < 0 or not is_finite(seconds): return
	while seconds > 0 and g.s.status == "playing":
		if g.s.emergency >= 0:
			g.s.emergency = maxf(0, g.s.emergency - seconds)
			if g.s.emergency <= 0: g.defeat("risk_timeout")
			finish()
			changed.emit()
			return
		if g.s.manual_pause or not g.s.chat.is_empty() or overlay_pause: return
		var step = minf(seconds, g.config.balance.calendar.secondsPerMonth - g.s.elapsed)
		g.s.elapsed += step
		seconds -= step
		if g.s.elapsed >= g.config.balance.calendar.secondsPerMonth:
			g.s.elapsed = 0.0
			month_tick()
