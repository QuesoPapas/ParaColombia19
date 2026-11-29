extends RefCounted
static func evaluate(g) -> String:
	if g.s.status == "playing" and (g.s.mes <= g.config.balance.calendar.lastMonth or g.s.emergency >= 0): return ""
	var catalog = g.config.endings.duplicate(true)
	catalog.sort_custom(func(a, b): return a.prioridad < b.prioridad)
	for e in catalog:
		if g.s.status == "defeat":
			if e.get("defeat", false): return e.id
			continue
		if e.get("defeat", false): continue
		var matches = true
		for key in e.condiciones:
			for op in e.condiciones[key]:
				var a = g.s[key]
				var b = e.condiciones[key][op]
				if op == "eq" and a != b: matches = false
				elif op == "gte" and a < b: matches = false
				elif op == "lt" and a >= b: matches = false
		if matches: return e.id
	return ""
