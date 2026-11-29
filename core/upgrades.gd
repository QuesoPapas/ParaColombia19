extends RefCounted
func quote(g, id: String) -> Dictionary:
	var u = g.upgrade(id)
	if u.is_empty(): return {"available": false, "reason": "Mejora desconocida"}
	var level = int(g.s.levels.get(id, 0))
	var cost = u.costos[level] if level < u.costos.size() else -1
	var reason = ""
	for required in u.get("requires", {}):
		if g.s.levels.get(required, 0) < u.requires[required]: reason = "Requiere %s nivel %d" % [required, u.requires[required]]
	if cost < 0: reason = "Nivel máximo / ya utilizado"
	elif g.s.F < cost: reason = "Fondos insuficientes"
	if g.s.status != "playing" or g.s.emergency >= 0: reason = "No disponible ahora"
	return {"level": level, "cost": cost, "available": reason.is_empty(), "reason": reason}
func buy(g, id: String) -> bool:
	var q = quote(g, id)
	if not q.available: return false
	var u = g.upgrade(id)
	g.s.F -= q.cost
	g.s.levels[id] = q.level + 1
	if u.has("effects"): g.effects(u.effects)
	if u.get("clearMafia", false): g.s.mafia_exposed = false
	return true
