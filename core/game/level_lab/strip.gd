extends Control
const T=preload("res://ui62/theme.gd")
const Lex=preload("res://i18n/lex.gd")
var lab:RefCounted

func tr07(de:String,en:String)->String:return en if Lex.language=="en" else de
func line(s:String,y:float,pt:int,col:Color,width:=610.)->void:
	draw_string(T.FONT,Vector2(-width*.5,y),s,HORIZONTAL_ALIGNMENT_CENTER,width,pt,col)

func objective()->String:
	var t:RefCounted=lab.trial
	var n:int=lab.live_count()
	if t.complete:return tr07("WERKSTATT GESICHERT","DEPOT SECURED")
	if not t.enabled(n):return tr07("Gegner ausschalten • danach 01 + 02","Clear enemies • then 01 + 02")
	if t.mask==0:return tr07("01 Wagen + 02 Bühne betreten","Step on 01 tram + 02 gantry")
	if t.mask==1:return tr07("02 Dachbühne betreten","Step on 02 gantry")
	if t.mask==2:return tr07("01 Wagendach betreten","Step on 01 tram")
	if n>0:return tr07("Verbleibende Gegner ausschalten","Clear remaining enemies")
	return tr07("Zum grünen Ausgang","Reach the green exit")

func _process(_delta:float)->void:
	if is_instance_valid(lab) and lab.active:
		visible=lab.h.fight.ended>=0 and not lab.h.fight.kit50.menu.opened

func _draw()->void:
	if not is_instance_valid(lab) or not lab.active or lab.h.fight.ended<0 or lab.h.fight.kit50.menu.opened:return
	if lab.has_method("draw_course"):
		lab.draw_course(self)
		return
	var t:RefCounted=lab.trial
	var zoom:=minf(size.x/1240.,size.y/740.)
	var variant:="B" if t.mixed else "A"
	if not lab.paused:
		draw_set_transform(Vector2(size.x*.5,12.*zoom),0,Vector2.ONE*zoom)
		draw_rect(Rect2(-244,0,488,58),Color(.035,.06,.09,.91))
		draw_rect(Rect2(-244,0,5,58),T.COOL if t.mixed else T.WARM)
		line("07  /  %s     •     %s  %d     •     %.1f s     •     ESC / START"%[variant,tr07("GEGNER","FOES"),lab.live_count(),t.steps/float(Engine.physics_ticks_per_second)],20,17,T.DIM,480)
		line(objective(),47,23,T.LIGHT,480)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.03,.044,.74))
	draw_set_transform(size*.5,0,Vector2.ONE*zoom)
	draw_rect(Rect2(-332,-195,664,390),T.PLATE)
	draw_rect(Rect2(-332,-195,664,5),T.COOL if t.mixed else T.WARM)
	line("INFERNO CITY    /    07    •    %s    /    %06d"%[variant,lab.base.seed],-147,21,T.WARM)
	line(objective(),-98,32,T.LIGHT)
	line(tr07("A   Erst kämpfen, dann beide Dächer betreten.","A   Fight first, then reach both rooftops."),-55,21,T.DIM)
	line(tr07("B   Beide Dächer zählen schon im Kampf.","B   Both rooftops count during combat."),-27,21,T.DIM)
	line("%.2f s    /    %.1f %s    /    %.1f %s"%[t.steps/float(Engine.physics_ticks_per_second),t.distance,tr07("Weg","travel"),t.fighting_distance,tr07("im Kampf","in combat")],26,25,T.COOL)
	line(tr07("Stationen im Kampf  %d     •     Rücksetzungen  %d","Combat stops  %d     •     Resets  %d")%[t.overlap_count,lab.h.arch.resets],57,20,T.LIGHT)
	line(tr07("F2 / X   Variante wechseln      R / View   Wiederholen","F2 / X   Switch variant      R / View   Retry"),125,21,T.WARM)
	line(("" if t.complete else tr07("Esc / Start   Weiter       ","Esc / Start   Resume       "))+tr07("Q / Y   Labor verlassen","Q / Y   Leave lab"),157,20,T.DIM)
