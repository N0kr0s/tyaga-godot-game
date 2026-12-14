class_name CustomerDialogue
extends RefCounted

# One shared set of pools per customer type, retained between visits and shifts.
class Pool:
	var lines: PackedStringArray
	var order: Array[int] = []
	var cursor := 0

	func _init(values: PackedStringArray) -> void:
		lines = values
		order.resize(values.size())
		for i in order.size():
			order[i] = i

	func draw(rng: RandomNumberGenerator) -> String:
		var count := lines.size()
		if count == 0:
			return ""
		if count == 1:
			return lines[0]
		var upper := count - 1
		if cursor == count:
			cursor = 0
			# Previous draw is at the final slot: exclude it across cycle boundaries.
			upper -= 1
		var selected := rng.randi_range(cursor, upper)
		var index := order[selected]
		order[selected] = order[cursor]
		order[cursor] = index
		cursor += 1
		return lines[index]

var pools: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func add(event: StringName, lines: PackedStringArray) -> void:
	pools[event] = Pool.new(lines)

func pick(event: StringName, fallback: String = "") -> String:
	if not pools.has(event):
		return fallback
	return pools[event].draw(rng)
