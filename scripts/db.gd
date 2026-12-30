extends Node
## Read-only game content, loaded from the JSON files in data/.
var tuning: Dictionary
var recipes: Dictionary
var ingredients: Dictionary
var furniture: Dictionary
var themes: Dictionary
var cats: Dictionary
var guests: Dictionary
var _tex := {}

func _init() -> void:
	tuning = _read("tuning")
	recipes = _read("recipes")
	ingredients = _read("ingredients")
	furniture = _read("furniture")
	themes = furniture["_themes"]
	furniture.erase("_themes")
	cats = _read("cats")
	guests = _read("guests")

func _read(file: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file))
	assert(parsed is Dictionary, "Could not read data/%s.json" % file)
	return parsed

func tex(sprite: String) -> Texture2D:
	if not _tex.has(sprite):
		_tex[sprite] = load("res://assets/art/%s.png" % sprite)
	return _tex[sprite]
