extends CharacterBody2D

# For what shows on the player (hurt_fx.gd).
signal bitten(from: Vector2)
signal died # where the player still stands
signal cameBack # to a checkpoint

@onready var sfx_burning = $sfxBurning
@onready var sfx_dash = $sfxDash
@onready var a_2d_grab = $a2dGrab
@onready var cs_grab = $a2dGrab/csGrab
@onready var sfx_hit = $sfxHit

const LightMeter = preload("res://Scenes/light_meter.gd")
const SPEED = 300.0
const JUMP_VELOCITY = -550.0
const DASH_SPEED = 1500
# Seven physics ticks, as long as a dash has always lasted at 60 frames a second.
const DASH_SECONDS = 0.11
# What the cooldowns and the light count in a second of play. The bars in
# ctrl_ui.tscn go up to the same DASH_READY and JUMP_READY.
const DASH_READY = 100.0
const JUMP_READY = 35.0
const COOLDOWN_RATE = 60.0
const BURN_RATE = 60.0 # in the brightest light; less in a dimmer one
const HEAL_RATE = 60.0
# Areas meet a pixel out of line (world.gd): where a wall goes on from one to the
# other, its lower part sticks out by that much. Less than this is no floor.
const LEDGE = 1.5

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var push_force = 250
var isLit = false
# How bright the player's spot is, 0 to 1, as of the last physics tick.
var luminance = 0.0

var isDashing = false
var dashLeft = 0.0
var maxDashes = Stats.newGame
var dashes = maxDashes
var dashCD = DASH_READY
var jumpCD = JUMP_READY

var maxJumps = Stats.newGame + 1
var jumps = maxJumps

var isGrabbing = false
var grabbedObject = null

var dashDirection = Vector2()

var health = 100
var maxHealth = 100

var knockbackPower = 1600

var facing = 1

# The left stick leaned down: how far, and how far back before it counts again.
const STICK_DOWN = 0.5
const STICK_REARM = 0.3
var stickDevice = 0
var stickIsDown = false

# Just back from the pause menu: a press from this very moment was for the menu.
var backThisTick = false

func _ready() -> void:
	# True, as it is by default, makes a floor of the wall for a player who pushes
	# against it as the floor under them goes (a platform, a box): they hang there,
	# sinking a pixel a tick, with every jump back, for as long as they push.
	floor_block_on_wall = false

# Told in the same physics tick it burns in, so it is always the light of where
# the player stands, and nothing is read while the game is paused.
func readLight() -> void:
	luminance = lightAt(global_position)
	isLit = luminance > 0.5

func lightAt(spot: Vector2) -> float:
	return LightMeter.luminanceAt(get_tree(), spot)

func coolDown(delta):
	if dashCD < DASH_READY:
		dashCD = minf(dashCD + COOLDOWN_RATE * delta, DASH_READY)
		Stats.dashCd.emit(dashCD)
	if jumpCD < JUMP_READY:
		jumpCD = minf(jumpCD + COOLDOWN_RATE * delta, JUMP_READY)
		Stats.jumpCd.emit(jumpCD)

func burnOrHeal(delta):
	if isLit:
		#maybe take more damage from brightness
		getHurt(BURN_RATE * luminance * delta)
	elif health < maxHealth:
		heal(HEAL_RATE * delta)

func upgradeMaxHealth():
	maxHealth += 50
	Stats.emit_signal("setMaxHealth", maxHealth)

func heal(v):
	sfx_burning.stop()
	health += v
	if health > maxHealth:
		health = maxHealth
	Stats.emit_signal("healthChanged", health)

func getHurt(value):
	if !sfx_burning.playing:
		sfx_burning.play()
	health -= value
	Stats.emit_signal("healthChanged", health)
	if health <= 0:
		die()

func playerGetHit(d, eV = Vector2(0,0)):
	sfx_hit.play()
	health -= d
	Stats.healthChanged.emit(health)
	bitten.emit(eV)
	knockback(eV)
	if health <= 0:
		die()

func knockback(eGPos):
	var kbPos = eGPos.direction_to(self.global_position)
	velocity = Vector2(kbPos.x * knockbackPower, kbPos.y * (knockbackPower / 4))
	move_and_slide()

func die():
	sfx_hit.play()
	health = maxHealth
	sfx_burning.stop()
	Stats.healthChanged.emit(health)
	died.emit()
	Stats.death.emit()
	#queue_free()

func _physics_process(delta):
	var takesPresses = !backThisTick
	backThisTick = false
	if stickPushedDown() && is_on_floor():
		fallThrough()

	# Add the gravity.
	if not is_on_floor() && !isDashing:
		velocity.y += gravity * delta
	elif is_on_floor():
		dashes = maxDashes
		jumps = maxJumps

	# Handle jump.
	if takesPresses && Input.is_action_just_pressed("jump") && jumps > 0 && jumpCD >= JUMP_READY:
		jumpCD = 0
		jumps -= 1
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	# A stick counts as a d-pad: full speed, never a fraction, so jumps and dashes
	# reach as far as on the keyboard (whose axis is already -1, 0 or 1).
	var direction = signf(Input.get_axis("left", "right"))
	if direction && !isDashing:
		flip(direction)
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		
	# Handle dash.
	if takesPresses && Input.is_action_just_pressed("dash") && !isDashing && dashes > 0 && direction != 0 && dashCD >= DASH_READY:
		dashCD = 0
		dashes -= 1
		health -= 25
		if health <= 0:
			health = 1
		Stats.healthChanged.emit(health)
		sfx_dash.play()
		isDashing = true
		dashDirection = Vector2(direction, signf(Input.get_axis("up", "down")))
		dashLeft = DASH_SECONDS

	if isDashing:
		velocity.x = dashDirection.x * DASH_SPEED
		velocity.y = dashDirection.y * (DASH_SPEED / 2)

	move_and_slide()
	
	for i in get_slide_collision_count():
		var c = get_slide_collision(i)
		if c.get_collider() is RigidBody2D:
			c.get_collider().apply_central_impulse(-c.get_normal() * push_force)

	slipOffLedge()

	if isDashing:
		dashLeft -= delta
		if dashLeft <= 0:
			endDash()
	coolDown(delta)
	readLight()
	burnOrHeal(delta)

# A ledge that thin, sticking out of a wall, held the player up in mid-air: past it.
func slipOffLedge() -> void:
	if !is_on_floor() || isDashing:
		return
	for side: float in [-1.0, 1.0]:
		var away := Vector2(-side * LEDGE, 0)
		var there := global_transform.translated(away)
		if test_move(global_transform, -away) && !test_move(global_transform, away) && !test_move(there, Vector2.DOWN * 2):
			position += away + Vector2.DOWN
			return

#Fall through one way platform
func fallThrough() -> void:
	position.y += 1

# Whether the stick has just been pushed down, more down than sideways: once
# per push. Its events come one per axis and keep coming while it is held, so
# acting on them (as _input does for keys and the d-pad) would drop a player
# who walks with the stick a little low, again and again.
func stickPushedDown() -> bool:
	var stick := Vector2(Input.get_joy_axis(stickDevice, JOY_AXIS_LEFT_X), Input.get_joy_axis(stickDevice, JOY_AXIS_LEFT_Y))
	if stickIsDown:
		stickIsDown = stick.y > STICK_REARM
		return false
	stickIsDown = stick.y > STICK_DOWN && stick.y > absf(stick.x)
	return stickIsDown

func _input(event):
	if event is InputEventJoypadMotion:
		# A push, not the drift of another pad lying on the desk.
		if (event.axis == JOY_AXIS_LEFT_X || event.axis == JOY_AXIS_LEFT_Y) && absf(event.axis_value) > STICK_DOWN:
			stickDevice = event.device
	elif(event.is_action_pressed("down") && is_on_floor()):
		fallThrough()
	if event.is_action_pressed("grab"):
		cs_grab.set_deferred("disabled", false)
	# A trigger brushed while another grab button is held lets go of nothing.
	if event.is_action_released("grab") && !(event is InputEventJoypadMotion && Input.is_action_pressed("grab")):
		letGo()

func letGo() -> void:
	cs_grab.set_deferred("disabled", true)
	isGrabbing = false
	if grabbedObject != null: grabbedObject.released()
	grabbedObject = null

func _notification(what):
	if what == NOTIFICATION_UNPAUSED && is_node_ready():
		backFromPause()

# No input reached the player while the game was paused, and what was pressed
# then was for the menu: it must not jump, dash, grab or drop through a platform.
func backFromPause() -> void:
	backThisTick = true
	# Let go of in the menu; or pressed just now, B closing it.
	if !Input.is_action_pressed("grab") || Input.is_action_just_pressed("grab"):
		letGo()
	# A stick still down from choosing a row has to come back up first.
	if Prompts.padId >= 0:
		stickDevice = Prompts.padId
	stickIsDown = true

func endDash():
	if !is_on_floor(): velocity = Vector2(0,0)
	isDashing = false

func set_camera_limits(tilemap, playerCamera, globalPosition):
	#return
	var map_limits = tilemap.get_used_rect()
	var map_cellsize = tilemap.tile_set.tile_size
	playerCamera.limit_left = map_limits.position.x * map_cellsize.x + globalPosition.x
	playerCamera.limit_right = map_limits.end.x * map_cellsize.x + globalPosition.x
	playerCamera.limit_top = map_limits.position.y * map_cellsize.y + globalPosition.y
	playerCamera.limit_bottom = map_limits.end.y * map_cellsize.y + globalPosition.y

func flip(dir):
	if facing != dir:
		facing = dir
		scale.x *= -1

func _on_a_2d_grab_body_entered(body):
	if body is RigidBody2D && grabbedObject == null:
		body.grabbed(self)
		grabbedObject = body
		return

func dashPowerUp():
	maxDashes += 1

func jumpPowerUp():
	maxJumps += 1

func respawn(v):
	global_position = v
	# Nothing of the way they died: no fall, knockback or dash goes on from there.
	velocity = Vector2.ZERO
	isDashing = false
	isLit = false
	luminance = 0.0
	cameBack.emit()
