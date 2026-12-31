extends RefCounted
# North-up free floor, gallery & ramp pairs, absence of cells = open sky.
# Each district has a distinct skyline, physical centrepiece and three paths.
const MAPS=[
# Sonnenhäfen · stair between customs gates / divided pier / suspended crescent
["LICHTKAI","..oAHHo./.obo^xoo/oHMooBM./o^ooMoco/.coBoox./..oSoo..","Nj Eb Es Sl Wp Wt Sj",4,0,"lens arc wave rotor","SHAWN2"],
["ZOLLBRÜCKE","oMo..oHo/oBo..o^o/oHoxooMo/o^ooAbo./.xocooo./.oMoo.o./..oSo...","Wj Wl Nt Ep Ec Nf Nb",5,0,"wave steam lens wheel","SPACEW4"],
["HALBMOND","..oMoo./.oHoobo/oA^..oM/obo..xH/oMoo.o^/.ooxBoo/...oSoo","Wj Ns Eb Ep Sl Sf Wd",4,0,"arc lens pendulum wave","TEKLITE"],
# Heliostaten · vertical mirrors / crossed focus / outer fire
["PRISMENHOF","...oHo.../.oMo^oMo./.oBoooAo./oHooxooHo/o^oMobo^o/..ooSoo..","Ej Eg Nl Wp Wb Sm Sd",5,25,"lens rotor wave arc","COMPBLUE"],
["BRENNPUNKT","..oMo../..oxo../oHoAooM/o^Boobo/oMoxHoo/..oo^o./..oSo..","Ej EL Wj Wp Nt Nj Em Ed",6,0,"rotor arc lens wave","SHAWN2"],
["SONNENSAUM","oHoooMoo/o^obooxo/..oH.oBo/..o^.oAo/..oMooHo/..oBoo^o/....oSo.","Nj Nb Wl Wt Sp Sf Ed",5,0,"wave lens wheel flame","STARGR2"],
# Tonarchive · archivolts / balcony returns / antiphonal halls
["ORGELWERK","oHMo.../o^Booo./oxooAHo/oHMoB^o/o^ooooo/oMo.xo./.oSo...","Nj Nl Ws Wb Sl Ep Eg Nb",5,32,"wave pendulum arc lens","METAL4"],
["ECHOARCHIV","..oHooMo/.oo^oobo/oHoM.xo./o^o..oAo/oBoMoHoo/oocoo^xo/..oSo...","Ej Eb Np Wt Wl Sj Wf Sb",6,34,"lens wheel wave rotor","SPACEW3"],
["DOPPELCHOR","oHoM..oMo/o^oo..oBo/oBooxoAoo/oMoobooHo/..oH..o^o/..o^oooMo/..ooSooo.","Wj Wm Nl Np Eb Sf Et Ep",5,28,"arc wave lens pendulum","SHAWN2"],
# Astraler Garten · three landscapes in the suspended vault
["SCHWEBEGÄRTEN",".oHo.../.o^ooMo/oMooboo/oxAo.Ho/.oBo.^o/.oMoxoo/..oSoo.","Wj Wb Sj El Em Nb Wp Nf Nd",4,0,"lens wave steam pendulum","MARBLE2"],
["BAUM DES LICHTS","...oAo../.oMoxooo/oHoobMHo/o^oMoB^o/.ocooox./...oSoo.","Ej Nm Wl Wt Sl Sm Ef Eb",6,0,"wave rotor lens arc","SHAWN2"],
["SICHELHAIN",".ooMo.../oHoBo.../o^oooMoo/oMoxooAo/.oobo.Ho/...oo.^o/...oMooo/....oSoo","Nj Em Et Sl Wb Wp Nj Nl Ed",4,0,"pendulum arc wave lens","STONE2"],
# Weltenringe · orreries / high meridian / accelerating track
["ORRERIE","..oMooo../oHooxobo./o^o...oHo/oMA...o^o/obo...oMo/.ooxooBo./..ooSoo..","Ej Et Np Nl Wm Wp Wb Sj Sd",5,0,"rotor lens wave wheel","TEKLITE"],
["MERIDIAN","..oMo./oHoBo./o^ooxo/.ooAMo/.oHoBo/oM^oo./oBoxo./.oSo..","Wj Wl Sp Eb EL Nm Np Wt Sd",5,0,"arc wave lens press","METAL7"],
["PERIHEL","oMo...oHo/oxooooo^o/obooHooxo/oMoA^oMoo/..oBoo.../..oSoo...","Sj Eb Nf Ep Nt Wm Wl Sp Sd",4,0,"lens pendulum wave flame","COMPBLUE"],
# Schleusen · hanging valves / three locks / siphon
["FLUTVENTIL","oMoHo../obo^xoo/oHooAoM/o^xoooo/oMoBoH./.oooS^o","Ej Em Sl Wp Wb Nl Np Es Eb",5,31,"wave arc press lens","SPACEW4"],
["DREIFACHER RIEGEL","..oAoHo../..obo^o../oHoMooMoo/o^oxxooBo/oMo.o.oHo/.oooBoo^o/...oSo...","Nj NL Eb Sf Wb Wl Nm Nj Ed",6,36,"lens press wave arc","SHAWN2"],
["HIMMELSSIFON","oHoM..oHo/o^ooo.o^o/ooxbMoxoo/..oAooBo./..oMoHo../...oo^o../...oSo...","Wj St El Ep Eg Nb Wj Wl Nt",5,32,"arc lens steam wave","TEKLITE"],
# Kronentempel · long nave / exterior buttresses / summit
["PILGERACHSE","..oAo../.oMbMo./oHooxoH/o^oMoo^/.oBoBo./.oxoHo./.oMo^o./..oSo..","Nj Nl Nb Ep Es St Wp Wl Nj Nd",5,38,"wave wheel lens arc","MARBLE2"],
["STREBEPFEILER","oMo..oAo/oBooooMo/oHooxoBo/o^o..oHo/oMo..o^o/ooxbooMo/.oSo....","Ej El Nt Wm Wl Sj Sb Ep Nj Nd",6,0,"lens rotor arc wave","SHAWN2"],
["ZENIT","...oAo.../.oHoBoHo./.o^MxM^o./oBo.oo.bo/oHoMxooHo/.^ooMoo^./..ooSoo..","Wj Wt Nl Ep Em El Sp Wb Wj Np",5,0,"rotor wave lens pendulum","TEKLITE"],
# Distinct battle floors and a short victory ascent
["DAS ASTROLABIUM","..ooAoo../.oHoooxo./oM^oMooHo/oBoooxo^o/oHoMooobM/.^ooSooo.","Nj El Wb Wp Sj",4,0,"lens wave wheel arc","SHAWN2"],
["THRON DER AURORA","...ooAoo.../.ooHoboHoo./oMo^ooo^oMo/oBooxoxooBo/ooHooMooHoo/.o^ooooo^o./...ooSoo...","Ej Nb Wl Wm Sp Sb",5,0,"wave lens rotor arc","TEKLITE"]
]
