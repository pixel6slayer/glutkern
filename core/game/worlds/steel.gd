extends RefCounted
## Each plan is drawn north up. Real open space outside the floor, no bounding box.
## Variant title / floor / directed traversal / combat gallery height / hall height
## (0 outdoors) / hazards in order of appearance / wall treatment.
const MAPS=[
# Assembly line: lateral transfer rail, twin conveyors, then a vertical silo.
["ZÜNDSTRASSE","..oMMo./.oAHHxo/.xo^oB./.oM=oM./..obco./..oSo..","Ej Ec Nl Wb Wp Sj Sd",4,22,"press steam arc rotor","TEKGREN2"],
["DOPPELTAKT","oMo..ooo/o=oHHHoM/oBo.^o=o/ocxoooAo/.ooMobo./...oSoo.","Wj Wp Nm Nt El Sp Ed",5,26,"press fire steam wheel","PIPEWAL1"],
["NULLSCHACHT",".oAo./ooxoo/oHMoH/o^bo^/.oSo.","Sl Wp Sj El Ep Nb Wl Wj",6,40,"fire rotor press arc","METAL7"],
# Airfield with three aprons, sunken service lane, dogleg over a wreck.
["STURMVOGEL",".ooo..oAo/oMMooooxo/ooBocMobo/.oHHHoo../..o^oo.../...oSo...","Sj Sm Wb Wc Wp Nd Np",4,0,"arc steam wheel press","TEKWALL4"],
["WARTUNGSBUCHT",".oMo./ooBoo/oc.co/oHoHo/o^x^A/ooboo/.oSo.","Nj Nl Wt Sj Sm Ec Nd",5,19,"steam arc pendulum fire","SPACEW3"],
["LETZTE STAFFEL","..oBxoMo/..oHHooA/ooo^o.oo/oMooco../obooo.../oSo.....","Wj Np Wg Wb Sl Sj Wd",4,0,"rotor arc steam fire","CEMENT7"],
# Surgical ward and armour fitting. Suspended instrument tracks.
["IMPLANTAT",".oAoo./ooMxoo/ocooMo/oHBoHo/o^oo^o/..oS..","Ej El Sp Wb Wm Np Nd",4,18,"arc press steam wheel","TEKGREN3"],
["NERVENBUS","ooM.ooA/oHoBoHo/o^xoo^o/.oc.Mo./.oooob./..oSoo.","Wj Wm Wp Sl Eb Sc Wp",5,23,"steam arc press pendulum","COMPSTA1"],
["SCHNITTEBENE","oAoo.../ooHx.../.o^ooMo/.oB=ooo/...oMco/...oboS","Ej Sj El Ep Eb Sl Wp Wd",4,16,"press flame arc steam","PIPE2"],
# Training and housing: parade ground, rifle range, broken wings around the court.
["APPELLPLATZ","ooAooo/oHMoco/o^oBoo/oxoMoH/ooobo^/..oSo.","Wj Sm Sl Eb Ej Np Nd",4,0,"wheel steam fire arc","CEMENT2"],
["FEUERLINIE","...oo./.oMoxo/.oBooo/.oc.Ao/.oHoHo/.o^o^o/..obo./..oSo.","Nj Wp Nt Wl Sp Sm Sd",4,0,"rotor press steam flame","BROWNGRN"],
["NACHTWACHE",".oAo..oMo/oocooooHo/obooMoc^o/oo.ooBoo./...oSoo..","Sj Sp Eb El Nm Wp Sb",5,19,"steam arc wheel pendulum","TEKGREN1"],
# Command network: radar pit, lateral command post, underground cable loop.
["FUNKSTILLE","..oAo../.oHxHo./oo^M^oo/oBocobo/.ooco./..oSo..","Sj El Sp Wt Sl Ep Nb",5,20,"arc steam rotor press","COMPTALL"],
["LAGEZENTRUM","oMMoo../oxBHooo/ooc^ocA/.oooMoo/...obHo/....o^o/....oSo","Wj Nl Wp Wb Sm Sj Ed",4,18,"steam pendulum arc fire","TEKWALL6"],
["BUNKER NEUN","oAooo./oo.ocM/oc.oBo/oH.oxo/o^MooH/.oboo^/..oSo.","Sj Sm Sd Ep Nl Nb Wc Wp",4,15,"press arc steam wheel","METAL5"],
# Smelting: forked channels, ladle run around a crucible, tiered furnace stack.
["ROHEISEN","oAo.xoMo/o=o.oo=o/oBoHHoBo/.oo^Moo./.ocooo../..oSo...","Sj Sl Ec Et Ej Nm Wb",5,0,"lava press steam fire","BROWNPIP"],
["PFANNENZUG","..ooMoo/.oooxoA/.oH.Hoo/.o^.^o./.oBcoo./..oSo..","Wj Wc Sl Sp Eb Nj Nl Wp",4,24,"fire pendulum lava steam","PIPEWAL2"],
["KOKSTURM",".oMoo/oHooA/o^xoH/ocbo^/.MoSo","Nj Wl Wp Sl Ep Nb Nm Wd",5,0,"lava rotor press fire","METAL4"],
# Outbound freight. Main rail, counterweight tower, transverse double gantry.
["KAIMAUER","Aooo...../oo=o..ooo/.o=ooooMo/.oBocHxoo/..ooM^obo/......oSo","Ej Sl Sc Ed Ep Eb Ng Np",4,0,"pendulum arc press steam","CRATWIDE"],
["GEGENGEWICHT",".ooMoo./.oHoHo./oo^x^oo/ocBoMco/.oAoob./...oSo.","Wj Nl Nc Ep El Sj Wb Sl Np",5,0,"press steam fire arc","SUPPORT3"],
["FRACHTBRÜCKE","...ooAo./oMooxooM/oHoBooHo/o^o.c.^o/oooobooo/...oSo..","Wj Wg Sl Sb Ec Ep Nd",5,24,"steam pendulum press rotor","METAL3"],
# Keep the encounter cards and wave order of 3.9.
["PUMPENWACHE",".oAxo./oHooMo/o^Bcoo/oMooHo/.obo^o/..oSo.","Ej El Sb Wp",4,19,"steam arc press fire","PIPE2"],
["DIE WEBERIN","..oAo../.oMooM./oooxooc/ooHBHoo/oc^o^co/.oobo./..oSo..","Wj Sl Ep Eb Sp",5,0,"arc press steam pendulum","TEKGREN4"]
]
