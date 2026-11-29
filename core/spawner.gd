extends RefCounted
var db
var next_blue_month = -1.0
const MAX_BLUE_ACTIVE = 2
func _init(database) -> void: db = database
func spawn(g) -> void:
	var s = g.s
	var rules = g.config.balance.spawning
	if s.status != "playing" or s.mes > g.config.balance.calendar.lastMonth: return
	if next_blue_month < 0: next_blue_month = s.mes + randf_range(3.0,6.0)
	_spawn_blue_if_due(g)
	if s.mes in s.spawnedMonths: return
	s.spawnedMonths.append(s.mes)
	var red = g.roll() < rules.redProbability
	var green = g.roll() < rules.greenProbability
	var candidates = db.eligible(g, "morado").slice(0, maxi(0, int(rules.maxPurple) - s.seenPurple.size()))
	if red: candidates.append(g.pick(db.eligible(g, "rojo")))
	if green: candidates.append(g.pick(db.eligible(g, "verde")))
	for e in candidates:
		if e == null: continue
		if s.points.size() >= rules.maxActive: break
		var multiplier = 1.0 + g.value("reclutamiento") if e.color in ["rojo", "verde"] else 1.0
		s.pointSequence += 1
		s.points.append({"id": "point-%d" % s.pointSequence, "eventId": e.id, "region": g.pick(s.regions) if e.region == "nacional" else e.region, "createdMonth": s.mes, "expiresMonth": s.mes + e.duracion_meses * multiplier})
		if e.color == "morado": s.seenPurple.append(e.id)

func _spawn_blue_if_due(g) -> void:
	var s = g.s
	if s.mes < next_blue_month or s.points.size() >= g.config.balance.spawning.maxActive: return
	var active_blue = s.points.filter(func(point): return db.get_event(point.eventId).color == "azul").size()
	if active_blue >= MAX_BLUE_ACTIVE: return
	var candidates = db.eligible(g,"azul")
	if s.get("caridad_resuelta",false): candidates = candidates.filter(func(event): return event.id != "caridad")
	var event = g.pick(candidates)
	if event == null: return
	s.pointSequence += 1
	var region = g.pick(s.regions) if event.region == "nacional" else event.region
	s.points.append({"id":"point-%d" % s.pointSequence,"eventId":event.id,"region":region,"createdMonth":s.mes,"expiresMonth":s.mes+randf_range(3.0,6.0)})
	next_blue_month = s.mes + randf_range(3.0,6.0)
func expire(g) -> void:
	var remaining: Array = []
	for point in g.s.points:
		if point.expiresMonth <= g.s.mes:
			var e = db.get_event(point.eventId)
			for k in e.get("penalizacion_ignorar", {}): g.s[k] += e.penalizacion_ignorar[k] * g.scale()
		else: remaining.append(point)
	g.s.points = remaining
