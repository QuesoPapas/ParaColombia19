extends RefCounted
var db
func _init(database) -> void: db = database
func event(g, target: String) -> Dictionary:
	for point in g.s.points:
		if point.id == target and point.expiresMonth > g.s.mes: return db.get_event(point.eventId)
	var e = db.get_event(target)
	return e if e.get("color", "") == "azul" else {}
func preview(g, target: String, option_id: String) -> Dictionary:
	var e = event(g, target)
	var option: Dictionary = {}
	for o in e.get("opciones", []):
		if o.id == option_id: option = o
	if option.is_empty(): return {"available": false, "reason": "Oportunidad no disponible", "effects": {}}
	var effects = option.efectos.duplicate(true)
	for k in effects:
		if (k == "R" and effects[k] > 0) or (k != "R" and effects[k] < 0): effects[k] *= g.scale()
	for u in g.config.upgrades:
		if u.has("crime") and u.crime == e.get("tipo_delito", "") and effects.get("R", 0) > 0: effects.R *= 1 - u.reductions[int(g.s.levels[u.id])]
	if e.color == "azul" and effects.get("F", 0) < 0: effects.F *= 1 - g.value("optimizacion")
	if e.color == "rojo" and effects.get("C", 0) > 0: effects.C *= 1 + g.value("manejo_crisis")
	var censor = option.get("action", "") == "censor"
	if censor:
		effects.F = -g.censor_cost()
		effects.C = -g.config.balance.censorship.confidencePenalty * g.scale()
	var reason = ""
	if g.s.F + effects.get("F", 0) < 0: reason = "Fondos insuficientes"
	if e.get("requires", "") == "mafia" and not g.s.mafia_exposed: reason = "Mafia no expuesta"
	if e.get("requires", "") == "risk" and g.s.R < g.config.balance.thresholds.criticalRisk: reason = "Requiere riesgo crítico"
	if g.s.status != "playing" or (g.s.emergency >= 0 and not censor): reason = "No disponible ahora"
	return {"available": reason.is_empty(), "reason": reason, "effects": effects, "photo": g.photo_chance() if e.get("tirada_foto", false) and not option.get("postpone", false) else -1, "censor": censor}
func resolve(g, target: String, option_id: String) -> Dictionary:
	var p = preview(g, target, option_id)
	if not p.available: return {"ok": false, "photo": false}
	var e = event(g, target)
	var option: Dictionary = {}
	for o in e.opciones:
		if o.id == option_id: option = o
	if option.get("postpone", false): return {"ok": true, "photo": false}
	if p.censor:
		g.s.R = g.config.balance.censorship.targetRisk
		g.s.emergency = -1.0
		g.s.usos_censura += 1
	var photo = false
	if e.get("tirada_foto", false):
		photo = g.roll() * g.config.balance.photo.percentUnit < p.photo
		if photo: p.effects.R = p.effects.get("R", 0) + g.config.balance.photo.riskPenalty * g.scale()
		g.s.eventos_jonatan_completados += 1
		if e.get("gift", false): g.s.regalo_comprometedor = true
	if option.get("acceptGreen", false): g.s.verdes_aceptados += 1
	if e.id == "caridad":
		g.s.caridad_resuelta = true
		g.s.caridad_reaparece_mes = g.s.mes + 3
	g.effects(p.effects)
	if option.get("clearMafia", false): g.s.mafia_exposed = false
	if e.color != "azul": g.s.points = g.s.points.filter(func(point): return point.id != target)
	return {"ok": true, "photo": photo}
