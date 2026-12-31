extends RefCounted
const MAPS=[
# Volcanoes: islands in the caldera, fissure switchbacks, staircase up a black peak.
["LAVAMÜNDUNG",".oAo...oM./ooooxooHo./oH..Mo.^oo/o^oboBoo.o/.coMo.oo../...oSo....","Nj Wf Wb Nm Ep Et Sj Sd",5,0,"lava fire pendulum rotor","ROCKRED2"],
["SCHWARZER PASS","..oMoA./oooxoo./oHo...o/o^oBooM/.o.MooH/.ooo.o^/.ocobo./...oSo.","Ej El Nb Wf Wp Wm Sl Sd",4,0,"fire lava wheel steam","ROCK3"],
["DORNBERG","..oAo./.oMoxo/oBooHo/ooMo^o/.ocobo/..oSo.","Wj NL Ej Eb Sl Wm Sp WL Nd",6,0,"lava pendulum rotor fire","ASHWALL4"],
# Three sanctuary types: long basilica, double transept, rising cloister.
["OPFERCHOR","..oAo../.oHxHo./.o^M^o./ooMBMoo/.ooco./.oMbMo./..oSo..","Ej Er Sl Wb Sp Sm Wl Np Nb",5,31,"fire pendulum wheel arc","MARBLE2"],
["KREUZSCHIFF","...oMo.../...oxo.../oMooHooAo/oHBo^BoHo/o^ocoMo^o/...obo.../...oSo...","Nj Wl Wt Sj Sm Er Nd",4,28,"pendulum fire rotor lava","GSTONE1"],
["VESPER",".ooo.oA./ooxoooMo/oH.M.oHo/o^...o^o/ooMooBoo/.ocobo../...oSo..","Wj Wp Sl Wf Sb El Ep Nm Nd",5,0,"wheel arc fire pendulum","MARBGRAY"],
# Catacombs, layered ossuary, processional avenue of buried skulls.
["KNOCHENMEER","oA.oMo../oooxHoo./.oB.^.oo/.oMooBMo/.oc.o.o./..ooSoo.","Nj Es Et Sj Sf Wp Wb Np",4,0,"lava wheel fire pendulum","SKSPINE2"],
["URNENGRUFT","ooAooo/.ooMxH/oMBoo^/oH.oco/o^Mboo/..oSo.","Sj El Nb Wp Wl Sj Sf Ed",6,26,"pendulum steam fire rotor","MARBLOD1"],
["BEINSTRASSE","..oMoAo./.oox.oo./.oHo.oHo/oo^obM^o/ocoMoBo./..ooo../...oSo..","Ej Nm Wt Wf Sj Sl Ep Sb",5,0,"fire arc wheel lava","ROCKRED3"],
# Prison ring, elevated chains and twin execution pits.
["KETTENRING","ooAoMoo/oHoxoHo/o^.M.^o/oo...oo/oMoBoMo/.ocobo./...oSo..","Nj Wl Sm St Ep Nb Nf Ed",4,0,"pendulum fire press arc","GSTONE2"],
["LETZTES URTEIL",".oMoxooA/.oH.BoHo/.o^.Mo^o/ooo.oo../oMoco.../.obo..../.oSo....","Wj Wp Sl Sf Wb Wp Sl Ep",5,25,"press fire pendulum steam","SP_DUDE1"],
["KERKERSTEG","oMo.oo./oHo.xMo/o^oooHo/.A.Bo^o/.ooMo../..obo../..oSo..","Wj Nb Em El Nj Wt Sj Sm Wp",4,0,"wheel pendulum lava arc","SKINMET1"],
# Titan spine runs from the pelvis over ribs to a gate between the horns.
["RIPPENFESTE","..oMo../.ocoxo./.oHoHo./oo^B^oo/oMoooMo/.ooboo./..oAo../..oSo..","Nj Nl Np Nr Nm Nb Np Nl Np",5,0,"lava fire pendulum wheel","SKSPINE1"],
["LETZTER ATLAN",".....oMo./.oooxooo./.oBo.oHoo/oM.ooo^Mo/ooAooBoo./...obo.../...oSo...","Ej El Er Ep Nm Nb Wp Wl Np",4,0,"arc press fire rotor","METAL7"],
["RIESENGRAB","oAoo...oMo/oHxoooooHo/o^oM.Boo^o/oo...oMoo./.ocoooob../.....oSo..","Sj Sl Ep Ef Et Nm EL Sp Wd",5,0,"fire lava wheel arc","ROCK4"],
# Hanging bastions: crumbling causeway, double hoist, detached citadel.
["FALLBRÜCKE","....oAoo/oo.oooxM/oMoBo.oH/oHo.o.o^/o^ocooo./..obo.../..oSo...","Nj Nf Wb Wm Wf St Ep Ed",4,0,"pendulum fire rotor lava","GSTONE2"],
["GALGENWIND",".oAo./ooMoo/oHxHo/o^o^o/oMBMo/.obo./.oSo.","Nj EL Sj Sb Wm WL Np Nb Em Sp",5,0,"wheel lava press fire","MARBLE3"],
["HIMMELSFALL","ooMo.oAo/oHxoooHo/o^.M.o^o/.oBoBo../.oc..oo./.oMoooo./..ooSoo.","Ej Eb Nf Wt Wp Sl Sm Ej Ed",4,0,"lava pendulum fire arc","ROCKRED1"],
# Soul mill, reliquary, final processional ramp.
["SEELENMÜHLE",".oAoo.../ooM=oxMo/oHooBoHo/o^.oo.^o/ooMoocoo/..oobo../....So..","Wj Sl Em Ep Eb Sl Wf Nr Nb",5,28,"press fire pendulum lava","SKINFACE"],
["GLASSCHREIN","..ooMoo./..oxooAo/.oHHBoHo/.o^^oo^o/ooM..oo./oobooc../.oSo....","Ej Nl Wb Wp Sl Ej Eb Np",6,32,"arc rotor lava fire","GSTLION"],
["ASCHEZEHNT","oAoo../ooMo../oHxoMo/o^o=oH/.oBo.^/.o.ooo/.ooMco/..obo./..oSo.","Nj El Sj Sf Sm Wb Wl Sp Et",5,35,"fire press wheel pendulum","SP_FACE1"],
["KESSELBRUCH","..oMoo/ooAoxo/oHBoHo/o^oo^o/ocMoMo/.oobo./..oSo.","Wj Nl Eb Sj Sd",4,0,"lava pendulum wheel fire","MARBLOD1"],
["ASCHEFÜRST",".oMoMo./ooxAooo/oHoooHo/o^cBc^o/ooMoMoo/.oobo./..oSo..","Nj El Sp Wb Wp",5,0,"fire lava rotor pendulum","GSTONE1"]
]
