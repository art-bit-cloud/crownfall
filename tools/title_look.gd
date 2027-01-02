extends Node
## Pictures of the scene of the title alone, one after the other.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- title_look <tag> [hero=ninja,algoz] [kings=3] [near] [skin=warrior_silver]
## More than one hero: each picture takes the name of his.

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var heroes: PackedStringArray = ["warrior"]
	var skins: PackedStringArray = []
	var kings: PackedStringArray = ["3"]
	for word: String in words:
		if word.begins_with("hero="):
			heroes = word.get_slice("=", 1).split(",")
		if word.begins_with("kings="):
			kings = word.get_slice("=", 1).split(",")
		if word.begins_with("skin="):
			skins = word.get_slice("=", 1).split(",")
	var view: TitleView = TitleView.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(view)
	view.set_process(false)
	Session.reset()
	await get_tree().create_timer(1.5).timeout
	for hero: String in heroes:
		for skin: String in (skins if not skins.is_empty() else PackedStringArray([""])):
			for count: String in kings:
				Session.choose(Session.find_class(hero))
				if skin != "":
					Session.wear_skin(ItemData.Slot.ARMOR, GearSkin.find(StringName(skin)))
				view.world.show_hero()
				view.world.set_kings(int(count))
				view.world.come_near(words.has("near"), 0.05)
				await get_tree().create_timer(1.2).timeout
				await RenderingServer.frame_post_draw
				var file: String = words[1] + ("_" + hero if heroes.size() > 1 else "") + ("_" + skin if skins.size() > 1 else "") + ("_" + count if kings.size() > 1 else "")
				get_viewport().get_texture().get_image().save_png("res://build/captures/title_%s.png" % file)
				print("TL ", file)
	get_tree().quit()
