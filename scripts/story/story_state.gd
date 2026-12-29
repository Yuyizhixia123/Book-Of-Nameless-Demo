extends Node

signal event_remembered(event_id: StringName)
signal flag_changed(flag: StringName, value: bool)
signal current_step_changed(step: StringName, objective: String)
signal chapter_milestone(flag: StringName)
signal story_reset
signal debug_story_mode_changed(mode: StringName)
signal debug_checkpoint_applied(checkpoint_id: StringName)

const DEBUG_MODE_STORY := &"story"
const DEBUG_MODE_CHECKPOINT := &"checkpoint"
const DEBUG_MODE_SCENE_TEST := &"scene_test"

const FLAG_PROLOGUE_AWAKE := &"prologue_awake"
const FLAG_PROLOGUE_MET_GREEN := &"prologue_met_green"
const FLAG_PROLOGUE_REACHED_TOWN := &"prologue_reached_town"
const FLAG_CHAPTER1_STARTED := &"chapter1_started"
const FLAG_CHAPTER1_MET_NORWEN := &"chapter1_met_norwen"
const FLAG_CHAPTER1_TOWN_TOUR_STARTED := &"chapter1_town_tour_started"
const FLAG_CHAPTER1_VISITED_INN := &"chapter1_visited_inn"
const FLAG_CHAPTER1_VISITED_BLACKSMITH := &"chapter1_visited_blacksmith"
const FLAG_CHAPTER1_VISITED_APOTHECARY := &"chapter1_visited_apothecary"
const FLAG_CHAPTER1_VISITED_GENERAL_STORE := &"chapter1_visited_general_store"
const FLAG_CHAPTER1_CHECKED_CLOCKTOWER := &"chapter1_checked_clocktower"
const FLAG_CHAPTER1_CHECKED_CEMETERY_GATE := &"chapter1_checked_cemetery_gate"
const FLAG_CHAPTER1_TOWN_TOUR_COMPLETE := &"chapter1_town_tour_complete"
const FLAG_CHAPTER1_MET_LUKA := &"chapter1_met_luka"
const FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED := &"chapter1_luka_request_accepted"
const FLAG_CHAPTER1_ENTERED_FOREST := &"chapter1_entered_forest"
const FLAG_CHAPTER1_FOUND_BELL := &"chapter1_found_bell"
const FLAG_CHAPTER1_SEEN_MEMORY := &"chapter1_seen_memory"
const FLAG_CHAPTER1_RETURNED_TO_LUKA := &"chapter1_returned_to_luka"
const FLAG_CHAPTER1_LODGING_GRANTED := &"chapter1_lodging_granted"
const FLAG_CHAPTER1_COMPLETE := &"chapter1_complete"

const EVENT_GREEN := &"green"
const EVENT_GREEN_TOWN_ARRIVAL := &"green_town_arrival"
const EVENT_NORWEN := &"norwen"
const EVENT_LUKA := &"luka"
const EVENT_TOWN_TOUR_INN := &"town_tour_inn"
const EVENT_TOWN_TOUR_BLACKSMITH := &"town_tour_blacksmith"
const EVENT_TOWN_TOUR_APOTHECARY := &"town_tour_apothecary"
const EVENT_SELA_SHADOW_REPORT := &"sela_shadow_report"
const EVENT_TOWN_TOUR_GENERAL_STORE := &"town_tour_general_store"
const EVENT_TOWN_TOUR_CLOCKTOWER := &"town_tour_clocktower"
const EVENT_TOWN_TOUR_CEMETERY_GATE := &"town_tour_cemetery_gate"
const EVENT_REACHED_GRAY_BOOK_TOWN := &"transition_reached_gray_book_town"
const EVENT_ENTERED_NAMELESS_FOREST := &"transition_entered_nameless_forest"
const EVENT_FOREST_BROKEN_SIGN := &"nameless_forest_broken_sign"
const EVENT_FOREST_CAMP_REMNANTS := &"nameless_forest_camp_remnants"
const EVENT_LUKA_BELL_SHARD := &"luca_bell_shard"
const EVENT_FIRST_MEMORY_SHARD := &"first_memory_shard"

const OPTIONAL_STORY_FLAGS := [
	FLAG_CHAPTER1_VISITED_INN,
	FLAG_CHAPTER1_VISITED_BLACKSMITH,
	FLAG_CHAPTER1_VISITED_APOTHECARY,
	FLAG_CHAPTER1_VISITED_GENERAL_STORE,
	FLAG_CHAPTER1_CHECKED_CLOCKTOWER,
	FLAG_CHAPTER1_CHECKED_CEMETERY_GATE,
	FLAG_CHAPTER1_MET_LUKA,
]

const TOWN_TOUR_REQUIRED_FLAGS := [
	FLAG_CHAPTER1_VISITED_APOTHECARY,
	FLAG_CHAPTER1_VISITED_GENERAL_STORE,
	FLAG_CHAPTER1_VISITED_BLACKSMITH,
]
const TOUR_HINTS := ["去东北的药店", "去主街西边的杂货铺", "去西南的铁匠铺"]
const TOWN_TOUR_REQUIRED_COUNT := 3

const TOWN_TOUR_EVENT_TO_FLAG := {
	EVENT_TOWN_TOUR_INN: FLAG_CHAPTER1_VISITED_INN,
	EVENT_TOWN_TOUR_BLACKSMITH: FLAG_CHAPTER1_VISITED_BLACKSMITH,
	EVENT_TOWN_TOUR_APOTHECARY: FLAG_CHAPTER1_VISITED_APOTHECARY,
	EVENT_TOWN_TOUR_GENERAL_STORE: FLAG_CHAPTER1_VISITED_GENERAL_STORE,
	EVENT_TOWN_TOUR_CLOCKTOWER: FLAG_CHAPTER1_CHECKED_CLOCKTOWER,
	EVENT_TOWN_TOUR_CEMETERY_GATE: FLAG_CHAPTER1_CHECKED_CEMETERY_GATE,
}

const STORY_STEPS := [
	{
		"flag": FLAG_PROLOGUE_AWAKE,
		"objective": "确认周围情况，寻找离开旧车站的路。",
		"objective_hint": "沿铁轨往右走"
	},
	{
		"flag": FLAG_PROLOGUE_MET_GREEN,
		"objective": "跟随格林的指引，离开旧车站。",
		"objective_hint": "离开旧车站"
	},
	{
		"flag": FLAG_PROLOGUE_REACHED_TOWN,
		"objective": "沿路前往灰书镇。",
		"objective_hint": "前往灰书镇"
	},
	{
		"flag": FLAG_CHAPTER1_STARTED,
		"objective": "听格林说明抵达灰书镇后的去向。",
		"objective_hint": "听格林说明"
	},
	{
		"flag": FLAG_CHAPTER1_MET_NORWEN,
		"objective": "与诺温交谈，确认没有名字意味着什么。",
		"objective_hint": "去灰书馆找诺温"
	},
	{
		"flag": FLAG_CHAPTER1_TOWN_TOUR_STARTED,
		"objective": "在灰书镇四处看看，认识这里的人和生活。",
		"objective_hint": "熟悉灰书镇"
	},
	{
		"flag": FLAG_CHAPTER1_TOWN_TOUR_COMPLETE,
		"objective": "去东北的药店，请塞菈看看我的影子。",
		"objective_hint": "拜访镇民"
	},
	{
		"flag": FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
		"objective": "提灯回灰书馆，问问门口等人的姑娘。",
		"objective_hint": "去灰书馆前找等人的姑娘"
	},
	{
		"flag": FLAG_CHAPTER1_ENTERED_FOREST,
		"objective": "前往无名森林浅层，寻找失踪者留下的痕迹。",
		"objective_hint": "沿东南小路进入森林"
	},
	{
		"flag": FLAG_CHAPTER1_FOUND_BELL,
		"objective": "调查无名森林浅层，寻找有人来过的痕迹。",
		"objective_hint": "沿小径向东寻找痕迹"
	},
	{
		"flag": FLAG_CHAPTER1_SEEN_MEMORY,
		"objective": "到林中拾铃的地方，看看东边那点微光。",
		"objective_hint": "靠近东边的微光"
	},
	{
		"flag": FLAG_CHAPTER1_RETURNED_TO_LUKA,
		"objective": "带着找到的线索返回灰书镇，告诉露卡。",
		"objective_hint": "回灰书馆门前找露卡"
	},
	{
		"flag": FLAG_CHAPTER1_LODGING_GRANTED,
		"objective": "回灰书馆，向诺温讲述兄妹的记忆。",
		"objective_hint": "回灰书馆向诺温汇报"
	},
	{
		"flag": FLAG_CHAPTER1_COMPLETE,
		"objective": "用钥匙打开镇口北侧的外勤记录员旧居。",
		"objective_hint": "去镇口北侧的旧居"
	},
]

const DEBUG_CHECKPOINTS := [
	{
		"id": &"prologue_start",
		"label": "序章开始：旧车站醒来",
		"completed_flags": [],
		"scene_path": "res://scenes/OldStation.tscn",
		"spawn_point": &""
	},
	{
		"id": &"prologue_before_green",
		"label": "序章：格林拦截前",
		"completed_flags": [],
		"scene_path": "res://scenes/OldStation.tscn",
		"spawn_point": &""
	},
	{
		"id": &"prologue_met_green",
		"label": "序章：小路护送开始",
		"completed_flags": [FLAG_PROLOGUE_AWAKE, FLAG_PROLOGUE_MET_GREEN],
		"scene_path": "res://scenes/RoadToTown.tscn",
		"spawn_point": &"FromOldStation"
	},
	{
		"id": &"prologue_reached_town",
		"label": "首次抵达灰书镇：入口对白前",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromRoadToTown"
	},
	{
		"id": &"chapter1_start",
		"label": "第一章开始：前往灰书馆",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromRoadToTown"
	},
	{
		"id": &"chapter1_met_norwen",
		"label": "第一章：已见诺温",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_TOWN_TOUR_STARTED
		],
		"scene_path": "res://scenes/GrayBookLibraryInterior.tscn",
		"spawn_point": &"Entrance"
	},
	{
		"id": &"chapter1_town_tour_complete",
		"label": "第一章：油灯已修好",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_TOWN_TOUR_STARTED,
			FLAG_CHAPTER1_VISITED_BLACKSMITH,
			FLAG_CHAPTER1_VISITED_APOTHECARY,
			FLAG_CHAPTER1_VISITED_GENERAL_STORE,
			FLAG_CHAPTER1_TOWN_TOUR_COMPLETE
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
	{
		"id": &"chapter1_met_luka",
		"label": "第一章：已见露卡",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
	{
		"id": &"chapter1_luka_request",
		"label": "第一章：已接受露卡请求",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
	{
		"id": &"chapter1_entered_forest",
		"label": "第一章：已进入无名森林",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST
		],
		"scene_path": "res://scenes/NamelessForestShallow.tscn",
		"spawn_point": &"FromGrayBookTown"
	},
	{
		"id": &"chapter1_found_bell",
		"label": "第一章：已找到破碎铃铛",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST,
			FLAG_CHAPTER1_FOUND_BELL
		],
		"scene_path": "res://scenes/NamelessForestShallow.tscn",
		"spawn_point": &"FromGrayBookTown"
	},
	{
		"id": &"chapter1_seen_memory",
		"label": "第一章：已看见露卡记忆",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST,
			FLAG_CHAPTER1_FOUND_BELL,
			FLAG_CHAPTER1_SEEN_MEMORY
		],
		"scene_path": "res://scenes/NamelessForestShallow.tscn",
		"spawn_point": &"FromGrayBookTown"
	},
	{
		"id": &"chapter1_returned_to_luka",
		"label": "第一章：已交付，回馆汇报",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST,
			FLAG_CHAPTER1_FOUND_BELL,
			FLAG_CHAPTER1_SEEN_MEMORY,
			FLAG_CHAPTER1_RETURNED_TO_LUKA
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
	{
		"id": &"chapter1_lodging_granted",
		"label": "第一章：已获旧居钥匙",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST,
			FLAG_CHAPTER1_FOUND_BELL,
			FLAG_CHAPTER1_SEEN_MEMORY,
			FLAG_CHAPTER1_RETURNED_TO_LUKA,
			FLAG_CHAPTER1_LODGING_GRANTED
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
	{
		"id": &"chapter1_complete",
		"label": "第一章完成",
		"completed_flags": [
			FLAG_PROLOGUE_AWAKE,
			FLAG_PROLOGUE_MET_GREEN,
			FLAG_PROLOGUE_REACHED_TOWN,
			FLAG_CHAPTER1_STARTED,
			FLAG_CHAPTER1_MET_NORWEN,
			FLAG_CHAPTER1_MET_LUKA,
			FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED,
			FLAG_CHAPTER1_ENTERED_FOREST,
			FLAG_CHAPTER1_FOUND_BELL,
			FLAG_CHAPTER1_SEEN_MEMORY,
			FLAG_CHAPTER1_RETURNED_TO_LUKA,
			FLAG_CHAPTER1_LODGING_GRANTED,
			FLAG_CHAPTER1_COMPLETE
		],
		"scene_path": "res://scenes/GrayBookTown.tscn",
		"spawn_point": &"FromGrayBookLibraryInterior"
	},
]

var _flags: Dictionary = {}
var _completed_story_events: Dictionary = {}
var _current_step: StringName = &""
var _current_objective := ""
var _current_objective_hint := ""
var _debug_story_mode: StringName = DEBUG_MODE_STORY
var _active_debug_checkpoint: StringName = &"prologue_start"


func _ready() -> void:
	_initialize_flags()
	_refresh_current_step(false)


func get_current_step() -> StringName:
	return _current_step


func get_current_objective() -> String:
	return _current_objective


func get_current_objective_hint() -> String:
	return _current_objective_hint


func get_debug_story_mode() -> StringName:
	return _debug_story_mode


func get_debug_story_mode_label() -> String:
	match _debug_story_mode:
		DEBUG_MODE_STORY:
			return "正常剧情模式"
		DEBUG_MODE_CHECKPOINT:
			return "剧情检查点模式"
		DEBUG_MODE_SCENE_TEST:
			return "场景测试模式"
		_:
			return "未知模式"


func get_debug_modes() -> Array[Dictionary]:
	return [
		{
			"id": DEBUG_MODE_STORY,
			"label": "正常剧情模式"
		},
		{
			"id": DEBUG_MODE_CHECKPOINT,
			"label": "剧情检查点模式"
		},
		{
			"id": DEBUG_MODE_SCENE_TEST,
			"label": "场景测试模式（关闭剧情推进）"
		},
	]


func set_debug_story_mode(mode: StringName) -> void:
	if mode != DEBUG_MODE_STORY and mode != DEBUG_MODE_CHECKPOINT and mode != DEBUG_MODE_SCENE_TEST:
		push_warning("Unknown debug story mode: %s" % String(mode))
		return

	if _debug_story_mode == mode:
		return

	_debug_story_mode = mode
	debug_story_mode_changed.emit(_debug_story_mode)


func is_story_progress_enabled() -> bool:
	return _debug_story_mode != DEBUG_MODE_SCENE_TEST


func get_debug_checkpoints() -> Array[Dictionary]:
	var checkpoints: Array[Dictionary] = []
	for checkpoint in DEBUG_CHECKPOINTS:
		checkpoints.append(checkpoint.duplicate(true))
	return checkpoints


func get_active_debug_checkpoint() -> StringName:
	return _active_debug_checkpoint


func get_debug_checkpoint(checkpoint_id: StringName) -> Dictionary:
	for checkpoint in DEBUG_CHECKPOINTS:
		if _get_checkpoint_id(checkpoint) == checkpoint_id:
			return checkpoint.duplicate(true)
	return {}


func remembered_events() -> Array:
	return _completed_story_events.keys()


func restore_progress(flags: Array, events: Array) -> void:
	_initialize_flags()
	for flag in flags:
		if _flags.has(StringName(flag)):
			_flags[StringName(flag)] = true
	for event in events:
		_completed_story_events[StringName(event)] = true
	_active_debug_checkpoint = &"prologue_start"
	_refresh_current_step(false)
	story_reset.emit()
	current_step_changed.emit(_current_step, _current_objective)


func get_flags() -> Dictionary:
	var copy := {}
	for flag in _flags:
		copy[flag] = bool(_flags[flag])
	return copy


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


func is_complete(flag: StringName) -> bool:
	return bool(_flags.get(flag, false))


func set_flag(flag: StringName, value: bool = true, force: bool = false) -> void:
	if not has_flag(flag):
		push_warning("Unknown story flag: %s" % String(flag))
		return

	if not force and not is_story_progress_enabled():
		return

	var previous := bool(_flags[flag])
	if previous == value:
		return

	_flags[flag] = value
	flag_changed.emit(flag, value)
	_refresh_current_step()


func complete_step(flag: StringName) -> void:
	set_flag(flag, true)


func complete_current_step() -> void:
	if _current_step == &"":
		return

	complete_step(_current_step)


func complete_step_with_dependencies(flag: StringName) -> void:
	_complete_step_with_dependencies(flag)


func _remember(event_id: StringName) -> void:
	if not _completed_story_events.has(event_id):
		_completed_story_events[event_id] = true
		event_remembered.emit(event_id)


func record_story_event(event_id: StringName) -> void:
	if event_id == &"":
		return
	if not is_story_progress_enabled():
		return

	# A rejected interaction must not unlock its journal entry.
	if event_id == EVENT_FIRST_MEMORY_SHARD and not is_complete(FLAG_CHAPTER1_FOUND_BELL):
		return
	if event_id in [EVENT_LUKA_BELL_SHARD, EVENT_FOREST_CAMP_REMNANTS, EVENT_FOREST_BROKEN_SIGN] and not is_complete(FLAG_CHAPTER1_ENTERED_FOREST):
		return
	if _try_record_town_tour_event(event_id) and not is_complete(TOWN_TOUR_EVENT_TO_FLAG[event_id]):
		return
	if event_id == EVENT_NORWEN and is_complete(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE) and (not is_complete(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED) or is_complete(FLAG_CHAPTER1_RETURNED_TO_LUKA)):
		_remember(&"norwen_second_sheet")
		_refresh_current_step()
	if event_id == EVENT_TOWN_TOUR_APOTHECARY and is_complete(FLAG_CHAPTER1_COMPLETE):
		_remember(EVENT_SELA_SHADOW_REPORT)
	_remember(event_id)

	match event_id:
		EVENT_GREEN:
			_complete_step_with_dependencies(FLAG_PROLOGUE_MET_GREEN)
		EVENT_REACHED_GRAY_BOOK_TOWN:
			_complete_step_with_dependencies(FLAG_PROLOGUE_REACHED_TOWN)
		EVENT_GREEN_TOWN_ARRIVAL:
			if is_complete(FLAG_PROLOGUE_REACHED_TOWN) and not is_complete(FLAG_CHAPTER1_STARTED):
				_complete_step_with_dependencies(FLAG_CHAPTER1_STARTED)
				chapter_milestone.emit(FLAG_CHAPTER1_STARTED)
		&"field_house":
			if is_complete(FLAG_CHAPTER1_LODGING_GRANTED) and not is_complete(FLAG_CHAPTER1_COMPLETE):
				complete_step(FLAG_CHAPTER1_COMPLETE)
				chapter_milestone.emit(FLAG_CHAPTER1_COMPLETE)
		EVENT_NORWEN:
			if is_complete(FLAG_CHAPTER1_RETURNED_TO_LUKA):
				complete_step(FLAG_CHAPTER1_LODGING_GRANTED)
			elif is_complete(FLAG_CHAPTER1_STARTED):
				_complete_step_with_dependencies(FLAG_CHAPTER1_TOWN_TOUR_STARTED)
		EVENT_LUKA:
			if is_complete(FLAG_CHAPTER1_SEEN_MEMORY):
				complete_step(FLAG_CHAPTER1_RETURNED_TO_LUKA)
			elif is_complete(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE):
				complete_step(FLAG_CHAPTER1_MET_LUKA)
				_complete_step_with_dependencies(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED)
			else:
				complete_step(FLAG_CHAPTER1_MET_LUKA)
		EVENT_ENTERED_NAMELESS_FOREST:
			if is_complete(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED):
				_complete_step_with_dependencies(FLAG_CHAPTER1_ENTERED_FOREST)
		EVENT_LUKA_BELL_SHARD:
			if is_complete(FLAG_CHAPTER1_ENTERED_FOREST):
				_complete_step_with_dependencies(FLAG_CHAPTER1_FOUND_BELL)
		EVENT_FIRST_MEMORY_SHARD:
			if is_complete(FLAG_CHAPTER1_FOUND_BELL):
				_complete_step_with_dependencies(FLAG_CHAPTER1_SEEN_MEMORY)


func get_dialogue_lines_for_interaction(interaction_id: StringName, fallback_lines: PackedStringArray) -> PackedStringArray:
	match interaction_id:
		&"room_InnInterior_Ledger":
			if is_complete(FLAG_CHAPTER1_VISITED_INN):
				return _pack_lines(["调查：住客簿里也有一行「还在」。那个「在」字的末笔总往上挑，和门外登记板上的一样。"])
			return fallback_lines
		&"room_InnGuestRoom_Fold":
			if is_complete(FLAG_CHAPTER1_MET_NORWEN):
				return _pack_lines(["调查：床单叠得很齐，四个角都朝着窗。", "玩家：诺温说的也是靠窗那张。……他没说是哪扇窗。"])
			return fallback_lines
		&"room_ForgeInterior_Hearth":
			if is_complete(FLAG_CHAPTER1_VISITED_BLACKSMITH):
				return _pack_lines(["调查：炉沿那排铁圈里空了一格。木板上留着一道圆印，缺口正对着放锤子的地方。"])
			return fallback_lines
		&"room_ClinicInterior_Shade":
			if is_complete(FLAG_CHAPTER1_COMPLETE):
				return _pack_lines(["调查：你在灯下翻了翻手。墙上的手也翻了过来。"])
			if is_complete(FLAG_CHAPTER1_VISITED_APOTHECARY):
				return _pack_lines(["调查：两盏灯把手指照出了两道影子。要看清哪一道慢了，得找个只有一盏灯的地方。"])
			return fallback_lines
		&"field_house":
			if is_complete(FLAG_CHAPTER1_COMPLETE):
				return _pack_lines(["旁白：窗台上的灯芯烧得很稳，暖光映在玻璃上，门廊里没那么冷了。"])
			if is_complete(FLAG_CHAPTER1_LODGING_GRANTED):
				return _pack_lines([
					"旁白：黄铜钥匙在锁眼里转了两圈，发出干涩的一声轻响。推门进去，屋里浮着一点陈旧的木头和纸灰味。",
					"旁白：你把修好的油灯搁上窗台。玻璃外头暗成一片深蓝，松树梢在风里轻轻晃着。火苗稳下来，暖光漫过窗棂，把身后的地板和木墙一并照亮了。",
					"旁白：你想起塞菈的话，慢慢抬起右手。墙上那道影子几乎没有迟疑，也跟着抬起了手。",
					"玩家：……这回跟上了。",
					"旁白：你回头扫过这间屋子。床尾搭着一件陌生人的旧外套，左手边的桌上压着一张白纸，旁边立着羽毛笔和墨瓶。",
					"玩家：明早还得把纸带回灰书馆。",
					"旁白：你把灯芯又往高拨了一点。退回门廊时，窗里的光正好落到脚边。"
				])
			return _pack_lines(["调查：门牌上写着「灰书馆 · 外勤记录员旧居」。", "玩家：门锁着。"])
		EVENT_GREEN:
			return _get_green_dialogue_lines(fallback_lines)
		EVENT_NORWEN:
			return _get_norwen_dialogue_lines(fallback_lines)
		EVENT_LUKA:
			return _get_luka_dialogue_lines(fallback_lines)
		EVENT_TOWN_TOUR_INN:
			return _get_town_tour_inn_lines()
		EVENT_TOWN_TOUR_BLACKSMITH:
			return _get_town_tour_blacksmith_lines()
		EVENT_TOWN_TOUR_APOTHECARY:
			return _get_town_tour_apothecary_lines()
		EVENT_TOWN_TOUR_GENERAL_STORE:
			return _get_town_tour_general_store_lines()
		EVENT_TOWN_TOUR_CLOCKTOWER:
			return _get_town_tour_clocktower_lines()
		EVENT_TOWN_TOUR_CEMETERY_GATE:
			return _get_town_tour_cemetery_gate_lines()
		EVENT_FOREST_BROKEN_SIGN:
			return _get_forest_broken_sign_lines()
		EVENT_FOREST_CAMP_REMNANTS:
			return _get_forest_camp_lines()
		EVENT_LUKA_BELL_SHARD:
			return _get_bell_shard_lines()
		EVENT_FIRST_MEMORY_SHARD:
			return _get_memory_shard_lines()

	return fallback_lines


func get_prologue_sequence_lines(sequence_id: StringName) -> PackedStringArray:
	match sequence_id:
		&"road_to_town":
			return _get_prologue_road_green_lines()
		&"old_station_green_intercept":
			return _get_old_station_green_intercept_lines()
		&"gray_book_town_arrival":
			return _get_gray_book_town_arrival_lines()
	return PackedStringArray()


func get_step_index(flag: StringName) -> int:
	for index in STORY_STEPS.size():
		if _get_step_flag(STORY_STEPS[index]) == flag:
			return index
	return -1


func has_reached(flag: StringName) -> bool:
	var target_index := get_step_index(flag)
	if target_index == -1:
		return false

	var current_index := get_step_index(_current_step)
	if current_index == -1:
		return is_story_complete()

	return current_index >= target_index or is_complete(flag)


func get_completed_count() -> int:
	var completed := 0
	for step in STORY_STEPS:
		var flag := _get_step_flag(step)
		if bool(_flags[flag]):
			completed += 1
	return completed


func get_total_count() -> int:
	return STORY_STEPS.size()


func is_story_complete() -> bool:
	for step in STORY_STEPS:
		if not is_complete(_get_step_flag(step)):
			return false
	return true


func reset_progress() -> void:
	_initialize_flags()
	_refresh_current_step(false)
	_active_debug_checkpoint = &"prologue_start"
	story_reset.emit()
	current_step_changed.emit(_current_step, _current_objective)


func apply_debug_checkpoint(checkpoint_id: StringName) -> bool:
	var checkpoint := get_debug_checkpoint(checkpoint_id)
	if checkpoint.is_empty():
		push_warning("Unknown debug checkpoint: %s" % String(checkpoint_id))
		return false

	_initialize_flags()
	for flag in _get_checkpoint_completed_flags(checkpoint):
		if get_step_index(flag) >= 0:
			_complete_step_with_dependencies(flag, true)
		else:
			set_flag(flag, true, true)

	if is_complete(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE):
		for flag in TOWN_TOUR_REQUIRED_FLAGS:
			set_flag(flag, true, true)
	_active_debug_checkpoint = checkpoint_id
	_refresh_current_step()
	debug_checkpoint_applied.emit(checkpoint_id)
	return true


func _initialize_flags() -> void:
	_flags.clear()
	_completed_story_events.clear()
	for step in STORY_STEPS:
		_flags[_get_step_flag(step)] = false
	for flag in OPTIONAL_STORY_FLAGS:
		_flags[flag] = false


func _refresh_current_step(should_emit_signal: bool = true) -> void:
	var previous_step := _current_step
	var previous_objective := _current_objective
	var previous_objective_hint := _current_objective_hint

	_current_step = &""
	_current_objective = ""
	_current_objective_hint = ""

	for step in STORY_STEPS:
		var flag := _get_step_flag(step)
		if not is_complete(flag):
			_current_step = flag
			_current_objective = _get_step_objective(step)
			_current_objective_hint = _get_step_objective_hint(step)
			break

	if should_emit_signal and (previous_step != _current_step or previous_objective != _current_objective or previous_objective_hint != _current_objective_hint):
		current_step_changed.emit(_current_step, _current_objective)


func _get_step_flag(step: Dictionary) -> StringName:
	var flag: StringName = step.get("flag", &"")
	return flag


func _get_step_objective(step: Dictionary) -> String:
	var flag := _get_step_flag(step)
	if flag == FLAG_CHAPTER1_TOWN_TOUR_COMPLETE:
		if is_complete(FLAG_CHAPTER1_VISITED_GENERAL_STORE):
			return "带上漏油的灯，去西南的铁匠铺找玛洛。"
		if is_complete(FLAG_CHAPTER1_VISITED_APOTHECARY):
			return "到主街西边的杂货铺，问贝恩借盏灯。"
	if flag == FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED:
		if _has_story_event(&"norwen_second_sheet"):
			return "去灰书馆门前找露卡。" if is_complete(FLAG_CHAPTER1_MET_LUKA) else "问问灰书馆门前等人的姑娘。"
		if is_complete(FLAG_CHAPTER1_MET_LUKA):
			return "回到灰书馆附近，再和露卡聊聊。"
	return String(step.get("objective", ""))


func _get_step_objective_hint(step: Dictionary) -> String:
	var flag := _get_step_flag(step)
	if flag == FLAG_CHAPTER1_TOWN_TOUR_COMPLETE:
		var count := _get_town_tour_discovery_count()
		if count < TOUR_HINTS.size():
			return "%s  %d/3" % [TOUR_HINTS[count], count]
	if flag == FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED and _has_story_event(&"norwen_second_sheet"):
		return _get_step_objective(step).trim_suffix("。")
	if flag == FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED and is_complete(FLAG_CHAPTER1_MET_LUKA):
		return "回灰书馆门前找露卡"
	return String(step.get("objective_hint", _get_step_objective(step)))


func _get_checkpoint_id(checkpoint: Dictionary) -> StringName:
	var checkpoint_id: StringName = checkpoint.get("id", &"")
	return checkpoint_id


func _get_checkpoint_completed_flags(checkpoint: Dictionary) -> Array:
	return checkpoint.get("completed_flags", [])


func _complete_step_with_dependencies(flag: StringName, force: bool = false) -> void:
	var target_index := get_step_index(flag)
	if target_index == -1:
		push_warning("Unknown story dependency target: %s" % String(flag))
		return

	for index in target_index + 1:
		set_flag(_get_step_flag(STORY_STEPS[index]), true, force)


func _has_story_event(event_id: StringName) -> bool:
	return bool(_completed_story_events.get(event_id, false))


func _try_record_town_tour_event(event_id: StringName) -> bool:
	if not TOWN_TOUR_EVENT_TO_FLAG.has(event_id):
		return false

	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return true

	_complete_step_with_dependencies(FLAG_CHAPTER1_TOWN_TOUR_STARTED)
	var flag: StringName = TOWN_TOUR_EVENT_TO_FLAG.get(event_id, &"")
	if TOWN_TOUR_REQUIRED_FLAGS.has(flag) and TOWN_TOUR_REQUIRED_FLAGS.find(flag) != _get_town_tour_discovery_count():
		return true
	complete_step(flag)
	_try_complete_town_tour()
	return true


func _try_complete_town_tour() -> void:
	if _get_town_tour_discovery_count() >= TOWN_TOUR_REQUIRED_COUNT:
		complete_step(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE)


func _get_town_tour_discovery_count() -> int:
	var count := 0
	for flag in TOWN_TOUR_REQUIRED_FLAGS:
		if is_complete(flag):
			count += 1
	return count


func _get_town_tour_not_started_lines(place_name: String) -> PackedStringArray:
	match place_name:
		"旅馆": return _pack_lines(["旁白：柜台前挂着一支笔，笔杆上缠了好几层布，像是被人攥得磨滑了。", "玩家：住店也得签名吧。先去灰书馆问问。"])
		"钟楼": return _pack_lines(["旁白：风穿过空荡荡的塔顶，木梁发出几声轻响。", "玩家：格林说挂着钟面的石楼在主街上，不是这儿。"])
	return _pack_lines(["旁白：铁门里起了薄雾，最前排的石碑快看不清字了。", "玩家：天色沉得快，先去灰书馆吧。"])


func _get_town_tour_inn_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _get_town_tour_not_started_lines("旅馆")
	if is_complete(FLAG_CHAPTER1_VISITED_INN):
		return _pack_lines(["旁白：最下面那行「还在」，墨迹还没干透。"])
	return _pack_lines([
		"旁白：住宿登记板上，前几行写着姓名和房号。再往下，只剩日期和两个字——「还在」。",
		"旁白：一连六天，笔迹一天比一天轻。",
		"玩家：……第七天呢？"
	])


func _get_town_tour_blacksmith_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_VISITED_GENERAL_STORE):
		return _pack_lines(["？？？：往后退两步，别叫火星子燎着袖口。"])
	if is_complete(FLAG_CHAPTER1_VISITED_BLACKSMITH):
		return _pack_lines(["玛洛：灯别搁风口吹，油耗得快。回头见着那卖杂货的，叫他把我钳子还来。"])
	return _pack_lines([
		"玩家：贝恩让我来找玛洛，说你这儿能修这盏灯。",
		"玛洛：我就是玛洛。递过来——手别碰底边那道豁口，锋利着呢。",
		"旁白：他抄起锤子把灯底敲平，又剪掉一截焦黑的灯芯。火苗晃了两下，稳住了。",
		"玩家：你不问问这是谁的灯？",
		"玛洛：灯上刻着名儿就能自己亮了？能照路就行。拿着吧，天暗得早。",
		"玛洛：对了，你要是回灰书馆，顺路帮我捎句话。今早我路过，门口那姑娘还在逮着人问林子的事。",
		"玩家：让我劝她别去？",
		"玛洛：嗯，叫她别一个人往里钻。上回回来，鞋都走掉了一只，脚底全划破了。"
	])


func _get_town_tour_apothecary_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _pack_lines(["？？？：问路？顺着主街找，顶上挂钟面的石楼就是灰书馆。"])
	if is_complete(FLAG_CHAPTER1_COMPLETE):
		if _has_story_event(EVENT_SELA_SHADOW_REPORT):
			return _pack_lines(["塞菈：明晚也照一次。一次就行，别整宿对着墙挥手，叫格林看见还当你在招魂。"])
		return _pack_lines([
			"玩家：我照过了。灯放上窗台以后，我抬手，墙上的影子也动了。",
			"塞菈：等等，你抬的哪只手？慢了半拍还是同时？",
			"玩家：右手，几乎同时。",
			"旁白：她翻回袖口小本子里写着「半拍」的那页，笔尖悬在旁边顿了顿，最后还是没把那两个字划掉。",
			"塞菈：明晚也照一次。一次就行，别整宿对着墙挥手。"
		])
	if is_complete(FLAG_CHAPTER1_VISITED_BLACKSMITH):
		return _pack_lines(["塞菈：灯修好了？晚上找面空墙，举一只手看就行，眼睛别盯着火苗。"])
	if is_complete(FLAG_CHAPTER1_VISITED_APOTHECARY):
		return _pack_lines(["塞菈：手腕还硌得疼吗？刚才攥得急了点。记得去借盏灯，天黑前照一回影子。"])
	return _pack_lines([
		"玩家：诺温让我来找药剂师。我在旧车站醒过来，记不起自己的名字了。",
		"塞菈：我叫塞菈。过来，手伸出来，眼睛别看我，看地上。",
		"旁白：她抬起你的手腕。地上的影子慢了半拍才跟上，她的手指猛地攥紧。",
		"玩家：嘶——轻点。",
		"塞菈：挺好，痛觉倒是没迟。",
		"旁白：她松开手，飞快摸出袖口里的小本子记下「半拍」，想了想，又往自己手背上抄了一遍。",
		"塞菈：脉搏稳得很，不像快散架的样子。至于你的影子，今晚找盏灯再照一次；要是它赖在地上不肯动了，立刻回来敲门。",
		"玩家：我身上空空的，连根火柴都没有。",
		"塞菈：去主街西头找贝恩。上回他拿一盏旧灯抵药钱，我嫌漏油，没要。这会儿多半还压在他柜台底下。"
	])


func _get_town_tour_general_store_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_VISITED_APOTHECARY):
		return _pack_lines(["？？？：左手边货架随便挑。贴着白纸条的那排不卖，等人来认的。"])
	if is_complete(FLAG_CHAPTER1_VISITED_GENERAL_STORE):
		return _pack_lines(["贝恩：灯柄上那张纸签可别扯丢了。万一真有人来认，我总得说得出它去了哪儿。"])
	return _pack_lines([
		"玩家：你是贝恩？塞菈说你这儿还压着一盏漏油的旧灯。",
		"贝恩：是我，贝恩。嘿，她记性倒是挑时候好，怎么偏偏不记得我隔天就补了药钱。",
		"旁白：他弯腰从柜台底下拎出一盏旧油灯，灯柄缠着一张发黄的纸签，写着「西站拾得」。",
		"玩家：车站那盏路灯罩子也破了半边，风吹着倒还亮。这种无主的东西，真有人来认，你怎么分得出是不是他的？" if _has_story_event(&"old_station_lamp_optional") else "玩家：这种写着拾得的东西，真有人来认，你怎么分得出是不是他的？",
		"贝恩：简单，让他闭着眼说这东西哪儿磕过、哪儿漏油。摸黑用惯了的家伙，缺个小豁口主人心里都门儿清。",
		"旁白：他顺手把纸签往灯柄上又缠紧了一圈。",
		"贝恩：先借你用。拿去西南边找玛洛敲敲灯底，趁早走，可别把油漏我一地。"
	])


func _get_town_tour_clocktower_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _get_town_tour_not_started_lines("钟楼")
	if is_complete(FLAG_CHAPTER1_CHECKED_CLOCKTOWER):
		return _pack_lines(["旁白：木门底缝里卡着一根折断的扫帚毛。"])
	return _pack_lines(["旁白：塔门锁着。高处墙面上留着一圈浅色的圆印，钟盘早就拆走了。", "玩家：奇怪，连最上面那级石阶都扫得干干净净。"])


func _get_town_tour_cemetery_gate_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _get_town_tour_not_started_lines("墓园入口")
	if is_complete(FLAG_CHAPTER1_CHECKED_CEMETERY_GATE):
		return _pack_lines(["旁白：一阵风擦过铁栏，几片花瓣落在了空白的碑面上。"])
	return _pack_lines(["旁白：隔着铁栏往里看，有的石碑刻着名字，有的只剩日期。", "旁白：最边上一块什么都没刻的碑前，搁着一束刚剪下来的花，梗子上还带露水。"])


func _get_green_dialogue_lines(_fallback_lines: PackedStringArray) -> PackedStringArray:
	if not is_complete(FLAG_PROLOGUE_MET_GREEN):
		return _get_old_station_green_intercept_lines()

	if is_complete(FLAG_CHAPTER1_LODGING_GRANTED):
		return _pack_lines(["玩家：诺温把镇口北边那间屋子借我暂住了。", "格林：行，屋顶不漏就行。夜里听见外头有脚步声是我巡街，翻个身接着睡。"])
	if is_complete(FLAG_CHAPTER1_RETURNED_TO_LUKA):
		return _pack_lines(["玩家：我把在林子里捡的铃铛还给露卡了。碰着它的时候，我看见了两个人。", "格林：……去跟诺温说，一字不落地说。趁你现在还记得清。"])
	if is_complete(FLAG_CHAPTER1_SEEN_MEMORY):
		return _pack_lines(["玩家：我在林子里找着点东西，得赶紧拿给露卡看看。", "格林：这会儿她八成还在灰书馆门口。早点去。"])

	if is_complete(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED):
		return _pack_lines([
			"玩家：我打算去趟东南边的无名森林，只走浅层。",
			"格林：好端端的往那片雾里钻干嘛？",
			"玩家：露卡托我去的。她记得有人进了浅层没回来，自己进去又老忘事。",
			"格林：怪不得。你也只走浅层，要是突然想不起自己来干嘛的，立刻掉头往回跑。",
			"格林：找不找得着东西另说，先把人带回来。"
		])

	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _pack_lines(["玩家：刚才没看清，挂钟面的是哪座楼？", "格林：这钟楼的钟早拆了。顺着主街往东看，灰书馆就在那边，诺温守在柜台后头。"])
	return _pack_lines(["玩家：这钟楼都没钟了，你巡街怎么看时辰？", "格林：看街边窗户。哪几家灯一亮，我就该动身了。", "玩家：要是哪天没人点灯呢？", "格林：那我就得过去敲门看看。"])


func _get_old_station_green_intercept_lines() -> PackedStringArray:
	return _pack_lines([
		"？？？：站住。别往铁轨缝里踩，站稳了把袖子抬起来我看看。",
		"玩家：我没摔着。刚才……我是在站台边醒过来的。",
		"？？？：问你有没有磕着头，不是问你睡在哪儿。里头还有别人吗？",
		"玩家：没看见别人。……你认识我？",
		"？？？：不认识。叫什么？",
		"旁白：你张了张嘴，话到舌尖却像咬空了一样。你下意识往兜里摸了两下，什么也没有。",
		"玩家：……想不起来。我试着念过，可脑子里连个字影都没留。",
		"？？？：行了，别站风口干想。",
		"玩家：等等，你一点都不奇怪？",
		"？？？：前阵子也在这儿领走过几个，跟你一样，连自己怎么来的都说不清。",
		"玩家：他们后来呢？",
		"格林：有一个没走到镇口，人就找不着了。——我叫格林，先带你去灰书馆找诺温。",
		"格林：跟紧点，待会儿要落雨，走铁轨外侧那条泥道。"
	])


func _get_prologue_road_green_lines() -> PackedStringArray:
	if _has_story_event(&"old_station_bent_rail_optional"):
		return _pack_lines([
			"玩家：车站东头那截铁轨都卷起来了，枕木上还有两道拖痕。",
			"格林：我头一回巡到那儿就有了。顺着印子走到断口，再往前啥也没有。",
			"玩家：没往下找？",
			"格林：找过。可天暗得快，我得先把活人带回镇里。"
		])
	return _pack_lines([
		"玩家：这雨下得不小，你就这么走一趟？",
		"格林：习惯了。比雪天强，雪会把脚印盖掉。",
		"玩家：……那座车站，早就没车停了吧？",
		"格林：早没了。以前半年见不着一个人，这阵子倒总有人醒在那儿。"
	])


func _get_gray_book_town_arrival_lines() -> PackedStringArray:
	return _pack_lines([
		"格林：到了，这就是灰书镇。顺着这条石街一直往东，门顶挂着钟面的石楼就是灰书馆。",
		"玩家：进去直接找诺温？",
		"格林：嗯，柜台后头那位就是。把你在车站醒来的事照实告诉他。",
		"格林：我得接着巡街。待会儿要是突然想起什么，去钟楼那边找我。"
	])


# Presentation cues stay outside the spoken text. The UI consumes them on entry.
const INK_OFFER := "[ink:offer]"
const INK_RETRY := "[ink:retry]"
const INK_PLAYER := "[ink:fade]"
const INK_COMPARE := "[ink:compare]"
const INK_REST := "[ink:rest]"
const INK_NORWEN := "[ink:remain]"


func _second_sheet() -> Array:
	return [
		INK_RETRY + "诺温：这张纸一直给你留着呢。趁手还稳，再画一个试试？",
		INK_PLAYER + "旁白：这回你使了劲，笔尖几乎要戳破纸背。灯光下，墨色还是一点点退尽了，连道压痕也没留下。",
		INK_COMPARE + "玩家：……要不，您画一个？",
		INK_NORWEN + "旁白：诺温接过笔，在你刚才落笔的地方画了个小圆，把纸推回你面前。墨色干得很快，圆稳稳地留在纸上。"
	]


func _get_norwen_dialogue_lines(_fallback_lines: PackedStringArray) -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_MET_NORWEN):
		return _pack_lines([
			"？？？：笔在左手边，墨刚研过。麻烦在今天的日期下面签个名字。",
			"玩家：你是诺温？格林带我从旧车站过来的，我……记不起自己叫什么。",
			INK_OFFER + "诺温：我就是诺温。记不起不要紧，先在格子底下画个记号，圆也好，横也好，随你顺手。",
			INK_PLAYER + "旁白：笔尖落下，纸上显出一个小小的墨圆。你还没来得及收手，墨色就像被纸背吸走了一样，从边上一点点退得干干净净。",
			INK_COMPARE + ("玩家：等等……站台那张告示也是字全褪了，可手摸上去还有笔痕。这里呢？" if _has_story_event(&"old_station_notice_board_optional") else "玩家：这墨水……是不是掺水了？"),
			INK_COMPARE + ("诺温：你摸摸看。你刚画的这个，连纸面都平了。" if _has_story_event(&"old_station_notice_board_optional") else "诺温：你看上一行。我早上写下的日期，连一笔也没淡。"),
			INK_REST + "旁白：你低头把笔往回放，笔尖在木槽边磕了两下，才勉强搁稳。",
			"诺温：……不用慌，不是你的手有问题。上回遇上这事的来客，第三天傍晚就认不出地上的影子是自己的了。",
			"玩家：后来他怎么样了？",
			"诺温：第六天早上去叫门，靠窗那张床已经空了。我记得床单折得很齐，可我现在连他是高是矮都想不起来。镇上把这样的人叫未登记者，我经手过的，大多没撑过七天。",
			"玩家：七天？可我连自己从哪儿来都不知道，上哪儿去找名字？",
			"诺温：先别急着往外找。不是你忘了自己，是这张纸不肯认你。前阵子镇上有封信，收信人的名字一天浅过一天，浅到最后，连写信的人自己都忘了寄给谁。",
			"玩家：那封信现在呢？",
			"诺温：锁在我抽屉里。每天开门前，我都把还能认出的字照着重抄一遍。",
			"玩家：……那我呢？明天早上一睁眼，你也把我忘了怎么办？",
			"诺温：先去东北边的药店找塞菈，让她看看你的脉和影子。柜台边我给你另留一张新纸，晚点回来再试一次。",
			"诺温：要是到时候还是留不住——至少今天，我替你记在我的本子上。格林从旧车站领回来一个人，浑身沾着雨气，两手空空。"
		])
	if is_complete(FLAG_CHAPTER1_LODGING_GRANTED):
		return _pack_lines(["诺温：沿主街往西，镇口北侧就是外勤记录员旧居。钥匙收好，晚上风大，门记得插上。"])
	if is_complete(FLAG_CHAPTER1_RETURNED_TO_LUKA):
		var report := [
			"玩家：露卡托我去林子里找她哥哥的痕迹。我在浅层捡到一只裂开的铜铃，碰到旁边那点光的时候，看见了两个孩子。",
			"诺温：看见？……你慢一点，说说他们当时在做什么。",
			"玩家：男孩把铃铛塞给了妹妹，说要是自己忘了回家的路，就让她摇响它。我把铃铛还给露卡，我只提了个头，她自己把后半句接上了。",
			"诺温：等一下。你连他们说的话都听清了？",
			"玩家：听得清清楚楚。妹妹问，要是连我也忘了呢？男孩说，那就多摇几下。",
			"诺温：……换作我，拿起一件有来历的旧物，顶多觉得胸口发紧。你刚才亲历的，是一整段完整的记忆。"
		]
		if not _has_story_event(&"norwen_second_sheet"):
			report.append_array(_second_sheet())
		report.append_array([
			"旁白：诺温合上登记簿，从抽屉里摸出一把黄铜钥匙，推到柜台外侧。",
			"诺温：镇口北侧有间外勤记录员旧居，空了一阵子。先借你暂住几晚——趁着脑子还清亮，今晚试着把今天的事写下来。",
			"玩家：要是写上去的字还是会消失呢？",
			"诺温：明早一样带过来。空着的纸，我也要看。"
		])
		return _pack_lines(report)
	if is_complete(FLAG_CHAPTER1_SEEN_MEMORY):
		return _pack_lines(["玩家：我在林子里捡到一只破铃铛，想先拿给露卡看看。", "诺温：应当的。等她看过了，你再回来仔细讲给我听。"])
	if is_complete(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED):
		return _pack_lines(["玩家：露卡请我去无名森林浅层找她哥哥的痕迹。", "诺温：只走浅层，别贪远。找不着就早点回来，别让门口等你的人又多一个。"])
	if is_complete(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE):
		if _has_story_event(&"norwen_second_sheet"):
			return _pack_lines(["诺温：我画的那个圆还在。纸我替你夹好了，明早再拿出来对照。"])
		var trial := _second_sheet()
		trial.append("诺温：早上开门的时候，门口就有个姑娘在等人。你出去要是顺路，瞧瞧她等到了没有。")
		return _pack_lines(trial)
	if is_complete(FLAG_CHAPTER1_VISITED_GENERAL_STORE):
		return _pack_lines(["玩家：贝恩借了我一盏旧灯，就是底子漏油。", "诺温：先往边上提提，离书架远点。西南角铁匠铺的玛洛手巧，找他敲一敲。"])
	if is_complete(FLAG_CHAPTER1_VISITED_APOTHECARY):
		return _pack_lines(["玩家：塞菈让我今晚拿灯再照一次影子。", "诺温：那得有盏像样的灯。主街西头的杂货铺还开着，去问问贝恩。"])
	return _pack_lines(["诺温：药店在东北边。出门往右，过了路灯往北拐就是。"])


func _get_luka_dialogue_lines(_fallback_lines: PackedStringArray) -> PackedStringArray:
	if is_complete(FLAG_CHAPTER1_RETURNED_TO_LUKA):
		return _pack_lines(["露卡：我想找块炭，把那句话写在杯子底下。明天早上洗杯子的时候，就能再读一遍。"])
	if is_complete(FLAG_CHAPTER1_SEEN_MEMORY):
		var exchange := [
			"玩家：林子里没见着人，只在浅层草底下翻出这个。你看看，认不认得？",
			"露卡：……铜铃？",
			"旁白：她接过去，握着那截发白的红绳轻轻晃了一下，又使了点劲晃了一下。铃身裂了口，什么声音也没发出来。",
			"露卡：坏了啊。……我好像见过，又好像没有。",
			"玩家：碰到它的时候，我看见两个孩子。男孩把铃铛塞给妹妹，他说——「我要是忘了回家的路……」",
			"露卡：「你就摇响它。」",
			"旁白：说完这句，她自己愣住了，指节一下捏紧了那只哑掉的铃。过了好一会儿，她才低头拿袖口一点点擦铃沿上的泥。",
			"露卡：他以前总嫌我摇得太吵，说我隔两条街都能把人招出来。",
			"玩家：……你想起来了？",
			"露卡：脸还是糊的，名字也抓不住。可那句话真不是我瞎编的，你也听见了，是不是？",
			"玩家：听见了。从今天起，有两个人记得。"
		]
		if _has_story_event(EVENT_FOREST_CAMP_REMNANTS):
			exchange.append_array([
				"玩家：往西边走一点，还有个冷透的火堆，边上扣着两只木碗。小的那只底下，刻着三道印子……",
				"露卡：长、短、长。",
				"旁白：她摊开掌心，拿食指在上面轻轻划了三下，嘴角终于松了一点。",
				"露卡：小时候我老爱把他的大碗端走，他就拿小刀在我的碗底刻了座山。他说，摸一摸，摸着山峰的那只就是你的。",
				"露卡：……那时候，他把我的那只也带在身边。"
			])
		return _pack_lines(exchange)
	if is_complete(FLAG_CHAPTER1_LUKA_REQUEST_ACCEPTED):
		if is_complete(FLAG_CHAPTER1_FOUND_BELL):
			return _pack_lines([
				"露卡：怎么了？你一路攥着拳头，是不是碰上什么事了？",
				"玩家：捡到一只裂开的铜铃。旁边草丛里还浮着一点微光，隔着这么远，我一闭眼都能晃见。",
				"露卡：先别松手。你还记得在林子哪儿捡的吗？",
				"玩家：记得，我这就回去再看一眼。",
				"露卡：好，我不走远，就在这儿等你。"
			])
		return _pack_lines(["露卡：顺着镇南那条土路一直往东就是林口。记得只走浅层，好吗？"])
	var known := is_complete(FLAG_CHAPTER1_MET_LUKA)
	if not is_complete(FLAG_CHAPTER1_TOWN_TOUR_COMPLETE):
		if known:
			return _pack_lines(["露卡：我再等一会儿。天还没全黑呢。"])
		return _pack_lines([
			"？？？：能稍微让一下吗？你挡着那条路口了。",
			"玩家：抱歉。你在等谁？",
			"？？？：等一个人。",
			"玩家：要是回头有人问起，我怎么称呼你？",
			"露卡：叫我露卡就行，镇上大家都这么叫。"
		])
	var opening := [
		"露卡：啊……又碰见你了。你手里提着灯，天还没暗透呢。",
		"玩家：刚请玛洛修好。对了，他托我给你带句话，叫你别一个人往林子里跑。"
	] if known else [
		"？？？：打扰一下……你是从东边林口过来的吗？",
		"玩家：不是，从西边车站来的。铁匠铺的玛洛托我给灰书馆门前等人的姑娘捎句话，说的是你？",
		"露卡：是我，我叫露卡。……是不是玛洛大叔又让你劝我别进林子？"
	]
	opening.append_array([
		"露卡：上回我不知怎么走到半道就糊涂了，回来才发现鞋都丢了一只，还是他帮我找着的。……你带着灯，待会儿要出镇吗？",
		"玩家：还没定。你一直站在这儿，等谁？",
		"露卡：我……大概是在等我哥哥。",
		"旁白：她说完这句，自己先不好意思地低下头，手指绞了一下衣角。",
		"露卡：听起来挺傻的吧，我连他长什么样、叫什么名都记不清了。可每天早上烧完水，我顺手就会倒两杯，端上桌的时候，还会把另一杯往对面推一推。",
		"玩家：……",
		"露卡：我只记得送他到过东南边的无名森林，他说只在浅层转一圈就回。我自己进去找过两回，可一走进树荫就忘了来干嘛的，回过神来人又站在镇口了。",
		"露卡：我知道这挺冒昧的，咱们也不熟……可你身上有灯，要是你方便，能不能帮我往浅层看一眼？不用找人，只要能证明他真去过那儿，随便什么都行。",
		"玩家：要是找了一圈，什么也没有呢？明早那杯水，你还倒吗？",
		"露卡：倒啊。……万一他就是走慢了呢。",
		"旁白：你垂眼看了一眼手里的油灯，灯柄上那张写着「西站拾得」的纸签翘起了一角，你伸拇指把它按平了。",
		"玩家：我去看看。顺着南边哪条路走？",
		"露卡：沿着镇南那条土路一直往东就是林口。真的谢谢你……要是觉得不对劲就立刻回头，别为了帮我把自己也绕进去。"
	])
	return _pack_lines(opening)


func _get_forest_broken_sign_lines() -> PackedStringArray:
	return _pack_lines([
		"调查：木牌从中间折断了，漆面剥落得只剩半行字。",
		"玩家：无名森林……箭头还指着东边，顺着走吧。"
	])


func _get_forest_camp_lines() -> PackedStringArray:
	return _pack_lines([
		"调查：火堆早就冷透了，灰堆旁边倒扣着两只木碗，一大一小。",
		"玩家：小碗底下刻着三道印子——长、短、长。"
	])


func _get_bell_shard_lines() -> PackedStringArray:
	return _pack_lines([
		"调查：你把油灯放低。草叶的影子挪开，湿泥里露出一截褪色的红绳。轻轻一拉，带出一只裂了口的铜铃。",
		"玩家：晃不动了，哑的。",
		"调查：东边草丛里浮起一点微光，正随着你手里的铃铛忽明忽暗。"
	])


func _get_memory_shard_lines() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_FOUND_BELL):
		return _pack_lines(["调查：一丝微弱的光从指缝间溜走，飘向西边的草丛深处。"])
	if is_complete(FLAG_CHAPTER1_SEEN_MEMORY):
		return _pack_lines(["调查：草叶上只剩几颗冰凉的露水，刚才那点光已经散尽了。"])
	return _memory_lines()


func replay_bell_memory() -> PackedStringArray:
	if not is_complete(FLAG_CHAPTER1_SEEN_MEMORY) or not _has_story_event(EVENT_FIRST_MEMORY_SHARD):
		return PackedStringArray()
	return _memory_lines()


func _memory_lines() -> PackedStringArray:
	return _pack_lines([
		"男孩：拿着。",
		"女孩：可这是你的铃铛。",
		"男孩：现在是我们的了。我要是忘了回家的路，你就摇响它。",
		"女孩：你说你从来不迷路的。",
		"男孩：我是不会，林子会。昨天那棵大树还在河这边呢。",
		"女孩：那你要是连我也忘了呢？",
		"男孩：那就多摇几下。",
		"女孩：可你每次都嫌我吵。",
		"男孩：那你就摇到我喊你停为止。"
	])


func _pack_lines(lines: Array) -> PackedStringArray:
	var packed := PackedStringArray()
	for line in lines:
		packed.append(String(line))
	return packed
