extends Node3D

var _anim: AnimationPlayer
var _names: PackedStringArray
var _index := 0
var _clock := 0.0


func _ready() -> void:
	_anim = _find(self)
	if _anim:
		_names = _anim.get_animation_list()
		_play_next()


func _process(delta: float) -> void:
	_clock += delta
	if _clock > 2.0: _play_next()


func _play_next() -> void:
	if _names.is_empty(): return
	_clock=0.0; _anim.play(_names[_index],.15); print("ANIMATION_QA ",_names[_index]); _index=(_index+1)%_names.size()


func _find(node:Node)->AnimationPlayer:
	if node is AnimationPlayer:return node
	for child in node.get_children():
		var found:=_find(child)
		if found:return found
	return null
