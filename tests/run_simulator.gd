extends SceneTree
const Loader = preload("res://adapters/config_loader.gd")
const Simulator = preload("res://core/simulator.gd")
func _initialize() -> void:
	var config = Loader.load_config()
	var report = {"engine":Engine.get_version_info().string,"full48":Simulator.new(config).batch(int(config.bots.runs))}
	var mvp = config.duplicate(true)
	mvp.balance.calendar.lastMonth=12
	mvp.regions=mvp.regions.filter(func(r): return r.id=="andina")
	mvp.events=mvp.events.filter(func(e): return e.color!="morado")
	mvp.endings=mvp.endings.filter(func(e): return e.id in ["escandalo","heroina","gris"])
	report.mvp12=Simulator.new(mvp).batch(int(config.bots.runs))
	var file=FileAccess.open("res://reports/native-balance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"));file.close()
	print("SIMULATION COMPLETE: 1000 games x 5 strategies x 2 scenarios")
	quit()
