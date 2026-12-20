extends Node2D
## A still sheet of creatures for art review: each kind at rest and in its warning pose, enlarged.
## Usage: godot --path . res://Tests/CreatureSheet.tscn -- out=<file.png> kinds=a,b
var out_file := "shots/creatures.png"
var kinds: Array = ["stitch_spider", "thorn_crawler", "key_crab", "tick_beetle", "draft_crab", "footnote_mite"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_file = a.substr(4)
		elif a.begins_with("kinds="):
			kinds = Array(a.substr(6).split(","))
	RenderingServer.set_default_clear_color(Color(0.16, 0.2, 0.28))
	var x := 180.0
	for k in kinds:
		for pose in [0, 1]:
			var c := Creature.new()
			c.setup(String(k))
			c.position = Vector2(x, 300.0 + pose * 420.0)
			c.scale = Vector2(3.0, 3.0)
			add_child(c)
			c.set_physics_process(false)
			c.dir = 1
			c._t = 0.7
			if pose == 1:
				c.state = Creature.S.WINDUP
			c.queue_redraw()
		x += 310.0
	_run.call_deferred()


func _run() -> void:
	for i in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_file)
	print("SHEET DONE")
	get_tree().quit()
