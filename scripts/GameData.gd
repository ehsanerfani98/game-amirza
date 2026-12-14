extends Node

const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://save_data.json"
const EXTRA_WORDS_TARGET := 5
const EXTRA_WORDS_REWARD := 25
const HINT_RANDOM_COST := 25
const HINT_TARGET_COST := 40

var levels: Array = []
var current_level_index: int = 0
var unlocked_level_index: int = 0
var coins: int = 120
var extra_words_progress: int = 0
var sound_enabled: bool = true

const PERSIAN_DIGITS := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]


func _ready() -> void:
	load_levels()
	load_progress()


func load_levels() -> void:
	if not FileAccess.file_exists(LEVELS_PATH):
		push_error("Levels file missing: " + LEVELS_PATH)
		return
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("levels"):
		levels = parsed["levels"]


func get_level(idx: int) -> Dictionary:
	if levels.is_empty():
		return {}
	return levels[clampi(idx, 0, levels.size() - 1)]


func get_total_levels() -> int:
	return levels.size()


func add_coins(amount: int) -> void:
	coins = max(0, coins + amount)
	save_progress()


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	save_progress()
	return true


func add_extra_word() -> bool:
	extra_words_progress += 1
	var rewarded := false
	if extra_words_progress >= EXTRA_WORDS_TARGET:
		extra_words_progress = 0
		coins += EXTRA_WORDS_REWARD
		rewarded = true
	save_progress()
	return rewarded


func complete_level(idx: int, reward_coins: int) -> void:
	coins += reward_coins
	if idx + 1 > unlocked_level_index and idx + 1 < levels.size():
		unlocked_level_index = idx + 1
	save_progress()


func save_progress() -> void:
	var data := {
		"current_level_index": current_level_index,
		"unlocked_level_index": unlocked_level_index,
		"coins": coins,
		"extra_words_progress": extra_words_progress,
		"sound_enabled": sound_enabled,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		current_level_index = clampi(int(parsed.get("current_level_index", 0)), 0, max(0, levels.size() - 1))
		unlocked_level_index = clampi(int(parsed.get("unlocked_level_index", 0)), 0, max(0, levels.size() - 1))
		coins = int(parsed.get("coins", 120))
		extra_words_progress = int(parsed.get("extra_words_progress", 0))
		sound_enabled = bool(parsed.get("sound_enabled", true))


static func to_persian_num(value: int) -> String:
	var s := str(value)
	var out := ""
	for i in range(s.length()):
		var ch := s[i]
		if ch >= "0" and ch <= "9":
			out += PERSIAN_DIGITS[int(ch)]
		else:
			out += ch
	return out
