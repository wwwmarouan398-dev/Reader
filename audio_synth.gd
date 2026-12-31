extends RefCounted

var player: AudioStreamPlayer
var muted = false
var clock = 0.0
var low_l = 0.0
var low_r = 0.0
var flip_env = 0.0
var flip_bp = 0.0
var thud_env = 0.0
var rng = RandomNumberGenerator.new()

func build(parent: Node):
	rng.seed = 2026
	player = AudioStreamPlayer.new()
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = 0.18
	player.stream = gen
	player.volume_db = -3.0
	parent.add_child(player)
	player.play()

func play_page_flip(strength: float = 1.0):
	if not muted:
		flip_env = clamp(0.45 * strength, 0.15, 0.65)

func play_cover_thud():
	if not muted:
		thud_env = 0.45

func set_muted(m: bool):
	muted = m

func update():
	if player == null or not player.playing:
		return
	var pb = player.get_stream_playback()
	if pb == null:
		return
	var avail = pb.get_frames_available()
	for i in avail:
		clock += 1.0 / 22050.0
		if muted:
			pb.push_frame(Vector2.ZERO)
			continue
		var nl = rng.randf_range(-1.0, 1.0)
		var nr = rng.randf_range(-1.0, 1.0)
		low_l += 0.032 * (nl - low_l)
		low_r += 0.028 * (nr - low_r)
		var gust_l = 0.20 + 0.13 * sin(clock * 0.42) + 0.06 * sin(clock * 1.13 + 0.8)
		var gust_r = 0.20 + 0.13 * sin(clock * 0.39 + 0.6) + 0.05 * sin(clock * 1.05)
		var sl = low_l * gust_l
		var sr = low_r * gust_r
		if flip_env > 0.002:
			var white = rng.randf_range(-1.0, 1.0)
			flip_bp += 0.28 * (white - flip_bp)
			var paper = (white - flip_bp) * flip_env * 0.55
			sl += paper
			sr += paper * 0.92
			flip_env *= 0.99932
		if thud_env > 0.002:
			var thud = sin(clock * 460.0) * thud_env * 0.32
			sl += thud
			sr += thud
			thud_env *= 0.9991
		pb.push_frame(Vector2(clamp(sl, -0.8, 0.8), clamp(sr, -0.8, 0.8)))
