class_name ChronicleToastManager
extends CanvasLayer

## Live v0.4.1 toast notification overlay subscribed to GameEvents.
## Surfaces Achievement unlocks, Chronicle Lore discoveries, and Faction Reputation shifts cleanly.

const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const AchievementManager := preload("res://scripts/core/achievement_manager.gd")

const MAX_VISIBLE := 3

var _stack: VBoxContainer
var _queue: Array[Dictionary] = []
var _active_toasts: Array[PanelContainer] = []


func _init() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var root_ctrl := Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	var marg := MarginContainer.new()
	marg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	marg.offset_left = -390
	marg.offset_top = 18
	marg.offset_right = -18
	marg.offset_bottom = 360
	marg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(marg)

	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 8)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marg.add_child(_stack)

	var ge := get_node_or_null("/root/GameEvents")
	if ge != null:
		if ge.has_signal("achievement_unlocked"):
			ge.achievement_unlocked.connect(_on_achievement_unlocked)
		if ge.has_signal("lore_unlocked"):
			ge.lore_unlocked.connect(_on_lore_unlocked)
		if ge.has_signal("faction_rep_changed"):
			ge.faction_rep_changed.connect(_on_faction_rep_changed)
		if ge.has_signal("custom_toast_requested"):
			ge.custom_toast_requested.connect(enqueue_toast)


func _current_lang() -> String:
	return LialoI18n.get_language()


func _on_achievement_unlocked(ach_id: String, meta: Dictionary) -> void:
	var lang := _current_lang()
	var m := meta if not meta.is_empty() else AchievementManager.get_achievement_meta(ach_id)
	var title := LialoI18n.tr_field(m, "title_en", "title_cs", lang)
	if title == "":
		title = ach_id
	var rew := LialoI18n.tr_field(m, "reward_title_en", "reward_title_cs", lang)
	var body := title if rew == "" else ("%s\n%s: %s" % [title, LialoI18n.tr_text("Title", "Titul", lang), rew])
	enqueue_toast(
		LialoI18n.tr_text("ACHIEVEMENT UNLOCKED", "ODEMČENÝ ÚSPĚCH", lang),
		body,
		LialoTheme.BORDER_GOLD_BRIGHT
	)


func _on_lore_unlocked(lore_id: String, meta: Dictionary) -> void:
	var lang := _current_lang()
	var m := meta if not meta.is_empty() else LoreCodexData.get_lore_fragment(lore_id)
	var title := LialoI18n.tr_field(m, "title_en", "title_cs", lang)
	if title == "":
		title = lore_id
	enqueue_toast(
		LialoI18n.tr_text("CHRONICLE PAGE DISCOVERED", "OBJEVENA STRANA KRONIKY", lang),
		title,
		Color(0.56, 0.84, 0.96)
	)


func _on_faction_rep_changed(faction_id: String, new_value: int, delta: int) -> void:
	if delta == 0:
		return
	var lang := _current_lang()
	var fac := LoreCodexData.get_faction(faction_id)
	var fname := LialoI18n.tr_field(fac, "name_en", "name_cs", lang)
	if fname == "":
		fname = faction_id
	var tier := LoreCodexData.get_rep_tier(new_value, lang)
	var col := Color(0.52, 0.92, 0.56) if delta > 0 else Color(0.95, 0.44, 0.38)
	enqueue_toast(
		LialoI18n.tr_text("FACTION STANDING", "REPUTACE FRAKCE", lang),
		"%s (%+d → %d, %s)" % [fname, delta, new_value, tier],
		col
	)


func enqueue_toast(heading: String, body: String, accent: Color = LialoTheme.BORDER_GOLD) -> void:
	if DisplayServer.get_name() == "headless" or ("--script" in OS.get_cmdline_args()):
		return
	_queue.append({"heading": heading, "body": body, "accent": accent})
	_pump_queue()


func _pump_queue() -> void:
	if not is_instance_valid(_stack):
		return
	while _active_toasts.size() < MAX_VISIBLE and not _queue.is_empty():
		var item: Dictionary = _queue.pop_front()
		_spawn_toast(str(item.get("heading", "")), str(item.get("body", "")), item.get("accent", LialoTheme.BORDER_GOLD))


func _spawn_toast(heading: String, body: String, accent: Color) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(348, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate.a = 0.0
	LialoTheme.apply_panel(card, Color(0.08, 0.06, 0.045, 0.96), accent, 2, 10, 12, 9)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var h_lbl := Label.new()
	h_lbl.text = heading
	h_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LialoTheme.apply_label(h_lbl, 12, accent, true, 1)
	vb.add_child(h_lbl)

	var b_lbl := Label.new()
	b_lbl.text = body
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.custom_minimum_size = Vector2(318, 0)
	b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LialoTheme.apply_label(b_lbl, 13, LialoTheme.TEXT_IVORY, false, 1)
	vb.add_child(b_lbl)

	_stack.add_child(card)
	_active_toasts.append(card)

	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.4)
	tw.tween_property(card, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_active_toasts.erase(card)
		if is_instance_valid(card):
			card.queue_free()
		_pump_queue()
	)
