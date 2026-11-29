extends RefCounted
## Explicit, reusable structures used by gameplay, UI navigation and diagnostics.
class Stack:
	extends RefCounted
	var items: Array = []
	func push(value) -> void: items.append(value)
	func pop(): return null if items.is_empty() else items.pop_back()
	func empty() -> bool: return items.is_empty()

class Queue:
	extends RefCounted
	var items: Array = []
	var head = 0
	func enqueue(value) -> void: items.append(value)
	func dequeue():
		if head >= items.size(): return null
		var value = items[head]
		head += 1
		if head * 2 >= items.size():
			items = items.slice(head)
			head = 0
		return value
	func empty() -> bool: return head >= items.size()

class IdSet:
	extends RefCounted
	var keys: Dictionary = {}
	func _init(values: Array = []) -> void:
		for value in values: keys[value] = true
	func add(value) -> void: keys[value] = true
	func has(value) -> bool: return keys.has(value)
	func values() -> Array: return keys.keys()

class LogEntry:
	extends RefCounted
	var value: Dictionary
	var next = null
	func _init(data: Dictionary) -> void: value = data

class LinkedLog:
	extends RefCounted
	var first = null
	var last = null
	var count = 0
	func append(value: Dictionary) -> void:
		var entry = LogEntry.new(value)
		if last == null: first = entry
		else: last.next = entry
		last = entry
		count += 1
	func to_array() -> Array:
		var result: Array = []
		var cursor = first
		while cursor != null:
			result.append(cursor.value.duplicate(true))
			cursor = cursor.next
		return result

class SparseArray:
	extends RefCounted
	var entries: Dictionary = {}
	func put(index: int, value) -> void: entries[str(index)] = value
	func at(index: int, default = null): return entries.get(str(index), default)

class SparseMatrix:
	extends RefCounted
	var cells: Dictionary = {}
	func get_cell(row: int, col: int): return cells.get(Vector2i(row,col))
	func occupy_near(cell: Vector2i, value) -> Vector2i:
		for radius in range(cells.size()+2):
			for row in range(cell.x-radius,cell.x+radius+1):
				for col in range(cell.y-radius,cell.y+radius+1):
					var candidate = Vector2i(row,col)
					if not cells.has(candidate):
						cells[candidate] = value
						return candidate
		return cell

class CatalogTree:
	extends RefCounted
	var root = {"id":"gobierno", "children":[]}
	func _init(catalog: Array) -> void:
		var groups: Dictionary = {}
		for u in catalog:
			if not groups.has(u.group):
				groups[u.group] = {"id":u.group,"children":[]}
				root.children.append(groups[u.group])
			var branch = {"id":u.id,"data":u,"children":[]}
			for level in range(u.costos.size()): branch.children.append({"id":level+1,"cost":u.costos[level],"children":[]})
			groups[u.group].children.append(branch)
	func groups() -> Array: return root.children.map(func(n): return n.id)
	func branches(group: String) -> Array:
		for node in root.children:
			if node.id == group: return node.children.map(func(n): return n.data)
		return []

class RegionGraph:
	extends RefCounted
	var adjacency: Dictionary = {}
	func _init(edges: Array) -> void:
		for edge in edges:
			for id in edge:
				if not adjacency.has(id): adjacency[id] = []
			if not edge[1] in adjacency[edge[0]]: adjacency[edge[0]].append(edge[1])
			if not edge[0] in adjacency[edge[1]]: adjacency[edge[1]].append(edge[0])
	func route(start: String, goal: String, allowed: Array) -> Array:
		if not start in allowed or not goal in allowed: return []
		var queue = Queue.new()
		var visited = IdSet.new([start])
		var parent: Dictionary = {}
		queue.enqueue(start)
		while not queue.empty():
			var id = queue.dequeue()
			if id == goal:
				var path = [goal]
				while path[0] != start: path.push_front(parent[path[0]])
				return path
			for neighbor in adjacency.get(id,[]):
				if neighbor in allowed and not visited.has(neighbor):
					visited.add(neighbor)
					parent[neighbor] = id
					queue.enqueue(neighbor)
		return []
