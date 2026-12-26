extends RefCounted
# What can be opened in the room, as Room view has it: its places are TARGETS in logic.mjs, and its menus open in the Shelf.
const NAMES := {"shelves": "Parallel Shelf", "mine": "Your Shelf", "yours": "Reading Shelf", "desk": "Desk", "pc": "Get books", "wiki": "Parallel Wiki", "node": "System", "painting": "Farewell to Westphalia",
	"easel": "Paint station", "canvases": "The collection", "walkman": "Audiobooks", "artwork": "Share your art", "liked": "The most liked picture", "requests": "Requests", "delivery": "The hatch",
	"contributors": "Contributors", "privacy": "Privacy switch", "mixnet": "Private P2P downloads", "weblink": "Private downloads from the web"}
const DOES := {"privacy": "Switch it", "mixnet": "What it is", "weblink": "What it is", "easel": "Paint", "artwork": "Share"}
const LISTS := {"parallel": "shelves", "yours": "mine", "reading": "yours", "liked": "yours"}      # the case a book stands in
const ELSEWHERE := {"darts": "Darts\nWalk up to the line to play", "hoop": "Bagira's hoop\nHer ball is on the floor by the door", "party": "Party switch\nIn Room view for now", "rakija": "Rakija\nIn Room view for now"}
var logic
func _init(l) -> void: logic = l

# the smallest thing on your way within reach: its name, and how big it is (what you can sit on is weighed against it)
func met(from: Vector3, way: Vector3, reach := 3.2) -> Array:
	var best := ""
	var least := INF
	for t in logic.TARGETS:
		if t[0] == "cat" or t.size() > 4 and t[4]: continue
		var b: Array = t[2]
		var near := -INF
		var far := INF
		for k in 3:
			if absf(way[k]) < 1e-9:
				if from[k] < b[k] or from[k] > b[k + 3]: far = -INF
				continue
			var p: float = (b[k] - from[k]) / way[k]
			var q: float = (b[k + 3] - from[k]) / way[k]
			near = maxf(near, minf(p, q))
			far = minf(far, maxf(p, q))
		var big: float = (b[3] - b[0]) * (b[4] - b[1]) * (b[5] - b[2])
		if near <= far and far > 0.0 and near < maxf(reach, t[3] if t.size() > 3 and t[3] else 0.0) and big < least:
			least = big
			best = t[0]
	return [best, least]

func words(n: String) -> String:
	return ELSEWHERE[n] if ELSEWHERE.has(n) else "%s\n[E] %s" % [NAMES[n], DOES.get(n, "Open")]
