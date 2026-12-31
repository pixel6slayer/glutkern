extends RefCounted
## Silent Core adapter. No streams, tracks, generators or filesystem access.
const ACTIVE := []
var hot := false
var mix := 0.0
var enabled := false
var level := 0
var starts := 0
var sync = null
var calibration := ConfigFile.new()
var output:AudioStreamPlayer
class Result:
	var after := 0
	var result_label := ""
	func shutdown() -> void: pass
var strict47 := Result.new()

func setup(host: Node) -> void:
	host.music_on = false
	output = host.song
func tick47(_dt:float) -> void: pass
func next_volume() -> void:
	level = 0
func refresh() -> void: pass
func enter() -> void:
	hot = false
	mix = 0.0
func step(_dt:float) -> void: pass
func cancel() -> void: pass
func blend() -> void: pass
