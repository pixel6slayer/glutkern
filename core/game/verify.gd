extends Node
## Opt-in verification. No writes to the player's save slot.
var h:Node
var c:Node
var failed:=false
var real_run:=false
func check(ok:bool,what:String) -> void:
	if not ok:
		failed=true
		push_error("FAIL "+what)
func ticks(n:int) -> void:
	for i in range(n):await get_tree().physics_frame
func aim(p:Vector3) -> void:
	var d:Vector3=p-h.eye.global_position
	h.player.rotation.y=atan2(-d.x,-d.z)
	h.eye.rotation=Vector3(atan2(d.y,Vector2(d.x,d.z).length()),0,0)
func run(world:Node,args:PackedStringArray) -> void:
	h=world
	c=h.fight
	real_run=args.has("--bot") or args.has("--journey")
	await ticks(6)
	if args.has("--playlist"):await playlist()
	elif args.has("--courses"):await courses()
	elif args.has("--pilot"):await pilot(h.opt(args,"--frames"))
	elif args.has("--soundcheck"):await soundcheck()
	elif args.has("--endless"):await endless_checks(h.opt(args,"--frames"))
	elif args.has("--layouts"):await layouts()
	elif args.has("--pressure"):await pressure()
	elif args.has("--saws"):await saw_tests(h.opt(args,"--frames"))
	elif args.has("--hud"):await hud_checks(h.opt(args,"--frames"))
	elif args.has("--runplay"):await runplay(int(h.opt(args,"--only")) if args.has("--only") else -1)
	elif args.has("--progress"):await progress(h.opt(args,"--frames"))
	elif args.has("--journey"):
		h.select_mode(true)
		h.set_menu(false)
		check(h.story.on() and h.story.ids.is_empty() and c.ammo==[9,0,0,0] and c.hp==70 and c.current_slot()==0 and not c.mod_ready(),"true fresh shotgun start")
		await bot()
	elif args.has("--fragments"):await fragments(h.opt(args,"--frames"))
	elif args.has("--arsenal"):await arsenal_checks()
	elif args.has("--tether"):await hook_routes()
	elif args.has("--jumps"):await jumps()
	elif args.has("--modules"):await modules(h.opt(args,"--frames"))
	elif args.has("--routes"):await routes()
	elif args.has("--directions"):
		await directions()
	elif args.has("--audit"):
		await lab_check(args)
	elif args.has("--reel"):
		if args.has("--showcase"):await showcase()
		elif args.has("--gallery"):await gallery(args.has("--sample"))
		else:await reel()
		c.audible=false
		h.set_physics_process(false)
		for n in c.get_children():
			if n is AudioStreamPlayer:n.stop()
		await ticks(14)
	elif args.has("--profile"):
		await profile(args)
	elif args.has("--boss"):
		h.change_stage(5)
		c.wave=3
		for i in range(6): c.spawn(i,3)
		c.quiet=100.
		c.toast_time=0.
		h.player.position=Vector3(0,.01,4.)
		h.eye.rotation.x=.114
		await ticks(9)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(h.opt(args,"--out"))
	elif h.qa_spot:
		await spot(args)
	elif real_run:
		await bot()
	else:
		await suite()
	if c.score.enabled:
		c.song.stop()
		c.song.stream=null
		c.score.sync=null
		# Headless fixed-step tests can exit before the dummy mixer sees stop.
		if DisplayServer.get_name()=="headless":OS.delay_msec(140)
	if not failed:print("QA PASS  ", "conditions" if not real_run else "campaign with ordinary shots")
	get_tree().quit(int(failed))
func spot(args:PackedStringArray) -> void:
	var ix:=int(h.opt(args,"--type"))
	c.quiet=100.
	c.toast_time=0.
	var e:Dictionary=h.enemies[0]
	e.kind=ix
	e.key=["TROO","POSS","HEAD","BOSS","CYBR"][ix] if Doom.active else c.TYPES[ix]
	e.size=1. if ix!=4 else 1.97
	e.node.scale=Vector3.ONE*float(e.size)
	e.node.position=Vector3(.0,.01,7. if h.stage_id>0 else 6.46)
	e.stagger07=2.
	aim(e.node.position+Vector3.UP*float(e.size))
	await ticks(2)
	check(c.moves.begin_finisher(),"capture starts")
	await ticks(int(h.opt(args,"--at")))
	await RenderingServer.frame_post_draw
	var im:=get_viewport().get_texture().get_image()
	check(im.save_png(h.opt(args,"--out"))==OK,"save capture")
func suite() -> void:
	h.set_menu(true)
	var now:float=c.elapsed
	await ticks(8)
	check(c.elapsed==now,"pause")
	h.set_menu(false)
	h.practice_map(4)
	check(h.stage_id==4 and h.practice and not h.inspect_open,"single map start")
	h.return_campaign()
	check(h.stage_id==0 and not h.practice and h.inspect_open,"campaign preserved")
	h.set_menu(false)
	c.quiet=150.
	var threshold:float=h.player.position.y
	Input.action_press("jump_small")
	await ticks(3)
	Input.action_release("jump_small")
	await ticks(16)
	Input.action_press("jump_small")
	await ticks(3)
	Input.action_release("jump_small")
	await ticks(18)
	check(not h.air_jump and h.player.position.y>threshold+1.6,"two jump impulses")
	for k in range(5):
		h.reset_player()
		h.qa_target(0,Vector3(0,.01,6.83)+h.Arena.start(0)-Vector3(0,.07,9.3))
		var e:Dictionary=h.enemies[0]
		e.size=1. if k!=4 else 1.97
		e.node.scale=Vector3.ONE*float(e.size)
		e.key=["TROO","POSS","HEAD","BOSS","CYBR"][k] if Doom.active else c.TYPES[k]
		e.kind=k
		e.hp=26
		e.total=100
		c.hp=45
		c.damage(0,8)
		aim(e.node.position+Vector3.UP*float(e.size))
		check(c.moves.begin_finisher() and c.moves.plan.id==e.key,"variant "+str(k))
		await ticks(10)
		check(e.alive and (c.moves.embers!=null or (c.moves.gloves.visible and c.moves.gloves.texture!=null)),"opening frame")
		await ticks(ceili(c.moves.finish*60.)+1)
		check(not c.moves.active() and not e.alive and c.hp==70,"reward "+str(k))
	print("5 executions tested")
	if Doom.active:
		c.round_reset()
		c.quiet=90.
		h.reset_player()
		h.player.position=Vector3(-6.,.05,4.)*h.Arena.factor(0)
		await ticks(3)
		var drum:Sprite3D=h.arch.drums[0]
		aim(drum.global_position)
		check(c.fire(false) and not drum.visible and not h.arch.drums[1].visible,"barrel chain")
		c.round_reset()
		h.reset_player()
		check(drum.visible,"barrel reset")
	if Doom.ii:
		c.toggle_double(true)
		var before:int=c.ammo[0]
		check(c.fire(false),"double shot")
		await ticks(13)
		check(c.ammo[0]==before-2 and c.arms.main.texture in [Doom.gfx("SHT2B0"),Doom.gfx("SHT2C0"),Doom.gfx("SHT2D0")],"reload from SHT2")
		await ticks(51)
		check(c.arms.main.texture==Doom.gfx("SHT2A0"),"ready")
	h.change_stage(2)
	await ticks(4)
	c.quiet=50.
	h.player.position=Vector3(0,.1,8)
	for i in range(4):h.enemies[i].node.position=Vector3(i*1.5,.01,4.7)
	aim(Vector3(0,1,4.7))
	c.select_gear(2)
	c.arsenal.legacy[0]=true
	check(c.fire(true),"chain shot")
	check(not h.enemies[0].alive and h.enemies[1].hp<85 and c.ammo[2]==40,"chain affects adjacent enemies")
	c.select_gear(3)
	await ticks(11)
	check(c.fire(false),"rocket launch")
	await ticks(4)
	c.arsenal.legacy[1]=true
	check(c.fire(true),"remote ignition during cooldown")
	await ticks(2)
	check(c.sticky.is_empty(),"rocket exploded")
	c.arsenal.legacy=[false,false]
	if Doom.active:
		c.round_reset()
		c.quiet=100.
		h.player.position=Vector3(0,.1,8)
		aim(h.enemies[0].node.position+Vector3.UP)
		check(c.begin_bfg() and c.ammo[2]==8,"BFG cost")
		await ticks(27)
		check(c.arms.main.texture==Doom.gfx("BFGGB0") and c.arms.spark.visible,"BFG charge art")
		await ticks(49)
		check(not h.enemies[0].alive and c.bfg_time<0.,"BFG discharge")
	h.reset_player()
	c.round_reset()
	c.quiet=50.
	h.player.position=Vector3(0,.04,9.3)
	h.enemies[0].node.position=Vector3(0,.01,7.)
	aim(Vector3(0,1.,7.))
	c.equipment("flame")
	check(c.armor>=6 and c.flame==h.story.flame_cooldown(),"flame and armor")
	c.injury(5)
	check(c.hp==100 and c.armor>=1,"armor before hp")
	c.equipment("grenade")
	check(c.nade>0 and not c.sticky.is_empty(),"grenade")
	var hand:int=c.kit50.slots[0]
	c.kit50.stock[hand]=1.
	c.kit50.project(c)
	c.equipment("punch")
	await ticks(120)
	check(c.kit50.stock[hand]<1. and not h.enemies[0].alive,"charged melee slot")
	h.change_stage(1)
	await ticks(3)
	h.player.position=Vector3(0,2.4,-2.68)*h.Arena.factor(1)
	await ticks(4)
	check(c.field.freeze>0.,"pump freeze zone")
	h.change_stage(3)
	await ticks(3)
	h.player.position=Vector3(5.,.2,6.6)*h.Arena.factor(3)
	await ticks(24)
	check(c.field.launched and h.player.position.y>2.45,"orbit launch pad")
	h.change_stage(0)
	await ticks(6)
	for map in h.Arena.ORDER:
		check(h.stage_id==map,"advance to "+str(map))
		print("map ",h.Arena.ORDER.find(h.stage_id)+1," ammo ",c.ammo)
		for w in range(1,c.maxwaves+1):
			await ticks(5)
			check(c.wave==w,"wave "+str(w))
			var alive:=0
			for e in h.enemies:
				if not e.alive:continue
				alive+=1
				if Doom.active:
					check(Doom.ROSTER.has(e.key),"IWAD-only enemy")
					check(e.sprite.texture.resource_path.is_empty() and e.sprite.texture!=null,"IWAD-only texture "+e.key)
				var shape:=SphereShape3D.new()
				shape.radius=.25
				var query:=PhysicsShapeQueryParameters3D.new()
				query.shape=shape
				query.transform=Transform3D(Basis.IDENTITY,e.node.position+Vector3.UP*.87)
				check(h.get_world_3d().direct_space_state.intersect_shape(query).is_empty(),"spawn blocked %d / %d / %d"%[map,w,e.id])
			check(alive==c.WAVES[map][w-1].length(),"full wave")
			if map==5 and w==3:
				c.quiet=0.
				c.damage(0,555)
				await ticks(4)
				check(c.boss_phase==1 and not c.field.rings.is_empty(),"boss phase two")
				c.damage(0,541)
				await ticks(4)
				check(c.boss_phase==2,"boss phase three")
			for e in h.enemies:
				if e.alive:c.damage(e.id,9999)
			c.quiet=0.
			await ticks(70)
		if map==4:
			check(c.ended==1 and not h.door_open,"skull lock")
			h.player.position=c.field.relic.position-Vector3.UP*.73
			await ticks(3)
			check(c.field.bonus and h.door_open,"skull pickup")
		check(c.ended==1 and h.door_open,"cleared")
		await ticks(68)
		h.player.position=h.Arena.exit(map)+Vector3.BACK*2.61
		h.player.rotation=Vector3.ZERO
		Input.action_press("walk_forward")
		await ticks(53)
		Input.action_release("walk_forward")
		await ticks(5)
		if map!=5:
			check(h.stage_id==h.Arena.ORDER[h.Arena.ORDER.find(map)+1],"walk through exit "+str(map)+" "+str(h.player.position))
			var count:int=c.kills
			c.injury(999)
			if c.hp==1 and c.brink59.exposed:c.injury(1)
			check(c.ended==-1,"fall")
			h.reset_player()
			c.round_reset()
			check(c.kills==count and c.hp>=65,"checkpoint restart")
	check(h.victory and h.inspect_open,"victory")
	h.new_campaign()
	check(h.stage_id==0 and c.kills==0 and not h.victory,"replay")
func bot() -> void:
	check(h.difficulty==1 and not h.god_mode,"Normal / god mode off")
	print("NORMAL / god_mode ",h.god_mode," / standard ammo ",c.ammo)
	var journey:bool=h.story.on()
	var frame:=0
	var last:=-1
	var prior:=0
	var stuck:=0
	var x:=0.
	var before_parts:Dictionary={}
	var breaks:=0
	var counts:=[0,0,0,0,0,0]
	var prim:=[0,0,0,0,0,0]
	var loop:bool=h.endless.enabled
	var rejoin:=0
	var active_frames:=0
	while frame<(5300 if loop else 60000) and not h.victory:
		if frame%300==0:print("position ",h.player.position," status ",c.ended," aim ",h.player.rotation.y," gap ",c.gap)
		await ticks(1)
		frame+=1
		if loop and h.endless.choosing:break
		if h.transit.active:
			drive()
			continue
		if leg>=0:
			rest()
			c.arsenal.input_step(1./60.,false,false,false,false)
		active_frames+=1
		if h.stage_id!=last or prior!=c.wave:
			print("frame ",frame," stage ",h.stage_id," wave ",c.wave," kills ",c.kills," HP ",c.hp," armor ",c.armor," ammo ",c.ammo)
			if journey and h.stage_id!=last:print("inventory ",h.story.data())
			last=h.stage_id
			prior=c.wave
		if c.ended<0:
			if loop:break
			check(false,"bot died "+str(frame))
			return
		if c.moves.active():continue
		var goal:Vector3=h.Arena.exit(h.stage_id)+Vector3.FORWARD
		var f:Vector3=h.Arena.factor(h.stage_id)
		var loc:Vector3=h.player.position/f
		if c.ended==1 and h.stage_id>=6:
			var side:float=h.Arena.rail(h.stage_id,false)
			var first:float=h.Arena.entry(h.stage_id)
			var end:float=[-20.,-25.45,-24.,-27.][h.stage_id-6]
			if loc.y<h.Arena.HEIGHT[h.stage_id]-.1:
				if loc.y<.13 and loc.z<first-.5 and absf(loc.x-side)>1.:goal=Vector3(-2,0,first)
				elif absf(loc.x-side)>1.:goal=Vector3(side,0,first)
				else:goal=Vector3(side,0,end)
			elif loc.z>end+.29:goal=Vector3(side,0,end)
			elif absf(loc.x)>1.:goal=Vector3(0,0,end)
			if loop and rejoin<2:
				var entry_z:float=h.Arena.start(h.stage_id).z
				if rejoin==0:
					goal=Vector3(0.,0.,entry_z)
					if absf(loc.x)<.56 and absf(loc.z-entry_z)<.56:rejoin=1
				else:
					goal=Vector3(side,0.,entry_z)
					if absf(loc.x-side)<.66:rejoin=2
		if c.ended==1 and h.stage_id==4 and not loop:
			if not c.field.bonus:
				goal=(Vector3(-5.,0,-1.97) if loc.x> -4.8 else Vector3(-9.24,0,-1.63))*f
			elif loc.x< -4.65:goal=Vector3(-4.38,0,-1.97)*f
			elif loc.z> -5. and loc.x< -2.:goal=Vector3(-.2,0,-4.)*f
		var dest:=Vector3(0,0,-1.)
		var target:Dictionary={}
		var near:=999.
		var eye:Vector3=h.eye.global_position
		for e in h.enemies:
			if not e.alive:continue
			var p:Vector3=e.node.position+Vector3.UP*float(e.size)
			var dist:=eye.distance_to(p)
			if dist>=near or c.cast_segment(eye,p,false).wall:continue
			near=dist
			dest=p
			target=e
		if not target.is_empty():
			stuck=0
			aim(dest)
			if near<2.88 and c.kit50.usable() and target.kind<3 and c.unlock==4 and c.ammo[2]<22:
				if c.try_melee():continue
			if near<3.45 and c.moves.eligible()>=0:
				c.moves.begin_finisher()
				continue
			if near<5.7 and c.flame<=0.:c.equipment("flame")
			if near<3. and c.kit50.usable() and target.kind<3 and (c.ammo[0]<6 or (c.unlock==4 and (c.ammo[2]<16 or c.ammo[3]<3))):
				if c.try_melee():continue
			if c.nade<=0. and near>6.:c.equipment("grenade")
			var mods:RefCounted=c.arsenal
			if not c.moves.active() and c.wait_fire<=0. and c.bfg_time<0.:
				var available:bool=h.parts.applicable(target.key) and target.loss==0
				var part:int=1
				var option:bool=false
				var chosen:=0
				if mods.cutting or ((not journey or h.story.mod(5)) and c.unlock==4 and c.ammo[2]>=50 and counts[5]==0 and near>4.):
					chosen=5
					option=true
				elif mods.tracking>0.:
					chosen=3
					option=true
				elif available and c.ammo[1]>=6 and mods.bolt<=0. and near<26.:
					chosen=1
					option=true
					aim(h.parts.socket(target,part))
				elif c.unlock>=3 and mods.heat>=7 and near<7. and mods.vent<=0.:
					chosen=2
					option=true
				elif (not journey or h.story.mod(3)) and c.unlock==4 and c.ammo[3]>=3 and near>6. and target.kind==3 and mods.guidance<=0. and mods.burst==0:
					chosen=3
					option=true
				elif (not journey or h.story.mod(4)) and c.ammo[0]>=2 and near>7. and near<17. and mods.reel==0. and counts[4]<3 and h.stage_id<6:
					chosen=4
					option=true
				elif not mods.hook.is_empty() and c.ammo[0]>=2:
					chosen=4
				elif c.unlock==4 and c.ammo[3]>0 and target.kind>=3 and near>4.:
					chosen=3
				elif c.unlock>=3 and c.ammo[2]>0 and near>4.:
					chosen=2
				elif c.ammo[0]>=2 and near<3.8:
					chosen=4
				elif c.ammo[0]>0 and near<8.:
					chosen=0
					option=near>4. and mods.magazine>0
				elif c.ammo[1]>0:chosen=1
				else:
					for k in range(c.unlock):
						if c.ammo[k]>0:
							chosen=k
							break
				if journey and not c.slot_unlocked(chosen):
					chosen=0
					option=false
				c.equip_slot(chosen)
				if option:
					option=c.mod_ready()
					if not mods.cutting and mods.tracking==0.:
						mods.input_step(1./60.,false,false,false,false)
				var old_count:int=mods.counts[chosen]
				var loss:int=target.loss
				if option:
					mods.input_step(1./60.,chosen!=4 and chosen!=2,true,true,true)
					if mods.counts[chosen]>old_count:counts[chosen]+=1
				elif c.fire(false):prim[chosen]+=1
				if target.loss!=loss:
					breaks+=1
					before_parts[target.key]=true
			x=sin((frame if journey else active_frames)*.043)*3.2
			goal=Vector3(x,0.,clampf(dest.z+3.,-4.,4.))
			if loop and near>7.5 and c.ammo[0]<5 and h.stage_id==9:goal=dest
			
		elif c.ended!=1:
			stuck+=1
			goal=Vector3(3.*sin((frame if journey else active_frames)*.035),0.,0.)
			if stuck>430 and frame%120==0:
				print("blocked ",h.player.position)
				for e in h.enemies:
					if e.alive:print(e.node.position)
		var looting:bool=journey and not h.story.items.is_empty()
		if looting:goal=h.story.items[0].p
		var dir:Vector3=goal-h.player.position
		dir.y=0.
		var v:Vector3=h.player.basis.inverse()*dir.normalized()
		for key:String in ["walk_forward","walk_back","walk_left","walk_right","jump_small"]:Input.action_release(key)
		if dir.length()>.45:
			Input.action_press("walk_back" if v.z>0 else "walk_forward",absf(v.z))
			Input.action_press("walk_right" if v.x>0 else "walk_left",absf(v.x))
		if not looting and (frame if journey else active_frames)%63==0 and c.ended==0:Input.action_press("jump_small")
	if loop:
		run_to(h.player.position)
		Input.action_release("jump_small")
		print("clear ",h.stage_id,"/",h.endless.layout," depth ",h.endless.depth," ok ",h.endless.choosing," hp ",c.hp," kills ",c.kills," shots ",prim," saws ",c.saws," t ",frame)
		check(h.endless.choosing,"exit with shotgun")
		return
	print("MODS ",counts,"  PRIMARY ",prim,"  DISABLED ",breaks,"  ",before_parts.keys())
	print("result ",c.kills," / ",c.finishes," / ",c.saws," time ",c.elapsed)
	if journey:
		print("campaign end ",h.story.data()," regular kills ",c.regular.counts)
		check(h.story.ids.size()==23 and not h.god_mode and h.difficulty==1,"all twenty-three real pickups on Normal")
	else:check(before_parts.size()==4 and counts.min()>0 and not h.god_mode and h.difficulty==1,"full run with all mods and four target types")
	check(h.victory,"bot finished")
func reel() -> void:
	# Scripted camera/input. All shots and rewards use the live combat routines.
	h.set_menu(false)
	if Doom.active and not Doom.ii:
		print("Using single-barrel campaign")
	var chapters:=[4,0,1,2,3,5,5]
	var lengths:=[279,227,150,178,160,197,245]
	for cut in range(chapters.size()):
		var j:int=chapters[cut]
		h.change_stage(j)
		c.quiet=1.36
		c.toast_time=0.
		var gun:int=[0,1,2,0,3,0,3][cut]
		if cut==6:
			c.wave=3
			for i in range(6):c.spawn(i,3)
			c.quiet=.71
		c.select_gear(gun)
		if cut==0 and Doom.ii:c.toggle_double(true)
		c.toast_time=0.
		c.arms.last_gear=gun
		c.arms.shot_age=3.
		c.arms.swap_age=3.
		var target:Dictionary=h.enemies[0]
		var count:int=lengths[cut]
		var done:=false
		if cut==0:
			h.player.position.x=-1.85
			h.eye.rotation.x=.14
			h.player.rotation.y=-.12
		if cut==6:h.player.position.z=8.2
		if cut==5:
			h.player.position.x=2.49
			h.eye.rotation.x=.19
			h.player.rotation.y=.22
		for k in range(count):
			if k==1:Input.action_press("walk_forward")
			if k==[57,79,49,80,40,80,52][cut]:Input.action_release("walk_forward")
			if (cut==0 or cut==5) and k==27:Input.action_press("walk_right" if cut==0 else "walk_left")
			if k==50:
				Input.action_release("walk_right")
				Input.action_release("walk_left")
			if cut==0:
				if k in [85,150,215]:c.fire(false)
				if k==140:Input.action_press("walk_left")
				if k==178:Input.action_release("walk_left")
				if k==180:c.equipment("grenade")
			if cut==1:
				if k==48:c.fire(true)
				if not done and k>82 and c.moves.eligible()>=0:done=c.moves.begin_finisher()
				if k==151:c.select_gear(0)
				if k==186:c.fire(false)
			if cut==2:
				if k in [26,35,44,55,64,76,87]:c.fire(false)
				if k==68:c.moves.begin_dash(Vector3.FORWARD)
				if k==117:c.fire(true)
			if cut==3:
				if k>75 and not done and target.alive and h.player.position.distance_to(target.node.position)<2.57:done=c.try_melee()
				if k==141:c.fire(false)
			if cut==4:
				if k==43 or k==102:c.fire(false)
				if k==79:c.moves.begin_dash(Vector3(1.,0.,-.21))
			if cut==5:
				if k==69 or k==107:c.fire(false)
				if k>114 and c.moves.eligible()>=0 and not done:done=c.moves.begin_finisher()
			if cut==6:
				if k==61:c.fire(false)
				if k==117:c.begin_bfg()
				if k==102:c.moves.begin_dash(Vector3(-1.,0,0))
				if k==194:c.fire(false)
			if not target.alive:
				var nearest:=99.
				for e in h.enemies:
					if not e.alive:continue
					var far:float=h.player.position.distance_to(e.node.position)
					if far<nearest:
						target=e
						nearest=far
			if target.alive and not c.moves.active():
				var p:Vector3=target.node.position+Vector3.UP*float(target.size)*1.13
				var d:Vector3=p-h.eye.global_position
				var bias:=.036 if k<53 else .115
				h.player.rotation.y=lerp_angle(h.player.rotation.y,atan2(-d.x,-d.z),bias)
				h.eye.rotation.x=lerpf(h.eye.rotation.x,atan2(d.y,Vector2(d.x,d.z).length()),bias)
			await ticks(1)
		Input.action_release("walk_forward")
		print("REEL ",cut," / map ",j+1," kills ",c.kills," glory ",c.finishes," saw ",c.saws," HP ",c.hp," ammo ",c.ammo)

func profile(_args:PackedStringArray) -> void:
	# A throwaway profile is mandatory for this persistence test.
	if OS.get_environment("GLUTKERN_TEST_PROFILE")!=ProjectSettings.globalize_path("user://"):
		check(false,"use an isolated test directory")
		return
	h.can_fps=true
	var joy:=InputEventJoypadButton.new()
	joy.button_index=JOY_BUTTON_RIGHT_SHOULDER
	joy.pressed=true
	h._unhandled_input(joy)
	joy.pressed=false
	h._unhandled_input(joy)
	check(c.gear==1,"controller quick-swap")
	joy.pressed=true
	h._unhandled_input(joy)
	h.advance_pad_wheel(.23,Vector2.UP)
	check(h.wheel,"controller wheel")
	h.wheel_step(Vector2.UP)
	joy.pressed=false
	h._unhandled_input(joy)
	check(c.gear==0 and not h.wheel,"controller wheel selection")
	h.advance()
	h.difficulty=2
	h.aim_sens=1.5
	c.test_mode=false
	h.save_run()
	c.test_mode=true
	h.checkpoint.clear()
	h.stage_id=0
	h.difficulty=0
	h.aim_sens=.5
	h.read_save()
	check(h.stage_id==1 and h.checkpoint.ammo[2]>=44 and h.difficulty==2 and h.aim_sens==1.5,"save reload")
	for id:int in [5,6,7,8,9]:
		h.stage_id=id
		h.checkpoint["hp"]=71+id
		c.test_mode=false
		h.save_run()
		c.test_mode=true
		h.stage_id=0
		h.checkpoint.clear()
		h.read_save()
		check(h.stage_id==id and h.checkpoint.hp==71+id,"old and new save ID")
	h.change_stage(1)
	print("QA PROFILE controller actions, settings, original finale and new save IDs")

func lab_check(args:PackedStringArray)->void:
	var l:RefCounted=h.lab
	var m:Node=c.moves
	var before:int=h.stage_id
	var ck:Dictionary=h.checkpoint.duplicate(true)
	var take:=h.opt(args,"--frames") as String
	var show:=not take.is_empty()
	h.practice_map(h.NAMES.size())
	await ticks(3)
	check(l.active and h.practice and not h.inspect_open,"lab accessible")
	var signatures:Dictionary={}
	var executed:=0
	var count:=0
	if show:
		h.set_physics_process(false)
		await snap(take+"/lab.png")
	for j in 12:
		for v in 4:
			if show and not args.has("--all") and not [0,2,20,36,38,45,46].has(j*4+v):continue
			l.actor=j
			l.variant=v
			l.prepare()
			l.reel=show
			h.move_enemies()
			var e:Dictionary=h.enemies[0]
			c.hp=41
			c.ammo.assign([0,0,0,0])
			var title:String=l.B.plan(l.key(),v).title
			check(l.play(),title+" start")
			check(not l.play() and not c.fire(false),title+" lock")
			var pitch:float=h.eye.rotation.x
			var yaw:float=h.player.rotation.y
			var fov:float=h.eye.fov
			var n:=0
			var hits:=0
			var ref:=0
			var stages:Dictionary={}
			var times:Dictionary={}
			for off in [-10,-4,0,4,10,16]:times[ceili(m.impact*60.-.00001)+off]=true
			while m.active() and n<240:
				n+=1
				h.move_enemies()
				l.step(1./60.)
				if m.inflicted and hits==0:
					hits+=1
					count+=m.pieces.emitted
					check(m.pieces.emitted>=2 and not e.alive,title+" fracture")
					check(c.kills==1 and c.finishes==1 and c.hp==66 and c.ammo[0]==1 and c.ammo[1]==4,title+" commit")
				if m.active() and not m.inflicted:
					check(e.alive and c.hp==41 and c.finishes==0,title+" windup")
				if m.active():
					stages[hash([m.gloves.position.round(),m.gloves.rotation,m.other.position.round(),m.hands.knife.position.round(),m.hands.knife.visible])]=true
					ref=hash([ref,m.gloves.position.round(),m.other.position.round(),m.gloves.rotation,m.hands.knife.rotation,m.hands.knife.visible,n,m.pieces.emitted if hits else 0])
				if show and times.has(n) and (not args.has("--plates") or n-ceili(m.impact*60.-.00001) in [-4,10]):await snap(take+"/%02d-%02d.png"%[j*4+v,n])
			check(hits==1 and c.kills==1 and c.finishes==1 and c.hp==66 and c.ammo[0]==1 and c.ammo[1]==4 and not m.active(),title+" single payout")
			check(stages.size()>=16 and not signatures.has(ref),title+" motion")
			signatures[ref]=true
			check(is_equal_approx(h.eye.rotation.x,pitch) and is_equal_approx(h.eye.fov,fov) and is_equal_approx(h.player.rotation.y,yaw) and absf(h.eye.rotation.z)<.001,title+" camera restored")
			check(not m.gloves.visible and not m.hands.knife.visible,title+" hands reset")
			print("CLIP ",j*4+v," ",l.key()," ",title," / ",m.plan.act," / frames ",n," / parts ",m.pieces.emitted)
			executed+=1
			await ticks(2)
	if not show:
		check(executed==48 and count==142 and signatures.size()==48,"all routes")
		l.prepare()
		l.play()
		await ticks(10)
		h.set_menu(true)
		var prev:float=m.timer
		await ticks(6)
		check(is_equal_approx(prev,m.timer),"paused")
		h.set_menu(false)
		h.return_campaign()
		check(h.inspect_open and not l.active and not h.practice and h.stage_id==before and not m.active() and m.pieces.parts.is_empty() and h.checkpoint==ck,"lab isolation")
	print("FINISHERS ",executed," / ",count," fragments / ",signatures.size()," motion sequences")
func snap(path:String)->void:
	await get_tree().process_frame
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var im:=get_viewport().get_texture().get_image()
	check(im.save_png(path)==OK,"save "+path)

func gallery(short_version:bool)->void:
	var l:RefCounted=h.lab
	l.reel=true
	h.practice_map(h.NAMES.size())
	c.audible=true
	var seq:Array=[0,1,2,3,7,9,12,16,20,21,26,29,33,38,43,44,45,46,47] if short_version else range(48)
	for k:int in seq:
		var j:=floori(k/4.)
		var area:int=[4,0,1,2,5,4,4,2,3,5,3,5][j]
		if h.stage_id!=area:h.change_stage(area)
		l.actor=j
		l.variant=k%4
		l.slow=short_version and k in [0,20,29,46]
		l.prepare()
		c.audible=true
		c.song.volume_db=-28.
		print("TAKE ",k," ",l.key()," time ",Engine.get_physics_frames())
		await ticks(13 if short_version else 11)
		check(l.play(),"Start "+l.key())
		await ticks(ceili(c.moves.finish*60./(.40 if l.slow else 1.))+1)
		check(not c.moves.active() and c.finishes==1,"Complete "+l.key())
		await ticks(20 if short_version else 17)
	print("TAKES COMPLETE ",seq.size())

func directions()->void:
	var l:RefCounted=h.lab
	var m:Node=c.moves
	var st:int=h.stage_id
	var old:Dictionary=h.checkpoint.duplicate(true)
	h.set_menu(true)
	h.mission_btn.pressed.emit()
	check(h.directory.opened() and h.directory.footer[1].visible,"practice menu lab")
	h.directory.footer[1].pressed.emit()
	await ticks(3)
	check(l.active and not h.inspect_open,"lab open")
	var pad:=InputEventJoypadButton.new()
	pad.pressed=true
	pad.button_index=JOY_BUTTON_DPAD_RIGHT
	l.event(pad)
	pad.button_index=JOY_BUTTON_DPAD_DOWN
	l.event(pad)
	pad.button_index=JOY_BUTTON_Y
	l.event(pad)
	check(l.actor==1 and l.variant==1 and l.slow,"pad select and slow")
	pad.button_index=JOY_BUTTON_A
	l.event(pad)
	await ticks(22)
	check(m.active() and m.timer<.18 and m.plan.id=="POSS" and m.plan.slot==1,"lab pad timing")
	pad.button_index=JOY_BUTTON_DPAD_LEFT
	l.event(pad)
	check(l.actor==1,"reject change during attack")
	h.set_menu(true)
	await ticks(5)
	h.return_campaign()
	check(h.stage_id==st and h.checkpoint==old and not m.active() and not l.active,"leave during attack")
	h.set_menu(false)
	h.practice_map(h.NAMES.size())
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=KEY_4
	l.event(ev)
	ev.keycode=KEY_F
	l.event(ev)
	check(m.active() and m.plan.slot==3,"lab keyboard")
	await ticks(112)
	check(not l.running and not m.active() and h.enemies[0].alive,"lab repeat")
	# Verify all traditional aim routes and the equipment-filtered animation
	# independently. Never force a slot in the live controller.
	var total:=0
	var actions:Dictionary={}
	for j in 12:
		for v in 4:
			l.actor=j
			l.prepare()
			var e:Dictionary=h.enemies[0]
			e.stagger07=2.75
			e.heading=PI*.5 if v==2 else 0.
			m.recent.clear()
			if v==3:h.player.position.y=e.node.position.y+.9
			aim(e.node.position+Vector3.UP*float(e.size)*(1.70 if v==0 else .95))
			check(m.route(e)==v,"aim route "+l.key()+str(v))
			actions[l.B.plan(l.key(),v).act]=true
			var chosen:int=m.pick49(e)
			var selected:Dictionary=h.parts.prepare(e.key,chosen if chosen<4 else 1,0)
			m.draw_status()
			var title:String=m.Index49.label(e.key,chosen,selected)
			check(m.callout.text.ends_with(title) and m.callout.visible,"preview "+title)
			check(m.eligible()==0 and m.begin_finisher() and m.target==0 and m.plan.variant==chosen and m.plan.title==title,"target "+title)
			if not m.active():continue
			check(m.Index49.available(c,e,chosen),"live equipment")
			var step:=0
			while m.active() and step<240:
				h.move_enemies()
				m.walk_override(1./60.,Vector3.ZERO)
				c.step(1./60.,false)
				step+=1
			check(not m.active() and c.finishes==1 and c.kills==1 and not e.alive,"live attack "+title)
			total+=1
			await ticks(1)
	check(total==48 and actions.size()==14,"all original aim routes and their equipment-filtered results")
	l.actor=0
	l.prepare()
	var imp:Dictionary=h.enemies[0]
	imp.stagger07=2.
	aim(imp.node.position+Vector3.UP)
	check(m.route(imp)==1,"frontal")
	m.recent[imp.key]=1
	check(m.route(imp)!=1,"no neutral repeat")
	aim(imp.node.position+Vector3.UP*.43)
	check(m.route(imp)==2,"low angle")
	m.begin_dash(Vector3.FORWARD)
	check(m.route(imp)==3,"dash contextual")
	h.return_campaign()
	check(not h.practice and not l.active and h.stage_id==st and h.checkpoint==old,"save isolation")
	print("TARGETING ",total," / ",actions.size()," techniques / preview, aim, flank, low, dash, jump, gamepad, keyboard, replay and exit")

func run_to(goal:Vector3)->float:
	var flat:=goal-Vector3(h.player.position)
	flat.y=0.
	var v:Vector3=h.player.basis.inverse()*flat.normalized()
	for key:String in ["walk_forward","walk_back","walk_left","walk_right"]:Input.action_release(key)
	if flat.length()>.24:
		Input.action_press("walk_back" if v.z>0 else "walk_forward",absf(v.z))
		Input.action_press("walk_right" if v.x>0 else "walk_left",absf(v.x))
	return flat.length()

func routes()->void:
	for map:int in h.Arena.ORDER:
		for side:float in [-1.,1.]:
			h.change_stage(map)
			await ticks(5)
			c.quiet=.05
			var x:float=h.Arena.rail(map,side>0.) if map>=6 else side*3.1*h.Arena.WIDTH[map]
			var z:float=(h.Arena.entry(map)+.73) if map>=6 else h.player.position.z
			var path:Array[Vector3]=[Vector3(x,0,z),Vector3(x,0,2.6)]
			if map>=6:
				path.append(Vector3(x,0,h.Arena.TOP[map]+1.78))
			else:
				path.append(Vector3(-x*.81,0,3.8))
			var peak:=0.
			var launch:=0
			var fired:=0
			var path_start:Vector3=h.player.position
			for i in 840:
				await ticks(1)
				if c.ended<0:break
				if not c.orbs.is_empty():fired+=1
				peak=maxf(peak,h.player.position.y)
				var goal:=path[0]
				if run_to(goal)<.75:
					path.pop_front()
					if path.is_empty():break
				if i in [3,67,145,260,390,540] and goal.distance_to(h.player.position)>5.:
					if c.moves.begin_dash(goal-h.player.position):launch+=1
				if map<6 and i in [69,91,150,172,221,243,304,326,389,411]:Input.action_press("jump_small")
				else:Input.action_release("jump_small")
			Input.action_release("jump_small")
			run_to(h.player.position)
			var end:Vector3=h.player.position
			print("route ",map," side ",side," from ",path_start," to ",end," high ",peak," hp ",c.hp," projectile ticks ",fired," dash ",launch," remaining ",path)
			check(c.hp>0 and launch>=1 and (fired>0 or c.hp<100),"live fire "+str(map))
			if map>=6:check(peak>=h.Arena.HEIGHT[map]-.2 and path.is_empty(),"upper deck "+str(map))
			else:check(path.is_empty(),"crossing "+str(map))

func modules(take:String)->void:
	var l:RefCounted=h.lab
	var m:Node=c.moves
	h.practice_map(h.NAMES.size())
	await ticks(3)
	h.set_physics_process(false)
	var count:=0
	for j in [6,7,8,11]:
		l.actor=j
		for mask in h.parts.states(l.key()):
			l.loss=mask
			l.prepare()
			var actor:Dictionary=h.enemies[0]
			h.move_enemies()
			if take!="":await snap(take+"/parts%d%d.png"%[j,mask])
			var muzzle:Vector3=actor.node.position+Vector3.UP*actor.size*1.12
			actor.aim=h.eye.global_position
			actor.close48=false
			c.doom_attack(actor,muzzle,(actor.aim-muzzle).normalized(),6.)
			# The lab sets hp=1. The Cyberdemon is already in its final phase.
			var expected_count:int=([2 if j==6 else 3,1,1,0][mask] if j<8 else ((7 if j==11 else 3) if not mask else (1 if j==8 else 0)))
			check(c.orbs.size()==expected_count,"volley "+l.key()+str(mask))
			if j==8:
				if mask:check(c.orbs[0].get("lob",false),"grenades replace plasma")
				for fr in "ABCDEF":
					var slot:Array=h.bank["BSPI"+fr+"1"]
					var tex:Texture2D=h.parts.get_frame("BSPI"+fr+"1",mask,slot[0])
					var im:Image=tex.get_image()
					var x:=roundi(im.get_width()*.5+float(slot[2])*(1. if slot[1] else -1.))
					check((im.get_pixel(x,6).a>.5)==(mask==0),"turret mirror "+fr)
					check(slot[1]==(fr in "DEF"),"mirrored bank")
			if j==11 and mask:check(c.field.rings.size()>0,"disarmed stomp")
			if j<8 and mask in [1,2] and not c.orbs.is_empty():
				check(c.orbs[0].mesh.position.distance_to(h.parts.socket(actor,3-mask))<.001,"live socket")
			if mask==3 or (j>=8 and mask):
				actor.node.position.z+=1.55
				actor.close48=true
				c.hp=100
				c.invuln=0.
				c.armor=0
				c.doom_attack(actor,muzzle+Vector3.BACK*1.55,Vector3.BACK,1.63)
				check(c.hp<100,"disarmed attack")
			for v in 4:
				l.variant=v
				l.prepare()
				var e:Dictionary=h.enemies[0]
				h.move_enemies()
				c.hp=41
				c.ammo.assign([0,0,0,0])
				check(l.play(),"test play")
				var no_arm:bool=bool(mask&(2 if j==6 else 1))
				if v==2 and j<8:check((m.plan.cut!="arm")==no_arm,"arm fallback")
				if v==2 and j==11:check((m.plan.cut=="arm")==(mask==0),"rocket fallback")
				check(m.plan.loss==mask,"state carried")
				var frame:=0
				while m.active() and frame<240:
					frame+=1
					h.move_enemies()
					l.step(1./60.)
					if frame==18:
						var expected:Texture2D=h.parts.get_frame(m.plan.pose,mask,h.bank[m.plan.pose][0])
						var current:Texture2D=m.skin55 if m.skin55 else expected
						check(e.sprite.texture==current and e.node.get_node("Silhouette").texture==current,"pose + shadow")
						if m.skin55:
							var base:Image=h.parts.source(m.plan,h.bank)
							var restored:=0
							for y in base.get_height():
								for x in base.get_width():
									if base.get_pixel(x,y).a<.45 and m.canvas55.get_pixel(x,y).a>=.45:restored+=1
							check(restored==0,"never restore a missing module")
						if mask:check(expected!=h.bank[m.plan.pose][0],"damaged pose")
						if take!="" and v==2:await snap(take+"/cut%d%d.png"%[j,mask])
				# A type-3 death contributes one separate, now immediate backpack.
				var reward:=[6,20,34,3] if e.kind==3 else [1,4,6,1]
				check(not m.active() and c.kills==1 and c.finishes==1 and c.hp==66 and c.ammo==reward,"one payout "+str([e.key,c.ammo]))
				c.loot58.tick(c,.4)
				check(c.ammo==reward and c.loot58.ground.is_empty(),"no late backpack "+e.key)
				if mask:check(c.corpses.is_empty(),"no intact death")
				check(m.pieces.cache.has(m.pieces.cache_id(m.plan))!=bool(m.plan.personal),"only reusable poses cached")
				count+=1
			print(l.key()," mask ",mask," / 4 actions")
		if j>=8:
			l.loss=0
			l.prepare()
			var demon:Dictionary=h.enemies[0]
			demon.hp=206 if j==8 else 1560
			demon.total=demon.hp
			c.select_gear(1)
			for ix in (1 if j==8 else 3):
				c.wait_fire=0.
				c.arsenal.bolt=0.
				aim(h.parts.socket(demon,1))
				check(c.fire(true) and demon.alive,"precision single "+l.key())
			check(demon.loss==1,"lost single "+l.key())
			continue
		for first in [1,2]:
			l.loss=0
			l.prepare()
			var e:Dictionary=h.enemies[0]
			e.total=215 if j==6 else 370
			e.hp=e.total
			e.hardpoints=[46,46] if j==6 else [64,64]
			c.select_gear(1)
			for bit:int in [first,3-first]:
				c.wait_fire=0.
				c.arsenal.bolt=0.
				aim(h.parts.socket(e,bit))
				check(c.fire(true) and e.loss&bit and e.alive,"precision "+str(j)+"/"+str(bit))
				h.move_enemies()
			check(e.loss==3,"independent sides")
	h.return_campaign()
	for map in [0,6,7,8,9]:
		h.change_stage(map)
		h.set_menu(false)
		await ticks(3)
		for a in h.enemies:
			if a!=h.enemies[0]:
				a.alive=false
				a.node.hide()
		var e:Dictionary=h.enemies[0]
		e.stagger07=2.7
		e.node.position=Vector3(0,.01,2.)
		for d:float in [5.55,5.1,4.5,3.8,3.54,2.7]:
			h.player.position=Vector3(0,.01,2.+d)
			aim(e.node.position+Vector3.UP*e.size)
			h.move_enemies()
			var value:float=e.sprite.material_override.get_shader_parameter("signal_value")
			check((value>0.)==(d<5.3),"rim "+str(d))
			if d<5.3:check(m.eligible()==0,"near target")
			if d>5.3:check(m.eligible()<0,"outside")
			if take!="" and d in [4.5,2.7]:await snap(take+"/outline%d-%d.png"%[map,int(d)])
		h.player.rotation.y+=PI*.51
		check(m.eligible()<0,"facing away")
		aim(e.node.position+Vector3.UP*e.size)
		var wall:Node3D=h.arch.box(Vector3(0,1.9,3.29)/h.Arena.factor(map),Vector3(4.,4.,.23),"wall",true)
		await ticks(3)
		check(m.eligible()<0 and not m.begin_finisher(),"wall")
		if take!="":await snap(take+"/wall%d.png"%map)
		wall.queue_free()
		if take!="":
			h.change_stage(map)
			aim(Vector3(0,4.2,-11.))
			h.move_enemies()
			await ticks(4)
			await snap(take+"/arena%d.png"%map)
	print("MODULES ",count," / precision, volleys, melee, shadow, reward, split cache, outline, distance, aim, occlusion")

# Scripted camera/input on the same maps, waves, collisions, pickups and
# draft used by the game. Force a damage cue so both alert tiers are visible.
func showcase()->void:
	# One continuous campaign take. Only camera and input decisions are scripted.
	seed(31012)
	h.select_mode(true)
	h.set_menu(false)
	await ticks(6)
	var t=h.transit
	var count:=0
	var last:=-1
	var old:=false
	var finish:=-1
	var start:int=c.score.starts
	while count<1730:
		count+=1
		await ticks(1)
		if count%120==0:print("Take ",count," walked ",h.player.position," HP ",c.hp," heat ",c.score.mix," ammo ",c.ammo)
		if old!=c.score.hot:
			print("Music edge at ",count," hot ",c.score.hot," position ",c.song.get_playback_position())
			old=c.score.hot
		if t.active:
			if count>88:
				if t.pad==1 and last<0:
					last=count
					rest()
				if last<0 or count-last>32:drive()
				else:
					h.eye.rotation.x=lerpf(h.eye.rotation.x,-.14,.097)
					rest()
			continue
		if leg>=0:
			rest()
			print("Hangar entered at ",count," swings ",t.grabbed)
		if c.ended<0:break
		if c.ended==1:
			if finish<0:
				finish=count
				print("Clear ",count," HP ",c.hp," kills ",c.kills)
			var delta:=count-finish
			var to:=Vector3(0.,2.8,-25.)
			var sight:Vector3=h.eye.global_position
			aim(sight+(-h.eye.global_basis.z).slerp((to-sight).normalized(),.053))
			if delta>46 and h.player.position.z> -13.:run_to(to)
			else:rest()
			if delta>=245:break
			continue
		var goal:=Vector3(0.,0.,0.)
		var target:Dictionary={}
		var nearest:=99.
		var eye:Vector3=h.eye.global_position
		for e:Dictionary in h.enemies:
			if not e.alive:continue
			var pos:Vector3=e.node.position+Vector3.UP*e.size
			var dist:=eye.distance_to(pos)
			if dist>=nearest or c.cast_segment(eye,pos,false).wall:continue
			nearest=dist
			target=e
		var at:=Vector3(0.,1.4,-20.)
		if not target.is_empty():
			at=target.node.position+Vector3.UP*target.size
			goal=at if nearest>5. else h.player.position
			if c.quiet>0.:goal=h.player.position
			var diff:Vector3=at-eye
			if (-h.eye.global_basis.z).dot(diff.normalized())>.996 and nearest<7.2 and c.quiet<=0. and c.score.mix>.86 and c.wait_fire<=0.:
				if c.ammo[0]==0 and nearest<3.:
					if c.try_melee():continue
				else:c.fire(false)
		elif c.wave==1:goal=Vector3(0,0,1.8)
		else:goal=h.player.position
		if not c.moves.active():
			aim(eye+(-h.eye.global_basis.z).slerp((at-eye).normalized(),.137))
			run_to(goal)
	rest()
	print("Film frames physics ",count," HP ",c.hp," kills ",c.kills," play calls delta ",c.score.starts-start)
	check(t.done and t.drops==0 and t.grabbed==1 and c.ended==1 and c.kills==5 and c.score.starts==start and c.score.mix==0.,"continuous course, two waves, single music transport")

func jumps()->void:
	for map:int in [6,7,8,9]:
		h.change_stage(map)
		c.quiet=.05
		var goal:=Vector3(.28,3.,-8.) if map==6 else Vector3(-5.,5.,-7.)
		var from:=Vector3(-12.2,3.04,-8.) if map==6 else Vector3(-16.75,5.04,-7.)
		if map==8:
			from=Vector3(-15.45,4.04,-6.)
			goal=Vector3(-2.87,4.,-6.)
		elif map==9:
			from=Vector3(-18.1,5.54,-6.)
			goal=Vector3(-6.,5.5,-6.)
		h.player.position=from
		await ticks(6)
		var high:float=0.
		var fired:=false
		for i in 145:
			run_to(goal)
			if i in [0,20]:Input.action_press("jump_small")
			else:Input.action_release("jump_small")
			if i in [39,56] and h.player.position.distance_to(goal)>4.:c.moves.begin_dash(Vector3.RIGHT)
			await ticks(1)
			high=maxf(h.player.position.y,high)
			fired=fired or not c.orbs.is_empty()
		run_to(h.player.position)
		print("air route ",map," from ",from," to ",h.player.position," peak ",high," inbound ",fired," hp ",c.hp)
		check(high>from.y+1.6 and fired and h.player.is_on_floor() and goal.distance_to(h.player.position)<1.9 and c.hp>0,"double jump with air dash")

func hook_routes()->void:
	for map in [8,9]:
		h.change_stage(map)
		h.set_menu(false)
		await ticks(6)
		c.quiet=.05
		var x:float=h.Arena.rail(map,true)
		h.player.position=Vector3(x-9.2,.05,9.) if map==8 else Vector3(9.8,2.38,8.85)
		var target:Dictionary=h.enemies[2]
		c.equip_slot(4)
		await ticks(3)
		print("line ",c.current_slot()," ",target.key," ",target.node.position," wall ",c.cast_segment(h.eye.global_position,c.arsenal.centre(target),false))
		var original:Vector3=h.player.position
		var prev:=original
		var largest:=0.
		var high:=0.
		var steered:=false
		var airborne:=false
		var incoming:=false
		aim(c.arsenal.centre(target))
		check(c.fire(true),"hook launched "+str(map))
		var began:bool=c.arsenal.active(c.arsenal.hook)
		for j in 153:
			if j==7:Input.action_press("walk_left")
			if j==13:Input.action_release("walk_left")
			if j==21:
				airborne=not h.player.is_on_floor()
				Input.action_press("jump_small")
			if j==22:Input.action_release("jump_small")
			if j>21:run_to(Vector3(x,0.,-5.8))
			await ticks(1)
			largest=maxf(largest,prev.distance_to(h.player.position))
			prev=h.player.position
			high=maxf(high,prev.y)
			steered=steered or (j>9 and absf(h.player.velocity.dot(h.player.basis.x))>1.5)
			incoming=incoming or not c.orbs.is_empty()
		run_to(h.player.position)
		print("HOOK ",map," from ",original," end ",prev," max step ",largest," high ",high," inbound ",incoming," steering ",steered," HP ",c.hp)
		check(began and steered and airborne and c.arsenal.hook.is_empty() and largest<.68 and prev.y>=h.Arena.mid(map)-.22 and h.player.is_on_floor() and (incoming or c.hp<100) and c.hp>0,"hook landing "+str(map))

# Isolated fixture. Ammo and targets here never enter the Normal campaign.
func bench(slot:int)->Dictionary:
	c.round_reset()
	c.quiet=100.
	c.ammo.assign([10,30,100,8])
	h.player.position=Vector3(0,.01,18.)
	h.player.velocity=Vector3.ZERO
	for e in h.enemies:e.alive=e.id==0
	var enemy:Dictionary=h.enemies[0]
	enemy.node.position=Vector3(0,.01,10.)
	enemy.hp=900
	c.equip_slot(slot)
	aim(c.arsenal.centre(enemy))
	return enemy

func arsenal_checks()->void:
	h.change_stage(8)
	h.set_menu(false)
	await ticks(5)
	var a:RefCounted=c.arsenal
	var dt:=1./60.
	for slot in 7:
		bench(slot)
		var pool:int=[0,1,2,3,0,2,2][slot]
		var cost:int=[1,1,1,1,2,0,16][slot]
		var before:Array=c.ammo.duplicate()
		before[pool]-=cost
		if slot==5:
			c.bfg_cells=1
			check(not c.fire(true),"no BFG alt fire")
		check(c.current_slot()==slot and c.fire(false) and c.ammo==before and not c.fire(false),"primary and cadence "+str(slot))
		if slot==5:
			await ticks(34)
			check(c.bfg_cells==0 and c.bfg_time>.54 and c.sticky.size()==1,"delayed orb")
			await ticks(38)
		c.equip_slot((slot+1)%7)
		check(c.current_slot()!=slot,"switch "+str(slot))
		bench(slot)
		c.ammo.fill(0)
		c.bfg_cells=0
		check(not c.fire(false),"dry primary "+str(slot))
		c.wait_fire=0.
		for frame in 86:a.input_step(dt,true,true,frame==0,frame==0)
		check(c.ammo==[0,0,0,0] and c.sticky.is_empty() and not a.cutting and a.heat==0 and a.burst==0 and a.magazine==3 and a.bolt==0. and (a.active(a.hook)==(slot==4)),"dry mod "+str(slot))
		c.equip_slot((slot+1)%7)
		check(a.hook.is_empty() and a.tracking==0. and a.cut==0.,"swap state")
		print("WEAPON ",slot," / ",a.name_for(slot)," / primary ",cost,", empty, switch")
	var foe:Dictionary=bench(0)
	var wired:int=a.attached_count
	var blew:int=a.detonations
	for i in 3:
		check(c.fire(true),"load sticky")
		await ticks(24)
		if i==0:
			check(a.attached_count==wired+1 and a.detonations==blew and c.sticky[0].attached==0,"sticky fuse")
	check(a.detonations>blew and a.magazine==0 and c.ammo[0]==7 and not c.fire(true),"three shells")
	c.equip_slot(1)
	await ticks(23)
	check(a.magazine==1,"one shell restored in background")
	foe=bench(1)
	aim(h.parts.socket(foe,1))
	a.input_step(dt,false,true,false,true)
	check(foe.loss==0,"scope does not fire")
	a.input_step(dt,true,true,true,false)
	check(foe.loss==1 and foe.alive and c.ammo[1]==24,"precision breaks turret with six rounds")
	await ticks(31)
	check(c.wait_fire==0. and not c.fire(true),"bolt cooldown")
	c.equip_slot(2)
	await ticks(23)
	check(a.bolt==0.,"bolt ready after switch")
	for tier in [1,2,3]:
		foe=bench(2)
		foe.node.position.z=12.
		aim(a.centre(foe))
		check(not c.fire(true),"cold")
		c.ammo[2]=tier*7
		for i in tier*7:
			check(c.fire(false),"plasma stream")
			await ticks(6)
		c.equip_slot(1)
		c.equip_slot(2)
		var prev:int=foe.hp
		check(a.heat==7*tier and c.ammo[2]==0 and c.fire(true),"stored heat")
		check(a.heat==0 and prev-foe.hp==[0,48,93,155][tier] and not c.fire(true),"blast tiers "+str(tier))
	foe=bench(3)
	for i in 20:a.input_step(dt,false,true,false,i==0)
	check(a.tracking>0. and not c.fire(true),"lock time")
	a.input_step(dt,false,false,false,false)
	check(a.tracking==0. and a.seeker.is_empty(),"release")
	for i in 30:a.input_step(dt,false,true,false,i==0)
	check(a.tracking>=a.AIM_TIME,"lock")
	c.equip_slot(0)
	check(not a.active(a.seeker) and a.tracking==0.,"change clears lock")
	c.equip_slot(3)
	for i in 30:a.input_step(dt,false,true,false,i==0)
	var count:int=a.shots_sent
	check(c.fire(true) and a.shots_sent==count+1 and c.ammo[3]==5 and a.burst==2,"salvo start")
	foe.node.position.x=2.
	await ticks(6)
	check(c.sticky.size()>0 and c.sticky[0].v.x>1. and a.burst==2,"guided turn")
	await ticks(12)
	check(a.shots_sent==count+3 and a.burst==0 and not c.fire(true),"staggered launch")
	await ticks(100)
	check(a.guidance==0. and foe.hp<900,"moving target struck")
	foe=bench(4)
	check(c.fire(true) and c.ammo[0]==10,"hook has no shell cost")
	a.detach()
	check(not c.fire(true) and a.reel>0.,"reel")
	a.tick(3.5)
	check(c.fire(true),"rearmed hook")
	foe=bench(6)
	var second:Dictionary=h.enemies[1]
	second.alive=true
	second.node.position=Vector3(2.,.01,8.)
	second.hp=900
	for i in 50:a.input_step(dt,false,true,false,i==0)
	check(not c.fire(true) and a.cutting and a.cut>.8,"blade winds")
	a.input_step(dt,false,false,false,false)
	check(not a.cutting and a.cut==0. and c.ammo[2]==100,"release refunds")
	for i in 50:a.input_step(dt,false,true,false,i==0)
	c.equip_slot(2)
	check(not a.cutting and a.cut==0.,"swap cancels")
	c.equip_slot(6)
	for i in 80:a.input_step(dt,false,true,false,i==0)
	a.input_step(dt,true,true,true,false)
	check(a.sheets.size()==1 and a.blade_cd>0. and c.ammo[2]==50 and not c.fire(true),"projected blade")
	await ticks(30)
	check(foe.hp==595 and second.hp==595,"sweep hits two once "+str([foe.hp,second.hp]))
	print("MODS 3+reload, turret, 7/14/21, moving lock, pull cooldown, blade double")

func fragments(folder:String)->void:
	h.set_menu(false)
	h.change_stage(8)
	await ticks(6)
	c.quiet=200.
	h.player.position=Vector3(0,.01,15.)
	var fx:RefCounted=c.regular
	var foe:Dictionary=h.enemies[0]
	var tested:=0
	var seen:Dictionary={}
	for k in fx.Book.BOOK.keys():
		for mask in h.parts.states(k):
			for source in ["bolt","buck","double","rocket","plasma","blade"]:
				c.spawn(0,1,k,Vector3(0,.01,11.))
				foe.node.position=Vector3(0,.01,11.)
				foe.size=c.SIZES.get(k,1.)
				foe.node.scale=Vector3.ONE*foe.size
				foe.hp=40
				foe.key=k
				foe.loss=mask
				if k=="WARD":
					foe.spent56=true
					c.duel56.open_contact(c,foe)
				foe.stagger07=1.
				foe.plate=0
				aim(foe.node.position+Vector3.UP*foe.size)
				h.move_enemies()
				var prior:int=c.kills
				var awards:int=c.finishes
				foe.wounds.strike(foe,h.player.position,foe.node.position+Vector3.UP*foe.size,source,83)
				c.damage(0,9999,source)
				check(not foe.alive and c.kills==prior+1 and c.finishes==awards,"ordinary kill once")
				check(fx.recent.get("key")==k and fx.recent.get("source")==source and fx.recent.get("loss")==mask and fx.recent.count>=2,"split "+str([k,source,mask]))
				if k=="TROO":seen[source]=fx.recent.get("cut")
				if not fx.recent.is_empty():
					var cut:Dictionary=h.parts.prepare(k,0,mask)
					var im:Image=h.parts.source(cut,h.bank)
					var pixels:=0
					# Wounded regions are never cached. Derive their original
					# offsets from the spawned body, before the first motion step.
					check(not fx.pieces.cache.has("@individual"),"private wound surface")
					for part in fx.pieces.parts:
						var tile:Image=part.obj.texture.get_image()
						var dp:Vector3=part.base.inverse()*(-part.contact)/float(part.pixel)
						var centre:=Vector2(im.get_size())*.5+Vector2(dp.x*(-1. if part.obj.flip_h else 1.),-dp.y)
						var origin:=Vector2i((centre-Vector2(tile.get_size())*.5).round())
						for y in tile.get_height():
							for x in tile.get_width():
								if tile.get_pixel(x,y).a<.5:continue
								pixels+=1
								check(im.get_pixelv(origin+Vector2i(x,y)).a>=.5,"never recreate lost pixels")
					check(pixels>5,"visible pixels")
				tested+=1
				fx.reset()
	check(seen.bolt=="neck" and seen.buck=="waist" and seen.double=="cross" and seen.rocket=="burst","distinct cuts")
	fx.limit=12
	for n in 30:
		c.spawn(0,1)
		c.damage(0,300,"rocket")
		check(fx.pieces.parts.size()<=12,"bounded mobile fragments")
	await ticks(68)
	check(fx.pieces.parts.is_empty(),"fragments expire")
	print("ORDINARY ",tested," sources x masks, 30 simultaneous kills, mobile cap 12, no new pixels, no glory payout ",seen)
	if folder!="":
		for source in ["bolt","buck","double","rocket","plasma","blade"]:
			c.round_reset()
			c.quiet=200.
			var e:Dictionary=h.enemies[0]
			e.key="SKEL"
			e.size=1.39
			e.node.scale=Vector3.ONE*e.size
			e.node.position=Vector3(.1,.01,10.)
			e.loss=1
			aim(e.node.position+Vector3.UP*e.size)
			c.toast_time=0.
			await ticks(5)
			c.damage(0,310,source)
			await ticks(16)
			await snap(folder+"/"+source+".png")

func progress(folder:String)->void:
	var s:RefCounted=h.story
	var visual:=not folder.is_empty()
	if visual:
		h.select_mode(true)
		await snap(folder+"/menu.png")
		h.set_menu(false)
		await ticks(5)
		await snap(folder+"/start.png")
		h.change_stage(2)
		await ticks(5)
		await snap(folder+"/items.png")
		h.player.position=s.items[-1].p+Vector3.BACK
		await ticks(3)
		await snap(folder+"/ammo.png")
		return
	if OS.get_environment("GLUTKERN_TEST_PROFILE")!=ProjectSettings.globalize_path("user://"):
		check(false,"use an isolated test directory")
		return
	if FileAccess.file_exists(s.FILE):DirAccess.remove_absolute(ProjectSettings.globalize_path(s.FILE))
	h.advance()
	c.test_mode=false
	h.save_run()
	c.test_mode=true
	var legacy:=FileAccess.get_file_as_bytes(h.save_path())
	h.select_mode(true)
	h.set_menu(false)
	check(s.on() and c.hp==70 and c.ammo==[9,0,0,0] and c.armor==0 and s.data().mods==[],"fresh")
	for j in range(1,6):c.equip_slot(j)
	c.toggle_double(true)
	c.arsenal.toggle()
	c.arsenal.input_step(.1,false,true,false,true)
	check(not c.fire(true) and not c.begin_bfg() and c.ammo==[9,0,0,0] and c.current_slot()==0,"locked actions")
	h.change_stage(9)
	check(c.current_slot()==0 and not c.slot_unlocked(1) and not c.slot_unlocked(5) and not c.mod_ready(),"no map grants")
	h.change_stage(0)
	for id:int in h.Arena.ORDER:
		if id!=h.stage_id:check(false,"wrong transition")
		await ticks(2)
		var total:int=s.items.size()
		for n in total:
			var item:Dictionary=s.items[0]
			var key:String=item.key
			var before:=[c.hp,c.armor,c.ammo.duplicate()]
			h.player.position=item.p
			c.test_mode=false
			s.tick(.016)
			c.test_mode=true
			check(key in s.ids and not s.acquire(key),"stable ID "+key)
			if key[0] in ["h","r","a"]:
				check(before==[c.hp,c.armor,c.ammo],"capacity only "+key)
				print(key," ",s.notices[-1].detail)
			if key[0]=="m":check(s.mod(int(key[1])),"unlock "+key)
			if key[0]=="w":check(c.slot_unlocked(int(key[1])),"unlock "+key)
		var state:Dictionary=s.data()
		c.invuln=0.
		c.injury(900)
		if c.hp==1 and c.brink59.exposed:c.injury(1)
		check(c.ended==-1,"death")
		h.reset_player()
		c.round_reset()
		check(s.data()==state and s.items.is_empty(),"no farming on death")
		c.test_mode=false
		h.save_run()
		c.test_mode=true
		h.select_mode(false)
		check(h.stage_id==1 and not s.on() and c.slot_unlocked(2) and c.mod_ready(),"original save")
		check(FileAccess.get_file_as_bytes(h.save_path())==legacy,"legacy untouched")
		h.select_mode(true)
		h.set_menu(false)
		check(s.data()==state and s.items.is_empty() and h.stage_id==id,"fresh disk read")
		if id==4:
			h.practice_map(h.NAMES.size())
			check(h.lab.active and not s.on(),"lab independent")
			h.return_campaign()
			h.set_menu(false)
			check(s.data()==state and s.on() and h.stage_id==4,"practice return")
		if id!=5:
			h.advance()
			check(state==s.data(),"map transition")
	check(s.ids.size()==23 and s.data().mods.size()==8 and s.data().weapons.size()==6,"complete")
	var copy:Dictionary=s.data()
	copy.ids.append_array(["h1","r1","a1","h3","r3","a3"])
	s.restore(copy)
	check(s.ids.size()==23 and s.life()==100 and s.shield()==100 and s.cap(3)==10,"de-duplicate")
	for k in [2,3]:
		c.equip_slot(k)
		var a:bool=c.arsenal.legacy[k-2]
		c.arsenal.toggle()
		check(c.arsenal.legacy[k-2]!=a and c.mod_ready(),"alternate mod")
	for n in 3:
		var owned:=["w1","w2","w3","w4","w5"]
		if n>=1:owned.append_array(["h1","r1","a1"])
		if n>=2:owned.append_array(["h2","r2","a2"])
		s.restore({"ids":owned})
		h.change_stage(1)
		c.hp=s.life()-1
		c.armor=s.shield()-1
		for i in 4:c.ammo[i]=s.cap(i)-1
		for i in 3:c.drop(h.player.position,i,50)
		c.tick_supplies(.016)
		check(c.hp==[70,85,100][n] and c.armor==c.hp and c.ammo==[[10,34,56,7],[12,41,68,9],[14,48,80,10]][n],"normal caps "+str(n))
		c.finish_reward()
		check(c.ammo==s.LOADS[n],"saw clamps")
		print("clamp ",n," ",c.hp," ",c.armor," ",c.ammo)
	h.new_campaign()
	h.new_campaign()
	check(h.stage_id==0 and s.ids.is_empty() and c.hp==70 and c.ammo==[9,0,0,0],"new game zero")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.FILE))
	# Missing earlier mods, no weapon grants even across holes in the inventory.
	for i in [2,3]:
		s.restore({"ids":["w%d"%i,"m%d"%(i+4)]})
		h.change_stage(9)
		c.equip_slot(i)
		check(c.mod_ready() and c.arsenal.legacy[i-2],"secondary only")
		c.arsenal.toggle()
		check(c.mod_ready() and c.arsenal.legacy[i-2],"primary stays locked")
		c.cycle_owned(1)
		check(c.current_slot()==0,"cycle holes forward")
		c.cycle_owned(-1)
		check(c.current_slot()==i,"cycle holes backward")
		s.restore({"ids":["w%d"%i]})
		c.round_reset()
		c.equip_slot(i)
		check(not c.mod_ready() and not c.fire(true),"weapon without mod")
	s.restore({"ids":["w5"]})
	h.change_stage(5)
	c.equip_slot(5)
	c.ammo[2]=56
	for n in 90:c.arsenal.input_step(1./60.,false,true,false,n==0)
	check(not c.arsenal.cutting and c.arsenal.cut==0. and c.ammo[2]==56,"locked blade")
	c.test_mode=false
	h.advance()
	c.test_mode=true
	h.select_mode(false)
	h.select_mode(true)
	check(h.victory and h.stage_id==5 and c.ammo[2]==56 and s.ids==["w5"],"final save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.FILE))
	print("Progression / isolated files, lab, 22 pickups, 6 capacity changes, death, checkpoint, gaps, finale and restart")

func endless_checks(folder:String)->void:
	var r:RefCounted=h.endless
	var s:RefCounted=h.story
	r.rng.seed=3499
	h.modes[2].pressed.emit()
	check(r.enabled and s.on() and not h.god_mode and h.difficulty==1,"third menu selection")
	if folder!="":await snap(folder+"/menu.png")
	h.play_button.pressed.emit()
	check(c.hp==70 and c.ammo==[9,0,0,0] and not c.mod_ready() and s.ids.is_empty(),"fresh")
	if folder!="":
		c.ended=1
		h.advance()
		await snap(folder+"/draft.png")
		return
	var spans:={}
	r.tour=r.Biomes.new()
	for j in 1000:
		var id:int=r.draw_map()
		if j%8==0:spans={}
		if j%8 in [3,7]:continue
		var token:=Vector2i(id,r.layout)
		check(not spans.has(token),"visit bag")
		spans[token]=true
	r.start()
	h.set_menu(false)
	var gains:=0
	var visits:={}
	var last_regular:=0
	for step in 24:
		await ticks(2)
		check(r.depth==step+1 and s.items.is_empty(),"depth and no story drops")
		var n:=0
		for pack:Array in r.waves:n+=pack.size()
		if step in [0,5,11,18,23]:print("DEPTH ",step+1," ID ",h.stage_id," pack ",n," owned ",s.ids)
		if step%8 in [3,7]:
			check(not r.tour.card[3].is_empty() and n>0,"biome encounter")
		else:
			check(n>=last_regular,"pressure from regular waves")
			last_regular=n
		for k in r.waves.size():
			for j in 6:
				c.spawn(j,k+1)
				var e:Dictionary=h.enemies[j]
				if not e.alive:continue
				check(e.hp==r.HP[e.key] and e.total==e.hp,"base HP "+e.key)
				if e.key in visits:check(e.hp==visits[e.key],"unchanged HP")
				visits[e.key]=e.hp
		c.hp=41
		c.armor=12
		c.ammo[0]=4
		c.kit50.stock[4]=.48
		c.ended=1
		h.advance()
		var seen:={}
		var pick:=-1
		for i in 3:
			var id:String=r.offers[i]
			check(id not in seen and not id in s.ids,"unique and unowned")
			if id[0]=="m":check(s.weapon(s.owner(id)),"no orphan mods")
			if id[0]!="+" and pick<0:pick=i
			seen[id]=true
		check(seen.size()==3 and r.choosing and h.inspect_open,"three distinct")
		if step==0:check(r.offers.all(func(k):return k[0]!="+"),"fresh progression choices")
		if step>=22:check(pick<0 and seen.size()==3,"only resources")
		pick=maxi(0,pick)
		var taken:String=r.offers[pick]
		if step==0:
			var key:=InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_1+pick
			h._input(key)
		elif step==1:
			var touch:=InputEventScreenTouch.new()
			touch.pressed=true
			touch.position=r.board.card(pick).get_center()
			h._input(touch)
		elif step==2:
			r.board.move_selection(pick)
			var pad:=InputEventJoypadButton.new()
			pad.pressed=true
			pad.button_index=JOY_BUTTON_A
			h._input(pad)
		else:check(r.choose(pick),"claim")
		if r.choosing:
			check(false,"input stuck "+str(step))
			return
		check(not r.choose(pick) and r.bought==step+1 and not h.inspect_open,"claim once")
		if taken[0] in ["h","r","a"]:
			check(c.hp==41 and c.armor==12 and c.ammo[0]==4,"caps only")
			gains+=1
		check(is_equal_approx(c.kit50.stock[4],.48),"no free saw refill")
		if step==21:check(s.ids.size()==23 and gains==6 and s.life()==100 and s.shield()==100 and s.cap(3)==10,"full kit")
	print("HP ACROSS DEPTHS ",visits)
	check(visits.size()==12,"all HP observed")
	r.waves=[r.HP.keys().slice(0,6),r.HP.keys().slice(6,12)]
	for idx in [1,45,999]:
		r.depth=idx
		for i in 12:
			c.spawn(i%6,1+i/6)
			var actor:Dictionary=h.enemies[i%6]
			check(actor.hp==visits[actor.key],"same actor hp at "+str(idx))
	c.injury(900)
	if c.hp==1 and c.brink59.exposed:c.injury(1)
	check(r.dead and s.ids.is_empty() and c.ended<0,"permadeath")
	h.retry()
	check(not r.dead and c.hp==70 and c.ammo==[9,0,0,0] and r.depth==1 and not c.mod_ready() and not c.slot_unlocked(1),"fresh after death")
	h.set_menu(true)
	h.select_mode(false)
	h.select_mode(false)
	check(not r.enabled and not s.on(),"leave")
	print("ENDLESS 1000 draws, 24 offers, six capacity grants, post-pool supplies, death, keyboard, touch and pad")

func layouts()->void:
	var r:RefCounted=h.endless
	h.select_mode(false,true)
	h.set_menu(false)
	for map:int in h.Arena.ORDER:
		for variant in 3:
			r.depth=1
			r.layout=variant
			r.waves=[["POSS","TROO","POSS"],["TROO","SPOS","TROO"]]
			h.change_stage(map)
			for side in 2:
				if side>0:
					h.reset_player()
					c.round_reset()
				c.quiet=.04
				var path:Array=(r.route.walk if side==0 else r.route.alt).duplicate()
				var peak:=0.
				var fire:=0
				var moved:=0.
				var pos:Vector3=h.player.position
				for frame in 470:
					await ticks(1)
					if not c.orbs.is_empty():fire+=1
					if c.ended<0:break
					moved+=pos.distance_to(h.player.position)
					pos=h.player.position
					peak=maxf(peak,pos.y)
					if path.is_empty():
						if fire>0:break
						run_to(pos)
					elif run_to(path[0])<.62:path.pop_front()
				run_to(h.player.position)
				var ok:bool=c.hp>0 and path.is_empty() and (side==1 or peak>=r.route.top-.23) and (fire>0 or c.hp<70)
				print("route ",map,"/",variant,"/",side," ok ",ok," peak ",peak," fire ",fire," HP ",c.hp," length ",moved," end ",h.player.position," remaining ",path)
				check(ok,"under fire both lanes "+str(map))

func runplay(only:int)->void:
	var r:RefCounted=h.endless
	h.select_mode(false,true)
	for map:int in h.Arena.ORDER:
		if only>=0 and map!=only:continue
		for variant in 3:
			r.teardown()
			r.dead=false
			r.depth=1
			r.layout=variant
			seed(300+map*3+variant)
			r.waves=[["POSS","TROO"],["TROO","POSS","POSS"]]
			h.change_stage(map)
			h.set_menu(false)
			check(c.hp==70 and c.ammo==[9,0,0,0] and h.story.ids.is_empty(),"fresh")
			await bot()

func pressure()->void:
	var r:RefCounted=h.endless
	h.select_mode(false,true)
	r.rng.seed=284666
	for depth:int in [1,6,12,23,48]:
		r.teardown()
		r.dead=false
		r.depth=depth
		r.layout=depth%3
		seed(300+depth)
		r.waves=r.schedule()
		var items: Array=[]
		for row:Array in h.story.PLAN.values():items.append_array(row)
		h.story.restore({"ids":items.slice(0,depth-1)})
		h.change_stage([0,5,2,6,3][[1,6,12,23,48].find(depth)])
		h.set_menu(false)
		var total:=0
		for pack:Array in r.waves:total+=pack.size()
		var live:=0
		var shots:=0
		var high:=0
		var hit:=0
		var start:Vector3=h.player.position
		var travel:=0.
		var at:Vector3=start
		var high_count:=0
		var tally:=0
		for frame in 1120:
			await ticks(1)
			if c.ended!=0:break
			live+=1
			high=maxi(high,c.wave)
			tally=maxi(tally,c.kills)
			if c.hp<h.story.life():hit+=1
			travel+=at.distance_to(h.player.position)
			at=h.player.position
			if c.moves.active():continue
			var chosen:Dictionary={}
			var distance:=99.
			for e:Dictionary in h.enemies:
				if not e.alive:continue
				if e.kind>=3:high_count+=1
				var p:Vector3=e.node.position+Vector3.UP*e.size
				var d:float=p.distance_to(h.eye.global_position)
				if d>=distance or c.cast_segment(h.eye.global_position,p,false).wall:continue
				chosen=e
				distance=d
			if not chosen.is_empty():
				aim(chosen.node.position+Vector3.UP*chosen.size)
				if distance<3. and c.ammo[0]<6 and c.try_melee():continue
				if c.moves.eligible()>=0 and c.moves.begin_finisher():continue
				if distance<6.:c.equipment("flame")
				if distance>4.:c.equipment("grenade")
				var slot:=0
				if c.ammo[3]>0 and distance>6.:slot=3
				elif c.ammo[2]>0 and h.story.weapon(2):slot=2
				elif c.ammo[1]>0 and distance>5.:slot=1
				elif c.ammo[0]>=2 and distance<4. and h.story.weapon(4):slot=4
				c.equip_slot(slot)
				if c.fire(false):shots+=1
			run_to(Vector3(4.8*sin(frame*.018),0,4.*cos(frame*.018)))
			if frame%70==2:Input.action_press("jump_small")
			else:Input.action_release("jump_small")
		run_to(h.player.position)
		Input.action_release("jump_small")
		print("pressure ",depth," scheduled ",total," live frames ",live," kills ",tally," wave ",high," shots ",shots," HP ",c.hp," distance ",travel," exposed ",hit," elite ",high_count)
		check(live>110 and travel>9. and shots>0 and (high_count>0 or depth==1) and not h.god_mode,"actual combat "+str(depth))

func saw_tests(_folder:String)->void:
	h.set_physics_process(false)
	var types:=["POSS","SPOS","TROO","CPOS","HEAD"]
	var count:=0
	for mode in 3:
		if mode>0:h.select_mode(mode==1,mode==2)
		if mode==2:
			h.endless.layout=0
			h.endless.waves=[["POSS","TROO"],["TROO","POSS"]]
		h.change_stage(0)
		h.set_menu(false)
		await h.get_tree().physics_frame
		await h.get_tree().physics_frame
		for id in types:
			h.reset_player()
			c.round_reset()
			c.quiet=100.
			c.ammo.assign([0,0,0,0])
			for actor in h.enemies:actor.alive=false
			c.spawn(0,1,id,h.player.position+Vector3(0,0,-2.))
			var e:Dictionary=h.enemies[0]
			e.hp=400
			e.total=400
			aim(c.arsenal.centre(e))
			h.move_enemies()
			check(c.kit50.select(c,7) and c.kit50.usable(),"starter saw "+id)
			check(c.try_melee() and not c.try_melee(),"one press "+id)
			var old:int=c.melee.confirmed
			c.melee.tick(c,.06)
			check(c.ammo[0]==0 and e.hp==400,"no premature payout")
			for i in 60:
				if c.moves.active():c.moves.step_finisher(1./60.)
				else:c.melee.tick(c,1./60.)
			if id=="HEAD":
				check(not c.moves.active() and not c.melee.active() and e.alive and e.hp<400 and c.ammo[0]>=6 and c.melee.confirmed-old>=4,"living target and salvage "+id)
			else:
				check(not c.moves.active() and not c.melee.active() and not e.alive and c.ammo[0]>=3 and e.yield55==1 and e.paid57 and c.melee.confirmed-old==1,"one saw execution "+id)
			count+=1
			await h.get_tree().physics_frame
	# Cancel before the first edge or after it. No deferred damage survives.
	for stop in [.06,.15,.25,.32]:
		h.reset_player()
		c.round_reset()
		c.kit50.select(c,7)
		c.spawn(0,1,"BOS2",h.player.position+Vector3(0,0,-2.))
		aim(c.arsenal.centre(h.enemies[0]))
		check(c.try_melee(),"interruptible")
		c.melee.tick(c,stop)
		c.melee.clear()
		var saved:=[h.enemies[0].hp,c.ammo.duplicate()]
		for i in 60:c.melee.tick(c,1./60.)
		check(saved==[h.enemies[0].hp,c.ammo] and not c.melee.active(),"no stale reward")
	print("SAW ",count," / 4 interrupts")

func hud_checks(folder:String)->void:
	var inst=preload("res://instruments.gd")
	h.set_physics_process(false)
	h.set_menu(false)
	h.touch_enabled=true
	var layer:=CanvasLayer.new()
	layer.layer=20
	h.add_child(layer)
	var ui:=preload("res://touch_glut.gd").new()
	h.touch_ui=ui
	ui.h=h
	ui.enabled=true
	layer.add_child(ui)
	for dim:Vector2 in [Vector2(1280,800),Vector2(1280,960),Vector2(1738,800),Vector2(1840,800),Vector2(1280,720)]:
		ui.layout_for(dim)
		var u:float=inst.unit(dim)
		check(ui.joy_center.y+92.*u<=dim.y-104.*u,"joystick margin")
		for key:String in ui.buttons:
			if key=="NEUSTART":continue
			var p:Vector2=ui.centers[key]
			if key in inst.GEAR:
				check(p.distance_to(inst.center(dim,inst.GEAR.find(key)))<.5,"touch in HUD")
			else:check(p.y+ui.buttons[key]<dim.y-104.*u,"button clearance")
			for other:String in ui.buttons:
				if key==other or other=="NEUSTART":continue
				check(p.distance_to(ui.centers[other])>ui.buttons[key]+ui.buttons[other],"collision "+key+" "+other)
	for cap:int in [70,85,100]:
		for v in cap+1:
			var tier:int=0 if v==0 or v>cap*.35 else (1 if v>cap*.2 else 2)
			check(tier==inst.alert(v,cap),"relative LP")
	for mode in 3:
		if mode>0:h.select_mode(mode==1,mode==2)
		if mode==2:
			h.endless.layout=2
			h.endless.waves=[["POSS","TROO","POSS"],["TROO","POSS"]]
			h.change_stage(7)
			h.eye.rotation.x=-.19
		h.set_menu(false)
		h.move_enemies()
		var kit=c.kit50
		for value in [1.,.54,0.]:
			var ready:bool=value>=1.
			c.nade=0. if ready else 3.
			c.flame=0. if ready else 6.9
			c.ice_cooldown=0. if ready else 12.4
			check(inst.read(c,0).state==2,"permanent HUD anchor")
			for i in range(1,4):
				var locked:bool=(i==3 and not h.story.has_ice()) or (i==2 and not h.story.has_frag())
				var want:=0 if locked else (2 if ready else 1)
				if c.saw.active and i>=2:want=2 if c.saw.ready() else 0
				check(inst.read(c,i).state==want,"equipment "+str([mode,i,value,want,inst.read(c,i).state]))
			for slot in 2:
				var w:int=kit.slots[slot]
				if w>0:kit.stock[w]=value
				var tile:Dictionary=inst.read(c,4+slot)
				check(tile.state==(0 if w==0 else (2 if ready else 1)) and tile.amount==(value if w else 0.),"melee slot "+str(slot))
		c.toast_time=0.
		c.hurt_time=0.
		c.hp=[91,22,12][mode]
		c.armor=53 if mode==0 else 0
		c.flame=0.
		c.ice_cooldown=0.
		kit.stock[kit.slots[0]]=mode*.5
		kit.project(c)
		h.pad=mode==1
		ui.set_controller(mode!=2)
		c.update_ui()
		if folder!="":await snap(folder+"/view"+str(mode)+".png")
		if mode==2:
			ui.relayout()
			ui.force_press(ui.centers["EIS"],14)
			check("ice" in c.requests,"tap ice")
			ui.clear()
			ui.force_press(ui.centers["FAUST"],16)
			check(c.requests.has("punch"),"tap melee")
			ui.clear()
	print("HUD all modes, 258 HP values, 5 layouts, 6 equipment tiles, touch action tests")

func soundcheck()->void:
	h.set_menu(false)
	var s=c.score
	check(s.loaded==s.selection and s.sync!=null,"sound installed")
	if s.sync==null:return
	var starts:int=s.starts
	var transport=c.song.get_stream_playback()
	check(not s.hot and s.mix==0.,"quiet loaded actors")
	c.damage(0,1)
	await ticks(18)
	check(not s.hot,"no hit trigger")
	await ticks(96)
	check(s.hot and s.mix==1.,"real AI activated")
	h.set_menu(true)
	await ticks(16)
	check(c.song.stream_paused,"paused")
	h.set_menu(false)
	check(not c.song.stream_paused,"resumed")
	for w in c.maxwaves:
		for i in h.enemies.size():c.damage(i,9999)
		await ticks(76)
		if w<c.maxwaves-1:
			check(s.mix==1. and c.quiet>0. and s.hot,"hot across gap")
			await ticks(48)
	await ticks(104)
	check(c.ended==1 and not s.hot and s.mix==0.,"quiet at last clear")
	check(s.starts==starts and transport==c.song.get_stream_playback(),"same transport")
	print("SCORE waves=",c.wave," one play / pause / all transitions / final blend ",s.mix)
	c.song.stop()
	await ticks(6)

var leap:=0
var leg:=-1
func rest()->void:
	for a in ["walk_forward","walk_back","walk_right","walk_left","jump_small","dash07"]:Input.action_release(a)
	leg=-1
	leap=0
func drive()->void:
	var t=h.transit
	if leg!=t.pad:
		rest()
		leg=t.pad
	var p:Vector3=h.player.position-t.ORIGIN
	var next:Vector3=t.pads[leg+1]
	var distance:float=p.z-t.pads[leg].z+t.HALF
	var goal:Vector3=next
	if leg+1<t.pads.size()-1 and p.z-next.z<1.6:goal=t.pads[leg+2]
	var look:Vector3=goal+Vector3.UP*.94
	if t.grips.has(leg) and not t.passed and distance>-.5:look=t.grips[leg]
	var dir:Vector3=look-p-Vector3.UP*1.61
	h.player.rotation.y=lerp_angle(h.player.rotation.y,atan2(-dir.x,-dir.z),.082)
	h.eye.rotation.x=lerpf(h.eye.rotation.x,clampf(atan2(dir.y,Vector2(dir.x,dir.z).length()),-.35,.15),.087)
	run_to(goal+t.ORIGIN)
	Input.action_release("jump_small")
	Input.action_release("dash07")
	if leap==0 and distance<.67 and (h.player.is_on_floor() or h.floor_grace>0.):
		leap=1
		Input.action_press("jump_small")
	elif leap>0:
		leap+=1
		if leap==24 and t.line()[leg][3] in ["double","dash"]:Input.action_press("jump_small")
		if leap==35 and t.line()[leg][3]=="dash":Input.action_press("dash07")

func pilot(directory:String)->void:
	h.select_mode(true)
	h.set_menu(false)
	await ticks(5)
	var t=h.transit
	check(t.active,"Hangar active")
	if not t.active:return
	var ammo:Array=c.ammo.duplicate()
	Input.action_press("walk_left")
	await ticks(90)
	rest()
	check(t.drops==1 and t.pad==0 and c.quiet>1. and not c.score.hot,"fall to start")
	var n:=0
	while t.active and n<650:
		await ticks(1)
		if not t.active:break
		if n%30==0:print("PILOT ",n," ",h.player.position-t.ORIGIN," pad ",t.pad," swing ",t.tick," drops ",t.drops)
		if not directory.is_empty() and n in [5,49,82,130,200]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(directory+"/pilot%d.jpg"%n,.94)
		drive()
		n+=1
	rest()
	check(t.done and t.drops==1 and t.grabbed==1 and c.ammo==ammo and c.wave==1 and c.hp==70,"grip and landing, no lost resources")
	await ticks(84)
	check(c.score.hot,"AI after arrival")
	print("Hangar frames ",n," grips ",t.grabbed," falls ",t.drops," active fight ",c.score.hot)

func courses()->void:
	var r=h.endless
	var total:=0
	var bars:=0
	var t=h.transit
	var path:int
	for mode in 3:
		h.select_mode(mode==1,mode==2)
		for map:int in h.Arena.ORDER:
			for layout in (3 if mode==2 else 1):
				if mode==2:
					r.teardown()
					r.depth=1
					r.layout=layout
					r.waves=[["POSS","TROO"],["TROO","POSS","POSS"]]
				h.change_stage(map)
				h.set_menu(false)
				await ticks(3)
				var first:bool=t.before()
				if not first:
					c.ended=1
					c.open_exit()
					await ticks(94)
					h.player.position=h.Arena.exit(map)+Vector3.FORWARD*.65
					await ticks(3)
				if not t.active:
					check(false,"entry via exit "+str([map,layout,h.player.position]))
					return
				var old:Array=[c.ammo.duplicate(),c.hp,c.armor,h.story.ids.duplicate(),r.bought]
				var fall:=false
				var tries:=0
				var legs:int=t.pads.size()-1
				var want:int=t.grips.size()
				var high:=0
				while t.active and tries<1500:
					await ticks(1)
					if not t.active:break
					if not fall and t.pad==1:
						rest()
						fall=true
						var safe:Vector3=t.pads[t.pad]
						Input.action_press("walk_left")
						for j in 130:
							await ticks(1)
							if t.drops>0:break
						rest()
						check(t.drops==1 and t.pad==1 and h.player.position.distance_to(t.ORIGIN+safe)<2. and not r.choosing,"fall to last safe pad "+str(map))
						check(old==[c.ammo,c.hp,c.armor,h.story.ids,r.bought],"same resources after fall")
						await ticks(6)
					if t.tick>=0. and high==0:
						h.set_menu(true)
						var frozen:Vector3=h.player.position
						await ticks(5)
						check(frozen==h.player.position,"pause on monkey bar")
						h.set_menu(false)
						high=1
					if t.drops>1 or r.choosing:
						check(false,"unexpected fall or reward "+str([map,t.pad,t.drops,h.player.position,t.pads]))
						return
					drive()
					tries+=1
					bars=t.grabbed
				rest()
				await ticks(3)
				print("PATH ",mode," arena ",map," layout ",layout," legs ",legs," swings ",bars," reset ",fall," frames ",tries)
				check(tries<1500 and bars==want and fall,"all platforms reached "+str(map))
				if first:
					check(t.done and c.ended==0 and c.quiet>0. and not r.choosing,"arena reception")
				elif mode==2:
					check(r.choosing and r.offers.size()==3 and r.bought==old[4],"one reward screen")
					var offers:Array=r.offers.duplicate()
					r.offer()
					check(offers==r.offers,"no reroll")
				if failed:return
				total+=1
	check(total==50,"all 50 paths")
	print("PASSAGE ",total)

func playlist()->void:
	var s=c.score
	h.set_menu(false)
	var covered:Dictionary={}
	for id in h.Arena.ORDER:
		h.change_stage(id)
		await ticks(6)
		check(s.loaded==s.MAP[id] and s.sync!=null and c.song.playing,"paired "+str(id))
		if s.sync==null:return
		var len_a:float=s.sync.get_sync_stream(0).get_length()
		var len_b:float=s.sync.get_sync_stream(1).get_length()
		check(len_a==len_b and len_a>100.,"loop positions")
		print("Map ",id," score ",s.loaded," equal length ",len_a)
		covered[s.loaded]=true
	check(covered.size()==8,"all eight tracks")
	var n:int=s.starts
	for j in 5:s.next_volume()
	check(s.level==75 and s.starts==n,"independent mixer, no restart")
	h.set_menu(true)
	s.rng.seed=1234
	h.endless.enabled=true
	var prev:int=s.selection
	for j in 800:
		if j%8==0:covered.clear()
		s.enter()
		check(s.selection!=prev and not covered.has(s.selection),"without immediate repeat or duplicate")
		prev=s.selection
		covered[s.selection]=true
		if failed:break
	h.endless.enabled=false
	c.song.stop()
	await ticks(12)
	print("800 map draws, distinct bags including boundary")
