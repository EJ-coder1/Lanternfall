class_name SkyTemple
extends Node2D
## The three lenses share one saved sequence. Zenith opens the return route
## to the Dusk balcony, which the player passes on the first ascent.
const SAVE_KEY := "sky_lenses"
var lenses: Array[SunLens] = []
var arches: Array[WindArch] = []
var portal: ExitPortal


static func progress() -> int:
	return clampi(int(GameState.flags.get(SAVE_KEY, 0)), 0, SunLens.NAMES.size())


func build(entities: Array, exit: ExitPortal) -> void:
	portal = exit
	for e: Dictionary in entities:
		match String(e["type"]):
			"lens":
				var lens := SunLens.new()
				lens.order = int(e["order"])
				lens.position = e["pos"]
				lens.struck.connect(_on_struck)
				add_child(lens)
				lenses.append(lens)
			"wind_arch":
				var arch := WindArch.new()
				arch.position = e["pos"]
				add_child(arch)
				arches.append(arch)
	arches[0].destination = arches[1]
	arches[1].destination = arches[0]
	_refresh()


func _refresh() -> void:
	var count := progress()
	for lens in lenses:
		lens.set_lit(lens.order < count)
	for arch in arches:
		arch.set_awake(count >= 2)
	portal.set_active(count == SunLens.NAMES.size())


func _on_struck(index: int) -> void:
	var next := progress()
	if index < next:
		return
	if index != next:
		Sfx.play("deny")
		GameState.toast.emit("The light needs %s first." % SunLens.NAMES[next])
		return
	GameState.flags[SAVE_KEY] = next + 1
	_refresh()
	GameState.quests_changed.emit()
	Sfx.play("reveal")
	match next:
		0: GameState.toast.emit("Dawn is lit. Seek Zenith in the far court.")
		1: GameState.toast.emit("Zenith is lit. Ride the wind back to Dusk.")
		2:
			GameState.give_item("dayglass", false)
			GameState.toast.emit("Dayglass Lens obtained. The summit exit is open.")
	if not SaveSystem.save_game():
		GameState.toast.emit("The lenses are lit. Save again at a lantern.")
