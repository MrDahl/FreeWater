extends RefCounted

enum Phase { IDLE, AIM, FLIGHT, WAITING, BITE, FIGHT }
enum Result { NONE, MISSED, BROKEN, LANDED }

var phase := Phase.IDLE
var clock := 0.0
var remaining := 0.0
var tension := 0.0
var pulling := false
var distance := 0.0
var start_distance := 0.0
var origin := Vector3.ZERO
var direction := Vector3.FORWARD
var float_pos := Vector3.ZERO
var strength := 1.0

func reset():
	phase = Phase.IDLE
	clock = 0.0
	tension = 0.0
	pulling = false

func aim(point: Vector3):
	reset()
	origin = point
	phase = Phase.AIM

func launch(point: Vector3, delay: float):
	if phase != Phase.AIM:
		return
	direction = origin.direction_to(point)
	distance = origin.distance_to(point)
	start_distance = distance
	remaining = delay
	phase = Phase.FLIGHT
	clock = 0
	float_pos = origin + Vector3.UP * 1.5

func hook(power: float):
	if phase != Phase.BITE:
		return
	phase = Phase.FIGHT
	clock = 0
	strength = power
	tension = 0.22
	pulling = false

func surge() -> bool:
	return fmod(clock, 3.6) > 2.45

func tick(dt: float, held: bool) -> int:
	clock += dt
	match phase:
		Phase.FLIGHT:
			var u := minf(clock / 0.68, 1.0)
			float_pos = origin + direction * distance * u + Vector3.UP * (1.5 * (1-u) + 10*u*(1-u))
			if u >= 1:
				phase = Phase.WAITING
				clock = 0
		Phase.WAITING:
			remaining -= dt
			float_pos.y = sin(clock*4.0)*0.065
			if remaining <= 0:
				phase = Phase.BITE
				clock = 0
		Phase.BITE:
			float_pos.y = -0.15 + sin(clock*18)*0.12
			if clock >= 4:
				reset()
				return Result.MISSED
		Phase.FIGHT:
			pulling = held
			var strain := (0.65 if surge() else 0.27) * strength
			tension = clampf(tension + dt * (strain if held else -0.61), 0.0, 1.0)
			if tension >= 1:
				reset()
				return Result.BROKEN
			var speed := (1.0 if surge() else 2.25) / strength
			distance = minf(start_distance, distance + dt * (-speed if held else 0.26))
			var sway := sin(clock*2.7)*0.095
			float_pos = origin + direction.rotated(Vector3.UP,sway)*distance
			if distance <= 1.25:
				reset()
				return Result.LANDED
	return Result.NONE
