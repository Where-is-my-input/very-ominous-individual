extends Control
## What shows in play: health, and the jump and the dash that get ready again. The
## dash shows from when the player has it.

const InkSymbol := preload("res://Scenes/ink_symbol.gd")

@onready var pb_health: Range = $pbHealth
@onready var pb_dash_cd: InkSymbol = $pbDashCD
@onready var pb_jump_cd: InkSymbol = $pbJumpCD
@onready var player := owner as CharacterBody2D

func _ready() -> void:
	Stats.healthChanged.connect(update)
	Stats.setMaxHealth.connect(setMaxValue)
	Stats.dashCd.connect(updateDash)
	Stats.jumpCd.connect(updateJump)
	_process(0.0)

func _process(_delta: float) -> void:
	if player == null:
		return
	pb_jump_cd.count(player.jumps, player.maxJumps)
	pb_dash_cd.count(player.dashes, player.maxDashes)
	pb_dash_cd.visible = player.maxDashes > 0

func update(v: float) -> void:
	pb_health.value = v

func setMaxValue(v: float) -> void:
	pb_health.max_value = v

func updateDash(v: float) -> void:
	pb_dash_cd.value = v

func updateJump(v: float) -> void:
	pb_jump_cd.value = v
