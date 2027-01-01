class_name HudArt
extends RefCounted
## The pictures of the interface that change with the class. The names of the files are the ones of data/classes and of the text keys.

const FOLDER: String = "res://assets/ui/crownfall_b/"


static func portrait(hero: HeroClass) -> Texture2D:
	return _picture("retratos/%s" % hero.id)


## The drawing of an ability for the bar. Without one, the icon of the class file.
static func skill(hero: HeroClass, index: int) -> Texture2D:
	var word: String = String(hero.key_of(index)).trim_prefix("SKILL_").to_lower()
	var picture: Texture2D = _picture("habilidades/%s/%s" % [hero.id, word])
	return picture if picture != null else hero.icon_of(index)


## In the order of Player.Flask.
static func flask(index: int) -> Texture2D:
	return _picture("icones/%s" % ["pocao", "frasco_recarga", "frasco_forca"][index])


static func _picture(path: String) -> Texture2D:
	var whole: String = FOLDER + path + ".png"
	return load(whole) as Texture2D if ResourceLoader.exists(whole) else null
