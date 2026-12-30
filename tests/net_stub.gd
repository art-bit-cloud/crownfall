extends Node
## Takes the place of the net for HuntHost: the tests say what arrives and read what leaves.

signal guest_moved(number: int, moment: PackedFloat32Array)
signal guest_changed(number: int)
signal guest_left(number: int)
signal guest_acted(number: int, deed: PackedFloat32Array)
signal blow_claimed(number: int, blow: PackedFloat32Array)

var guests: Dictionary = {}
## What each one was told since the last look.
var told: Dictionary[int, Array] = {}
var moved: Dictionary[int, Array] = {}


func add(number: int, nick: String, sheet: HeroSheet) -> void:
	var guest: Net.Guest = Net.Guest.new()
	guest.nick = nick
	guest.sheet = sheet.to_data()
	guests[number] = guest


func tell_foes(number: int, news: Array) -> void:
	told.get_or_add(number, []).append_array(news)


func move_foes(number: int, time: float, places: PackedFloat32Array) -> void:
	moved[number] = [time, places]
