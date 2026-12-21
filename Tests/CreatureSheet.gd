extends Node2D
## A still sheet of creatures for art review: each kind at rest and in its warning pose, enlarged.
## Usage: godot --path . res://Tests/CreatureSheet.tscn -- out=<file.png> kinds=a,b
var out_file := "shots/creatures.png"
var kinds: Array = ["thorn_crawler", "needle_darter", "ash_heap", "comma_guard", "stitch_spider", "glass_hopper", "sky_eye", "char_page", "bloom_spitter", "asterisk_spinner", "reflection_twin", "spool_roller", "cinder_note", "dagger_bat", "wax_golem", "kite_scribe", "quill_hawk", "pendulum_bob"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_file = a.substr(4)
		elif a.begins_with("kinds="):
			kinds = Array(a.substr(6).split(","))
	RenderingServer.set_default_clear_color(Color(0.16, 0.2, 0.28))
	var i := 0
	for k in kinds:
		var c := Creature.new()
		c.setup(String(k))
		var col := i % 6
		var row := i / 6
		c.position = Vector2(170.0 + col * 315.0, 170.0 + row * 300.0)
		c.scale = Vector2(2.6, 2.6)
		add_child(c)
		c.set_physics_process(false)
		c.dir = 1
		c._t = 0.7 + i * 0.37
		if i % 4 == 3:
			c.state = Creature.S.WINDUP   # some in their warning pose
		c.queue_redraw()
		i += 1
	_run.call_deferred()


func _run() -> void:
	for i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_file)
	print("SHEET DONE")
	get_tree().quit()
