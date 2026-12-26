extends RefCounted
# Sitting down: in the armchair, at the desk, before the easel. You walk to the front of the seat, turn, and lower yourself into it
# (glideToSeat in logic.mjs); seated you turn your head, and a step in any direction stands you up again.
const BOXES := {"chair": AABB(Vector3(0.88, 0, -1.80), Vector3(1.35, 1.06, 1.33)), "desk": AABB(Vector3(-0.79, 0, -1.41), Vector3(0.54, 0.88, 0.47)), "easel": AABB(Vector3(0.83, 0, 0.96), Vector3(0.44, 0.90, 0.44))}
const NAMES := {"chair": "The armchair", "desk": "The chair at the desk", "easel": "The painter's chair"}
var logic
var seat := ""                         # where you sit; "" on your feet
var going := {}                        # on your way into one, or out of it
var now := 0.0                         # milliseconds, as the logic counts them

func _init(l) -> void: logic = l
func busy() -> bool: return seat != "" or not going.is_empty()
func taken() -> String: return going.get("seat", seat)             # (Bagira leaves it to you)

func met(from: Vector3, way: Vector3) -> String:
	var best := ""
	var near := 2.4
	for n in BOXES:
		var hit = BOXES[n].intersects_ray(from, way)
		if hit != null and from.distance_to(hit) < near:
			near = from.distance_to(hit)
			best = n
	return best

func sit(n: String, me: Dictionary, her: Dictionary) -> void:
	if busy(): return
	going = logic.glideToSeat(me, logic.SEATS[n], now)
	going.seat = n
	if her.place and logic.CAT_PLACES[her.place].get("seat") == n:       # (she is on it: you stand before it a moment, and she gets off)
		going.dur += 900
		going.turn += 900
		her.hurry = true

var rolled := 0.0                      # how far the chair at the desk has rolled out, 0 .. 1
func out(dt: float) -> float:
	var to := 1.0 if taken() == "desk" else 0.0
	if rolled != to:
		rolled = move_toward(rolled, to, dt / 0.56)
		logic.setDeskChair(smoothstep(0.0, 1.0, rolled))
	return smoothstep(0.0, 1.0, rolled)

func rise(me: Dictionary) -> void:
	if seat == "": return
	going = logic.glideUp(me, logic.SEATS[seat], now)
	going.down = me.get("sit", 0.0)
	seat = ""

# one moment of it; whether your feet are not your own
func live(dt: float, me: Dictionary, step: bool) -> bool:
	now += dt * 1000.0
	if seat != "":
		if step: rise(me)
		return true
	if going.is_empty(): return false
	var there: bool = logic.glideStep(me, going, now)
	if going.has("seat"): me.sit = logic.SEATS[going.seat].drop * going.sitK
	else: me.sit = going.down * (1.0 - minf(1.0, (now - going.t0) / going.dur))
	if there:
		if going.has("seat"):
			seat = going.seat
			me.seatYaw = logic.SEATS[seat].yaw
		else:
			me.sit = 0.0
			me.erase("seatYaw")
		going = {}
	return true
