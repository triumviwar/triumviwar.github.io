class_name LadderClient
extends Node
## The game's side of the ladder service (tools/ladder/ladder.mjs, docs/online_ranked.md): sign in, the queue, the
## match found, results and the leaderboard, over plain HTTPS (JSON). One request at a time per call; each answer goes
## to its callback as a Dictionary (an error as {"error": text, "code": http code}).

var base := ""
var token := ""
var me := {}                     # the last profile the ladder sent (rating, games, placement, rank, season)


static func make(parent: Node, url: String) -> LadderClient:
	var c := LadderClient.new()
	c.base = url.strip_edges().rstrip("/")
	c.name = "LadderClient"
	parent.add_child(c)
	return c


func call_api(method: int, path: String, body, done: Callable) -> void:
	var h := HTTPRequest.new()
	h.timeout = 12.0
	add_child(h)
	var headers := ["Content-Type: application/json"]
	if token != "":
		headers.append("Authorization: Bearer " + token)
	h.request_completed.connect(func(res: int, code: int, _hd: PackedStringArray, raw: PackedByteArray) -> void:
		h.queue_free()
		var d = JSON.parse_string(raw.get_string_from_utf8()) if raw.size() > 0 else {}
		if res != HTTPRequest.RESULT_SUCCESS:
			done.call({"error": "Can't reach the ranked server.", "code": 0})
			return
		if not (d is Dictionary):
			d = {}
		if code >= 400:
			d["code"] = code
			if not d.has("error"):
				d["error"] = "The ranked server said no (%d)." % code
		done.call(d))
	var err := h.request(base + path, headers, method, "" if body == null else JSON.stringify(body))
	if err != OK:
		h.queue_free()
		done.call({"error": "Can't reach the ranked server.", "code": 0})


func login(done: Callable) -> void:
	Identity.login_body(func(b: Dictionary) -> void:
		if b.has("error"):
			done.call(b)
			return
		call_api(HTTPClient.METHOD_POST, "/login", b, func(d: Dictionary) -> void:
			Identity.done_with_ticket()       # (read by the ladder, or refused: Steam may let it go)
			if d.has("token"):
				token = String(d["token"])
				me = d
			done.call(d)))


func profile(done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/me", null, func(d: Dictionary) -> void:
		if not d.has("error"):
			me = d
		done.call(d))


func queue(faction: String, region: String, done: Callable, wide := true) -> void:
	call_api(HTTPClient.METHOD_POST, "/queue", {"faction": faction, "region": region, "wide": wide,
		"version": String(ProjectSettings.get_setting("application/config/version", "dev"))}, done)


func poll(done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/queue", null, done)


func cancel(done: Callable) -> void:
	call_api(HTTPClient.METHOD_DELETE, "/queue", null, done)


func match_result(id: String, done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/match/" + id, null, done)


func leaderboard(faction: String, done: Callable, season := 0) -> void:
	var q: Array = []
	if faction != "":
		q.append("faction=" + faction)
	if season > 0:
		q.append("season=%d" % season)
	call_api(HTTPClient.METHOD_GET, "/leaderboard" + ("?" + "&".join(q) if not q.is_empty() else ""), null, done)


## The seasons, newest first, with this player's record in each ({"seasons": [{id, name, start, ends, current, you}]}).
func seasons(done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/seasons", null, done)


## REJOIN: our match still being played -> {"state": "found", match, seat, ticket, relay, room} (a fresh ticket), or
## {"state": "none"} (it is over, or never was).
func rejoin(done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/rejoin", null, done)


## REPORT A PLAYER: the other player of one of our matches. reason: cheating, abuse, afk, smurf, other.
func report(match_id: String, reason: String, text: String, done: Callable) -> void:
	call_api(HTTPClient.METHOD_POST, "/report", {"match": match_id, "reason": reason, "text": text.left(500)}, done)


## The regions this ladder takes ({"regions": [{id, label, ping}]}; ping: an address to time).
func regions(done: Callable) -> void:
	call_api(HTTPClient.METHOD_GET, "/regions", null, done)


## How far away a region's server is: the quickest of `tries` small requests to its ping address, in msec (-1: no
## answer). A whole request (with its connection) counts, so it reads a little higher than a game's ping: it is for
## comparing the regions with each other.
func ping_url(url: String, done: Callable, tries := 3) -> void:
	if url == "":
		done.call(-1)
		return
	var best := [-1]
	var left := [tries]
	var once := [Callable()]
	once[0] = func() -> void:
		var h := HTTPRequest.new()
		h.timeout = 4.0
		add_child(h)
		var t0 := Time.get_ticks_msec()
		h.request_completed.connect(func(res: int, code: int, _hd: PackedStringArray, _raw: PackedByteArray) -> void:
			h.queue_free()
			if res == HTTPRequest.RESULT_SUCCESS and code == 200:
				var ms := Time.get_ticks_msec() - t0
				best[0] = ms if best[0] < 0 else mini(best[0], ms)
			left[0] -= 1
			if left[0] > 0:
				once[0].call()
			else:
				done.call(best[0]))
		if h.request(url) != OK:
			h.queue_free()
			done.call(best[0])
	once[0].call()
