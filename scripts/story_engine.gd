class_name StoryEngine
extends RefCounted
## Прохождение графа сюжета: строки, варианты по флагам, выборы, переходы.
## Флаги передаются по ссылке (словарь принадлежит автозагрузке Game).

var nodes: Dictionary = {}
var start_id: String = ""
var flags: Dictionary = {}
var current_node_id: String = ""
var line_index: int = 0


func _init(story_data: Dictionary, p_flags: Dictionary) -> void:
	nodes = story_data.get("nodes", {})
	start_id = str(story_data.get("start", ""))
	flags = p_flags


func start(node_id: String = "", p_line_index: int = 0) -> void:
	var target := node_id if node_id != "" else start_id
	if not nodes.has(target):
		push_error("StoryEngine: неизвестный узел сюжета «%s»" % target)
		current_node_id = ""
		line_index = 0
		return
	current_node_id = target
	line_index = max(0, p_line_index)


func current_node() -> Dictionary:
	return nodes.get(current_node_id, {})


func lines() -> Array:
	return current_node().get("lines", [])


func line_count() -> int:
	return lines().size()


func current_line() -> Dictionary:
	if line_index < 0 or line_index >= lines().size():
		return {}
	return get_line(line_index)


func get_line(index: int) -> Dictionary:
	var node_lines := lines()
	if index < 0 or index >= node_lines.size():
		return {}
	var base: Dictionary = node_lines[index]
	if not base.has("variants"):
		return base
	for variant in base.get("variants", []):
		if typeof(variant) != TYPE_DICTIONARY:
			continue
		if when_matches(variant.get("when", {})):
			var merged := base.duplicate(true)
			merged.erase("variants")
			for key in variant.keys():
				if key == "when":
					continue
				merged[key] = variant[key]
			return merged
	var fallback := base.duplicate(true)
	fallback.erase("variants")
	return fallback


func when_matches(when: Dictionary) -> bool:
	for key in when.keys():
		if not flags.has(key):
			return false
		if flags[key] != when[key]:
			return false
	return true


func advance() -> void:
	line_index += 1


func at_end_of_lines() -> bool:
	return line_index >= lines().size()


func choices_data() -> Dictionary:
	var data = current_node().get("choices", {})
	return data if typeof(data) == TYPE_DICTIONARY else {}


func choices() -> Array:
	return choices_data().get("options", [])


func at_choices() -> bool:
	return at_end_of_lines() and choices().size() > 0


func choose(option_index: int) -> String:
	var opts := choices()
	if option_index < 0 or option_index >= opts.size():
		return ""
	var option: Dictionary = opts[option_index]
	var set_values = option.get("set", {})
	if typeof(set_values) == TYPE_DICTIONARY:
		for key in set_values.keys():
			flags[key] = set_values[key]
	return str(option.get("next", ""))


func after_lines() -> Dictionary:
	var node := current_node()
	if node.has("choices"):
		return {"type": "choices"}
	if node.has("battle"):
		return {"type": "battle", "id": str(node["battle"])}
	if node.has("next"):
		return {"type": "node", "id": str(node["next"])}
	if node.has("end"):
		return {"type": "end", "info": node["end"]}
	return {"type": "end", "info": {"id": "end", "title": "Конец", "subtitle": "", "closing": ""}}


func validate(story_data: Dictionary, battles: Dictionary, units: Dictionary = {}, abilities: Dictionary = {}) -> Array:
	var issues: Array = []
	var speakers: Dictionary = story_data.get("speakers", {})
	if not nodes.has(start_id):
		issues.append("Стартовый узел «%s» не найден." % start_id)
	for node_id in nodes.keys():
		var node: Dictionary = nodes[node_id]
		var node_lines: Array = node.get("lines", [])
		for i in node_lines.size():
			var line: Dictionary = node_lines[i]
			var sp := str(line.get("speaker", ""))
			if sp != "" and not speakers.has(sp):
				issues.append("Узел %s, строка %d: спикер «%s» не описан." % [node_id, i, sp])
			for v in line.get("variants", []):
				var vsp := str(v.get("speaker", sp))
				if vsp != "" and not speakers.has(vsp):
					issues.append("Узел %s, строка %d: спикер варианта «%s» не описан." % [node_id, i, vsp])
		if node.has("next") and not nodes.has(str(node["next"])):
			issues.append("Узел %s: следующий узел «%s» не найден." % [node_id, node["next"]])
		if node.has("battle"):
			var bid := str(node["battle"])
			if not battles.has(bid):
				issues.append("Узел %s: бой «%s» не описан." % [node_id, bid])
			else:
				var battle: Dictionary = battles[bid]
				for key in ["victory_node", "defeat_node"]:
					if not nodes.has(str(battle.get(key, ""))):
						issues.append("Бой %s: узел %s «%s» не найден." % [bid, key, battle.get(key, "")])
				for unit_id in battle.get("allies", []) + battle.get("enemies", []):
					if not units.is_empty() and not units.has(str(unit_id)):
						issues.append("Бой %s: юнит «%s» не найден." % [bid, unit_id])
					elif units.has(str(unit_id)):
						for ability_id in units[str(unit_id)].get("abilities", []):
							if not abilities.is_empty() and not abilities.has(str(ability_id)):
								issues.append("Юнит %s: способность «%s» не найдена." % [unit_id, ability_id])
		if node.has("choices"):
			var opts: Array = node["choices"].get("options", [])
			for j in opts.size():
				var opt: Dictionary = opts[j]
				if not nodes.has(str(opt.get("next", ""))):
					issues.append("Узел %s, выбор %d: следующий узел «%s» не найден." % [node_id, j, opt.get("next", "")])
	return issues
