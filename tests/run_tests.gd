extends SceneTree
const Loader = preload("res://adapters/config_loader.gd")
const Session = preload("res://core/session.gd")
const Save = preload("res://core/save_system.gd")
const Ending = preload("res://core/endings.gd")
const Structures = preload("res://core/structures.gd")
var passed = 0
var failed = 0
var data: Dictionary
class Memory:
	extends RefCounted
	var text = ""
	var fail = false
	func read_text(): return text
	func write_text(value):
		if fail: return false
		text = value
		return true
func check(condition: bool, title: String) -> void:
	if condition: passed += 1
	else:
		failed += 1
		printerr("FAIL: " + title)
func near(a: float,b: float) -> bool: return absf(a-b)<0.00001
func game(): return Session.new(data)
func point(g,id: String) -> void:
	g.g.s.points = [{"id":"test","eventId":id,"region":"andina","createdMonth":g.g.s.mes,"expiresMonth":g.g.s.mes+2}]
func _initialize() -> void:
	data = Loader.load_config()
	var g = game()
	check(g.g.s.C == 50 and g.g.s.F == 100,"initial indicators")
	check(g.g.s.regions == ["andina"],"initial region")
	g.g.s.points.clear()
	g.advance(29)
	check(g.g.s.mes == 1,"partial month")
	g.advance(1)
	check(g.g.s.mes == 2 and near(g.g.s.C,48.5) and near(g.g.s.F,134.55),"monthly order and economy")
	check(g.last_trace.size() == 12,"12 tick stages")
	g.g.effects({"C":200,"A":200,"F":-10000,"R":-50})
	check(g.g.s.C == 100 and g.g.s.A == 100 and g.g.s.F == 0 and g.g.s.R == 0,"clamps")
	g = game()
	check(g.g.s.points.size() <= 4 and g.g.s.chat.is_empty(),"initial spawn no auto chat")
	var first = g.g.s.points[0].id
	g.open_chat(first)
	g.advance(90)
	check(g.g.s.mes == 1,"chat pauses month")
	g.close_chat()
	g.g.s.manual_pause = true
	g.advance(90)
	check(g.g.s.mes == 1,"manual pause")
	g.g.s.manual_pause = false
	point(g,"robo")
	var p = g.resolver.preview(g.g,"test","full")
	g.open_chat("test")
	check(g.choose("full").ok,"green choice")
	check(g.g.s.verdes_aceptados == 1 and near(g.g.s.F,400) and near(g.g.s.R,p.effects.R),"green transaction")
	check(not g.resolver.resolve(g.g,"test","full").ok,"cannot resolve twice")
	g = game();point(g,"terremoto")
	var before = g.g.s.duplicate(true)
	check(not g.resolver.resolve(g.g,"test","a").ok and before == g.g.s,"insufficient funds atomic")
	g = game();point(g,"villa")
	before = g.g.s.duplicate(true)
	check(g.resolver.resolve(g.g,"test","postpone").ok and g.g.s == before,"postpone preserves point and RNG")
	g = game();g.g.s.points.clear();g.g.s.mes=8;g.spawner.spawn(g.g)
	check("villa" in g.g.s.seenPurple,"purple month gate")
	g.g.s.mes=10;g.spawner.expire(g.g);g.spawner.spawn(g.g)
	check(g.db.eligible(g.g,"morado").is_empty(),"no purple repeats")
	g.g.s.mes=16;check(g.db.eligible(g.g,"morado").is_empty(),"affinity gate")
	g.g.s.A=25;check(g.db.eligible(g.g,"morado").size()==1,"affinity unlock")
	g=game();point(g,"contratos");g.g.s.points[0].expiresMonth=2;g.g.s.mes=2;g.spawner.expire(g.g)
	check(near(g.g.s.C,50-8*g.g.scale()),"red expiry scales")
	var c=g.g.s.C;g.spawner.expire(g.g);check(g.g.s.C==c,"expiry once")
	g=game();g.g.s.F=100000
	for u in data.upgrades:
		var initial=g.g.s.F
		var total=0
		for cost in u.costos: total+=cost;check(g.buy(u.id),"buy "+u.id)
		check(near(initial-g.g.s.F,total),"table cost "+u.id)
		check(not g.buy(u.id),"max level "+u.id)
	check(g.g.photo_chance()==5,"security photo floor")
	g.g.s.regalo_comprometedor=true;check(g.g.photo_chance()==20,"gift photo bonus")
	g=game();g.g.s.F=2000;g.g.s.R=90;g.g.s.mafia_exposed=true
	check(not g.buy("operacion_silencio"),"silence prerequisite")
	g.g.s.levels.reclutamiento=2
	check(g.buy("operacion_silencio") and g.g.s.R==40 and not g.g.s.mafia_exposed,"silence cleanup")
	check(not g.buy("operacion_silencio"),"silence once")
	for pair in [["bufete_informaticos","robo"],["bufete_lavado","lavado"],["bufete_financiacion","campanas"],["bufete_contrabando","ruta"]]:
		g=game();point(g,pair[1]);var base=g.resolver.preview(g.g,"test","full").effects.R;g.g.s.levels[pair[0]]=5
		check(near(g.resolver.preview(g.g,"test","full").effects.R,base*.5),"lawyer crime "+pair[0])
	g=game();g.g.s.levels.optimizacion=5;g.g.s.levels.manejo_crisis=5;g.g.s.mes=48;point(g,"contratos")
	check(near(g.resolver.preview(g.g,"test","a").effects.C,11.2),"crisis confidence bonus")
	check(near(g.resolver.preview(g.g,"caridad","use").effects.F,-72),"media discount")
	g.g.s.F=450;g.g.effects({"R":100});check(g.g.s.emergency==10,"discounted grace affordability")
	g.open_chat("censura");g.advance(9);check(g.g.s.status=="playing","real grace 9 seconds")
	check(g.choose("use").ok and g.g.s.R==60 and near(g.g.s.F,0),"censorship rescue")
	g=game();g.g.effects({"R":100});check(g.g.s.status=="defeat","no funds immediate risk defeat")
	g=game();g.g.s.F=1000;g.g.effects({"R":100});g.g.s.manual_pause=true;g.advance(10);check(g.g.s.status=="defeat","emergency ignores pauses")
	g=game();g.g.s.mes=49;g.g.s.C=70;g.g.s.F=3000;g.g.s.eventos_jonatan_completados=3;g.g.s.R=49
	check(Ending.evaluate(g.g)=="romantica","romance priority")
	g.g.s.R=50;check(Ending.evaluate(g.g)=="heroina","heroine priority")
	g.g.s.verdes_aceptados=1;check(Ending.evaluate(g.g)=="sombras","shadow ending")
	g.g.s.C=39;check(Ending.evaluate(g.g)=="dorada","golden ending")
	g.g.s.C=40;check(Ending.evaluate(g.g)=="gris","gray boundary")
	g.g.defeat("test");check(Ending.evaluate(g.g)=="escandalo","defeat priority")
	var config=data.duplicate(true);config.events=[];g=Session.new(config);g.g.s.levels.bodegas_redes=8;g.advance(48*30)
	check(g.g.s.mes==49 and g.g.s.status=="completed" and near(g.g.s.F,1780),"48 full months headless")
	g=game();g.advance(13);g.g.s.F=1000;g.buy("bodegas_redes")
	var memory=Memory.new();var saves=Save.new(memory,data)
	check(saves.save(g),"save success")
	var old_document=JSON.parse_string(memory.text)
	old_document.incidents={"training":true,"units":[]}
	check(saves.import_text(JSON.stringify(old_document)) and not JSON.parse_string(memory.text).has("incidents"),"legacy dispatch data removed while campaign is retained")
	var loaded=saves.load_game();check(loaded.g.s==g.g.s,"roundtrip state")
	check(loaded.journal.to_array()==g.journal.to_array(),"linked log restored")
	g.advance(17);loaded.advance(17);check(g.g.s==loaded.g.s,"RNG and next tick retained")
	g.g.defeat("test");g.finish();saves.save(g);saves.new_game();check("escandalo" in saves.document.gallery,"gallery survives restart")
	var raw=memory.text;check(not saves.import_text("{bad") and memory.text==raw,"corruption atomic")
	memory.fail=true;check(not saves.save(g),"write failure")
	var stack=Structures.Stack.new();stack.push("a");stack.push("b");check(stack.pop()=="b" and stack.pop()=="a" and stack.empty(),"LIFO stack")
	var queue=Structures.Queue.new();queue.enqueue("a");queue.enqueue("b");check(queue.dequeue()=="a" and queue.dequeue()=="b" and queue.empty(),"FIFO queue")
	var ids=Structures.IdSet.new(["a","a"]);ids.add("b");check(ids.values().size()==2 and ids.has("a"),"set uniqueness")
	var linked=Structures.LinkedLog.new();linked.append({"id":1});linked.append({"id":2});check(linked.to_array()==[{"id":1},{"id":2}],"linked list ordered")
	var sparse=Structures.SparseArray.new();sparse.put(48,"end");check(sparse.entries.size()==1 and sparse.at(12)==null,"sparse array")
	var matrix=Structures.SparseMatrix.new();var cell=matrix.occupy_near(Vector2i(5,6),"a");var other=matrix.occupy_near(Vector2i(5,6),"b");check(cell!=other and matrix.cells.size()==2,"sparse matrix collision avoidance")
	var tree=Structures.CatalogTree.new(data.upgrades);check(tree.groups().size()==4 and tree.branches("Bufete").size()==4,"rooted catalog tree")
	var graph=Structures.RegionGraph.new(data.connections);check(graph.route("andina","pacifico",["andina","eje_cafetero","pacifico"])==["andina","eje_cafetero","pacifico"],"graph BFS route")
	check(graph.route("andina","pacifico",["andina"]).is_empty(),"graph locked regions")
	var file_port = preload("res://adapters/file_storage.gd").new("res://reports/qa-save.json")
	var disk_saves = Save.new(file_port,data)
	g=game();g.advance(7);check(disk_saves.save(g),"atomic file write")
	g.g.s.F=1000;g.buy("bodegas_redes");check(disk_saves.save(g),"atomic overwrite and backup")
	check(disk_saves.load_game().g.s==g.g.s,"disk roundtrip")
	check(FileAccess.file_exists("res://reports/qa-save.json.bak"),"backup exists")
	var web_state=g.g.s.duplicate(true)
	web_state.emergencyRemaining=null
	web_state.reason=null
	web_state.erase("emergency")
	var web={"version":1,"games":{"full":{"state":web_state,"elapsed":7,"paused":true}},"gallery":["heroina"]}
	var importer=Save.new(Memory.new(),data)
	check(importer.import_text(JSON.stringify(web)),"web v1 migration")
	var migrated=importer.load_game()
	check(migrated.g.s.elapsed==7 and migrated.g.s.manual_pause and migrated.g.s.levels.bodegas_redes==1,"web clock levels and pause")
	check("heroina" in importer.document.gallery,"web gallery migration")
	var sim=preload("res://core/simulator.gd").new(data)
	check(sim.run("Equilibrada",19)==sim.run("Equilibrada",19),"deterministic native simulator")
	var result={"passed":passed,"failed":failed,"engine":Engine.get_version_info().string}
	var file=FileAccess.open("res://reports/tests.json",FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"));file.close()
	print("NATIVE TESTS: ",passed," passed, ",failed," failed")
	quit(0 if failed==0 else 1)
