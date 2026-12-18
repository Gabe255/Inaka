extends Node
## Save slots: local JSON, versioned, written atomically (temp file, then swap) with a .bak of the previous save.
## Slot 0 is the autosave; 1-3 are manual. A damaged save is never deleted: load() falls back to the backup and
## reports it, so the UI can tell the player. Systems contribute their own section through the providers list,
## so new features add data without touching the others (unknown sections are kept as-is on re-save).

signal saved(slot: int)
signal load_failed(slot: int, reason: String)

const VERSION := 1
const DIR := "user://saves/"
var providers := {}      # section name -> {"save": Callable() -> Dictionary, "load": Callable(Dictionary)}
var _extra := {}         # sections from a newer build or an unloaded system: preserved on save
var last_error := ""
var _busy := false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	register("clock", Clock.to_dict, Clock.from_dict)
	register("story", _story_save, _story_load)


func register(section: String, save_fn: Callable, load_fn: Callable) -> void:
	providers[section] = {"save": save_fn, "load": load_fn}


func path(slot: int) -> String:
	return DIR + ("auto" if slot == 0 else "slot%d" % slot) + ".json"


func exists(slot: int) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")


## Writes every registered section. Returns false (and sets last_error) if the write failed; the old save stays intact.
func save(slot: int) -> bool:
	if not Game.moving_day_return.is_empty():return false
	if _busy:
		return false   # never two saves interleaved
	_busy = true
	var data := _extra.duplicate(true)
	for s in providers:
		data[s] = providers[s]["save"].call()
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	data["summary"] = "%s  ·  %s" % [Clock.date_text(), Clock.clock_text()]
	return _commit(slot, data)


## Change only wardrobe fields. Title Studio has no loaded clock or district.
func apply_appearance(appearance: Dictionary) -> bool:
	if _busy: return false
	if exists(0):
		var data := peek(0)
		if not data.get("story") is Dictionary or not data.story.get("flags", {}) is Dictionary:
			last_error = "Couldn’t read your saved game. Kept your previous look."
			return false
		data.story.appearance = appearance
		if not data.story.has("flags"): data.story.flags = {}
		data.story.flags.studio_selected = true
		_busy = true
		if not _commit(0, data): return false
	Game.appearance = appearance
	Game.flags.studio_selected = true
	return true


func _commit(slot: int, data: Dictionary) -> bool:
	var p := path(slot)
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "Couldn't write the save (%s)." % error_string(FileAccess.get_open_error())
		_busy = false
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	# check the temp file reads back before replacing anything
	var check = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	if not check is Dictionary:
		last_error = "The save didn't verify; your previous save is untouched."
		DirAccess.remove_absolute(tmp)
		_busy = false
		return false
	# Keep a verified prior save, and check every filesystem operation.
	if FileAccess.file_exists(p):
		if _read(p) is Dictionary:
			var backup_tmp := p + ".bak.next"
			var copy_error := DirAccess.copy_absolute(p, backup_tmp)
			if copy_error != OK or not _read(backup_tmp) is Dictionary:
				last_error = "Couldn't verify a backup; original save preserved."
				_busy = false
				return false
			var backup_error := DirAccess.rename_absolute(backup_tmp, p + ".bak")
			if backup_error != OK:
				last_error = "Couldn't rotate backup; original save preserved."
				_busy = false
				return false
		else:
			# Do not overwrite a damaged save; keep it for recovery.
			var recovery := p + ".damaged." + str(Time.get_ticks_usec())
			var recovery_error := DirAccess.copy_absolute(p, recovery)
			if recovery_error != OK:
				last_error = "Couldn't preserve damaged save."
				_busy = false
				return false
	var replace_error := DirAccess.rename_absolute(tmp, p)
	if replace_error != OK:
		last_error = "Couldn't replace save (%s)." % error_string(replace_error)
		_busy = false
		return false
	last_error = ""
	_busy = false
	saved.emit(slot)
	return true


## Reads a slot without applying it (for the load menu). {} when missing or unreadable.
func peek(slot: int) -> Dictionary:
	var d = _read(path(slot))
	if d == null:
		d = _read(path(slot) + ".bak")
	return d if d is Dictionary else {}


## Loads and applies a slot. Returns "ok", "recovered" (main file damaged, backup used) or "" on failure.
func load_slot(slot: int) -> String:
	var status := "ok"
	var d = _read(path(slot))
	if d == null:
		d = _read(path(slot) + ".bak")
		status = "recovered"
	if not d is Dictionary:
		last_error = "This save can't be read, and neither can its backup. Nothing was changed or deleted."
		load_failed.emit(slot, last_error)
		return ""
	d = migrate(d)
	_extra = {}
	for k in d:
		if providers.has(k):
			providers[k]["load"].call(d[k])
		elif not k in ["version", "saved_at", "summary"]:
			_extra[k] = d[k]
	return status


func _read(p: String):
	if not FileAccess.file_exists(p):
		return null
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else null


## Upgrades older save versions in place; unrelated fields are left alone.
func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	# (version 1 is the first schema; future migrations go here: if v < 2: ...; v = 2)
	d["version"] = maxi(v, VERSION)
	return d


func _story_save() -> Dictionary:
	return {"flags": Game.flags, "hearts": Game.hearts, "seen": Game.seen, "look": Game.look, "appearance": Game.appearance}


func _story_load(d: Dictionary) -> void:
	Game.flags = d.get("flags", {})
	Game.hearts = d.get("hearts", {})
	Game.seen = d.get("seen", {})
	Game.look = d.get("look", Game.look)
	var ap = d.get("appearance", {})
	Game.appearance = CharacterAppearance.from_dict(ap).to_dict() if ap is Dictionary and not ap.is_empty() else {}
