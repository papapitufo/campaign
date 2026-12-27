extends Node
# Plays guns through the game's own mixer and records what comes out. Run: Godot --path . res://tests/loud.tscn -- out=<dir>
func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("out="): dir = a.trim_prefix("out=")
	Sounds.load_all()
	var tape := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, tape)
	for g in Rules.GUNS.size():
		tape.set_recording_active(true)
		var gun: Dictionary = Rules.GUNS[g]; var echo := AudioStreamPlayer.new(); echo.bus = "Guns"; echo.volume_db = Sounds.level(gun) - 6.0; add_child(echo)
		for k in (12 if gun.auto else 2):
			var p := AudioStreamPlayer.new(); p.stream = Sounds.bank["g%d" % g]; p.bus = "Guns"; p.volume_db = Sounds.level(gun); add_child(p); p.play()
			echo.stream = Sounds.bank["tail_" + ["s", "l", "s", "m", "l", "s", "m", "m", "s", "m", "s", "m"][g]]; echo.play()
			await get_tree().create_timer(60.0 / gun.rpm).timeout
		await get_tree().create_timer(1.2).timeout
		tape.set_recording_active(false); tape.get_recording().save_to_wav("%s/loud_%02d.wav" % [dir, g])
	get_tree().quit()
