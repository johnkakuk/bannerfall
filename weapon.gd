extends Resource

const Art = preload("res://weapon_art.gd")

@export var title: String
@export var art: Art
@export var jobs: PackedStringArray
@export var attack_bonus := 0
@export var defense_bonus := 0
# Index into the job's teaching items. An explicit lesson can override it.
@export var lesson_index := 0
@export var lessons: Dictionary = {}

func allows(job: String) -> bool:
	return job in jobs

func lesson(job: String, kit: Dictionary) -> String:
	if lessons.has(job):
		return lessons[job]
	return kit.values()[lesson_index]
