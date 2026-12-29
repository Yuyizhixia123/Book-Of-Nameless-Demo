extends Node2D

# Grip points in sprite pixels relative to the foot anchor. The left cycle
# mirrors the right with opposite leading foot and a half-pixel mirror axis.
const IDLE_HAND := {
	&"down": Vector2(8, -14), &"up": Vector2(-8, -14),
	&"right": Vector2(-1, -14), &"left": Vector2(0, -14),
}
const HANDS := {
	&"walk_down": [Vector2(5, -16), Vector2(7, -15), Vector2(8, -15), Vector2(9, -16), Vector2(8, -16), Vector2(7, -15), Vector2(6, -15), Vector2(5, -16)],
	&"walk_right": [Vector2(-7, -15), Vector2(-6, -15), Vector2(-2, -15), Vector2(2, -15), Vector2(5, -16), Vector2(4, -15), Vector2(1, -15), Vector2(-3, -15)],
	&"walk_up": [Vector2(-10, -15), Vector2(-11, -14), Vector2(-11, -14), Vector2(-10, -15), Vector2(-8, -15), Vector2(-8, -14), Vector2(-9, -14), Vector2(-9, -15)],
	&"run_down": [Vector2(3, -22), Vector2(5, -20), Vector2(7, -18), Vector2(9, -18), Vector2(7, -18), Vector2(6, -16), Vector2(6, -17), Vector2(4, -21)],
	&"run_right": [Vector2(-7, -16), Vector2(-4, -14), Vector2(2, -16), Vector2(6, -21), Vector2(8, -23), Vector2(7, -21), Vector2(4, -18), Vector2(-1, -17)],
	&"run_up": [Vector2(-7, -20), Vector2(-8, -19), Vector2(-9, -18), Vector2(-10, -19), Vector2(-9, -18), Vector2(-8, -16), Vector2(-8, -16), Vector2(-7, -20)],
}

const OilLamp := preload("res://scenes/interiors/OldOilLamp.tscn")
var _body: Node2D
var _light: Sprite2D
var _clock := 0.
var _at_anvil := false


func _ready() -> void:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.,.12,.48,1.])
	falloff.colors = PackedColorArray([Color("ffe599a0"),Color("ffb44851"),Color("db87301a"),Color("a7401000")])
	var light := GradientTexture2D.new()
	light.width = 192
	light.height = 192
	light.gradient = falloff
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(.5,.5)
	light.fill_to = Vector2(1.,.5)
	_light = Sprite2D.new()
	_light.texture = light
	_light.position.y = 13.0
	_light.scale = Vector2(3.6,2.75)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	add_child(_light)
	StoryState.flag_changed.connect(_sync)
	StoryState.story_reset.connect(_sync)
	StoryState.debug_checkpoint_applied.connect(_sync)
	_sync()


func _sync(_key = null, _value = null) -> void:
	var repaired := StoryState.is_complete(&"chapter1_visited_blacksmith")
	visible = (repaired or StoryState.is_complete(&"chapter1_visited_general_store")) and not StoryState.is_complete(&"chapter1_complete")
	_light.visible = visible and repaired
	if visible and not _body:
		_body = OilLamp.instantiate()
		add_child(_body)
	if visible:
		_body.lit = repaired
		align_grip()
	set_process(visible)


func _process(delta: float) -> void:
	if _light.visible:
		_clock += delta
		_light.modulate.a = .81+.052*sin(6.7*_clock)+.036*sin(13.8*_clock)
	align_grip()


func align_grip() -> void:
	# A change of player facing also calls this while Marlow holds the lamp.
	if _at_anvil:
		return
	var actor := get_parent()
	var facing: StringName = actor.last_direction_name
	var sprite: AnimatedSprite2D = actor.animated_sprite
	var hand: Vector2
	if String(sprite.animation).begins_with("idle"):
		hand = IDLE_HAND[facing]
		if sprite.frame == 2:
			hand.y -= 1
	elif facing == &"left":
		var key := &"run_right" if sprite.animation == &"run_left" else &"walk_right"
		hand = HANDS[key][(sprite.frame + 4) % 8]
		hand.x = -hand.x - 1
	else:
		hand = HANDS[sprite.animation][sprite.frame]
	position = hand * sprite.scale + Vector2(0, 26) * scale
	show_behind_parent = actor.last_direction_name == &"up"


# The repair uses the real lamp. Only the conversation can preview the
# straightened rim and flame before the item and story flags change.
func show_repair(grip: Vector2, straight: bool, burning: bool, sway := 0.) -> void:
	_at_anvil = true
	z_index = 2
	show_behind_parent = false
	global_position = grip + Vector2(0,26) * global_scale
	_body.repair_pose(straight, burning, sway)
	_light.visible = burning
	if burning:
		_light.modulate.a = .82 - .41 * absf(sway)


func walk_from_repair(offset: Vector2) -> void:
	_at_anvil = false
	z_index = 0
	_body.repair_pose(true, true, 0.)
	_light.visible = true
	align_grip()
	position += offset


func resume_grip() -> void:
	_at_anvil = false
	z_index = 0
	_body.repair_pose(false, false, 0.)
	_sync()
