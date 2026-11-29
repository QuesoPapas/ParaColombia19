extends RefCounted
const Session = preload("res://core/session.gd")
var config: Dictionary
func _init(data: Dictionary) -> void: config = data
func choose(game, target: String, id: String) -> bool:
	if not game.resolver.preview(game.g,target,id).available: return false
	game.open_chat(target)
	return game.choose(id).ok
func run(strategy: String, seed_value: int) -> Dictionary:
	var data = config.duplicate(true)
	data.balance.spawning.seed = seed_value
	var game = Session.new(data)
	var s = game.g.s
	var bot = data.bots
	while s.status == "playing":
		if strategy != "Ignorar todo":
			for point in s.points.duplicate(true):
				var event = game.db.get_event(point.eventId)
				if event.color == "verde":
					choose(game,point.id,"reject" if strategy == "Solo honesta" else "discreet" if s.R>bot.safeRisk else "full")
				elif event.color == "rojo" and strategy != "Solo verdes":
					for option in event.opciones:
						if option.efectos.get("C",0)>0 and choose(game,point.id,option.id): break
				elif event.color == "morado" and strategy == "Ruta romántica": choose(game,point.id,"accept")
			if s.emergency >= 0: choose(game,"censura","use")
			if strategy != "Solo verdes":
				while s.status == "playing" and s.R>bot.dangerRisk and choose(game,"cortina","use"): pass
				while s.status == "playing" and s.C<bot.confidenceTarget and choose(game,"caridad","use"): pass
				if s.F>bot.cashReserve and s.levels.bodegas_redes<bot.bodegasTarget: game.buy("bodegas_redes")
				if strategy != "Solo honesta" and s.F>bot.cashReserve and s.levels.bufete_informaticos<bot.lawyerTarget: game.buy("bufete_informaticos")
		game.advance(data.balance.calendar.secondsPerMonth)
	return {"ending":s.ending,"mes":mini(s.mes,data.balance.calendar.lastMonth),"C":s.C,"F":s.F,"R":s.R,"A":s.A}
func batch(runs: int) -> Array:
	var report: Array = []
	for strategy in config.bots.strategies:
		var endings: Dictionary = {}
		var totals = {"C":0.0,"F":0.0,"R":0.0,"A":0.0}
		for i in range(runs):
			var result = run(strategy,int(config.bots.firstSeed)+i)
			endings[result.ending] = endings.get(result.ending,0)+1
			for key in totals: totals[key] += result[key]/runs
		report.append({"strategy":strategy,"runs":runs,"endings":endings,"averages":totals})
	return report
