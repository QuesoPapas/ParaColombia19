extends RefCounted
var config: Dictionary
var s: Dictionary

func _init(data: Dictionary) -> void:
	config = data.duplicate(true)
	s = {"mes": int(config.balance.calendar.startMonth), "C": config.balance.initial.C, "F": config.balance.initial.F, "R": config.balance.initial.R, "A": config.balance.initial.A, "levels": {}, "points": [], "regions": [], "seenPurple": [], "spawnedMonths": [], "pointSequence": 0, "randomState": int(config.balance.spawning.seed), "verdes_aceptados": 0, "eventos_jonatan_completados": 0, "usos_censura": 0, "caridad_resuelta": false, "caridad_reaparece_mes": 0, "mafia_exposed": false, "regalo_comprometedor": false, "emergency": -1.0, "elapsed": 0.0, "manual_pause": false, "chat": "", "status": "playing", "ending": "", "reason": ""}
	for u in config.upgrades:
		s.levels[u.id] = 0
	unlock_regions()

func scale() -> float:
	return config.balance.scaling.base + config.balance.scaling.growth * minf(s.mes, config.balance.calendar.lastMonth) / config.balance.calendar.lastMonth

func upgrade(id: String) -> Dictionary:
	for u in config.upgrades:
		if u.id == id: return u
	return {}

func value(id: String) -> float:
	var u = upgrade(id)
	return float(u.values[int(s.levels.get(id, 0))]) if u.has("values") else 0.0

func censor_cost() -> float:
	var c = config.balance.censorship
	return c.baseCost * (1 + c.repeatGrowth * s.usos_censura) * scale() * (1 - value("optimizacion"))

func photo_chance() -> float:
	var p = config.balance.photo
	return maxf(p.minimum, p.baseProbability - p.reductionPerLevel * s.levels.get("seguridad_personal", 0)) + (p.giftIncrease if s.regalo_comprometedor else 0)

func roll() -> float:
	s.randomState = (int(s.randomState) * 1664525 + 1013904223) % 4294967296
	return float(s.randomState) / 4294967296.0

func pick(items: Array):
	return null if items.is_empty() else items[int(roll() * items.size())]

func clamp_all() -> void:
	for k in config.balance.limits:
		var bounds = config.balance.limits[k]
		s[k] = maxf(bounds[0], s[k])
		if bounds[1] != null: s[k] = minf(bounds[1], s[k])

func unlock_regions() -> void:
	s.regions.clear()
	for region in config.regions:
		if s.mes >= region.mes: s.regions.append(region.id)

func flags() -> void:
	var t = config.balance.thresholds
	if s.verdes_aceptados >= t.mafiaAccepted and s.R >= t.mafiaRisk: s.mafia_exposed = true

func defeat(reason: String) -> void:
	s.status = "defeat"
	s.reason = reason
	s.emergency = -1.0
	s.chat = ""

func evaluate_defeat() -> void:
	if s.status != "playing": return
	if s.C <= config.balance.thresholds.defeatConfidence:
		defeat("confidence")
	elif s.R >= config.balance.thresholds.defeatRisk or s.emergency >= 0:
		if s.F < censor_cost(): defeat("risk")
		elif s.emergency < 0: s.emergency = config.balance.censorship.graceSeconds

func effects(delta: Dictionary) -> void:
	if s.status != "playing": return
	for k in delta: s[k] += delta[k]
	clamp_all()
	flags()
	evaluate_defeat()
