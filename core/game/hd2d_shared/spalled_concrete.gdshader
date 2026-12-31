// Glutkern · fractured cement, oxidised reinforcement and enamel signage.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D service_panels : filter_nearest_mipmap,repeat_enable;
uniform sampler2D rusted_lattice : filter_nearest_mipmap,repeat_enable;
uniform sampler2D refractory_block : filter_nearest_mipmap,repeat_enable;
uniform sampler2D pressure_bulkhead : filter_nearest_mipmap,repeat_enable;
uniform vec3 centre;
uniform float pixel_pitch : hint_range(.02,.08)=.032;
uniform vec3 cement : source_color=vec3(.62,.64,.65);
uniform vec3 enamel : source_color=vec3(.095,.32,.4);
uniform float oil_film : hint_range(0.,1.)=0.;
uniform bool breach_signal=false;
uniform float damage : hint_range(0.,1.)=.58;
varying vec3 world_pos;
float grain(vec2 q){
	vec3 a=fract(vec3(q.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=dot(n,VIEW)<0.?-n:n;
	vec3 w=abs(mat3(INV_VIEW_MATRIX)*n);
	vec3 p=world_pos-centre;
	vec2 plane=w.y>max(w.x,w.z)?p.xz:(w.x>w.z?vec2(p.z,-p.y):vec2(p.x,-p.y));
	vec2 st=plane/(pixel_pitch*64.);
	vec2 px=floor(plane/pixel_pitch);
	vec2 dx=dFdx(st),dy=dFdy(st);
	float detail=1.-smoothstep(.85,3.8,max(length(dx),length(dy))*64.);
	float grit=grain(px);
	float chips=.47*grain(floor(px/6.))+.29*grain(floor(px/3.))+.24*grit;
	float exposure=step(1.-damage*.56,chips);
	int role=int(round(UV2.x*255.));
	vec3 grain_map=textureGrad(refractory_block,st,dx,dy).rgb;
	vec3 base=vec3(.12,.099,.085)*(.62+grain_map.r*1.6);
	float metal=.015;
	vec3 glow=vec3(0.);
	if(role==6){
		// Irregular loss of aggregate along cast slab joints.
		vec2 edge=abs(mod(px,vec2(79.,45.))-vec2(39.,22.));
		float seam=min(edge.x,edge.y)-floor(2.6*exposure);
		base=cement*(.49+.76*grain_map.r+floor(chips*4.)*.062);
		base*=mix(1.,seam<=0.?.37:(seam==1.?1.33:1.),detail);
		base=mix(base,vec3(.069,.058,.052),exposure*.38);
	}else if(role==15){
		vec3 grid=textureGrad(rusted_lattice,st,dx,dy).rgb;
		base=mix(vec3(.064,.074,.09),vec3(.41,.109,.041),chips)*(.55+grid.r*2.2);
		metal=.58;
	}else if(role==19){
		// Traffic yellow on the real grip. Distant MIP levels retain its silhouette.
		float worn=smoothstep(.64,.76,chips)*detail;
		base=mix(vec3(.94,.54,.028)*(.94+.12*grit),vec3(.18,.15,.13),worn);
		metal=.31+.44*worn;
		glow=vec3(.27,.115,.004)*(1.-worn);
	}else if(role==20){
		// Dark machine tubes and polished fittings. No masonry grid.
		vec2 cell=mod(px,vec2(23.,31.));
		float nick=step(.73,chips);
		base=mix(vec3(.081,.126,.159),vec3(.33,.31,.26),nick*detail);
		base*=mix(1.,cell.y<1.?.37:(cell.y<2.?1.62:1.),detail);
		metal=.76;
	}else if(role==21){
		base=vec3(.022,.023,.024)*(.76+grit*.56);
	}else if(role>=22 && role<=24){
		// Opaque lens inserts. Only named light slots get a tint.
		float glint=step(.77,grain(floor(px/3.)));
		base=role==22?vec3(.074,.141,.174):(role==23?vec3(.62,.152,.013):vec3(.34,.021,.009));
		base+=vec3(.19,.21,.23)*glint*detail;
		metal=.46;
	}else if(role>=25 && role<=28){
		vec2 plate=mod(px,vec2(71.,55.));
		float edge=min(plate.x,plate.y);
		float bolt=step(length(plate-vec2(5.,5.)),1.6);
		vec3 casing=role==25?vec3(.38,.435,.442):(role==26?vec3(.61,.388,.092):vec3(.48,.138,.047));
		base=mix(casing,vec3(.139,.15,.152),role==28?1.:exposure*.82);
		base*=mix(1.,(edge==0.?.32:(edge==1.?1.45:1.))+bolt*.54,detail);
		metal=role==28?.78:.38;
	}else if(role==29){
		// Crusted mineral rock. The slot does not imply a fire source.
		float crust=grain(floor(px/11.))*.45+chips*.55;
		base=mix(vec3(.064,.046,.039),vec3(.225,.135,.073),floor(crust*5.)*.2);
		base=mix(base,vec3(.39,.24,.065),smoothstep(.65,.82,crust)*.65);
	}else if(role==30 || role==31){
		// Profiled limestone and earth-stained ashlar, only on the named slots.
		float blocks=role==31?18.:42.;
		vec2 cell=mod(px+vec2(mod(floor(px.y/blocks),2.)*17.,0.),vec2(34.,blocks));
		float edge=min(cell.x,cell.y);
		float dust=floor((grain(floor(px/8.))*.44+grit*.12+chips*.44)*7.)/7.;
		base=mix(vec3(.16,.105,.086),vec3(.62,.54,.39),dust);
		if(role==31)base*=mix(1.,edge==0.?.28:edge==1.?1.39:1.,detail);
		else base*=mix(1.,.88+.34*step(.69,chips),detail);
	}else if(role==32){
		float patina=step(.58,grain(floor(px/9.))*.49+chips*.51);
		base=mix(vec3(.42,.215,.079),vec3(.047,.14,.123),patina)*(.66+grit*.57);
		metal=.74-patina*.43;
	}else if(role==33){
		vec2 weave=mod(px,vec2(2.));
		base=mix(vec3(.15,.021,.039),vec3(.33,.041,.046),abs(weave.x-weave.y)*detail);
	}else if(role==18){
		// Burned enamel on pressed sheet. Project seams along the shell;
		// no animated highlights, false glass, brick joints or masonry texture.
		vec2 sheet=floor(plane/.024);
		float blister=grain(floor(sheet/7.))*.45+grain(floor(sheet/3.))*.37+grain(sheet)*.18;
		float burn=smoothstep(.57,.76,blister);
		float seam=mod(sheet.x,83.);
		float crease=mod(sheet.y,43.);
		float trim=step(38.,crease);
		vec3 paint=mix(vec3(.055,.122,.147),vec3(.15,.295,.33),step(.49,blister));
		paint=mix(paint,vec3(.42,.255,.112),trim);
		base=mix(paint,vec3(.085,.045,.032),burn);
		float shade=(seam<1. || crease==0.)?.19:((seam==1. || crease==1.)?1.55:1.);
		base*=mix(1.,shade,.55+.45*detail);
		metal=.73-burn*.38;
	}else if(role==17){
		base=textureGrad(pressure_bulkhead,st,dx,dy).rgb*vec3(.48,.66,.82);
		metal=.49;
	}else if(role==14){
		float row=mod(px.y,32.);
		base=mix(enamel,vec3(.84,.71,.51),step(26.,row));
		if(row<5.)base=vec3(.91,.18,.036);
		base*=.63+textureGrad(service_panels,st,dx,dy).r;
	}else if(role==13){
		vec3 source=breach_signal?vec3(.038,.88,.093):vec3(1.,.165,.028);
		glow=source*smoothstep(.38,.72,chips)*1.38;
		base*=.42;
	}
	// Restrict the thin reflective film to broken patches on horizontal slabs.
	float film=0.;
	if(oil_film>0. && w.y>.78 && (role==6 || role==17)){
		float island=grain(floor(px/23.))*.65+grain(floor(px/9.))*.35;
		film=oil_film*smoothstep(.55,.78,island+.13*(grit-.5)*detail);
		base=mix(base,base*vec3(.39,.55,.69),film);
	}
	if(oil_film>0. && role==15){
		vec2 cell=mod(px,vec2(23.,8.));
		float stud=step(length(cell-vec2(3.,4.)),1.6);
		base*=1.+detail*(stud*.72-(cell.y<1.?.43:0.));
	}
	ALBEDO=base*mix(1.,.85+floor(grit*4.)*.09,detail);
	ROUGHNESS=mix(.88-metal*.5,.06,film);
	METALLIC=metal;
	EMISSION=glow;
}
