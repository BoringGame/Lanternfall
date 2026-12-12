class_name Content
extends RefCounted
## Loads and caches the game's data resources so gameplay scripts can ask for
## content by id instead of carrying their own tables.

const ENEMY_DIR := "res://data/enemies/"
const DIALOGUE_DIR := "res://data/dialogue/"
const AREA_DIR := "res://data/areas/"
const PLAYER_DIR := "res://data/players/"

static var _enemies: Dictionary = {}
static var _dialogues: Dictionary = {}
static var _areas: Dictionary = {}
static var _players: Dictionary = {}


static func enemy(id: String) -> EnemyData:
	if not _enemies.has(id):
		_enemies[id] = load(ENEMY_DIR + id + ".tres") as EnemyData
	return _enemies[id]


static func dialogue(id: String) -> DialogueData:
	if not _dialogues.has(id):
		_dialogues[id] = load(DIALOGUE_DIR + id + ".tres") as DialogueData
	return _dialogues[id]


static func area(id: String) -> AreaData:
	if not _areas.has(id):
		_areas[id] = load(AREA_DIR + id + ".tres") as AreaData
	return _areas[id]


static func player(id: String) -> PlayerData:
	if not _players.has(id):
		_players[id] = load(PLAYER_DIR + id + ".tres") as PlayerData
	return _players[id]
