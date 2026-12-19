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
	if _busy:
		return false   # never two saves interleaved
	_busy = true
	last_error = ""
	var data := _extra.duplicate(true)
	for section in providers:
		var fields: Dictionary = data.get(section, {})
		fields.merge(providers[section]["save"].call(), true)
		data[section] = fields
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	data["summary"] = "%s  ·  %s" % [Clock.date_text(), Clock.clock_text()]
	last_error = _commit(path(slot), data)
	_busy = false
	if not last_error.is_empty():
		return false
	saved.emit(slot)
	return true


func _commit(p: String, data: Dictionary) -> String:
	var tmp := p + ".tmp"
	var backup := p + ".bak"
	var previous = _read(p)
	if _future(previous) or _future(_read(backup)):
		return "This slot belongs to a newer version of INAKA."
	var encoded := JSON.stringify(data)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Can't write save (%s)." % error_string(FileAccess.get_open_error())
	f.store_string(encoded)
	f.close()
	if FileAccess.get_file_as_string(tmp) != encoded or _read(tmp) == null:
		return "Couldn't verify the new save."

	# Keep the last good backup when recovering from a damaged primary.
	if FileAccess.file_exists(p):
		var target := backup + ".next"
		if previous == null:
			target = p + ".damaged." + str(Time.get_unix_time_from_system())
			if FileAccess.file_exists(target):
				return "Couldn't reserve a recovery file."
		if DirAccess.dir_exists_absolute(target):
			return "Backup path is blocked."
		var original := FileAccess.get_file_as_bytes(p)
		if original.is_empty() and FileAccess.get_open_error() != OK:
			return "Couldn't read the previous save."
		if DirAccess.copy_absolute(p, target) != OK or FileAccess.get_file_as_bytes(target) != original:
			return "Couldn't verify the backup."
		if previous != null and DirAccess.rename_absolute(target, backup) != OK:
			return "Couldn't rotate the backup."
	var err := DirAccess.rename_absolute(tmp, p)
	return "" if err == OK else "Couldn't replace save (%s)." % error_string(err)


## Reads a slot without applying it (for the load menu). {} when missing or unreadable.
func peek(slot: int) -> Dictionary:
	var d = _read(path(slot))
	if d == null:
		d = _read(path(slot) + ".bak")
	return d if d is Dictionary else {}


func needs_recovery(slot: int) -> bool:
	return _read(path(slot)) == null and _read(path(slot) + ".bak") != null


## Loads and applies a slot. Returns "ok", "recovered" (main file damaged, backup used) or "" on failure.
func load_slot(slot: int, allow_backup := true) -> String:
	var status := "ok"
	var d = _read(path(slot))
	if d == null and allow_backup:
		d = _read(path(slot) + ".bak")
		status = "recovered"
	if not d is Dictionary:
		last_error = "This save can't be read, and neither can its backup. Nothing was changed or deleted."
		load_failed.emit(slot, last_error)
		return ""
	if _future(d):
		last_error = "This save needs a newer version of INAKA."
		load_failed.emit(slot, last_error)
		return ""
	last_error = ""
	d = migrate(d)
	_extra = {}
	for k in d:
		if providers.has(k):
			var fields: Dictionary = d[k].duplicate(true)
			providers[k]["load"].call(d[k])
			for key in providers[k]["save"].call():
				fields.erase(key)
			if not fields.is_empty():
				_extra[k] = fields
		elif not k in ["version", "saved_at", "summary"]:
			_extra[k] = d[k]
	return status


func _read(p: String):
	if not FileAccess.file_exists(p):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(p)) != OK:
		return null
	var d = json.data
	if not d is Dictionary or not _number(d.get("version", 1)):
		return null
	if d.get("version", 1) < 1 or floor(d.get("version", 1)) != d.get("version", 1):
		return null
	if _future(d):
		return d
	if not d.get("clock") is Dictionary or not d.get("story") is Dictionary:
		return null
	for section in providers:
		if d.has(section) and not d[section] is Dictionary:
			return null
	for key in ["total_minutes", "seed", "hour_seconds"]:
		if not _number(d.clock.get(key)):
			return null
	for key in ["flags", "hearts", "seen", "appearance"]:
		if not d.story.get(key, {}) is Dictionary:
			return null
	if not d.story.get("look", "") is String:
		return null
	return d


func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


func _future(data: Variant) -> bool:
	return data is Dictionary and data.get("version", 1) > VERSION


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
