extends RefCounted
static func load_config() -> Dictionary:
	var config = {}
	for name in ["balance", "events", "upgrades", "regions", "endings", "bots", "connections"]:
		config[name] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
	return config
