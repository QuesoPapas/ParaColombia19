extends RefCounted
const Structures = preload("res://core/structures.gd")
var events: Array
func _init(catalog: Array) -> void:
	events = catalog.duplicate(true)
func get_event(id: String) -> Dictionary:
	for e in events:
		if e.id == id: return e.duplicate(true)
	return {}
func eligible(g, color: String) -> Array:
	var result: Array = []
	var seen = Structures.IdSet.new(g.s.seenPurple)
	for e in events:
		if e.color != color or g.s.mes < e.condicion.get("mes_min", 1) or g.s.A < e.condicion.get("afinidad_min", 0): continue
		if e.region != "nacional" and not e.region in g.s.regions: continue
		if color == "morado" and seen.has(e.id): continue
		var active = false
		for point in g.s.points:
			if point.eventId == e.id: active = true
		if not active: result.append(e.duplicate(true))
	return result
