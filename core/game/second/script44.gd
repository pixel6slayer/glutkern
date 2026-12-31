extends RefCounted
const Lex=preload("res://i18n/lex.gd")
# Signed keys. Positive = first arrival, negative = after confirmed exit.
# The opening is a memory. All post-liftoff humans are radio only.
const CHAPTERS={
 1:["Ein Platz bleibt leer",10.8,[
  [.25,"Leitstelle","Der letzte Zug ist am Raumhafen. Wir haben alle an Bord.","cobalt"],
  [3.1,"Voss  /  Vor dem Einsatz","Wie viele Maschinen sind startklar?","ochre"],
  [4.8,"Mertens","Alle. Uns fehlt nur noch der Himmel.","cobalt"],
  [7.6,"Voss","Die Feuerwand hält die Schiffe am Boden. Wir gehen durch den Wartungseingang.","ochre"],
  [9.4,"Empfänger","Sturmtrupp, melden. … Hört mich noch jemand?"]]],
 4:["Die Blenden",3.9,[[1.3,"Mertens","Die Fensterläden laufen wieder. Wir haben den Strom vor einer Stunde abgestellt.","cobalt"]]],
 -6:["Hinter der Sperre",6.4,[[1.15,"Leitstelle","Du bist durch. Hinter dem Sperrbezirk liegt der Kontrollpunkt der Rampe.","cobalt"],[4.15,"Voss","Such den Hauptschalter. Wenn das Feld fällt, starten wir sofort.","ochre"]]],
 7:["Zwei Ringe",3.85,[]],
 10:["Vollgetankt",4.35,[[1.78,"Mertens","Tanks voll. Triebwerke heiß. Wir warten nur noch auf dich.","cobalt"]]],
 -11:["Der letzte Start",12.6,[[.86,"Flugleitung","Feld aus. Freigabe für alle Bahnen.","cobalt"],[6.1,"Erde","Die letzte Maschine ist fort. Du bist der einzige Mensch hier unten."],[7.87,"Erde","Du setzt dich. Einen Augenblick lang ist es gut, dass es vorbei ist."],[9.32,"Leitstelle  /  Orbit","Wir haben die Quelle der Invasion. Mitten in deiner Heimatstadt. Ganz in der Nähe des Hafens.","cobalt"],[11.57,"Empfänger","Du stehst wieder auf."]]],
 13:["Heimweg",4.35,[[2.1,"Leitstelle  /  Orbit","Ich kann dir die Straßennamen vorlesen. … Stimmt. Du kennst sie.","cobalt"]]],
 16:["Ein offenes Fenster",4.65,[[2.49,"Mertens  /  Orbit","Hier oben fragt ein Kind, wer die Fenster zumacht, wenn es regnet.","cobalt"]]],
 20:["Zwei Schatten",4.6,[]],
 -20:["Die falsche Seite",6.15,[[1.08,"Leitstelle  /  Orbit","Die Ladung war direkt am Tor. Nicht einmal der Rahmen hat sich bewegt.","cobalt"],[3.42,"Mertens  /  Orbit","Von hier aus können wir es nicht schließen. Warte. Was hast du vor?","cobalt"]]],
 22:["Kein Rückkanal",4.2,[]],
 23:["Eine Lunte",2.4,[]],
 24:["Tiefenlot",4.85,[]],
 28:["Zweiter Takt",4.15,[]],
 30:["Die Quelle",6.2,[]],
 -30:["Der Weg zurück",12.5,[[4.8,"Stille","Der letzte Stoß geht durch den Fels. Nichts folgt ihm. Die Invasion ist vorbei."],[7.41,"Leitstelle  /  Orbit","Das Tor ist weg. Wir können wieder landen.","cobalt"],[10.05,"Mertens  /  Orbit","Wir lassen ein Licht für dich an.","cobalt"],[11.61,"Erde","Vor dir liegt der Heimweg. Danach gibt es eine Welt wieder aufzubauen."]]],
 31:["Hinter der Mauer",3.55,[[1.1,"Geheimer Durchgang","Diese Steine hat jemand von Hand gesetzt. Von Menschenhand."]]],
 32:["Noch eine Tür",3.45,[[1.42,"Zweiter Durchgang","Noch ein Saal. Vier Schatten an der Decke. Wer hat hier wen eingesperrt?"]]]
}
const FOLEY={
 1:[[.16,"RXPLOD"],[2.26,"SWTCHN"],[8.66,"BAREXP"]],
 4:[[.43,"DOROPN"],[2.46,"SWTCHX"]],
 -6:[[.32,"PSTART"],[3.93,"SWTCHN"]],
 7:[[.39,"MANSIT"],[2.19,"PSTART"]],
 10:[[.17,"PSTART"],[2.6,"PSTOP"]],
 -11:[[.34,"SWTCHN"],[1.32,"BAREXP"],[2.55,"RXPLOD"],[8.84,"RADIO"]],
 13:[[1.47,"RADIO"]],16:[[.49,"DORCLS"]],
 20:[[.38,"CYBSIT"],[2.43,"SPISIT"]],-20:[[.42,"SWTCHX"],[4.99,"TELEPT"]],
 22:[[.35,"SWTCHN"],[3.25,"SWTCHN"]],
 23:[[.21,"PSTART"]],24:[[.21,"ITEMUP"],[4.42,"METAL"]],
 28:[[.44,"METAL"],[1.32,"METAL"],[2.8,"SPISIT"]],
 30:[[.9,"BOSPIT"]],-30:[[.09,"BOSDTH"],[1.2,"RXPLOD"],[2.85,"BAREXP"],[7.06,"RADIO"]],
 31:[[.12,"DORCLS"]],32:[[.53,"PSTART"]]
}
static func data(id:int)->Dictionary:
	var row:Array=CHAPTERS[id]
	var prefix:="story.%d."%id
	var d:={"id":"II","title":Lex.t(prefix+"title"),"duration":row[1],"shots":[],"cues":[],"tracks":[]}
	for i in row[2].size():
		var l:Array=row[2][i]
		d.cues.append({"at":l[0],"op":"say","who":Lex.t(prefix+"speaker"+str(i)),"text":Lex.t(prefix+"line"+str(i)),"portrait":l[3] if l.size()>3 else "","hold":1.48})
	for sound in FOLEY.get(id,[]):
		d.cues.append({"at":sound[0],"op":"sound","id":sound[1]})
	return d
