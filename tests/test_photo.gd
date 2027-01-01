extends TestCase
## The camera of the merchant: bought once, kept in the save, first person only while it is in the hand, the group around, and the photo on the disk.

const FOLDER: String = "user://test_photos"

var _arena: Arena
var _photo: PhotoCamera


func _open_arena() -> void:
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	_photo = PhotoCamera.new()
	_photo.player = _arena.player
	_photo.effects = _arena.effects
	_arena.add_child(_photo)
	await wait_ticks(20)


func _close_arena() -> void:
	_photo.close()
	_arena.queue_free()
	await wait_ticks(3)
	Session.reset()


func _back() -> Camera3D:
	var back: Camera3D = Camera3D.new()
	_arena.add_child(back)
	back.make_current()
	return back


func _everybody() -> void:
	# without a picture the frames run faster than the disk, so the limit is on the clock
	var limit: int = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < limit:
		if _photo._called.is_empty():
			return
		await tree.process_frame


func test_it_is_bought_once_and_stays() -> void:
	Session.reset()
	Session.add_gold(400)
	check(Session.buy(Market.CAMERA) and Session.gold == 250 and Session.has_camera, "bought")
	check(not Session.buy(Market.CAMERA) and Session.gold == 250, "not twice")
	Session.end_way_out()
	check(Session.has_camera and Session.tonics.is_empty(), "it is not a tonic")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(not Session.has_camera, "a new match begins without it")
	Session.from_data(data)
	check(Session.has_camera, "it is in the save")
	data.erase("camera")
	Session.from_data(data)
	check(not Session.has_camera, "an old save opens without it")
	Session.reset()


func test_every_pose_exists() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(PhotoPoses.OF.has(hero.id), "%s has poses" % hero.id)
		var friend: PhotoFriend = PhotoFriend.make(hero, 0)
		tree.root.add_child(friend)
		for pose: Array in PhotoPoses.OF.get(hero.id, []):
			check(friend._visual.has_clip(pose[0]), "%s knows %s" % [hero.id, pose[0]])
		friend.queue_free()
	await wait_ticks(2)


func test_when_it_can_be_used() -> void:
	await _open_arena()
	check(_photo.refusal() == &"PHOTO_NONE", "only who has it")
	_photo.open(_back())
	check(not _photo.is_on, "and it does not open")
	Session.has_camera = true
	check(_photo.refusal() == &"", "in peace, yes")
	var enemy: Enemy = _arena.spawn_enemy(_arena.player.global_position + Vector3(6.0, 0.0, 0.0))
	await wait_ticks(2)
	check(enemy.is_alive() and _photo.refusal() == &"PHOTO_DANGER", "not beside an enemy")
	await _close_arena()


func test_first_person_only_while_it_is_in_the_hand() -> void:
	await _open_arena()
	Session.has_camera = true
	var back: Camera3D = _back()
	var player: Player = _arena.player
	_photo.open(back)
	check(_photo.is_on and _photo._eye.current and not player.visual.visible, "the eye is his")
	Input.action_press(&"attack")
	Input.action_press(&"skill_2")
	await wait_ticks(10)
	Input.action_release(&"attack")
	Input.action_release(&"skill_2")
	check(player.state == Player.State.MOVE, "the buttons of the fight do not fight")
	_photo.turn_around()
	check(_photo.is_selfie and player.visual.visible and player.input.is_still, "turned around, he is in the photo")
	await wait_ticks(5)
	_photo.close()
	check(back.current and player.visual.visible and not player.input.is_still and not player.input.is_framing, "everything is as it was")
	player.visual.play(&"idle")
	check(not player.visual._is_posing, "and the body moves again")
	_photo.open(back)
	player.was_hit.emit(false)
	check(not _photo.is_on and back.current, "a blow puts it away")
	await _close_arena()


func test_the_group_comes_and_goes() -> void:
	await _open_arena()
	Session.has_camera = true
	_photo.open(_back())
	_photo.call_group()
	await _everybody()
	check(_photo.friends().size() == Session.CLASSES.size() - 1, "all the others came: %d" % _photo.friends().size())
	var height: float = _arena.player.global_position.y
	for friend: PhotoFriend in _photo.friends():
		check(friend.kind != _arena.player.hero, "not himself")
		check(absf(friend.global_position.y - height) < 1.0, "%s stands on the ground" % friend.kind.id)
	_photo.next_pose()
	_photo.turn_around()
	await _everybody()
	check(_photo.has_group() and _photo.is_selfie, "they come to the selfie too")
	_photo.close()
	check(not _photo.has_group(), "and they go away with the camera")
	await _close_arena()


func test_nobody_climbs_a_table() -> void:
	await _open_arena()
	var foot: Vector3 = _arena.player.global_position
	var table: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1.4, 1.2, 1.4)
	table.add_child(shape)
	_arena.add_child(table)
	var ahead: Vector3 = Vector3.FORWARD * PhotoCamera.GROUP_AT
	table.global_position = foot + ahead + Vector3.UP * 0.6
	await wait_ticks(3)
	var spot: Vector3 = _photo._stand_near(foot, ahead, Vector3.ZERO)
	check(spot == Vector3.INF or absf(spot.y - foot.y) < 0.5, "he does not stand on it")
	await _close_arena()


func test_the_photo_goes_to_the_disk() -> void:
	await _open_arena()
	_photo.folder = ProjectSettings.globalize_path(FOLDER)
	var picture: Image = Image.create(64, 36, false, Image.FORMAT_RGB8)
	picture.fill(Color.RED)
	_photo._keep(picture)
	var first: String = _photo.last_file
	_photo._keep(picture)
	_photo.finish_saving()
	check(first != _photo.last_file, "two in the same second are two files")
	for file: String in [first, _photo.last_file]:
		var kept: Image = Image.load_from_file(file)
		check(kept != null and kept.get_size() == Vector2i(64, 36), "a real picture")
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))
	await _close_arena()


func test_no_body_stays_in_the_memory() -> void:
	await _open_arena()
	Session.has_camera = true
	_photo.open(_back())
	_photo.call_group()
	# sent away while they are still coming, and then the whole way
	_photo._send_away()
	_photo.call_group()
	await _everybody()
	check(_photo._asked.is_empty() and _photo.friends().size() == Session.CLASSES.size() - 1, "every body was taken")
	_photo.call_group()
	await _close_arena()
	for hero: HeroClass in Session.CLASSES:
		check(ResourceLoader.load_threaded_get_status(hero.model_path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "nobody waits for %s" % hero.id)


## With the pieces of two sets, each friend comes in files of his own, and they are all here before he is.
func test_the_group_waits_for_the_pieces() -> void:
	await _open_arena()
	Session.has_camera = true
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(1 if slot == ItemData.Slot.ARMOR else 0, slot), Rarity.RARE, 1)
	_photo.open(_back())
	_photo.call_group()
	for one: Array in _photo._called:
		var hero: HeroClass = one[0]
		if BodyKits.has(hero.id):
			for path: String in [BodyKits.body_of(hero.id, Rarity.RARE), BodyKits.pieces_of(hero.id, Rarity.RARE), BodyKits.pieces_of(hero.id, Rarity.COMMON)]:
				check(path in one[3] and (path in _photo._asked or _photo._bodies.has(path)), "%s is asked before %s comes" % [path, hero.id])
	await _everybody()
	check(_photo.friends().size() == Session.CLASSES.size() - 1, "everybody came")
	for friend: PhotoFriend in _photo.friends():
		for path: String in Session.sheet(friend.kind).body_files():
			check(_photo._bodies.has(path), "%s was ready" % path)
	await _close_arena()
	Session.reset()
