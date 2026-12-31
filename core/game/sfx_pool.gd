extends RefCounted
## Web only. A bounded number of players also bounds overlapping mixer work.
const CAPACITY:=24
var voices:Array[AudioStreamPlayer]=[]
var next:=0

func take(host:Node)->AudioStreamPlayer:
	for i in range(voices.size()):
		var j:=posmod(next+i,voices.size())
		if not voices[j].playing:
			next=j+1
			return voices[j]
	if voices.size()<CAPACITY:
		var voice:=AudioStreamPlayer.new()
		host.add_child(voice)
		voices.append(voice)
		next=voices.size()
		return voice
	var j:=posmod(next,voices.size())
	var voice:=voices[j]
	voice.stop()
	next=j+1
	return voice
