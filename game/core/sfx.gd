extends Node
## Phat tieng dong theo ten (assets/audio/<ten>.wav) va nhac nen (music_<ten>.wav). Autoload "Sfx".
## Thieu tep thi im lang va nhac mot lan trong so loi, khong lam sap game.

const DIR := "res://assets/audio/"
const VOICES := 12
const GAP := 25                          ## cung mot tieng, cach nhau it nhat bay nhieu mili giay
const LOUD := -9.0                       ## do to cua nhac (dB)
const LOW := -13.0                       ## ha them chung nay khi co quang cao hay cu ha guc
const FADE := 0.9                        ## giay de doi tu ban nhac nay sang ban kia
const KEEP := ["win", "lose", "ko", "rankup", "reward", "rise"]      ## het cho thi khong cat may tieng nay

var _streams := {}                       ## ten -> tieng da nap, null neu khong co tep
var _asked := {}                         ## ten -> duong dan dang nap ngam
var _players: Array[AudioStreamPlayer] = []
var _born: PackedInt64Array = []         ## tung giong bat dau luc nao
var _last := {}                          ## ten -> luc phat gan nhat
var _decks: Array[AudioStreamPlayer] = []      ## hai mam nhac, thay phien de mo dan sang nhau
var _gain := [0.0, 0.0]                  ## 0..1 cua tung mam
var _deck := 0
var _song := ""                          ## ban dang duoc yeu cau
var _on := ""                            ## ban dang nam tren mam chinh, rong = im
var _spot := {}                          ## ten ban nhac -> choi toi dau, de lan sau choi tiep
var _duck := false
var _low := 0.0
var _clock := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in VOICES + 2:
		var p := AudioStreamPlayer.new()
		add_child(p)
		if i < VOICES:
			_players.append(p)
			_born.append(0)
		else:
			_decks.append(p)
	# nhieu tieng to roi cung luc thi ep xuong, khong de vo tieng
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, limit)
	if not _mute():                      # nap ngam het tu luc mo game, de giua tran khong phai doc tep
		for f in ResourceLoader.list_directory(DIR):
			if f.ends_with(".wav") and ResourceLoader.load_threaded_request(DIR + f) == OK:
				_asked[f.trim_suffix(".wav")] = DIR + f


func _mute() -> bool:
	return DisplayServer.get_name() == "headless"


## Lay tieng theo ten; chua nap xong thi doi, khong co tep thi tra ve null.
func _stream(id: String) -> AudioStream:
	if not _streams.has(id):
		var path := DIR + id + ".wav"
		if _asked.has(id):
			_streams[id] = ResourceLoader.load_threaded_get(path) as AudioStream
			_asked.erase(id)
		else:
			_streams[id] = load(path) as AudioStream if ResourceLoader.exists(path) else null
		if _streams[id] == null:
			push_warning("Thieu tieng: " + id)
	return _streams[id]


## Doi nhac nen: menu / battle / boss. Goi lai cung ten thi nhac cu chay tiep. Vao canh moi thi het ha nho.
func music(id: String) -> void:
	_song = id
	_duck = false
	_turn()


## Goi sau khi bat tat o phan tuy chon.
func refresh_music() -> void:
	if not Progress.sound:
		for p in _players:
			p.stop()
	_turn()


## Ha nho nhac (quang cao, cu ha guc) roi tra lai.
func duck(on: bool) -> void:
	_duck = on


## Dua ban nhac dang can len mam kia, _process lo phan mo dan.
func _turn() -> void:
	var want := _song if Progress.music and not _mute() else ""
	if want == _on:
		return
	if _on != "" and _decks[_deck].playing:
		_spot[_on] = _decks[_deck].get_playback_position()
	_on = want
	_deck = 1 - _deck
	var p := _decks[_deck]
	p.stop()
	_gain[_deck] = 0.0
	if want == "":
		return
	var s := _stream("music_" + want)
	if s == null:
		return
	if s is AudioStreamWAV and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		s.loop_end = int(s.get_length() * s.mix_rate)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	p.stream = s
	p.volume_db = -80.0
	p.play(fmod(_spot.get(want, 0.0), maxf(0.1, s.get_length())))


## Tinh theo gio that: luc game dang cham lai thi nhac van mo dan dung nhip.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var step := minf(0.1, (now - _clock) / 1000.0)
	_clock = now
	_low = move_toward(_low, LOW if _duck or get_tree().paused else 0.0, step * 45.0)      # ca game dung (dang chieu quang cao) thi cung nho lai
	for i in 2:
		var p := _decks[i]
		if not p.playing:
			continue
		_gain[i] = move_toward(_gain[i], 1.0 if i == _deck else 0.0, step / FADE)
		if i != _deck and _gain[i] <= 0.0:
			p.stop()
		else:
			p.volume_db = LOUD + _low + linear_to_db(maxf(0.0001, sin(_gain[i] * PI * 0.5)))
	for id: String in _asked:            # moi khung nhan mot tieng da nap xong
		if ResourceLoader.load_threaded_get_status(_asked[id]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_stream(id)
			break


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		var hide := what == NOTIFICATION_APPLICATION_PAUSED
		for p in _decks:
			p.stream_paused = hide
		if hide:
			for p in _players:
				p.stop()


func play(id: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not Progress.sound or _mute():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -GAP)) < GAP:      # hai tieng giong het chong len nhau chi lam vo tieng
		return
	var s := _stream(id)
	if s == null:
		return
	_last[id] = now
	var i := _voice()
	var p := _players[i]
	_born[i] = now
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.set_meta("id", id)
	p.play()


## Giong dang ranh; het cho thi lay tieng da keu lau nhat.
func _voice() -> int:
	var best := -1
	for i in VOICES:
		if not _players[i].playing:
			return i
		if (best < 0 or _born[i] < _born[best]) and _players[i].get_meta("id", "") not in KEEP:
			best = i
	return maxi(best, 0)
