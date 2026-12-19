extends Node
## Cinematic sequencer for story scenes. Plays a list of steps on the live world:
## camera pans and zoom, establishing captions, phone close-ups with the familiar chime,
## music cues and silence, light and weather changes, gestures, walking, pauses, dialogue,
## photos, a memory montage, then hands control back exactly where the player stood.
## Skipping (B / Esc / Skip button) still applies every step that changes the save.

const THEMES := "res://assets/music/themes/"
const NOTIFY := "res://assets/sfx/notify.wav"

var w: Node
var id := ""
var steps: Array = []
var at := 0
var done_cb = null
var running := false
var waiting_input := false
var spawned: Array = []
var cam_offset := Vector2.ZERO
var cam_zoom := Vector2.ONE
var clock_was := false
var amb_db := 0.0
var layer: CanvasLayer
var root: Control
var fade: ColorRect
var phone_panel: Control
var rain_fx: CPUParticles2D
var music: AudioStreamPlayer
var chime: AudioStreamPlayer
var tw: Tween
var music_tw: Tween
var light_tw: Tween
var timer: SceneTreeTimer
var go_after: Array = []
var light_changed := false

func play(world: Node, beat: String, seq: Array, done = null) -> void:
	w = world
	id = beat
	steps = seq
	at = 0
	done_cb = done
	running = true
	w.cinema_id = "story:" + beat
	clock_was = Clock.paused
	Clock.paused = true
	var p = w.player
	p.cancel_route()
	p.velocity = Vector2.ZERO
	p.busy = true
	if p.sitting: p.sit(false)
	p.spr.play("idle")
	w.prompt.hide()
	w.touch_btn.hide()
	cam_offset = w.cam.offset
	cam_zoom = w.cam.zoom
	if w.ambience: amb_db = w.ambience.volume_db
	_build_overlay()
	_next()

func _build_overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	root = Control.new()
	root.size = Vector2(1344, 756)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	for y in [-50, 756]:
		var bar := ColorRect.new()
		bar.color = Color("#141119")
		bar.size = Vector2(1344, 50)
		bar.position = Vector2(0, y)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.name = "Bar"
		root.add_child(bar)
		var t := create_tween()
		t.tween_property(bar, "position:y", 0.0 if y < 0 else 706.0, 0.5 if not _calm() else 0.01).set_trans(Tween.TRANS_SINE)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(1344, 756)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "Skip · B / Esc"
	skip.position = Vector2(1170, 8)
	skip.custom_minimum_size = Vector2(160, 34)
	skip.focus_mode = Control.FOCUS_NONE
	skip.modulate.a = 0.75
	skip.pressed.connect(skip_all)
	root.add_child(skip)
	music = AudioStreamPlayer.new()
	add_child(music)
	chime = AudioStreamPlayer.new()
	if ResourceLoader.exists(NOTIFY): chime.stream = load(NOTIFY)
	add_child(chime)
	# Dialogue keeps drawing above the letterbox.
	if w.hud is CanvasLayer and (w.hud as CanvasLayer).layer <= layer.layer:
		layer.layer = (w.hud as CanvasLayer).layer - 1 if (w.hud as CanvasLayer).layer > 1 else 1

func _calm() -> bool:
	return bool(Settings.get_v("reduced_motion", false))

func _vol(scale: float) -> float:
	var master := float(Settings.get_v("vol_master", 1.0))
	return linear_to_db(maxf(0.0001, master * float(Settings.get_v("vol_music", 0.8)) * scale))

# ------------------------------------------------------------------------------------------ sequencing
func _next() -> void:
	if not running: return
	waiting_input = false
	if at >= steps.size():
		_end()
		return
	var s: Dictionary = steps[at]
	at += 1
	_run(s, false)

func _after(sec: float) -> void:
	var t := get_tree().create_timer(sec)
	timer = t
	t.timeout.connect(func():
		if timer == t: _next())

## Runs one step. With `instant` (skipping) only the parts that change the save or the
## world are applied, and nothing waits.
func _run(s: Dictionary, instant: bool) -> void:
	var kind: String = s.keys()[0] if s.size() == 1 else str(s.get("do", s.keys()[0]))
	var v = s[kind]
	var t := float(s.get("t", 1.0))
	if _calm() and kind in ["pan", "zoom", "focus"]: t = 0.01
	match kind:
		"say":
			if instant: return
			w.say(v, _next)
		"wait":
			if instant: return
			_after(float(v))
		"caption":
			if instant: return
			_caption(str(v), t if s.has("t") else 2.4)
		"pan":
			if instant: return
			_tween_cam(cam_offset + _vec(v), t)
		"focus":
			if instant: return
			var a = _actor(str(v))
			var target := cam_offset + Vector2(0, -30)
			if a: target = cam_offset + (a.global_position - w.player.global_position) * 0.5 + Vector2(0, -30)
			_tween_cam(target, t)
		"zoom":
			if instant: return
			tw = create_tween()
			tw.tween_property(w.cam, "zoom", cam_zoom * float(v), t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_after(t)
		"music":
			if not instant: _music(str(v), t if s.has("t") else 1.5)
			if not instant: _next()
		"sfx":
			if not instant and str(v) == "notify" and chime.stream:
				chime.volume_db = _vol(0.9)
				chime.play()
			if not instant: _next()
		"phone":
			_log_message(v)
			if instant: return
			_phone(v)
		"message":
			_log_message(v)
			if not instant: _next()
		"react":
			if not instant: _emote(str(v.get("who", "player")), str(v.get("icon", "…")))
			if not instant: _next()
		"face":
			var a = _actor(str(v.get("who", "player")))
			if a: a.spr.face(str(v.get("dir", "down")))
			if not instant: _next()
		"anim":
			var a = _actor(str(v.get("who", "player")))
			if a and not instant: a.spr.play(str(v.get("anim", "idle")))
			if not instant: _next()
		"spawn":
			var a = _actor(str(v.id))
			if a == null:
				var pos: Vector2 = w.player.global_position + _vec(v.near) if v.has("near") else _vec(v.get("at", [0, 0]))
				a = w._npc(str(v.id), pos, str(v.get("face", "down")))
				a.collision_layer = 2
				a.collision_mask = 1
				a.busy = true
				spawned.append(a)
			if not instant: _next()
		"walk":
			var a = _actor(str(v.get("who", "player")))
			if a == null or instant:
				if a and instant: a.global_position = _vec(v.to)
				if not instant: _next()
				return
			a.busy = false
			a.target = _vec(v.to)
			_await_arrival(a, _vec(v.to), float(s.get("t", 4.0)))
		"light":
			if instant: return
			light_changed = true
			if light_tw and light_tw.is_valid(): light_tw.kill()
			light_tw = create_tween()
			light_tw.tween_property(w.tint, "color", Color(str(v)), t)
			_next()
		"weather":
			if instant: return
			_weather(str(v))
			_next()
		"fade":
			if instant: return
			tw = create_tween()
			tw.tween_property(fade, "color:a", float(v), t)
			_after(t)
		"fireworks":
			if instant: return
			_fireworks(int(v))
			_after(float(s.get("t", 3.0)))
		"photo":
			if instant:
				_record_photo(str(v), "")
				return
			_photo(str(v))
		"montage":
			if instant: return
			_montage(str(v))
		"flag":
			for k in (v as Dictionary): Game.flags[k] = v[k]
			if not instant: _next()
		"memory":
			var list: Array = Game.flags.get("hidden_memories", [])
			if str(v) not in list: list.append(str(v))
			Game.flags["hidden_memories"] = list
			if not instant:
				w.toast_msg("A new memory · Memory Lane")
				_next()
		"letter":
			var letters: Array = Game.flags.get("letters", [])
			if str(v.id) not in letters.map(func(e): return e.id):
				letters.append({"id": str(v.id), "from": str(v.from), "text": str(v.text), "day": Clock.day_index()})
			Game.flags["letters"] = letters
			if instant: return
			_letter(v)
		"go":
			go_after = v
			if not instant: _next()
		_:
			if not instant: _next()

func _vec(v) -> Vector2:
	if v is Vector2: return v
	if v is Array and v.size() >= 2: return Vector2(float(v[0]), float(v[1]))
	return Vector2.ZERO

func _actor(who: String):
	if who == "player": return w.player
	for n in w.npcs:
		if is_instance_valid(n) and n.name == who: return n
	return null

func _tween_cam(to: Vector2, t: float) -> void:
	tw = create_tween()
	tw.tween_property(w.cam, "offset", to, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_after(t)

func _await_arrival(a, to: Vector2, limit: float) -> void:
	var left := limit
	while running and left > 0 and is_instance_valid(a) and a.global_position.distance_to(to) > 10 and a.target != null:
		await get_tree().process_frame
		left -= get_process_delta_time()
	if is_instance_valid(a):
		a.target = null
		if a != w.player: a.busy = true
	if running: _next()

# ------------------------------------------------------------------------------------------ pieces
func _caption(text: String, hold: float) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1344, 60)
	l.position = Vector2(0, 330)
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color("#fff6e4"))
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0
	root.add_child(l)
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.6)
	t.tween_interval(hold)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)
	_after(hold + 1.2)

func _music(cue: String, t: float) -> void:
	if music_tw and music_tw.is_valid(): music_tw.kill()
	music_tw = create_tween().set_parallel(true)
	if cue == "silence" or cue == "fade":
		var dur := 0.6 if cue == "silence" else t
		if w.ambience: music_tw.tween_property(w.ambience, "volume_db", -60.0, dur)
		if music.playing: music_tw.tween_property(music, "volume_db", -60.0, dur)
		if w.rain_audio and cue == "silence": music_tw.tween_property(w.rain_audio, "volume_db", -40.0, dur)
	elif cue == "resume":
		if w.ambience: music_tw.tween_property(w.ambience, "volume_db", amb_db, t)
		if music.playing: music_tw.tween_property(music, "volume_db", -60.0, t)
	else:
		var path := THEMES + cue + ".ogg"
		if not ResourceLoader.exists(path): return
		var stream: AudioStream = load(path)
		if stream is AudioStreamOggVorbis: (stream as AudioStreamOggVorbis).loop = true
		music.stream = stream
		music.volume_db = -40.0
		music.play()
		if w.ambience: music_tw.tween_property(w.ambience, "volume_db", -60.0, t)
		music_tw.tween_property(music, "volume_db", _vol(0.5), t)

func _log_message(v) -> void:
	var history: Array = Game.flags.get("story_messages", [])
	var key := "%s|%s" % [id, str(v.text)]
	for e in history:
		if e.get("key", "") == key: return
	history.append({"key": key, "from": str(v.from), "text": str(v.text), "day": Clock.day_index(),
		"time": Clock.clock_text(), "thread": str(v.get("thread", v.from))})
	Game.flags["story_messages"] = history

func _phone(v) -> void:
	w.player.spr.play("phone")
	phone_panel = Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#1d1b24")
	box.border_color = Color("#e9e2d2")
	box.set_border_width_all(5)
	box.set_corner_radius_all(28)
	phone_panel.add_theme_stylebox_override("panel", box)
	phone_panel.size = Vector2(380, 520)
	phone_panel.position = Vector2(482, 760)
	phone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(phone_panel)
	var head := Label.new()
	head.text = str(v.get("thread", v.from))
	head.position = Vector2(24, 26)
	head.size = Vector2(332, 30)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 20)
	phone_panel.add_child(head)
	var clock := Label.new()
	clock.text = Clock.clock_text()
	clock.position = Vector2(24, 54)
	clock.size = Vector2(332, 20)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock.add_theme_font_size_override("font_size", 13)
	clock.modulate.a = 0.6
	phone_panel.add_child(clock)
	var bubble := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("#f2ead8")
	bs.set_corner_radius_all(14)
	bs.content_margin_left = 14; bs.content_margin_right = 14; bs.content_margin_top = 10; bs.content_margin_bottom = 10
	bubble.add_theme_stylebox_override("panel", bs)
	bubble.position = Vector2(22, 100)
	bubble.custom_minimum_size = Vector2(300, 0)
	bubble.size = Vector2(300, 0)
	phone_panel.add_child(bubble)
	var text := Label.new()
	text.text = ("%s\n" % str(v.from) if v.has("thread") else "") + str(v.text)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(272, 0)
	text.add_theme_color_override("font_color", Color("#2a2530"))
	text.add_theme_font_size_override("font_size", 17)
	bubble.add_child(text)
	var hint := Label.new()
	hint.text = "%s  Continue" % w._key("interact")
	hint.position = Vector2(24, 470)
	hint.size = Vector2(332, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate.a = 0
	phone_panel.add_child(hint)
	var t := create_tween()
	t.tween_property(phone_panel, "position:y", 150.0, 0.45 if not _calm() else 0.01).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Reading time before the player can move on: the moment is allowed to land.
	t.tween_interval(clampf(str(v.text).length() * 0.035, 1.0, 3.0))
	t.tween_property(hint, "modulate:a", 0.8, 0.4)
	t.tween_callback(func(): waiting_input = true)

func _close_phone() -> void:
	waiting_input = false
	if not is_instance_valid(phone_panel): _next(); return
	var p := phone_panel
	phone_panel = null
	var t := create_tween()
	t.tween_property(p, "position:y", 760.0, 0.3 if not _calm() else 0.01)
	t.tween_callback(p.queue_free)
	t.tween_callback(_next)

func _emote(who: String, icon: String) -> void:
	var a = _actor(who)
	if a == null: return
	var l := Label.new()
	l.text = icon
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.12))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(-8, -128)
	l.z_index = 50
	a.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", -138.0, 0.3)
	t.tween_interval(1.4)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(l.queue_free)

func _weather(kind: String) -> void:
	if kind == "rain":
		if rain_fx == null:
			rain_fx = CPUParticles2D.new()
			rain_fx.amount = 260
			rain_fx.lifetime = 0.9
			rain_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			rain_fx.emission_rect_extents = Vector2(760, 10)
			rain_fx.position = Vector2(672, -20)
			rain_fx.direction = Vector2(-0.15, 1)
			rain_fx.spread = 2
			rain_fx.gravity = Vector2(0, 900)
			rain_fx.initial_velocity_min = 650
			rain_fx.initial_velocity_max = 800
			rain_fx.scale_amount_min = 1.0
			rain_fx.scale_amount_max = 2.0
			rain_fx.color = Color(0.78, 0.84, 1.0, 0.45)
			root.add_child(rain_fx)
			root.move_child(rain_fx, 0)
		rain_fx.emitting = true
		if w.rain_audio:
			if not w.rain_audio.playing: w.rain_audio.play()
			create_tween().tween_property(w.rain_audio, "volume_db", _vol(0.5), 2.0)
	elif rain_fx:
		rain_fx.emitting = false

func _fireworks(count: int) -> void:
	var palette := [Color("#ffd27a"), Color("#ff8fa3"), Color("#9fd6ff"), Color("#c9a7ff"), Color("#fff3c4")]
	for k in count:
		var burst := CPUParticles2D.new()
		burst.one_shot = true
		burst.explosiveness = 1.0
		burst.amount = 90
		burst.lifetime = 1.6
		burst.spread = 180
		burst.gravity = Vector2(0, 60)
		burst.initial_velocity_min = 90
		burst.initial_velocity_max = 170
		burst.damping_min = 40
		burst.damping_max = 70
		burst.scale_amount_min = 2.0
		burst.scale_amount_max = 3.0
		burst.color = palette[k % palette.size()]
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.set_color(1, Color(1, 1, 1, 0))
		burst.color_ramp = ramp
		burst.position = Vector2(260 + (k * 397) % 820, 120 + (k * 61) % 160)
		burst.emitting = false
		root.add_child(burst)
		root.move_child(burst, 0)
		var t := create_tween()
		t.tween_interval(k * 0.55)
		t.tween_callback(func(): burst.emitting = true)
		t.tween_property(fade, "color", Color(burst.color.r, burst.color.g, burst.color.b, 0.12), 0.08)
		t.tween_property(fade, "color", Color(0, 0, 0, 0), 0.5)
		t.tween_interval(2.0)
		t.tween_callback(burst.queue_free)

func _record_photo(caption: String, path: String) -> void:
	var album: Array = Game.flags.get("photo_memories", [])
	for e in album:
		if e.get("story", "") == id: return
	album.append({"area": w.area, "day": Clock.day_index(), "season": Clock.season(), "time": Clock.clock_text(),
		"weather": Clock.weather_now(), "file": path, "caption": caption, "story": id})
	Game.flags["photo_memories"] = album

func _photo(caption: String) -> void:
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.size = Vector2(1344, 756)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := ""
	if DisplayServer.get_name() != "headless":
		layer.visible = false
		w.hud.visible = false
		await RenderingServer.frame_post_draw
		var img := w.get_viewport().get_texture().get_image()
		layer.visible = true
		w.hud.visible = true
		if img and not img.is_empty() and DirAccess.make_dir_recursive_absolute("user://photos/") == OK:
			var p := "user://photos/story_%s.png" % id
			if img.save_png(p) == OK: path = p
	_record_photo(caption, path)
	root.add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.85, 0.06)
	t.tween_property(flash, "color:a", 0.0, 0.5)
	t.tween_callback(flash.queue_free)
	w.toast_msg("Photo saved · " + caption)
	_after(1.2)

## Plays the player's own photos and memories back, newest last.
func _montage(title: String) -> void:
	var album: Array = Game.flags.get("photo_memories", [])
	var frames: Array = []
	for e in album:
		var path: String = str(e.get("file", ""))
		if path.begins_with("user://photos/") and path == path.simplify_path() and FileAccess.file_exists(path):
			frames.append(e)
	frames = frames.slice(maxi(0, frames.size() - 6))
	var titles: Array = []
	for m in Game.flags.get("hidden_memories", []): titles.append(str(m).replace("_", " ").capitalize())
	var back := ColorRect.new()
	back.color = Color(0.06, 0.05, 0.08, 0.0)
	back.size = Vector2(1344, 756)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)
	var head := Label.new()
	head.text = title
	head.size = Vector2(1344, 40)
	head.position = Vector2(0, 70)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 24)
	back.add_child(head)
	var t := create_tween()
	t.tween_property(back, "color:a", 0.92, 0.8)
	var slot := 0
	for e in frames:
		var img := Image.load_from_file(ProjectSettings.globalize_path(str(e.file)))
		if img == null or img.is_empty(): continue
		var pic := TextureRect.new()
		pic.texture = ImageTexture.create_from_image(img)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size = Vector2(640, 360)
		pic.position = Vector2(352, 150)
		pic.modulate.a = 0
		back.add_child(pic)
		var cap := Label.new()
		cap.text = "%s · Day %d" % [str(e.get("caption", "")) if str(e.get("caption", "")) != "" else str(e.area).capitalize(), int(e.day) + 1]
		cap.size = Vector2(640, 30)
		cap.position = Vector2(0, 370)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pic.add_child(cap)
		t.tween_property(pic, "modulate:a", 1.0, 0.7)
		t.tween_interval(1.8)
		t.tween_property(pic, "modulate:a", 0.0, 0.7)
		slot += 1
	if slot == 0:
		var list := Label.new()
		list.text = "\n".join(titles.slice(maxi(0, titles.size() - 8))) if not titles.is_empty() else "Rain on the platform.\nA key that sticks halfway.\nTwo rings of a bike bell."
		list.size = Vector2(1344, 400)
		list.position = Vector2(0, 170)
		list.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_theme_font_size_override("font_size", 20)
		list.modulate.a = 0
		back.add_child(list)
		t.tween_property(list, "modulate:a", 1.0, 1.0)
		t.tween_interval(4.0)
		t.tween_property(list, "modulate:a", 0.0, 0.8)
	t.tween_property(back, "color:a", 0.0, 0.8)
	t.tween_callback(back.queue_free)
	t.tween_callback(_next)

func _letter(v) -> void:
	var paper := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#f4ecd8")
	box.border_color = Color("#c9b892")
	box.set_border_width_all(3)
	box.set_corner_radius_all(6)
	paper.add_theme_stylebox_override("panel", box)
	paper.size = Vector2(640, 560)
	paper.position = Vector2(352, 98)
	paper.modulate.a = 0
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(paper)
	var body := Label.new()
	body.text = str(v.text)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.position = Vector2(40, 34)
	body.size = Vector2(560, 470)
	body.add_theme_color_override("font_color", Color("#3a3128"))
	body.add_theme_font_size_override("font_size", 16)
	paper.add_child(body)
	var hint := Label.new()
	hint.text = "Continue"
	hint.position = Vector2(40, 516)
	hint.size = Vector2(560, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color("#7a6c5a"))
	paper.add_child(hint)
	phone_panel = paper
	var t := create_tween()
	t.tween_property(paper, "modulate:a", 1.0, 1.0)
	t.tween_interval(clampf(str(v.text).length() * 0.02, 2.0, 8.0))
	t.tween_callback(func(): waiting_input = true)

# ------------------------------------------------------------------------------------------ input / end
func _unhandled_input(e: InputEvent) -> void:
	if not running: return
	if e.is_action_pressed("cancel"):
		skip_all()
		get_viewport().set_input_as_handled()
		return
	var tap: bool = e.is_action_pressed("interact") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if tap and not w.dialog.visible:
		if waiting_input: _close_phone()
		get_viewport().set_input_as_handled()

func skip_all() -> void:
	if not running: return
	if is_instance_valid(phone_panel): phone_panel.queue_free()
	phone_panel = null
	w.dialog_lines.clear()
	w._on_done = null
	w.dialog.hide()
	while at < steps.size():
		_run(steps[at], true)
		at += 1
	_end()

func _end() -> void:
	if not running: return
	running = false
	timer = null
	if tw and tw.is_valid(): tw.kill()
	if is_instance_valid(phone_panel): phone_panel.queue_free()
	w.cam.offset = cam_offset
	w.cam.zoom = cam_zoom
	var out := create_tween().set_parallel(true)
	if w.ambience: out.tween_property(w.ambience, "volume_db", amb_db, 2.0)
	if music.playing: out.tween_property(music, "volume_db", -60.0, 2.0)
	if light_changed: w._update_time()
	if rain_fx: rain_fx.emitting = false
	if w.rain_audio and not (Clock.raining() and w.area in w.OUTDOOR):
		w.rain_audio.volume_db = -60.0
	for a in spawned:
		if is_instance_valid(a):
			w.npcs.erase(a)
			a.queue_free()
	spawned.clear()
	for bar in root.get_children():
		if bar.name.begins_with("Bar") or bar is Button: bar.queue_free()
	var fade_out := create_tween()
	fade_out.tween_property(fade, "color:a", 0.0, 0.6)
	fade_out.tween_interval(2.0)
	fade_out.tween_callback(layer.queue_free)
	fade_out.tween_callback(music.queue_free)
	w.cinema_id = ""
	Clock.paused = clock_was
	w.player.busy = false
	w.player.spr.play("idle")
	var cb = done_cb
	done_cb = null
	if cb: cb.call()
	if go_after.size() >= 4:
		w.go(str(go_after[0]), _vec([go_after[1], go_after[2]]), str(go_after[3]))
