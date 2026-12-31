// Glutkern shared verdigris plates. Single input from UV2.x, whole pixels in world space.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D maintenance_grate : filter_nearest_mipmap,repeat_enable;
uniform sampler2D service_panels : filter_nearest_mipmap,repeat_enable;
uniform sampler2D cast_flange : filter_nearest_mipmap,repeat_enable;
uniform sampler2D refractory_block : filter_nearest_mipmap,repeat_enable;
uniform vec3 centre;
uniform bool hearth_iron = false;
uniform float pixel_pitch : hint_range(.02,.08)=.035;
uniform vec3 oxide : source_color=vec3(.18,.42,.37);
uniform vec3 brass : source_color=vec3(.71,.48,.26);
uniform float patina : hint_range(0.,1.)=.64;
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
	if(dot(n,VIEW)<0.)n=-n;
	NORMAL=n;
	vec3 normal=mat3(INV_VIEW_MATRIX)*n;
	vec3 w=abs(normal);
	vec3 p=world_pos-centre;
	bool flat_face=w.y>max(w.x,w.z);
	vec2 plane=flat_face?p.xz:(w.x>w.z?vec2(p.z,-p.y):vec2(p.x,-p.y));
	vec2 st=plane/(pixel_pitch*64.);
	vec2 texel=floor(plane/pixel_pitch);
	vec2 dx=dFdx(st),dy=dFdy(st);
	float near_px=1.-smoothstep(.98,3.8,max(length(dx),length(dy))*64.);
	int role=int(round(UV2.x*255.));
	float wear=grain(floor(texel/4.))*.61+grain(floor(texel/10.))*.39;
	float grain_px=grain(texel);
	float metal=.33;
	vec3 base=vec3(.12,.15,.143);
	vec3 glow=vec3(0.);
	vec3 tile=textureGrad(service_panels,st,dx,dy).rgb;
	vec3 band=textureGrad(cast_flange,st,dx,dy).rgb;
	if(role==17 || role==12 || role==15 || role==8){
		// Dark bronze, stippled oxidation and a double engraved lip.
		float green=smoothstep(.35,.8,wear)*patina;
		base=mix(brass,oxide,green)*(.34+band.r*1.35);
		if(role==12)base=mix(base,oxide,.5);
		if(role==15)base*=.48;
		float line=mod(texel.y,18.);
		if(line<2.)base*=mix(1.,line==1.?1.51:.26,near_px);
		metal=.51;
	}else if(role==13){
		base=vec3(.48,.40,.267)*(.55+wear);
		metal=.02;
	}else if(role==14){
		base=brass*.6;
		glow=vec3(2.2,1.12,.34)*(.34+.68*wear);
	}else if(role==6){
		base=textureGrad(refractory_block,st,dx,dy).rgb*.66;
		metal=.02;
	}else if(role==2 || role==5){
		base=textureGrad(maintenance_grate,st,dx,dy).rgb*.61;
	}else if(role==1){
		base=vec3(.157,.088,.048)*(.65+.45*grain(vec2(texel.x,floor(texel.y/20.))));
		metal=.01;
	}else{
		// Riveted plates with concentric lozenges. Deliberately flat relief.
		vec2 q=abs(mod(texel,32.)-15.5);
		float diamond=q.x+q.y;
		float edge=max(q.x,q.y);
		float plate=.72+grain(floor(texel/32.))*.32;
		base=mix(vec3(.108,.127,.136),tile*.53,.48)*plate;
		base=mix(base,oxide,patina*smoothstep(.47,.92,wear));
		if(edge>14.)base*=mix(1.,.28,near_px);
		if(edge==13.5 || diamond==10.)base*=mix(1.,1.43,near_px);
		if((diamond==9. || diamond==6.) || min(q.x,q.y)>11. && edge<13.)base=mix(base,brass,near_px*.68);
	}
	float bevel=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float levels=floor(5.*clamp(.47+.51*dot(normal,normalize(vec3(.37,.84,.38))),0.,1.))/5.;
	float d=length(VERTEX);
	vec3 key=mix(vec3(.099,.171,.149),vec3(.64,.83,.72),levels*levels);
	vec3 graze=vec3(.046,.089,.073)*bevel*metal;
	base*=.85+wear*.28+near_px*(grain_px-.5)*.24;
	// The close 6056 shots put the iron grille between face and brazier.
	// Keep the panel texture and edge direction. Only this instance gets
	// warm reflected light instead of the verdigris hall's cool ambient.
	if(hearth_iron){
		float value=dot(base,vec3(.26,.64,.10));
		float heat=smoothstep(.22,.85,wear)*.62+levels*.30;
		vec3 iron=mix(vec3(.33,.22,.21),vec3(.93,.26,.11),heat);
		if(role==13)iron=vec3(.52,.38,.27);
		base=mix(value*iron,base*.42,role==14?.94:.14);
		key=mix(vec3(.25,.13,.12),vec3(1.05,.48,.21),levels*levels);
		graze=vec3(.20,.048,.013)*bevel*metal*(.35+heat);
		glow+=vec3(.14,.012,.002)*heat*heat*(.27+bevel);
	}
	ALBEDO=base*.64;
	ROUGHNESS=.67;
	SPECULAR=.16;
	METALLIC=metal;
	vec3 mist=mix(vec3(.012,.036,.035),vec3(.043,.067,.06),smoothstep(2.,11.,p.y));
	if(hearth_iron)mist=mix(vec3(.046,.006,.003),vec3(.113,.016,.004),smoothstep(2.,11.,p.y));
	EMISSION=mix(key*base+graze+glow,mist,smoothstep(7.,39.,d)*.84);
}
