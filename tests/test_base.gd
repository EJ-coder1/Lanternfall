class_name TestBase
extends Node
## Shared helpers for the headless test scenes.

var passes: int = 0
var fails: int = 0


func check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		passes += 1
		print("PASS  ", label)
	else:
		fails += 1
		print("FAIL  ", label, "   ", detail)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func hold(action: String, n: int) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)


func finish() -> void:
	print("----------------------------------------")
	print("%d passed, %d failed" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)


func fresh_save_path(name: String) -> void:
	SaveSystem.path = "user://%s.json" % name
	SaveSystem.delete_save()


func _press_buy(root: Node, text: String) -> bool:
	var b := find_button(root, text)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


func find_button(root: Node, text: String) -> Button:
	for c in root.get_children():
		if c is Button and (c as Button).text == text:
			return c as Button
		var r := find_button(c, text)
		if r != null:
			return r
	return null
