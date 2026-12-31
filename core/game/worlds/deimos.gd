extends RefCounted
const MAPS=[
# Containment laboratory: two banks of cryostats, annulus, split-level vivarium.
["AMNION","..oxAoo/.oMHHoM/.oo^Bo./.oMocM./..obo../..oSo..","Wj Wr Sl Eb Ep Nm Nb",4,22,"steam arc rotor fire","SPACEW3"],
["KRYORING",".ooAoo./oMoBooM/oo...oo/oH.M.Ho/o^oxo^o/.ocobo./...So..","Ej Em Nb Wp Wl St Sj Ed",5,26,"arc steam press wheel","TEKLITE2"],
["VIVARIUM","oAo..oMo/oHx..oHo/o^oBoo^o/ooMocoo./...oobo./....oSo.","Sj El Ep Nb Nm Er Sj Wd",6,23,"wheel arc steam pendulum","COMPBLUE"],
# Quarantine: paired cell wings, ruptured bulkhead, emergency airlock.
["ISOLATOR",".oxoo./.oMooA/oHHBHo/o^Mo^o/oocMoo/.oboS.","Wj Sl Wr Np Et Nm Wd",4,20,"arc fire steam press","METAL6"],
["SIEGELBRUCH","...ooA./.oMoxo./.oH.co./.o^.oMo/ooBooHo/oc.oo^o/..oobo./...oSo.","Nj Wm Wp Ss Sl Sb Wj Nb",4,15,"steam arc wheel fire","SPACEW4"],
["LETZTE SCHLEUSE","oMooA../oH.xoo./o^ooMoo/.ocBcoo/...oboS","Ej Ed Nm Wb Wj Sl Sr Em Sb",5,0,"fire pendulum arc steam","TEKWALL1"],
# Power spindles, cooling wings, long conduit over a reactor moat.
["POLARIS","..oAo.../.oHxHo../oB^M^Boo/ocoo.oMo/.oobooo./..oSo...","Nl Em Sp Sl Wb Np Nl Ed",5,0,"rotor arc wheel steam","TEKLITE"],
["KÜHLKREIS","oAo..ooo/oHooooxM/o^ocBoHo/..oMoo^o/..oobco./...oSo..","Ej Er El Sp Sm Wb Nl Np",4,28,"arc steam fire rotor","COMPBLUE"],
["IONENGRAB","..oMo../.ooHoo./.o.^.o./.oBxoo./.o.M.o./.o.o.A./.oocoo./..oSo..","Nj Nt Wj Wl Sp Em Ed",5,0,"wheel pendulum arc fire","TEKWALL4"],
# Dry docks: a blown-out bow, boarding spine, two damaged flight decks.
["PERIAPSIS","ooAooo./oxBooo./oM.H.Mo/ooc^ooH/.oooob^/...oSo.","Nj Nm Eb Ep Sd Sl Wp Wt",4,20,"steam wheel arc pendulum","SPACEW2"],
["ENTERBRÜCKE","....oAoo/..oooxHM/.oBoc.^o/oMo.ooBo/oHooooo./o^bo..../.oSo....","Ej Em Et Sj Wm Wr Nb Wp",4,0,"fire arc steam rotor","METAL2"],
["DOPPELDOCK","ooMo.oAo/oHxoooco/o^.o.HoM/ooBoo^oo/..obo.../..oSo...","Wj Wl Np Nb Em Sp Ed Sj",6,23,"arc steam fire wheel","SPACEW3"],
# Vacuum. The antenna half-rings and tether anchored to the last panel lie
# entirely outside the floor grid. Each outer island is a true landing.
["BLAUER HORIZONT","...oAo../.oMoooxo/ooHoo.oM/oB^..oBo/ocooooo./...oSo..","Nj Ns Et Em Sj Wd Wp Nb Np",4,0,"arc steam wheel rotor","SPACEW4"],
["SONNENSEGEL","Aoo.../ooc.oM/o.oBoH/ooox.^/ooM.oo/.ooboo/..oSo.","Wj Wm Nt Ej Em Ep Sd Sl Wp",5,0,"wheel arc steam pendulum","TEKLITE2"],
["GEZEITENMAST","..oMoA./.oHxoo./oo^.oMo/o.oboHo/ooo.o^o/.ocoBo./.oSo...","Ej El Nm Wt Wp Sl Wm Sp Ed",4,0,"rotor steam arc wheel","COMPSPAN"],
# Impact field: hull plating, drifting basalt debris, a disintegrating tow train.
["RUMPFRISS","oAoo..oM/oo.oxooH/oMoBo.^o/.o.oo.oo/.ocoboo./...oSo..","Nj Wm Ws Np Et Em Sr Ed",4,0,"arc steam pendulum wheel","METAL7"],
["TRÜMMERSTROM",".oMo./.oHx./oo^oA/ob.oo/oMo.o/.ooBo/..oSo","Ej Es Em Nb Wp Wf Wt Sj Sm Ed",5,0,"steam arc wheel fire","ROCK4"],
["SCHLEPPVERBAND","...oAo.../.oooxoo../oM.o.oooM/ooBo.Hoco/.o.oo^oo./.ooboo.../...oSo...","Nj Nm Wp Wt Ss Ep Eb Nm Nd",4,0,"pendulum arc steam fire","SPACEW3"],
# Infestation: a bifurcating hose network, infected observatory, torn air ducts.
["FLEISCHLEITUNG","...ooMo/.oAooHo/.o.xo^o/MoBoMoo/ooHoo../.o^bo../..oSo..","Wj Sm Sp Eb El Nm Wj Nt",4,21,"fire steam arc rotor","SKINMET1"],
["HORCHORGAN",".oAo../ooMoo./ox.oMo/oH.BHo/o^oo^o/.oboS.","Nj Nm Eb Sp Sl Ej Eb Np",5,0,"arc pendulum steam fire","SKINMET2"],
["PARASIT","oMoo.../oHooooA/o^..xoo/ooM.BHo/.oooo^o/...oMc./...obo./...oSo.","Ej Nb Wm Wp Wf Sd Sl Er Nb",4,18,"wheel fire steam arc","SKINSCAB"],
["TOTENFUNK","ooAoo./oMoxoo/oHBoMo/o^ocHo/.obo^o/..oSo.","Nj El Sp Wb Wj",5,16,"arc steam wheel fire","TEKLITE2"],
["BLUTCHOR",".oooxo../oMooHooA/o.Bo^.oM/oHoocoo./o^o.bo../...oSo..","Ej Nm Wt Wp Sd",4,0,"fire arc steam rotor","SKINMET2"]
]
