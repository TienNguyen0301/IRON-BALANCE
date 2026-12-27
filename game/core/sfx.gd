extends Node
## Phat tieng dong theo ten (assets/audio/<ten>.wav). Autoload "Sfx".

const DIR := "res://assets/audio/"
const VOICES := 10

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _song := ""


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	# nhieu tieng to roi cung luc thi ep xuong, khong de vo tieng
	if AudioServer.get_bus_effect_count(0) == 0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -0.8
		AudioServer.add_bus_effect(0, limit)


## Doi nhac nen: menu / battle / boss. Goi lai cung ten thi nhac cu chay tiep.
func music(id: String) -> void:
	_song = id
	if not Progress.music or DisplayServer.get_name() == "headless":
		_music.stop()
		return
	var path := DIR + "music_%s.wav" % id
	if _music.stream and _music.stream.resource_path == path and _music.playing:
		return
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_music.stream = s
	_music.play()


func refresh_music() -> void:
	if _song != "":
		music(_song)


func play(id: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not Progress.sound or DisplayServer.get_name() == "headless":
		return
	if not _streams.has(id):
		_streams[id] = load(DIR + id + ".wav")
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[id]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()
