extends RefCounted
class_name RunState

const STARTING_MAX_HP := 70
const STARTING_GOLD := 60
const STARTING_ENERGY := 3

var player_max_hp := STARTING_MAX_HP
var player_hp := STARTING_MAX_HP
var player_block := 0
var gold := STARTING_GOLD
var max_energy := STARTING_ENERGY
var energy := STARTING_ENERGY
var floor_index := 0
var deck: Array = []
var relics: Array = []


func reset(starter_deck: Array) -> void:
	player_max_hp = STARTING_MAX_HP
	player_hp = player_max_hp
	player_block = 0
	gold = STARTING_GOLD
	max_energy = STARTING_ENERGY
	energy = max_energy
	floor_index = 0
	deck = starter_deck.duplicate()
	relics = []
