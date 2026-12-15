class_name Sfx
extends Node
## 효과음 전부를 시작 시 코드로 합성한다 (외부 파일 없음).
## 16비트 모노 22050Hz AudioStreamWAV. 노이즈는 시드 고정 RNG.

const RATE: int = 22050
const POOL_SIZE: int = 8
const CROWD_DB_MIN: float = -18.0
const CROWD_DB_MAX: float = -6.0
const CROWD_SMOOTH: float = 2.5  # 관중 볼륨 추종 속도 (1/초)
const TAU_F: float = TAU

var streams: Dictionary = {}  # String -> AudioStreamWAV
var build_time_ms: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _crowd: AudioStreamPlayer
var _crowd_target_db: float = CROWD_DB_MIN
var _crowd_db: float = CROWD_DB_MIN


func _ready() -> void:
	var t0: int = Time.get_ticks_usec()
	_rng.seed = 19980610
	_build_all()
	build_time_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	for i: int in POOL_SIZE:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_crowd = AudioStreamPlayer.new()
	_crowd.stream = streams["crowd_loop"]
	_crowd.volume_db = _crowd_db
	add_child(_crowd)


func _process(delta: float) -> void:
	if _crowd == null or not _crowd.playing:
		return
	# 목표 dB로 부드럽게 수렴
	var k: float = 1.0 - exp(-CROWD_SMOOTH * delta)
	_crowd_db += (_crowd_target_db - _crowd_db) * k
	_crowd.volume_db = _crowd_db


## 효과음 재생 (라운드로빈). 모르는 이름은 무시.
func play(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not streams.has(sound_name) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = streams[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = maxf(pitch, 0.01)
	p.play()


func start_crowd() -> void:
	if _crowd != null and not _crowd.playing:
		_crowd.volume_db = _crowd_db
		_crowd.play()


## 0..1 → 관중 루프 -18..-6 dB
func set_crowd_excitement(x: float) -> void:
	_crowd_target_db = lerpf(CROWD_DB_MIN, CROWD_DB_MAX, clampf(x, 0.0, 1.0))


# ---------------------------------------------------------------- 합성

func _build_all() -> void:
	streams["kick"] = _to_stream(_gen_kick(0.12, 90.0, 80.0, 30.0, 0.35), 0.7)
	streams["kick_hard"] = _to_stream(_gen_kick(0.18, 60.0, 140.0, 18.0, 0.6), 0.95)
	streams["whistle"] = _to_stream(_gen_whistles([0.35]), 0.8)
	streams["whistle_long"] = _to_stream(_gen_whistles([0.9]), 0.8)
	streams["whistle_end"] = _to_stream(_gen_whistles([0.25, 0.25, 0.9]), 0.8)
	streams["post"] = _to_stream(_gen_post(), 0.85)
	streams["net"] = _to_stream(_gen_net(), 0.6)
	streams["catch"] = _to_stream(_gen_catch(), 0.75)
	streams["tackle"] = _to_stream(_gen_tackle(), 0.75)
	streams["crowd_loop"] = _to_stream(_gen_crowd_loop(), 0.8, true)
	streams["crowd_cheer"] = _to_stream(_gen_cheer(), 0.9)
	streams["crowd_ooh"] = _to_stream(_gen_ooh(), 0.85)
	streams["special"] = _to_stream(_gen_special(), 0.75)
	streams["special_hit"] = _to_stream(_gen_special_hit(), 0.95)
	# 필살기별 고유음(기동 + 타격)
	streams["sp_comet_start"] = _to_stream(_gen_comet_start(), 0.8)
	streams["sp_comet_hit"] = _to_stream(_gen_comet_hit(), 0.97)
	streams["sp_ghost_start"] = _to_stream(_gen_ghost_start(), 0.7)
	streams["sp_ghost_hit"] = _to_stream(_gen_ghost_hit(), 0.6)
	streams["sp_sweep_start"] = _to_stream(_gen_sweep_start(), 0.8)
	streams["sp_sweep_hit"] = _to_stream(_gen_sweep_hit(), 0.92)
	streams["sp_wall_start"] = _to_stream(_gen_wall_start(), 0.75)
	streams["sp_wall_hit"] = _to_stream(_gen_wall_hit(), 0.92)


func _n(dur: float) -> int:
	return int(dur * RATE)


func _noise() -> float:
	return _rng.randf() * 2.0 - 1.0


## 공 차는 소리: 피치 떨어지는 사인 + 짧은 노이즈 클릭
func _gen_kick(dur: float, f_base: float, f_drop: float, decay: float, click: float) -> PackedFloat32Array:
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var f: float = f_base + f_drop * exp(-t * 40.0)
		ph += TAU_F * f / RATE
		var body: float = sin(ph) * exp(-t * decay)
		var x: float = _noise()
		lp += 0.25 * (x - lp)
		var c: float = (x - lp) * exp(-t * 280.0) * click
		buf[i] = tanh((body + c) * 1.4)
	return buf


## 호루라기 (완두콩 호루라기: 빠른 떨림). 구간 길이 배열, 사이 0.12초 쉼.
func _gen_whistles(parts: Array) -> PackedFloat32Array:
	var gap: float = 0.12
	var total: float = 0.0
	for d: float in parts:
		total += d
	total += gap * float(parts.size() - 1)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(_n(total))
	var start: int = 0
	for d: float in parts:
		_whistle_into(buf, start, d)
		start += _n(d + gap)
	return buf


func _whistle_into(buf: PackedFloat32Array, start: int, dur: float) -> void:
	var n: int = _n(dur)
	var ph: float = 0.0
	var bp: float = 0.0
	var lo: float = 0.0
	var sf: float = 2.0 * sin(PI * 2900.0 / RATE)
	for i: int in n:
		var t: float = float(i) / RATE
		var warble: float = sin(TAU_F * 31.0 * t)
		var f: float = 2900.0 + 220.0 * warble
		ph += TAU_F * f / RATE
		var tone: float = sin(ph) + 0.18 * sin(ph * 2.0)
		# 숨소리: 대역 노이즈
		var hi: float = _noise() - lo - 0.3 * bp
		bp += sf * hi
		lo += sf * bp
		var am: float = 0.7 + 0.3 * warble
		var env: float = minf(t / 0.015, 1.0) * minf((dur - t) / 0.04, 1.0)
		buf[start + i] = (tone * am + bp * 0.12) * env


## 골대 맞는 쇳소리: 비조화 사인 감쇠
func _gen_post() -> PackedFloat32Array:
	var n: int = _n(0.5)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var fr: Array[float] = [523.0, 1187.0, 1871.0, 2659.0, 3483.0]
	var am: Array[float] = [1.0, 0.7, 0.5, 0.35, 0.25]
	var dc: Array[float] = [6.0, 9.0, 12.0, 16.0, 22.0]
	for i: int in n:
		var t: float = float(i) / RATE
		var s: float = 0.0
		for k: int in 5:
			s += am[k] * exp(-t * dc[k]) * sin(TAU_F * fr[k] * t)
		s += _noise() * exp(-t * 200.0) * 0.8
		buf[i] = s * minf(t / 0.002, 1.0)
	return buf


## 그물 스치는 소리: 내려가는 대역 노이즈
func _gen_net() -> PackedFloat32Array:
	var dur: float = 0.4
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		var fc: float = 3400.0 - 2000.0 * u
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.8 * bp
		bp += sf * hi
		lo += sf * bp
		var env: float = minf(t / 0.03, 1.0) * pow(1.0 - u, 2.0)
		buf[i] = bp * env
	return buf


## 골키퍼 장갑 잡는 소리
func _gen_catch() -> PackedFloat32Array:
	var n: int = _n(0.1)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var sf: float = 2.0 * sin(PI * 1200.0 / RATE)
	for i: int in n:
		var t: float = float(i) / RATE
		var hi: float = _noise() - lo - 0.7 * bp
		bp += sf * hi
		lo += sf * bp
		var slap: float = bp * exp(-t * 70.0)
		var thump: float = sin(TAU_F * 150.0 * t) * exp(-t * 50.0) * 0.6
		buf[i] = slap + thump
	return buf


## 태클: 긁는 소리 + 둔탁한 충돌
func _gen_tackle() -> PackedFloat32Array:
	var dur: float = 0.2
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var ph: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		lp += 0.2 * (_noise() - lp)
		var scrape: float = lp * (0.6 + 0.4 * sin(TAU_F * 45.0 * t)) * exp(-t * 14.0)
		ph += TAU_F * (70.0 + 60.0 * exp(-t * 50.0)) / RATE
		var thud: float = sin(ph) * exp(-t * 25.0)
		var env: float = minf(t / 0.005, 1.0) * minf((dur - t) / 0.02, 1.0)
		buf[i] = (scrape * 1.4 + thud) * env
	return buf


## 관중 웅성임 4초 루프. 끝 0.5초를 시작에 크로스페이드해 이음매 제거.
func _gen_crowd_loop() -> PackedFloat32Array:
	var loop_n: int = _n(4.0)
	var xf: int = _n(0.5)
	var raw: PackedFloat32Array = _crowd_bed(loop_n + xf, 0.0)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(loop_n)
	for i: int in loop_n:
		buf[i] = raw[i]
	for i: int in xf:
		var a: float = float(i) / float(xf)
		# 무상관 노이즈라 등전력 페이드
		buf[i] = raw[i] * sqrt(a) + raw[loop_n + i] * sqrt(1.0 - a)
	return buf


## 관중 바탕: 저역 노이즈 + 천천히 출렁이는 목소리 대역 3개 (속도 위해 풀어 씀)
func _crowd_bed(n: int, t_off: float) -> PackedFloat32Array:
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var sa: float = 2.0 * sin(PI * 420.0 / RATE)
	var sb: float = 2.0 * sin(PI * 760.0 / RATE)
	var sc: float = 2.0 * sin(PI * 1350.0 / RATE)
	var lo_a: float = 0.0
	var bp_a: float = 0.0
	var lo_b: float = 0.0
	var bp_b: float = 0.0
	var lo_c: float = 0.0
	var bp_c: float = 0.0
	var la: float = 0.5
	var lb: float = 0.5
	var lc: float = 0.5
	var ta: float = 0.5
	var tb: float = 0.5
	var tc: float = 0.5
	var inv: float = 1.0 / RATE
	var w1: float = TAU_F * 0.31
	var w2: float = TAU_F * 0.77
	for i: int in n:
		if i % 2205 == 0:
			# 0.1초마다 목소리 대역 세기 목표 갱신
			ta = _rng.randf_range(0.15, 1.0)
			tb = _rng.randf_range(0.15, 1.0)
			tc = _rng.randf_range(0.15, 1.0)
		var t: float = float(i) * inv + t_off
		lp1 += 0.06 * (_rng.randf() * 2.0 - 1.0 - lp1)
		lp2 += 0.06 * (lp1 - lp2)
		var y: float = _rng.randf() * 2.0 - 1.0
		la += 0.0008 * (ta - la)
		lb += 0.0008 * (tb - lb)
		lc += 0.0008 * (tc - lc)
		bp_a += sa * (y - lo_a - 0.25 * bp_a)
		lo_a += sa * bp_a
		bp_b += sb * (y - lo_b - 0.25 * bp_b)
		lo_b += sb * bp_b
		bp_c += sc * (y - lo_c - 0.25 * bp_c)
		lo_c += sc * bp_c
		var s: float = lp2 * 3.0 + (bp_a * la + bp_b * lb + bp_c * lc) * 0.22
		buf[i] = s * (0.78 + 0.14 * sin(w1 * t) + 0.08 * sin(w2 * t + 1.3))
	return buf


## 골 함성 2.5초: 부풀었다 사그라짐
func _gen_cheer() -> PackedFloat32Array:
	var dur: float = 2.5
	var n: int = _n(dur)
	var buf: PackedFloat32Array = _crowd_bed(n, 1.7)
	var sa: float = 2.0 * sin(PI * 650.0 / RATE)
	var sb: float = 2.0 * sin(PI * 1150.0 / RATE)
	var sc: float = 2.0 * sin(PI * 2100.0 / RATE)
	var lo_a: float = 0.0
	var bp_a: float = 0.0
	var lo_b: float = 0.0
	var bp_b: float = 0.0
	var lo_c: float = 0.0
	var bp_c: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var y: float = _rng.randf() * 2.0 - 1.0
		bp_a += sa * (y - lo_a - 0.35 * bp_a)
		lo_a += sa * bp_a
		bp_b += sb * (y - lo_b - 0.35 * bp_b)
		lo_b += sb * bp_b
		bp_c += sc * (y - lo_c - 0.35 * bp_c)
		lo_c += sc * bp_c
		var v: float = bp_a + bp_b + bp_c
		var flutter: float = 0.85 + 0.15 * sin(TAU_F * 5.3 * t)
		var swell: float = smoothstep(0.0, 0.45, t)
		var fall: float = 1.0 if t < 1.0 else exp(-(t - 1.0) * 2.2)
		var tail: float = minf((dur - t) / 0.08, 1.0)
		buf[i] = (buf[i] * 0.5 + v * 0.55 * flutter) * swell * fall * tail
	return buf


## 아깝다 "오~" 1.2초: 포먼트 흉내 대역 노이즈 스윕
func _gen_ooh() -> PackedFloat32Array:
	var dur: float = 1.2
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo1: float = 0.0
	var bp1: float = 0.0
	var lo2: float = 0.0
	var bp2: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		# 살짝 올랐다 내려가는 음정
		var bend: float = sin(PI * minf(u * 1.6, 1.0))
		var f1: float = 330.0 + 140.0 * bend - 60.0 * u
		var f2: float = 760.0 + 220.0 * bend - 120.0 * u
		var s1: float = 2.0 * sin(PI * f1 / RATE)
		var s2: float = 2.0 * sin(PI * f2 / RATE)
		var x: float = _noise()
		var h1: float = x - lo1 - 0.12 * bp1
		bp1 += s1 * h1
		lo1 += s1 * bp1
		var h2: float = x - lo2 - 0.18 * bp2
		bp2 += s2 * h2
		lo2 += s2 * bp2
		var env: float = smoothstep(0.0, 0.18, t) * pow(1.0 - u, 1.5)
		buf[i] = (bp1 + 0.6 * bp2) * env
	return buf


## 필살 슛 충전: 반음 계단으로 오르는 사각+톱니파 + 반짝이
func _gen_special() -> PackedFloat32Array:
	var dur: float = 0.8
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var lp: float = 0.0
	var hp_lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		# 0.04초마다 계단 상승 (A3 → 3옥타브 위)
		var step: float = floorf(t / 0.04)
		var f: float = 220.0 * pow(2.0, minf(step * 1.8, 36.0) / 12.0)
		f *= 1.0 + 0.01 * sin(TAU_F * 12.0 * t)
		ph = fmod(ph + f / RATE, 1.0)
		var sq: float = 1.0 if ph < 0.5 else -1.0
		var saw: float = ph * 2.0 - 1.0
		var tone: float = sq * 0.6 + saw * 0.4
		lp += 0.35 * (tone - lp)
		# 반짝이: 드문드문 고역 노이즈 알갱이
		var x: float = _noise()
		hp_lp += 0.5 * (x - hp_lp)
		var gate: float = 1.0 if _rng.randf() < 0.02 + 0.1 * u else 0.0
		var sparkle: float = (x - hp_lp) * gate * u
		var env: float = minf(t / 0.01, 1.0) * minf((dur - t) / 0.06, 1.0)
		buf[i] = (lp * 0.8 + sparkle * 0.5) * env
	return buf


## 필살 슛 발사: 폭발적 휙 + 저음 쿵
func _gen_special_hit() -> PackedFloat32Array:
	var dur: float = 0.5
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var ph: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		var fc: float = 200.0 + 3300.0 * pow(1.0 - u, 3.0)
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.6 * bp
		bp += sf * hi
		lo += sf * bp
		var whoosh: float = (lo * 0.7 + bp * 0.5) * exp(-t * 5.0)
		ph += TAU_F * (45.0 + 110.0 * exp(-t * 18.0)) / RATE
		var boom: float = sin(ph) * exp(-t * 7.0)
		var env: float = minf(t / 0.003, 1.0) * minf((dur - t) / 0.05, 1.0)
		buf[i] = tanh((whoosh + boom) * 1.6) * env
	return buf


## 혜성 충전: 열리는 저역 필터의 불길 노이즈 + 오르는 톱니 + 끝의 '칭'
func _gen_comet_start() -> PackedFloat32Array:
	var dur: float = 0.45
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var ph: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		var fc: float = 250.0 + 2800.0 * u * u
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.5 * bp
		bp += sf * hi
		lo += sf * bp
		# 불꽃 탁탁: 드문 임펄스
		var crack: float = _noise() * 1.5 if _rng.randf() < 0.004 + 0.01 * u else 0.0
		ph = fmod(ph + (110.0 * pow(4.0, u)) / RATE, 1.0)
		var saw: float = ph * 2.0 - 1.0
		var shing: float = sin(TAU_F * 2350.0 * t) * smoothstep(0.75, 0.9, u) * 0.35
		var env: float = minf(t / 0.02, 1.0) * minf((dur - t) / 0.03, 1.0) * (0.4 + 0.6 * u)
		buf[i] = tanh((lo * 0.9 + bp * 0.3 + crack + saw * 0.3 + shing) * 1.3) * env
	return buf


## 혜성 발사: 깊은 붐(급강하 사인) + 폭발 노이즈 + 잔불 탁탁 꼬리
func _gen_comet_hit() -> PackedFloat32Array:
	var dur: float = 0.75
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var ph: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		ph += TAU_F * (38.0 + 160.0 * exp(-t * 22.0)) / RATE
		var boom: float = sin(ph) * exp(-t * 4.5)
		var fc: float = 300.0 + 4200.0 * exp(-t * 9.0)
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.55 * bp
		bp += sf * hi
		lo += sf * bp
		var blast: float = (lo * 0.6 + bp * 0.7) * exp(-t * 6.0)
		var ember: float = _noise() * 0.8 * exp(-t * 3.0) if _rng.randf() < 0.012 * (1.0 - u) else 0.0
		var env: float = minf(t / 0.002, 1.0) * minf((dur - t) / 0.05, 1.0)
		buf[i] = tanh((boom * 1.2 + blast + ember) * 1.8) * env
	return buf


## 유령 기동: 위로 쓸리는 숨결 노이즈 + 흔들리는 유리 화음(가볍고 서늘하게)
func _gen_ghost_start() -> PackedFloat32Array:
	var dur: float = 0.55
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var fr: Array[float] = [1318.5, 1975.5, 2637.0]
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		var fc: float = 1200.0 + 4200.0 * u
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.25 * bp
		bp += sf * hi
		lo += sf * bp
		var air: float = bp * 0.35 * sin(PI * u)
		var chime: float = 0.0
		for k: int in 3:
			var vib: float = 1.0 + 0.006 * sin(TAU_F * (5.0 + k) * t)
			chime += sin(TAU_F * fr[k] * vib * t + float(k)) / float(k + 1)
		var cenv: float = smoothstep(0.0, 0.35, u) * pow(1.0 - u, 1.2)
		var env: float = minf(t / 0.01, 1.0) * minf((dur - t) / 0.04, 1.0)
		buf[i] = (air + chime * 0.3 * cenv) * env
	return buf


## 유령 회피: 아래로 미끄러지는 두 사인 + 링모듈 반짝
func _gen_ghost_hit() -> PackedFloat32Array:
	var dur: float = 0.35
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		p1 += TAU_F * (1800.0 * exp(-t * 4.0) + 500.0) / RATE
		p2 += TAU_F * (2400.0 * exp(-t * 5.0) + 700.0) / RATE
		var s: float = sin(p1) * 0.6 + sin(p2) * 0.4
		s *= 0.6 + 0.4 * sin(TAU_F * 60.0 * t)
		var env: float = minf(t / 0.005, 1.0) * exp(-t * 9.0)
		buf[i] = s * env
	return buf


## 회오리 기동: LFO 로 중심 주파수가 빙빙 도는 바람 노이즈(점점 빨라짐)
func _gen_sweep_start() -> PackedFloat32Array:
	var dur: float = 0.55
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var lfo: float = 0.0
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		lfo += TAU_F * (6.0 + 16.0 * u) / RATE
		var fc: float = 700.0 + 1500.0 * (0.5 + 0.5 * sin(lfo)) + 900.0 * u
		var sf: float = 2.0 * sin(PI * fc / RATE)
		var hi: float = _noise() - lo - 0.3 * bp
		bp += sf * hi
		lo += sf * bp
		lp += 0.08 * (_noise() - lp)
		var env: float = smoothstep(0.0, 0.25, u) * minf((dur - t) / 0.08, 1.0)
		buf[i] = (bp * 0.8 + lp * 1.5) * env
	return buf


## 회오리 적중: 날카로운 베기 '샥' + 둔탁한 쿵 + 짧은 흙 긁힘
func _gen_sweep_hit() -> PackedFloat32Array:
	var dur: float = 0.38
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lo: float = 0.0
	var bp: float = 0.0
	var ph: float = 0.0
	var lp: float = 0.0
	var sf: float = 2.0 * sin(PI * 4200.0 / RATE)
	for i: int in n:
		var t: float = float(i) / RATE
		var x: float = _noise()
		var hi: float = x - lo - 0.4 * bp
		bp += sf * hi
		lo += sf * bp
		var slash: float = hi * exp(-t * 35.0) * 0.6
		ph += TAU_F * (55.0 + 90.0 * exp(-t * 30.0)) / RATE
		var thud: float = sin(ph) * exp(-t * 14.0)
		lp += 0.15 * (x - lp)
		var grit: float = lp * exp(-t * 10.0) * (0.5 + 0.5 * sin(TAU_F * 70.0 * t))
		var env: float = minf(t / 0.002, 1.0) * minf((dur - t) / 0.04, 1.0)
		buf[i] = tanh((slash + thud * 1.1 + grit) * 1.6) * env
	return buf


## 방패 기동: 열리는 필터의 5도 화음 톱니 + 전기 웅웅 + 상승음
func _gen_wall_start() -> PackedFloat32Array:
	var dur: float = 0.5
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var pa: float = 0.0
	var pb: float = 0.0
	var pc: float = 0.0
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var u: float = t / dur
		pa = fmod(pa + 110.0 / RATE, 1.0)
		pb = fmod(pb + 165.0 / RATE, 1.0)
		var saw: float = (pa * 2.0 - 1.0) + (pb * 2.0 - 1.0) * 0.7
		var k: float = 0.03 + 0.35 * u
		lp += k * (saw - lp)
		var buzz: float = (1.0 if fmod(t * 120.0, 1.0) < 0.5 else -1.0) * 0.12
		pc += TAU_F * (440.0 + 440.0 * u * u) / RATE
		var rise: float = sin(pc) * 0.25 * u
		var env: float = minf(t / 0.03, 1.0) * minf((dur - t) / 0.06, 1.0)
		buf[i] = tanh((lp + buzz + rise) * 1.2) * env
	return buf


## 방패 막기: 쇳소리 '쨍'(낮은 비조화 배음, 긴 여운) + 충격 노이즈 + 저음 쿵
func _gen_wall_hit() -> PackedFloat32Array:
	var dur: float = 0.8
	var n: int = _n(dur)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var fr: Array[float] = [392.0, 1010.0, 1563.0, 2219.0, 2950.0, 3810.0]
	var am: Array[float] = [1.0, 0.8, 0.6, 0.45, 0.3, 0.2]
	var dc: Array[float] = [4.0, 6.0, 8.0, 11.0, 15.0, 20.0]
	for i: int in n:
		var t: float = float(i) / RATE
		var s: float = 0.0
		for k: int in 6:
			s += am[k] * exp(-t * dc[k]) * sin(TAU_F * fr[k] * t * (1.0 + 0.002 * sin(TAU_F * 6.0 * t)))
		s += _noise() * exp(-t * 120.0) * 1.2
		s += sin(TAU_F * (70.0 + 50.0 * exp(-t * 40.0)) * t) * exp(-t * 18.0) * 0.9
		var env: float = minf(t / 0.001, 1.0) * minf((dur - t) / 0.06, 1.0)
		buf[i] = tanh(s * 0.9) * env
	return buf


## 피크 정규화 후 16비트 WAV로. loop=true면 전방 반복, 끝 페이드 생략.
func _to_stream(buf: PackedFloat32Array, peak_target: float, loop: bool = false) -> AudioStreamWAV:
	var n: int = buf.size()
	var peak: float = 0.0
	for i: int in n:
		peak = maxf(peak, absf(buf[i]))
	var g: float = peak_target / peak if peak > 0.0 else 0.0
	var fade: int = 0 if loop else mini(64, n >> 2)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in n:
		var v: float = buf[i] * g
		if i >= n - fade:
			v *= float(n - 1 - i) / float(fade)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var s: AudioStreamWAV = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n - 1  # 보간이 버퍼 밖을 읽지 않도록
	return s
