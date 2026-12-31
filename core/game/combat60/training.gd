extends "res://progression.gd"
## Throwaway progression adapter. All ability checks and damage calculations
## continue to call the normal progression interface.
var cfg:Dictionary

func configure(host:Node,recipe:Dictionary)->void:
	h=host
	cfg=recipe.duplicate()
	enabled=true
	ids.clear()
	for k in ["w1","w2","w3","w4","w5","w6","w7","m8","m9","m10","m0","m1","m2","m3","m4","m5","m6","m7"]:
		if cfg[k]:ids.append(k)
	for prefix in ["i","g","u","f"]+TRAIN:
		for j in range(1,cfg[prefix]+1):ids.append(prefix+str(j))
	if cfg.saw:
		ids.append("s0")
		for n in 4:
			ids.append_array(preload("res://combat50/loadout.gd").SIGILS[n].slice(0,1+cfg["z"+str(n)]))
	for w in range(1,5):
		ids.append_array(preload("res://combat50/loadout.gd").TREE[w].slice(0,1+cfg["b"+str(w)]))
	for n in range(2,cfg.p+1):ids.append("p"+str(n))

func on()->bool:return true
func rank(prefix:String)->int:return int(cfg.get(prefix,0))
func flame_level()->int:return cfg.f
func has_frag()->bool:return cfg.g>0
func life()->int:return cfg.life
func shield()->int:return cfg.shield
func cap(i:int)->int:return cfg["cap"+str(i)]
func pattern(_wave:int)->String:return ""

