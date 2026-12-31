extends RefCounted
## Budget accounting for derived Web resources. Active sprites keep their own references.
var ordered:Array[String]=[]
var weights:Dictionary={}
var used:int=0

func touch(key:String)->void:
	var old:=ordered.find(key)
	if old>=0:ordered.remove_at(old)
	ordered.append(key)

func add(key:String,weight:int,count_limit:int,byte_limit:int)->Array[String]:
	used-=int(weights.get(key,0))
	weights[key]=weight
	used+=weight
	touch(key)
	var evicted:Array[String]=[]
	while ordered.size()>count_limit or used>byte_limit:
		var old:String=ordered.pop_front()
		used-=int(weights[old])
		weights.erase(old)
		evicted.append(old)
	return evicted
